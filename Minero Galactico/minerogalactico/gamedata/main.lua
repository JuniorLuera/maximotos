-- =====================================================================
-- MINERO GALACTICO  -  juego original para MaximotOS (LOVE 11.x)
-- =====================================================================
-- Eres un robot minero con su nave. En el MAPA de la galaxia eliges un
-- planeta, VIAJAS por el espacio (naves enemigas y asteroides) y al
-- llegar ATERRIZAS para cavar minerales. Vuelve a tu nave para venderlos,
-- compra mejoras en la ESTACION y cruza el PORTAL al siguiente sector.
--   * 20 tipos de planeta: ROCOSO, LUNA, HIELO, LAVA, ASTEROIDE, CRISTAL, ALIEN, DESIERTO, OCEANO,
--     VOLCAN, TOXICO, METAL, SELVA, DULCE, PANTANO, MARTE, SOMBRA, TUNDRA, ARCOIRIS y LUNA DE ORO
--   * sectores sin fin: cada uno mas dificil y mas rico
--   * cada 3 sectores un JEFE cuida el portal (4 jefes distintos)
--   * mejoras, puntas de taladro con poderes, 6 armas, 7 naves, medallas
--   * (logros) LOGROS: GANA PUNTOS MAXIMOT (PM). 35 logros con cartel y su pantalla (AJUSTES y PAUSA)
--   * (texturas) TEXTURAS NUEVAS en la mina: motitas, terrones, grietas, capas y calcomanias
--
-- Consola: MAPA   cruceta elige, A viaja/aterriza, Start pausa
--          VIAJE  cruceta mueve (dispara solo), B bomba, L1/R1/X cambia arma
--          MINA   cruceta camina, abajo cava, arriba o A vuela, B dinamita,
--                 X/Y teleporte, L1 botiquin, R1 bidon, Start pausa
--          Select+Start salir
-- PC:      flechas/WASD, Z aceptar, X atras/bomba/dinamita, C, Q, E, Enter pausa
-- =====================================================================
local W, H = 200, 200
local T = 8                 -- tamano de un cuadro de la mina
local COLS = 25             -- 25 x 8 = 200
local SUP = 10              -- fila de la superficie del planeta
local canvas
local escala, offX, offY = 4, 0, 0
local rnd = love.math.random
local tiempo = 0
local floor, min, max, sin, cos, abs, sqrt = math.floor, math.min, math.max, math.sin, math.cos, math.abs, math.sqrt

-- ------------------------------------------------------------------ colores
local C = {
    fondo    = {0.05, 0.05, 0.1},
    panel    = {0.12, 0.12, 0.2},
    negro    = {0, 0, 0},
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

-- ARTE: todo lo de sprites, texturas y fondos (se llena mas abajo, en "ARTE")
local ARTE = {}

-- ------------------------------------------------------------------ fuente pixel 3x5 (la misma de los otros juegos)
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
    ["$"]={"011","110","010","011","110"},
}

local function glifo(ch) return GLIFOS[ch] or GLIFOS[ch:upper()] or GLIFOS[" "] end

local function textoAncho(s, t)
    s = tostring(s)
    local w = 0
    for i = 1, #s do w = w + #glifo(s:sub(i, i))[1] + 1 end
    return max(0, w - 1) * (t or 1)
end

-- ARTE: el texto ahora se dibuja con una fuente de imagen hecha con estos MISMOS glifos
-- (se ve igualito, pixel por pixel) pero cuesta 1 llamada por texto en vez de 1 por pixel.
local function texto(s, x, y, t, col, a)
    t = t or 1
    if col then color(col, a) end
    s = tostring(s)
    if ARTE.fuente then
        if s:find(ARTE.raro) then s = s:gsub(ARTE.raro, " ") end
        love.graphics.print(s, floor(x), floor(y), 0, t, t)
        return
    end
    -- respaldo (antes de que exista la fuente): pixel por pixel como antes
    x = floor(x); y = floor(y)
    for i = 1, #s do
        local g = glifo(s:sub(i, i))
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
--[==[ antes:
local function texto(s, x, y, t, col, a)
    t = t or 1
    if col then color(col, a) end
    s = tostring(s)
    x = floor(x); y = floor(y)
    for i = 1, #s do
        local g = glifo(s:sub(i, i))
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

local function textoCentro(s, y, t, col, a) texto(s, (W - textoAncho(s, t)) / 2, y, t, col, a) end
local function textoCentroEn(s, cx, y, col) texto(s, cx - textoAncho(s) / 2, y, 1, col) end
local function textoSombra(s, x, y, col) texto(s, x + 1, y + 1, 1, C.negro, 0.8); texto(s, x, y, 1, col) end
local function textoCentroSombra(s, y, col) textoSombra(s, (W - textoAncho(s, 1)) / 2, y, col) end

local function textoArcoiris(s, y, t, ondula)
    local x = floor((W - textoAncho(s, t)) / 2)
    for i = 1, #s do
        local dy = ondula and floor(sin(tiempo * 3 + i) * 2) or 0
        local ch = s:sub(i, i)
        texto(ch, x + t, y + dy + t, t, C.negro, 0.6)
        texto(ch, x, y + dy, t, ARCOIRIS[(i - 1) % 6 + 1])
        x = x + (#glifo(ch)[1] + 1) * t
    end
end

-- parte un texto largo en renglones que caben en "ancho" pixeles
local function envolver(s, ancho)
    -- (3.0) optimizado: recuerda los textos que ya partio (antes los partia otra vez en cada cuadro y hacia basura)
    local mc = ARTE.envC
    if not mc or mc.n > 400 then mc = {n = 0}; ARTE.envC = mc end
    local porAncho = mc[ancho or 0]
    if not porAncho then porAncho = {}; mc[ancho or 0] = porAncho end
    local ya = porAncho[s]
    if ya then return ya end
    local lineas, actual = {}, ""
    for palabra in tostring(s):gmatch("%S+") do
        local prueba = (actual == "") and palabra or (actual .. " " .. palabra)
        if textoAncho(prueba) > ancho and actual ~= "" then lineas[#lineas + 1] = actual; actual = palabra
        else actual = prueba end
    end
    if actual ~= "" then lineas[#lineas + 1] = actual end
    if s ~= nil then porAncho[s] = lineas; mc.n = mc.n + 1 end   -- (3.0)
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
        local env = 1 - i / n
        sd:setSample(i, max(-1, min(1, fn(t, i / n) * env * (vol or 0.3))))
    end
    return love.audio.newSource(sd, "static")
end

local function cuadrada(f, t) return (sin(2 * math.pi * f * t) >= 0) and 1 or -1 end
local function ruido() return love.math.random() * 2 - 1 end

local function cargarSonidos()
    SFX.cavar   = generar(0.07, function(t, p) return ruido() * 0.6 + cuadrada(90 + 40 * p, t) * 0.4 end, 0.09)
    SFX.mineral = generar(0.18, function(t, p) return cuadrada((p < 0.4) and 1046 or 1568, t) end, 0.08)
    SFX.raro    = generar(0.5, function(t, p)
        local notas = {784, 988, 1175, 1568, 1976}
        return cuadrada(notas[min(5, floor(p * 5) + 1)], t)
    end, 0.11)
    SFX.danio   = generar(0.25, function(t, p) return cuadrada(300 - 150 * p, t) * ((floor(p * 10) % 2 == 0) and 1 or 0.3) end, 0.14)
    SFX.boom    = generar(0.55, function(t, p) return ruido() * (1 - p) + cuadrada(55, t) * 0.5 end, 0.3)
    SFX.menu    = generar(0.04, function(t) return cuadrada(660, t) end, 0.08)
    SFX.compra  = generar(0.4, function(t, p) return cuadrada((p < 0.3) and 988 or 1318, t) end, 0.12)
    SFX.no      = generar(0.18, function(t, p) return cuadrada((p < 0.5) and 220 or 165, t) end, 0.12)
    SFX.gas     = generar(0.5, function(t, p) return ruido() * 0.3 + cuadrada(300 + 500 * p, t) * 0.4 end, 0.09)
    SFX.tele    = generar(0.6, function(t, p) return cuadrada(300 + 1500 * p, t) * ((floor(p * 24) % 2 == 0) and 1 or 0.4) end, 0.1)
    SFX.alarma  = generar(0.3, function(t, p) return cuadrada((floor(p * 4) % 2 == 0) and 880 or 660, t) end, 0.07)
    SFX.gema    = generar(0.9, function(t, p)
        local notas = {523, 659, 784, 1046, 1318, 1568, 2093, 2093}
        return cuadrada(notas[min(8, floor(p * 8) + 1)], t)
    end, 0.12)
    SFX.mecha   = generar(0.1, function(t, p) return ruido() * 0.5 end, 0.06)
    SFX.motor   = generar(0.12, function(t, p) return cuadrada(110 + 20 * sin(p * 20), t) * 0.5 + ruido() * 0.2 end, 0.05)
    SFX.disparo = generar(0.06, function(t, p) return cuadrada(1200 - 700 * p, t) end, 0.035)
    SFX.explota = generar(0.25, function(t, p) return ruido() * (1 - p) end, 0.16)
    SFX.moneda  = generar(0.12, function(t, p) return cuadrada((p < 0.35) and 1318 or 1760, t) end, 0.06)
    SFX.golpe   = generar(0.06, function(t, p) return cuadrada(220 - 80 * p, t) end, 0.08)
    SFX.jefe    = generar(1.0, function(t, p) return cuadrada(110 + 30 * sin(p * 30), t) * 0.6 + ruido() * 0.2 end, 0.16)
    SFX.despegue = generar(0.8, function(t, p) return ruido() * 0.5 + cuadrada(80 + 300 * p, t) * 0.4 end, 0.12)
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

local function componer(bpm, mel, baseMel, bajo, baseBajo, bateria)
    local sr = 22050
    local paso = 60 / bpm / 4
    local porPaso = floor(paso * sr)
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
                v = v + ((fase1 % 1 < 0.5) and 0.075 or -0.075) * (1 - p * 0.6)
            end
            if fb then
                fase2 = fase2 + fb / sr
                v = v + (4 * abs(fase2 % 1 - 0.5) - 1) * 0.16 * (1 - p * 0.3)
            end
            if bateria and s % 2 == 1 and p < 0.25 then
                semilla = (semilla * 1103515245 + 12345) % 2147483648
                v = v + (semilla / 2147483648 - 0.5) * 0.07 * (1 - p * 4)
            end
            sd:setSample((s - 1) * porPaso + i, max(-1, min(1, v)))
        end
    end
    local src = love.audio.newSource(sd, "static")
    src:setLooping(true)
    return src
end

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
    MUS.titulo = componer(96,
        {0,_,4,_,7,_,11,_, 12,_,_,_,11,_,7,_, 9,_,_,_,7,_,4,_, 2,_,_,_,_,_,_,_,
         0,_,4,_,7,_,12,_, 14,_,_,_,12,_,11,_, 9,_,7,_,9,_,11,_, 12,_,_,_,_,_,_,_},
        392, patronBajo({0, -3, 5, 7}), 98, false)
    MUS.viaje = componer(140,
        {0,_,0,_,7,_,0,_, 10,_,0,_,7,_,5,_, 0,_,0,_,7,_,0,_, 12,_,10,_,7,_,5,_,
         3,_,3,_,10,_,3,_, 12,_,3,_,10,_,8,_, 7,_,5,_,3,_,5,_, 7,_,_,_,_,_,_,_},
        330, patronBajo({0, 0, 3, 5}), 82, true)
    MUS.mina = componer(112,
        {0,_,_,5,_,_,7,_, 5,_,3,_,0,_,_,_, 3,_,_,7,_,_,8,_, 7,_,5,_,3,_,_,_,
         0,_,_,5,_,_,7,_, 10,_,8,_,7,_,5,_, 3,_,5,_,7,_,3,_, 0,_,_,_,_,_,_,_},
        294, patronBajo({0, 5, 3, 0}), 73, true)
    MUS.jefe = componer(150,
        {0,_,1,_,0,_,6,_, 0,_,1,_,7,_,6,_, 0,_,1,_,0,_,6,_, 8,_,7,_,6,_,1,_,
         0,_,1,_,0,_,6,_, 0,_,1,_,7,_,6,_, 12,_,11,_,10,_,8,_, 7,_,6,_,1,_,_,_},
        262, patronBajo({0, 0, 1, -1}), 65, true)
    MUS.tienda = componer(124,
        {0,_,4,_,7,_,4,_, 9,_,7,_,4,_,_,_, 5,_,9,_,12,_,9,_, 11,_,_,_,7,_,_,_,
         0,_,4,_,7,_,12,_, 11,_,9,_,7,_,4,_, 5,_,7,_,4,_,2,_, 0,_,_,_,_,_,_,_},
        440, patronBajo({0, 5, 7, 0}), 110, false)
end

local MUSICA = {pedida = nil, activa = true}
local function tocarMusica(nombre)
    MUSICA.pedida = nombre
    local m = MUSICA.activa and MUS[nombre] or nil
    if m == musicaActual then return end
    if musicaActual then musicaActual:stop() end
    musicaActual = m
    if m then m:setVolume(0.55); m:play() end
end

-- ------------------------------------------------------------------ datos del juego
-- minerales: en el mapa de la mina son los caracteres "1".."9" y "0" (el 10)
local MIN = {
    {nombre = "COBRE",     val = 8,    desde = 0,   peso = 10, nec = 1, col = {0.9, 0.5, 0.25}},
    {nombre = "HIERRO",    val = 18,   desde = 4,   peso = 9,  nec = 1, col = {0.78, 0.78, 0.85}},
    {nombre = "PLATA",     val = 35,   desde = 10,  peso = 7,  nec = 2, col = {0.92, 0.97, 1}},
    {nombre = "ORO",       val = 70,   desde = 18,  peso = 6,  nec = 2, col = {1, 0.85, 0.15}},
    {nombre = "ZAFIRO",    val = 130,  desde = 28,  peso = 5,  nec = 3, col = {0.25, 0.45, 1}},
    {nombre = "ESMERALDA", val = 220,  desde = 38,  peso = 4,  nec = 3, col = {0.2, 0.95, 0.4}},
    {nombre = "RUBI",      val = 380,  desde = 50,  peso = 3.5, nec = 4, col = {1, 0.15, 0.3}},
    {nombre = "DIAMANTE",  val = 650,  desde = 65,  peso = 3,  nec = 5, col = {0.6, 0.97, 1}},
    {nombre = "ESTELARIO", val = 1100, desde = 85,  peso = 2.5, nec = 6, col = {1, 0.6, 0.9}},
    {nombre = "GALAXITA",  val = 2000, desde = 110, peso = 2,  nec = 7, col = {0.75, 0.4, 1}},
    -- (ideas de Maximo) 10 MINERALES NUEVOS: no salen solos (desde = 99999); los pone Taller.ponerMinerales
    {nombre = "MAGMITA",   val = 2600, desde = 99999, peso = 1, nec = 7, col = {1, 0.45, 0.1}},      -- desde 500 m
    {nombre = "CRIOLITO",  val = 3200, desde = 99999, peso = 1, nec = 7, col = {0.6, 0.9, 1}},       -- desde 600 m
    {nombre = "RAYONITA",  val = 4000, desde = 99999, peso = 1, nec = 7, col = {1, 0.95, 0.2}},      -- desde 700 m
    {nombre = "OSCURIO",   val = 5000, desde = 99999, peso = 1, nec = 7, col = {0.35, 0.3, 0.55}},   -- desde 800 m
    {nombre = "PRISMITA",  val = 9000, desde = 99999, peso = 1, nec = 7, col = {1, 0.75, 1}},        -- junto al nucleo de los mas gigantes
    {nombre = "VERDELIO",  val = 1500, desde = 99999, peso = 1, nec = 4, col = {0.4, 1, 0.3}},       -- planetas SELVA y TOXICO
    {nombre = "TITANIO",   val = 2300, desde = 99999, peso = 1, nec = 6, col = {0.82, 0.85, 0.92}},  -- desde 400 m
    {nombre = "SANGRITA",  val = 3500, desde = 99999, peso = 1, nec = 5, col = {0.75, 0.05, 0.15}},  -- planetas CORRUPTOS
    {nombre = "NUBELIO",   val = 1800, desde = 99999, peso = 1, nec = 4, col = {0.97, 0.97, 1}},     -- planetas de HIELO y TUNDRA
    {nombre = "CORONITA",  val = 12000, desde = 99999, peso = 1, nec = 7, col = {1, 0.8, 0.3}},      -- la suelta el ROBOT EXCAVADOR (pronto)
}
-- local MINCH = {"1", "2", "3", "4", "5", "6", "7", "8", "9", "0"}   (antes)
local MINCH = {"1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "A", "B", "C", "D", "E", "F", "G", "H", "I", "J"}

-- tipos de planeta
local PLANETAS = {
    {nombre = "ROCOSO",    tierra = {0.56, 0.38, 0.24}, roca = {0.5, 0.45, 0.42}, hueco = {0.18, 0.11, 0.07},
     cielo = {0.22, 0.12, 0.3}, borde = {0.75, 0.55, 0.3}, grav = 1, fric = 1, lava = 4, cuevas = 22, bono = 0, rico = 0.09, fav = 4,
     enemigos = {"bicho", "dron"}, txt = "PLANETA NORMAL"},
    {nombre = "LUNA",      tierra = {0.66, 0.66, 0.7}, roca = {0.48, 0.48, 0.54}, hueco = {0.1, 0.1, 0.13},
     cielo = {0.02, 0.02, 0.06}, borde = {0.85, 0.85, 0.9}, grav = 0.4, fric = 1, lava = 0, cuevas = 28, bono = 0, rico = 0.09, fav = 3,
     enemigos = {"dron"}, txt = "POCA GRAVEDAD: FLOTAS"},
    {nombre = "HIELO",     tierra = {0.72, 0.86, 0.97}, roca = {0.48, 0.6, 0.78}, hueco = {0.08, 0.13, 0.24},
     cielo = {0.3, 0.5, 0.75}, borde = {0.95, 1, 1}, grav = 1, fric = 0.15, lava = 0, cuevas = 20, bono = 3, rico = 0.09, fav = 5, hielo = true,
     enemigos = {"bicho", "dron"}, txt = "EL PISO RESBALA"},
    {nombre = "LAVA",      tierra = {0.47, 0.2, 0.15}, roca = {0.32, 0.2, 0.2}, hueco = {0.16, 0.05, 0.03},
     cielo = {0.45, 0.12, 0.05}, borde = {1, 0.45, 0.1}, grav = 1, fric = 1, lava = 40, cuevas = 18, bono = 8, rico = 0.1, fav = 7,
     enemigos = {"lava", "bicho"}, txt = "CUIDADO CON LA LAVA"},
    {nombre = "ASTEROIDE", tierra = {0.46, 0.41, 0.36}, roca = {0.36, 0.33, 0.31}, hueco = {0.09, 0.08, 0.08},
     cielo = {0.03, 0.03, 0.08}, borde = {0.6, 0.55, 0.5}, grav = 0.55, fric = 1, lava = 0, cuevas = 8, bono = 25, rico = 0.2, fav = 8,
     enemigos = {"dron"}, txt = "CHIQUITO PERO MUY RICO"},
    {nombre = "CRISTAL",   tierra = {0.5, 0.36, 0.66}, roca = {0.38, 0.35, 0.6}, hueco = {0.1, 0.06, 0.16},
     cielo = {0.25, 0.1, 0.35}, borde = {0.85, 0.6, 1}, grav = 0.8, fric = 1, lava = 0, cuevas = 30, bono = 10, rico = 0.12, fav = 6,
     enemigos = {"fantasma", "dron"}, txt = "FANTASMAS DE CRISTAL"},
    {nombre = "ALIEN",     tierra = {0.33, 0.58, 0.25}, roca = {0.28, 0.4, 0.3}, hueco = {0.05, 0.13, 0.06},
     cielo = {0.08, 0.3, 0.15}, borde = {0.5, 1, 0.3}, grav = 0.9, fric = 1, lava = 6, cuevas = 26, bono = 15, rico = 0.11, fav = 9,
     enemigos = {"baba", "bicho"}, txt = "BABOSAS ALIEN SALTARINAS"},
    -- (pedido de Maximo, dic 2026) 13 PLANETAS NUEVOS. "base" = a cual de los 7 de arriba se parece su dibujo;
    -- gas = rocas que explotan, duro = roca dura desde menos hondo. Salen poco a poco: mas sectores, mas tipos.
    {nombre = "DESIERTO",  base = 1, tierra = {0.86, 0.72, 0.42}, roca = {0.72, 0.56, 0.34}, hueco = {0.25, 0.17, 0.08},
     cielo = {0.55, 0.38, 0.2}, borde = {1, 0.88, 0.55}, grav = 1, fric = 1, lava = 0, cuevas = 10, bono = 4, rico = 0.1, fav = 4,
     enemigos = {"bicho"}, txt = "ARENA LLENA DE ORO"},
    {nombre = "OCEANO",    base = 3, tierra = {0.25, 0.55, 0.7}, roca = {0.18, 0.38, 0.55}, hueco = {0.03, 0.1, 0.2},
     cielo = {0.1, 0.35, 0.6}, borde = {0.55, 0.95, 1}, grav = 0.7, fric = 0.45, lava = 0, cuevas = 30, bono = 6, rico = 0.1, fav = 5,
     enemigos = {"fantasma", "bicho"}, txt = "PISO MOJADO Y ZAFIROS"},
    {nombre = "VOLCAN",    base = 4, tierra = {0.3, 0.12, 0.1}, roca = {0.2, 0.12, 0.12}, hueco = {0.1, 0.02, 0.02},
     cielo = {0.55, 0.08, 0.02}, borde = {1, 0.3, 0.05}, grav = 1, fric = 1, lava = 70, cuevas = 14, bono = 22, rico = 0.13, fav = 8,
     enemigos = {"lava", "lava"}, txt = "LAVA POR TODOS LADOS"},
    {nombre = "TOXICO",    base = 7, tierra = {0.55, 0.6, 0.15}, roca = {0.4, 0.42, 0.18}, hueco = {0.1, 0.12, 0.02},
     cielo = {0.35, 0.4, 0.05}, borde = {0.85, 1, 0.2}, grav = 1, fric = 1, lava = 0, cuevas = 22, bono = 12, rico = 0.12, fav = 6, gas = 0.09,
     enemigos = {"baba", "baba"}, txt = "ROCAS QUE EXPLOTAN"},
    {nombre = "METAL",     base = 6, tierra = {0.6, 0.63, 0.7}, roca = {0.42, 0.45, 0.52}, hueco = {0.1, 0.11, 0.14},
     cielo = {0.2, 0.22, 0.3}, borde = {0.9, 0.95, 1}, grav = 1.1, fric = 1, lava = 0, cuevas = 16, bono = 18, rico = 0.15, fav = 2, duro = 30,
     enemigos = {"dron", "dron"}, txt = "ROCA MUY DURA, MUY RICO"},
    {nombre = "SELVA",     base = 7, tierra = {0.25, 0.5, 0.18}, roca = {0.3, 0.32, 0.2}, hueco = {0.04, 0.12, 0.04},
     cielo = {0.15, 0.45, 0.25}, borde = {0.4, 0.95, 0.35}, grav = 1, fric = 1, lava = 0, cuevas = 36, bono = 9, rico = 0.12, fav = 6,
     enemigos = {"baba", "bicho", "bicho"}, txt = "CUEVAS Y ESMERALDAS"},
    {nombre = "DULCE",     base = 6, tierra = {0.95, 0.6, 0.75}, roca = {0.8, 0.45, 0.6}, hueco = {0.25, 0.08, 0.15},
     cielo = {0.7, 0.4, 0.6}, borde = {1, 0.9, 0.95}, grav = 0.85, fric = 1, lava = 0, cuevas = 24, bono = 14, rico = 0.13, fav = 7,
     enemigos = {"fantasma", "baba"}, txt = "UN PLANETA DE DULCE"},
    {nombre = "PANTANO",   base = 7, tierra = {0.35, 0.33, 0.2}, roca = {0.28, 0.3, 0.22}, hueco = {0.06, 0.08, 0.04},
     cielo = {0.2, 0.28, 0.18}, borde = {0.55, 0.7, 0.3}, grav = 1, fric = 0.6, lava = 0, cuevas = 28, bono = 10, rico = 0.11, fav = 3, gas = 0.05,
     enemigos = {"baba", "bicho"}, txt = "LODO QUE RESBALA"},
    {nombre = "MARTE",     base = 1, tierra = {0.75, 0.32, 0.18}, roca = {0.55, 0.25, 0.16}, hueco = {0.2, 0.06, 0.03},
     cielo = {0.6, 0.3, 0.2}, borde = {1, 0.6, 0.4}, grav = 0.65, fric = 1, lava = 0, cuevas = 18, bono = 16, rico = 0.12, fav = 7,
     enemigos = {"dron", "bicho"}, txt = "PLANETA ROJO: RUBIES"},
    {nombre = "SOMBRA",    base = 2, tierra = {0.3, 0.22, 0.4}, roca = {0.2, 0.15, 0.3}, hueco = {0.03, 0.02, 0.06},
     cielo = {0.03, 0.01, 0.08}, borde = {0.6, 0.4, 0.9}, grav = 0.55, fric = 1, lava = 0, cuevas = 32, bono = 28, rico = 0.12, fav = 9,
     enemigos = {"fantasma", "fantasma"}, txt = "OSCURO Y CON FANTASMAS"},
    {nombre = "TUNDRA",    base = 3, tierra = {0.85, 0.9, 0.95}, roca = {0.55, 0.62, 0.7}, hueco = {0.12, 0.15, 0.22},
     cielo = {0.55, 0.65, 0.8}, borde = {1, 1, 1}, grav = 1, fric = 0.3, lava = 0, cuevas = 20, bono = 12, rico = 0.11, fav = 5, hielo = true,
     enemigos = {"bicho", "fantasma"}, txt = "HIELO Y VIENTO FRIO"},
    {nombre = "ARCOIRIS",  base = 6, tierra = {0.7, 0.5, 0.95}, roca = {0.45, 0.6, 0.95}, hueco = {0.12, 0.06, 0.2},
     cielo = {0.45, 0.25, 0.6}, borde = {1, 0.85, 0.3}, grav = 0.8, fric = 1, lava = 0, cuevas = 26, bono = 35, rico = 0.17, fav = 10,
     enemigos = {"fantasma", "dron"}, txt = "RARISIMO: GALAXITA"},
    {nombre = "LUNA DE ORO", base = 5, tierra = {0.85, 0.7, 0.25}, roca = {0.65, 0.5, 0.18}, hueco = {0.15, 0.1, 0.02},
     cielo = {0.05, 0.04, 0.02}, borde = {1, 0.92, 0.45}, grav = 0.5, fric = 1, lava = 0, cuevas = 8, bono = 40, rico = 0.26, fav = 4,
     enemigos = {"dron"}, txt = "CHIQUITA Y DE ORO PURO"},
}
-- a cual de los 7 primeros se parece un planeta (para su dibujo y su forma)
local function B(pt) local P = PLANETAS[pt] return (P and P.base) or pt end
-- cuantos tipos de planeta pueden salir en un sector (empiezan 9 y salen 3 mas por sector)
-- local function tiposEnSector(s) return min(#PLANETAS, 9 + (s - 1) * 3) end   (antes)
local function tiposEnSector(s) return min(20, 9 + (s - 1) * 3) end   -- (galaxia doom) los planetas 21 a 25 solo salen en la GALAXIA DOOMSDAY

-- lo que hace cada cuadro: dureza (que tan lento se cava) y nec (fuerza de taladro que se necesita)
local CUADRO = {
    t = {dureza = 1, nec = 1},            -- tierra
    r = {dureza = 2, nec = 1},            -- roca
    h = {dureza = 1, nec = 1},            -- hielo (resbala)
    p = {dureza = 4, nec = 3},            -- roca dura
    d = {dureza = 5, nec = 5},            -- roca negra
    ["~"] = {dureza = 1, nec = 1},        -- lava: quema
    g = {dureza = 2, nec = 1},            -- roca con gas: explota
    c = {dureza = 1, nec = 1},            -- caja con gema rara
    n = {dureza = 3, nec = 1},            -- nucleo del planeta
    b = {dureza = 99, nec = 99},          -- roca del fondo: no se rompe
    x = {dureza = 6, nec = 7},            -- (idea de Maximo) ROCA DE MAGMA: lo mas duro, hasta abajo de los planetas GIGANTES
}
for i, m in ipairs(MIN) do CUADRO[MINCH[i]] = {dureza = min(5, 1 + floor((i - 1) / 2)), nec = m.nec, mineral = i} end

local MEJORAS = {
    {id = "taladro",   nombre = "TALADRO",   precios = {0, 150, 500, 1500, 4000, 9000, 20000, 45000},
     val = {1, 2, 3, 4, 5, 6, 7, 8}, txt = "CAVA MAS RAPIDO Y ROMPE ROCAS MAS DURAS", fmt = "FUERZA %d"},
    {id = "bodega",    nombre = "BODEGA",    precios = {0, 100, 350, 1000, 2500, 6000, 12000, 25000, 50000, 100000},
     val = {10, 15, 22, 30, 40, 55, 75, 100, 130, 170}, txt = "CARGA MAS MINERALES", fmt = "%d COSAS",
     nombres = {"CAJITA", "CAJA", "BODEGA", "BODEGA GRANDE", "SUPER BODEGA", "CONTENEDOR", "MEGA CONTENEDOR", "BAUL ESTELAR", "BOVEDA", "HOYO NEGRO"}},
    {id = "tanque",    nombre = "TANQUE",    precios = {0, 120, 400, 1200, 3500, 8000, 18000, 40000},
     val = {15, 21, 29, 39, 52, 68, 90, 120}, txt = "MAS GASOLINA PARA BAJAR MAS", fmt = "%d LITROS"},
    {id = "blindaje",  nombre = "BLINDAJE",  precios = {0, 150, 500, 1500, 4000, 9000, 20000, 45000},
     val = {30, 42, 58, 78, 100, 130, 170, 220}, txt = "MAS VIDA PARA EL ROBOT Y PARA LA NAVE", fmt = "%d DE VIDA"},
    {id = "propulsor", nombre = "PROPULSOR", precios = {0, 120, 450, 1400, 4000, 10000},
     val = {60, 70, 82, 95, 110, 125}, txt = "EL ROBOT VUELA MAS RAPIDO EN LA MINA", fmt = "VELOCIDAD %d"},
    {id = "motor",     nombre = "MOTOR",     precios = {0, 200, 700, 2000, 5500, 13000},
     val = {70, 80, 90, 100, 112, 125}, txt = "TU NAVE SE MUEVE MAS RAPIDO EN LOS VIAJES", fmt = "VELOCIDAD %d"},
    {id = "iman",      nombre = "IMAN",      precios = {0, 250, 900, 2500, 7000},
     val = {8, 20, 32, 45, 60}, txt = "LA NAVE JALA SOLITA LAS MONEDAS Y PREMIOS", fmt = "ALCANCE %d"},
    -- (idea de Maximo) SUERTE: minerales dobles y cofres mejores
    {id = "suerte",    nombre = "SUERTE",    precios = {0, 300, 1000, 3000, 8000, 18000, 40000, 80000},
     val = {0, 3, 6, 9, 12, 15, 18, 21}, txt = "A VECES SACAS EL MINERAL DOBLE Y LOS COFRES SALEN MEJORES", fmt = "%d%% DE SUERTE"},
}
-- (idea de Maximo) TODAS LAS MEJORAS HASTA EL NIVEL 100
do
    -- local SUBE = {taladro = 0, bodega = 5, tanque = 4, blindaje = 6, propulsor = 0.5, motor = 0.5, iman = 1}   (antes)
    local SUBE = {taladro = 0, bodega = 5, tanque = 4, blindaje = 6, propulsor = 0.5, motor = 0.5, iman = 1, suerte = 0.4}
    for _, m in ipairs(MEJORAS) do
        local n0, v0, p0 = #m.val, m.val[#m.val], m.precios[#m.precios]
        for lv = n0 + 1, 100 do
            local k = lv - n0
            if m.id == "taladro" then m.val[lv] = 8 + floor((lv - 8) / 15)   -- fuerza sube despacito (max 14); tambien cava mas rapido
            else m.val[lv] = v0 + floor(k * SUBE[m.id]) end
            m.precios[lv] = floor(p0 * (1 + 0.3 * k) / 50) * 50
            if m.nombres then m.nombres[lv] = m.nombres[n0] .. " " .. (k + 1) end
        end
    end
end
local function maxNivel(m) return #m.val end

-- PUNTAS DE TALADRO: se compran una vez; solo una puesta a la vez
local PUNTAS = {
    {id = "normal",    nombre = "PUNTA NORMAL",    precio = 0,       col = {0.75, 0.75, 0.8}, txt = "LA DE SIEMPRE"},
    {id = "diamante",  nombre = "PUNTA DIAMANTE",  precio = 1500,    col = {0.6, 0.97, 1},    txt = "CAVA 40% MAS RAPIDO"},
    {id = "fuego",     nombre = "PUNTA DE FUEGO",  precio = 3000,    col = {1, 0.45, 0.1},    txt = "LA LAVA YA NO TE QUEMA AL CAVAR"},
    {id = "hielo",     nombre = "PUNTA DE HIELO",  precio = 4500,    col = {0.6, 0.85, 1},    txt = "CONGELA A LOS ENEMIGOS QUE TE TOCAN Y YA NO RESBALAS"},
    {id = "iman",      nombre = "PUNTA IMAN",      precio = 6000,    col = {1, 0.2, 0.3},     txt = "JALA LOS MINERALES QUE ESTAN PEGADITOS"},
    {id = "turbo",     nombre = "PUNTA TURBO",     precio = 7000,    col = {0.3, 1, 0.5},     txt = "GASTA LA MITAD DE GASOLINA AL CAVAR"},
    {id = "ancha",     nombre = "PUNTA ANCHA",     precio = 9000,    col = {1, 0.85, 0.15},   txt = "CAVA 3 CUADROS DE ANCHO HACIA ABAJO"},
    {id = "laser",     nombre = "PUNTA LASER",     precio = 20000,   col = {0.85, 0.4, 1},    txt = "DOBLE DE RAPIDO, +1 DE FUERZA Y VENCE A LOS ENEMIGOS"},
    {id = "galactica", nombre = "PUNTA GALACTICA", precio = 150000,  col = {1, 1, 1}, arcoiris = true, txt = "DIVINA: TODOS LOS PODERES JUNTOS"},
    {id = "supernova", nombre = "PUNTA SUPERNOVA", precio = 1000000, col = {1, 0.95, 0.6}, txt = "LA ULTIMA: TODOS LOS PODERES, +3 DE FUERZA Y SUPER RAPIDA"},
    {id = "meteoro",   nombre = "PUNTA METEORO",   cofre = true,     col = {1, 0.5, 0.2},     txt = "SOLO EN COFRES: FUEGO, IMAN Y LASER, +2 DE FUERZA"},
}
local PODERES = {
    fuego = {fuego = true, galactica = true, supernova = true, meteoro = true},
    hielo = {hielo = true, galactica = true, supernova = true},
    iman  = {iman = true, galactica = true, supernova = true, meteoro = true},
    turbo = {turbo = true, galactica = true, supernova = true},
    ancha = {ancha = true, galactica = true, supernova = true},
    laser = {laser = true, galactica = true, supernova = true, meteoro = true},
}
local RAPIDEZ_PUNTA = {diamante = 0.6, fuego = 0.9, laser = 0.5, galactica = 0.35, supernova = 0.18, meteoro = 0.4}
local FUERZA_PUNTA = {laser = 1, galactica = 2, supernova = 3, meteoro = 2}
local function puntaInfo(id) for i, p in ipairs(PUNTAS) do if p.id == id then return p, i end end return PUNTAS[1], 1 end

-- ARMAS de la nave: se compran y luego se mejoran hasta el nivel 5
local ARMAS = {
    {id = "blaster", nombre = "BLASTER",        precio = 0,     mejoras = {300, 900, 2500, 6000},          col = C.amarillo, txt = "DISPARO RAPIDO Y DERECHO. EN NIVEL 3 SON DOS"},
    {id = "abanico", nombre = "ABANICO",        precio = 800,   mejoras = {1000, 2800, 7000, 15000},       col = C.naranja,  txt = "VARIOS DISPAROS EN FORMA DE ABANICO"},
    {id = "laser",   nombre = "LASER",          precio = 2500,  mejoras = {2500, 6000, 14000, 30000},      col = C.cian,     txt = "RAYOS RAPIDISIMOS QUE ATRAVIESAN TODO"},
    {id = "misiles", nombre = "MISILES",        precio = 5000,  mejoras = {4000, 10000, 22000, 45000},     col = C.rojo,     txt = "BUSCAN SOLITOS AL ENEMIGO MAS CERCANO"},
    {id = "onda",    nombre = "ONDA",           precio = 9000,  mejoras = {6000, 15000, 32000, 60000},     col = C.verde,    txt = "ONDAS QUE SE MUEVEN Y ATRAVIESAN"},
    {id = "plasma",  nombre = "PLASMA ESTELAR", precio = 60000, mejoras = {40000, 90000, 180000, 350000}, col = C.morado,   txt = "LA MAS FUERTE: BOLAS GIGANTES QUE ATRAVIESAN"},
}

-- NAVES: formas y colores distintos, cada una con su ventaja
local NAVES = {
    {id = "exploradora", nombre = "EXPLORADORA",      precio = 0,      forma = 1, vel = 1,    vida = 1,    dmg = 1,
     pal = {a = {0.85, 0.88, 0.95}, b = {0.25, 0.5, 1}, c = {0.3, 0.95, 1}, w = {1, 1, 1}, e = {1, 0.6, 0.1}}, txt = "TU PRIMERA NAVE. LISTA PARA TODO"},
    {id = "abeja",       nombre = "ABEJA",            precio = 1500,   forma = 2, vel = 1.1,  vida = 1,    dmg = 1,
     pal = {a = {1, 0.85, 0.15}, b = {0.15, 0.13, 0.1}, c = {0.6, 0.9, 1}, w = {1, 1, 0.8}, e = {1, 0.5, 0.1}}, txt = "+10% DE VELOCIDAD"},
    {id = "tiburon",     nombre = "TIBURON",          precio = 4000,   forma = 3, vel = 1,    vida = 1.15, dmg = 1,
     pal = {a = {0.5, 0.6, 0.7}, b = {0.25, 0.3, 0.4}, c = {1, 0.3, 0.3}, w = {0.9, 0.95, 1}, e = {0.3, 0.8, 1}}, txt = "+15% DE VIDA"},
    {id = "cometa",      nombre = "COMETA",           precio = 8000,   forma = 1, vel = 1.2,  vida = 1,    dmg = 1,
     pal = {a = {1, 0.45, 0.2}, b = {0.8, 0.15, 0.15}, c = {1, 0.95, 0.5}, w = {1, 1, 0.8}, e = {1, 0.9, 0.3}}, txt = "+20% DE VELOCIDAD"},
    {id = "fenix",       nombre = "FENIX",            precio = 20000,  forma = 4, vel = 1.05, vida = 1.1,  dmg = 1.1, cura = true,
     pal = {a = {1, 0.35, 0.15}, b = {1, 0.75, 0.1}, c = {1, 1, 0.7}, w = {1, 1, 1}, e = {1, 0.4, 0.1}}, txt = "SE REPARA SOLITA POCO A POCO"},
    {id = "dragon",      nombre = "DRAGON ESTELAR",   precio = 60000,  forma = 3, vel = 1.15, vida = 1.25, dmg = 1.2,
     pal = {a = {0.2, 0.75, 0.35}, b = {0.1, 0.4, 0.2}, c = {1, 0.85, 0.1}, w = {0.7, 1, 0.7}, e = {0.5, 1, 0.3}}, txt = "+25% VIDA, +15% VELOCIDAD Y +20% DE DANO"},
    {id = "corona",      nombre = "CORONA GALACTICA", precio = 250000, forma = 4, vel = 1.25, vida = 1.4,  dmg = 1.4, cura = true,
     pal = {a = {1, 0.85, 0.3}, b = {0.6, 0.3, 1}, c = {1, 1, 1}, w = {1, 1, 0.9}, e = {1, 0.3, 0.9}}, txt = "LA MEJOR: MAS VIDA, VELOCIDAD, DANO Y SE REPARA"},
    {id = "fugaz",       nombre = "ESTRELLA FUGAZ",   cofre = true,    forma = 2, vel = 1.35, vida = 1.2,  dmg = 1.3, cura = true,
     pal = {a = {0.95, 0.95, 1}, b = {0.3, 0.9, 1}, c = {1, 0.4, 0.8}, w = {1, 1, 1}, e = {0.5, 1, 1}}, txt = "SOLO EN COFRES: LA MAS RAPIDA, +30% DANO Y SE REPARA"},
}

-- COFRES: se abren con LLAVES. Las llaves se ganan en el NUCLEO de los planetas,
-- al minar un planeta casi completo y al vencer a los jefes.
local RAREZAS = {
    {nombre = "COMUN",      llaves = 1, col = {0.75, 0.75, 0.8}},
    {nombre = "RARO",       llaves = 2, col = {0.3, 0.6, 1}},
    {nombre = "EPICO",      llaves = 4, col = {0.75, 0.4, 1}},
    {nombre = "LEGENDARIO", llaves = 8, col = {1, 0.85, 0.2}},
}

-- enemigos de cada ruta: cada tipo de planeta tiene sus propios enemigos en el viaje
local REGION = {
    {"zumbador", "zigzag", "roca"},          -- ROCOSO
    {"satelite", "zumbador", "roca"},        -- LUNA
    {"copo", "zigzag", "copo"},              -- HIELO
    {"llamarada", "tirador", "llamarada"},   -- LAVA
    {"roca", "pirata", "roca"},              -- ASTEROIDE
    {"medusa", "zigzag", "medusa"},          -- CRISTAL
    {"escupidor", "rebote", "zumbador"},     -- ALIEN
    {"roca", "zumbador", "tirador"},         -- DESIERTO
    {"medusa", "copo", "zigzag"},            -- OCEANO
    {"llamarada", "llamarada", "kamikaze"},  -- VOLCAN
    {"escupidor", "escupidor", "rebote"},    -- TOXICO
    {"satelite", "tirador", "pirata"},       -- METAL
    {"escupidor", "zumbador", "zigzag"},     -- SELVA
    {"rebote", "medusa", "zumbador"},        -- DULCE
    {"escupidor", "rebote", "roca"},         -- PANTANO
    {"roca", "pirata", "llamarada"},         -- MARTE
    {"medusa", "kamikaze", "zigzag"},        -- SOMBRA
    {"copo", "copo", "satelite"},            -- TUNDRA
    {"medusa", "rebote", "kamikaze"},        -- ARCOIRIS
    {"pirata", "roca", "pirata"},            -- LUNA DE ORO
}
local NOMBRE_ENE = {zumbador = "ZUMBADORES", zigzag = "ZIGZAGS", roca = "ASTEROIDES", satelite = "SATELITES", copo = "COPOS DE HIELO",
    llamarada = "LLAMARADAS", pirata = "PIRATAS", medusa = "MEDUSAS", escupidor = "ESCUPIDORES", rebote = "REBOTADORES",
    tirador = "PLATILLOS", kamikaze = "KAMIKAZES"}

local OBJETOS = {
    {id = "bomba",     nombre = "BOMBA",     precio = 150, max = 5, txt = "B EN EL VIAJE: BORRA LAS BALAS Y LASTIMA A TODOS"},
    {id = "dinamita",  nombre = "DINAMITA",  precio = 60,  max = 9, txt = "B EN LA MINA: EXPLOTA LO QUE ESTA ALREDEDOR"},
    {id = "teleporte", nombre = "TELEPORTE", precio = 120, max = 5, txt = "X EN LA MINA: REGRESAS A TU NAVE"},
    {id = "botiquin",  nombre = "BOTIQUIN",  precio = 150, max = 5, txt = "L1 EN LA MINA: RECUPERAS TODA LA VIDA"},
    {id = "bidon",     nombre = "BIDON",     precio = 100, max = 5, txt = "R1 EN LA MINA: LLENA MEDIO TANQUE DE GASOLINA"},
    -- (idea de Maximo: mas objetos) estos se usan SOLOS, sin boton
    {id = "escudo",    nombre = "ESCUDO",    precio = 250, max = 5, txt = "SE USA SOLO: TE SALVA DE UN GOLPE EN LA MINA"},
    {id = "seguro",    nombre = "SEGURO DE CARGA", precio = 400, max = 3, txt = "SE USA SOLO: SI TE RESCATAN O EXPLOTAS NO PIERDES LA CARGA"},
    {id = "reloj",     nombre = "RELOJ CUANTICO", precio = 500, max = 3, txt = "SE USA SOLO: +20 SEGUNDOS PARA ESCAPAR DE UN PLANETA QUE VA A EXPLOTAR"},
    -- (idea de Maximo) PUESTO DE AVANZADA: se arma en la mina y tarda 2 minutos
    {id = "puesto",    nombre = "PUESTO DE AVANZADA", precio = 1500, max = 3, txt = "START EN LA MINA: SE ARMA EN 2 MIN. AHI VENDES, LLENAS GAS Y VIDA"},
}
-- local OBJ_IDS = {"bomba", "dinamita", "teleporte", "botiquin", "bidon", "escudo", "seguro", "reloj"}   (antes)
local OBJ_IDS = {"bomba", "dinamita", "teleporte", "botiquin", "bidon", "escudo", "seguro", "reloj", "puesto"}
-- (idea de Maximo: mas personalizacion) GORROS para tu robot y ESTELAS para su cohete
local ESTILO = {
    {tipo = "gorro", id = "gorra",    nombre = "GORRA",            precio = 800,  txt = "UNA GORRA ROJA PARA TU ROBOT"},
    {tipo = "gorro", id = "antena",   nombre = "ANTENA DOBLE",     precio = 1200, txt = "DOS ANTENITAS QUE BRILLAN"},
    {tipo = "gorro", id = "mono",     nombre = "MONO ROSA",        precio = 1500, txt = "UN MONO ROSA MUY BONITO"},
    {tipo = "gorro", id = "cuernos",  nombre = "CUERNOS",          precio = 2500, txt = "CUERNOS DE DIABLITO"},
    {tipo = "gorro", id = "mago",     nombre = "SOMBRERO DE MAGO", precio = 4000, txt = "SOMBRERO AZUL CON ESTRELLA"},
    {tipo = "gorro", id = "corona",   nombre = "CORONA",           precio = 5000, txt = "CORONA DE ORO DE REY MINERO"},
    {tipo = "gorro", id = "vikingo",  nombre = "CASCO VIKINGO",    precio = 6000, txt = "CASCO CON CUERNOS DE GUERRERO"},
    {tipo = "gorro", id = "aureola",  nombre = "AUREOLA",          precio = 9000, txt = "UN ARO DE LUZ SOBRE TU CABEZA"},
    {tipo = "gorro", id = "corrupta", nombre = "CORONA CORRUPTA",  curar = 5,     txt = "SE GANA CURANDO 5 PLANETAS CORRUPTOS"},
    {tipo = "estela", id = "azul",    nombre = "ESTELA AZUL",      precio = 1000, col = C.azul,  txt = "EL FUEGO DE TU COHETE SALE AZUL"},
    {tipo = "estela", id = "verde",   nombre = "ESTELA VERDE",     precio = 1000, col = C.verde, txt = "EL FUEGO DE TU COHETE SALE VERDE"},
    {tipo = "estela", id = "rosa",    nombre = "ESTELA ROSA",      precio = 1500, col = C.rosa,  txt = "EL FUEGO DE TU COHETE SALE ROSA"},
    {tipo = "estela", id = "morada",  nombre = "ESTELA MORADA",    precio = 2000, col = C.morado, txt = "EL FUEGO DE TU COHETE SALE MORADO"},
    {tipo = "estela", id = "arcoiris", nombre = "ESTELA ARCOIRIS", precio = 12000, arcoiris = true, txt = "EL FUEGO DE TU COHETE CAMBIA DE COLOR"},
    -- (ideas de Maximo) MAS PERSONALIZACION: gorros nuevos, PINTURA del robot y CARITAS
    {tipo = "gorro", id = "minero",   nombre = "CASCO DE MINERO",  precio = 2000, txt = "CASCO AMARILLO CON LAMPARA QUE ALUMBRA"},
    {tipo = "gorro", id = "vaquero",  nombre = "SOMBRERO VAQUERO", precio = 3000, txt = "YIJAA! SOMBRERO DE VAQUERO ESPACIAL"},
    {tipo = "gorro", id = "audifonos", nombre = "AUDIFONOS",       precio = 3500, txt = "PARA MINAR CON MUSICA"},
    {tipo = "gorro", id = "pirata",   nombre = "GORRO PIRATA",     precio = 4500, txt = "CON CALAVERA. ARR!"},
    {tipo = "gorro", id = "fiesta",   nombre = "GORRITO DE FIESTA", precio = 2500, txt = "UN CONO DE RAYITAS CON BOLITA"},
    {tipo = "pintura", id = "roja",    nombre = "PINTURA ROJA",     precio = 1500, col = {0.9, 0.2, 0.2},  txt = "PINTA TU ROBOT DE ROJO"},
    {tipo = "pintura", id = "azul",    nombre = "PINTURA AZUL",     precio = 1500, col = {0.25, 0.5, 1},   txt = "PINTA TU ROBOT DE AZUL"},
    {tipo = "pintura", id = "verde",   nombre = "PINTURA VERDE",    precio = 1500, col = {0.25, 0.8, 0.35}, txt = "PINTA TU ROBOT DE VERDE"},
    {tipo = "pintura", id = "rosa",    nombre = "PINTURA ROSA",     precio = 2000, col = {1, 0.5, 0.75},   txt = "PINTA TU ROBOT DE ROSA"},
    {tipo = "pintura", id = "morada",  nombre = "PINTURA MORADA",   precio = 2000, col = {0.6, 0.35, 0.95}, txt = "PINTA TU ROBOT DE MORADO"},
    {tipo = "pintura", id = "negra",   nombre = "PINTURA NEGRA",    precio = 3000, col = {0.25, 0.25, 0.32}, txt = "UN ROBOT NEGRO MUY ELEGANTE"},
    {tipo = "pintura", id = "dorada",  nombre = "PINTURA DORADA",   precio = 8000, col = {1, 0.8, 0.25},   txt = "UN ROBOT DE ORO QUE BRILLA"},
    {tipo = "pintura", id = "camuflaje", nombre = "CAMUFLAJE",      precio = 5000, col = {0.35, 0.55, 0.25}, camo = true, txt = "MANCHAS VERDES Y CAFES DE SOLDADO"},
    {tipo = "pintura", id = "arcoirisP", nombre = "PINTURA ARCOIRIS", precio = 15000, arcoiris = true, txt = "RAYAS DE COLORES QUE SE MUEVEN"},
    {tipo = "pintura", id = "antigua", nombre = "PINTURA ANTIGUA",  robot = 1, col = {0.62, 0.42, 0.22}, txt = "SE GANA VENCIENDO AL ROBOT EXCAVADOR ANTIGUO"},
    {tipo = "cara", id = "feliz",      nombre = "CARITA FELIZ",     precio = 500,  col = C.cian,  txt = "TU ROBOT SONRIE"},
    {tipo = "cara", id = "enojado",    nombre = "CARITA ENOJADA",   precio = 800,  col = C.rojo,  txt = "OJOS ROJOS DE ROBOT ENOJADO"},
    {tipo = "cara", id = "lentes",     nombre = "LENTES DE SOL",    precio = 1500, col = C.gris,  txt = "LENTES NEGROS MUY COOL"},
    {tipo = "cara", id = "corazones",  nombre = "OJOS DE CORAZON",  precio = 1200, col = C.rosa,  txt = "TU ROBOT ESTA ENAMORADO"},
    {tipo = "cara", id = "estrellas",  nombre = "OJOS DE ESTRELLA", precio = 2000, col = C.amarillo, txt = "OJOS QUE BRILLAN COMO ESTRELLAS"},
    {tipo = "cara", id = "dormido",    nombre = "CARITA DORMIDA",   precio = 1000, col = C.azul,  txt = "ZZZ... TU ROBOT TIENE SUENO"},
}
local Puesto, Gig, Taller = {}, {}, {}   -- (ideas de Maximo) PUESTOS DE AVANZADA y PLANETAS GIGANTES (al final)
local Corr = {}   -- planetas CORRUPTOS, explosiones y el AGUJERO NEGRO (se llena casi al final)

local JEFES = {
    {nombre = "ROCA GIGANTE",   col = {0.6, 0.5, 0.4}},
    {nombre = "PULPO ESTELAR",  col = {0.9, 0.3, 0.7}},
    {nombre = "NAVE NODRIZA",   col = {0.5, 0.6, 0.75}},
    {nombre = "OJO DE CRISTAL", col = {0.5, 0.9, 1}},
}

local MEDALLAS = {
    {id = "viaje",   nombre = "PRIMER VIAJE"},
    {id = "venta",   nombre = "PRIMERA VENTA"},
    {id = "gema",    nombre = "GEMA RARA"},
    {id = "nucleo",  nombre = "NUCLEO DE UN PLANETA"},
    {id = "jefe",    nombre = "VENCISTE A UN JEFE"},
    {id = "jefes4",  nombre = "VENCISTE A 4 JEFES"},
    {id = "s5",      nombre = "LLEGASTE AL SECTOR 5"},
    {id = "s10",     nombre = "LLEGASTE AL SECTOR 10"},
    {id = "s20",     nombre = "LLEGASTE AL SECTOR 20"},
    -- {id = "tipos",   nombre = "LOS 7 TIPOS DE PLANETA"},   (antes)
    {id = "tipos",   nombre = "LOS 20 TIPOS DE PLANETA"},
    {id = "rico",    nombre = "GANASTE $50000"},
    {id = "armas",   nombre = "TODAS LAS ARMAS"},
    {id = "galactica", nombre = "PUNTA GALACTICA"},
    {id = "corona",  nombre = "CORONA GALACTICA"},
    {id = "cofre",   nombre = "ABRISTE UN COFRE"},
    {id = "legendario", nombre = "COFRE LEGENDARIO"},
    {id = "cometa",  nombre = "MINASTE UN COMETA"},   -- (idea de Maximo)
    {id = "halley",  nombre = "NUCLEO DEL COMETA HALLEY"},
    {id = "curar",   nombre = "CURASTE UN PLANETA CORRUPTO"},   -- (idea de Maximo)
    {id = "boom",    nombre = "ESCAPASTE DE UNA EXPLOSION"},
    {id = "galaxia", nombre = "VIAJASTE A OTRA GALAXIA"},
}

-- ------------------------------------------------------------------ estado general
local G = {
    estado = "titulo", pausaDe = nil,
    menu = {titulo = 1, pausa = 1, tienda = 1, tab = 1, nave = 1, scroll = 0, confirmar = false},
    aviso = nil, temblor = 0, entrada = {}, forzar = nil, ayudas = {}, camY = 0,
    nodos = {}, sel = 1, venta = nil, rescate = nil, flash = 0,
    -- menu principal con pestanas (como el de Galaxia): foco en la "barra" de abajo o en el "contenido"
    lob = {tab = 3, foco = "contenido", cofreSel = 1, equipoSel = 1, ajusteSel = 1, modo = 1, scroll = 0, tienda = 1,
        confirmar = false, ayuda = false},
    cofre = nil,     -- cofre abriendose (animacion)
}
local parts, flotantes = {}, {}
local save
local mina = nil            -- el planeta donde estas minando
local minas = {}            -- planetas ya visitados en este sector (se queda lo que cavaste)
local j = {}                -- el robot minero
local nave = {}             -- la nave en los viajes
local viaje = nil           -- datos del viaje actual
local disparos, enemigos, balasE, premios = {}, {}, {}, {}
local Mina, V, Mapa, S, Dib = {}, {}, {}, {}, {}
local ESTRELLAS = {}

local function tienePoder(p) return PODERES[p][save.punta] == true end
local function naveInfo() return NAVES[save.nave] or NAVES[1] end
-- local function valorDe(id) for _, m in ipairs(MEJORAS) do if m.id == id then return m.val[save[id]] end end end   (antes)
local function valorDe(id)
    for _, m in ipairs(MEJORAS) do if m.id == id then
        local v = m.val[save[id]]
        -- perk ROBUSTO: mas vida
        if id == "blindaje" and save.perk == "robusto" then v = floor(v * (1 + 0.08 * ((save.perks or {}).robusto or 0))) end
        return v
    end end
end
local function vidaNave() return floor(valorDe("blindaje") * naveInfo().vida) end
local function cargaTotal() local n = 0 for i = 1, #MIN do n = n + (save.carga[i] or 0) end return n end
local function multSector() return 1 + (save.sector - 1) * 0.12 end
-- modo TRANQUILO: los enemigos pegan la mitad y sus balas van mas lento
-- local function modoDanio() return (save.modo == 2) and 0.5 or 1 end   (antes)
local function modoDanio() return (save.modo == 2) and 0.5 or ((save.modo == 3) and 1.6 or 1) end   -- 3: DIFICIL
-- local function precioMineral(i) return floor(MIN[i].val * multSector()) end   (antes)
-- local function precioMineral(i) return floor(MIN[i].val * multSector() * (1 + ((save.galaxia or 1) - 1) * 0.5)) end   (antes)
local function precioMineral(i)   -- + MODO DIFICIL (+50%) y el perk MINERO
    local extra = ((save.modo == 3) and 1.5 or 1) * (1 + ((save.perk == "minero") and 0.06 * ((save.perks or {}).minero or 0) or 0))
    return floor(MIN[i].val * multSector() * (1 + ((save.galaxia or 1) - 1) * 0.5) * extra)
end   -- cada GALAXIA nueva paga +50%

-- ------------------------------------------------------------------ avisos y efectos
local function avisar(txt, col, dur) G.aviso = {txt = txt, col = col or C.blanco, t = dur or 2, lineas = envolver(txt, 186)} end
local function flotar(txt, x, y, col)
    if #flotantes >= 12 then table.remove(flotantes, 1) end
    flotantes[#flotantes + 1] = {txt = txt, x = x, y = y, col = col or C.blanco, t = 1}
end
local function chispazo(x, y, n, cols)
    for k = 1, n do
        if #parts >= 120 then return end
        local a = rnd() * 6.283
        local v = 15 + rnd() * 45
        parts[#parts + 1] = {x = x, y = y, vx = cos(a) * v, vy = sin(a) * v - 15, vida = 0.35 + rnd() * 0.4, col = cols[rnd(1, #cols)]}
    end
end
local function limpiarEfectos()
    for i = #parts, 1, -1 do parts[i] = nil end
    for i = #flotantes, 1, -1 do flotantes[i] = nil end
end
local function quitar(lista, i) lista[i] = lista[#lista]; lista[#lista] = nil end

local function ayuda(id, txt)
    if G.ayudas[id] then return end
    G.ayudas[id] = true
    avisar(txt, C.cian, 4.5)
end

local function ganarLlaves(n, porque)
    save.llaves = min(9999, save.llaves + n)
    avisar(porque .. " +" .. n .. ((n == 1) and " LLAVE" or " LLAVES") .. "! ABRE COFRES EN EL MENU", C.amarillo, 3.5)
end

-- ------------------------------------------------------------------ guardado
local function porDefecto()
    local s = {dinero = 100, total = 0, sonido = true, sector = 1, record = 1, nodo = 1, semilla = os.time() % 100000,
        gemas = 0, jefes = 0, viajes = 0, carga = {}, puntas = {normal = true}, punta = "normal",
        armas = {1, 0, 0, 0, 0, 0}, arma = 1, naves = {true}, nave = 1,
        bomba = 1, dinamita = 2, teleporte = 1, botiquin = 1, bidon = 1,
        llaves = 1, cofres = 0, modo = 1, musica = true,
        medallas = {}, tipos = {}, visitados = {}, nucleos = {}, minados = {}, cometaDia = 0,
        escudo = 0, seguro = 0, reloj = 0, estilos = {}, gorro = 0, estela = 0, pintura = 0, cara = 0, curados = 0,
        corr = {}, corrSector = 0, destruidos = {}, galaxia = 1, agujeroMes = 0,
        puesto = 0, puestos = {}, puestosDe = 0, almacen = {}, fab = {}, horno = false, robots = ";", robotsVencidos = 0, perks = {}, perk = "ninguno", cofresMina = ";", cofresMinaDe = 0, rep = {}, armasMina = {espada = true}, armaMina = "espada", autoDisparo = true, novedad = 0}
    for _, m in ipairs(MEJORAS) do s[m.id] = 1 end
    s.doomsday = 0   -- (3.0) cuantos DOOMSDAY sobreviviste
    s.doomsita = 0   -- (3.0) el mineral del DOOMSDAY
    s.doomClave = 0  -- (3.0) donde esta el PLANETA DOOMSDAY (galaxia, sector y planeta)
    return s
end

local function entero(v, a, b, def)
    if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return def end
    return max(a, min(b, floor(v)))
end

local function bits(t, n) local r = {} for i = 1, n do r[i] = t[i] and "1" or "0" end return table.concat(r) end
local function leerBits(s, n) local t = {} if type(s) == "string" then for i = 1, n do t[i] = s:sub(i, i) == "1" end end return t end

local function guardar()
    if not save then return end
    -- (galaxia doom) dentro de la GALAXIA DOOMSDAY se guarda la partida normal (lo de la galaxia doom va aparte, en gd...)
    local GD = Taller and Taller.GD
    if GD and GD.activo and GD.otro and not GD.guardando then
        GD.guardando = true
        GD.datos().nodo = save.nodo
        GD.cambiar()
        local ok, err = pcall(guardar)
        GD.cambiar()
        GD.guardando = false
        if not ok then error(err) end
        return
    end
    local partes = {"return {"}
    local function poner(k, v)
        if type(v) == "string" then partes[#partes + 1] = k .. "=" .. string.format("%q", v) .. ","
        else partes[#partes + 1] = k .. "=" .. tostring(v) .. "," end
    end
    for _, k in ipairs({"dinero", "total", "sonido", "sector", "record", "nodo", "semilla", "gemas", "jefes", "viajes",
        "arma", "nave", "bomba", "dinamita", "teleporte", "botiquin", "bidon", "llaves", "cofres", "modo", "musica",
        "escudo", "seguro", "reloj", "gorro", "estela", "pintura", "cara", "curados", "corrSector", "galaxia", "agujeroMes",
        "puesto", "puestosDe"}) do poner(k, save[k]) end
    -- (idea de Maximo) los PUESTOS DE AVANZADA: planeta:columna:fila:hora en que quedan listos
    local pz = {}
    for _, q in ipairs(save.puestos or {}) do pz[#pz + 1] = q.i .. ":" .. q.c .. ":" .. q.r .. ":" .. q.fin end
    poner("puestos", table.concat(pz, ";"))
    -- (idea de Maximo) el TALLER: minerales guardados y taladros fabricados
    local al = {}
    for i = 1, #MIN do al[i] = tostring(save.almacen[i] or 0) end
    poner("almacen", table.concat(al, ","))
    poner("fab", bits(save.fab, #MIN))
    poner("horno", save.horno and true or false)
    poner("robots", save.robots or ";")
    poner("robotsVencidos", save.robotsVencidos or 0)
    -- (idea de Maximo) PERKS: "llavero:2;suerte:1"
    local pk = {}
    for id, nv in pairs(save.perks or {}) do pk[#pk + 1] = id .. ":" .. nv end
    table.sort(pk)
    poner("perks", table.concat(pk, ";"))
    poner("perk", save.perk or "ninguno")
    poner("cofresMina", save.cofresMina or ";")
    poner("cofresMinaDe", save.cofresMinaDe or 0)
    -- (idea de Maximo) lo REPETIDO de los cofres: "punta:fuego=2;nave:3=1"
    local rp = {}
    for k, v in pairs(save.rep or {}) do rp[#rp + 1] = k .. "=" .. v end
    table.sort(rp)
    poner("rep", table.concat(rp, ";"))
    local am = {}
    for _, a in ipairs(Taller.AR.MINA) do if save.armasMina[a.id] then am[#am + 1] = a.id end end
    poner("armasMina", table.concat(am, ","))
    poner("armaMina", save.armaMina or "espada")
    poner("autoDisparo", save.autoDisparo and true or false)
    poner("novedad", save.novedad or 0)
    poner("doomsday", save.doomsday or 0)   -- (3.0)
    poner("doomsita", save.doomsita or 0)   -- (3.0)
    poner("doomClave", save.doomClave or 0)   -- (3.0)
    poner("estilos", bits(save.estilos, #ESTILO))
    poner("destruidos", bits(save.destruidos, 12))
    local cr = {}
    for i = 1, 12 do cr[i] = tostring(save.corr[i] or 0) end
    poner("corr", table.concat(cr))
    -- (idea del papa de Maximo) el PORCENTAJE de corrupcion de cada planeta y el NIVEL de las armas del robot (con gemas)
    local cp = {}
    for i = 1, 12 do cp[i] = tostring(floor((save.corrPct or {})[i] or 0)) end
    poner("corrPct", table.concat(cp, ","))
    local an = {}
    for id, nv in pairs(save.armaNv or {}) do an[#an + 1] = id .. ":" .. nv end
    table.sort(an)
    poner("armaNv", table.concat(an, ";"))
    for _, m in ipairs(MEJORAS) do poner(m.id, save[m.id]) end
    local pt = {}
    for i, p in ipairs(PUNTAS) do pt[i] = save.puntas[p.id] and "1" or "0" end
    poner("puntas", table.concat(pt))
    local _, ip = puntaInfo(save.punta)
    poner("punta", ip)
    local ar = {}
    for i = 1, #ARMAS do ar[i] = tostring(save.armas[i] or 0) end
    poner("armas", table.concat(ar))
    poner("naves", bits(save.naves, #NAVES))
    local cg = {}
    for i = 1, #MIN do cg[i] = tostring(save.carga[i] or 0) end
    poner("carga", table.concat(cg, ","))
    poner("medallas", bits(save.medallas, #MEDALLAS))
    poner("tipos", bits(save.tipos, #PLANETAS))
    poner("visitados", bits(save.visitados, 10))
    poner("nucleos", bits(save.nucleos, 10))
    poner("cometaDia", save.cometaDia or 0)   -- (el COMETA de que dia ya estaba en el mapa)
    poner("minados", bits(save.minados, 10))
    if Taller and Taller.GD and Taller.GD.poner then Taller.GD.poner(poner) end   -- (galaxia doom)
    partes[#partes + 1] = "}"
    love.filesystem.write("partida.lua", table.concat(partes))
end

local function cargarGuardado()
    save = porDefecto()
    local ok, d = false, nil
    if love.filesystem.getInfo("partida.lua") then
        ok, d = pcall(function()
            local f = love.filesystem.load("partida.lua")
            setfenv(f, {})          -- el archivo no puede tocar nada del juego
            return f()
        end)
    end
    if not (ok and type(d) == "table") then return end
    -- save.dinero = entero(d.dinero, 0, 99999999, 100)   (antes)
    -- save.total = entero(d.total, 0, 999999999, 0)   (antes)
    save.dinero = entero(d.dinero, 0, 999000000000000, 100)   -- (idea de Maximo) tope de dinero como en EXCAVABOT
    save.total = entero(d.total, 0, 999000000000000, 0)
    if type(d.sonido) == "boolean" then save.sonido = d.sonido end
    save.sector = entero(d.sector, 1, 999, 1)
    save.record = entero(d.record, save.sector, 999, save.sector)
    save.nodo = entero(d.nodo, 1, 10, 1)
    save.semilla = entero(d.semilla, 0, 99999999, save.semilla)
    save.gemas = entero(d.gemas, 0, 999999, 0)
    save.jefes = entero(d.jefes, 0, 9999, 0)
    save.viajes = entero(d.viajes, 0, 9999999, 0)
    -- for _, k in ipairs({"bomba", "dinamita", "teleporte", "botiquin", "bidon"}) do   (antes)
    for _, k in ipairs(OBJ_IDS) do
        for _, o in ipairs(OBJETOS) do if o.id == k then save[k] = entero(d[k], 0, o.max, save[k]) end end
    end
    save.estilos = leerBits(d.estilos, #ESTILO)
    save.gorro = entero(d.gorro, 0, #ESTILO, 0)
    save.estela = entero(d.estela, 0, #ESTILO, 0)
    save.pintura = entero(d.pintura, 0, #ESTILO, 0)   -- (idea de Maximo) pintura y carita del robot
    save.cara = entero(d.cara, 0, #ESTILO, 0)
    save.curados = entero(d.curados, 0, 99999, 0)
    save.corrSector = entero(d.corrSector, 0, 999, 0)
    save.galaxia = entero(d.galaxia, 1, 99, 1)
    save.agujeroMes = entero(d.agujeroMes, 0, 999999, 0)
    save.puestosDe = entero(d.puestosDe, 0, 99999999, 0)
    save.almacen = {}
    if type(d.almacen) == "string" then
        local i = 0
        for v in d.almacen:gmatch("%d+") do i = i + 1; if i <= #MIN then save.almacen[i] = entero(tonumber(v), 0, 999, 0) end end
    end
    save.fab = leerBits(d.fab, #MIN)
    save.horno = (d.horno == true)
    save.robots = (type(d.robots) == "string" and #d.robots < 4000 and d.robots:match("^[%d:;]*$")) and d.robots or ";"
    save.robotsVencidos = entero(d.robotsVencidos, 0, 99999, 0)
    save.perks = {}
    if type(d.perks) == "string" then
        for id, nv in d.perks:gmatch("(%a+):(%d+)") do if Taller.P.INFO[id] then save.perks[id] = entero(tonumber(nv), 1, Taller.P.MAX, 1) end end
    end
    save.perk = (type(d.perk) == "string" and save.perks[d.perk]) and d.perk or "ninguno"
    save.cofresMina = (type(d.cofresMina) == "string" and #d.cofresMina < 4000 and d.cofresMina:match("^[%d:;]*$")) and d.cofresMina or ";"
    save.cofresMinaDe = entero(d.cofresMinaDe, 0, 99999999, 0)
    save.rep = {}
    if type(d.rep) == "string" and #d.rep < 4000 then
        for k, v in d.rep:gmatch("([%a]+:[%w]+)=(%d+)") do save.rep[k] = entero(tonumber(v), 0, 99999, 0) end
    end
    save.armasMina = {espada = true}
    if type(d.armasMina) == "string" then
        for id in d.armasMina:gmatch("[%a]+") do for _, a in ipairs(Taller.AR.MINA) do if a.id == id then save.armasMina[id] = true end end end
    end
    save.armaMina = (type(d.armaMina) == "string" and save.armasMina[d.armaMina]) and d.armaMina or "espada"
    if type(d.autoDisparo) == "boolean" then save.autoDisparo = d.autoDisparo else save.autoDisparo = true end
    save.novedad = entero(d.novedad, 0, 9999, 0)
    save.doomsday = entero(d.doomsday, 0, 99999, 0)   -- (3.0) si la partida es vieja, empieza en 0
    save.doomsita = entero(d.doomsita, 0, 99999, 0)   -- (3.0)
    save.doomClave = entero(d.doomClave, 0, 999999999, 0)   -- (3.0)
    save.puestos = {}
    if type(d.puestos) == "string" then
        for i, c, r, fin in d.puestos:gmatch("(%d+):(%d+):(%d+):(%d+)") do
            if #save.puestos < 30 then save.puestos[#save.puestos + 1] = {i = tonumber(i), c = tonumber(c), r = tonumber(r), fin = tonumber(fin)} end
        end
    end
    save.destruidos = leerBits(d.destruidos, 12)
    if type(d.corr) == "string" then for i = 1, 12 do save.corr[i] = entero(tonumber(d.corr:sub(i, i)), 0, 2, 0) end end
    save.corrPct = {}
    if type(d.corrPct) == "string" then
        local i = 0
        for v in d.corrPct:gmatch("[^,]+") do i = i + 1; if i <= 12 then local x = entero(tonumber(v), 0, 100, 0); if x > 0 then save.corrPct[i] = x end end end
    end
    save.armaNv = {}
    if type(d.armaNv) == "string" then
        for id, nv in d.armaNv:gmatch("([%a]+):(%d+)") do save.armaNv[id] = entero(tonumber(nv), 1, 100, 1) end
    end
    for _, m in ipairs(MEJORAS) do save[m.id] = entero(d[m.id], 1, maxNivel(m), 1) end
    if type(d.puntas) == "string" then
        for i, p in ipairs(PUNTAS) do if d.puntas:sub(i, i) == "1" then save.puntas[p.id] = true end end
    end
    local ip = entero(d.punta, 1, #PUNTAS, 1)
    if save.puntas[PUNTAS[ip].id] then save.punta = PUNTAS[ip].id end
    if type(d.armas) == "string" then
        for i = 1, #ARMAS do save.armas[i] = entero(tonumber(d.armas:sub(i, i)), 0, 5, 0) end
    end
    save.armas[1] = max(1, save.armas[1])
    save.arma = entero(d.arma, 1, #ARMAS, 1)
    if save.armas[save.arma] < 1 then save.arma = 1 end
    save.naves = leerBits(d.naves, #NAVES); save.naves[1] = true
    save.nave = entero(d.nave, 1, #NAVES, 1)
    if not save.naves[save.nave] then save.nave = 1 end
    if type(d.carga) == "string" then
        local i = 0
        for v in d.carga:gmatch("%d+") do i = i + 1; if i <= #MIN then save.carga[i] = entero(tonumber(v), 0, 999, 0) end end
    end
    save.medallas = leerBits(d.medallas, #MEDALLAS)
    save.tipos = leerBits(d.tipos, #PLANETAS)
    save.visitados = leerBits(d.visitados, 10)
    save.nucleos = leerBits(d.nucleos, 10)
    save.cometaDia = entero(d.cometaDia, 0, 99999999, 0)
    save.minados = leerBits(d.minados, 10)
    save.llaves = entero(d.llaves, 0, 9999, 0)
    save.cofres = entero(d.cofres, 0, 9999999, 0)
    -- save.modo = entero(d.modo, 1, 2, 1)   (antes)
    save.modo = entero(d.modo, 1, 3, 1)   -- 3: MODO DIFICIL
    if type(d.musica) == "boolean" then save.musica = d.musica end
    if Taller and Taller.GD then Taller.GD.leer(d) end   -- (galaxia doom) partidas viejas: todo empieza normal
end

local function medalla(id)
    for i, m in ipairs(MEDALLAS) do
        if m.id == id and not save.medallas[i] then
            save.medallas[i] = true
            -- avisar("MEDALLA NUEVA: " .. m.nombre .. "!", C.amarillo, 3)   (antes)
            -- sonar(SFX.gema)   (antes)
            -- (logros) si la medalla tambien es LOGRO sale solo el cartel del logro (sin aviso doble)
            if not (Taller.LGX and Taller.LGX.medalla(id)) then
                avisar("MEDALLA NUEVA: " .. m.nombre .. "!", C.amarillo, 3)
                sonar(SFX.gema)
            end
        end
    end
end

local function revisarMedallas()
    -- if save.sector >= 5 then medalla("s5") end   (antes)
    -- if save.sector >= 10 then medalla("s10") end   (antes)
    -- if save.sector >= 20 then medalla("s20") end   (antes)
    -- (galaxia doom) en la GALAXIA DOOMSDAY cuenta el sector de tu galaxia normal
    local sec = (Taller.GD and Taller.GD.activo and Taller.GD.otro) and Taller.GD.otro.sector or save.sector
    if sec >= 5 then medalla("s5") end
    if sec >= 10 then medalla("s10") end
    if sec >= 20 then medalla("s20") end
    if save.total >= 50000 then medalla("rico") end
    if save.jefes >= 1 then medalla("jefe") end
    if save.jefes >= 4 then medalla("jefes4") end
    local n = 0
    -- for i = 1, #PLANETAS do if save.tipos[i] then n = n + 1 end end   (antes)
    -- if n >= #PLANETAS then medalla("tipos") end   (antes)
    for i = 1, 20 do if save.tipos[i] then n = n + 1 end end   -- (galaxia doom) los 20 de la galaxia normal
    if n >= 20 then medalla("tipos") end
    local todas = true
    for i = 1, #ARMAS do if (save.armas[i] or 0) < 1 then todas = false end end
    if todas then medalla("armas") end
    if save.puntas.galactica then medalla("galactica") end
    if save.naves[7] then medalla("corona") end
end

-- ------------------------------------------------------------------ dibujos que se hacen una vez al empezar
-- naves en pixeles: a cuerpo, b alas, c cabina, w brillo, e motor
local FORMAS = {
    {".....w.....", "....waw....", "....aca....", "...aacaa...", "...aaaaa...", "..baaaaab..",
     ".bbaaaaabb.", "bbbaabaabbb", "bb.aabaa.bb", "b...aaa...b", "....e.e...."},
    {"...........", "....www....", "...wcccw...", "..bacccab..", ".bbaaaaabb.", "bbbabababbb",
     ".bbaaaaabb.", "..babbbab..", "...aaaaa...", "....a.a....", "....e.e...."},
    {".....a.....", ".....a.....", "....aca....", "....aca....", "b..aaaaa..b", "bb.aaaaa.bb",
     "bbbaaaaabbb", "bbbbaaabbbb", "b..baaab..b", "....bab....", "....e.e...."},
    {"b....w....b", "bb..waw..bb", ".bb.aca.bb.", ".bbaacaabb.", "..baaaaab..", "...aaaaa...",
     "..baaaaab..", ".bb.aaa.bb.", "bb..bab..bb", "b....a....b", "....e.e...."},
}
local IMG_NAVE = {}

--[==[ antes:
local function crearNaves()
    for i, n in ipairs(NAVES) do
        local f = FORMAS[n.forma]
        local id = love.image.newImageData(11, 11)
        for y = 1, 11 do
            for x = 1, 11 do
                local ch = f[y]:sub(x, x)
                local c = n.pal[ch]
                if c then id:setPixel(x - 1, y - 1, c[1], c[2], c[3], 1) end
            end
        end
        IMG_NAVE[i] = love.graphics.newImage(id)
        IMG_NAVE[i]:setFilter("nearest", "nearest")
    end
end
]==]
-- ARTE: las naves ahora tienen contorno oscuro, brillo arriba/izquierda, sombra abajo/derecha
-- y un destello en la cabina. La imagen mide 13x13 (11 + 1 pixel de contorno por lado).
local function crearNaves()
    for i, n in ipairs(NAVES) do
        local f = FORMAS[n.forma]
        local id = love.image.newImageData(13, 13)
        local function letraEn(x, y)
            if x < 1 or y < 1 or x > 11 or y > 11 then return "." end
            return f[y]:sub(x, x)
        end
        local function lleno(x, y) return n.pal[letraEn(x, y)] ~= nil end
        for y = 0, 12 do
            for x = 0, 12 do
                local ch = letraEn(x, y)
                local c = n.pal[ch]
                if c then
                    local k, blanco = 1, 0
                    if ch == "a" or ch == "b" then
                        if not lleno(x - 1, y) or not lleno(x, y - 1) then k = 1.2
                        elseif not lleno(x + 1, y) or not lleno(x, y + 1) then k = 0.7 end
                        if x > 6 then k = k * 0.88 elseif x < 6 then k = k * 1.05 end
                    elseif ch == "c" then
                        if letraEn(x, y - 1) ~= "c" then blanco = 0.55 else k = 0.85 end
                    end
                    local r, g, b = min(1, c[1] * k), min(1, c[2] * k), min(1, c[3] * k)
                    r, g, b = r + (1 - r) * blanco, g + (1 - g) * blanco, b + (1 - b) * blanco
                    id:setPixel(x, y, r, g, b, 1)
                elseif lleno(x - 1, y) or lleno(x + 1, y) or lleno(x, y - 1) or lleno(x, y + 1) then
                    id:setPixel(x, y, 0.06, 0.05, 0.12, 1)
                end
            end
        end
        IMG_NAVE[i] = love.graphics.newImage(id)
        IMG_NAVE[i]:setFilter("nearest", "nearest")
    end
end

local ATLAS, QUAD, lote
-- local TIPOS = {"t", "r", "h", "p", "d", "~", "g", "c", "n", "b", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "hueco"}   (antes)
local TIPOS = {"t", "r", "h", "p", "d", "~", "g", "c", "n", "b", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "hueco", "x",
    "A", "B", "C", "D", "E", "F", "G", "H", "I", "J"}   -- x: ROCA DE MAGMA; A..J: los 10 minerales nuevos

--[==[ antes:
local function crearAtlas()
    local id = love.image.newImageData(#TIPOS * T, #PLANETAS * 3 * T)
    local g = love.math.newRandomGenerator(11)
    local function px(x, y, c, k)
        k = k or 1
        id:setPixel(x, y, min(1, c[1] * k), min(1, c[2] * k), min(1, c[3] * k), 1)
    end
    QUAD = {}
    for ti, tipo in ipairs(TIPOS) do
        QUAD[tipo] = {}
        for z = 1, #PLANETAS do
            QUAD[tipo][z] = {}
            local P = PLANETAS[z]
            for v = 1, 3 do
                local ox, oy = (ti - 1) * T, ((z - 1) * 3 + v - 1) * T
                local function base(c, varia)
                    for y = 0, T - 1 do for x = 0, T - 1 do px(ox + x, oy + y, c, 1 - varia / 2 + g:random() * varia) end end
                end
                if tipo == "t" or tonumber(tipo) or tipo == "c" then
                    base(P.tierra, 0.18)
                    for k = 1, 3 do px(ox + g:random(0, 7), oy + g:random(0, 7), P.tierra, 0.65) end
                    px(ox + g:random(0, 7), oy + g:random(0, 7), P.tierra, 1.3)
                    local mi = tonumber(tipo)
                    if mi then
                        if mi == 0 then mi = 10 end
                        local mc = MIN[mi].col
                        local cx, cy = g:random(1, 3), g:random(1, 3)
                        for k = 0, 2 do px(ox + cx + k, oy + cy + 1, mc, 0.85) end
                        px(ox + cx + 1, oy + cy, mc, 1.2); px(ox + cx + 1, oy + cy + 2, mc, 0.7)
                        px(ox + cx + 3, oy + cy + 3, mc, 1); px(ox + cx + 2, oy + cy + 4, mc, 0.8)
                        px(ox + cx, oy + cy + 1, {1, 1, 1}, 1)
                        if mi >= 5 then px(ox + 6, oy + 6, mc, 1.3); px(ox + 1, oy + 6, mc, 0.9) end
                    elseif tipo == "c" then
                        for y = 2, 6 do for x = 1, 6 do px(ox + x, oy + y, {0.85, 0.6, 0.15}, (y == 2) and 1.2 or 1) end end
                        for x = 1, 6 do px(ox + x, oy + 4, {0.45, 0.3, 0.1}) end
                        px(ox + 3, oy + 4, {1, 0.4, 0.9}); px(ox + 4, oy + 4, {0.5, 1, 1})
                    end
                elseif tipo == "r" or tipo == "g" then
                    base(P.roca, 0.12)
                    for x = 0, 7 do px(ox + x, oy + 7, P.roca, 0.7); px(ox + 7, oy + x, P.roca, 0.75) end
                    for x = 0, 6 do px(ox + x, oy, P.roca, 1.25); px(ox, oy + x, P.roca, 1.2) end
                    local cx = g:random(2, 5)
                    px(ox + cx, oy + 3, P.roca, 0.6); px(ox + cx + 1, oy + 4, P.roca, 0.6)
                    if tipo == "g" then
                        px(ox + 2, oy + 2, {0.4, 0.9, 0.3}); px(ox + 5, oy + 5, {0.4, 0.9, 0.3}); px(ox + 5, oy + 2, {0.6, 1, 0.4})
                    end
                elseif tipo == "h" then
                    base({0.65, 0.85, 1}, 0.08)
                    for k = 0, 3 do px(ox + 1 + k, oy + 4 - k, {1, 1, 1}) end
                    px(ox + 5, oy + 5, {1, 1, 1}); px(ox + 6, oy + 4, {0.9, 1, 1})
                    for x = 0, 7 do px(ox + x, oy + 7, {0.4, 0.6, 0.85}) end
                elseif tipo == "p" then
                    local pc = {P.roca[1] * 0.6, P.roca[2] * 0.6, P.roca[3] * 0.65}
                    base(pc, 0.1)
                    for k = 1, 6 do px(ox + g:random(1, 6), oy + g:random(1, 6), pc, 1.8) end
                    for x = 0, 7 do px(ox + x, oy + 7, pc, 0.5); px(ox + 7, oy + x, pc, 0.5) end
                    for x = 0, 6 do px(ox + x, oy, pc, 1.4) end
                elseif tipo == "d" then
                    base({0.12, 0.1, 0.16}, 0.12)
                    for k = 0, 5 do px(ox + 1 + k, oy + 1 + (k * 3) % 6, {0.45, 0.35, 0.6}) end
                    for x = 0, 7 do px(ox + x, oy, {0.3, 0.25, 0.4}) end
                elseif tipo == "~" then
                    for y = 0, 7 do for x = 0, 7 do
                        local o = sin((x + v * 3) * 0.9 + y * 0.5)
                        px(ox + x, oy + y, (o > 0.3) and {1, 0.75, 0.15} or {0.95, 0.35, 0.05}, 0.9 + g:random() * 0.15)
                    end end
                elseif tipo == "b" then
                    base({0.1, 0.08, 0.14}, 0.2)
                    for k = 1, 4 do px(ox + g:random(0, 7), oy + g:random(0, 7), {0.25, 0.15, 0.35}) end
                elseif tipo == "n" then
                    for y = 0, 7 do for x = 0, 7 do
                        local d = abs(x - 3.5) + abs(y - 3.5)
                        local cc = ARCOIRIS[(floor(x + y + v) % 6) + 1]
                        px(ox + x, oy + y, (d < 4.5) and cc or {0.25, 0.25, 0.32}, (d < 2) and 1.4 or 1)
                    end end
                elseif tipo == "hueco" then
                    base(P.hueco, 0.25)
                end
                QUAD[tipo][z][v] = love.graphics.newQuad(ox, oy, T, T, id:getWidth(), id:getHeight())
            end
        end
    end
    ATLAS = love.graphics.newImage(id)
    ATLAS:setFilter("nearest", "nearest")
    lote = love.graphics.newSpriteBatch(ATLAS, 1200, "stream")
end
]==]

-- =====================================================================
-- ARTE: utilidades de pixel art. Todo se calcula UNA vez (al empezar o la
-- primera vez que se necesita) y luego solo se pega la imagen ya hecha.
-- =====================================================================
function ARTE.hash(x, y, s)
    local n = sin(x * 127.1 + y * 311.7 + (s or 0) * 74.7) * 43758.5453
    return n - floor(n)
end
-- ruido suave (0..1) para manchas naturales
function ARTE.ruido(x, y, s)
    local x0, y0 = floor(x), floor(y)
    local fx, fy = x - x0, y - y0
    fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
    local h = ARTE.hash
    local a, b, c, d = h(x0, y0, s), h(x0 + 1, y0, s), h(x0, y0 + 1, s), h(x0 + 1, y0 + 1, s)
    local ab = a + (b - a) * fx
    return ab + ((c + (d - c) * fx) - ab) * fy
end
ARTE.BAYER = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5}
function ARTE.dither(x, y) return (ARTE.BAYER[(y % 4) * 4 + (x % 4) + 1] + 0.5) / 16 end
function ARTE.mul(c, f) return {min(1, c[1] * f), min(1, c[2] * f), min(1, c[3] * f)} end
function ARTE.claro(c, t) return {c[1] + (1 - c[1]) * t, c[2] + (1 - c[2]) * t, c[3] + (1 - c[3]) * t} end
ARTE.OSC = {0.07, 0.05, 0.11}            -- color de contorno
ARTE.ROJO_OSC = {0.4, 0.05, 0.05}
ARTE.GRIS_DRON = {0.72, 0.74, 0.82}
ARTE.TINTES = {{1, 1, 1}, {0.75, 0.85, 1}, {1, 0.92, 0.75}, {0.9, 0.8, 1}}
ARTE.TINTE_MAPA = {0.7, 0.5, 1}
ARTE.TINTE_MENU = {0.55, 0.45, 0.95}
ARTE.polvo = {}                          -- colores del polvo al cavar (se reusa, no hace basura)
-- adornos de la superficie (8x8, pegados al piso): 3 por planeta
ARTE.DECO = {
    {{"........", "........", "........", "........", "...22...", "..22110.", ".2111100", ".1111000"},
     {"........", "........", "..3...3.", "...3.3..", ".3..34..", "..3.4.3.", "...44...", "...44..."},
     {"........", "........", "........", "........", "........", "......2.", ".21..210", "2110.110"}},
    {{"........", "........", "........", "........", "........", "...22...", "..2110..", ".211100."},
     {"........", "........", "........", "........", "........", "........", "2......2", "21....10"},
     {"........", "........", "........", "........", "........", "........", "....21..", "3..2110."}},
    {{"........", "....w...", "....wc..", "...wcc..", "...wcb.c", "..wwcbcc", "..wccbcb", ".wwccbcb"},
     {"........", "........", "........", "........", "........", "...ww...", ".wwwwwc.", "wwwwwccc"},
     {"........", "........", "........", "........", ".w......", ".wc..w..", "wcc.wcc.", "wccbwccb"}},
    {{"........", "...y....", "........", "....e...", "...yey..", "..1eye1.", ".11eee11", "1111e111"},
     {"........", "........", "........", "...1....", "..121...", "..1e21..", ".11e110.", ".1e11100"},
     {"........", "........", "........", "........", "........", "........", "..e...y.", ".1e1.e11"}},
    {{"........", "........", "........", "..2.....", "..21....", ".2110.2.", ".2110210", "21110110"},
     {"........", "........", "........", "........", "........", "...cw...", "..1cc1..", ".111c110"},
     {"........", "........", "........", "........", "........", "........", ".2...21.", "210.2110"}},
    {{"...w....", "...3....", "..w34...", "..334...", ".w334.w.", ".33344p4", ".3334pp4", "33344pp4"},
     {"........", "........", "......w.", "..p...34", "..pw..34", ".ppp.334", ".pp4.334", "ppp43334"},
     {"........", "........", "........", "........", "....w...", "....3...", "..w.34..", ".3343344"}},
    {{"...pp...", "..pywp..", "..pppp..", "...pp...", "....g...", "...g....", "...g.g..", "..gGgg.."},
     {"........", "........", "..GGGG..", ".GgwgGg.", "GggggGgg", "...ww...", "...ww...", "..wwww.."},
     {"........", "........", "........", "........", "G.....G.", ".g.G.g..", ".gG.gG.g", "gGgggGgg"}},
}

-- ARTE: atlas de la mina nuevo. Por planeta y con 3 variantes de cada cuadro:
-- texturas con ruido suave, piedras con relieve, gemas con facetas, nucleo que brilla.
-- Ademas: "cima" (pasto, nieve, polvo...) y "deco" (rocas, cristales, plantas) para la
-- superficie, y un renglon de capas transparentes: bordes entre hueco y tierra,
-- sombras de las cuevas, destellos de gemas, brillo de lava y grietas al cavar.
local function crearAtlas()
    local NT = #TIPOS
    -- local NCAPAS = 39   (antes)
    local NCAPAS = 39 + ((Taller.TEX and Taller.TEX.NDECAL) or 0)   -- (texturas) + calcomanias
    local AW = max(NT + 2, NCAPAS) * T
    local filaCapas = #PLANETAS * 3 * T
    local AH = filaCapas + T
    local id = love.image.newImageData(AW, AH)
    local g = love.math.newRandomGenerator(11)
    local R = ARTE.ruido
    local br, bg, bb, ba, bm = {}, {}, {}, {}, {}
    local function idx(x, y) return y * T + x + 1 end
    local function limpiar() for i = 1, T * T do br[i], bg[i], bb[i], ba[i], bm[i] = 0, 0, 0, 0, false end end
    local function pon(x, y, c, k, a)
        if x < 0 or y < 0 or x >= T or y >= T then return end
        k = k or 1
        local i = idx(x, y)
        br[i], bg[i], bb[i], ba[i] = c[1] * k, c[2] * k, c[3] * k, a or 1
    end
    local function multi(x, y, k)
        if x < 0 or y < 0 or x >= T or y >= T then return end
        local i = idx(x, y)
        br[i], bg[i], bb[i] = br[i] * k, bg[i] * k, bb[i] * k
    end
    local function marca(x, y) if x >= 0 and y >= 0 and x < T and y < T then bm[idx(x, y)] = true end end
    local function esMarca(x, y) return x >= 0 and y >= 0 and x < T and y < T and bm[idx(x, y)] end
    local function junto(x, y) return esMarca(x - 1, y) or esMarca(x + 1, y) or esMarca(x, y - 1) or esMarca(x, y + 1) end
    local function sombraMarcas(k)
        local lista = {}
        for y = 0, T - 1 do for x = 0, T - 1 do
            if not bm[idx(x, y)] and junto(x, y) then lista[#lista + 1] = idx(x, y) end
        end end
        for _, i in ipairs(lista) do br[i], bg[i], bb[i] = br[i] * k, bg[i] * k, bb[i] * k end
    end
    local function volcar(ox, oy)
        for y = 0, T - 1 do for x = 0, T - 1 do
            local i = idx(x, y)
            id:setPixel(ox + x, oy + y, max(0, min(1, br[i])), max(0, min(1, bg[i])), max(0, min(1, bb[i])), ba[i])
        end end
    end
    local function fondo(c, z, v, s, fuerza, grano)
        for y = 0, T - 1 do for x = 0, T - 1 do
            local n = R((x + v * 8) / 3.2, (y + z * 11) / 3.2, s)
            pon(x, y, c, 1 - fuerza / 2 + n * fuerza + (g:random() - 0.5) * grano)
        end end
    end
    local function bisel(kl, ko)
        for k = 0, T - 1 do multi(k, 0, kl); multi(0, k, kl * 0.98) end
        for k = 0, T - 1 do multi(k, T - 1, ko); multi(T - 1, k, ko) end
    end
    local function gema(cx, cy, rad, mc)
        local clara = ARTE.claro(mc, 0.45)
        for y = cy - rad, cy + rad do for x = cx - rad, cx + rad do
            local d = abs(x - cx) + abs(y - cy)
            if d <= rad then
                marca(x, y)
                if d == rad then pon(x, y, mc, 0.45)
                elseif (x - cx) + (y - cy) < 0 then pon(x, y, clara)
                elseif x >= cx then pon(x, y, mc, 0.72)
                else pon(x, y, mc, 0.95) end
            end
        end end
        pon(cx - 1, cy - ((rad > 1) and 1 or 0), {1, 1, 1})
    end
    local function pepita(x, y, w, h, mc)
        for yy = y, y + h - 1 do for xx = x, x + w - 1 do
            marca(xx, yy)
            local k = 1
            if yy == y or xx == x then k = 1.22 end
            if yy == y + h - 1 or xx == x + w - 1 then k = 0.7 end
            pon(xx, yy, mc, k)
        end end
        pon(x, y, ARTE.claro(mc, 0.5))
    end
    local function detalleTierra(P, z)
        if z == 1 then
            for k = 1, 2 do
                local x, y = g:random(0, 6), g:random(0, 6)
                pon(x, y, P.roca, 1.3); pon(x + 1, y, P.roca, 1.05); pon(x, y + 1, P.roca, 0.85); pon(x + 1, y + 1, P.roca, 0.62)
            end
        elseif z == 2 then
            local x, y = g:random(1, 5), g:random(1, 5)
            pon(x, y, P.tierra, 0.72); pon(x + 1, y, P.tierra, 0.8); pon(x, y + 1, P.tierra, 0.84)
            pon(x + 1, y + 1, P.tierra, 1.16); pon(x + 2, y + 1, P.tierra, 1.1); pon(x + 1, y + 2, P.tierra, 1.12)
            pon(g:random(0, 7), g:random(0, 7), P.tierra, 1.15)
        elseif z == 3 then
            for k = 1, 2 do pon(g:random(0, 7), g:random(0, 7), {1, 1, 1}) end
            pon(g:random(0, 7), g:random(0, 7), {0.5, 0.7, 0.95})
        elseif z == 4 then
            pon(g:random(0, 7), g:random(0, 7), {1, 0.45, 0.1})
            if g:random() < 0.6 then pon(g:random(0, 7), g:random(0, 7), {0.85, 0.2, 0.05}) end
            pon(g:random(0, 7), g:random(0, 7), P.tierra, 0.6)
        elseif z == 5 then
            pon(g:random(0, 7), g:random(0, 7), {0.8, 0.82, 0.9})
            pon(g:random(0, 7), g:random(0, 7), {0.62, 0.6, 0.58})
        elseif z == 6 then
            local x, y = g:random(0, 5), g:random(2, 7)
            pon(x, y, P.borde, 0.8); pon(x + 1, y - 1, P.borde); pon(x + 2, y - 2, {1, 0.9, 1})
        else
            pon(g:random(0, 7), g:random(0, 7), {0.75, 1, 0.35})
            local x, y = g:random(0, 6), g:random(0, 6)
            pon(x, y, P.tierra, 0.72); pon(x + 1, y, P.tierra, 0.75); pon(x, y + 1, P.tierra, 0.78)
        end
    end
    local function tierra(P, z, v) fondo(P.tierra, z, v, 3, 0.22, 0.05); detalleTierra(P, z) end
    local function roca(P, z, v)
        fondo(P.roca, z, v, 7, 0.16, 0.06)
        local yv = g:random(2, 5)
        for x = 0, T - 1 do if (x + v) % 3 ~= 0 then multi(x, yv + floor((x + v) / 4) % 2, 0.86) end end
        local cx = g:random(2, 5)
        multi(cx, 2, 0.62); multi(cx, 3, 0.62); multi(cx + 1, 4, 0.62); multi(cx + 1, 5, 0.7)
        if z == 4 then pon(cx, 3, {1, 0.4, 0.08}); pon(cx + 1, 4, {1, 0.62, 0.15}) end
        if z == 3 then for k = 0, 2 do pon(1 + k, 3 - k, {0.9, 0.97, 1}) end end
        if z == 6 then
            for y = 0, T - 1 do for x = 0, T - 1 do if x + y > 8 then multi(x, y, 0.86) end end end
            for k = 0, 3 do pon(4 + k, 3 - k, P.borde, 0.85) end
        end
        if z == 7 then for k = 1, 3 do pon(g:random(0, 7), g:random(0, 2), {0.45, 0.85, 0.3}, 0.9) end end
        if z == 5 or z == 2 then pon(g:random(1, 6), g:random(1, 6), {0.85, 0.85, 0.9}) end
        bisel(1.2, 0.7)
    end
    local PIEDRAS = {{2, 2, 2.6}, {5.5, 5, 2.6}, {6, 1, 1.6}, {1.5, 6, 1.6}}
    local function rocaDura(P, z, v)
        local pc = {P.roca[1] * 0.62, P.roca[2] * 0.62, P.roca[3] * 0.68}
        fondo(pc, z, v, 9, 0.1, 0.04)
        for k = 1, #PIEDRAS do
            local pd = PIEDRAS[k]
            local px0, py0, rr = pd[1] + (v - 2) * 0.6, pd[2], pd[3]
            for y = 0, T - 1 do for x = 0, T - 1 do
                local dx, dy = x - px0, y - py0
                if dx * dx + dy * dy <= rr * rr then
                    marca(x, y)
                    pon(x, y, pc, 1.18 - (dx + dy) / (rr * 2) * 0.5)
                end
            end end
        end
        sombraMarcas(0.5)
        for k = 1, 2 do pon(g:random(1, 6), g:random(1, 6), pc, 1.75) end
        if z == 4 then pon(4, 4, {1, 0.35, 0.05}) end
        if z == 6 then pon(2, 1, {1, 0.85, 1}) end
        bisel(1.1, 0.6)
    end
    local function rocaNegra(P, z, v)
        local dc = {0.12 + P.roca[1] * 0.08, 0.1 + P.roca[2] * 0.06, 0.16 + P.roca[3] * 0.1}
        fondo(dc, z, v, 13, 0.25, 0.05)
        local s = g:random(0, 3)
        for k = 0, 3 do pon(s + k, 4 - k, {0.42, 0.35, 0.58}) end
        pon(s + 1, 4, {0.3, 0.25, 0.42})
        for k = 0, 1 do pon(6 - k, 6 + k, {0.35, 0.3, 0.5}) end
        pon(g:random(1, 6), g:random(1, 6), {0.72, 0.62, 0.95})
        bisel(1.35, 0.6)
    end
    -- (idea de Maximo) ROCA DE MAGMA: negra con grietas de lava, la mas dura
    local function rocaMagma(P, z, v)
        local mc = {0.16, 0.07, 0.06}
        fondo(mc, z, v, 23, 0.22, 0.05)
        local s = g:random(0, 2)
        for k = 0, 4 do pon(1 + k, s + (k % 2) + 1, {1, 0.42, 0.08}) end
        pon(s + 2, 5, {1, 0.75, 0.2}); pon(s + 3, 6, {0.95, 0.3, 0.05})
        pon(6, 1 + s, {1, 0.55, 0.1})
        pon(g:random(1, 6), g:random(1, 6), {1, 0.9, 0.5})
        bisel(1.3, 0.55)
    end
    local function fondoMina(P, z, v)
        local bc = {0.1 + P.roca[1] * 0.06, 0.08 + P.roca[2] * 0.05, 0.13 + P.roca[3] * 0.06}
        fondo(bc, z, v, 17, 0.2, 0.05)
        for y = 0, T - 1 do for x = 0, T - 1 do
            local junta = (y == 3 or y == 7) or (y < 4 and x == (v * 3) % 8) or (y >= 4 and x == (v * 3 + 4) % 8)
            if junta then multi(x, y, 0.45) elseif y == 0 or y == 4 then multi(x, y, 1.4) end
        end end
    end
    local function hielo(P, z, v)
        for y = 0, T - 1 do for x = 0, T - 1 do
            local t = (x + y) / 14
            pon(x, y, {0.62 + 0.2 * (1 - t), 0.84 + 0.1 * (1 - t), 1}, 0.96 + R((x + v * 8) / 3, y / 3, 21) * 0.08)
        end end
        local s = g:random(0, 2)
        for k = 0, 3 do pon(s + k, 4 - k, {1, 1, 1}) end
        pon(5, 5, {1, 1, 1}); pon(6, 4, {0.9, 1, 1})
        local bx, by = g:random(1, 5), g:random(5, 6)
        pon(bx, by, {0.45, 0.65, 0.9}); pon(bx + 1, by - 1, {0.85, 0.97, 1})
        bisel(1.06, 0.72)
    end
    local function lava(P, z, v)
        for y = 0, T - 1 do for x = 0, T - 1 do
            local o = sin((x + v * 3) * 0.9 + y * 0.5) + (R((x + v * 5) / 2.5, y / 2.5, 31) - 0.5) * 1.2
            local c
            if o > 0.75 then c = {1, 0.92, 0.45}
            elseif o > 0.15 then c = {1, 0.6, 0.12}
            elseif o > -0.55 then c = {0.92, 0.3, 0.05}
            else c = {0.45, 0.1, 0.05} end
            pon(x, y, c, 0.95 + g:random() * 0.08)
        end end
    end
    -- local function conGas(P, z, v)   (antes: 3 burbujas verdes que casi no se veian)
    ARTE.conGasViejo = function(P, z, v)
        roca(P, z, v)
        local burb = {{1, 1}, {5, 4}, {4, 1}}
        for k = 1, #burb do
            local x, y = burb[k][1] + ((v + k) % 2), burb[k][2]
            pon(x, y, {0.8, 1, 0.55}); pon(x + 1, y, {0.45, 0.95, 0.3}); pon(x, y + 1, {0.3, 0.7, 0.22}); pon(x + 1, y + 1, {0.22, 0.5, 0.15})
        end
    end
    -- (idea de Maximo) ROCA CON GAS: roca oscura con una grieta brillante amarilla y verde (y en la mina late)
    local function conGas(P, z, v)
        roca(P, z, v)
        for y = 0, T - 1 do for x = 0, T - 1 do multi(x, y, 0.72) end end
        for _, d in ipairs({{3, 1}, {4, 2}, {2, 2}, {1, 3}, {6, 3}, {5, 4}, {2, 5}, {1, 6}, {5, 6}, {6, 6}, {4, 5}}) do pon(d[1], d[2], {0.55, 1, 0.2}) end
        pon(3, 3, {1, 1, 0.45}); pon(4, 3, {1, 1, 0.7}); pon(3, 4, {0.9, 1, 0.3}); pon(4, 4, {1, 1, 0.45})
        pon(2, 3, {0.75, 1, 0.3}); pon(5, 3, {0.75, 1, 0.3}); pon(3, 2, {0.75, 1, 0.3}); pon(4, 5, {0.75, 1, 0.3})
    end
    local function caja(P, z, v)
        tierra(P, z, v)
        for y = 1, 6 do for x = 1, 6 do
            if x == 1 or x == 6 then pon(x, y, {0.62, 0.62, 0.72}, (y == 1) and 1.3 or 0.95)
            else
                local k = 1
                if y == 1 then k = 1.25 elseif y == 6 then k = 0.65 elseif y == 3 then k = 0.7 end
                pon(x, y, {0.78, 0.52, 0.2}, k)
            end
        end end
        pon(3, 3, {1, 0.45, 0.9}); pon(4, 3, {1, 1, 1}); pon(3, 4, {0.8, 0.2, 0.7}); pon(4, 4, {1, 0.45, 0.9})
        for x = 1, 6 do multi(x, 0, 0.6); multi(x, 7, 0.55) end
        for y = 1, 6 do multi(0, y, 0.6); multi(7, y, 0.55) end
    end
    local function nucleo(P, z, v)
        fondo({0.16, 0.13, 0.22}, z, v, 41, 0.2, 0.05)
        for y = 0, T - 1 do for x = 0, T - 1 do
            local dx, dy = x - 3.5, y - 3.5
            local d = sqrt(dx * dx + dy * dy)
            local cc = ARCOIRIS[(floor((math.atan2(dy, dx) + 3.1416) / 6.2832 * 6) + v) % 6 + 1]
            if d < 1.3 then pon(x, y, {1, 1, 1})
            elseif d < 2.4 then pon(x, y, ARTE.claro(cc, 0.55))
            elseif d < 3.6 then pon(x, y, cc)
            elseif x == y or x + y == 7 then pon(x, y, cc, 0.75) end
        end end
    end
    local function mineral(P, z, v, mi)
        tierra(P, z, v)
        local mc = MIN[mi].col
        if mi <= 4 then
            local x, y = g:random(1, 3), g:random(1, 3)
            pepita(x, y, 2, 2, mc); pepita(x + 2, y + 2, 2, 1, mc); pepita(x + 3, y, 1, 1, mc)
            if mi >= 3 then pepita(x, y + 3, 1, 2, mc) end
        else
            local cx, cy = 3 + (v % 2), 3 + ((v + 1) % 2)
            gema(cx, cy, 2, mc)
            if mi >= 6 then gema(6, 6, 1, mc) end
            if mi >= 8 then gema(1, 6, 1, mc); pon(6, 1, {1, 1, 1}) end
        end
        sombraMarcas(0.68)
    end
    local function hueco(P, z, v)
        fondo(P.hueco, z, v, 51, 0.35, 0.08)
        local x, y = g:random(0, 6), g:random(0, 6)
        pon(x, y, P.hueco, 1.45); pon(x + 1, y, P.hueco, 1.25); pon(x, y + 1, P.hueco, 0.7)
        local extra = ({nil, nil, {0.2, 0.32, 0.5}, {0.45, 0.1, 0.03}, nil, {0.35, 0.2, 0.5}, {0.15, 0.35, 0.12}})[z]
        if extra then pon(g:random(0, 7), g:random(0, 7), extra) end
    end
    local function cima(P, z, v)
        for x = 0, T - 1 do
            local alto = 1 + floor(R((x + v * 8) / 2, z, 61) * 2.2)
            for y = 0, alto - 1 do pon(x, y, P.borde, (y == 0) and 1.1 or (1 - y * 0.15), 1) end
            pon(x, alto, P.borde, 0.55, 0.45)
        end
        if z == 7 then for k = 1, 3 do pon(g:random(0, 7), 0, {0.75, 1, 0.45}) end end
        if z == 3 then for k = 1, 2 do pon(g:random(0, 7), 0, {1, 1, 1}) end end
        if z == 4 then pon(g:random(0, 7), 1, {1, 0.75, 0.2}) end
    end
    local function deco(P, z, v)
        local mapa = ARTE.DECO[z][v]
        local pal = {["1"] = P.roca, ["2"] = ARTE.mul(P.roca, 1.3), ["0"] = ARTE.mul(P.roca, 0.65), ["3"] = P.borde, ["4"] = ARTE.mul(P.borde, 0.7),
            w = {1, 1, 1}, c = {0.6, 0.9, 1}, b = {0.4, 0.65, 0.95}, e = {1, 0.5, 0.1}, y = {1, 0.9, 0.3}, g = {0.35, 0.8, 0.25},
            G = {0.65, 1, 0.4}, p = {1, 0.5, 0.85}}
        for y = 0, T - 1 do for x = 0, T - 1 do
            local c = pal[mapa[y + 1]:sub(x + 1, x + 1)]
            if c then pon(x, y, c); marca(x, y) end
        end end
        for y = 0, T - 1 do for x = 0, T - 1 do
            if not bm[idx(x, y)] and junto(x, y) then pon(x, y, ARTE.OSC, 1, 0.85) end
        end end
    end
    if Taller.TEX then Taller.TEX.api = {pon = pon, multi = multi, marca = marca, esMarca = esMarca, br = br, bg = bg, bb = bb, ba = ba, bm = bm, idx = idx} end   -- (texturas)
    QUAD = {}
    local columnas = {}
    for ti, tipo in ipairs(TIPOS) do columnas[ti] = tipo end
    columnas[NT + 1] = "cima"; columnas[NT + 2] = "deco"
    for ti, tipo in ipairs(columnas) do
        QUAD[tipo] = {}
        for z = 1, #PLANETAS do
            QUAD[tipo][z] = {}
            local P = PLANETAS[z]
            for v = 1, 3 do
                local ox, oy = (ti - 1) * T, ((z - 1) * 3 + v - 1) * T
                limpiar()
                -- local mi = tonumber(tipo)   (antes)
                local mi
                for k, ch in ipairs(MINCH) do if ch == tipo then mi = k end end
                local zb = B(z)   -- (los dibujos de cada cuadro siguen al planeta base; la fila del atlas no cambia)
                if mi then mineral(P, zb, v, mi)
                elseif tipo == "t" then tierra(P, zb, v)
                elseif tipo == "r" then roca(P, zb, v)
                elseif tipo == "g" then conGas(P, zb, v)
                elseif tipo == "h" then hielo(P, zb, v)
                elseif tipo == "p" then rocaDura(P, zb, v)
                elseif tipo == "d" then rocaNegra(P, zb, v)
                elseif tipo == "x" then rocaMagma(P, zb, v)
                elseif tipo == "~" then lava(P, zb, v)
                elseif tipo == "b" then fondoMina(P, zb, v)
                elseif tipo == "c" then caja(P, zb, v)
                elseif tipo == "n" then nucleo(P, zb, v)
                elseif tipo == "hueco" then hueco(P, zb, v)
                elseif tipo == "cima" then cima(P, zb, v)
                elseif tipo == "deco" then deco(P, zb, v) end
                if Taller.TEX then Taller.TEX.final(tipo, z, v, P, mi) end   -- (texturas) mas detalle
                volcar(ox, oy)
                QUAD[tipo][z][v] = love.graphics.newQuad(ox, oy, T, T, AW, AH)
            end
        end
    end
    -- renglon de capas transparentes (sirven para todos los planetas)
    local function capa(n)
        volcar(n * T, filaCapas)
        return love.graphics.newQuad(n * T, filaCapas, T, T, AW, AH)
    end
    local NEGRO, BLANCO = {0, 0, 0}, {1, 1, 1}
    ARTE.QB, ARTE.QH, ARTE.QS, ARTE.QG = {}, {}, {}, {}
    -- bordes de un cuadro solido que toca un hueco (bit 1 arriba, 2 derecha, 4 abajo, 8 izquierda)
    for m = 0, 15 do
        limpiar()
        for y = 0, T - 1 do for x = 0, T - 1 do
            local osc, luz = 0, 0
            local function o(a) osc = 1 - (1 - osc) * (1 - a) end
            if m % 2 == 1 then if y == 0 then o(0.6) elseif y == 1 then luz = 0.22 end end
            if floor(m / 2) % 2 == 1 then if x == T - 1 then o(0.55) elseif x == T - 2 then o(0.15) end end
            if floor(m / 4) % 2 == 1 then if y == T - 1 then o(0.6) elseif y == T - 2 then o(0.2) end end
            if floor(m / 8) % 2 == 1 then if x == 0 then o(0.5) elseif x == 1 then luz = max(luz, 0.1) end end
            if osc > 0 then pon(x, y, NEGRO, 1, osc) elseif luz > 0 then pon(x, y, BLANCO, 1, luz) end
        end end
        ARTE.QB[m] = capa(m)
    end
    -- sombras dentro de un hueco junto a lo solido (bit 1 techo, 2 derecha, 4 piso, 8 izquierda)
    local TECHO = {0.5, 0.28, 0.12}
    for m = 0, 15 do
        limpiar()
        for y = 0, T - 1 do for x = 0, T - 1 do
            local osc = 0
            local function o(a) osc = 1 - (1 - osc) * (1 - a) end
            if m % 2 == 1 and TECHO[y + 1] then o(TECHO[y + 1]) end
            if floor(m / 2) % 2 == 1 then if x == T - 1 then o(0.3) elseif x == T - 2 then o(0.12) end end
            if floor(m / 4) % 2 == 1 and y == T - 1 then o(0.15) end
            if floor(m / 8) % 2 == 1 then if x == 0 then o(0.3) elseif x == 1 then o(0.12) end end
            if osc > 0 then pon(x, y, NEGRO, 1, osc) end
        end end
        ARTE.QH[m] = capa(16 + m)
    end
    -- destellos de las gemas
    local CENTROS = {{2, 2}, {5, 3}, {3, 5}}
    for k = 1, 3 do
        limpiar()
        local cx, cy = CENTROS[k][1], CENTROS[k][2]
        pon(cx, cy, BLANCO, 1, 1)
        for d = -1, 1, 2 do pon(cx + d, cy, BLANCO, 1, 0.75); pon(cx, cy + d, BLANCO, 1, 0.75); pon(cx + 2 * d, cy, BLANCO, 1, 0.3); pon(cx, cy + 2 * d, BLANCO, 1, 0.3) end
        ARTE.QS[k] = capa(31 + k)
    end
    -- brillo de la lava (el lote le pone la transparencia que late)
    limpiar()
    for y = 0, T - 1 do for x = 0, T - 1 do pon(x, y, {1, 0.9, 0.5}, 1, 1) end end
    ARTE.QL = capa(35)
    -- grietas al cavar (3 etapas)
    local GR = {{{3, 3}, {4, 3}, {4, 4}, {5, 5}, {2, 4}},
        {{1, 1}, {2, 2}, {5, 2}, {6, 1}, {6, 6}, {3, 5}},
        {{0, 0}, {1, 6}, {2, 7}, {7, 0}, {7, 7}, {6, 3}, {3, 6}, {4, 6}, {0, 4}}}
    limpiar()
    for k = 1, 3 do
        for _, p in ipairs(GR[k]) do pon(p[1], p[2], NEGRO, 1, 0.75) end
        ARTE.QG[k] = capa(35 + k)
    end
    if Taller.TEX then Taller.TEX.capas(capa, limpiar, 39) end   -- (texturas) calcomanias (grieta, piedritas, fosil...)
    ATLAS = love.graphics.newImage(id)
    ATLAS:setFilter("nearest", "nearest")
    lote = love.graphics.newSpriteBatch(ATLAS, 1700, "stream")
end

-- ARTE: fuente de imagen con los mismos glifos 3x5 (mismo dibujo, mucho mas rapida)
function ARTE.crearFuente()
    local chars = {}
    for k in pairs(GLIFOS) do chars[#chars + 1] = k end
    for b = 97, 122 do local ch = string.char(b); if not GLIFOS[ch] then chars[#chars + 1] = ch end end
    table.sort(chars)
    local ancho = 1
    for _, ch in ipairs(chars) do ancho = ancho + #glifo(ch)[1] + 1 end
    local id = love.image.newImageData(ancho, 5)
    local x = 0
    for _, ch in ipairs(chars) do
        for y = 0, 4 do id:setPixel(x, y, 1, 0, 1, 1) end
        x = x + 1
        local gl = glifo(ch)
        for f = 1, 5 do for c = 1, #gl[1] do
            if gl[f]:sub(c, c) == "1" then id:setPixel(x + c - 1, f - 1, 1, 1, 1, 1) end
        end end
        x = x + #gl[1]
    end
    for y = 0, 4 do id:setPixel(x, y, 1, 0, 1, 1) end
    ARTE.fuente = love.graphics.newImageFont(id, table.concat(chars), 1)
    ARTE.fuente:setFilter("nearest", "nearest")
    local clase = {}
    for _, ch in ipairs(chars) do clase[#clase + 1] = ch:match("%w") and ch or ("%" .. ch) end
    ARTE.raro = "[^" .. table.concat(clase) .. "]"
    love.graphics.setFont(ARTE.fuente)
end

-- ARTE: hoja de sprites. Cada sprite: renglones de letras + paleta, o una funcion pix(x, y).
-- borde = contorno automatico de 1 pixel; blanco = tambien su silueta blanca (cuando le pegas).
function ARTE.hoja(defs, ancho)
    local x, y, altoRen = 0, 0, 0
    local pos = {}
    for _, d in ipairs(defs) do
        if d.filas then
            d.w, d.h = #d.filas[1], #d.filas
            for i, f in ipairs(d.filas) do if #f ~= d.w then error("ARTE: sprite " .. d.id .. " renglon " .. i .. " mide " .. #f) end end
        end
        local b = d.borde and 1 or 0
        local w, h = d.w + 2 * b, d.h + 2 * b
        for k = 1, d.blanco and 2 or 1 do
            if x + w > ancho then x = 0; y = y + altoRen + 1; altoRen = 0 end
            pos[#pos + 1] = {d = d, x = x, y = y, blanco = (k == 2)}
            x = x + w + 1
            altoRen = max(altoRen, h)
        end
    end
    local alto = y + altoRen
    local id = love.image.newImageData(ancho, alto)
    local Q = {}
    for _, p in ipairs(pos) do
        local d = p.d
        local b = d.borde and 1 or 0
        local function lee(cx, cy)
            if cx < 0 or cy < 0 or cx >= d.w or cy >= d.h then return nil end
            if d.pix then return d.pix(cx, cy) end
            local c = d.pal[d.filas[cy + 1]:sub(cx + 1, cx + 1)]
            if c then return c[1], c[2], c[3], c[4] or 1 end
        end
        local function solido(cx, cy) local r, _, _, a = lee(cx, cy); return r ~= nil and a > 0.5 end
        for yy = -b, d.h - 1 + b do for xx = -b, d.w - 1 + b do
            local r, gg, bl, a = lee(xx, yy)
            if r then
                if p.blanco then r, gg, bl = 1, 1, 1 end
                id:setPixel(p.x + xx + b, p.y + yy + b, max(0, min(1, r)), max(0, min(1, gg)), max(0, min(1, bl)), a)
            elseif b == 1 and (solido(xx - 1, yy) or solido(xx + 1, yy) or solido(xx, yy - 1) or solido(xx, yy + 1)) then
                local o = d.borde
                if p.blanco then id:setPixel(p.x + xx + b, p.y + yy + b, 1, 1, 1, 1)
                else id:setPixel(p.x + xx + b, p.y + yy + b, o[1], o[2], o[3], o[4] or 1) end
            end
        end end
        Q[p.blanco and (d.id .. "_b") or d.id] = love.graphics.newQuad(p.x, p.y, d.w + 2 * b, d.h + 2 * b, ancho, alto)
    end
    local img = love.graphics.newImage(id)
    img:setFilter("nearest", "nearest")
    return img, Q
end

-- roca/asteroide redondo con luz, crateres y (opcional) grietas encendidas
ARTE.CRATERES = {{-0.3, -0.2, 0.3}, {0.35, 0.3, 0.22}, {0.25, -0.45, 0.16}, {-0.25, 0.5, 0.14}}
function ARTE.pixRoca(r, base, semilla, grietas)
    local n = 2 * r + 1
    return function(x, y)
        local dx, dy = x - r, y - r
        local d = sqrt(dx * dx + dy * dy)
        local ang = math.atan2(dy, dx)
        local rr = r * (0.84 + 0.18 * ARTE.ruido(cos(ang) * 1.6 + 4, sin(ang) * 1.6 + 4, semilla)) + 0.3
        if d > rr then return nil end
        local nx, ny = dx / (r + 0.5), dy / (r + 0.5)
        local nz = sqrt(max(0, 1 - nx * nx - ny * ny))
        local lam = max(0, -0.55 * nx - 0.6 * ny + 0.58 * nz)
        local sh = floor((0.4 + 0.8 * lam) * 4 + ARTE.dither(x, y)) / 4
        local cr = 1
        for _, c in ipairs(ARTE.CRATERES) do
            local ex, ey = dx - c[1] * r, dy - c[2] * r
            if ex * ex + ey * ey < (c[3] * r) ^ 2 then cr = (ex + ey > 0) and 1.12 or 0.7 end
        end
        if grietas and abs(ARTE.ruido(x / 5, y / 5, semilla + 7) - 0.5) < 0.035 then return 1, 0.4, 0.1, 1 end
        local f = max(0.25, sh) * cr * (0.9 + ARTE.ruido(x / 2.5, y / 2.5, semilla + 3) * 0.2)
        return base[1] * f, base[2] * f, base[3] * f, 1
    end, n
end
-- esfera con luz (cabeza del pulpo)
function ARTE.pixEsfera(r, base, manchas)
    return function(x, y)
        local dx, dy = x - r, y - r
        local d = sqrt(dx * dx + dy * dy)
        if d > r + 0.3 then return nil end
        local nx, ny = dx / (r + 0.5), dy / (r + 0.5)
        local nz = sqrt(max(0, 1 - nx * nx - ny * ny))
        local lam = max(0, -0.55 * nx - 0.6 * ny + 0.58 * nz)
        local f = floor((0.45 + 0.75 * lam) * 5 + ARTE.dither(x, y)) / 5
        if manchas then
            for _, c in ipairs(ARTE.CRATERES) do
                local ex, ey = dx - c[1] * r, dy - c[2] * r
                if ex * ex + ey * ey < (c[3] * r * 0.7) ^ 2 then f = f * 1.22 end
            end
        end
        if (dx + r * 0.4) ^ 2 + (dy + r * 0.45) ^ 2 < (r * 0.16) ^ 2 then return 1, 1, 1, 1 end
        return base[1] * f, base[2] * f, base[3] * f, 1
    end
end

function ARTE.crearSprites()
    local OSC = ARTE.OSC
    local defs = {}
    local function S(d) defs[#defs + 1] = d end
    local K = {0.1, 0.08, 0.14}
    -- robot minero (mira a la derecha; para la izquierda se voltea)
    local palR = {w = {0.95, 0.95, 1}, s = {0.62, 0.66, 0.8}, v = C.cian, l = {1, 1, 1}, b = C.azul, y = C.amarillo, g = C.gris, k = {0.22, 0.22, 0.32}}
    local cuerpo = {"....y..", "..wwww.", ".wwwvvv", ".wwwvlv", "gwwwwws", "gbbbybb", "gwwwwws"}
    local function robot(id, p1, p2)
        local f = {}
        for i = 1, #cuerpo do f[i] = cuerpo[i] end
        f[8], f[9] = p1, p2
        S({id = id, filas = f, pal = palR, borde = OSC})
    end
    robot("rob_q", ".ss..ss", ".kk..kk")
    robot("rob_p", "..ssss.", "..kkkk.")
    robot("rob_v", "..s..s.", ".......")
    -- puntas de taladro (blancas: se pintan del color de la punta)
    local palT = {w = {1, 1, 1}, m = {0.78, 0.78, 0.82}, d = {0.5, 0.5, 0.56}}
    local talA = {"mm...", "wdwm.", "wwdww", "wdwm.", "mm..."}
    local talB = {"md...", "wwdm.", "wdwww", "wwdm.", "md..."}
    local function transpuesta(f)
        local t = {}
        for c = 1, #f[1] do
            local s = {}
            for r = 1, #f do s[r] = f[r]:sub(c, c) end
            t[c] = table.concat(s)
        end
        return t
    end
    S({id = "tal_a", filas = talA, pal = palT}); S({id = "tal_b", filas = talB, pal = palT})
    S({id = "tald_a", filas = transpuesta(talA), pal = palT}); S({id = "tald_b", filas = transpuesta(talB), pal = palT})
    -- enemigos de la mina
    local coloresBicho = {C.cian, C.naranja, C.verde}
    for i, cb in ipairs(coloresBicho) do
        local pal = {c = cb, l = ARTE.claro(cb, 0.45), d = ARTE.mul(cb, 0.55), w = {1, 1, 1}, k = {0.08, 0.08, 0.12}}
        -- local base = {".cccc.", "cllccc", "ccccwk", "cccccc", "dddddd"}   (antes)
        local base = {".cccc.", "cllcwk", "clccww", "cdcdcc", "dddddd"}   -- (mejores dibujos) ojo grande y manchitas
        S({id = "bicho" .. i .. "a", filas = {base[1], base[2], base[3], base[4], base[5], "d.d.d."}, pal = pal, borde = OSC})
        S({id = "bicho" .. i .. "b", filas = {base[1], base[2], base[3], base[4], base[5], ".d.d.d"}, pal = pal, borde = OSC})
    end
    local palD = {g = {0.78, 0.78, 0.85}, m = {0.5, 0.5, 0.6}, l = {0.72, 0.72, 0.82}, r = C.rojo, s = {0.32, 0.32, 0.4}}
    S({id = "dron_a", filas = {"ggg.ggg", "..mmm..", ".mlmmm.", "mmmrmmm", "msssssm", ".s...s."}, pal = palD, borde = OSC})
    S({id = "dron_b", filas = {".ggggg.", "..mmm..", ".mlmmm.", "mmmrmmm", "msssssm", ".s...s."}, pal = palD, borde = OSC})
    local palL = {n = C.naranja, y = C.amarillo, r = C.rojo, k = {0.3, 0.05, 0}}
    S({id = "lava_a", filas = {".nnnn.", "nyyynn", "nkynkn", "nnnnnr", "rnrnrr", ".rrrr."}, pal = palL, borde = {0.25, 0.04, 0.02}})
    S({id = "lava_b", filas = {".nyyn.", "nnyyyn", "nknnkn", "nnynnr", "rnrnrr", ".rrrr."}, pal = palL, borde = {0.25, 0.04, 0.02}})
    local palF = {w = {0.85, 0.72, 1}, l = {1, 1, 1}, k = {0.25, 0.1, 0.4}}
    -- (antes) fantasma de un solo color
    palF.m = {0.68, 0.55, 0.9}
    S({id = "fant_a", filas = {".wwww.", "wlwwww", "wkwwkw", "wwwwww", "wwkkwm", "w.wm.m"}, pal = palF, borde = {0.35, 0.2, 0.55}})
    S({id = "fant_b", filas = {".wwww.", "wlwwww", "wkwwkw", "wwwwww", "wwkkwm", ".wm.wm"}, pal = palF, borde = {0.35, 0.2, 0.55}})
    local palB = {g = {0.5, 1, 0.3}, l = {0.8, 1, 0.6}, d = {0.3, 0.75, 0.2}, a = {0.85, 1, 0.4}, k = {0.05, 0.1, 0.05}}
    -- (antes) baba sin brillos en los ojos
    palB.w = {1, 1, 1}
    S({id = "baba_a", filas = {"..a.a.", "..g.g.", ".gggg.", "glgggg", "gwkgwk", "gggggg", "dldldd"}, pal = palB, borde = OSC})
    S({id = "baba_b", filas = {".a..a.", ".g..g.", ".gggg.", ".lggg.", "gwkgwk", "gggggg", ".dldd."}, pal = palB, borde = OSC})
    -- enemigos del viaje (con silueta blanca para cuando les pegas)
    local function E(id, filas, pal) S({id = id, filas = filas, pal = pal, borde = OSC, blanco = true}) end
    local zumb = {"rr.......rr", "rlr.....rlr", ".rlrrrrrrr.", ".rrryyyrrr.", "..rryKyrr..", "..rrryrrr..", "...rrrrr...", "....ddd....", ".....d....."}
    E("zumbador", zumb, {r = C.rojo, l = {1, 0.6, 0.55}, d = {0.6, 0.1, 0.15}, y = C.amarillo, K = {0.2, 0.05, 0}})
    E("mini", zumb, {r = C.gris, l = {0.8, 0.8, 0.88}, d = {0.32, 0.32, 0.4}, y = C.amarillo, K = {0.2, 0.05, 0}})
    E("zigzag", {".....l.....", "....llm....", "...llmmm...", "..lmmmmmm..", ".lmmmppmmm.", "lmmmpwpmmmd", ".mmmmppmmd.", "..mmmmmmd..", "...mmmdd...", "....mdd....", ".....d....."},
        {m = C.morado, l = {0.8, 0.62, 1}, d = {0.35, 0.15, 0.6}, p = C.rosa, w = {1, 1, 1}})
    local palU = {c = {0.3, 0.95, 1, 0.9}, w = {1, 1, 1}, g = C.verde, l = {0.6, 1, 0.7}, y = C.amarillo, d = {0.1, 0.45, 0.25}}
    local ufo = {"......ccc......", ".....cwccc.....", "....ccccccc....", "..ggggggggggg..", ".gllgggggggggg.", "gyggyggyggyggyg", ".ddddddddddddd.", "...ddddddddd..."}
    E("tirador_a", ufo, palU)
    local ufo2 = {}
    for i = 1, #ufo do ufo2[i] = ufo[i] end
    ufo2[6] = "ggyggyggyggyggg"
    E("tirador_b", ufo2, palU)
    local fr, n8 = ARTE.pixRoca(8, {0.5, 0.42, 0.36}, 3)
    S({id = "roca", w = n8, h = n8, pix = fr, borde = OSC, blanco = true})
    local fr4, n4 = ARTE.pixRoca(4, {0.55, 0.46, 0.4}, 5)
    S({id = "roquita", w = n4, h = n4, pix = fr4, borde = OSC, blanco = true})
    E("kamikaze", {"n.......n", "nn.....nn", "nln...nln", ".nln.nln.", "..nnnnn..", "..nnRnn..", "...nRn...", "...nnn...", "....d...."},
        {n = C.naranja, l = {1, 0.85, 0.5}, R = C.rojo, d = {0.6, 0.25, 0}})
    local palS = {b = C.azul, B = {0.55, 0.8, 1}, g = C.gris, W = {1, 1, 1}, o = {0.25, 0.25, 0.32}, d = {0.3, 0.3, 0.4}, r = C.rojo, q = {0.35, 0.08, 0.08}}
    E("satelite_a", {".......r.......", ".......g.......", "bBbBb.gWg.bBbBb", "bbbbbogggobbbbb", "bBbBb.ggd.bBbBb", "......ddd......"}, palS)
    E("satelite_b", {".......q.......", ".......g.......", "bBbBb.gWg.bBbBb", "bbbbbogggobbbbb", "bBbBb.ggd.bBbBb", "......ddd......"}, palS)
    E("copo", {"c....c....c", ".c...c...c.", "..c.ccc.c..", "...cwwwc...", "..ccwWwcc..", "ccccWWWcccc", "..ccwWwcc..", "...cwwwc...", "..c.ccc.c..", ".c...c...c.", "c....c....c"},
        {c = C.cian, w = {0.8, 1, 1}, W = {1, 1, 1}})
    local palLl = {r = C.rojo, n = C.naranja, y = C.amarillo, W = {1, 1, 0.9}}
    local llama = {"...rrr...", "..rnnnr..", ".rnyyynr.", "rnyyWyynr", "rnyWWWynr", "rnyyWyynr", ".rnyyynr.", "..rnnnr..", "...rrr..."}
    E("llamarada_a", llama, palLl)
    local llama2 = {}
    for i = 1, #llama do llama2[i] = llama[i] end
    llama2[1] = "..r.r.r.."; llama2[4] = "rnyWyyynr"
    E("llamarada_b", llama2, palLl)
    E("pirata", {"....kkkkkkk....", "....kwkkkwk....", "rrrrrrrrrrrrrrr", "plllppppppppppd", ".ppppppppppppd.", "..ppppppppppd..", "...ppppppppd..."},
        {k = {0.1, 0.1, 0.12}, w = {1, 1, 1}, r = C.rojo, p = {0.38, 0.33, 0.33}, l = {0.58, 0.52, 0.52}, d = {0.2, 0.17, 0.17}})
    local palM = {p = {1, 0.4, 0.8, 0.92}, l = {1, 0.75, 0.9, 0.92}, w = {1, 1, 1}, k = {0.4, 0.05, 0.25}, d = {0.75, 0.2, 0.55, 0.92}}
    local med = {"....ppppp....", "..pplwppppp..", ".pplwppppppp.", ".pppkpppkppp.", "ppppppppppppp", "ddddddddddddd"}
    local function conCola(base, cola) local f = {} for i = 1, #base do f[i] = base[i] end for i = 1, #cola do f[#f + 1] = cola[i] end return f end
    E("medusa_a", conCola(med, {".p..p..p..p..", ".p..p..p..p..", "..p..p..p..p.", "..p.....p...."}), palM)
    E("medusa_b", conCola(med, {"..p..p..p..p.", "..p..p..p..p.", ".p..p..p..p..", "....p.....p.."}), palM)
    local medc = {"..ppp..", ".plppp.", "ppkpkpp", "ddddddd"}
    E("medusita_a", conCola(medc, {".p.p.p.", ".p...p."}), palM)
    E("medusita_b", conCola(medc, {"p.p.p.p", "..p.p.."}), palM)
    E("escupidor", {"..y.......y..", "...g.....g...", "....g...g....", "....ggggg....", "..ggggggggg..", ".glggggggggg.", ".gyKgggggyKg.", "ggggggggggggd",
        "ggggdddddgggd", "gggdkkkkkdggd", ".ggdkkkkkdgd.", ".gggdddddggd.", "..ggggggggd..", "....gggdd...."},
        {g = {0.45, 0.9, 0.3}, l = {0.75, 1, 0.6}, d = {0.25, 0.55, 0.15}, y = C.amarillo, K = {0.1, 0.1, 0}, k = {0.1, 0.15, 0.05}})
    local palRb = {m = C.morado, l = {0.8, 0.62, 1}, d = {0.35, 0.15, 0.6}, G = C.verde, k = {0.05, 0.15, 0.05}, w = {1, 1, 1}}
    E("rebote_a", {".lllllll.", "lmmmmmmmd", "lmGGmGGmd", "lmGkmGkmd", "lmmmmmmmd", "lmmwwwmmd", "lmmmmmmmd", "lmmmmmmmd", ".ddddddd."}, palRb)
    E("rebote_b", {".lllllll.", "lmmmmmmmd", "lmmGGmGGd", "lmmGkmGkd", "lmmmmmmmd", "lmmwwwmmd", "lmmmmmmmd", "lmmmmmmmd", ".ddddddd."}, palRb)
    -- balas y disparos
    S({id = "bala", filas = {".ppp.", "ppwpp", "pwWwp", "ppwpp", ".ppp."}, pal = {p = C.rosa, w = {1, 0.8, 0.95}, W = {1, 1, 1}}})
    S({id = "t_blaster", filas = {".w.", "ywy", "ywy", ".y.", ".y."}, pal = {y = C.amarillo, w = {1, 1, 0.85}}})
    S({id = "t_abanico", filas = {".n.", "nwn", ".n."}, pal = {n = C.naranja, w = {1, 0.95, 0.7}}})
    S({id = "t_laser", filas = {".w.", "cwc", "cwc", "cwc", "cwc", "cwc", "cwc", "cwc", ".c."}, pal = {c = {0.3, 0.95, 1, 0.85}, w = {0.9, 1, 1}}})
    S({id = "t_misil", filas = {".w.", "rwr", "rrr", "rrr", "drd", "y.y", ".n."}, pal = {r = C.rojo, w = {1, 1, 1}, d = {0.5, 0.1, 0.1}, y = C.amarillo, n = C.naranja}})
    S({id = "t_onda", filas = {".ggggg.", "gwwwwwg", ".ggggg."}, pal = {g = {0.23, 0.82, 0.44, 0.85}, w = {0.7, 1, 0.8, 0.9}}})
    S({id = "t_plasma", w = 9, h = 9, pix = function(x, y)
        local d = sqrt((x - 4) ^ 2 + (y - 4) ^ 2)
        if d > 4.3 then return nil end
        if d < 1.3 then return 1, 1, 1, 1 elseif d < 2.4 then return 1, 0.4, 0.8, 1 elseif d < 3.4 then return 0.61, 0.36, 1, 1 end
        return 0.45, 0.25, 0.85, 0.55
    end})
    -- premios del viaje
    local palMo = {y = C.amarillo, l = {1, 1, 0.75}, d = {0.75, 0.55, 0.1}, K = {0.8, 0.6, 0.1}}
    local bordeMo = {0.3, 0.2, 0.05}
    S({id = "mon_a", filas = {"..yyy..", ".ylyyy.", "ylyKyyd", "yyyKyyd", "yyyKyyd", ".yyyyd.", "..ddd.."}, pal = palMo, borde = bordeMo})
    S({id = "mon_b", filas = {"...yy..", "..ylyd.", "..yKyd.", "..yKyd.", "..yKyd.", "..yyyd.", "...dd.."}, pal = palMo, borde = bordeMo})
    S({id = "mon_c", filas = {"...y...", "...yd..", "...yd..", "...yd..", "...yd..", "...yd..", "...d..."}, pal = palMo, borde = bordeMo})
    S({id = "caja_vida", filas = {".lllllll.", "lgggggggd", "lgggwgggd", "lgggwgggd", "lgwwwwwgd", "lgggwgggd", "lgggwgggd", "lgggggggd", ".ddddddd."},
        pal = {l = {0.6, 1, 0.7}, g = C.verde, d = {0.1, 0.45, 0.2}, w = {1, 1, 1}}, borde = OSC})
    S({id = "caja_poder", filas = {".lllllll.", "lmmmmmmmd", "lmwwwmmmd", "lmwmmwmmd", "lmwwwmmmd", "lmwmmmmmd", "lmwmmmmmd", "lmmmmmmmd", ".ddddddd."},
        pal = {l = {0.8, 0.62, 1}, m = C.morado, d = {0.35, 0.15, 0.6}, w = {1, 1, 1}}, borde = OSC})
    S({id = "caja_bomba", filas = {".lllllll.", "lnnnnnwnd", "lnnnnknnd", "lnnkkknnd", "lnkkkkknd", "lnkWkkknd", "lnkkkkknd", "lnnkkknnd", ".ddddddd."},
        pal = {l = {1, 0.85, 0.5}, n = C.naranja, d = {0.6, 0.3, 0.05}, k = {0.15, 0.12, 0.18}, W = {0.8, 0.8, 0.9}, w = {1, 1, 0.6}}, borde = OSC})
    -- estacion espacial del mapa
    S({id = "estacion", filas = {".........r.........", ".........g.........", "bbbbb...ggg...bbbbb", "bBbBb.ggggggg.bBbBb", "bbbbbgglcccdggbbbbb",
        "bBbBbggcWccdggbBbBb", "bbbbbggccccdggbbbbb", "bBbBb.gdddddg.bBbBb", "bbbbb...ggg...bbbbb", ".........g.........", "........ggg........"},
        pal = {b = C.azul, B = {0.55, 0.8, 1}, g = {0.62, 0.64, 0.72}, l = {0.85, 0.87, 0.95}, c = C.cian, W = {1, 1, 1}, d = {0.32, 0.32, 0.4}, r = C.rojo}, borde = OSC})
    -- jefes (silueta blanca para el golpe)
    local f1, n1 = ARTE.pixRoca(18, JEFES[1].col, 9, true)
    S({id = "jefe1", w = n1, h = n1, pix = f1, borde = OSC, blanco = true})
    S({id = "jefe2", w = 29, h = 29, pix = ARTE.pixEsfera(14, JEFES[2].col, true), borde = OSC, blanco = true})
    local c3 = JEFES[3].col
    S({id = "jefe3", w = 53, h = 21, borde = OSC, blanco = true, pix = function(x, y)
        local X, Y = x - 26, y - 12
        if Y >= -4 then
            local w = 26 - (Y + 4) * 8 / 12
            if abs(X) > w + 0.01 then return nil end
            if Y == 2 and abs(X) < 21 and X % 4 == 0 then return 0.3, 0.95, 1, 1 end
            local f = 1.15 - (Y + 4) * 0.045
            if Y == -4 then f = 1.35 end
            if (X + 26) % 8 == 0 and Y > -4 then f = f * 0.75 end
            if abs(X) > w - 1 then f = f * 0.7 end
            if Y >= 6 then f = f * 0.8 end
            return c3[1] * f, c3[2] * f, c3[3] * f, 1
        end
        if abs(X) > 10 then return nil end
        if Y >= -10 and Y <= -8 and abs(X) <= 6 then
            if Y == -10 and X < 0 then return 0.8, 1, 1, 1 end
            return 0.3, 0.95 - (Y + 10) * 0.12, 1, 1
        end
        local f = (Y == -12) and 1.3 or 1
        if abs(X) == 10 then f = f * 0.7 end
        return 0.35 * f, 0.4 * f, 0.5 * f, 1
    end})
    local c4 = JEFES[4].col
    S({id = "jefe4", w = 33, h = 37, borde = OSC, blanco = true, pix = function(x, y)
        local dx, dy = x - 16, y - 18
        local e = abs(dx) / 16.5 + abs(dy) / 18.5
        if e > 1 then return nil end
        local d = sqrt(dx * dx + dy * dy)
        if d <= 8.3 then
            local f = 1 - max(0, d - 6) * 0.08 - ((dx + dy > 4) and 0.08 or 0)
            return f, f, f, 1
        end
        local f
        if dy < 0 then f = (dx < 0) and 1.25 or 1 else f = (dx < 0) and 0.85 or 0.62 end
        if abs(e - 0.62) < 0.035 or abs(dx) < 0.6 or abs(dy) < 0.6 then f = f * 1.25 end
        if e > 0.94 then f = f * 0.75 end
        return c4[1] * f, c4[2] * f, c4[3] * f, 1
    end})
    ARTE.img, ARTE.Q = ARTE.hoja(defs, 256)
    local Q = ARTE.Q
    local function centro(q) local _, _, w, h = q:getViewport(); return floor(w / 2), floor(h / 2) end
    ARTE.ROBOT = {quieto = Q.rob_q, paso = Q.rob_p, vuela = Q.rob_v}
    ARTE.TAL = {lado = {Q.tal_a, Q.tal_b}, abajo = {Q.tald_a, Q.tald_b}}
    ARTE.BICHO = {{Q.bicho1a, Q.bicho1b}, {Q.bicho2a, Q.bicho2b}, {Q.bicho3a, Q.bicho3b}}
    ARTE.DRON = {Q.dron_a, Q.dron_b}
    ARTE.LAVA = {Q.lava_a, Q.lava_b}
    ARTE.FANT = {Q.fant_a, Q.fant_b}
    ARTE.BABA = {Q.baba_a, Q.baba_b}
    ARTE.ENE = {}
    local function ene(tipo, ids, vel, a, oy)
        local A = {f = {}, fb = {}, vel = vel, a = a}
        for i, id in ipairs(ids) do A.f[i] = Q[id]; A.fb[i] = Q[id .. "_b"] end
        A.ox, A.oy = centro(A.f[1])
        if oy then A.oy = oy end
        ARTE.ENE[tipo] = A
    end
    ene("zumbador", {"zumbador"}); ene("mini", {"mini"}); ene("zigzag", {"zigzag"})
    ene("tirador", {"tirador_a", "tirador_b"}, 6, nil, 5)
    ene("roca", {"roca"}); ene("roquita", {"roquita"}); ene("kamikaze", {"kamikaze"})
    ene("satelite", {"satelite_a", "satelite_b"}, 4); ene("copo", {"copo"})
    ene("llamarada", {"llamarada_a", "llamarada_b"}, 12); ene("pirata", {"pirata"}, nil, nil, 4)
    ene("medusa", {"medusa_a", "medusa_b"}, 5, nil, 6); ene("medusita", {"medusita_a", "medusita_b"}, 5, nil, 4)
    ene("escupidor", {"escupidor"}, nil, nil, 9); ene("rebote", {"rebote_a", "rebote_b"}, 8)
    ARTE.JEFE = {}
    local OJ = {{19, 19}, {15, 19}, {27, 13}, {17, 19}}
    for t = 1, 4 do ARTE.JEFE[t] = {q = Q["jefe" .. t], qb = Q["jefe" .. t .. "_b"], ox = OJ[t][1], oy = OJ[t][2]} end
    ARTE.MONEDA = {Q.mon_a, Q.mon_b, Q.mon_c, Q.mon_b}
    ARTE.CAJA = {["+"] = Q.caja_vida, P = Q.caja_poder, B = Q.caja_bomba}
    ARTE.TIRO = {}
    for _, nm in ipairs({"blaster", "abanico", "laser", "misil", "onda", "plasma"}) do
        local q = Q["t_" .. nm]
        local ox, oy = centro(q)
        ARTE.TIRO[nm] = {q = q, ox = ox, oy = oy}
    end
    ARTE.TIRO.misiles = ARTE.TIRO.misil
    -- (idea de Maximo) armas nuevas: su dibujito en la tienda
    ARTE.TIRO.escopeta, ARTE.TIRO.anillo, ARTE.TIRO.enjambre, ARTE.TIRO.tridente = ARTE.TIRO.blaster, ARTE.TIRO.abanico, ARTE.TIRO.misil, ARTE.TIRO.laser
    ARTE.BALA = Q.bala
    ARTE.ESTACION = Q.estacion
end

-- ARTE: planetas dibujados pixel por pixel con luz, textura de su tipo, atmosfera
-- y anillos. Se guardan por tamano (se hacen la primera vez que se piden).
ARTE.GIGANTE = {tierra = {0.85, 0.65, 0.4}, roca = {0.7, 0.45, 0.28}, borde = {0.98, 0.85, 0.6}}
ARTE.planetasCache = {}
function ARTE.texPlaneta(pt, P, u, v)
    local R = ARTE.ruido
    pt = B(pt)   -- los planetas nuevos se pintan como el suyo, con sus colores
    if pt == 1 then
        local n = R(u * 2.2 + 5, v * 2.2 + 5, 1)
        if n > 0.55 then return P.tierra elseif n > 0.49 then return P.borde end
        return P.roca
    elseif pt == 2 or pt == 5 then
        for _, c in ipairs(ARTE.CRATERES) do
            local ex, ey = u - c[1], v - c[2]
            if ex * ex + ey * ey < c[3] * c[3] then return (ex + ey > 0) and ARTE.mul(P.tierra, 1.1) or ARTE.mul(P.tierra, 0.68) end
        end
        return (R(u * 3 + 2, v * 3 + 2, pt) > 0.58) and P.roca or P.tierra
    elseif pt == 3 then
        if abs(v) > 0.72 then return {0.97, 1, 1} end
        return (R(u * 3 + 1, v * 3 + 1, 3) > 0.55) and P.roca or P.tierra
    elseif pt == 4 then
        local n = R(u * 3 + 7, v * 3 + 7, 4)
        if abs(n - 0.5) < 0.06 then return nil, {1, 0.5 + n * 0.35, 0.1} end
        return {P.roca[1] * 0.95, P.roca[2] * 0.8, P.roca[3] * 0.8}
    elseif pt == 6 then
        local cell = floor((u + 1) * 3) * 7 + floor((v + 1) * 3)
        local f = 0.78 + ARTE.hash(cell, 1, 6) * 0.5
        return ARTE.mul((ARTE.hash(cell, 2, 6) > 0.6) and P.borde or P.tierra, f)
    elseif pt == 7 then
        local b = sin(v * 9 + R(u * 2, v * 2, 7) * 3)
        if b > 0.5 then return ARTE.mul(P.borde, 0.8) elseif b > -0.2 then return P.tierra end
        return P.roca
    end
    local b = sin(v * 11 + R(u * 2 + 1, v * 2, 8) * 2)
    if b > 0.3 then return {0.9, 0.7, 0.45} elseif b > -0.4 then return {0.72, 0.48, 0.3} end
    return {0.97, 0.88, 0.68}
end
function ARTE.planeta(pt, r)
    r = max(2, floor(r + 0.5))
    local cache = ARTE.planetasCache[pt]
    if not cache then cache = {}; ARTE.planetasCache[pt] = cache end
    if cache[r] then return cache[r] end
    local P = PLANETAS[pt] or ARTE.GIGANTE
    local pb = B(pt)
    -- local anillo = (pt == 3 or pt == 6 or pt == 8)   (antes: 8 era el gigante)
    local anillo = (pb == 3 or pb == 6 or pt == 99 or P.nombre == "ARCOIRIS" or P.nombre == "MARTE")
    local mx = anillo and (r + 5) or (r + 2)
    local my = r + 2
    local w, h = 2 * mx + 1, 2 * my + 1
    local id = love.image.newImageData(w, h)
    local rx, ry = r + 4.5, max(1.2, r * 0.26)
    for py = 0, h - 1 do for px = 0, w - 1 do
        local dx, dy = px - mx, py - my
        local d = sqrt(dx * dx + dy * dy)
        local rr = r + 0.4
        if pb == 5 then
            local a = math.atan2(dy, dx)
            rr = r * (0.8 + 0.28 * ARTE.ruido(cos(a) * 1.4 + 3, sin(a) * 1.4 + 3, r)) + 0.4
        end
        local enAnillo = false
        if anillo then
            local e = (dx / rx) ^ 2 + (dy / ry) ^ 2
            enAnillo = e <= 1 and e >= 0.6
        end
        local cr, cg, cb, ca
        if d <= rr and not (enAnillo and dy > 0) then
            local nx, ny = dx / rr, dy / rr
            local nz = sqrt(max(0, 1 - nx * nx - ny * ny))
            local lam = max(0, -0.6 * nx - 0.55 * ny + 0.58 * nz)
            local sh = floor((0.22 + 0.95 * lam) * 5 + ARTE.dither(px, py)) / 5 + 0.1
            local base, emis = ARTE.texPlaneta(pt, P, nx, ny)
            if emis then cr, cg, cb = emis[1], emis[2], emis[3]
            else cr, cg, cb = base[1] * sh, base[2] * sh, base[3] * sh end
            if d > rr - 1.3 and pt ~= 5 then
                local t = 0.3 * (0.4 + lam)
                cr, cg, cb = cr + (P.borde[1] - cr) * t, cg + (P.borde[2] - cg) * t, cb + (P.borde[3] - cb) * t
            end
            ca = 1
        elseif enAnillo then
            local t = (dx / rx + 1) / 2
            local banda = (floor(((dx / rx) ^ 2 + (dy / ry) ^ 2) * 7) % 2 == 0) and 1 or 0.78
            local f = (1.15 - t * 0.5) * banda
            cr, cg, cb, ca = P.borde[1] * f, P.borde[2] * f, P.borde[3] * f, 0.92
        elseif pt ~= 5 and d <= rr + 1.2 then
            local lit = max(0, (-dx - dy) / (d + 0.01) * 0.5 + 0.5)
            cr, cg, cb, ca = P.borde[1], P.borde[2], P.borde[3], 0.12 + 0.3 * lit
        end
        if cr then id:setPixel(px, py, max(0, min(1, cr)), max(0, min(1, cg)), max(0, min(1, cb)), ca) end
    end end
    local img = love.graphics.newImage(id)
    img:setFilter("nearest", "nearest")
    local res = {img = img, ox = mx, oy = my}
    cache[r] = res
    return res
end

-- ARTE: cielo de cada planeta (degradado, estrellas, astros y montanas). Uno por planeta.
function ARTE.crearCielos()
    local lg = love.graphics
    local alto = (SUP - 1) * T
    local g = love.math.newRandomGenerator(77)
    ARTE.cielo = {}
    local function astro(pt, r, x, y, a)
        local p = ARTE.planeta(pt, r)
        lg.setColor(1, 1, 1, a or 1)
        lg.draw(p.img, x - p.ox, y - p.oy)
    end
    local function brillo(x, y, r, c, a)
        for k = 4, 1, -1 do lg.setColor(c[1], c[2], c[3], a / k); lg.circle("fill", x, y, r * (1 + k * 0.45)) end
        lg.setColor(c[1], c[2], c[3], 1); lg.circle("fill", x, y, r)
    end
    local function sierra(col, base, amp, escala, semilla, forma)
        lg.setColor(col[1], col[2], col[3], 1)
        for x = 0, W - 1 do
            local h = base + ARTE.ruido(x / escala, 0.5, semilla) * amp
            if forma == "meseta" then h = floor(h / 6) * 6 + 2
            elseif forma == "picos" then h = h + (1 - abs(((x / 13) % 2) - 1)) * amp * 0.9
            elseif forma == "dientes" then h = h + ARTE.hash(floor(x / 3), 1, semilla) * amp * 0.5 end
            h = floor(h)
            lg.rectangle("fill", x, alto - h, 1, h)
        end
    end
    for z0, P in ipairs(PLANETAS) do
        local z = B(z0)   -- el cielo se arma como el de su planeta base, con sus colores
        local cv = lg.newCanvas(W, alto)
        lg.setCanvas(cv)
        lg.clear(0, 0, 0, 1)
        local arriba = {P.cielo[1] * 0.3, P.cielo[2] * 0.3, P.cielo[3] * 0.38}
        local abajo = {min(1, P.cielo[1] * 1.15 + P.borde[1] * 0.12), min(1, P.cielo[2] * 1.15 + P.borde[2] * 0.12), min(1, P.cielo[3] * 1.15 + P.borde[3] * 0.12)}
        for y = 0, alto - 1 do
            local t = (y / (alto - 1)) ^ 1.4
            lg.setColor(arriba[1] + (abajo[1] - arriba[1]) * t, arriba[2] + (abajo[2] - arriba[2]) * t, arriba[3] + (abajo[3] - arriba[3]) * t, 1)
            lg.rectangle("fill", 0, y, W, 1)
        end
        local claridad = (P.cielo[1] + P.cielo[2] + P.cielo[3]) / 3
        local nE = floor(70 * (1 - min(1, claridad * 2.2))) + 8
        for k = 1, nE do
            local sx, sy = g:random(0, W - 1), g:random(0, alto - 24)
            local a = (0.3 + g:random() * 0.6) * (1 - sy / alto)
            lg.setColor(1, 1, 1, a)
            lg.rectangle("fill", sx, sy, 1, 1)
            if k % 11 == 0 then lg.setColor(1, 1, 1, a * 0.4); lg.rectangle("fill", sx - 1, sy, 3, 1); lg.rectangle("fill", sx, sy - 1, 1, 3) end
        end
        local lejos = {P.cielo[1] * 0.55 + P.roca[1] * 0.35, P.cielo[2] * 0.55 + P.roca[2] * 0.35, P.cielo[3] * 0.55 + P.roca[3] * 0.35}
        local cerca = {P.roca[1] * 0.42 + P.hueco[1] * 0.4, P.roca[2] * 0.42 + P.hueco[2] * 0.4, P.roca[3] * 0.42 + P.hueco[3] * 0.4}
        if z == 1 then
            astro(99, 12, 160, 24); astro(2, 3, 118, 12)
            sierra(lejos, 8, 14, 22, 11, "meseta"); sierra(cerca, 3, 7, 12, 12)
        elseif z == 2 then
            astro(3, 15, 158, 26)
            sierra(lejos, 4, 8, 30, 21); sierra(cerca, 2, 4, 9, 22)
            lg.setColor(cerca[1] * 0.7, cerca[2] * 0.7, cerca[3] * 0.7, 1)
            lg.ellipse("fill", 70, alto - 3, 9, 2); lg.ellipse("fill", 140, alto - 2, 6, 1.5)
        elseif z == 3 then
            brillo(168, 18, 6, {1, 1, 0.92}, 0.2)
            for k = 1, 6 do lg.setColor(1, 1, 1, 0.12); lg.ellipse("fill", g:random(0, W), g:random(10, 36), g:random(14, 26), g:random(2, 4)) end
            sierra(lejos, 10, 10, 18, 31, "picos")
            lg.setColor(0.95, 1, 1, 1)
            for x = 0, W - 1 do
                local h = floor(10 + ARTE.ruido(x / 18, 0.5, 31) * 10 + (1 - abs(((x / 13) % 2) - 1)) * 9)
                if h > 20 then lg.rectangle("fill", x, alto - h, 1, 2) end
            end
            sierra(cerca, 3, 6, 10, 32)
        elseif z == 4 then
            brillo(165, 30, 14, {1, 0.35, 0.1}, 0.25)
            for k = 1, 8 do lg.setColor(0.1, 0.03, 0.02, 0.35); lg.ellipse("fill", g:random(0, W), g:random(4, 30), g:random(12, 30), g:random(2, 4)) end
            sierra(lejos, 6, 8, 20, 41)
            for _, vx in ipairs({60, 120}) do
                lg.setColor(lejos[1] * 0.8, lejos[2] * 0.8, lejos[3] * 0.8, 1)
                lg.polygon("fill", vx - 22, alto, vx - 3, alto - 26, vx + 3, alto - 26, vx + 22, alto)
                lg.setColor(1, 0.45, 0.1, 1)
                lg.rectangle("fill", vx - 3, alto - 27, 6, 2)
                lg.rectangle("fill", vx - 1, alto - 25, 1, 9); lg.rectangle("fill", vx + 2, alto - 25, 1, 13)
                lg.setColor(1, 0.85, 0.3, 1); lg.rectangle("fill", vx - 2, alto - 27, 4, 1)
                for k = 1, 5 do lg.setColor(0.3, 0.25, 0.25, 0.5 - k * 0.07); lg.circle("fill", vx + k * 3, alto - 30 - k * 4, 2 + k) end
            end
            sierra(cerca, 3, 6, 9, 42, "dientes")
        elseif z == 5 then
            brillo(36, 14, 2, {1, 1, 0.95}, 0.25)
            astro(5, 5, 150, 20); astro(5, 3, 175, 36); astro(5, 2, 120, 10); astro(5, 4, 92, 30)
            sierra(lejos, 6, 12, 8, 51, "dientes"); sierra(cerca, 2, 8, 5, 52, "dientes")
        elseif z == 6 then
            for k = 0, 2 do
                local cc = (k == 1) and {1, 0.5, 0.85} or {0.4, 1, 0.8}
                for x = 0, W - 1, 2 do
                    local yy = 14 + k * 7 + sin(x / 17 + k) * 5
                    lg.setColor(cc[1], cc[2], cc[3], 0.16); lg.rectangle("fill", x, yy, 2, 6)
                end
            end
            astro(6, 8, 150, 20); astro(3, 4, 178, 36)
            sierra(lejos, 6, 8, 20, 61)
            for k = 1, 9 do
                local sx, sh = g:random(0, W), g:random(10, 28)
                lg.setColor(lejos[1] * 1.1, lejos[2] * 1.1, min(1, lejos[3] * 1.3), 1)
                lg.polygon("fill", sx - 4, alto, sx, alto - sh, sx + 4, alto)
                lg.setColor(P.borde[1], P.borde[2], P.borde[3], 0.6); lg.line(sx, alto - sh, sx - 3, alto)
            end
            sierra(cerca, 3, 5, 10, 62)
        else
            astro(7, 14, 160, 24)
            for k = 1, 25 do lg.setColor(0.7, 1, 0.4, 0.3 + g:random() * 0.4); lg.rectangle("fill", g:random(0, W), g:random(20, alto - 10), 1, 1) end
            sierra(lejos, 7, 9, 16, 71)
            for k = 1, 7 do
                local sx, sh = g:random(0, W), g:random(10, 22)
                lg.setColor(cerca[1] * 1.3, cerca[2] * 1.3, cerca[3] * 1.3, 1)
                lg.rectangle("fill", sx, alto - sh, 2, sh)
                lg.ellipse("fill", sx + 1, alto - sh, 6, 3)
                lg.setColor(0.7, 1, 0.4, 0.8); lg.rectangle("fill", sx - 2, alto - sh - 1, 1, 1); lg.rectangle("fill", sx + 3, alto - sh, 1, 1)
            end
            sierra(cerca, 3, 5, 9, 72)
        end
        lg.setCanvas()
        ARTE.cielo[z0] = cv
    end
    -- (pedido de Maximo) el cielo del COMETA: es el espacio, sin montanas: estrellas, una estrella grande
    -- que brilla, planetas al fondo, una nebulosa y la cola del cometa saliendo hacia arriba
    -- (antes "do": un solo cielo de cometa) ahora tambien el del HALLEY, con su aureola azul
    -- for _, halley in ipairs({false, true}) do   (antes: solo normal y HALLEY)
    for _, tipo in ipairs({{"relampago", C.amarillo}, {"normal", C.verde}, {"lento", C.rojo}, {"halley", C.azul}}) do
        local halley = tipo[1] == "halley"
        local ac = tipo[2]
        local cv = lg.newCanvas(W, alto)
        lg.setCanvas(cv)
        lg.clear(0.01, 0.01, 0.04, 1)
        for y = 0, alto - 1 do   -- casi negro, un poquito azul abajo
            local t = y / (alto - 1)
            lg.setColor(0.01 + 0.03 * t, 0.01 + 0.04 * t, 0.04 + 0.1 * t, 1); lg.rectangle("fill", 0, y, W, 1)
        end
        for k = 1, 10 do   -- nebulosa morada y azul
            local nx, ny = 20 + k * 9 + g:random(-6, 6), 18 + sin(k * 0.9) * 10
            lg.setColor((k % 2 == 0) and 0.45 or 0.2, 0.15, (k % 2 == 0) and 0.6 or 0.7, 0.07)
            lg.ellipse("fill", nx, ny, g:random(14, 24), g:random(5, 9))
        end
        for k = 1, 140 do   -- muchas estrellas
            local sx, sy = g:random(0, W - 1), g:random(0, alto - 2)
            local a = 0.3 + g:random() * 0.7
            lg.setColor(1, 1, (k % 5 == 0) and 0.8 or 1, a); lg.rectangle("fill", sx, sy, 1, 1)
            if k % 13 == 0 then lg.setColor(1, 1, 1, a * 0.4); lg.rectangle("fill", sx - 1, sy, 3, 1); lg.rectangle("fill", sx, sy - 1, 1, 3) end
        end
        brillo(160, 22, 7, {1, 0.95, 0.75}, 0.35)   -- la estrella (un sol lejano)
        astro(1, 9, 42, 30)     -- planetas al fondo
        astro(6, 5, 112, 14)
        astro(2, 3, 186, 52, 0.9)
        do   -- (antes "if halley then": ahora cada cometa tiene su aureola de su color; la del HALLEY es la mas fuerte)
            local fz = halley and 1 or 0.6
            -- (idea de Maximo) el HALLEY irradia azul: una aureola grande azul alrededor (anillos que brillan)
            for k = 12, 1, -1 do
                -- lg.setColor(0.2, 0.55, 1, 0.035 * k / 4)   (antes: solo azul)
                lg.setColor(ac[1], ac[2], ac[3], 0.035 * k / 4 * fz); lg.ellipse("fill", W / 2, alto + 10, 70 + k * 7, 40 + k * 5)
            end
            for k = 0, 2 do
                -- lg.setColor(0.45, 0.8, 1, 0.35 - k * 0.1)   (antes)
                lg.setColor(min(1, ac[1] + 0.2), min(1, ac[2] + 0.2), min(1, ac[3] + 0.2), (0.35 - k * 0.1) * fz); lg.setLineWidth(1)
                lg.ellipse("line", W / 2, alto + 10, 92 + k * 14, 52 + k * 9)
            end
            for k = 1, 40 do   -- chispas azules en la aureola
                local an = math.pi + (k / 40) * math.pi
                local rr = 92 + g:random(-6, 20)
                lg.setColor(min(1, ac[1] + 0.35), min(1, ac[2] + 0.35), min(1, ac[3] + 0.35), (0.5 + g:random() * 0.5) * fz)
                lg.rectangle("fill", floor(W / 2 + cos(an) * rr), floor(alto + 10 + sin(an) * rr * 0.57), 1, 1)
            end
        end
        for k = 1, 30 do   -- la cola del cometa (se va hacia arriba a la derecha)
            local p = k / 30
            -- lg.setColor(0.6, 0.9, 1, 0.22 * (1 - p))   (antes: igual en los dos)
            -- if halley then lg.setColor(0.35, 0.65, 1, 0.32 * (1 - p)) else lg.setColor(0.6, 0.9, 1, 0.22 * (1 - p)) end   (antes)
            lg.setColor(min(1, ac[1] + 0.15), min(1, ac[2] + 0.15), min(1, ac[3] + 0.15), (halley and 0.32 or 0.24) * (1 - p))
            lg.circle("fill", 100 + p * 70, alto - 2 - p * 60, 7 * (1 - p) + 1)
        end
        lg.setCanvas()
        -- ARTE.cielo.cometa = cv   (antes)
        -- if halley then ARTE.cielo.halley = cv else ARTE.cielo.cometa = cv end   (antes)
        ARTE.cielo["cometa_" .. tipo[1]] = cv
        if tipo[1] == "normal" then ARTE.cielo.cometa = cv end
    end
    lg.setColor(1, 1, 1, 1)
end

-- ARTE: fondo del espacio (nebulosas suaves y polvo de estrellas), se repite hacia abajo
-- nebulosa suave con ruido (se repite de arriba a abajo para poder deslizarla),
-- en pocos niveles con tramado para que se vea pixel art; se hace una sola vez al cargar
function ARTE.crearEspacio()
    local id = love.image.newImageData(W, H)
    local noise = love.math.noise
    local R = H / 6.283 / 28
    for y = 0, H - 1 do
        local an = y / H * 6.283
        local cy, sy = cos(an) * R, sin(an) * R
        for x = 0, W - 1 do
            local u = x / 28
            local n = noise(u, cy, sy) * 0.6 + noise(u * 2.1 + 7, cy * 2.1, sy * 2.1) * 0.3 + noise(u * 4.3, cy * 4.3 + 3, sy * 4.3) * 0.1
            local v = (n - 0.45) / 0.4
            if v > 0 then
                if v > 1 then v = 1 end
                local q = floor(v * 4 + ARTE.BAYER[(y % 4) * 4 + x % 4 + 1] / 16)
                if q > 0 then
                    local a = q * 0.045
                    id:setPixel(x, y, a, a, a, a)   -- premultiplicado
                end
            end
        end
    end
    -- polvo de estrellas fijo
    local g = love.math.newRandomGenerator(5)
    for k = 1, 160 do
        local x, y = g:random(0, W - 1), g:random(0, H - 1)
        local a = 0.12 + g:random() * 0.3
        id:setPixel(x, y, a, a, a, a)
    end
    ARTE.espacio = love.graphics.newImage(id)
    ARTE.espacio:setFilter("nearest", "nearest")
end
--[==[ antes (nebulosa con circulos, se veian burbujas):
function ARTE.crearEspacio()
    local lg = love.graphics
    local cv = lg.newCanvas(W, H)
    lg.setCanvas(cv)
    lg.clear(0, 0, 0, 0)
    local g = love.math.newRandomGenerator(5)
    for k = 1, 40 do
        local x, y, r = g:random(0, W), g:random(0, H), g:random(12, 42)
        lg.setColor(1, 1, 1, 0.02 + g:random() * 0.03)
        for dy = -H, H, H do lg.circle("fill", x, y + dy, r); lg.circle("fill", x + r * 0.4, y + dy - r * 0.3, r * 0.6) end
    end
    for k = 1, 160 do
        local x, y = g:random(0, W - 1), g:random(0, H - 1)
        lg.setColor(1, 1, 1, 0.12 + g:random() * 0.3)
        lg.rectangle("fill", x, y, 1, 1)
    end
    lg.setCanvas()
    lg.setColor(1, 1, 1, 1)
    ARTE.espacio = cv
end
]==]
function ARTE.fondoEspacio(tinte, desliza)
    local lg = love.graphics
    lg.setBlendMode("alpha", "premultiplied")
    lg.setColor(tinte[1], tinte[2], tinte[3], 1)
    if desliza then
        local oy = floor((tiempo * 6) % H)
        lg.draw(ARTE.espacio, 0, oy); lg.draw(ARTE.espacio, 0, oy - H)
    else lg.draw(ARTE.espacio, 0, 0) end
    lg.setBlendMode("alpha")
end

function ARTE.crearTodo()
    ARTE.crearFuente()
    ARTE.crearSprites()
    ARTE.crearCielos()
    ARTE.crearEspacio()
end

local function crearEstrellas()
    for i = 1, 70 do
        ESTRELLAS[i] = {x = rnd() * W, y = rnd() * H, capa = rnd(1, 3), b = 0.4 + rnd() * 0.6}
    end
end

-- =====================================================================
-- MINA (aterrizar en un planeta)
-- =====================================================================
local function letra(c, r)
    -- if c < 1 or c > COLS or r > mina.prof then return "b" end   (antes: a los lados habia pared)
    c = (c - 1) % COLS + 1   -- (idea de Maximo) EL PLANETA ES REDONDO: la columna 0 es la ultima
    if r > mina.prof then return "b" end
    if r < 1 then return "." end
    return mina.mapa[r][c]
end
local function solido(c, r) return letra(c, r) ~= "." end
local function hayColision(x, y, w, h)
    local c1, c2 = floor(x / T) + 1, floor((x + w - 0.001) / T) + 1
    local r1, r2 = floor(y / T) + 1, floor((y + h - 0.001) / T) + 1
    for r = r1, r2 do for c = c1, c2 do if solido(c, r) then return true end end end
    return false
end

local function moverCuerpo(p, dt)
    p.x = p.x + p.vx * dt
    if hayColision(p.x, p.y, p.w, p.h) then
        if p.vx > 0 then p.x = floor((p.x + p.w) / T) * T - p.w - 0.001
        elseif p.vx < 0 then p.x = floor(p.x / T + 1) * T end
        p.vx = 0
    end
    local antes = p.vy
    p.y = p.y + p.vy * dt
    p.suelo = false
    if hayColision(p.x, p.y, p.w, p.h) then
        if p.vy > 0 then p.y = floor((p.y + p.h) / T) * T - p.h - 0.001; p.suelo = true
        elseif p.vy < 0 then p.y = floor(p.y / T + 1) * T end
        p.vy = 0
    end
    return antes
end

local function metros() return max(0, floor((j.y + j.h) / T) + 1 - SUP) end
-- local function fuerza() return save.taladro + (FUERZA_PUNTA[save.punta] or 0) end   (antes)
local function fuerza() return Taller.base() + (FUERZA_PUNTA[save.punta] or 0) end   -- (idea de Maximo) cuenta los taladros del TALLER
Mina.META = 0.4    -- con el 40% de los minerales sacados el planeta queda MINADO (+1 llave)
-- function Mina.llavesNucleo(nodo) return 2 + ((nodo.riqueza == 3) and 1 or 0) end   (antes)
function Mina.llavesNucleo(nodo) return 2 + ((nodo.riqueza == 3) and 1 or 0) + (nodo.cometa and (nodo.tc and nodo.tc.llaves or 3) or 0) end   -- el COMETA da llaves de mas
function Mina.filaNucleo() return mina.prof - 3 end

function Mina.generar(nodo)
    local P = PLANETAS[nodo.pt]
    -- if nodo.cometa then P = Mapa.COMETA end   (antes: un solo tipo)
    if nodo.cometa then P = nodo.tc and nodo.tc.P or Mapa.COMETA end   -- (idea de Maximo) el COMETA: hielo con muchisimos minerales
    local g = love.math.newRandomGenerator(nodo.semilla)
    local function al(a, b) if a then return g:random(a, b) end return g:random() end
    local D = nodo.prof
    local prof = SUP + D + 3
    local m = {pt = nodo.pt, p = P, prof = prof, mapa = {}, bichos = {}, nodo = nodo}
    local mapa = m.mapa
    local sector = save.sector
    for r = 1, prof do
        local fila = {}
        for c = 1, COLS do
            local ch = "."
            if r >= SUP then
                local d = r - SUP
                local eff = d + (sector - 1) * 5 + P.bono + (P.duro or 0)
                local x = al()
                local pr = min(0.45, 0.1 + eff * 0.004)
                local pp = (eff >= 30) and min(0.2, (eff - 30) * 0.004) or 0
                local pd = (eff >= 75) and min(0.16, (eff - 75) * 0.003) or 0
                if x < pd then ch = "d" elseif x < pd + pp then ch = "p" elseif x < pd + pp + pr then ch = "r" else ch = "t" end
                if P.hielo and al() < 0.3 then ch = "h" end
                if eff > 15 and al() < (P.gas or 0.02) then ch = "g" end
                if d >= 2 and al() < P.rico then
                    local total, cand = 0, {}
                    for i, mi in ipairs(MIN) do
                        local ok = eff >= mi.desde or (i == P.fav and eff >= mi.desde * 0.5)
                        if ok then
                            local peso = mi.peso * ((i == P.fav) and 3 or 1)
                            cand[#cand + 1] = i; cand[#cand + 1] = peso; total = total + peso
                        end
                    end
                    local tiro = al() * total
                    for k = 1, #cand, 2 do
                        tiro = tiro - cand[k + 1]
                        if tiro <= 0 then ch = MINCH[cand[k]]; break end
                    end
                end
                if d < 3 then ch = P.hielo and ((al() < 0.3) and "h" or "t") or "t" end
            end
            fila[c] = ch
        end
        mapa[r] = fila
    end
    local function mancha(r0, c0, rad, ch, respeta)
        for r = r0 - rad, r0 + rad do
            for c = c0 - rad, c0 + rad do
                if r > SUP + 3 and r < prof - 6 and c >= 1 and c <= COLS and (r - r0) ^ 2 + (c - c0) ^ 2 <= rad * rad + 1 then
                    if not (respeta and CUADRO[mapa[r][c]] and CUADRO[mapa[r][c]].mineral) then mapa[r][c] = ch end
                end
            end
        end
    end
    -- cuevas
    local nc = floor(P.cuevas * D / 60) + 2
    for k = 1, nc do
        local d = al(8, max(9, D - 6))
        mancha(SUP + d, al(2, COLS - 1), al(1, (d > 30) and 3 or 2), ".", true)
    end
    -- lava: en el planeta de lava desde poco hondo; en los otros solo muy hondo
    local nl = floor(P.lava * D / 60)
    if P.lava > 0 and P.lava < 10 then nl = (D > 50) and P.lava or 0 end
    for k = 1, nl do
        local desde = (P.lava >= 10) and 8 or floor(D * 0.6)
        local d = al(desde, max(desde + 1, D - 5))
        mancha(SUP + d, al(1, COLS), al(0, 1), "~", false)
    end
    -- cajas con gemas raras
    m.gemas = {}
    for k = 1, nodo.riqueza do
        local r, c = SUP + al(floor(D * 0.3), D - 4), al(2, COLS - 1)
        mapa[r][c] = "c"
    end
    -- el fondo: roca que no se rompe y la sala del NUCLEO
    for r = prof - 2, prof do for c = 1, COLS do mapa[r][c] = "b" end end
    local cc = math.ceil(COLS / 2)
    for r = prof - 6, prof - 3 do for c = cc - 4, cc + 4 do mapa[r][c] = "." end end
    if not save.nucleos[nodo.i] then mapa[prof - 3][cc] = "n" end
    -- cuantos minerales tiene (para saber cuando el planeta esta MINADO)
    local total = 0
    for r = SUP, prof do for c = 1, COLS do local q = CUADRO[mapa[r][c]]; if q and q.mineral then total = total + 1 end end end
    m.minTotal = max(1, total)
    m.sacados = 0
    -- enemigos
    local lista = P.enemigos
    local prob = min(0.09, 0.035 + sector * 0.003)
    local function poner(b) if #m.bichos < 35 then m.bichos[#m.bichos + 1] = b end end
    for r = SUP + 12, prof - 4 do
        for c = 2, COLS - 1 do
            if mapa[r][c] == "." then
                local tipo = lista[al(1, #lista)]
                if (tipo == "bicho" or tipo == "baba") and mapa[r + 1][c] ~= "." and mapa[r][c - 1] == "." and al() < prob then
                    poner({tipo = tipo, x = (c - 1) * T + 1, y = (r - 1) * T + ((tipo == "baba") and 3 or 3), vx = (al() < 0.5 and -1 or 1) * (12 + al() * 12),
                        vy = 0, w = 6, h = 5, fase = al() * 6, espera = 1 + al() * 2})
                elseif tipo == "dron" and mapa[r - 1][c] == "." and al() < prob * 0.7 then
                    poner({tipo = "dron", x = (c - 1) * T + 1, y = (r - 1) * T + 1, y0 = (r - 1) * T + 1, vx = (al() < 0.5 and -1 or 1) * 20,
                        vy = 0, w = 7, h = 5, fase = al() * 6})
                end
            elseif mapa[r][c] == "~" and lista[1] == "lava" and mapa[r - 1][c] ~= "~" and mapa[r - 1][c] ~= "c" and al() < 0.15 then
                mapa[r - 1][c] = "."
                poner({tipo = "lava", x = (c - 1) * T + 1, y = (r - 1) * T, y0 = (r - 1) * T, vy = 0, vx = 0, espera = 1 + al() * 3, w = 6, h = 6, fase = al() * 6})
            end
        end
    end
    if lista[1] == "fantasma" then
        for k = 1, 4 + min(8, floor(sector / 2)) do
            poner({tipo = "fantasma", x = 8 + al() * (COLS * T - 20), y = (SUP + al(15, max(16, D - 4))) * T, w = 6, h = 6, fase = al() * 6, vx = 0, vy = 0})
            -- (antes) poner({tipo = "fantasma", x = 8 + al() * 180, y = (SUP + al(15, max(16, D - 4))) * T, w = 6, h = 6, fase = al() * 6, vx = 0, vy = 0})
        end
    end
    return m
end

local function irSuperficie()
    j.x, j.y = 64, (SUP - 1) * T - j.h - 0.001
    j.vx, j.vy, j.dig = 0, 0, nil
    j.enZona = "llegada"
    G.camY = 0
end

local function nuevoRobot()
    j = {x = 64, y = 0, w = 6, h = 7, vx = 0, vy = 0, mira = 1, suelo = false, dig = nil, inv = 0,
        helice = 0, avisoNec = 0, enZona = "llegada", alarma = 0, tGas = 0}
    j.vida = valorDe("blindaje")
    j.gas = valorDe("tanque")
end

function Mina.entrar(i)
    local nodo = G.nodos[i]
    if not minas[i] then minas[i] = Mina.generar(nodo) end
    mina = minas[i]
    nuevoRobot()
    irSuperficie()
    limpiarEfectos()
    G.rescate = nil
    G.dinamitas = {}
    G.estado = "mina"
    save.tipos[nodo.pt] = true
    revisarMedallas()
    tocarMusica("mina")
    G.nucleoCerca = false
    if not G.ayudas.mina then
        ayuda("mina", "ABAJO CAVA. ARRIBA O A VUELA. LLEGA AL NUCLEO (HASTA ABAJO) PARA GANAR LLAVES. VENDE EN TU NAVE")
    elseif save.nucleos[i] then
        avisar(nodo.nombre .. ": " .. mina.p.txt .. ". YA TOMASTE SU NUCLEO", C.cian, 3)
    else
        avisar(nodo.nombre .. ": " .. mina.p.txt .. ". EL NUCLEO DA " .. Mina.llavesNucleo(nodo) .. " LLAVES!", C.cian, 3.5)
    end
end

local function danar(n, txt)
    if j.inv > 0 or G.rescate then return end
    if (save.escudo or 0) > 0 then   -- el ESCUDO se usa solo y te salva del golpe
        save.escudo = save.escudo - 1
        j.inv = 1
        chispazo(j.x + 3, j.y + 3, 10, {C.cian, C.blanco})
        sonar(SFX.tele)
        avisar("TU ESCUDO TE SALVO! TE QUEDAN " .. save.escudo, C.cian, 1.5)
        return
    end
    n = max(1, floor(n * modoDanio()))
    j.vida = j.vida - n
    j.inv = 1
    G.temblor = 0.25
    sonar(SFX.danio)
    flotar("-" .. n, j.x - 2, j.y - 6, C.rojo)
    if txt then avisar(txt, C.rojo, 1.5) end
    if j.vida <= 0 then
        j.vida = 0
        G.rescate = {t = 0, porque = "TU ROBOT SE DANO MUCHO"}
    end
end

local function terminarRescate()
    -- for i = 1, #MIN do save.carga[i] = floor((save.carga[i] or 0) / 2) end   (antes)
    local asegurado = (save.seguro or 0) > 0 and cargaTotal() > 0
    if asegurado then save.seguro = save.seguro - 1
    else for i = 1, #MIN do save.carga[i] = floor((save.carga[i] or 0) / 2) end end
    irSuperficie()
    j.vida = valorDe("blindaje")
    j.gas = max(j.gas, valorDe("tanque") * 0.5)
    G.rescate = nil
    -- avisar("UN DRON TE RESCATO. PERDISTE LA MITAD DE LA CARGA", C.amarillo, 3.5)   (antes)
    avisar(asegurado and "UN DRON TE RESCATO. TU SEGURO CUIDO TODA LA CARGA!" or "UN DRON TE RESCATO. PERDISTE LA MITAD DE LA CARGA", C.amarillo, 3.5)
    guardar()
end

local function vender()
    local total, lista = 0, {}
    for i = 1, #MIN do
        local n = save.carga[i] or 0
        -- (idea de Maximo) lo que falta para tu siguiente taladro se GUARDA para el TALLER
        local guarda = Taller.guardar(i, n)
        if guarda > 0 then
            n = n - guarda
            lista[#lista + 1] = {nombre = MIN[i].nombre .. " AL TALLER", n = guarda, val = 0, col = MIN[i].col}
        end
        if n > 0 then
            local v = n * precioMineral(i)
            total = total + v
            lista[#lista + 1] = {nombre = MIN[i].nombre, n = n, val = v, col = MIN[i].col}
        end
    end
    save.carga = {}
    save.dinero = save.dinero + total
    save.total = save.total + total
    if total > 0 then medalla("venta") end
    return total, lista
end

function Mina.abrirNave()
    local total, lista = vender()
    j.vida = valorDe("blindaje")
    local falta = valorDe("tanque") - j.gas
    local costo = max(0, math.ceil(falta))
    local paga = min(save.dinero, costo)
    save.dinero = save.dinero - paga
    j.gas = valorDe("tanque")
    G.venta = {total = total, lista = lista, t = 0, gas = paga, regalo = paga < costo}
    G.estado = "naveMenu"
    G.menu.nave = 1
    if total > 0 then sonar(SFX.compra) else sonar(SFX.gas) end
    revisarMedallas()
    guardar()
end

local function tiempoCavar(ch)
    local q = CUADRO[ch]
    -- return (0.1 + 0.17 * q.dureza) * 3 / (2 + save.taladro) * (RAPIDEZ_PUNTA[save.punta] or 1)   (antes)
    -- return (0.1 + 0.17 * q.dureza) * 3 / (2 + Taller.base()) * (RAPIDEZ_PUNTA[save.punta] or 1) / Taller.rapidez()   (antes)
    -- (idea de Maximo) en los planetas MUY CORRUPTOS la roca es MUCHO mas dura: se cava 3 veces mas lento
    local duro = (mina and mina.corr == 2 and ch ~= "c" and ch ~= "n") and 3 or 1
    return (0.1 + 0.17 * q.dureza) * 3 / (2 + Taller.base()) * (RAPIDEZ_PUNTA[save.punta] or 1) / Taller.rapidez() * duro
end

local function sacarCuadro(c, r, porDinamita)
    c = (c - 1) % COLS + 1   -- planeta redondo
    local ch = letra(c, r)
    if ch == "." or ch == "b" then return end
    local q = CUADRO[ch]
    local cx, cy = (c - 1) * T + 4, (r - 1) * T + 4
    mina.mapa[r][c] = "."
    if Taller.LGX then Taller.LGX.cavo(ch) end   -- (logros) cuenta lo que cavas
    local P = mina.p
    if q.mineral then
        local mi = MIN[q.mineral]
        mina.sacados = mina.sacados + 1
        local i = mina.nodo.i
        if not save.minados[i] and mina.sacados >= mina.minTotal * Mina.META then
            save.minados[i] = true
            ganarLlaves(1, "PLANETA MINADO!")
            sonar(SFX.gema)
            guardar()
        end
        if cargaTotal() >= valorDe("bodega") then
            flotar("LLENO!", cx - 10, cy - 6, C.rojo)
            avisar("BODEGA LLENA! VUELVE A TU NAVE A VENDER", C.rojo, 2)
            chispazo(cx, cy, 4, {mi.col})
        else
            save.carga[q.mineral] = (save.carga[q.mineral] or 0) + 1
            if Taller.LGX then Taller.LGX.mineral(q.mineral) end   -- (logros) el mineral entro a la bodega
            flotar("+" .. mi.nombre, cx - textoAncho("+" .. mi.nombre) / 2, cy - 6, mi.col)
            if rnd() * 100 < valorDe("suerte") and cargaTotal() < valorDe("bodega") then   -- (idea de Maximo) SUERTE: mineral doble
                save.carga[q.mineral] = save.carga[q.mineral] + 1
                flotar("X2 SUERTE!", cx - 18, cy - 14, C.verde)
            end
            chispazo(cx, cy, 8, {mi.col, C.blanco})
            sonar((q.mineral >= 5) and SFX.raro or SFX.mineral)
            if tienePoder("iman") and not porDinamita then
                for _, v in ipairs({{-1, 0}, {1, 0}, {0, -1}, {0, 1}}) do
                    local l = letra(c + v[1], r + v[2])
                    local q2 = CUADRO[l]
                    if q2 and q2.mineral and q2.nec <= fuerza() and r + v[2] >= SUP then
                        chispazo((c + v[1] - 1) * T + 4, (r + v[2] - 1) * T + 4, 6, {C.rojo, C.blanco})
                        sacarCuadro(c + v[1], r + v[2], true)
                    end
                end
            end
        end
    elseif ch == "c" then
        local premio = 200 * save.sector
        save.gemas = save.gemas + 1
        save.dinero = save.dinero + premio
        save.total = save.total + premio
        avisar("GEMA RARA! +$" .. premio .. "  TIENES " .. save.gemas, C.rosa, 3)
        sonar(SFX.gema)
        chispazo(cx, cy, 16, ARCOIRIS)
        medalla("gema")
        if rnd() < 0.08 then Taller.encontrarHorno("caja") end   -- (idea de Maximo) muy rara vez trae el HORNO
        guardar()
    elseif ch == "~" then
        if not porDinamita and not tienePoder("fuego") then danar(floor(valorDe("blindaje") * 0.25) + 4, "AY! LAVA. LA PUNTA DE FUEGO TE PROTEGE")
        elseif not porDinamita then flotar("FUEGO!", cx - 10, cy - 6, C.naranja) end
        chispazo(cx, cy, 10, {C.naranja, C.amarillo, C.rojo})
    elseif ch == "g" then
        if not porDinamita then
            danar(10, "BUM! ERA ROCA CON GAS")
            sonar(SFX.boom)
            for dr = -1, 1 do for dc = -1, 1 do
                local l = letra(c + dc, r + dr)
                if (l == "t" or l == "r" or l == "h") and r + dr >= SUP then mina.mapa[r + dr][(c + dc - 1) % COLS + 1] = "." end
            end end
        end
        chispazo(cx, cy, 14, {C.verde, C.amarillo, C.blanco})
    elseif ch == "n" then
        local premio = 500 * save.sector
        save.nucleos[mina.nodo.i] = true
        if mina.nodo.cometa then medalla("cometa") end
        if mina.nodo.tc and mina.nodo.tc.id == "halley" then medalla("halley") end
        save.dinero = save.dinero + premio
        save.total = save.total + premio
        ganarLlaves(Mina.llavesNucleo(mina.nodo), "NUCLEO! +$" .. premio .. " Y")
        G.aviso.t = 5
        G.flash = 0.5
        sonar(SFX.gema)
        chispazo(cx, cy, 30, ARCOIRIS)
        medalla("nucleo")
        Corr.nucleoRoto(cx, cy)   -- (idea de Maximo) curar el planeta corrupto o hacerlo EXPLOTAR
        if mina.nodo.gigante then Taller.encontrarHorno("nucleo") end   -- (idea de Maximo) el nucleo GIGANTE trae el HORNO
        revisarMedallas()
        guardar()
    else
        chispazo(cx, cy, 4, {P.tierra, P.roca})
    end
end

local function intentarCavar(c, r, dir)
    -- if c < 1 or c > COLS or r < SUP then return false end   (antes)
    if r < SUP then return false end
    local cReal = c                 -- para moverse (puede ser 0 o COLS + 1 en la orilla)
    c = (c - 1) % COLS + 1          -- planeta redondo: el cuadro de verdad
    local ch = letra(c, r)
    if ch == "." then return false end
    local q = CUADRO[ch]
    if fuerza() < q.nec then
        if j.avisoNec <= 0 then
            j.avisoNec = 1.5
            sonar(SFX.no)
            if q.nec > 20 then avisar("ESTA ROCA NO SE PUEDE ROMPER", C.gris, 1.5)
            else avisar("MUY DURO! NECESITAS FUERZA " .. q.nec .. ". MEJORA EL TALADRO", C.rojo, 2) end
        end
        return false
    end
    local x1, y1 = (cReal - 1) * T + 1, (r - 1) * T + 1
    if dir ~= "abajo" then y1 = j.y end
    j.dig = {c = c, r = r, t = 0, dur = tiempoCavar(ch), x0 = j.x, y0 = j.y, x1 = x1, y1 = y1, dir = dir, son = 0}
    j.vx, j.vy = 0, 0
    return true
end

function Mina.dinamita()
    if save.dinamita <= 0 then avisar("NO TIENES DINAMITA. COMPRA EN LA ESTACION", C.gris, 2); sonar(SFX.no); return end
    if metros() < 1 then avisar("AQUI NO! BAJA A LA MINA", C.gris, 1.5); sonar(SFX.no); return end
    save.dinamita = save.dinamita - 1
    G.dinamitas[#G.dinamitas + 1] = {x = j.x + 3, y = j.y + j.h - 2, t = 1.3}
    sonar(SFX.mecha)
    avisar("ALEJATE! 3, 2, 1...", C.naranja, 1.3)
end

local function explotar(d)
    local c, r = floor(d.x / T) + 1, floor(d.y / T) + 1
    for dr = -1, 1 do for dc = -1, 1 do
        local l = letra(c + dc, r + dr)
        if l ~= "." and l ~= "b" and l ~= "n" and r + dr >= SUP then sacarCuadro(c + dc, r + dr, true) end
    end end
    for i = #mina.bichos, 1, -1 do
        local b = mina.bichos[i]
        if abs(b.x + 3 - d.x) < 20 and abs(b.y + 3 - d.y) < 20 then quitar(mina.bichos, i) end
    end
    if abs(j.x + 3 - d.x) < 14 and abs(j.y + 3 - d.y) < 14 then danar(8, "TE ALCANZO LA EXPLOSION") end
    sonar(SFX.boom)
    G.temblor = 0.4
    chispazo(d.x, d.y, 24, {C.naranja, C.amarillo, C.rojo, C.gris})
end

function Mina.teleporte()
    if save.teleporte <= 0 then avisar("NO TIENES TELEPORTE. COMPRA EN LA ESTACION", C.gris, 2); sonar(SFX.no); return end
    if metros() < 2 then avisar("YA ESTAS ARRIBA", C.gris, 1.2); return end
    save.teleporte = save.teleporte - 1
    chispazo(j.x + 3, j.y + 3, 16, {C.cian, C.blanco, C.morado})
    irSuperficie()
    sonar(SFX.tele)
    avisar("TELEPORTE! ESTAS JUNTO A TU NAVE", C.cian, 2)
end

function Mina.botiquin()
    if save.botiquin <= 0 then avisar("NO TIENES BOTIQUIN", C.gris, 1.5); sonar(SFX.no); return end
    if j.vida >= valorDe("blindaje") then avisar("YA TIENES TODA LA VIDA", C.gris, 1.2); return end
    save.botiquin = save.botiquin - 1
    j.vida = valorDe("blindaje")
    sonar(SFX.compra)
    avisar("VIDA LLENA!", C.verde, 1.5)
end

function Mina.bidon()
    if save.bidon <= 0 then avisar("NO TIENES BIDON", C.gris, 1.5); sonar(SFX.no); return end
    local tq = valorDe("tanque")
    if j.gas >= tq - 0.5 then avisar("EL TANQUE YA ESTA LLENO", C.gris, 1.2); return end
    save.bidon = save.bidon - 1
    j.gas = min(tq, j.gas + tq * 0.5)
    sonar(SFX.gas)
    avisar("+ MEDIO TANQUE DE GASOLINA", C.verde, 1.5)
end

-- ------------------------------------------------------------------ entrada continua
local function leerEntrada()
    local kb = love.keyboard.isDown
    local e = G.entrada
    e.izq = kb("left", "a"); e.der = kb("right", "d"); e.arriba = kb("up", "w"); e.abajo = kb("down", "s")
    e.volar = kb("z", "space", "j")
    for _, js in ipairs(love.joystick.getJoysticks()) do
        if js:isGamepad() then
            local ax, ay = js:getGamepadAxis("leftx"), js:getGamepadAxis("lefty")
            e.izq = e.izq or js:isGamepadDown("dpleft") or ax < -0.45
            e.der = e.der or js:isGamepadDown("dpright") or ax > 0.45
            e.arriba = e.arriba or js:isGamepadDown("dpup") or ay < -0.5
            e.abajo = e.abajo or js:isGamepadDown("dpdown") or ay > 0.5
            e.volar = e.volar or js:isGamepadDown("a")
        end
    end
    if G.forzar then for k, v in pairs(G.forzar) do e[k] = v end end
end

local function actualizarRobot(dt)
    j.inv = max(0, j.inv - dt)
    j.avisoNec = max(0, j.avisoNec - dt)
    local e = G.entrada
    local P = mina.p
    local gasto = 0.04
    if j.dig then
        local d = j.dig
        d.t = d.t + dt
        d.son = d.son - dt
        if d.son <= 0 then d.son = 0.11; sonar(SFX.cavar) end
        -- antes: if rnd() < 0.4 then chispazo((d.c - 1) * T + 4, (d.r - 1) * T + 4, 1, {P.tierra, C.gris}) end
        -- ARTE: polvo de tierra, roca y chispas del color de la punta (sin crear tablas nuevas)
        if rnd() < 0.5 then
            local pv = ARTE.polvo
            pv[1] = P.tierra; pv[2] = P.roca; pv[3] = C.gris; pv[4] = puntaInfo(save.punta).col
            chispazo((d.c - 1) * T + 4, (d.r - 1) * T + 4, 1, pv)
        end
        local p = min(1, d.t / d.dur)
        j.x = d.x0 + (d.x1 - d.x0) * p
        j.y = d.y0 + (d.y1 - d.y0) * p
        gasto = tienePoder("turbo") and 0.08 or 0.16
        if p >= 1 then
            j.dig = nil
            sacarCuadro(d.c, d.r)
            if tienePoder("ancha") and d.dir == "abajo" then
                for dc = -1, 1, 2 do
                    local l = letra(d.c + dc, d.r)
                    local q2 = CUADRO[l]
                    if q2 and l ~= "n" and q2.nec <= fuerza() then sacarCuadro(d.c + dc, d.r, l == "~" or l == "g") end
                end
            end
            j.x, j.y = d.x1, d.y1
        end
        j.gas = j.gas - gasto * dt
        return
    end
    local dir = (e.der and 1 or 0) - (e.izq and 1 or 0)
    if dir ~= 0 then j.mira = dir end
    -- piso que resbala: planeta de hielo o cuadros de hielo (la punta de hielo lo evita)
    local cc = floor((j.x + 3) / T) + 1
    local rPie = floor((j.y + j.h + 0.5) / T) + 1
    local resbala = j.suelo and (P.fric < 1 or letra(cc, rPie) == "h") and not tienePoder("hielo")
    -- local vel = 52   (antes)
    local vel = 52 * (G.velMult or 1)   -- perk VELOZ (2.0)
    local acel = j.suelo and (resbala and 70 or 500) or 300
    local objetivo = dir * vel
    if resbala and dir == 0 then acel = 25 end
    if j.vx < objetivo then j.vx = min(objetivo, j.vx + acel * dt)
    elseif j.vx > objetivo then j.vx = max(objetivo, j.vx - acel * dt) end
    if dir ~= 0 then gasto = 0.1 end
    local maxSube = valorDe("propulsor")
    local grav = P.grav
    if (e.volar or e.arriba) and not e.abajo then
        j.vy = max(-maxSube, j.vy - (330 + maxSube * 4) * dt)
        gasto = 0.22 * (0.5 + 0.5 * grav)
        j.helice = j.helice + dt * 40
        j.tGas = j.tGas - dt
        if j.tGas <= 0 then j.tGas = 0.12; sonar(SFX.motor) end
        if rnd() < 0.4 and #parts < 120 then parts[#parts + 1] = {x = j.x + 3 + rnd(-2, 2), y = j.y + j.h, vx = rnd(-10, 10), vy = 40, vida = 0.3, col = C.naranja} end
    else
        j.vy = min(220 * sqrt(grav), j.vy + 320 * grav * dt)
        j.helice = j.helice + dt * 6
    end
    local antes = moverCuerpo(j, dt)
    if j.y < 0 then j.y = 0; j.vy = max(0, j.vy) end
    if j.suelo and grav >= 0.9 and antes > 205 then danar(floor((antes - 205) / 4) + 2, "PUM! CAISTE MUY FUERTE") end
    if j.suelo then
        local fila = floor((j.y + 3.5) / T) + 1
        if e.abajo then
            intentarCavar(cc, rPie, "abajo")
        elseif dir ~= 0 then
            local cl = (dir > 0) and (floor((j.x + j.w + 0.5) / T) + 1) or (floor((j.x - 0.5) / T) + 1)
            if solido(cl, fila) and abs(j.vx) < 1 and fila >= SUP then intentarCavar(cl, fila, (dir > 0) and "der" or "izq") end
        end
    end
    j.gas = j.gas - gasto * dt
end

local function premioBicho(b) return floor(({bicho = 15, dron = 25, lava = 40, fantasma = 60, baba = 50})[b.tipo] * multSector()) end

local function actualizarBichos(dt)
    local cam = G.camY
    local danio = min(30, 5 + floor(save.sector * 0.7))
    local grav = mina.p.grav
    for i = #mina.bichos, 1, -1 do
        local b = mina.bichos[i]
        if b.y > cam - 120 and b.y < cam + H + 120 then
            b.fase = b.fase + dt * 6
            if b.congelado then
                b.congelado = b.congelado - dt
                if b.congelado <= 0 then b.congelado = nil end
            elseif b.tipo == "bicho" then
                local cAb = floor((b.x + 3) / T) + 1
                local rAb = floor((b.y + b.h + 1) / T) + 1
                if not solido(cAb, rAb) then
                    b.y = b.y + 50 * dt
                else
                    local nx = b.x + b.vx * dt
                    local cl = (b.vx > 0) and floor((nx + b.w) / T) + 1 or floor(nx / T) + 1
                    local rFila = floor((b.y + 2) / T) + 1
                    if solido(cl, rFila) or not solido(cl, rAb) then b.vx = -b.vx else b.x = nx end
                end
            elseif b.tipo == "dron" then
                local nx = b.x + b.vx * dt
                local cl = (b.vx > 0) and floor((nx + b.w) / T) + 1 or floor(nx / T) + 1
                if solido(cl, floor((b.y + 2) / T) + 1) or nx < 1 or nx > COLS * T - 8 then b.vx = -b.vx else b.x = nx end
                -- (antes) if solido(cl, floor((b.y + 2) / T) + 1) or nx < 1 or nx > W - 8 then b.vx = -b.vx else b.x = nx end
                b.y = b.y0 + sin(b.fase * 0.5) * 2
            elseif b.tipo == "lava" then
                if b.vy == 0 and b.y >= b.y0 then
                    b.espera = b.espera - dt
                    if b.espera <= 0 then b.vy = -95; b.espera = 1.5 + rnd() * 2.5 end
                else
                    b.vy = b.vy + 160 * dt
                    b.y = b.y + b.vy * dt
                    if b.y >= b.y0 then b.y = b.y0; b.vy = 0 end
                end
            elseif b.tipo == "fantasma" then
                local dx, dy = j.x - b.x, j.y - b.y
                local d = sqrt(dx * dx + dy * dy)
                if d < 70 and d > 1 then
                    b.x = b.x + dx / d * 11 * dt; b.y = b.y + dy / d * 11 * dt
                else
                    b.x = b.x + sin(b.fase * 0.3) * 8 * dt
                end
            elseif b.tipo == "baba" then
                b.espera = b.espera - dt
                if b.suelo and b.espera <= 0 then
                    local dx = j.x - b.x
                    if abs(dx) < 70 and abs(j.y - b.y) < 40 then
                        b.vx = (dx > 0 and 1 or -1) * 38
                        b.vy = -110 * sqrt(grav)
                    else
                        b.vx = (rnd() < 0.5 and -1 or 1) * 20
                        b.vy = -60 * sqrt(grav)
                    end
                    b.espera = 1.4 + rnd() * 1.6
                end
                b.vy = min(200, b.vy + 300 * grav * dt)
                moverCuerpo(b, dt)
                if b.suelo then b.vx = 0 end
            end
            -- toca al robot
            if not G.rescate and abs(b.x + 3 - (j.x + 3)) < 6 and abs(b.y + 3 - (j.y + 3.5)) < 6 then
                if tienePoder("laser") then
                    local premio = premioBicho(b)
                    save.dinero = save.dinero + premio
                    save.total = save.total + premio
                    flotar("+$" .. premio, b.x - 4, b.y - 6, C.amarillo)
                    chispazo(b.x + 3, b.y + 3, 10, {C.morado, C.blanco})
                    sonar(SFX.explota)
                    quitar(mina.bichos, i)
                elseif tienePoder("hielo") then
                    if not b.congelado then
                        b.congelado = 4
                        flotar("CONGELADO!", b.x - 16, b.y - 6, C.cian)
                        sonar(SFX.golpe)
                    end
                elseif not b.congelado then
                    local dd = (b.tipo == "lava") and floor(danio * 1.4) or danio
                    danar(dd, nil)
                end
            end
        end
    end
end

function Mina.actualizar(dt)
    if G.rescate then
        G.rescate.t = G.rescate.t + dt
        if G.rescate.t > 2.5 then terminarRescate() end
        return
    end
    actualizarRobot(dt)
    -- gasolina
    local tanque = valorDe("tanque")
    if j.gas < tanque * 0.25 and metros() > 0 then
        j.alarma = j.alarma - dt
        if j.alarma <= 0 then j.alarma = 2; sonar(SFX.alarma); avisar("POCA GASOLINA! REGRESA A LA NAVE", C.naranja, 1.5) end
    end
    if j.gas <= 0 then j.gas = 0; G.rescate = {t = 0, porque = "SE ACABO LA GASOLINA"} end
    -- la nave en la superficie
    local enPiso = j.suelo and abs(j.y + j.h - (SUP - 1) * T) < 1
    local px = j.x + 3
    local zona = (enPiso and px > 10 and px < 50) and "nave" or nil
    if zona ~= j.enZona then
        if j.enZona ~= "llegada" or zona == nil then
            j.enZona = zona
            if zona == "nave" then Mina.abrirNave() end
        end
    end
    -- dinamitas
    for i = #G.dinamitas, 1, -1 do
        local d = G.dinamitas[i]
        d.t = d.t - dt
        if d.t <= 0 then quitar(G.dinamitas, i); explotar(d) end
    end
    actualizarBichos(dt)
    if not G.nucleoCerca and not save.nucleos[mina.nodo.i] and Mina.filaNucleo() - (metros() + SUP) < 14 then
        G.nucleoCerca = true
        avisar("EL NUCLEO ESTA MUY CERCA! SIGUE CAVANDO", ARCOIRIS[3], 3)
        sonar(SFX.raro)
    end
    -- camara
    local objetivo = max(0, min(mina.prof * T - H, j.y - 90))
    G.camY = G.camY + (objetivo - G.camY) * min(1, dt * 8)
end

-- =====================================================================
-- MAPA DE LA GALAXIA
-- =====================================================================
local SILABAS = {"ZOR", "KA", "LU", "MI", "TRON", "VEX", "NO", "RA", "PI", "XO", "BA", "TU", "LI", "GO", "SA", "DRA", "KEL", "ON", "BI", "ZU"}

function Mapa.generar(s)
    local g = love.math.newRandomGenerator(save.semilla * 7 + s * 7919)
    local nodos = {}
    nodos[1] = {tipo = "estacion", x = 20, y = g:random(60, 120), nombre = "ESTACION", i = 1}
    local n = 4 + min(2, floor(s / 4))
    local usados = {}
    for k = 1, n do
        local x = 48 + (k - 1) * (108 / (n - 1)) + g:random(-5, 5)
        local y
        for intento = 1, 30 do
            y = g:random(38, 140)
            local bien = true
            for _, o in ipairs(nodos) do
                if (o.x - x) ^ 2 + (o.y - y) ^ 2 < 26 * 26 then bien = false end
            end
            if bien then break end
        end
        local pt
        if s == 1 and k == 1 then pt = 1
        else
            -- pt = g:random(1, #PLANETAS)   (antes: solo habia 7)
            local nt = tiposEnSector(s)
            pt = g:random(1, nt)
            if usados[pt] and g:random() < 0.6 then pt = g:random(1, nt) end
        end
        usados[pt] = true
        local nombre = SILABAS[g:random(1, #SILABAS)] .. SILABAS[g:random(1, #SILABAS)]
        if #nombre > 7 then nombre = nombre:sub(1, 7) end
        if g:random() < 0.4 then nombre = nombre .. "-" .. g:random(2, 9) end
        local riqueza = g:random(1, 3)
        -- antes: local prof = (pt == 5) and 28 or (45 + min(70, (s - 1) * 5) + riqueza * 5)
        -- ahora el NUCLEO queda casi al doble de lejos en cada sector (x1.7), con un tope de 400 m
        local prof = (B(pt) == 5) and min(120, floor(28 * 1.7 ^ (s - 1))) or min(400, floor((45 + riqueza * 5) * 1.7 ^ (s - 1)))
        nodos[#nodos + 1] = {tipo = "planeta", pt = pt, x = x, y = y, nombre = nombre, i = #nodos + 1,
            semilla = g:random(1, 9999999), riqueza = riqueza, prof = prof, radio = (B(pt) == 5) and 4 or g:random(6, 8)}
    end
    local jefe = (s % 3 == 0)
    nodos[#nodos + 1] = {tipo = "portal", x = 182, y = g:random(50, 120), nombre = jefe and "PORTAL CON JEFE" or "PORTAL", jefe = jefe, i = #nodos + 1}
    G.nodos = nodos
    minas = {}
    Mapa.revisarCometa(true)   -- (idea de Maximo) si hoy esta pasando el COMETA, sale en el mapa
    if save.nodo > #nodos then save.nodo = 1 end
    G.sel = save.nodo
end

-- =====================================================================
-- EL COMETA (idea de Maximo): pasa UNA vez al dia, a una hora distinta cada dia, y se queda
-- de 2 a 3 horas. Mientras esta, sale en el mapa de la galaxia: viajas a el y lo minas.
-- Es de hielo, chiquito y RIQUISIMO (mucho ESTELARIO) y su nucleo da 3 llaves mas.
-- Usa la fecha y hora de la consola (MaxiCarga la pone igual que la computadora).
-- =====================================================================
Mapa.COMETA = {}
for k, v in pairs(PLANETAS[3]) do Mapa.COMETA[k] = v end   -- se ve como el planeta de HIELO...
Mapa.COMETA.nombre = "COMETA"
Mapa.COMETA.rico, Mapa.COMETA.bono, Mapa.COMETA.fav = 0.3, 25, 9   -- ...pero lleno de minerales buenos
Mapa.COMETA.cuevas, Mapa.COMETA.lava = 12, 0
Mapa.COMETA.txt = "MUCHOS MINERALES! SE VA PRONTO"
-- (idea de Maximo) 3 TIPOS de cometa; cada dia pasa uno:
--   RELAMPAGO: muchisimos minerales pero dura media hora
--   NORMAL:    muchos minerales, de 2 a 3 horas
--   LENTO:     pocos minerales pero de los valiosos, dura 3 horas
local function copiaCometa(cambios)
    local P = {}
    for k, v in pairs(Mapa.COMETA) do P[k] = v end
    for k, v in pairs(cambios) do P[k] = v end
    return P
end
Mapa.TIPOS_COMETA = {
    {id = "relampago", nombre = "RELAMPAGO", col = C.amarillo,   -- amarillo
     durMin = 30, durMax = 30, llaves = 3,
     P = copiaCometa({rico = 0.5, bono = 30, txt = "MUCHISIMO, PERO DURA POQUITO"})},
    {id = "normal", nombre = "COMETA", col = C.verde,   -- (antes C.cian) verde, para que cada uno tenga su color
    durMin = 120, durMax = 180, llaves = 3,
     P = Mapa.COMETA},
    {id = "lento", nombre = "LENTO", col = C.rojo,   -- (antes C.rosa) rojo, pedido de Maximo
    durMin = 180, durMax = 180, llaves = 2,
     P = copiaCometa({rico = 0.1, bono = 60, fav = 10, txt = "POQUITOS PERO MUY VALIOSOS"})},
}
-- (idea de Maximo) el COMETA HALLEY, el mas chido: pasa UN dia de cada semana, se queda 2 horas
-- y esta enriquecido con todo: muchisimos minerales de los mejores y 6 llaves de mas
Mapa.HALLEY = {id = "halley", nombre = "HALLEY", col = C.azul,   -- (antes dorado {1, 0.8, 0.2}) el HALLEY irradia azul
    durMin = 120, durMax = 120, llaves = 6,
    P = copiaCometa({rico = 0.55, bono = 70, fav = 10, cuevas = 8, txt = "EL MAS RICO! 1 VEZ X SEMANA"})}
-- function Mapa.tipoCometaDe(clave) return Mapa.TIPOS_COMETA[(clave * 7 + 3) % #Mapa.TIPOS_COMETA + 1] end   (antes)
-- "dia" = dias desde 1970; cada semana (7 dias) hay un dia de HALLEY, y es un dia distinto cada semana
function Mapa.esDiaHalley(dia) return dia % 7 == (floor(dia / 7) * 5 + 2) % 7 end
function Mapa.tipoCometaDe(clave, dia)
    if dia and Mapa.esDiaHalley(dia) then return Mapa.HALLEY end
    return Mapa.TIPOS_COMETA[(clave * 7 + 3) % #Mapa.TIPOS_COMETA + 1]
end
Mapa.cometaPrueba = nil   -- (solo para la prueba: hora falsa)

function Mapa.ahora() return Mapa.cometaPrueba or os.time() end
-- inicio y fin del cometa del dia de "t" (cada dia sale entre las 9:00 y las 19:59, y dura de 2 a 3 horas)
function Mapa.ventanaCometa(t)
    local d = os.date("*t", t)
    local clave = d.year * 400 + d.yday
    local h = 9 + (clave * 37) % 11
    local mi = (clave * 13) % 60
    -- local dura = 120 + (clave * 7) % 61   (antes: un solo tipo)
    local dia = floor((os.time({year = d.year, month = d.month, day = d.day, hour = 12}) + 0) / 86400)
    local tc = Mapa.tipoCometaDe(clave, dia)
    local dura = tc.durMin + (clave * 7) % (tc.durMax - tc.durMin + 1)
    local ini = os.time({year = d.year, month = d.month, day = d.day, hour = h, min = mi, sec = 0})
    return ini, ini + dura * 60, clave, tc
end
-- regresa: esta?, segundos (que le quedan si esta, o que faltan para que llegue), clave del dia
function Mapa.estadoCometa()
    local t = Mapa.ahora()
    local ini, fin, clave, tc = Mapa.ventanaCometa(t)
    if t >= ini and t < fin then return true, fin - t, clave, tc end
    if t < ini then return false, ini - t, clave, tc end
    local ini2, _, clave2, tc2 = Mapa.ventanaCometa(t + 86400)   -- ya paso: el de manana
    return false, ini2 - t, clave2, tc2
end
function Mapa.tiempoTxt(seg)
    seg = max(0, floor(seg))
    local h, m = floor(seg / 3600), floor(seg / 60) % 60
    if h > 0 then return h .. "H " .. m .. "M" end
    return max(1, m) .. " MIN"
end
function Mapa.indiceCometa()
    for i, n in ipairs(G.nodos) do if n.cometa then return i end end
end
-- pone o quita el cometa del mapa (se llama al armar el mapa y cada segundo en el mapa)
function Mapa.revisarCometa(silencio)
    if not G.nodos or #G.nodos == 0 then return end
    local esta, _, clave, tcHoy = Mapa.estadoCometa()
    local ic = Mapa.indiceCometa()
    if esta and not ic then
        local g = love.math.newRandomGenerator(clave * 31 + save.sector)
        local x, y
        for intento = 1, 60 do
            x, y = g:random(40, 165), g:random(28, 140)
            local bien = true
            for _, o in ipairs(G.nodos) do if (o.x - x) ^ 2 + (o.y - y) ^ 2 < 24 * 24 then bien = false end end
            if bien then break end
        end
        local i = #G.nodos + 1
        local tc = tcHoy
        -- local nombre = "COMETA " .. SILABAS[g:random(1, #SILABAS)]:upper()   (antes)
        local nombre = (tc.id == "normal" and "COMETA " or (tc.nombre .. " ")) .. SILABAS[g:random(1, #SILABAS)]:upper()
        if tc.id == "halley" then nombre = "COMETA HALLEY" end
        G.nodos[i] = {tipo = "planeta", pt = 3, cometa = true, tc = tc, clave = clave, x = x, y = y, nombre = nombre, i = i,
            semilla = clave * 101 + save.sector, riqueza = 3, prof = min(260, floor(40 * 1.5 ^ (save.sector - 1))), radio = 4}
        -- un cometa nuevo: lo de otro cometa que estuvo en este lugar de la lista no cuenta
        if save.cometaDia ~= clave then save.visitados[i] = false; save.nucleos[i] = false; save.cometaDia = clave end
        minas[i] = nil
        -- if not silencio then avisar("UN COMETA ESTA PASANDO! VE A MINARLO ANTES DE QUE SE VAYA", C.cian, 4); sonar(SFX.tele) end   (antes)
        if not silencio then
            local txt = ({relampago = "UN COMETA RELAMPAGO! DURA MEDIA HORA, CORRE!",
                lento = "UN COMETA LENTO ESTA PASANDO: SE QUEDA 3 HORAS",
                halley = "EL COMETA HALLEY ESTA PASANDO!!! SOLO UNA VEZ POR SEMANA!"})[tc.id] or "UN COMETA ESTA PASANDO! VE A MINARLO ANTES DE QUE SE VAYA"
            avisar(txt, tc.col, 4); sonar(SFX.tele)
        end
    elseif not esta and ic then
        table.remove(G.nodos, ic)
        minas[ic] = nil
        save.visitados[ic], save.nucleos[ic] = false, false
        if save.nodo == ic then save.nodo = 1 end
        if G.sel >= ic then G.sel = max(1, min(#G.nodos, G.sel == ic and save.nodo or G.sel - 1)) end
        if not silencio then avisar("EL COMETA SE FUE. MANANA PASA OTRO!", C.gris, 3) end
    end
end
-- cada segundo: en el mapa aparece o se va; en la mina del cometa avisa antes de que se vaya
function Mapa.actualizarCometa(dt)
    Mapa.relojCometa = (Mapa.relojCometa or 0) - dt
    if Mapa.relojCometa > 0 then return end
    Mapa.relojCometa = 1
    if G.estado == "mapa" then Mapa.revisarCometa(false)
    elseif G.estado == "mina" and mina and mina.nodo and mina.nodo.cometa then
        local esta, falta = Mapa.estadoCometa()
        if esta and falta <= 600 and not mina.avisoCometa then
            mina.avisoCometa = true
            avisar("EL COMETA SE VA EN " .. Mapa.tiempoTxt(falta) .. "! MINA RAPIDO", C.amarillo, 3.5)
        end
    end
end

function Mapa.entrar()
    G.estado = "mapa"
    G.sel = save.nodo
    mina = nil
    limpiarEfectos()
    tocarMusica("titulo")
    ayuda("mapa", "ELIGE UN PLANETA CON LA CRUCETA Y PRESIONA A PARA VIAJAR")
end

function Mapa.mover(dx, dy)
    local a = G.nodos[G.sel]
    local mejor, mejorD = nil, 1e9
    for i, n in ipairs(G.nodos) do
        if i ~= G.sel then
            local vx, vy = n.x - a.x, n.y - a.y
            local dot = vx * dx + vy * dy
            if dot > 0 then
                local lado = abs(vx * dy - vy * dx)
                local d = dot + lado * 2
                if d < mejorD then mejor, mejorD = i, d end
            end
        end
    end
    if mejor then G.sel = mejor; sonar(SFX.menu) end
end

function Mapa.llegar(i)
    save.nodo = i
    save.visitados[i] = true
    local n = G.nodos[i]
    guardar()
    if n.tipo == "planeta" then Mina.entrar(i)
    elseif n.tipo == "estacion" then S.abrir()
    elseif n.tipo == "portal" then Mapa.siguienteSector() end
end

function Mapa.siguienteSector()
    save.sector = save.sector + 1
    if save.sector > save.record then save.record = save.sector end
    save.nodo = 1
    save.visitados = {}
    save.nucleos = {}
    Mapa.generar(save.sector)
    revisarMedallas()
    guardar()
    Mapa.entrar()
    sonar(SFX.tele)
    local txt = "SECTOR " .. save.sector .. "! PLANETAS MAS RICOS Y MAS PELIGROSOS"
    if save.sector % 3 == 0 then txt = "SECTOR " .. save.sector .. ": UN JEFE CUIDA EL PORTAL!" end
    avisar(txt, C.amarillo, 3.5)
end

function Mapa.aceptar()
    local n = G.nodos[G.sel]
    if G.sel == save.nodo then
        if n.tipo == "planeta" then sonar(SFX.despegue); Mina.entrar(G.sel)
        elseif n.tipo == "estacion" then S.abrir()
        else V.empezar(G.sel) end   -- el portal: hay que cruzarlo
        return
    end
    V.empezar(G.sel)
end

-- =====================================================================
-- VIAJE (naves en el espacio)
-- =====================================================================
local function vaciar(t) for i = #t, 1, -1 do t[i] = nil end end

function V.empezar(dest)
    local a, b = G.nodos[save.nodo], G.nodos[dest]
    local dist = sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
    local jefe = (b.tipo == "portal" and b.jefe) and (floor(save.sector / 3) - 1) % #JEFES + 1 or nil
    viaje = {t = 0, largo = max(12, min(26, 8 + dist / 7)), dest = dest, jefeTipo = jefe, jefe = nil,
        spawn = 1.6, fin = nil, perdio = nil, ganado = 0, sonDisparo = 0}
    if jefe then viaje.largo = 10 end
    viaje.lista = V.listaEnemigos(dest)
    vaciar(disparos); vaciar(enemigos); vaciar(balasE); vaciar(premios)
    limpiarEfectos()
    nave.x, nave.y = 100, 170
    nave.max = vidaNave()
    nave.hp = nave.max
    nave.inv = 1.5
    nave.cad = 0.3
    nave.poder = 0
    nave.cura = 0
    G.flash = 0
    G.estado = "viaje"
    tocarMusica("viaje")
    sonar(SFX.despegue)
    save.viajes = save.viajes + 1
    medalla("viaje")
    if not G.ayudas.viaje then ayuda("viaje", "TU NAVE DISPARA SOLA. ESQUIVA CON LA CRUCETA. B = BOMBA")
    else avisar("RUMBO A " .. b.nombre .. ". CUIDADO: " .. NOMBRE_ENE[viaje.lista[1]] .. "!", C.cian, 2.5) end
end

local function hpMul() return 1 + (save.sector - 1) * 0.2 end
V.HP = {zumbador = 2, zigzag = 3, tirador = 5, roca = 6, roquita = 2, kamikaze = 2, mini = 2,
    satelite = 4, copo = 3, llamarada = 2, pirata = 4, medusa = 5, medusita = 1, escupidor = 5, rebote = 3}
V.RADIO = {zumbador = 5, zigzag = 5, tirador = 6, roca = 8, roquita = 4, kamikaze = 5, mini = 4,
    satelite = 6, copo = 5, llamarada = 4, pirata = 6, medusa = 6, medusita = 3, escupidor = 6, rebote = 5}

local function nuevoEnemigo(tipo, x, y)
    if #enemigos >= 26 then return end
    local base = V.HP[tipo] or 2
    local r = V.RADIO[tipo] or 5
    local e = {tipo = tipo, x = x, y = y, x0 = x, hp = base * hpMul(), r = r, t = 0, golpe = 0,
        vy = (tipo == "roca") and (22 + rnd() * 14) or ((tipo == "roquita") and (35 + rnd() * 20) or 40), vx = 0, disparo = 1 + rnd() * 1.5,
        ystop = 28 + rnd() * 40}
    if tipo == "roquita" or tipo == "medusita" then e.vx = (rnd() - 0.5) * 50 end
    if tipo == "llamarada" then   -- entra por una esquina de arriba, en diagonal
        local lado = (rnd() < 0.5) and -1 or 1
        e.x = (lado < 0) and -6 or W + 6; e.y = 10 + rnd() * 40
        e.vx = -lado * (55 + rnd() * 25); e.vy = 45 + rnd() * 20
    elseif tipo == "pirata" then  -- cruza la pantalla de lado a lado soltando balas
        local lado = (rnd() < 0.5) and -1 or 1
        e.x = (lado < 0) and -8 or W + 8; e.y = 26 + rnd() * 60
        e.vx = -lado * 55; e.vy = 0
    elseif tipo == "rebote" then
        e.vx = ((rnd() < 0.5) and -1 or 1) * 50; e.vy = 32
    end
    enemigos[#enemigos + 1] = e
    return e
end

local function balaEnemiga(x, y, vx, vy)
    if #balasE >= 70 then return end
    balasE[#balasE + 1] = {x = x, y = y, vx = vx, vy = vy}
end
local function velBala() return min(85, 52 + save.sector * 1.5) * ((save.modo == 2) and 0.8 or 1) end
local function apuntar(x, y, vel, extra)
    local dx, dy = nave.x - x, nave.y - y
    local a = math.atan2(dy, dx) + (extra or 0)
    balaEnemiga(x, y, cos(a) * vel, sin(a) * vel)
end

local function nuevoPremio(tipo, x, y, val)
    if #premios >= 16 then return end
    premios[#premios + 1] = {tipo = tipo, x = x, y = y, val = val or 0, t = 0}
end

local function nuevoDisparo(x, y, vx, vy, dmg, tipo, perfora, r)
    if #disparos >= 90 then return end
    disparos[#disparos + 1] = {x = x, y = y, vx = vx, vy = vy, dmg = dmg * naveInfo().dmg, tipo = tipo, perfora = perfora,
        r = r or 1.5, golpeados = perfora and {} or nil, t = 0}
end

-- cada arma: cadencia por nivel y como dispara
local CADENCIA = {
    blaster = {0.26, 0.22, 0.19, 0.16, 0.13},
    abanico = {0.42, 0.38, 0.34, 0.3, 0.26},
    laser   = {0.11, 0.1, 0.09, 0.08, 0.07},
    misiles = {0.65, 0.58, 0.5, 0.44, 0.38},
    onda    = {0.36, 0.32, 0.28, 0.25, 0.22},
    plasma  = {0.5, 0.45, 0.4, 0.35, 0.3},
}

local function disparar()
    local a = ARMAS[save.arma]
    local L = max(1, save.armas[save.arma] or 1)
    local x, y = nave.x, nave.y - 6
    if a.id == "blaster" then
        local n = (L >= 5) and 3 or ((L >= 3) and 2 or 1)
        local dmg = 1 + 0.25 * (L - 1)
        for k = 1, n do nuevoDisparo(x + (k - (n + 1) / 2) * 4, y, 0, -220, dmg, "blaster") end
    elseif a.id == "abanico" then
        local n = ({3, 3, 5, 5, 7})[L]
        local dmg = 0.9 + 0.15 * (L - 1)
        for k = 1, n do
            local ang = -math.pi / 2 + (k - (n + 1) / 2) * 0.17
            nuevoDisparo(x, y, cos(ang) * 170, sin(ang) * 170, dmg, "abanico")
        end
    elseif a.id == "laser" then
        local dmg = 0.55 + 0.15 * (L - 1)
        if L >= 4 then
            nuevoDisparo(x - 3, y, 0, -320, dmg, "laser", true); nuevoDisparo(x + 3, y, 0, -320, dmg, "laser", true)
        else nuevoDisparo(x, y, 0, -320, dmg, "laser", true) end
    elseif a.id == "misiles" then
        local dmg = 3 + 0.8 * (L - 1)
        if L >= 3 then
            nuevoDisparo(x - 5, y + 3, -30, -90, dmg, "misil"); nuevoDisparo(x + 5, y + 3, 30, -90, dmg, "misil")
        else nuevoDisparo(x, y, 0, -100, dmg, "misil") end
    elseif a.id == "onda" then
        local dmg = 1.2 + 0.3 * (L - 1)
        nuevoDisparo(x, y, 0, -150, dmg, "onda", true, 3)
        -- las ondas guardan su x de salida y se mueven de lado a lado
        if disparos[#disparos] then disparos[#disparos].x0 = x; disparos[#disparos].fase = 0 end
        nuevoDisparo(x, y, 0, -150, dmg, "onda", true, 3)
        if disparos[#disparos] then disparos[#disparos].x0 = x; disparos[#disparos].fase = math.pi end
    elseif a.id == "plasma" then
        nuevoDisparo(x, y, 0, -140, 5 + 2 * (L - 1), "plasma", true, 4.5)
    elseif Taller.AR and Taller.AR.NAVE[a.id] then Taller.AR.NAVE[a.id](L, x, y)   -- (idea de Maximo) armas nuevas
    end
    viaje.sonDisparo = viaje.sonDisparo - 1
    if viaje.sonDisparo <= 0 then viaje.sonDisparo = 2; sonar(SFX.disparo) end
end

function V.cambiarArma(paso)
    local n = #ARMAS
    local i = save.arma
    for k = 1, n do
        i = (i - 1 + paso) % n + 1
        if (save.armas[i] or 0) > 0 then break end
    end
    if i ~= save.arma then
        save.arma = i
        sonar(SFX.menu)
        avisar("ARMA: " .. ARMAS[i].nombre .. " NV " .. save.armas[i], ARMAS[i].col, 1.2)
    else
        avisar("SOLO TIENES EL " .. ARMAS[i].nombre .. ". COMPRA MAS EN LA ESTACION", C.gris, 1.8)
    end
end

function V.bomba()
    if not viaje or viaje.perdio or viaje.fin then return end
    if save.bomba <= 0 then avisar("NO TIENES BOMBAS. COMPRA EN LA ESTACION", C.gris, 1.8); sonar(SFX.no); return end
    save.bomba = save.bomba - 1
    vaciar(balasE)
    for _, e in ipairs(enemigos) do e.hp = e.hp - 12 * hpMul(); e.golpe = 0.1 end
    if viaje.jefe then viaje.jefe.hp = viaje.jefe.hp - viaje.jefe.max * 0.06; viaje.jefe.golpe = 0.15 end
    G.flash = 0.4
    G.temblor = 0.3
    sonar(SFX.boom)
end

local function matarEnemigo(i)
    local e = enemigos[i]
    chispazo(e.x, e.y, (e.tipo == "roca") and 14 or 8, (e.tipo == "roca" or e.tipo == "roquita") and {C.gris, C.naranja} or {C.naranja, C.amarillo, C.blanco})
    sonar(SFX.explota)
    local valor = 5 + save.sector * 3
    if e.tipo == "roca" then
        nuevoEnemigo("roquita", e.x - 4, e.y)
        nuevoEnemigo("roquita", e.x + 4, e.y)
        nuevoPremio("$", e.x, e.y, valor * 2)
    elseif e.tipo == "medusa" then   -- la medusa se parte en dos medusitas
        nuevoEnemigo("medusita", e.x - 4, e.y)
        nuevoEnemigo("medusita", e.x + 4, e.y)
        nuevoPremio("$", e.x, e.y, valor * 2)
    elseif e.tipo ~= "mini" and e.tipo ~= "medusita" then
        local x = rnd()
        if x < 0.5 then nuevoPremio("$", e.x, e.y, valor)
        elseif x < 0.57 then nuevoPremio("+", e.x, e.y)
        elseif x < 0.61 then nuevoPremio("P", e.x, e.y)
        elseif x < 0.63 then nuevoPremio("B", e.x, e.y) end
    end
    if Taller.LGX then Taller.LGX.nave() end   -- (logros) cuenta las naves que derribas
    quitar(enemigos, i)
end

local function danarNave(n)
    if nave.inv > 0 or viaje.perdio or viaje.fin then return end
    n = max(1, floor(n * modoDanio()))
    nave.hp = nave.hp - n
    nave.inv = 1.2
    G.temblor = 0.25
    sonar(SFX.danio)
    if nave.hp <= 0 then
        nave.hp = 0
        viaje.perdio = 0
        chispazo(nave.x, nave.y, 30, {C.naranja, C.amarillo, C.rojo, C.blanco})
        sonar(SFX.boom)
    end
end

-- los enemigos dependen de la ruta (el tipo de planeta al que vas) y del sector
function V.listaEnemigos(dest)
    local s = save.sector
    local n = G.nodos[dest]
    local lista = {}
    if n and n.tipo == "planeta" then
        for _, t in ipairs(REGION[n.pt]) do lista[#lista + 1] = t end
        lista[#lista + 1] = REGION[n.pt][1]
        -- en sectores lejanos se cuelan enemigos de otra region
        if s >= 6 then local otra = REGION[(n.pt + s) % #REGION + 1]; lista[#lista + 1] = otra[1] end
    else
        -- rumbo a la estacion o al portal: mezcla de regiones
        for k = 0, 2 do lista[#lista + 1] = REGION[(s + k * 2) % #REGION + 1][1] end
        lista[#lista + 1] = "zumbador"; lista[#lista + 1] = "roca"
    end
    if s >= 2 then lista[#lista + 1] = "tirador" end
    if s >= 4 then lista[#lista + 1] = "kamikaze" end
    if s >= 8 then lista[#lista + 1] = "kamikaze"; lista[#lista + 1] = "tirador" end
    return lista
end

local function elegirTipo()
    local lista = viaje.lista
    return lista[rnd(1, #lista)]
end

local function crearJefe(tipo)
    local hp = 50 + save.sector * 18
    viaje.jefe = {tipo = tipo, x = 100, y = -40, hp = hp, max = hp, t = 0, ataque = 2, ataque2 = 4, golpe = 0, r = 18, ang = 0, entrando = true}
    tocarMusica("jefe")
    sonar(SFX.jefe)
    avisar("CUIDADO! JEFE: " .. JEFES[tipo].nombre, C.rojo, 3)
end

local function actualizarJefe(b, dt)
    b.t = b.t + dt
    b.golpe = max(0, b.golpe - dt)
    if b.entrando then
        b.y = b.y + 30 * dt
        if b.y >= 42 then b.y = 42; b.entrando = false end
        return
    end
    local enojo = (b.hp < b.max * 0.5) and 0.75 or 1
    local vb = velBala() * 0.85
    b.ataque = b.ataque - dt
    b.ataque2 = b.ataque2 - dt
    if b.tipo == 1 then          -- ROCA GIGANTE: anillos de piedras
        b.x = 100 + sin(b.t * 0.6) * 55
        if b.ataque <= 0 then
            b.ataque = 2.4 * enojo
            local n = 10
            local giro = rnd() * 0.6
            for k = 1, n do local a = giro + k / n * 6.283; balaEnemiga(b.x, b.y, cos(a) * vb * 0.75, sin(a) * vb * 0.75) end
        end
        if b.ataque2 <= 0 then b.ataque2 = 4 * enojo; nuevoEnemigo("roquita", b.x, b.y + 10) end
    elseif b.tipo == 2 then      -- PULPO ESTELAR: disparos de 3 hacia ti
        b.x = 100 + sin(b.t * 0.8) * 60
        b.y = 42 + sin(b.t * 1.6) * 8
        if b.ataque <= 0 then
            b.ataque = 1.5 * enojo
            for k = -1, 1 do apuntar(b.x, b.y + 8, vb, k * 0.25) end
        end
        if b.ataque2 <= 0 then
            b.ataque2 = 5 * enojo
            for k = 1, 8 do local a = k / 8 * 6.283; balaEnemiga(b.x, b.y, cos(a) * vb * 0.6, sin(a) * vb * 0.6) end
        end
    elseif b.tipo == 3 then      -- NAVE NODRIZA: suelta naves y dispara para abajo
        b.x = 100 + sin(b.t * 0.45) * 50
        if b.ataque <= 0 then
            b.ataque = 1.3 * enojo
            balaEnemiga(b.x - 14, b.y + 8, 0, vb); balaEnemiga(b.x + 14, b.y + 8, 0, vb)
        end
        if b.ataque2 <= 0 then
            b.ataque2 = 3.2 * enojo
            nuevoEnemigo("mini", b.x - 10, b.y + 10); nuevoEnemigo("mini", b.x + 10, b.y + 10)
        end
    else                         -- OJO DE CRISTAL: espiral (con descansos) y se teletransporta
        b.ang = b.ang + dt * 2.2
        local ciclo = b.t % 4
        if ciclo < 2 and b.ataque <= 0 then
            b.ataque = 0.16 * enojo
            balaEnemiga(b.x, b.y, cos(b.ang) * vb * 0.7, sin(b.ang) * vb * 0.7)
            balaEnemiga(b.x, b.y, cos(b.ang + math.pi) * vb * 0.7, sin(b.ang + math.pi) * vb * 0.7)
        end
        if b.ataque2 <= 0 then
            b.ataque2 = 6
            chispazo(b.x, b.y, 10, {C.cian, C.blanco})
            b.x = 40 + rnd() * 120
            sonar(SFX.tele)
        end
    end
    -- choca con la nave
    if abs(nave.x - b.x) < b.r + 3 and abs(nave.y - b.y) < b.r + 3 then danarNave(min(30, 8 + save.sector)) end
end

function V.ganarJefe()
    local b = viaje.jefe
    local premio = 400 * save.sector
    save.dinero = save.dinero + premio
    save.total = save.total + premio
    save.gemas = save.gemas + 1
    save.jefes = save.jefes + 1
    chispazo(b.x, b.y, 40, ARCOIRIS)
    sonar(SFX.boom)
    sonar(SFX.gema)
    G.flash = 0.5
    viaje.jefe = nil
    vaciar(balasE)
    save.llaves = min(9999, save.llaves + 2)
    viaje.fin = {t = 0, txt = "VENCISTE AL JEFE! +$" .. premio .. ", UNA GEMA Y 2 LLAVES"}
    revisarMedallas()
    guardar()
end

function V.actualizar(dt)
    local vi = viaje
    vi.t = vi.t + dt
    -- estrellas
    for _, s in ipairs(ESTRELLAS) do
        s.y = s.y + (20 + s.capa * 30) * dt
        if s.y > H then s.y = s.y - H; s.x = rnd() * W end
    end
    if vi.perdio then
        vi.perdio = vi.perdio + dt
        if vi.perdio > 2.2 then
            local origen = G.nodos[save.nodo]
            Mapa.entrar()
            avisar("TU NAVE SE DANO Y REGRESO A " .. origen.nombre .. ". INTENTALO OTRA VEZ!", C.amarillo, 3.5)
            guardar()
            return
        end
    end
    if vi.fin then
        vi.fin.t = vi.fin.t + dt
        if vi.fin.t > 2 then Mapa.llegar(vi.dest); return end
    end
    -- la nave
    if not vi.perdio then
        local e = G.entrada
        local vel = valorDe("motor") * naveInfo().vel
        local dx = (e.der and 1 or 0) - (e.izq and 1 or 0)
        local dy = (e.abajo and 1 or 0) - (e.arriba and 1 or 0)
        if dx ~= 0 and dy ~= 0 then dx, dy = dx * 0.707, dy * 0.707 end
        nave.x = max(6, min(W - 6, nave.x + dx * vel * dt))
        nave.y = max(20, min(H - 8, nave.y + dy * vel * dt))
        nave.inv = max(0, nave.inv - dt)
        nave.poder = max(0, nave.poder - dt)
        if naveInfo().cura and nave.hp < nave.max then
            nave.cura = nave.cura + dt
            if nave.cura >= 2.5 then nave.cura = 0; nave.hp = min(nave.max, nave.hp + 1) end
        end
        nave.cad = nave.cad - dt
        -- if nave.cad <= 0 and not vi.fin then   (antes)
        if nave.cad <= 0 and not vi.fin and (save.autoDisparo or G.entrada.volar) then   -- (idea de Maximo) DISPARO: SOLO o CON A
            local a = ARMAS[save.arma]
            local L = max(1, save.armas[save.arma] or 1)
            nave.cad = CADENCIA[a.id][L] * ((nave.poder > 0) and 0.5 or 1)
            disparar()
        end
    end
    -- aparecen enemigos o el jefe
    if not vi.fin and not vi.perdio then
        if vi.t < vi.largo then
            vi.spawn = vi.spawn - dt
            if vi.spawn <= 0 then
                vi.spawn = max(0.45, 1.25 - save.sector * 0.035) * (0.7 + rnd() * 0.6)
                local tipo = elegirTipo()
                if tipo == "zumbador" and rnd() < 0.35 then
                    local x0 = 30 + rnd() * 100
                    for k = 0, 3 do local e = nuevoEnemigo("zumbador", x0 + k * 12, -8 - k * 10) end
                else
                    nuevoEnemigo(tipo, 12 + rnd() * 176, -10)
                end
            end
        elseif vi.jefeTipo then
            if not vi.jefe and not vi.jefeVisto then vi.jefeVisto = true; crearJefe(vi.jefeTipo) end
        elseif #enemigos == 0 or vi.t > vi.largo + 5 then
            local bono = 15 * save.sector
            save.dinero = save.dinero + bono
            save.total = save.total + bono
            vi.fin = {t = 0, txt = "LLEGASTE A " .. G.nodos[vi.dest].nombre .. "! BONO +$" .. bono}
            sonar(SFX.compra)
        end
    end
    if vi.jefe then actualizarJefe(vi.jefe, dt) end
    -- disparos de la nave
    for i = #disparos, 1, -1 do
        local d = disparos[i]
        d.t = d.t + dt
        if d.tipo == "misil" then
            -- busca al enemigo mas cercano
            local obj, od = vi.jefe, 1e9
            if obj then od = (obj.x - d.x) ^ 2 + (obj.y - d.y) ^ 2 end
            for _, e in ipairs(enemigos) do
                local dd = (e.x - d.x) ^ 2 + (e.y - d.y) ^ 2
                if dd < od and e.y > 0 then obj, od = e, dd end
            end
            if obj and d.t > 0.12 then
                local a = math.atan2(obj.y - d.y, obj.x - d.x)
                d.vx = d.vx + (cos(a) * 190 - d.vx) * min(1, dt * 4)
                d.vy = d.vy + (sin(a) * 190 - d.vy) * min(1, dt * 4)
            else
                d.vy = d.vy - 150 * dt
            end
            if rnd() < 0.5 and #parts < 120 then parts[#parts + 1] = {x = d.x, y = d.y + 2, vx = 0, vy = 20, vida = 0.2, col = C.gris} end
        elseif d.tipo == "onda" then
            d.fase = (d.fase or 0) + dt * 9
            d.x = d.x0 + sin(d.fase) * 14
        end
        if d.tipo ~= "onda" then d.x = d.x + d.vx * dt end
        d.y = d.y + d.vy * dt
        local fuera = d.y < -10 or d.y > H + 10 or d.x < -10 or d.x > W + 10 or d.t > 3
        local borrar = fuera
        if not borrar then
            for k = #enemigos, 1, -1 do
                local e = enemigos[k]
                if abs(e.x - d.x) < e.r + d.r and abs(e.y - d.y) < e.r + d.r and not (d.golpeados and d.golpeados[e]) then
                    e.hp = e.hp - d.dmg
                    e.golpe = 0.08
                    if d.golpeados then d.golpeados[e] = true else borrar = true end
                    if e.hp <= 0 then matarEnemigo(k) end
                    if borrar then break end
                end
            end
        end
        if not borrar and vi.jefe and not vi.jefe.entrando then
            local b = vi.jefe
            if abs(b.x - d.x) < b.r + d.r and abs(b.y - d.y) < b.r + d.r then
                local yaGolpeado = d.golpeados and d.golpeados[b] and d.golpeados[b] > 0
                if not yaGolpeado then
                    b.hp = b.hp - d.dmg
                    b.golpe = 0.06
                    if d.golpeados then d.golpeados[b] = 0.25 else borrar = true end
                    if rnd() < 0.3 then sonar(SFX.golpe) end
                    if b.hp <= 0 then V.ganarJefe() end
                end
            end
            if d.golpeados and d.golpeados[b] then d.golpeados[b] = d.golpeados[b] - dt end
        end
        if borrar then
            if not fuera and d.tipo == "plasma" then chispazo(d.x, d.y, 6, {C.morado, C.rosa}) end
            quitar(disparos, i)
        end
    end
    -- enemigos
    local danioToque = min(25, 6 + floor(save.sector * 0.6))
    for i = #enemigos, 1, -1 do
        local e = enemigos[i]
        e.t = e.t + dt
        e.golpe = max(0, e.golpe - dt)
        if e.tipo == "zumbador" or e.tipo == "mini" then
            e.y = e.y + ((e.tipo == "mini") and 55 or 45) * dt
        elseif e.tipo == "zigzag" then
            e.y = e.y + 34 * dt
            e.x = e.x0 + sin(e.t * 2.6) * 30
        elseif e.tipo == "tirador" then
            if e.t < 9 then
                e.y = e.y + (e.ystop - e.y) * min(1, dt * 1.5)
                e.disparo = e.disparo - dt
                if e.disparo <= 0 and not vi.perdio then e.disparo = 2.4; apuntar(e.x, e.y + 4, velBala()) end
            else
                e.y = e.y + 45 * dt
            end
        elseif e.tipo == "roca" or e.tipo == "roquita" or e.tipo == "medusita" or e.tipo == "llamarada" then
            e.y = e.y + e.vy * dt
            e.x = e.x + e.vx * dt
            if e.tipo == "llamarada" and rnd() < 0.4 and #parts < 120 then
                parts[#parts + 1] = {x = e.x, y = e.y, vx = 0, vy = -10, vida = 0.25, col = (rnd() < 0.5) and C.naranja or C.amarillo}
            end
        elseif e.tipo == "satelite" or e.tipo == "escupidor" then
            -- bajan, se quedan un rato disparando y se van
            if e.t < 8 then
                e.y = e.y + (e.ystop - e.y) * min(1, dt * 1.2)
                e.disparo = e.disparo - dt
                if e.disparo <= 0 and not vi.perdio then
                    if e.tipo == "satelite" then
                        e.disparo = 3
                        local giro = rnd()
                        for k = 1, 6 do local a = giro + k / 6 * 6.283; balaEnemiga(e.x, e.y, cos(a) * velBala() * 0.6, sin(a) * velBala() * 0.6) end
                    else
                        e.disparo = 2.4
                        for k = -1, 1 do apuntar(e.x, e.y + 4, velBala() * 0.9, k * 0.3) end
                    end
                end
            else
                e.y = e.y + 45 * dt
            end
        elseif e.tipo == "copo" then
            e.y = e.y + 24 * dt
            e.x = e.x0 + sin(e.t * 1.5) * 18
            e.disparo = e.disparo - dt
            if e.disparo <= 0 and e.y > 10 and not vi.perdio then
                e.disparo = 2.8
                local v = velBala() * 0.55
                for _, d in ipairs({{-1, 1}, {1, 1}, {-1, -1}, {1, -1}}) do balaEnemiga(e.x, e.y, d[1] * v * 0.7, d[2] * v * 0.7) end
            end
        elseif e.tipo == "pirata" then
            e.x = e.x + e.vx * dt
            e.disparo = e.disparo - dt
            if e.disparo <= 0 and e.x > 5 and e.x < W - 5 and not vi.perdio then e.disparo = 1.1; balaEnemiga(e.x, e.y + 4, 0, velBala()) end
        elseif e.tipo == "medusa" then
            -- baja a empujones
            local pulso = (e.t % 1.4 < 0.35) and 70 or 12
            e.y = e.y + pulso * dt
            e.x = e.x0 + sin(e.t * 0.9) * 10
        elseif e.tipo == "rebote" then
            e.x = e.x + e.vx * dt
            e.y = e.y + e.vy * dt
            if e.x < 6 then e.x = 6; e.vx = abs(e.vx) elseif e.x > W - 6 then e.x = W - 6; e.vx = -abs(e.vx) end
        elseif e.tipo == "kamikaze" then
            if e.t < 1 then e.y = e.y + 30 * dt
            else
                if not e.ax then
                    local a = math.atan2(nave.y - e.y, nave.x - e.x)
                    e.ax, e.ay = cos(a) * 95, sin(a) * 95
                end
                e.x = e.x + e.ax * dt; e.y = e.y + e.ay * dt
            end
        end
        if e.y > H + 15 or e.x < -20 or e.x > W + 20 then
            quitar(enemigos, i)
        elseif not vi.perdio and abs(e.x - nave.x) < e.r + 3 and abs(e.y - nave.y) < e.r + 3 then
            danarNave(danioToque)
            e.hp = e.hp - 4
            if e.hp <= 0 then matarEnemigo(i) end
        end
    end
    -- balas enemigas
    local danioBala = min(20, 4 + floor(save.sector * 0.5))
    for i = #balasE, 1, -1 do
        local b = balasE[i]
        b.x = b.x + b.vx * dt
        b.y = b.y + b.vy * dt
        if b.y > H + 5 or b.y < -10 or b.x < -5 or b.x > W + 5 then quitar(balasE, i)
        elseif not vi.perdio and abs(b.x - nave.x) < 3.5 and abs(b.y - nave.y) < 3.5 then
            danarNave(danioBala)
            quitar(balasE, i)
        end
    end
    -- premios
    local alcance = valorDe("iman")
    for i = #premios, 1, -1 do
        local p = premios[i]
        p.t = p.t + dt
        local dx, dy = nave.x - p.x, nave.y - p.y
        local d = sqrt(dx * dx + dy * dy)
        if d < alcance and d > 0.5 and not vi.perdio then
            p.x = p.x + dx / d * 130 * dt; p.y = p.y + dy / d * 130 * dt
        else
            p.y = p.y + 30 * dt
        end
        if p.y > H + 6 or p.t > 12 then quitar(premios, i)
        elseif d < 8 and not vi.perdio then
            if p.tipo == "$" then
                save.dinero = save.dinero + p.val; save.total = save.total + p.val
                vi.ganado = vi.ganado + p.val
                flotar("+$" .. p.val, p.x - 8, p.y - 8, C.amarillo)
                sonar(SFX.moneda)
            elseif p.tipo == "+" then
                nave.hp = min(nave.max, nave.hp + floor(nave.max * 0.3))
                flotar("+VIDA", p.x - 10, p.y - 8, C.verde); sonar(SFX.compra)
            elseif p.tipo == "P" then
                nave.poder = 8
                avisar("PODER! DISPARAS AL DOBLE DE RAPIDO", C.morado, 2); sonar(SFX.raro)
            elseif p.tipo == "B" then
                save.bomba = min(5, save.bomba + 1)
                flotar("+BOMBA", p.x - 12, p.y - 8, C.naranja); sonar(SFX.compra)
            end
            quitar(premios, i)
        end
    end
end

-- =====================================================================
-- ESTACION (tienda)
-- =====================================================================
-- S.TABS = {"MEJORAS", "PUNTAS", "ARMAS", "NAVES", "OBJETOS"}   (antes)
S.TABS = {"MEJORAS", "PUNTAS", "ARMAS", "NAVES", "OBJETOS", "ESTILO"}

function S.abrir()
    G.estado = "tienda"
    G.menu.tienda = 1
    G.menu.scroll = 0
    tocarMusica("tienda")
    sonar(SFX.menu)
    ayuda("tienda", "L1 Y R1 CAMBIAN DE PESTANA. A COMPRA. B PARA SALIR")
end

function S.filas()
    local t = S.TABS[G.menu.tab]
    if t == "MEJORAS" then return #MEJORAS elseif t == "PUNTAS" then return #PUNTAS
    elseif t == "ARMAS" then return #ARMAS elseif t == "NAVES" then return #NAVES
    elseif t == "ESTILO" then return #ESTILO end
    return #OBJETOS
end

local function noAlcanza(precio)
    sonar(SFX.no)
    avisar("TE FALTAN $" .. (precio - save.dinero) .. ". VE A MINAR MAS!", C.rojo, 2)
end

-- regresa: texto de enmedio, precio (o nil), descripcion, texto del boton A
function S.info(tab, i)
    if tab == "MEJORAS" then
        local m = MEJORAS[i]
        local nv = save[m.id]
        local desc = m.txt .. ". AHORA: " .. string.format(m.fmt, m.val[nv])
        if m.nombres then desc = m.nombres[nv] .. ": " .. desc end
        if nv >= #m.val then return "NV " .. nv .. "/" .. #m.val, nil, desc, nil end
        return "NV " .. nv .. "/" .. #m.val, m.precios[nv + 1], desc .. "  SIGUIENTE: " .. string.format(m.fmt, m.val[nv + 1]), "MEJORAR"
    elseif tab == "PUNTAS" then
        local p = PUNTAS[i]
        if save.punta == p.id then return "PUESTA", nil, p.txt, nil end
        if save.puntas[p.id] then return "TUYA", nil, p.txt, "PONER" end
        if p.cofre then return "COFRE", nil, p.txt .. ". SALE EN COFRES LEGENDARIOS", nil end
        return "", p.precio, p.txt, "COMPRAR"
    elseif tab == "ARMAS" then
        local a = ARMAS[i]
        local nv = save.armas[i] or 0
        if nv == 0 then return "", a.precio, a.txt, "COMPRAR" end
        local medio = "NV " .. nv .. "/5"
        if save.arma ~= i then return medio, nil, a.txt .. ". A PARA USARLA", "USAR" end
        if nv >= 5 then return medio, nil, a.txt .. ". LA ESTAS USANDO", nil end
        return medio, a.mejoras[nv], a.txt .. ". LA ESTAS USANDO", "MEJORAR"
    elseif tab == "NAVES" then
        local n = NAVES[i]
        if save.nave == i then return "PUESTA", nil, n.txt, nil end
        if save.naves[i] then return "TUYA", nil, n.txt, "USAR" end
        if n.cofre then return "COFRE", nil, n.txt .. ". SALE EN COFRES LEGENDARIOS", nil end
        return "", n.precio, n.txt, "COMPRAR"
    elseif tab == "ESTILO" then
        local e = ESTILO[i]
        -- local puesto = (e.tipo == "gorro" and save.gorro == i) or (e.tipo == "estela" and save.estela == i)   (antes)
        local puesto = (save[e.tipo] == i)   -- gorro, estela, pintura o cara
        if puesto then return "PUESTO", nil, e.txt .. ". A PARA QUITARLO", "QUITAR" end
        if save.estilos[i] then return "TUYO", nil, e.txt, "PONER" end
        if e.curar then
            if (save.curados or 0) >= e.curar then return "GANADO", nil, e.txt, "PONER" end
            return (save.curados or 0) .. "/" .. e.curar, nil, e.txt, nil
        end
        if e.robot then   -- (idea de Maximo) se gana venciendo al ROBOT EXCAVADOR
            if (save.robotsVencidos or 0) >= e.robot then return "GANADA", nil, e.txt, "PONER" end
            return "0/" .. e.robot, nil, e.txt, nil
        end
        return "", e.precio, e.txt, "COMPRAR"
    else
        local o = OBJETOS[i]
        local n = save[o.id]
        if n >= o.max then return "TIENES " .. n, nil, o.txt .. ". YA TIENES EL MAXIMO", nil end
        return "TIENES " .. n, o.precio, o.txt, "COMPRAR"
    end
end

function S.comprar(tab, i)
    tab = tab or S.TABS[G.menu.tab]
    i = i or G.menu.tienda
    local medio, precio, _, accion = S.info(tab, i)
    if not accion then
        sonar(SFX.no)
        if medio == "COFRE" then avisar("ESA NO SE VENDE: SOLO SALE EN COFRES LEGENDARIOS", C.amarillo, 2)
        elseif tab == "ESTILO" then avisar("CURA PLANETAS CORRUPTOS PARA GANARLA", C.morado, 2)
        else avisar("YA ESTA AL MAXIMO O YA LA TIENES PUESTA", C.gris, 1.5) end
        return
    end
    if precio and save.dinero < precio then noAlcanza(precio); return end
    if precio then save.dinero = save.dinero - precio end
    if tab == "MEJORAS" then
        local m = MEJORAS[i]
        save[m.id] = save[m.id] + 1
        avisar(m.nombre .. " NIVEL " .. save[m.id] .. "!", C.verde, 1.8)
    elseif tab == "PUNTAS" then
        local p = PUNTAS[i]
        save.puntas[p.id] = true
        save.punta = p.id
        avisar("TIENES PUESTA LA " .. p.nombre, p.col, 1.8)
    elseif tab == "ARMAS" then
        local a = ARMAS[i]
        if (save.armas[i] or 0) == 0 then save.armas[i] = 1; save.arma = i; avisar("NUEVA ARMA: " .. a.nombre .. "!", a.col, 1.8)
        elseif save.arma ~= i then save.arma = i; avisar("AHORA USAS " .. a.nombre, a.col, 1.5)
        else save.armas[i] = save.armas[i] + 1; avisar(a.nombre .. " NIVEL " .. save.armas[i] .. "!", a.col, 1.8) end
    elseif tab == "NAVES" then
        save.naves[i] = true
        save.nave = i
        avisar("AHORA VUELAS EN LA " .. NAVES[i].nombre, C.cian, 1.8)
    elseif tab == "ESTILO" then
        local e = ESTILO[i]
        -- local campo = (e.tipo == "gorro") and "gorro" or "estela"   (antes)
        local campo = e.tipo
        if save[campo] == i then save[campo] = 0; avisar("TE QUITASTE " .. e.nombre, C.gris, 1.5)
        else save.estilos[i] = true; save[campo] = i; avisar("TE PUSISTE " .. e.nombre .. "!", C.rosa, 1.8) end
    else
        local o = OBJETOS[i]
        save[o.id] = save[o.id] + 1
        avisar("COMPRASTE " .. o.nombre, C.verde, 1.2)
    end
    sonar(precio and SFX.compra or SFX.menu)
    revisarMedallas()
    guardar()
end

-- =====================================================================
-- ACCIONES (botones)
-- =====================================================================
-- local PAUSA_OPS = {"SEGUIR", "SONIDO", "MENU PRINCIPAL"}   (antes)
local PAUSA_OPS = {"SEGUIR", "SONIDO", "PUESTO DE AVANZADA", "MENU PRINCIPAL"}   -- (idea de Maximo)

local function empezar()
    Mapa.generar(save.sector)
    Mapa.entrar()
    avisar("SECTOR " .. save.sector .. ". DINERO $" .. save.dinero .. ((save.modo == 2) and ". MODO TRANQUILO" or ""), C.amarillo, 2.5)
end

-- =====================================================================
-- COFRES
-- =====================================================================
local function darOro(base)
    local v = floor(base * (0.8 + rnd() * 0.6) * (1 + (save.sector - 1) * 0.15))
    save.dinero = save.dinero + v; save.total = save.total + v
    return v
end

function S.premioCofre(r)
    local x = rnd()
    local function oro(base)
        local v = darOro(base)
        return {txt = "$" .. v, sub = "MONEDAS PARA LA TIENDA", col = C.amarillo, icono = "oro"}
    end
    local function punta(ids)
        local id = ids[rnd(1, #ids)]
        local p = puntaInfo(id)
        if save.puntas[id] then
            local v = darOro((p.precio or 60000) / 5)
            return {txt = p.nombre, sub = "REPETIDA: TE DAMOS $" .. v, col = p.col, icono = "punta", id = id}
        end
        save.puntas[id] = true
        return {txt = p.nombre, sub = "PUNTA NUEVA! PONLA EN EQUIPO", col = p.col, icono = "punta", id = id, nuevo = true}
    end
    local function nave(lista)
        local i = lista[rnd(1, #lista)]
        local n = NAVES[i]
        if save.naves[i] then
            local v = darOro((n.precio or 80000) / 5)
            return {txt = n.nombre, sub = "REPETIDA: TE DAMOS $" .. v, col = C.cian, icono = "nave", id = i}
        end
        save.naves[i] = true
        return {txt = n.nombre, sub = "NAVE NUEVA! ELIGELA EN EQUIPO", col = C.cian, icono = "nave", id = i, nuevo = true}
    end
    local function municion()
        local cand = {}
        for i = 1, #ARMAS do if (save.armas[i] or 0) >= 1 and save.armas[i] < 5 then cand[#cand + 1] = i end end
        if #cand == 0 then return oro(300) end
        local i = cand[rnd(1, #cand)]
        save.armas[i] = save.armas[i] + 1
        return {txt = "MUNICION " .. ARMAS[i].nombre, sub = "TU " .. ARMAS[i].nombre .. " SUBE AL NIVEL " .. save.armas[i], col = ARMAS[i].col, icono = "arma", id = i}
    end
    local function arma(ids)
        local id = ids[rnd(1, #ids)]
        local i = 1
        for k, a in ipairs(ARMAS) do if a.id == id then i = k end end
        if (save.armas[i] or 0) == 0 then
            save.armas[i] = 1
            return {txt = ARMAS[i].nombre, sub = "ARMA NUEVA! ELIGELA EN EQUIPO", col = ARMAS[i].col, icono = "arma", id = i, nuevo = true}
        end
        return municion()
    end
    local function mejora(n)
        local cand = {}
        for _, m in ipairs(MEJORAS) do if save[m.id] < maxNivel(m) then cand[#cand + 1] = m end end
        if #cand == 0 then return oro(1000) end
        local m = cand[rnd(1, #cand)]
        save[m.id] = min(maxNivel(m), save[m.id] + n)
        return {txt = m.nombre .. " NIVEL " .. save[m.id], sub = "MEJORA GRATIS!", col = C.verde, icono = "mejora"}
    end
    local function objetos()
        local o = OBJETOS[rnd(1, #OBJETOS)]
        if save[o.id] >= o.max then return oro(200) end
        local n = min(o.max - save[o.id], 2)
        save[o.id] = save[o.id] + n
        return {txt = n .. " " .. o.nombre, sub = o.txt, col = C.naranja, icono = "objeto"}
    end
    local function gema(n)
        save.gemas = save.gemas + n
        local v = darOro(120 * n)
        return {txt = n .. ((n == 1) and " GEMA RARA" or " GEMAS RARAS"), sub = "Y $" .. v, col = C.rosa, icono = "gema"}
    end
    if r == 1 then
        if x < 0.35 then return oro(150) elseif x < 0.6 then return objetos() elseif x < 0.72 then return gema(1)
        elseif x < 0.84 then return punta({"diamante", "fuego"}) elseif x < 0.94 then return municion() end
        return arma({"abanico"})
    elseif r == 2 then
        if x < 0.25 then return oro(450) elseif x < 0.45 then return punta({"hielo", "iman", "turbo"})
        elseif x < 0.6 then return arma({"abanico", "laser"}) elseif x < 0.72 then return nave({2, 3})
        elseif x < 0.9 then return mejora(1) end
        return municion()
    elseif r == 3 then
        if x < 0.15 then return oro(1300) elseif x < 0.35 then return punta({"ancha", "laser"})
        elseif x < 0.55 then return arma({"misiles", "onda"}) elseif x < 0.72 then return nave({4, 5})
        elseif x < 0.88 then return mejora(2) end
        return gema(3)
    end
    if x < 0.3 then return punta({"galactica", "meteoro"}) elseif x < 0.48 then return arma({"plasma"})
    elseif x < 0.78 then return nave({6, 7, 8}) end
    return oro(6000)
end

function S.abrirCofre(r)
    local R = RAREZAS[r]
    if G.cofre then return end
    if save.llaves < R.llaves then
        sonar(SFX.no)
        avisar("TE FALTAN " .. (R.llaves - save.llaves) .. " LLAVES. LLEGA AL NUCLEO DE LOS PLANETAS!", C.rojo, 2.5)
        return
    end
    save.llaves = save.llaves - R.llaves
    save.cofres = save.cofres + 1
    local premio = S.premioCofre(r)
    G.cofre = {r = r, t = 0, premio = premio, abierto = false, golpe = 0}
    medalla("cofre")
    if r == 4 then medalla("legendario") end
    revisarMedallas()
    guardar()
end

function S.actualizarCofre(dt)
    local c = G.cofre
    c.t = c.t + dt
    if c.t < 1.1 then
        c.golpe = c.golpe - dt
        if c.golpe <= 0 then c.golpe = 0.28 - c.t * 0.15; sonar(SFX.golpe) end
    elseif not c.abierto then
        c.abierto = true
        chispazo(100, 92, 40, {RAREZAS[c.r].col, C.blanco, C.amarillo})
        sonar(SFX.gema)
        if c.r >= 3 then sonar(SFX.raro) end
        G.flash = 0.35
    end
end

-- =====================================================================
-- MENU PRINCIPAL (pestanas abajo, como en Galaxia: COFRES EQUIPO JUGAR MEJORAS AJUSTES)
-- =====================================================================
local Lob = {}
Lob.TABS = {"COFRES", "EQUIPO", "JUGAR", "MEJORAS", "AJUSTES"}
-- Lob.AJUSTES = {"SONIDO", "MUSICA", "MEDALLAS", "CONTROLES", "NUEVA PARTIDA", "SALIR"}   (antes)
-- Lob.AJUSTES = {"SONIDO", "MUSICA", "DISPARO", "MEDALLAS", "CONTROLES", "NUEVA PARTIDA", "SALIR"}   (antes)
Lob.AJUSTES = {"SONIDO", "MUSICA", "DISPARO", "NOVEDADES", "MEDALLAS", "CONTROLES", "NUEVA PARTIDA", "SALIR"}
Lob.MODOS = {
    {nombre = "AVENTURA", col = C.amarillo, txt = "LOS ENEMIGOS PEGAN NORMAL"},
    {nombre = "TRANQUILO", col = C.verde, txt = "LOS ENEMIGOS PEGAN LA MITAD Y SUS BALAS VAN LENTO"},
    {nombre = "DIFICIL", col = C.rojo, txt = "LOS ENEMIGOS PEGAN MAS FUERTE, PERO LOS MINERALES PAGAN +50%"},   -- (idea de Maximo)
}

function Lob.entrar()
    G.estado = "titulo"
    G.lob.tab = 3
    G.lob.foco = "contenido"
    G.lob.modo = save.modo
    G.lob.confirmar = false
    mina = nil
    viaje = nil
    limpiarEfectos()
    tocarMusica("titulo")
end

function Lob.tab(d)
    local lob = G.lob
    lob.tab = (lob.tab - 1 + d) % #Lob.TABS + 1
    lob.confirmar = false
    sonar(SFX.menu)
end

function Lob.jugar()
    save.modo = G.lob.modo
    sonar(SFX.despegue)
    empezar()
end

-- cambia la nave, la punta o el arma por la siguiente que tengas
function Lob.cambiar(fila, d)
    if fila == 1 then
        local i = save.nave
        for k = 1, #NAVES do i = (i - 1 + d) % #NAVES + 1; if save.naves[i] then break end end
        save.nave = i
    elseif fila == 2 then
        local _, i = puntaInfo(save.punta)
        for k = 1, #PUNTAS do i = (i - 1 + d) % #PUNTAS + 1; if save.puntas[PUNTAS[i].id] then break end end
        save.punta = PUNTAS[i].id
    else
        local i = save.arma
        for k = 1, #ARMAS do i = (i - 1 + d) % #ARMAS + 1; if (save.armas[i] or 0) > 0 then break end end
        save.arma = i
    end
    sonar(SFX.menu)
    guardar()
end

function Lob.nuevaPartida()
    local snd, mus, rec, med = save.sonido, save.musica, save.record, save.medallas
    save = porDefecto()
    save.sonido, save.musica, save.record, save.medallas = snd, mus, rec, med   -- el record y las medallas se quedan
    guardar()
    G.lob.confirmar = false
    G.lob.modo = save.modo
    empezar()
    avisar("PARTIDA NUEVA! TU MEJOR SECTOR Y TUS MEDALLAS SE QUEDAN", C.verde, 3)
end

function Lob.accion(a)
    local lob = G.lob
    if G.cofre then
        if (a == "aceptar" or a == "atras" or a == "start") and G.cofre.t > 1.6 then G.cofre = nil; sonar(SFX.menu) end
        return
    end
    if lob.ayuda then
        if a == "aceptar" or a == "atras" or a == "start" then lob.ayuda = false; sonar(SFX.menu) end
        return
    end
    if a == "l1" then Lob.tab(-1); return end
    if a == "r1" then Lob.tab(1); return end
    if a == "start" then Lob.jugar(); return end
    if lob.foco == "barra" then
        if a == "izq" then Lob.tab(-1)
        elseif a == "der" then Lob.tab(1)
        elseif a == "arriba" or a == "aceptar" then lob.foco = "contenido"; sonar(SFX.menu) end
        return
    end
    if a == "atras" then lob.foco = "barra"; lob.confirmar = false; sonar(SFX.menu); return end
    local tab = Lob.TABS[lob.tab]
    if tab == "JUGAR" then
        -- if a == "izq" or a == "der" then lob.modo = 3 - lob.modo; sonar(SFX.menu)   (antes: solo 2 modos)
        if a == "der" then lob.modo = lob.modo % #Lob.MODOS + 1; sonar(SFX.menu)
        elseif a == "izq" then lob.modo = (lob.modo - 2) % #Lob.MODOS + 1; sonar(SFX.menu)
        elseif a == "abajo" then lob.foco = "barra"; sonar(SFX.menu)
        elseif a == "aceptar" then Lob.jugar() end
    elseif tab == "EQUIPO" then
        if a == "arriba" then lob.equipoSel = max(1, lob.equipoSel - 1); sonar(SFX.menu)
        elseif a == "abajo" then
            if lob.equipoSel >= 3 then lob.foco = "barra" else lob.equipoSel = lob.equipoSel + 1 end
            sonar(SFX.menu)
        elseif a == "izq" then Lob.cambiar(lob.equipoSel, -1)
        elseif a == "der" or a == "aceptar" then Lob.cambiar(lob.equipoSel, 1) end
    elseif tab == "COFRES" then
        local s = lob.cofreSel
        if a == "izq" and s % 2 == 0 then lob.cofreSel = s - 1; sonar(SFX.menu)
        elseif a == "der" and s % 2 == 1 then lob.cofreSel = s + 1; sonar(SFX.menu)
        elseif a == "arriba" and s > 2 then lob.cofreSel = s - 2; sonar(SFX.menu)
        elseif a == "abajo" then
            if s > 2 then lob.foco = "barra" else lob.cofreSel = s + 2 end
            sonar(SFX.menu)
        elseif a == "aceptar" then S.abrirCofre(s) end
    elseif tab == "MEJORAS" then
        local n = #MEJORAS
        if a == "arriba" then lob.tienda = max(1, lob.tienda - 1); sonar(SFX.menu)
        elseif a == "abajo" then
            if lob.tienda >= n then lob.foco = "barra" else lob.tienda = lob.tienda + 1 end
            sonar(SFX.menu)
        elseif a == "aceptar" then S.comprar("MEJORAS", lob.tienda) end
    elseif tab == "AJUSTES" then
        local n = #Lob.AJUSTES
        if a == "arriba" then lob.ajusteSel = max(1, lob.ajusteSel - 1); lob.confirmar = false; sonar(SFX.menu)
        elseif a == "abajo" then
            if lob.ajusteSel >= n then lob.foco = "barra" else lob.ajusteSel = lob.ajusteSel + 1 end
            lob.confirmar = false
            sonar(SFX.menu)
        elseif a == "aceptar" or ((a == "izq" or a == "der") and lob.ajusteSel <= 2) then
            local op = Lob.AJUSTES[lob.ajusteSel]
            sonar(SFX.menu)
            if op == "SONIDO" then
                save.sonido = not save.sonido
                love.audio.setVolume(save.sonido and 1 or 0)
                guardar()
            elseif op == "MUSICA" then
                save.musica = not save.musica
                MUSICA.activa = save.musica
                tocarMusica(MUSICA.pedida or "titulo")
                guardar()
            elseif op == "DISPARO" then save.autoDisparo = not save.autoDisparo; guardar()
            elseif op == "NOVEDADES" then Taller.NV.abrir()
            elseif op == "LOGROS" then Taller.LG.pantalla()   -- (logros) la pantalla de LOGROS
            elseif op == "MEDALLAS" then G.estado = "medallas"
            elseif op == "CONTROLES" then lob.ayuda = true
            elseif op == "NUEVA PARTIDA" then
                if lob.confirmar then Lob.nuevaPartida() else lob.confirmar = true end
            elseif op == "SALIR" then
                guardar()
                love.event.quit()
            end
        end
    end
end

local function accion(a)
    local e = G.estado
    if a == "atacar" and e ~= "mina" then a = "teleporte" end   -- fuera de la mina, Y hace lo de antes
    if e == "taller" then Taller.accion(a); return end   -- (idea de Maximo) el TALLER
    if e == "mina" and G.cofre then   -- (idea de Maximo) un COFRE DE LA MINA se esta abriendo
        if (a == "aceptar" or a == "atras" or a == "start") and G.cofre.t > 1.6 then G.cofre = nil; sonar(SFX.menu) end
        return
    end
    if e == "mina" then
        if G.rescate then return end
        if a == "start" then G.pausaDe = e; G.estado = "pausa"; G.menu.pausa = 1; sonar(SFX.menu)
        elseif a == "dinamita" then Mina.dinamita()
        elseif a == "teleporte" then Mina.teleporte()
        elseif a == "atacar" then Taller.AR.atacar()
        elseif a == "l1" then Mina.botiquin()
        elseif a == "r1" then Mina.bidon() end
    elseif e == "viaje" then
        if a == "start" then G.pausaDe = e; G.estado = "pausa"; G.menu.pausa = 1; sonar(SFX.menu)
        elseif a == "dinamita" then V.bomba()
        elseif a == "l1" then V.cambiarArma(-1)
        elseif a == "r1" or a == "teleporte" then V.cambiarArma(1) end
    elseif e == "mapa" then
        if a == "arriba" then Mapa.mover(0, -1)
        elseif a == "abajo" then Mapa.mover(0, 1)
        elseif a == "izq" then Mapa.mover(-1, 0)
        elseif a == "der" then Mapa.mover(1, 0)
        elseif a == "aceptar" then Mapa.aceptar()
        elseif a == "atras" then guardar(); Lob.entrar(); sonar(SFX.menu)
        elseif a == "start" then G.pausaDe = e; G.estado = "pausa"; G.menu.pausa = 1; sonar(SFX.menu) end
    elseif e == "naveMenu" then
        -- antes: if a == "arriba" or a == "abajo" then G.menu.nave = 3 - G.menu.nave; sonar(SFX.menu)
        -- (antes: 3 opciones) ahora 4: seguir, tienda, TALLER, despegar
        if a == "arriba" then G.menu.nave = (G.menu.nave - 2) % 4 + 1; sonar(SFX.menu)
        elseif a == "abajo" then G.menu.nave = G.menu.nave % 4 + 1; sonar(SFX.menu)
        elseif a == "aceptar" or a == "start" then
            sonar(SFX.menu)
            if G.menu.nave == 1 then G.estado = "mina"; j.enZona = "nave"; tocarMusica("mina")
            elseif G.menu.nave == 2 then G.tiendaNave = true; S.abrir()   -- la tienda tambien dentro de la nave
            elseif G.menu.nave == 3 then Taller.abrir()   -- (idea de Maximo) el TALLER
            else sonar(SFX.despegue); guardar(); Mapa.entrar() end
        elseif a == "atras" then G.estado = "mina"; j.enZona = "nave"; tocarMusica("mina") end
    elseif e == "tienda" then
        local n = S.filas()
        if a == "arriba" then G.menu.tienda = (G.menu.tienda - 2) % n + 1; sonar(SFX.menu)
        elseif a == "abajo" then G.menu.tienda = G.menu.tienda % n + 1; sonar(SFX.menu)
        elseif a == "izq" or a == "l1" then G.menu.tab = (G.menu.tab - 2) % #S.TABS + 1; G.menu.tienda = 1; G.menu.scroll = 0; sonar(SFX.menu)
        elseif a == "der" or a == "r1" then G.menu.tab = G.menu.tab % #S.TABS + 1; G.menu.tienda = 1; G.menu.scroll = 0; sonar(SFX.menu)
        elseif a == "aceptar" then S.comprar()
        -- antes: elseif a == "atras" or a == "start" then guardar(); Mapa.entrar() end
        elseif a == "atras" or a == "start" then
            guardar()
            if G.tiendaNave then   -- si la abriste en la nave, regresas a la nave
                G.tiendaNave = nil; G.estado = "naveMenu"; G.menu.nave = 2; tocarMusica("mina"); sonar(SFX.menu)
            else Mapa.entrar() end
        end
    elseif e == "titulo" then Lob.accion(a)
    elseif e == "medallas" then
        if a == "atras" or a == "aceptar" or a == "start" then G.estado = "titulo"; sonar(SFX.menu) end
    elseif e == "pausa" then
        if a == "arriba" then G.menu.pausa = (G.menu.pausa - 2) % #PAUSA_OPS + 1; sonar(SFX.menu)
        elseif a == "abajo" then G.menu.pausa = G.menu.pausa % #PAUSA_OPS + 1; sonar(SFX.menu)
        elseif a == "start" or a == "atras" then G.estado = G.pausaDe; sonar(SFX.menu)
        elseif a == "aceptar" then
            local op = PAUSA_OPS[G.menu.pausa]
            sonar(SFX.menu)
            if op == "SEGUIR" then G.estado = G.pausaDe
            elseif op == "SONIDO" then
                save.sonido = not save.sonido
                love.audio.setVolume(save.sonido and 1 or 0)
            elseif op == "PUESTO DE AVANZADA" then Puesto.poner()
            elseif op == "LOGROS" then Taller.LG.pantalla()   -- (logros) la pantalla de LOGROS
            else
                guardar()
                Lob.entrar()
            end
        end
    end
end

local ESTADOS_MENU = {titulo = true, tienda = true, pausa = true, naveMenu = true, medallas = true, mapa = true, taller = true}

-- FILTRO DE ECO: en la consola cada boton llega dos veces (como control y como tecla por el .gptk).
-- Si el mismo boton llega por la otra via en menos de 0.12 s, es el eco y se ignora.
local ECO = {t = {}, via = {}}
local TECLA_BOTON = {z = "a", space = "a", j = "a", x = "b", backspace = "b", c = "x", v = "x",
    q = "l1", e = "r1", ["return"] = "start", kpenter = "start", escape = "back"}
local PAD_BOTON = {a = "a", b = "b", x = "x", y = "x", leftshoulder = "l1", rightshoulder = "r1", start = "start", back = "back"}
local function esEco(id, via)
    local ahora = love.timer.getTime()
    local t = ECO.t[id]
    if t and ECO.via[id] ~= via and ahora - t < 0.12 then ECO.t[id] = nil; return true end
    ECO.t[id] = ahora; ECO.via[id] = via
    return false
end

function love.keypressed(k)
    local menu = ESTADOS_MENU[G.estado]
    local id = TECLA_BOTON[k]
    if id and esEco(id, "tecla") then return end
    if (k == "up" or k == "w" or k == "down" or k == "s" or k == "left" or k == "a" or k == "right" or k == "d") then
        return   -- las direcciones de los menus las maneja repetirMenus
    elseif k == "z" or k == "space" or k == "j" then accion("aceptar")
    elseif k == "x" or k == "backspace" then
        if menu then accion("atras") else accion("dinamita") end
    -- elseif k == "c" or k == "v" then accion("teleporte")   (antes)
    elseif k == "c" then accion("teleporte")
    elseif k == "v" or k == "f" then accion("atacar")   -- (idea de Maximo) ARMA DEL ROBOT
    elseif k == "q" then accion("l1")
    elseif k == "e" then accion("r1")
    elseif k == "return" or k == "kpenter" then accion("start")
    elseif k == "escape" then
        if menu and G.estado ~= "mapa" then accion("atras") else accion("start") end
    elseif k == "f11" then love.window.setFullscreen(not love.window.getFullscreen())
    end
end

function love.gamepadpressed(js, b)
    local menu = ESTADOS_MENU[G.estado]
    local id = PAD_BOTON[b]
    if id and esEco(id, "control") then return end
    if b == "a" then accion("aceptar")
    elseif b == "b" then
        if menu then accion("atras") else accion("dinamita") end
    -- elseif b == "x" or b == "y" then accion("teleporte")   (antes)
    elseif b == "x" then accion("teleporte")
    elseif b == "y" then accion("atacar")   -- (idea de Maximo) Y: ARMA DEL ROBOT
    elseif b == "leftshoulder" then accion("l1")
    elseif b == "rightshoulder" then accion("r1")
    elseif b == "start" then
        if js:isGamepadDown("back") then guardar(); love.event.quit() else accion("start") end
    elseif b == "back" then
        if menu and G.estado ~= "mapa" then accion("atras") end
    end
end

-- cruceta y stick en los menus, y repetir al mantener una direccion
local rep = {dir = nil, t = 0}
local function repetirMenus(dt)
    if not ESTADOS_MENU[G.estado] then rep.dir = nil; return end
    local d = nil
    for _, js in ipairs(love.joystick.getJoysticks()) do
        if js:isGamepad() then
            local ax, ay = js:getGamepadAxis("leftx"), js:getGamepadAxis("lefty")
            if js:isGamepadDown("dpup") or ay < -0.6 then d = "arriba"
            elseif js:isGamepadDown("dpdown") or ay > 0.6 then d = "abajo"
            elseif js:isGamepadDown("dpleft") or ax < -0.6 then d = "izq"
            elseif js:isGamepadDown("dpright") or ax > 0.6 then d = "der" end
        end
    end
    local kb = love.keyboard.isDown
    if kb("up", "w") then d = "arriba" elseif kb("down", "s") then d = "abajo"
    elseif kb("left", "a") then d = "izq" elseif kb("right", "d") then d = "der" end
    if d ~= rep.dir then
        rep.dir = d; rep.t = 0.35
        if d then accion(d) end
        return
    end
    if not d then return end
    rep.t = rep.t - dt
    if rep.t <= 0 then rep.t = (G.estado == "mapa") and 0.25 or 0.1; accion(d) end
end

-- ------------------------------------------------------------------ efectos
local function actualizarEfectos(dt)
    for i = #parts, 1, -1 do
        local p = parts[i]
        p.vida = p.vida - dt
        if p.vida <= 0 then quitar(parts, i)
        else
            p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt
            p.vy = p.vy + 60 * dt
        end
    end
    for i = #flotantes, 1, -1 do
        local f = flotantes[i]
        f.t = f.t - dt
        f.y = f.y - 12 * dt
        if f.t <= 0 then table.remove(flotantes, i) end
    end
    if G.aviso then G.aviso.t = G.aviso.t - dt; if G.aviso.t <= 0 then G.aviso = nil end end
    G.temblor = max(0, G.temblor - dt)
    G.flash = max(0, G.flash - dt)
end

-- ------------------------------------------------------------------ LOVE
function love.load()
    love.graphics.setDefaultFilter("nearest", "nearest")
    love.graphics.setLineStyle("rough")
    love.mouse.setVisible(false)
    canvas = love.graphics.newCanvas(W, H)
    cargarSonidos()
    cargarMusica()
    cargarGuardado()
    crearAtlas()
    crearNaves()
    crearEstrellas()
    ARTE.crearTodo()   -- ARTE: fuente, sprites, cielos y fondo del espacio (una sola vez)
    love.audio.setVolume(save.sonido and 1 or 0)
    MUSICA.activa = save.musica
    G.lob.modo = save.modo
    nuevoRobot()
    tocarMusica("titulo")
    love.resize(love.graphics.getDimensions())
end

function love.resize(w, h)
    escala = min(w / W, h / H)
    offX = floor((w - W * escala) / 2)
    offY = floor((h - H * escala) / 2)
end

function love.update(dt)
    dt = min(dt, 1 / 20)
    tiempo = tiempo + dt
    repetirMenus(dt)
    if G.estado == "mina" then
        leerEntrada()
        Mina.actualizar(dt)
    elseif G.estado == "viaje" then
        leerEntrada()
        V.actualizar(dt)
    elseif G.estado ~= "pausa" then
        for _, s in ipairs(ESTRELLAS) do
            s.y = s.y + s.capa * 2 * dt
            if s.y > H then s.y = s.y - H end
        end
    end
    if G.venta then G.venta.t = G.venta.t + dt end
    if G.cofre then S.actualizarCofre(dt) end
    if G.estado == "mapa" or G.estado == "mina" then Mapa.actualizarCometa(dt) end   -- (idea de Maximo) el COMETA
    if G.estado ~= "pausa" then actualizarEfectos(dt) end
end

function love.quit()
    if save then guardar() end
end

-- =====================================================================
-- DIBUJO
-- =====================================================================
--[==[ antes:
local function panel(x, y, w, h, borde)
    color(C.panel, 0.94)
    love.graphics.rectangle("fill", x, y, w, h)
    color(borde or C.oscuro)
    love.graphics.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1)
end
]==]
-- ARTE: panel con sombra, brillo arriba, borde y linea de luz
local function panel(x, y, w, h, borde)
    local lg = love.graphics
    color(C.negro, 0.4); lg.rectangle("fill", x + 2, y + 2, w, h)
    color(C.panel, 0.95); lg.rectangle("fill", x, y, w, h)
    lg.setColor(1, 1, 1, 0.05); lg.rectangle("fill", x + 1, y + 1, w - 2, floor(h / 3))
    color(borde or C.oscuro); lg.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1)
    lg.setColor(1, 1, 1, 0.13); lg.rectangle("fill", x + 1, y + 1, w - 2, 1)
end

local COL_BOTON = {A = C.verde, B = C.rojo, X = C.azul, START = C.amarillo}
local function botones(lista, y)
    local partes, ancho = {}, 0
    for k, b in ipairs(lista) do
        local wb, wt = textoAncho(b[1], 1) + 4, textoAncho(b[2], 1)
        partes[k] = {b[1], b[2], wb, wt}
        ancho = ancho + wb + 3 + wt + ((k > 1) and 8 or 0)
    end
    local x = floor((W - ancho) / 2)
    for k, p in ipairs(partes) do
        if k > 1 then x = x + 8 end
        local cb = COL_BOTON[p[1]] or C.gris
        color({cb[1] * 0.5, cb[2] * 0.5, cb[3] * 0.5}); love.graphics.rectangle("fill", x, y, p[3], 8)
        color(cb); love.graphics.rectangle("fill", x, y - 1, p[3], 8)
        texto(p[1], x + 2, y + 1, 1, C.fondo)
        x = x + p[3] + 3
        texto(p[2], x, y + 1, 1, C.blanco)
        x = x + p[4]
    end
end

--[==[ antes:
local function barra(x, y, w, h, v, col)
    color(C.negro, 0.7); love.graphics.rectangle("fill", x, y, w, h)
    color(col); love.graphics.rectangle("fill", x, y, floor(w * max(0, min(1, v)) + 0.5), h)
    color(C.blanco, 0.5); love.graphics.rectangle("line", x - 0.5, y - 0.5, w + 1, h + 1)
end

function Dib.estrellas(mov)
    for _, s in ipairs(ESTRELLAS) do
        color(C.blanco, s.b * (0.35 + s.capa * 0.2))
        if s.capa == 3 and mov then love.graphics.rectangle("fill", floor(s.x), floor(s.y), 1, 2)
        else love.graphics.rectangle("fill", floor(s.x), floor(s.y), 1, 1) end
    end
end
]==]
-- ARTE: barra con brillo arriba y sombra abajo
local function barra(x, y, w, h, v, col)
    local lg = love.graphics
    color(C.negro, 0.7); lg.rectangle("fill", x, y, w, h)
    local fw = floor(w * max(0, min(1, v)) + 0.5)
    color(col); lg.rectangle("fill", x, y, fw, h)
    if fw > 0 and h >= 3 then
        lg.setColor(1, 1, 1, 0.35); lg.rectangle("fill", x, y, fw, 1)
        lg.setColor(0, 0, 0, 0.25); lg.rectangle("fill", x, y + h - 1, fw, 1)
    end
    color(C.blanco, 0.5); lg.rectangle("line", x - 0.5, y - 0.5, w + 1, h + 1)
end

-- ARTE: estrellas con colores, que titilan, estelas al viajar y algunas con cruz
function Dib.estrellas(mov)
    local lg = love.graphics
    for i = 1, #ESTRELLAS do
        local s = ESTRELLAS[i]
        local c = ARTE.TINTES[i % 4 + 1]
        local tw = mov and 1 or (0.7 + 0.3 * sin(tiempo * (1.3 + s.capa) + i))
        local a = s.b * (0.35 + s.capa * 0.2) * tw
        lg.setColor(c[1], c[2], c[3], a)
        local x, y = floor(s.x), floor(s.y)
        if mov and s.capa >= 2 then lg.rectangle("fill", x, y, 1, s.capa)
        elseif s.capa == 3 and i % 5 == 0 then
            lg.rectangle("fill", x, y, 1, 1)
            lg.setColor(c[1], c[2], c[3], a * 0.4)
            lg.rectangle("fill", x - 1, y, 3, 1); lg.rectangle("fill", x, y - 1, 1, 3)
        else lg.rectangle("fill", x, y, 1, 1) end
    end
end

--[==[ antes:
function Dib.nave(x, y, i, esc, flama)
    esc = esc or 1
    local img = IMG_NAVE[i] or IMG_NAVE[1]
    if flama then
        local f = 2 + (floor(tiempo * 20) % 2) * 2
        color(C.naranja); love.graphics.rectangle("fill", x - 2 * esc, y + 5 * esc, esc, f * esc); love.graphics.rectangle("fill", x + 1 * esc, y + 5 * esc, esc, f * esc)
        color(C.amarillo); love.graphics.rectangle("fill", x - 2 * esc, y + 5 * esc, esc, esc); love.graphics.rectangle("fill", x + 1 * esc, y + 5 * esc, esc, esc)
    end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, floor(x - 5.5 * esc + 0.5), floor(y - 5.5 * esc + 0.5), 0, esc, esc)
    if NAVES[i] and NAVES[i].id == "corona" then
        color(ARCOIRIS[floor(tiempo * 8) % 6 + 1]); love.graphics.rectangle("fill", x - 0.5 * esc, y - 7 * esc, esc, esc)
    end
end

-- el planeta dibujado con circulos
function Dib.planeta(x, y, r, pt, sel)
    local P = PLANETAS[pt]
    local pt = B(pt)
    if pt == 5 then
        color(P.roca); love.graphics.polygon("fill", x - r, y, x - r + 1, y - r + 1, x + 1, y - r, x + r, y - 1, x + r - 1, y + r - 1, x - 1, y + r)
        color(P.tierra); love.graphics.rectangle("fill", x - 1, y - 2, 2, 2)
        return
    end
    color(P.roca); love.graphics.circle("fill", x, y, r)
    color(P.tierra); love.graphics.circle("fill", x - r * 0.2, y - r * 0.2, r * 0.8)
    color(P.borde, 0.8); love.graphics.circle("fill", x - r * 0.4, y - r * 0.4, r * 0.3)
    if pt == 6 or pt == 3 then
        color(P.borde, 0.9); love.graphics.ellipse("line", x, y, r + 4, 2)
    elseif pt == 4 then
        color(C.naranja, 0.6 + 0.3 * sin(tiempo * 4)); love.graphics.rectangle("fill", x - 2, y + 1, 3, 1); love.graphics.rectangle("fill", x + 1, y - 3, 2, 1)
    elseif pt == 7 then
        color(C.verde); love.graphics.rectangle("fill", x + 1, y + 1, 2, 2)
    end
end

function Dib.robot(x, y, mira, helice, parpadeo)
    if parpadeo and floor(tiempo * 16) % 2 == 0 then return end
    x, y = floor(x + 0.5), floor(y + 0.5)
    -- mochila cohete
    color(C.gris); love.graphics.rectangle("fill", (mira > 0) and x - 1 or x + 6, y + 2, 1, 4)
    -- cuerpo
    color({0.95, 0.95, 1}); love.graphics.rectangle("fill", x, y + 2, 6, 5)
    color(C.azul); love.graphics.rectangle("fill", x, y + 5, 6, 2)
    -- casco con visor
    color({0.95, 0.95, 1}); love.graphics.rectangle("fill", x + 1, y - 1, 4, 3)
    color(C.cian); love.graphics.rectangle("fill", (mira > 0) and x + 3 or x + 1, y, 2, 1)
    color(C.amarillo); love.graphics.rectangle("fill", x + 2, y - 2, 1, 1)
    -- taladro
    local p = save.punta
    local col = puntaInfo(p).col
    if p == "galactica" then col = ARCOIRIS[floor(tiempo * 10) % 6 + 1] end
    local dx = (mira > 0) and x + 6 or x - 3
    color(col)
    if j.dig and j.dig.dir == "abajo" then
        love.graphics.polygon("fill", x + 1, y + 7, x + 5, y + 7, x + 3, y + 10)
    elseif mira > 0 then
        love.graphics.polygon("fill", dx, y + 3, dx, y + 7, dx + 3, y + 5)
    else
        love.graphics.polygon("fill", dx + 3, y + 3, dx + 3, y + 7, dx, y + 5)
    end
    if p == "supernova" then color(C.blanco, 0.4 + 0.4 * sin(tiempo * 10)); love.graphics.circle("line", dx + 1.5, y + 5, 3) end
end

function Dib.mina()
    local P = mina.p
    local cam = floor(G.camY + 0.5)
    local dx = (G.temblor > 0) and rnd(-2, 2) or 0
    love.graphics.push()
    love.graphics.translate(dx, 0)
    color(P.hueco); love.graphics.rectangle("fill", 0, 0, W, H)
    -- cielo del planeta con estrellas
    local cy = -cam
    local piso = cy + (SUP - 1) * T
    if piso > 0 then
        color(P.cielo); love.graphics.rectangle("fill", 0, cy, W, (SUP - 1) * T)
        for k = 1, 30 do
            local s = ESTRELLAS[k]
            if s.y * 0.36 + cy < piso - 4 then color(C.blanco, s.b * 0.7); love.graphics.rectangle("fill", floor(s.x), floor(s.y * 0.36 + cy), 1, 1) end
        end
        -- un planeta grande en el cielo
        color(P.borde, 0.35); love.graphics.circle("fill", 160, cy + 26, 14)
        color(P.borde, 0.6); love.graphics.circle("fill", 156, cy + 22, 9)
        -- la nave estacionada
        color(C.gris); love.graphics.rectangle("fill", 18, piso - 4, 2, 4); love.graphics.rectangle("fill", 40, piso - 4, 2, 4)
        Dib.nave(30, piso - 20, save.nave, 3, false)
        texto("NAVE", 22, piso - 46, 1, C.amarillo)
        color(C.amarillo); love.graphics.polygon("fill", 28, piso - 39, 34, piso - 39, 31, piso - 36)
    end
    -- cuadros visibles
    local r1 = max(1, floor(cam / T) + 1)
    local r2 = min(mina.prof, floor((cam + H) / T) + 1)
    local pt = mina.pt
    lote:clear()
    for r = max(r1, SUP), r2 do
        local y = (r - 1) * T - cam
        local fila = mina.mapa[r]
        for c = 1, COLS do
            local ch = fila[c]
            local v = (c * 7 + r * 13) % 3 + 1
            if ch == "." then lote:add(QUAD.hueco[pt][v], (c - 1) * T, y)
            else
                local q = QUAD[ch]
                if q then lote:add(q[pt][v], (c - 1) * T, y) end
            end
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(lote, 0, 0)
    -- borde de la superficie
    if piso > -4 and piso < H then
        for c = 1, COLS do
            if mina.mapa[SUP][c] ~= "." then
                color(P.borde); love.graphics.rectangle("fill", (c - 1) * T, piso, T, 1)
            end
        end
    end
    -- brillos: lava y nucleo
    for r = max(r1, SUP), r2 do
        local fila = mina.mapa[r]
        for c = 1, COLS do
            local ch = fila[c]
            if ch == "~" then
                color(C.amarillo, 0.15 + 0.12 * sin(tiempo * 4 + c + r))
                love.graphics.rectangle("fill", (c - 1) * T, (r - 1) * T - cam, T, T)
            elseif ch == "n" then
                color(ARCOIRIS[floor(tiempo * 6) % 6 + 1], 0.35)
                love.graphics.circle("fill", (c - 1) * T + 4, (r - 1) * T + 4 - cam, 10 + sin(tiempo * 3) * 2)
            end
        end
    end
    -- grietas del cuadro que se esta cavando
    if j.dig then
        local d = j.dig
        local p = min(1, d.t / d.dur)
        local x, y = (d.c - 1) * T, (d.r - 1) * T - cam
        color(C.negro, 0.6)
        if p > 0.2 then love.graphics.rectangle("fill", x + 2, y + 3, 4, 1) end
        if p > 0.45 then love.graphics.rectangle("fill", x + 1, y + 1, 1, 5); love.graphics.rectangle("fill", x + 5, y + 4, 2, 1) end
        if p > 0.7 then love.graphics.rectangle("fill", x + 3, y + 5, 1, 3); love.graphics.rectangle("fill", x + 6, y, 1, 3) end
    end
    -- enemigos
    for _, b in ipairs(mina.bichos) do
        local y = floor(b.y - cam)
        local x = floor(b.x)
        if y > -10 and y < H + 10 then
            if b.tipo == "dron" then
                color({0.5, 0.5, 0.6}); love.graphics.rectangle("fill", x + 1, y + 1, 5, 3)
                color(C.rojo); love.graphics.rectangle("fill", x + 3, y + 2, 1, 1)
                color(C.gris); love.graphics.rectangle("fill", x + ((floor(b.fase * 2) % 2 == 0) and 0 or 2), y, 3, 1); love.graphics.rectangle("fill", x + ((floor(b.fase * 2) % 2 == 0) and 4 or 2), y, 3, 1)
            elseif b.tipo == "lava" then
                if b.vy ~= 0 or b.y < b.y0 then
                    color(C.rojo); love.graphics.rectangle("fill", x, y, 6, 6)
                    color(C.naranja); love.graphics.rectangle("fill", x + 1, y + 1, 4, 3)
                    color(C.amarillo); love.graphics.rectangle("fill", x + 1, y + 1, 1, 1); love.graphics.rectangle("fill", x + 4, y + 1, 1, 1)
                else
                    color(C.amarillo, 0.5 + 0.5 * sin(b.fase)); love.graphics.rectangle("fill", x + 2, y + 2, 1, 1); love.graphics.rectangle("fill", x + 4, y + 2, 1, 1)
                end
            elseif b.tipo == "fantasma" then
                local a = 0.45 + 0.25 * sin(b.fase * 0.5)
                color({0.8, 0.6, 1}, a); love.graphics.rectangle("fill", x, y, 6, 5)
                love.graphics.rectangle("fill", x + (floor(b.fase) % 2), y + 5, 1, 1); love.graphics.rectangle("fill", x + 3 + (floor(b.fase) % 2), y + 5, 1, 1)
                color(C.blanco, a + 0.3); love.graphics.rectangle("fill", x + 1, y + 2, 1, 1); love.graphics.rectangle("fill", x + 4, y + 2, 1, 1)
            elseif b.tipo == "baba" then
                local estira = b.suelo and 0 or 1
                color({0.5, 1, 0.3}); love.graphics.rectangle("fill", x, y + 1 - estira, 6, 4 + estira)
                color({0.3, 0.75, 0.2}); love.graphics.rectangle("fill", x, y + 4, 6, 1)
                color(C.negro); love.graphics.rectangle("fill", x + 1, y + 2, 1, 1); love.graphics.rectangle("fill", x + 4, y + 2, 1, 1)
                color({0.5, 1, 0.3}); love.graphics.rectangle("fill", x + 2, y - 1 - estira, 1, 2); love.graphics.rectangle("fill", x + 4, y - 1 - estira, 1, 2)
            else
                local cc = (B(mina.pt) == 3) and C.cian or ((B(mina.pt) == 4) and C.naranja or C.verde)
                color(cc); love.graphics.rectangle("fill", x, y + sin(b.fase), 6, 4)
                color(C.blanco); love.graphics.rectangle("fill", x + ((b.vx > 0) and 4 or 1), y + 1 + sin(b.fase), 1, 1)
                color(cc, 0.8)
                local pata = floor(b.fase) % 2
                love.graphics.rectangle("fill", x + pata, y + 4, 1, 1); love.graphics.rectangle("fill", x + 4 + pata, y + 4, 1, 1)
            end
            if b.congelado then
                color(C.cian, 0.55); love.graphics.rectangle("fill", x - 1, y - 1, b.w + 2, b.h + 2)
                color(C.blanco, 0.8); love.graphics.rectangle("line", x - 1, y - 1, b.w + 2, b.h + 2)
            end
        end
    end
    -- dinamita
    for _, d in ipairs(G.dinamitas) do
        color(C.rojo); love.graphics.rectangle("fill", d.x - 2, d.y - 4 - cam, 4, 5)
        color(C.amarillo); love.graphics.rectangle("fill", d.x, d.y - 6 - cam, 1, 2)
    end
    -- robot
    if not G.rescate or G.rescate.t < 1.2 then
        local ry = j.y - cam
        if G.rescate then ry = ry - G.rescate.t * G.rescate.t * 40 end
        Dib.robot(j.x, ry, j.mira, j.helice, j.inv > 0 and not G.rescate)
        if G.rescate then
            color(C.gris); love.graphics.rectangle("fill", j.x - 2, ry - 8, 10, 3)
            color(C.rojo); love.graphics.rectangle("fill", j.x + 2, ry - 9, 2, 1)
            color(C.blanco); love.graphics.rectangle("fill", j.x + 3, ry - 5, 1, 5)
        end
    end
    -- particulas y numeritos
    for _, p in ipairs(parts) do
        color(p.col, min(1, p.vida * 3)); love.graphics.rectangle("fill", floor(p.x), floor(p.y - cam), 1, 1)
    end
    for _, f in ipairs(flotantes) do texto(f.txt, f.x, f.y - cam, 1, f.col, min(1, f.t * 2)) end
    love.graphics.pop()
end
]==]

-- ARTE: nave con contorno (imagen 13x13) y flama de 4 colores
function Dib.nave(x, y, i, esc, flama)
    esc = esc or 1
    local lg = love.graphics
    local img = IMG_NAVE[i] or IMG_NAVE[1]
    if flama then
        local f = 2 + (floor(tiempo * 20) % 2) * 2
        for lado = 0, 1 do
            local ex = x + ((lado == 0) and -2 or 1) * esc
            color(C.rojo, 0.7); lg.rectangle("fill", ex, y + 5 * esc, esc, (f + 2) * esc)
            color(C.naranja); lg.rectangle("fill", ex, y + 5 * esc, esc, (f + 1) * esc)
            color(C.amarillo); lg.rectangle("fill", ex, y + 5 * esc, esc, f * esc)
            color(C.blanco); lg.rectangle("fill", ex, y + 5 * esc, esc, 2 * esc)
        end
    end
    lg.setColor(1, 1, 1, 1)
    lg.draw(img, floor(x - 6.5 * esc + 0.5), floor(y - 6.5 * esc + 0.5), 0, esc, esc)
    if NAVES[i] and NAVES[i].id == "corona" then
        color(ARCOIRIS[floor(tiempo * 8) % 6 + 1]); lg.rectangle("fill", x - 0.5 * esc, y - 8 * esc, esc, esc)
    end
end

-- ARTE: planeta ya dibujado (luz, textura, atmosfera, anillos); a = transparencia
function Dib.planeta(x, y, r, pt, sel, a)
    local p = ARTE.planeta(pt, r)
    love.graphics.setColor(1, 1, 1, a or 1)
    love.graphics.draw(p.img, floor(x) - p.ox, floor(y) - p.oy)
end

-- ARTE: robot con sprite (quieto, caminando, volando), mochila con flama
-- y taladro con el color de la punta que gira cuando cava
function Dib.robot(x, y, mira, helice, parpadeo)
    if parpadeo and floor(tiempo * 16) % 2 == 0 then return end
    local lg = love.graphics
    x, y = floor(x + 0.5), floor(y + 0.5)
    local cavando = j.dig ~= nil
    local q
    if cavando then q = ARTE.ROBOT.quieto
    elseif not j.suelo then q = ARTE.ROBOT.vuela
    elseif abs(j.vx) > 5 then q = (floor(tiempo * 8) % 2 == 0) and ARTE.ROBOT.paso or ARTE.ROBOT.quieto
    else q = ARTE.ROBOT.quieto end
    if not j.suelo and not cavando and j.vy < -5 then
        local jx = (mira > 0) and x - 1 or x + 6
        local fl = 2 + floor(tiempo * 24) % 2
        -- color(C.naranja); lg.rectangle("fill", jx, y + 5, 1, fl)   (antes)
        color(Corr.colorEstela() or C.naranja); lg.rectangle("fill", jx, y + 5, 1, fl)
        color(C.amarillo); lg.rectangle("fill", jx, y + 5, 1, 1)
    end
    lg.setColor(1, 1, 1, 1)
    -- if mira > 0 then lg.draw(ARTE.img, q, x - 2, y - 3) else lg.draw(ARTE.img, q, x + 8, y - 3, 0, -1, 1) end   (antes)
    Taller.dibRobot((q == ARTE.ROBOT.vuela) and "v" or ((q == ARTE.ROBOT.paso) and "p" or "q"), x, y, mira)   -- (idea de Maximo) con PINTURA y CARITA
    Corr.dibGorro(x, y, mira)
    -- taladro
    local p = save.punta
    local col = puntaInfo(p).col
    if p == "galactica" then col = ARCOIRIS[floor(tiempo * 10) % 6 + 1] end
    if p == "normal" then col = Taller.colorTaladro() or col end   -- (idea de Maximo) del color del taladro del TALLER
    local fr = cavando and (floor(tiempo * 24) % 2 + 1) or 1
    color(col)
    local tx, ty
    if cavando and j.dig.dir == "abajo" then
        lg.draw(ARTE.img, ARTE.TAL.abajo[fr], x + 1, y + 7); tx, ty = x + 3, y + 11
    elseif mira > 0 then
        lg.draw(ARTE.img, ARTE.TAL.lado[fr], x + 6, y + 1); tx, ty = x + 10, y + 3
    else
        lg.draw(ARTE.img, ARTE.TAL.lado[fr], x, y + 1, 0, -1, 1); tx, ty = x - 5, y + 3
    end
    if cavando and floor(tiempo * 30) % 2 == 0 then
        color(C.blanco); lg.rectangle("fill", tx, ty, 1, 1)
    end
    if p == "supernova" then color(C.blanco, 0.4 + 0.4 * sin(tiempo * 10)); lg.circle("line", tx, ty, 3) end
end

-- ARTE: la mina con texturas nuevas. Un solo lote (SpriteBatch) con: cuadros, bordes
-- entre hueco y tierra, sombras de las cuevas, cima y adornos de la superficie,
-- destellos de gemas y brillo de lava. Mientras mas hondo mas oscuro, y el robot
-- lleva una lamparita que alumbra alrededor.
function Dib.mina()
    local P = mina.p
    local lg = love.graphics
    local cam = floor(G.camY + 0.5)
    local dx = (G.temblor > 0) and rnd(-2, 2) or 0
    lg.push()
    lg.translate(dx, 0)
    color(P.hueco); lg.rectangle("fill", G.camXi or 0, 0, W, H)
    -- (antes) color(P.hueco); lg.rectangle("fill", 0, 0, W, H)
    local cy = -cam
    local piso = cy + (SUP - 1) * T
    if piso > 0 then
        lg.setColor(1, 1, 1, 1)
        -- lg.draw(ARTE.cielo[mina.pt], 0, cy)   (antes)
        -- lg.draw((mina.nodo and mina.nodo.cometa) and ARTE.cielo.cometa or ARTE.cielo[mina.pt], 0, cy)   (antes)
        local cielo = ARTE.cielo[mina.pt]
        if mina.nodo and mina.nodo.cometa then
            -- cielo = (mina.nodo.tc and mina.nodo.tc.id == "halley") and ARTE.cielo.halley or ARTE.cielo.cometa   (antes)
            cielo = (mina.nodo.tc and ARTE.cielo["cometa_" .. mina.nodo.tc.id]) or ARTE.cielo.cometa
        end
        -- lg.draw(cielo, 0, cy)   -- el COMETA tiene su cielo de espacio (y el HALLEY su aureola azul)   (antes)
        for kx = floor((G.camXi or 0) / W), floor(((G.camXi or 0) + W - 1) / W) do lg.draw(cielo, kx * W, cy) end   -- (planeta gigante ancho) el cielo se repite
        -- la nave estacionada (patas con pie)
        color(C.gris); lg.rectangle("fill", 18, piso - 5, 2, 5); lg.rectangle("fill", 40, piso - 5, 2, 5)
        color(C.oscuro); lg.rectangle("fill", 16, piso - 1, 5, 1); lg.rectangle("fill", 39, piso - 1, 5, 1)
        Dib.nave(30, piso - 23, save.nave, 3, false)
        texto("NAVE", 22, piso - 53, 1, C.amarillo)
        color(C.amarillo); lg.polygon("fill", 28, piso - 46, 34, piso - 46, 31, piso - 43)
    end
    local r1 = max(1, floor(cam / T) + 1)
    local r2 = min(mina.prof, floor((cam + H) / T) + 1)
    local pt = mina.pt
    local mapa = mina.mapa
    local QB, QH, QS = ARTE.QB, ARTE.QH, ARTE.QS
    local QD = Taller.TEX and Taller.TEX.QD   -- (texturas) calcomanias
    local qHueco = QUAD.hueco
    local jx, jy = j.x + 3, j.y + 3
    local colAct = -1
    local brillo = floor(tiempo * 8)
    local nucX, nucY
    lote:clear()
    for r = max(r1, SUP), r2 do
        local y = (r - 1) * T - cam
        local fila = mapa[r]
        local arriba = (r > SUP) and mapa[r - 1] or nil
        local abajo = mapa[r + 1]
        local hondo = (r - SUP) / 150
        if hondo > 1 then hondo = 1 end
        local base = 1 - 0.3 * hondo
        local dy = (r - 1) * T + 4 - jy
        local dy2 = dy * dy
        -- for c = 1, COLS do   (antes)
        for c = max(1, floor((G.camXi or 0) / T) + 1), min(COLS, floor((G.camXi or 0) / T) + 26) do   -- solo lo que se ve
            local ch = fila[c]
            -- local v = (c * 7 + r * 13) % 3 + 1   (antes: hacia diagonales repetidas)
            local hv = (c * 92821 + r * 68917 + (c * r) % 13 * 7919) % 997   -- (texturas) un numero fijo por lugar
            local v = hv % 3 + 1
            local x = (c - 1) * T
            local nivel = base
            if base < 0.99 and dy2 < 2304 then
                local ddx = x + 4 - jx
                local d2 = ddx * ddx + dy2
                if d2 < 2304 then nivel = base + (1 - base) * (1 - d2 / 2304) end
            end
            if ch == "." then
                local q = floor(nivel * 20)
                if q ~= colAct then colAct = q; lote:setColor(q / 20, q / 20, q / 20, 1) end
                lote:add(qHueco[pt][v], x, y)
                local m = 0
                if arriba and arriba[c] ~= "." then m = 1 end
                if fila[c % COLS + 1] ~= "." then m = m + 2 end   -- planeta redondo (antes: c == COLS or fila[c + 1])
                if not abajo or abajo[c] ~= "." then m = m + 4 end
                if fila[(c - 2) % COLS + 1] ~= "." then m = m + 8 end
                if m > 0 then lote:add(QH[m], x, y) end
            else
                local qq = QUAD[ch]
                if qq then
                    local cd = CUADRO[ch]
                    local especial = cd.mineral or ch == "n" or ch == "c"
                    if especial and nivel < 0.92 then nivel = 0.92 end
                    local q = floor(nivel * 20)
                    if q ~= colAct then colAct = q; lote:setColor(q / 20, q / 20, q / 20, 1) end
                    lote:add(qq[pt][v], x, y)
                    if QD and (ch == "t" or ch == "r") and r > SUP then local dk = floor(hv / 3) % 31; if dk < 4 then lote:add(QD[dk + 1], x, y) end end   -- (texturas)
                    local m = 0
                    if arriba and arriba[c] == "." then m = 1 end
                    if fila[c % COLS + 1] == "." then m = m + 2 end
                    if abajo and abajo[c] == "." then m = m + 4 end
                    if fila[(c - 2) % COLS + 1] == "." then m = m + 8 end
                    if m > 0 then lote:add(QB[m], x, y) end
                    if r == SUP then
                        lote:add(QUAD.cima[pt][v], x, y)
                        if (c * 7 + pt * 3) % 5 == 0 and c > 7 then lote:add(QUAD.deco[pt][(c + pt) % 3 + 1], x, y - T) end
                    end
                    if ch == "~" then
                        lote:setColor(1, 1, 1, 0.15 + 0.12 * sin(tiempo * 4 + c + r)); colAct = -1
                        lote:add(ARTE.QL, x, y)
                    elseif ch == "g" then   -- (idea de Maximo) la ROCA CON GAS late verde para que se distinga
                        lote:setColor(0.6, 1, 0.3, 0.1 + 0.1 * sin(tiempo * 5 + c * 2 + r)); colAct = -1
                        lote:add(ARTE.QL, x, y)
                    elseif cd.mineral then
                        local fase = (c * 37 + r * 91) % 24
                        if (brillo + fase) % ((cd.mineral >= 5) and 12 or 24) == 0 then
                            lote:setColor(1, 1, 1, 1); colAct = -1
                            lote:add(QS[v], x, y)
                        end
                    elseif ch == "n" then nucX, nucY = x, y end
                end
            end
        end
    end
    lg.setColor(1, 1, 1, 1)
    lg.draw(lote, 0, 0)
    -- el nucleo brilla con todos los colores
    if nucX then
        -- color(ARCOIRIS[floor(tiempo * 6) % 6 + 1], 0.3)   (antes: siempre arcoiris)
        -- (idea de Maximo) el nucleo de un planeta CORRUPTO es MORADO y el de uno MUY CORRUPTO es ROJO
        local lvN = mina.corr or 0
        local colN = (lvN == 2) and C.rojo or ((lvN == 1) and C.morado or ARCOIRIS[floor(tiempo * 6) % 6 + 1])
        if lvN > 0 then
            color(colN, 0.55 + 0.15 * sin(tiempo * 6))
            lg.rectangle("fill", nucX, nucY, 8, 8)
        end
        color(colN, (lvN > 0) and 0.45 or 0.3)
        lg.circle("fill", nucX + 4, nucY + 4, 10 + sin(tiempo * 3) * 2)
        lg.setColor(1, 1, 1, 0.22 + 0.12 * sin(tiempo * 5))
        lg.circle("fill", nucX + 4, nucY + 4, 6)
    end
    -- grietas del cuadro que se esta cavando
    if j.dig then
        local d = j.dig
        local p = min(1, d.t / d.dur)
        local etapa = (p > 0.7) and 3 or ((p > 0.45) and 2 or ((p > 0.2) and 1 or 0))
        if etapa > 0 then
            lg.setColor(1, 1, 1, 1)
            lg.draw(ATLAS, ARTE.QG[etapa], (d.c - 1) * T, (d.r - 1) * T - cam)
        end
    end
    -- enemigos
    local img = ARTE.img
    for _, b in ipairs(mina.bichos) do
        local y = floor(b.y - cam)
        local x = floor(b.x)
        if y > -10 and y < H + 10 then
            if b.tipo == "dron" then
                lg.setColor(1, 1, 1, 1); lg.draw(img, ARTE.DRON[floor(b.fase * 2) % 2 + 1], x - 1, y - 2)
            elseif b.tipo == "lava" then
                if b.vy ~= 0 or b.y < b.y0 then
                    lg.setColor(1, 1, 1, 1); lg.draw(img, ARTE.LAVA[floor(tiempo * 8) % 2 + 1], x - 1, y - 1)
                else
                    color(C.naranja, 0.25 + 0.2 * sin(b.fase)); lg.rectangle("fill", x + 1, y + 1, 5, 4)
                    color(C.amarillo, 0.5 + 0.5 * sin(b.fase)); lg.rectangle("fill", x + 2, y + 2, 1, 1); lg.rectangle("fill", x + 4, y + 2, 1, 1)
                end
            elseif b.tipo == "fantasma" then
                lg.setColor(1, 1, 1, 0.55 + 0.25 * sin(b.fase * 0.5))
                lg.draw(img, ARTE.FANT[floor(b.fase) % 2 + 1], x - 1, y - 1)
            elseif b.tipo == "baba" then
                lg.setColor(1, 1, 1, 1); lg.draw(img, b.suelo and ARTE.BABA[1] or ARTE.BABA[2], x - 1, y - 3)
            else
                local ci = (B(mina.pt) == 3) and 1 or ((B(mina.pt) == 4) and 2 or 3)
                local q = ARTE.BICHO[ci][floor(b.fase) % 2 + 1]
                local by = y + floor(sin(b.fase) + 0.5)
                lg.setColor(1, 1, 1, 1)
                if b.vx > 0 then lg.draw(img, q, x - 1, by - 1) else lg.draw(img, q, x + 7, by - 1, 0, -1, 1) end
            end
            if b.congelado then
                color(C.cian, 0.5); lg.rectangle("fill", x - 1, y - 1, b.w + 2, b.h + 2)
                color(C.blanco, 0.8); lg.rectangle("line", x - 0.5, y - 0.5, b.w + 1, b.h + 1)
                color(C.blanco, 0.9); lg.rectangle("fill", x, y, 2, 1)
            end
        end
    end
    -- dinamita con mecha que se acorta y chispa
    for _, d in ipairs(G.dinamitas) do
        local dy0 = d.y - cam
        color(C.rojo); lg.rectangle("fill", d.x - 2, dy0 - 4, 4, 5)
        color(ARTE.ROJO_OSC); lg.rectangle("fill", d.x + 1, dy0 - 4, 1, 5)
        color(C.blanco, 0.5); lg.rectangle("fill", d.x - 2, dy0 - 4, 1, 5)
        color(C.amarillo); lg.rectangle("fill", d.x - 2, dy0 - 2, 4, 1)
        local mecha = max(1, floor(d.t * 2) + 1)
        color(C.gris); lg.rectangle("fill", d.x, dy0 - 4 - mecha, 1, mecha)
        color((floor(tiempo * 20) % 2 == 0) and C.amarillo or C.blanco)
        lg.rectangle("fill", d.x - 1 + floor(tiempo * 20) % 2, dy0 - 5 - mecha, 2, 1)
    end
    -- robot
    if not G.rescate or G.rescate.t < 1.2 then
        local ry = j.y - cam
        if G.rescate then ry = ry - G.rescate.t * G.rescate.t * 40 end
        Dib.robot(j.x, ry, j.mira, j.helice, j.inv > 0 and not G.rescate)
        if G.rescate then
            local rx = floor(j.x)
            ry = floor(ry)
            color(C.oscuro); lg.rectangle("fill", rx - 3, ry - 10, 12, 5)
            color(ARTE.GRIS_DRON); lg.rectangle("fill", rx - 2, ry - 9, 10, 3)
            color(C.blanco, 0.6); lg.rectangle("fill", rx - 2, ry - 9, 10, 1)
            local hel = floor(tiempo * 30) % 2
            color(C.gris); lg.rectangle("fill", rx - 4 + hel * 2, ry - 11, 5, 1); lg.rectangle("fill", rx + 5 - hel * 2, ry - 11, 5, 1)
            color((floor(tiempo * 8) % 2 == 0) and C.rojo or ARTE.ROJO_OSC); lg.rectangle("fill", rx + 2, ry - 10, 2, 1)
            color(C.blanco); lg.rectangle("fill", rx + 3, ry - 6, 1, 5)
        end
    end
    -- particulas (las nuevas mas grandes) y numeritos
    for _, p in ipairs(parts) do
        color(p.col, min(1, p.vida * 3))
        local s = (p.vida > 0.45) and 2 or 1
        lg.rectangle("fill", floor(p.x), floor(p.y - cam), s, s)
    end
    for _, f in ipairs(flotantes) do texto(f.txt, f.x, f.y - cam, 1, f.col, min(1, f.t * 2)) end
    lg.pop()
    -- (idea de Maximo) en el HALLEY todo irradia azul: brillo azul en las orillas que late despacito
    -- if mina.nodo and mina.nodo.tc and mina.nodo.tc.id == "halley" then   (antes: solo el HALLEY)
    if mina.nodo and mina.nodo.tc then
        local ac = mina.nodo.tc.col
        local fz = (mina.nodo.tc.id == "halley") and 1 or 0.55
        local pulso = (0.75 + 0.25 * sin(tiempo * 2)) * fz
        for k = 0, 9 do
            local a = 0.07 * (1 - k / 10) * pulso
            lg.setColor(ac[1], ac[2], ac[3], a)   -- (antes azul fijo 0.25, 0.6, 1)
            lg.rectangle("fill", k, 0, 1, H); lg.rectangle("fill", W - 1 - k, 0, 1, H)
            lg.rectangle("fill", 0, k, W, 1); lg.rectangle("fill", 0, H - 1 - k, W, 1)
        end
        for k = 1, 3 do   -- chispitas azules que suben
            local x = (k * 67 + floor(tiempo * 23) * 13) % W
            local y = H - ((tiempo * 30 + k * 60) % H)
            lg.setColor(min(1, ac[1] + 0.35), min(1, ac[2] + 0.35), min(1, ac[3] + 0.35), 0.7 * fz); lg.rectangle("fill", x, floor(y), 1, 1)
        end
    end
end

function Dib.avisos(y)
    if G.aviso then
        local a = G.aviso
        local alto = #a.lineas * 7 + 3
        color(C.negro, 0.6); love.graphics.rectangle("fill", 4, y - 2, W - 8, alto)
        for k, l in ipairs(a.lineas) do textoCentro(l, y + (k - 1) * 7, 1, a.col, min(1, a.t * 2)) end
    end
end

function Dib.hudMina()
    color(C.negro, 0.65); love.graphics.rectangle("fill", 0, 0, W, 11)
    love.graphics.setColor(1, 1, 1, 0.12); love.graphics.rectangle("fill", 0, 11, W, 1)   -- ARTE: linea de luz
    texto("$" .. save.dinero, 2, 3, 1, C.amarillo)
    texto("GAS", 48, 3, 1, C.naranja)
    local tq = valorDe("tanque")
    barra(61, 3, 26, 5, j.gas / tq, (j.gas < tq * 0.25 and floor(tiempo * 4) % 2 == 0) and C.rojo or C.naranja)
    texto("VIDA", 92, 3, 1, C.verde)
    barra(109, 3, 24, 5, j.vida / valorDe("blindaje"), C.verde)
    local ct, cmax = cargaTotal(), valorDe("bodega")
    texto(ct .. "/" .. cmax, 138, 3, 1, (ct >= cmax) and C.rojo or C.cian)
    local m = metros()
    texto(m .. "M", W - 2 - textoAncho(m .. "M"), 3, 1, C.blanco)
    -- objetos abajo
    local s = "B:" .. save.dinamita .. " X:" .. save.teleporte .. " L1:" .. save.botiquin .. " R1:" .. save.bidon
    color(C.negro, 0.5); love.graphics.rectangle("fill", 0, H - 8, textoAncho(s) + 4, 8)
    texto(s, 2, H - 6, 1, C.gris)
    -- la meta: el NUCLEO hasta abajo
    local fondo, colF
    if save.nucleos[mina.nodo.i] then fondo, colF = "NUCLEO OK", C.verde
    else fondo, colF = "NUCLEO " .. max(0, Mina.filaNucleo() - SUP - m) .. "M", ARCOIRIS[floor(tiempo * 4) % 6 + 1] end
    local wf = textoAncho(fondo)
    color(C.negro, 0.5); love.graphics.rectangle("fill", W - wf - 13, H - 8, wf + 13, 8)
    texto(fondo, W - 2 - wf, H - 6, 1, colF)
    if not save.nucleos[mina.nodo.i] then
        color(colF); love.graphics.polygon("fill", W - wf - 11, H - 6, W - wf - 5, H - 6, W - wf - 8, H - 2)
    end
    local pm = min(100, floor(mina.sacados / mina.minTotal * 100))
    local meta = floor(Mina.META * 100)
    local sm = save.minados[mina.nodo.i] and "MINADO OK" or ("MINADO " .. min(pm, 99) .. "/" .. meta .. "%")
    local wm = textoAncho(sm)
    local xm = floor((textoAncho(s) + 4 + (W - wf - 13)) / 2 - wm / 2)
    color(C.negro, 0.5); love.graphics.rectangle("fill", xm - 2, H - 8, wm + 4, 8)
    texto(sm, xm, H - 6, 1, save.minados[mina.nodo.i] and C.verde or C.cian)
    if G.flash > 0 then color(C.blanco, G.flash); love.graphics.rectangle("fill", 0, 0, W, H) end
    Dib.avisos(15)
    if G.rescate then
        color(C.negro, min(0.6, G.rescate.t * 0.5)); love.graphics.rectangle("fill", 0, 0, W, H)
        textoCentro(G.rescate.porque, 80, 1, C.rojo)
        textoCentro("LLEGA UN DRON DE RESCATE...", 94, 1, C.blanco)
    end
end

function Dib.naveMenu()
    local v = G.venta
    color(C.negro, 0.5); love.graphics.rectangle("fill", 0, 0, W, H)
    panel(14, 24, 172, 150, C.amarillo)
    -- textoCentro("DENTRO DE TU NAVE", 30, 1, C.amarillo)   (antes)
    textoCentro((j.enPuesto and metros() > 0) and "PUESTO DE AVANZADA" or "DENTRO DE TU NAVE", 30, 1, C.amarillo)
    local y = 42
    if #v.lista == 0 then
        textoCentro("NO TRAJISTE MINERALES", y, 1, C.gris); y = y + 10
    else
        for k, it in ipairs(v.lista) do
            if k <= 6 then
                texto(it.n .. " " .. it.nombre, 22, y, 1, it.col)
                local s = "$" .. it.val
                texto(s, 178 - textoAncho(s), y, 1, C.blanco)
                y = y + 8
            end
        end
        if #v.lista > 6 then texto("Y MAS...", 22, y, 1, C.gris); y = y + 8 end
        textoCentro("VENDISTE: $" .. v.total, y + 2, 1, C.amarillo); y = y + 12
    end
    if v.regalo then textoCentro("GASOLINA LLENA. TE REGALAMOS LO QUE FALTO", y, 1, C.verde)
    elseif v.gas > 0 then textoCentro("GASOLINA LLENA: -$" .. v.gas, y, 1, C.verde)
    else textoCentro("GASOLINA LLENA", y, 1, C.verde) end
    textoCentro("ROBOT REPARADO GRATIS", y + 8, 1, C.verde)
    -- local ops = {"SEGUIR MINANDO", "TIENDA: MEJORAS Y PUNTAS", "DESPEGAR AL MAPA"}   (antes)
    local ops = {"SEGUIR MINANDO", "TIENDA: MEJORAS Y PUNTAS", "TALLER: FABRICA TALADROS", "DESPEGAR AL MAPA"}
    for k, o in ipairs(ops) do
        local yy = 128 + (k - 1) * 11
        if G.menu.nave == k then color(C.amarillo, 0.25); love.graphics.rectangle("fill", 18, yy - 2, 164, 9); texto(">", 20, yy, 1, C.amarillo) end
        textoCentro(o, yy, 1, (G.menu.nave == k) and C.amarillo or C.blanco)
    end
    botones({{"A", "ELEGIR"}, {"B", "SEGUIR"}}, 186)
end

function Dib.mapa()
    color(C.fondo); love.graphics.rectangle("fill", 0, 0, W, H)
    ARTE.fondoEspacio(ARTE.TINTE_MAPA, false)   -- ARTE: nebulosas y polvo de estrellas
    Dib.estrellas(false)
    --[==[ antes: nebulosa de fondo
    color(C.morado, 0.08); love.graphics.circle("fill", 60, 80, 50)
    color(C.azul, 0.08); love.graphics.circle("fill", 150, 120, 45)
    ]==]
    local nodos = G.nodos
    local a, s = nodos[save.nodo], nodos[G.sel]
    -- linea de viaje
    if a and s and a ~= s then
        local dist = sqrt((a.x - s.x) ^ 2 + (a.y - s.y) ^ 2)
        local n = floor(dist / 5)
        for k = 0, n do
            if (k + floor(tiempo * 6)) % 2 == 0 then
                local p = k / max(1, n)
                color(C.amarillo, 0.7); love.graphics.rectangle("fill", floor(a.x + (s.x - a.x) * p), floor(a.y + (s.y - a.y) * p), 1, 1)
            end
        end
    end
    for i, n in ipairs(nodos) do
        --[==[ antes:
        if n.tipo == "estacion" then
            color(C.gris); love.graphics.rectangle("fill", n.x - 2, n.y - 6, 4, 12)
            color(C.azul); love.graphics.rectangle("fill", n.x - 9, n.y - 2, 6, 4); love.graphics.rectangle("fill", n.x + 3, n.y - 2, 6, 4)
            color(C.blanco); love.graphics.rectangle("fill", n.x - 1, n.y - 1, 2, 2)
            color(C.amarillo, 0.5 + 0.5 * sin(tiempo * 4)); love.graphics.rectangle("fill", n.x - 1, n.y - 8, 2, 2)
            texto("$", n.x - 1, n.y + 8, 1, C.amarillo)
        elseif n.tipo == "portal" then
            local col = n.jefe and C.rojo or C.cian
            for k = 0, 2 do
                color(col, 0.4 + k * 0.2)
                love.graphics.circle("line", n.x, n.y, 8 - k * 2 + sin(tiempo * 3 + k) * 1)
            end
            color(C.blanco); love.graphics.rectangle("fill", n.x - 1, n.y - 1, 2, 2)
            if n.jefe then texto("JEFE", n.x - 7, n.y + 11, 1, C.rojo) end
        else
            Dib.planeta(n.x, n.y, n.radio, n.pt)
            if save.visitados[i] then color(C.verde); love.graphics.rectangle("fill", n.x + n.radio, n.y - n.radio - 1, 2, 2) end
        end
        if i == G.sel then
            local r = ((n.radio or 8) + 4) + floor(sin(tiempo * 6) + 0.5)
            color(C.amarillo)
            for _, sx in ipairs({-1, 1}) do for _, sy in ipairs({-1, 1}) do
                love.graphics.rectangle("fill", n.x + sx * r - ((sx > 0) and 2 or 0), n.y + sy * r, 3, 1)
                love.graphics.rectangle("fill", n.x + sx * r, n.y + sy * r - ((sy > 0) and 2 or 0), 1, 3)
            end end
        end
        ]==]
        -- ARTE: estacion con sprite, portal que gira, planetas dibujados y palomita de visitado
        local lg = love.graphics
        if n.tipo == "agujero" then Corr.dibAgujero(n)
        elseif n.tipo == "estacion" then
            lg.setColor(1, 1, 1, 1); lg.draw(ARTE.img, ARTE.ESTACION, n.x - 10, n.y - 6)
            color(C.amarillo, 0.5 + 0.5 * sin(tiempo * 4)); lg.rectangle("fill", n.x - 1, n.y - 7, 2, 2)
            texto("$", n.x - 1, n.y + 8, 1, C.amarillo)
        elseif n.tipo == "portal" then
            local col = n.jefe and C.rojo or C.cian
            color(col, 0.12); lg.circle("fill", n.x, n.y, 9)
            for k = 0, 2 do
                color(col, 0.4 + k * 0.2)
                lg.circle("line", n.x, n.y, 8 - k * 2 + sin(tiempo * 3 + k) * 1)
            end
            for k = 0, 3 do
                local an = tiempo * 2.5 + k * 1.5708
                color(C.blanco, 0.8); lg.rectangle("fill", floor(n.x + cos(an) * 6), floor(n.y + sin(an) * 6), 1, 1)
            end
            color(C.blanco); lg.rectangle("fill", n.x - 1, n.y - 1, 2, 2)
            if n.jefe then texto("JEFE", n.x - 7, n.y + 11, 1, C.rojo) end
        else
            if i == G.sel then color(PLANETAS[n.pt].borde, 0.12 + 0.06 * sin(tiempo * 4)); lg.circle("fill", n.x, n.y, n.radio + 4) end
            if n.cometa then   -- (idea de Maximo) la cola del COMETA: chispas que se van quedando atras
                for k = 1, 14 do
                    local p = ((k / 14) + tiempo * 0.6) % 1
                    local cx = n.x + 4 + p * 26 + sin(k * 1.7 + tiempo * 3) * 1.5
                    local cy = n.y - 3 - p * 12 + cos(k * 2.3) * p * 4
                    local ccol = n.tc and n.tc.col or C.cian
                    color((k % 3 == 0) and C.blanco or ccol, 0.9 * (1 - p)); lg.rectangle("fill", floor(cx), floor(cy), 1, 1)
                end
                color(n.tc and n.tc.col or C.cian, 0.25 + 0.1 * sin(tiempo * 5)); lg.circle("fill", n.x, n.y, n.radio + 2)
            end
            Dib.planeta(n.x, n.y, n.radio, n.pt)
            if save.visitados[i] then
                local vx, vy = n.x + n.radio - 1, n.y - n.radio - 3
                color(C.negro, 0.7); lg.rectangle("fill", vx - 1, vy - 1, 7, 6)
                color(C.verde)
                lg.rectangle("fill", vx, vy + 2, 1, 1); lg.rectangle("fill", vx + 1, vy + 3, 1, 1)
                lg.rectangle("fill", vx + 2, vy + 2, 1, 1); lg.rectangle("fill", vx + 3, vy + 1, 1, 1); lg.rectangle("fill", vx + 4, vy, 1, 1)
            end
        end
        if i == G.sel then
            local r = ((n.radio or 8) + 4) + floor(sin(tiempo * 6) + 0.5)
            color(C.amarillo)
            for sx = -1, 1, 2 do for sy = -1, 1, 2 do
                lg.rectangle("fill", n.x + sx * r - ((sx > 0) and 2 or 0), n.y + sy * r, 3, 1)
                lg.rectangle("fill", n.x + sx * r, n.y + sy * r - ((sy > 0) and 2 or 0), 1, 3)
            end end
        end
    end
    -- tu nave
    if a then Dib.nave(a.x, a.y - (a.radio or 8) - 9 + sin(tiempo * 3), save.nave, 1, true) end
    -- arriba
    color(C.negro, 0.65); love.graphics.rectangle("fill", 0, 0, W, 11)
    love.graphics.setColor(1, 1, 1, 0.12); love.graphics.rectangle("fill", 0, 11, W, 1)   -- ARTE: linea de luz
    -- texto("SECTOR " .. save.sector, 2, 3, 1, C.cian)   (antes)
    -- texto(((save.galaxia or 1) > 1 and ("G" .. save.galaxia .. " ") or "") .. "SECTOR " .. save.sector, 2, 3, 1, C.cian)   (antes)
    texto(Taller.V4.cat("mapaSec", ((save.galaxia or 1) > 1) and Taller.V4.cat("mapaG", "G", save.galaxia, " ") or "", "SECTOR ", save.sector), 2, 3, 1, C.cian)   -- (4.0)
    -- texto("MEJOR " .. save.record, 52, 3, 1, C.gris)   (antes; ahora ahi dice cuando llega el COMETA)
    local estaC, faltaC, _, tcC = Mapa.estadoCometa()
    -- if estaC then texto("COMETA!", 52, 3, 1, (floor(tiempo * 3) % 2 == 0) and C.cian or C.blanco)   (antes)
    if estaC then texto((tcC and tcC.id == "halley") and "HALLEY!" or "COMETA!", 52, 3, 1, (floor(tiempo * 3) % 2 == 0) and (tcC and tcC.col or C.cian) or C.blanco)
    -- else texto("COMETA " .. ((faltaC >= 3600) and (floor(faltaC / 3600) .. "H") or (max(1, floor(faltaC / 60)) .. "M")), 46, 3, 1, C.gris) end   (antes)
    else texto((faltaC >= 3600) and Taller.V4.cat("mapaCH", "COMETA ", floor(faltaC / 3600), "H") or Taller.V4.cat("mapaCM", "COMETA ", max(1, floor(faltaC / 60)), "M"), 46, 3, 1, C.gris) end   -- (4.0)
    Dib.llave(102, 4)
    -- texto(save.llaves, 113, 3, 1, C.amarillo)   (antes)
    texto(Taller.V4.cat("llaves", save.llaves), 113, 3, 1, C.amarillo)   -- (4.0)
    -- local d = "$" .. save.dinero   (antes)
    local d = Taller.V4.cat("dinero", "$", save.dinero)   -- (4.0)
    texto(d, W - 2 - textoAncho(d), 3, 1, C.amarillo)
    -- abajo: datos del lugar elegido
    panel(2, 156, 196, 42, C.oscuro)
    if s then
        if s.tipo == "planeta" then
            local P = PLANETAS[s.pt]
            -- if s.cometa then P = Mapa.COMETA end   (antes: un solo tipo)
            if s.cometa then P = s.tc and s.tc.P or Mapa.COMETA end
            texto(s.nombre, 7, 160, 1, s.cometa and (s.tc and s.tc.col or C.cian) or C.blanco)
            -- texto("PLANETA " .. P.nombre, 7 + textoAncho(s.nombre) + 6, 160, 1, P.borde)   (antes)
            if s.cometa then
                local _, falta = Mapa.estadoCometa()
                texto("SE VA EN " .. Mapa.tiempoTxt(falta), 7 + textoAncho(s.nombre) + 6, 160, 1, C.amarillo)
            else
                texto("PLANETA " .. P.nombre, 7 + textoAncho(s.nombre) + 6, 160, 1, P.borde)
            end
            texto(P.txt, 7, 168, 1, C.gris)
            local si = G.sel
            if save.nucleos[si] then texto("NUCLEO OK", 156, 168, 1, C.verde)
            else
                local nl = Mina.llavesNucleo(s)
                Dib.llave(170, 169)
                texto(Taller.V4.cat("mapaNl", "x", nl), 181, 168, 1, C.amarillo)   -- (4.0) (antes: "x" .. nl)
            end
            texto("RIQUEZA", 7, 176, 1, C.gris)
            for k = 1, 3 do
                color((k <= s.riqueza) and C.rosa or C.oscuro)
                love.graphics.polygon("fill", 40 + k * 7, 176, 43 + k * 7, 178, 40 + k * 7, 181, 37 + k * 7, 178)
            end
            texto("MUCHO " .. MIN[P.fav].nombre, 72, 176, 1, MIN[P.fav].col)
        elseif s.tipo == "agujero" then Corr.panelAgujero(s)
        elseif s.tipo == "estacion" then
            texto("ESTACION ESPACIAL", 7, 160, 1, C.amarillo)
            texto("TIENDA: MEJORAS, PUNTAS, ARMAS, NAVES", 7, 168, 1, C.gris)
            texto("Y OBJETOS", 7, 176, 1, C.gris)
        else
            texto(s.nombre, 7, 160, 1, s.jefe and C.rojo or C.cian)
            texto(s.jefe and "VENCE AL JEFE PARA PASAR" or "LLEVA AL SECTOR " .. (save.sector + 1), 7, 168, 1, C.gris)
            texto("TODO SERA MAS RICO Y MAS DIFICIL", 7, 176, 1, C.gris)
        end
        local accionTxt
        if G.sel == save.nodo then
            accionTxt = (s.tipo == "planeta") and "ATERRIZAR" or ((s.tipo == "estacion") and "ENTRAR" or "CRUZAR")
        else accionTxt = "VIAJAR" end
        botones({{"A", accionTxt}, {"B", "MENU"}, {"START", "PAUSA"}}, 187)
    end
    Dib.avisos(15)
end

--[==[ antes:
function Dib.enemigo(e)
    local x, y = floor(e.x), floor(e.y)
    local blanco = e.golpe > 0
    if e.tipo == "zumbador" or e.tipo == "mini" then
        color(blanco and C.blanco or ((e.tipo == "mini") and C.gris or C.rojo))
        love.graphics.polygon("fill", x - 5, y - 3, x + 5, y - 3, x, y + 5)
        color(C.amarillo); love.graphics.rectangle("fill", x - 1, y - 2, 2, 2)
    elseif e.tipo == "zigzag" then
        color(blanco and C.blanco or C.morado)
        love.graphics.polygon("fill", x, y - 5, x + 5, y, x, y + 5, x - 5, y)
        color(C.rosa); love.graphics.rectangle("fill", x - 1, y - 1, 2, 2)
    elseif e.tipo == "tirador" then
        color(blanco and C.blanco or C.verde); love.graphics.ellipse("fill", x, y + 1, 7, 3)
        color(C.cian, 0.8); love.graphics.circle("fill", x, y - 1, 3)
        color(C.amarillo); love.graphics.rectangle("fill", x - 5, y + 1, 1, 1); love.graphics.rectangle("fill", x + 4, y + 1, 1, 1)
    elseif e.tipo == "roca" or e.tipo == "roquita" then
        color(blanco and C.blanco or {0.5, 0.42, 0.36}); love.graphics.circle("fill", x, y, e.r)
        color({0.35, 0.3, 0.26}); love.graphics.circle("fill", x - e.r * 0.3, y - e.r * 0.2, e.r * 0.3)
        love.graphics.circle("fill", x + e.r * 0.35, y + e.r * 0.3, e.r * 0.2)
    elseif e.tipo == "kamikaze" then
        color(blanco and C.blanco or C.naranja)
        love.graphics.polygon("fill", x, y + 6, x - 4, y - 4, x, y - 1, x + 4, y - 4)
        color(C.rojo); love.graphics.rectangle("fill", x - 1, y, 2, 2)
    elseif e.tipo == "satelite" then
        color(blanco and C.blanco or C.gris); love.graphics.rectangle("fill", x - 2, y - 2, 5, 5)
        color(C.azul); love.graphics.rectangle("fill", x - 7, y - 1, 4, 3); love.graphics.rectangle("fill", x + 4, y - 1, 4, 3)
        color(C.rojo, 0.5 + 0.5 * sin(tiempo * 8)); love.graphics.rectangle("fill", x, y - 4, 1, 2)
    elseif e.tipo == "copo" then
        color(blanco and C.blanco or C.cian)
        love.graphics.rectangle("fill", x - 5, y, 11, 1); love.graphics.rectangle("fill", x, y - 5, 1, 11)
        for k = -3, 3, 6 do love.graphics.rectangle("fill", x + k, y + k, 1, 1); love.graphics.rectangle("fill", x + k, y - k, 1, 1) end
        color(C.blanco); love.graphics.rectangle("fill", x - 1, y - 1, 3, 3)
    elseif e.tipo == "llamarada" then
        color(blanco and C.blanco or C.rojo); love.graphics.circle("fill", x, y, 4)
        color(C.naranja); love.graphics.circle("fill", x, y, 3)
        color(C.amarillo); love.graphics.rectangle("fill", x - 1, y - 1, 2, 2)
    elseif e.tipo == "pirata" then
        color(blanco and C.blanco or {0.35, 0.3, 0.3}); love.graphics.polygon("fill", x - 7, y, x + 7, y, x + 4, y + 4, x - 4, y + 4)
        color(C.negro); love.graphics.rectangle("fill", x - 3, y - 3, 7, 3)
        color(C.blanco); love.graphics.rectangle("fill", x - 1, y - 2, 1, 1); love.graphics.rectangle("fill", x + 1, y - 2, 1, 1)
        color(C.rojo); love.graphics.rectangle("fill", x - 7, y - 1, 14, 1)
    elseif e.tipo == "medusa" or e.tipo == "medusita" then
        local s = (e.tipo == "medusa") and 1 or 0.5
        color(blanco and C.blanco or C.rosa, 0.85); love.graphics.arc("fill", x, y, 6 * s, math.pi, 2 * math.pi)
        love.graphics.rectangle("fill", x - 6 * s, y, 12 * s, 1)
        for k = -2, 2, 2 do love.graphics.rectangle("fill", x + k * 2 * s, y + 1, 1, (3 + sin(tiempo * 6 + k) * 1.5) * s + 1) end
        color(C.blanco); love.graphics.rectangle("fill", x - 2 * s, y - 3 * s, 1, 1)
    elseif e.tipo == "escupidor" then
        color(blanco and C.blanco or {0.45, 0.9, 0.3}); love.graphics.circle("fill", x, y, 6)
        color({0.25, 0.55, 0.15}); love.graphics.circle("fill", x, y + 2, 3)
        color(C.negro); love.graphics.rectangle("fill", x - 1, y + 1, 3, 2)
        color(C.amarillo); love.graphics.rectangle("fill", x - 4, y - 3, 2, 2); love.graphics.rectangle("fill", x + 2, y - 3, 2, 2)
        color({0.45, 0.9, 0.3}); love.graphics.rectangle("fill", x - 4, y - 8, 1, 3); love.graphics.rectangle("fill", x + 3, y - 8, 1, 3)
    elseif e.tipo == "rebote" then
        local g = floor(tiempo * 8) % 2
        color(blanco and C.blanco or C.morado); love.graphics.rectangle("fill", x - 4, y - 4, 9, 9)
        color(C.verde); love.graphics.rectangle("fill", x - 2 + g, y - 2, 2, 2); love.graphics.rectangle("fill", x + 1 + g, y - 2, 2, 2)
        color(C.morado, 0.6); love.graphics.rectangle("fill", x - 5, y + 5, 2, 1); love.graphics.rectangle("fill", x + 4, y + 5, 2, 1)
    end
end

function Dib.jefe(b)
    local x, y = floor(b.x), floor(b.y)
    local J = JEFES[b.tipo]
    local col = (b.golpe > 0 and floor(tiempo * 15) % 2 == 0) and C.blanco or J.col
    if b.tipo == 1 then
        color(col); love.graphics.circle("fill", x, y, 18)
        color({0.4, 0.33, 0.27}); love.graphics.circle("fill", x - 7, y - 5, 5); love.graphics.circle("fill", x + 8, y + 6, 4); love.graphics.circle("fill", x + 6, y - 9, 3)
        color(C.rojo, 0.7 + 0.3 * sin(tiempo * 6)); love.graphics.rectangle("fill", x - 6, y + 1, 4, 3); love.graphics.rectangle("fill", x + 2, y + 1, 4, 3)
    elseif b.tipo == 2 then
        color(col); love.graphics.circle("fill", x, y - 4, 14)
        for k = -3, 3 do
            local tx = x + k * 5
            local onda = sin(tiempo * 4 + k) * 3
            love.graphics.rectangle("fill", tx - 1, y + 6, 3, 10 + onda)
        end
        color(C.blanco); love.graphics.circle("fill", x - 5, y - 6, 3); love.graphics.circle("fill", x + 5, y - 6, 3)
        color(C.negro); love.graphics.rectangle("fill", x - 5, y - 6, 2, 2); love.graphics.rectangle("fill", x + 5, y - 6, 2, 2)
    elseif b.tipo == 3 then
        color(col); love.graphics.polygon("fill", x - 26, y - 4, x + 26, y - 4, x + 18, y + 8, x - 18, y + 8)
        color({0.35, 0.4, 0.5}); love.graphics.rectangle("fill", x - 10, y - 12, 20, 9)
        color(C.cian); love.graphics.rectangle("fill", x - 6, y - 10, 12, 3)
        color(C.rojo, 0.6 + 0.4 * sin(tiempo * 8)); love.graphics.rectangle("fill", x - 15, y + 6, 3, 3); love.graphics.rectangle("fill", x + 12, y + 6, 3, 3)
    else
        color(col, 0.9); love.graphics.polygon("fill", x, y - 18, x + 16, y, x, y + 18, x - 16, y)
        color(C.blanco); love.graphics.circle("fill", x, y, 8)
        local mx, my = nave.x - x, nave.y - y
        local d = max(1, sqrt(mx * mx + my * my))
        color(C.morado); love.graphics.circle("fill", x + mx / d * 3, y + my / d * 3, 4)
        color(C.negro); love.graphics.circle("fill", x + mx / d * 4, y + my / d * 4, 2)
    end
end
]==]

-- ARTE: enemigos del viaje con sprites (contorno, luz, animacion y silueta blanca al pegarles)
function Dib.enemigo(e)
    local tipo = e.tipo
    if tipo == "roca" and e.r and e.r < 6 then tipo = "roquita" end
    local A = ARTE.ENE[tipo]
    if not A then return end
    local fr = 1
    if A.vel then fr = floor(tiempo * A.vel + e.x * 0.05) % #A.f + 1 end
    love.graphics.setColor(1, 1, 1, A.a or 1)
    love.graphics.draw(ARTE.img, (e.golpe > 0) and A.fb[fr] or A.f[fr], floor(e.x) - A.ox, floor(e.y) - A.oy)
end

-- ARTE: jefes con sprite; encima lo que se mueve (ojos, tentaculos, luces)
function Dib.jefe(b)
    local lg = love.graphics
    local x, y = floor(b.x), floor(b.y)
    local J = JEFES[b.tipo]
    local A = ARTE.JEFE[b.tipo]
    local blanco = b.golpe > 0 and floor(tiempo * 15) % 2 == 0
    local col = blanco and C.blanco or J.col
    local mx, my = nave.x - x, nave.y - y
    local d = max(1, sqrt(mx * mx + my * my))
    mx, my = mx / d, my / d
    if b.tipo == 2 then
        for k = -3, 3 do
            local tx = x + k * 5
            local largo = 10 + sin(tiempo * 4 + k) * 3
            color(col); lg.rectangle("fill", tx - 1, y + 6, 3, largo)
            color(ARTE.OSC, 0.5); lg.rectangle("fill", tx + 1, y + 6, 1, largo)
            color(C.blanco, 0.6); lg.rectangle("fill", tx - 1, y + 9, 1, 1); lg.rectangle("fill", tx - 1, y + 12, 1, 1)
            color(col); lg.rectangle("fill", tx - 1 + floor(sin(tiempo * 4 + k) + 0.5), y + 5 + largo, 2, 2)
        end
    end
    lg.setColor(1, 1, 1, 1)
    lg.draw(ARTE.img, blanco and A.qb or A.q, x - A.ox, y - A.oy)
    if b.tipo == 1 then
        color(C.rojo, 0.7 + 0.3 * sin(tiempo * 6)); lg.rectangle("fill", x - 6, y + 1, 4, 3); lg.rectangle("fill", x + 2, y + 1, 4, 3)
        color(C.amarillo); lg.rectangle("fill", x - 5 + floor(mx + 0.5), y + 2, 1, 1); lg.rectangle("fill", x + 3 + floor(mx + 0.5), y + 2, 1, 1)
        color(ARTE.OSC); lg.rectangle("fill", x - 7, y - 1, 4, 1); lg.rectangle("fill", x + 3, y - 1, 4, 1)
        lg.rectangle("fill", x - 4, y, 2, 1); lg.rectangle("fill", x + 2, y, 2, 1)
    elseif b.tipo == 2 then
        color(C.blanco); lg.circle("fill", x - 5, y - 6, 3); lg.circle("fill", x + 5, y - 6, 3)
        color(C.negro); lg.rectangle("fill", x - 6 + floor(mx * 1.5 + 0.5), y - 7 + floor(my * 1.5 + 0.5), 2, 2)
        lg.rectangle("fill", x + 4 + floor(mx * 1.5 + 0.5), y - 7 + floor(my * 1.5 + 0.5), 2, 2)
    elseif b.tipo == 3 then
        color(C.rojo, 0.6 + 0.4 * sin(tiempo * 8)); lg.rectangle("fill", x - 15, y + 6, 3, 3); lg.rectangle("fill", x + 12, y + 6, 3, 3)
        color(C.cian, 0.5 + 0.3 * sin(tiempo * 20)); lg.rectangle("fill", x - 8, y + 9, 4, 2); lg.rectangle("fill", x + 4, y + 9, 4, 2)
        color(C.amarillo, (floor(tiempo * 4) % 2 == 0) and 1 or 0.3); lg.rectangle("fill", x - 1, y - 13, 2, 1)
    else
        color(C.morado); lg.circle("fill", x + mx * 3, y + my * 3, 4)
        color(C.negro); lg.circle("fill", x + mx * 4, y + my * 4, 2)
        color(C.blanco, 0.9); lg.rectangle("fill", floor(x + mx * 3) - 2, floor(y + my * 3) - 2, 1, 1)
    end
end

function Dib.viaje()
    local vi = viaje
    color(C.fondo); love.graphics.rectangle("fill", 0, 0, W, H)
    local dx = (G.temblor > 0) and rnd(-2, 2) or 0
    love.graphics.push()
    love.graphics.translate(dx, 0)
    -- ARTE: nebulosa que se desliza (del color del destino) debajo de las estrellas
    local dest0 = G.nodos[vi.dest]
    ARTE.fondoEspacio((dest0.tipo == "planeta") and PLANETAS[dest0.pt].borde or ((dest0.tipo == "portal") and C.cian or ARTE.TINTE_MAPA), true)
    Dib.estrellas(true)
    -- el destino se acerca
    local destino = G.nodos[vi.dest]
    local p = min(1, vi.t / vi.largo)
    --[==[ antes:
    if destino.tipo == "planeta" then
        local P = PLANETAS[destino.pt]
        local r = 4 + p * 26
        color(P.roca, 0.6); love.graphics.circle("fill", 150, -10 + p * 40, r)
        color(P.tierra, 0.6); love.graphics.circle("fill", 150 - r * 0.2, -10 + p * 40 - r * 0.2, r * 0.8)
    elseif destino.tipo == "portal" then
        color(destino.jefe and C.rojo or C.cian, 0.35)
        love.graphics.circle("line", 100, -10 + p * 40, 6 + p * 20); love.graphics.circle("line", 100, -10 + p * 40, 3 + p * 14)
    end
    -- premios
    for _, pr in ipairs(premios) do
        local x, y = floor(pr.x), floor(pr.y)
        if pr.tipo == "$" then
            color(C.amarillo); love.graphics.circle("fill", x, y, 3)
            color({0.8, 0.6, 0.1}); love.graphics.rectangle("fill", x - 0.5, y - 2, 1, 4)
        else
            local col = (pr.tipo == "+") and C.verde or ((pr.tipo == "P") and C.morado or C.naranja)
            color(col); love.graphics.rectangle("fill", x - 4, y - 4, 8, 8)
            texto(pr.tipo, x - 1, y - 2, 1, C.blanco)
        end
    end
    for _, e in ipairs(enemigos) do Dib.enemigo(e) end
    if vi.jefe then Dib.jefe(vi.jefe) end
    -- disparos
    for _, d in ipairs(disparos) do
        local x, y = floor(d.x), floor(d.y)
        if d.tipo == "blaster" then color(C.amarillo); love.graphics.rectangle("fill", x, y - 2, 1, 4)
        elseif d.tipo == "abanico" then color(C.naranja); love.graphics.rectangle("fill", x - 1, y - 1, 2, 2)
        elseif d.tipo == "laser" then color(C.cian); love.graphics.rectangle("fill", x, y - 4, 1, 8)
        elseif d.tipo == "misil" then color(C.rojo); love.graphics.rectangle("fill", x - 1, y - 2, 2, 4); color(C.blanco); love.graphics.rectangle("fill", x - 1, y - 2, 2, 1)
        elseif d.tipo == "onda" then color(C.verde, 0.85); love.graphics.rectangle("fill", x - 3, y, 6, 2)
        else color(C.morado); love.graphics.circle("fill", x, y, 4); color(C.rosa); love.graphics.circle("fill", x, y, 2) end
    end
    -- balas enemigas (grandes y claras para verlas bien)
    for _, b in ipairs(balasE) do
        color(C.rosa); love.graphics.rectangle("fill", floor(b.x) - 1, floor(b.y) - 1, 3, 3)
        color(C.blanco); love.graphics.rectangle("fill", floor(b.x), floor(b.y), 1, 1)
    end
    -- la nave
    if not vi.perdio then
        if not (nave.inv > 0 and floor(tiempo * 16) % 2 == 0) then Dib.nave(nave.x, nave.y, save.nave, 1, true) end
        if nave.poder > 0 then color(C.morado, 0.5); love.graphics.circle("line", nave.x, nave.y, 8) end
    end
    for _, pa in ipairs(parts) do
        color(pa.col, min(1, pa.vida * 3)); love.graphics.rectangle("fill", floor(pa.x), floor(pa.y), 1, 1)
    end
    ]==]
    -- ARTE: el destino es un planeta dibujado de verdad; premios, disparos y balas con sprites
    local lg = love.graphics
    if destino.tipo == "planeta" then
        Dib.planeta(150, -10 + p * 40, 4 + floor(p * 13) * 2, destino.pt, nil, 0.85)
    elseif destino.tipo == "portal" then
        local pc = destino.jefe and C.rojo or C.cian
        color(pc, 0.1); lg.circle("fill", 100, -10 + p * 40, 6 + p * 20)
        color(pc, 0.35)
        lg.circle("line", 100, -10 + p * 40, 6 + p * 20); lg.circle("line", 100, -10 + p * 40, 3 + p * 14)
    end
    local img = ARTE.img
    lg.setColor(1, 1, 1, 1)
    for _, pr in ipairs(premios) do
        local x, y = floor(pr.x), floor(pr.y)
        if pr.tipo == "$" then lg.draw(img, ARTE.MONEDA[floor(tiempo * 10 + pr.x * 0.1) % 4 + 1], x - 4, y - 4)
        else lg.draw(img, ARTE.CAJA[pr.tipo] or ARTE.CAJA.B, x - 5, y - 5) end
    end
    for _, e in ipairs(enemigos) do Dib.enemigo(e) end
    if vi.jefe then Dib.jefe(vi.jefe) end
    lg.setColor(1, 1, 1, 1)
    for _, d in ipairs(disparos) do
        local A = ARTE.TIRO[d.tipo] or ARTE.TIRO.plasma
        lg.draw(img, A.q, floor(d.x) - A.ox, floor(d.y) - A.oy)
    end
    for _, b in ipairs(balasE) do lg.draw(img, ARTE.BALA, floor(b.x) - 2, floor(b.y) - 2) end
    if not vi.perdio then
        if not (nave.inv > 0 and floor(tiempo * 16) % 2 == 0) then Dib.nave(nave.x, nave.y, save.nave, 1, true) end
        if nave.poder > 0 then
            color(C.morado, 0.15); lg.circle("fill", nave.x, nave.y, 9)
            color(C.morado, 0.6); lg.circle("line", nave.x, nave.y, 9)
        end
    end
    for _, pa in ipairs(parts) do
        color(pa.col, min(1, pa.vida * 3))
        local s = (pa.vida > 0.3) and 2 or 1
        lg.rectangle("fill", floor(pa.x), floor(pa.y), s, s)
    end
    for _, f in ipairs(flotantes) do texto(f.txt, f.x, f.y, 1, f.col, min(1, f.t * 2)) end
    love.graphics.pop()
    if G.flash > 0 then color(C.blanco, G.flash); love.graphics.rectangle("fill", 0, 0, W, H) end
    -- arriba: vida, camino o jefe, dinero
    color(C.negro, 0.65); love.graphics.rectangle("fill", 0, 0, W, 11)
    love.graphics.setColor(1, 1, 1, 0.12); love.graphics.rectangle("fill", 0, 11, W, 1)   -- ARTE: linea de luz
    texto("VIDA", 2, 3, 1, C.verde)
    barra(19, 3, 30, 5, nave.hp / nave.max, (nave.hp < nave.max * 0.3) and C.rojo or C.verde)
    if vi.jefe then
        local b = vi.jefe
        texto("JEFE", 56, 3, 1, C.rojo)
        barra(73, 3, 80, 5, b.hp / b.max, C.rojo)
    else
        texto("RUMBO", 55, 3, 1, C.cian)
        barra(77, 3, 76, 5, p, C.cian)
    end
    local d = "$" .. save.dinero
    texto(d, W - 2 - textoAncho(d), 3, 1, C.amarillo)
    -- abajo: arma y bombas
    local a = ARMAS[save.arma]
    texto(a.nombre .. " NV" .. save.armas[save.arma], 2, H - 7, 1, a.col, 0.9)
    local bt = "BOMBAS " .. save.bomba
    texto(bt, W - 2 - textoAncho(bt), H - 7, 1, C.naranja, 0.9)
    Dib.avisos(15)
    if vi.fin then
        panel(20, 84, 160, 22, C.amarillo)
        local l = envolver(vi.fin.txt, 150)
        for k, s in ipairs(l) do textoCentro(s, 88 + (k - 1) * 7, 1, C.amarillo) end
        if #l == 1 then textoCentro("ATERRIZANDO...", 96, 1, C.blanco) end
    elseif vi.perdio then
        textoCentro("TU NAVE SE DANO!", 88, 1, C.rojo)
        textoCentro("REGRESANDO PARA REPARARLA...", 98, 1, C.blanco)
    end
end

function Dib.tienda()
    color(C.fondo); love.graphics.rectangle("fill", 0, 0, W, H)
    ARTE.fondoEspacio(ARTE.TINTE_MENU, false)   -- ARTE
    Dib.estrellas(false)
    textoCentro("ESTACION ESPACIAL", 3, 1, C.amarillo)
    -- texto("$" .. save.dinero, 4, 12, 1, C.amarillo)   (antes)
    texto(Taller.V4.cat("dinero", "$", save.dinero), 4, 12, 1, C.amarillo)   -- (4.0)
    -- local g = "GEMAS " .. save.gemas   (antes)
    local g = Taller.V4.cat("gemasT", "GEMAS ", save.gemas)   -- (4.0)
    texto(g, W - 4 - textoAncho(g), 12, 1, C.rosa)
    -- pestanas
    local x = 4
    --[==[ antes:
    for k, t in ipairs(S.TABS) do
        local w = textoAncho(t) + 6
        if k == G.menu.tab then
            color(C.amarillo); love.graphics.rectangle("fill", x, 21, w, 9)
            texto(t, x + 3, 23, 1, C.fondo)
        else
            color(C.panel); love.graphics.rectangle("fill", x, 21, w, 9)
            texto(t, x + 3, 23, 1, C.gris)
        end
        x = x + w + 2
    end
    ]==]
    -- ARTE: pestanas con relieve (brillo arriba, sombra abajo)
    for k, t in ipairs(S.TABS) do
        local w = textoAncho(t) + 6
        if k == G.menu.tab then
            color(C.amarillo); love.graphics.rectangle("fill", x, 20, w, 10)
            love.graphics.setColor(1, 1, 1, 0.45); love.graphics.rectangle("fill", x, 20, w, 1)
            texto(t, x + 3, 23, 1, C.fondo)
        else
            color(C.panel); love.graphics.rectangle("fill", x, 21, w, 9)
            love.graphics.setColor(1, 1, 1, 0.1); love.graphics.rectangle("fill", x, 21, w, 1)
            color(C.negro, 0.35); love.graphics.rectangle("fill", x, 29, w, 1)
            texto(t, x + 3, 23, 1, C.gris)
        end
        x = x + w + 2
    end
    -- lista
    local tab = S.TABS[G.menu.tab]
    local n = S.filas()
    local visibles = 10
    if G.menu.tienda > G.menu.scroll + visibles then G.menu.scroll = G.menu.tienda - visibles end
    if G.menu.tienda <= G.menu.scroll then G.menu.scroll = G.menu.tienda - 1 end
    panel(2, 32, 196, 114, C.oscuro)
    for k = 1, visibles do
        local i = G.menu.scroll + k
        if i > n then break end
        local y = 35 + (k - 1) * 11
        local sel = (i == G.menu.tienda)
        -- ARTE: renglones alternados (franja muy suave) para leer mejor
        if k % 2 == 0 and not sel then love.graphics.setColor(1, 1, 1, 0.035); love.graphics.rectangle("fill", 4, y - 2, 192, 10) end
        if sel then color(C.amarillo, 0.22); love.graphics.rectangle("fill", 4, y - 2, 192, 10) end
        local nombre, colN
        --[==[ antes:
        if tab == "MEJORAS" then nombre = MEJORAS[i].nombre; colN = C.blanco
        elseif tab == "PUNTAS" then nombre = PUNTAS[i].nombre; colN = PUNTAS[i].arcoiris and ARCOIRIS[floor(tiempo * 6) % 6 + 1] or PUNTAS[i].col
        elseif tab == "ARMAS" then nombre = ARMAS[i].nombre; colN = ARMAS[i].col
        elseif tab == "NAVES" then nombre = NAVES[i].nombre; colN = C.blanco
            Dib.nave(10, y + 2, i, 1)
        else nombre = OBJETOS[i].nombre; colN = C.blanco end
        local nx = (tab == "NAVES") and 18 or 8
        if sel then texto(">", nx - 6, y, 1, C.amarillo) end
        ]==]
        -- ARTE: iconos de puntas (taladro de su color), armas (su disparo) y naves
        local conIcono = (tab == "NAVES" or tab == "PUNTAS" or tab == "ARMAS")
        if tab == "MEJORAS" then nombre = MEJORAS[i].nombre; colN = C.blanco
        elseif tab == "PUNTAS" then nombre = PUNTAS[i].nombre; colN = PUNTAS[i].arcoiris and ARCOIRIS[floor(tiempo * 6) % 6 + 1] or PUNTAS[i].col
            color(colN); love.graphics.draw(ARTE.img, ARTE.TAL.abajo[1], 11, y - 1)
        elseif tab == "ARMAS" then nombre = ARMAS[i].nombre; colN = ARMAS[i].col
            local A = ARTE.TIRO[ARMAS[i].id] or ARTE.TIRO.plasma
            love.graphics.setColor(1, 1, 1, 1); love.graphics.draw(ARTE.img, A.q, 13 - A.ox, y + 2 - A.oy)
        elseif tab == "NAVES" then nombre = NAVES[i].nombre; colN = C.blanco
            Dib.nave(13, y + 2, i, 1)
        elseif tab == "ESTILO" then nombre = ESTILO[i].nombre
            colN = (ESTILO[i].id == "antigua") and {0.85, 0.6, 0.35} or ESTILO[i].arcoiris and ARCOIRIS[floor(tiempo * 6) % 6 + 1] or ESTILO[i].col or ((ESTILO[i].id == "corrupta") and C.morado or C.blanco)
        else nombre = OBJETOS[i].nombre; colN = C.blanco end
        local nx = conIcono and 20 or 8
        if sel then texto(">", conIcono and 3 or (nx - 6), y, 1, C.amarillo) end
        texto(nombre, nx, y, 1, colN)
        local medio, precio = S.info(tab, i)
        texto(medio, 112, y, 1, (medio == "PUESTA" or medio == "PUESTO") and C.verde or C.cian)
        local ps, pc
        if precio then ps = "$" .. precio; pc = (save.dinero >= precio) and C.amarillo or C.rojo
        elseif medio:sub(1, 2) == "NV" or medio:sub(1, 6) == "TIENES" then ps = "MAX"; pc = C.gris
        else ps = ""; pc = C.gris end
        local _, _, _, acc = S.info(tab, i)
        if not precio and acc then ps = "" end
        texto(ps, 194 - textoAncho(ps), y, 1, pc)
    end
    if n > visibles then
        color(C.gris)
        if G.menu.scroll > 0 then love.graphics.polygon("fill", 190, 36, 194, 36, 192, 33) end
        if G.menu.scroll + visibles < n then love.graphics.polygon("fill", 190, 141, 194, 141, 192, 144) end
    end
    -- descripcion
    local _, _, desc, acc = S.info(tab, G.menu.tienda)
    panel(2, 148, 196, 36, C.oscuro)
    -- local lineas = envolver(desc, 188)   (antes)
    local lineas = envolver(desc, (tab == "ESTILO") and 150 or 188)   -- en ESTILO a la derecha va el PROBADOR
    for k = 1, min(4, #lineas) do texto(lineas[k], 6, 151 + (k - 1) * 8, 1, C.blanco) end
    if tab == "ESTILO" then Taller.probador(G.menu.tienda) end
    if acc then botones({{"A", acc}, {"B", "SALIR"}, {"L1/R1", "PESTANA"}}, 189)
    else botones({{"B", "SALIR"}, {"L1/R1", "PESTANA"}}, 189) end
    if G.aviso then
        local a = G.aviso
        color(C.negro, 0.85); love.graphics.rectangle("fill", 6, 118, 188, #a.lineas * 7 + 4)
        for k, l in ipairs(a.lineas) do textoCentro(l, 120 + (k - 1) * 7, 1, a.col) end
    end
end

-- iconos pequenos
--[==[ antes:
function Dib.llave(x, y, col)
    color(col or C.amarillo)
    love.graphics.rectangle("line", x + 0.5, y + 0.5, 3, 3)
    love.graphics.rectangle("fill", x + 4, y + 1, 4, 1)
    love.graphics.rectangle("fill", x + 6, y + 2, 1, 2); love.graphics.rectangle("fill", x + 8, y + 2, 1, 1)
end
function Dib.gema(cx, cy, col, r)
    r = r or 3
    color(col or C.rosa); love.graphics.polygon("fill", cx, cy - r, cx + r, cy, cx, cy + r, cx - r, cy)
    color(C.blanco, 0.8); love.graphics.rectangle("fill", cx - 1, cy - 1, 1, 1)
end
function Dib.punta(cx, cy, p, e)
    e = e or 1
    local col = p.col
    if p.arcoiris then col = ARCOIRIS[floor(tiempo * 10) % 6 + 1] end
    color(C.gris); love.graphics.rectangle("fill", cx - 3 * e, cy - 5 * e, 6 * e, 3 * e)
    color(col); love.graphics.polygon("fill", cx - 3 * e, cy - 2 * e, cx + 3 * e, cy - 2 * e, cx, cy + 6 * e)
    color(C.blanco, 0.6); love.graphics.rectangle("fill", cx - 1 * e, cy - 1 * e, e, 2 * e)
end
function Dib.cofreDibujo(cx, cy, col, e, abierto, dx)
    e = e or 1
    local x, y = floor(cx - 8 * e + (dx or 0)), floor(cy - 6 * e)
    local osc = {col[1] * 0.45, col[2] * 0.45, col[3] * 0.45}
    color(osc); love.graphics.rectangle("fill", x, y + 5 * e, 16 * e, 8 * e)
    color(col); love.graphics.rectangle("fill", x + e, y + 6 * e, 14 * e, 6 * e)
    color(osc); love.graphics.rectangle("fill", x + 4 * e, y + 6 * e, 2 * e, 6 * e); love.graphics.rectangle("fill", x + 10 * e, y + 6 * e, 2 * e, 6 * e)
    if abierto then
        color(C.amarillo, 0.5 + 0.3 * sin(tiempo * 10)); love.graphics.rectangle("fill", x + e, y + 4 * e, 14 * e, 2 * e)
        color(osc); love.graphics.rectangle("fill", x, y - 2 * e, 16 * e, 3 * e)
    else
        color(osc); love.graphics.rectangle("fill", x, y, 16 * e, 5 * e)
        color(col); love.graphics.rectangle("fill", x + e, y + e, 14 * e, 3 * e)
        color(C.amarillo); love.graphics.rectangle("fill", x + 7 * e, y + 3 * e, 2 * e, 3 * e)
    end
end
]==]
-- ARTE: llave con sombra y brillo
function Dib.llave(x, y, col)
    local lg = love.graphics
    color(C.negro, 0.5)
    lg.rectangle("fill", x + 1, y + 1, 4, 4); lg.rectangle("fill", x + 5, y + 2, 4, 1)
    lg.rectangle("fill", x + 7, y + 3, 1, 2); lg.rectangle("fill", x + 9, y + 3, 1, 1)
    color(col or C.amarillo)
    lg.rectangle("line", x + 0.5, y + 0.5, 3, 3)
    lg.rectangle("fill", x + 4, y + 1, 4, 1)
    lg.rectangle("fill", x + 6, y + 2, 1, 2); lg.rectangle("fill", x + 8, y + 2, 1, 1)
    color(C.blanco, 0.8); lg.rectangle("fill", x + 1, y, 1, 1)
end
-- ARTE: gema con facetas (clara arriba a la izquierda, oscura abajo a la derecha)
function Dib.gema(cx, cy, col, r)
    r = r or 3
    col = col or C.rosa
    local lg = love.graphics
    color(col); lg.polygon("fill", cx, cy - r, cx + r, cy, cx, cy + r, cx - r, cy)
    lg.setColor(col[1] * 0.5 + 0.5, col[2] * 0.5 + 0.5, col[3] * 0.5 + 0.5, 1); lg.polygon("fill", cx, cy - r, cx, cy, cx - r, cy)
    lg.setColor(col[1] * 0.6, col[2] * 0.6, col[3] * 0.6, 1); lg.polygon("fill", cx, cy, cx + r, cy, cx, cy + r)
    color(C.blanco, 0.9); lg.rectangle("fill", cx - 1, cy - 1, 1, 1)
    if r >= 6 then lg.rectangle("fill", floor(cx - r / 2), floor(cy - r / 2), 2, 1) end
end
-- ARTE: punta de taladro con mango de metal, luz y sombra
function Dib.punta(cx, cy, p, e)
    e = e or 1
    local lg = love.graphics
    local col = p.col
    if p.arcoiris then col = ARCOIRIS[floor(tiempo * 10) % 6 + 1] end
    color(C.oscuro); lg.rectangle("fill", cx - 3 * e, cy - 5 * e, 6 * e, 3 * e)
    color(C.gris); lg.rectangle("fill", cx - 3 * e, cy - 5 * e, 6 * e, 2 * e)
    lg.setColor(1, 1, 1, 0.5); lg.rectangle("fill", cx - 3 * e, cy - 5 * e, 6 * e, e)
    color(col); lg.polygon("fill", cx - 3 * e, cy - 2 * e, cx + 3 * e, cy - 2 * e, cx, cy + 6 * e)
    lg.setColor(col[1] * 0.6, col[2] * 0.6, col[3] * 0.6, 1); lg.polygon("fill", cx, cy - 2 * e, cx + 3 * e, cy - 2 * e, cx, cy + 6 * e)
    color(C.blanco, 0.7); lg.rectangle("fill", cx - 1.5 * e, cy - 1 * e, e, 2 * e)
end
-- ARTE: cofre con contorno, brillo, sombra, bandas con remaches y cerradura
function Dib.cofreDibujo(cx, cy, col, e, abierto, dx)
    e = e or 1
    local lg = love.graphics
    local x, y = floor(cx - 8 * e + (dx or 0)), floor(cy - 6 * e)
    local r, g, b = col[1], col[2], col[3]
    local O = ARTE.OSC
    lg.setColor(O[1], O[2], O[3], 0.9); lg.rectangle("fill", x - 1, y + 5 * e - 1, 16 * e + 2, 8 * e + 2)
    lg.setColor(r * 0.45, g * 0.45, b * 0.45, 1); lg.rectangle("fill", x, y + 5 * e, 16 * e, 8 * e)
    lg.setColor(r, g, b, 1); lg.rectangle("fill", x + e, y + 6 * e, 14 * e, 6 * e)
    lg.setColor(r * 0.6 + 0.4, g * 0.6 + 0.4, b * 0.6 + 0.4, 1); lg.rectangle("fill", x + e, y + 6 * e, 14 * e, e)
    lg.setColor(r * 0.72, g * 0.72, b * 0.72, 1); lg.rectangle("fill", x + e, y + 11 * e, 14 * e, e)
    lg.setColor(r * 0.45, g * 0.45, b * 0.45, 1)
    lg.rectangle("fill", x + 4 * e, y + 6 * e, 2 * e, 6 * e); lg.rectangle("fill", x + 10 * e, y + 6 * e, 2 * e, 6 * e)
    color(C.amarillo)
    lg.rectangle("fill", x + 4 * e, y + 11 * e, e, e); lg.rectangle("fill", x + 11 * e, y + 11 * e, e, e)
    if abierto then
        color(C.amarillo, 0.5 + 0.3 * sin(tiempo * 10)); lg.rectangle("fill", x + e, y + 4 * e, 14 * e, 2 * e)
        lg.setColor(1, 1, 1, 0.35 + 0.2 * sin(tiempo * 10)); lg.rectangle("fill", x + 3 * e, y + 4 * e, 10 * e, e)
        lg.setColor(O[1], O[2], O[3], 0.9); lg.rectangle("fill", x - 1, y - 2 * e - 1, 16 * e + 2, 3 * e + 2)
        lg.setColor(r * 0.45, g * 0.45, b * 0.45, 1); lg.rectangle("fill", x, y - 2 * e, 16 * e, 3 * e)
        lg.setColor(r * 0.8, g * 0.8, b * 0.8, 1); lg.rectangle("fill", x + e, y - e, 14 * e, e)
    else
        lg.setColor(O[1], O[2], O[3], 0.9); lg.rectangle("fill", x - 1, y - 1, 16 * e + 2, 5 * e + 1)
        lg.setColor(r * 0.45, g * 0.45, b * 0.45, 1); lg.rectangle("fill", x, y, 16 * e, 5 * e)
        lg.setColor(r, g, b, 1); lg.rectangle("fill", x + e, y + e, 14 * e, 3 * e)
        lg.setColor(r * 0.6 + 0.4, g * 0.6 + 0.4, b * 0.6 + 0.4, 1); lg.rectangle("fill", x + e, y + e, 14 * e, e)
        lg.setColor(r * 0.45, g * 0.45, b * 0.45, 1)
        lg.rectangle("fill", x + 4 * e, y + e, 2 * e, 4 * e); lg.rectangle("fill", x + 10 * e, y + e, 2 * e, 4 * e)
        color(C.amarillo); lg.rectangle("fill", x + 6.5 * e, y + 3 * e, 3 * e, 3 * e)
        lg.setColor(1, 1, 1, 0.6); lg.rectangle("fill", x + 6.5 * e, y + 3 * e, 3 * e, e)
        color(O); lg.rectangle("fill", x + 7.5 * e, y + 4 * e, e, e)
    end
end

function Dib.barraSuperior()
    color(C.panel); love.graphics.rectangle("fill", 0, 0, W, 17)
    love.graphics.setColor(1, 1, 1, 0.08); love.graphics.rectangle("fill", 0, 0, W, 1)   -- ARTE
    color(C.oscuro); love.graphics.rectangle("fill", 0, 17, W, 1)
    color(C.fondo); love.graphics.rectangle("fill", 2, 2, 14, 14)
    -- antes: color(C.amarillo); love.graphics.rectangle("line", 2.5, 2.5, 13, 13)
    -- antes: Dib.nave(9, 9, save.nave, 1, false)
    Dib.nave(9, 9, save.nave, 1, false)   -- ARTE: la nave primero y el marco encima (la nave ahora tiene contorno)
    color(C.amarillo); love.graphics.rectangle("line", 2.5, 2.5, 13, 13)
    --[[ (antes) los textos se armaban en cada cuadro
    texto("SECTOR " .. save.sector, 20, 3, 1, C.blanco)
    texto("MEJOR " .. save.record, 20, 10, 1, C.gris)
    color(C.fondo); love.graphics.rectangle("fill", 70, 4, 56, 10)
    texto("$" .. save.dinero, 73, 6, 1, C.amarillo)
    color(C.fondo); love.graphics.rectangle("fill", 128, 4, 32, 10)
    Dib.gema(133, 9, C.rosa, 3)
    texto(save.gemas, 139, 6, 1, C.rosa)
    color(C.fondo); love.graphics.rectangle("fill", 162, 4, 36, 10)
    Dib.llave(165, 7)
    texto(save.llaves, 176, 6, 1, C.amarillo)
    ]]
    local V4 = Taller.V4   -- (4.0) ahora se guardan y solo se arman otra vez si cambian
    texto(V4.cat("barSec", "SECTOR ", save.sector), 20, 3, 1, C.blanco)
    texto(V4.cat("barRec", "MEJOR ", save.record), 20, 10, 1, C.gris)
    color(C.fondo); love.graphics.rectangle("fill", 70, 4, 56, 10)
    texto(V4.cat("dinero", "$", save.dinero), 73, 6, 1, C.amarillo)
    color(C.fondo); love.graphics.rectangle("fill", 128, 4, 32, 10)
    Dib.gema(133, 9, C.rosa, 3)
    texto(V4.cat("gemas", save.gemas), 139, 6, 1, C.rosa)
    color(C.fondo); love.graphics.rectangle("fill", 162, 4, 36, 10)
    Dib.llave(165, 7)
    texto(V4.cat("llaves", save.llaves), 176, 6, 1, C.amarillo)
end

function Dib.iconoTab(i, cx, cy, activo)
    local a = activo and 1 or 0.55
    if i == 1 then
        Dib.cofreDibujo(cx, cy + 1, activo and RAREZAS[4].col or C.gris, 0.75, false)
    elseif i == 2 then
        love.graphics.setColor(1, 1, 1, a)
        -- antes: love.graphics.draw(IMG_NAVE[save.nave] or IMG_NAVE[1], cx - 5, cy - 5)
        love.graphics.draw(IMG_NAVE[save.nave] or IMG_NAVE[1], cx - 6, cy - 6)   -- ARTE: la imagen ahora mide 13
    elseif i == 3 then
        color(activo and C.verde or C.oscuro); love.graphics.circle("fill", cx, cy, 7)
        color(C.blanco); love.graphics.polygon("fill", cx - 2, cy - 4, cx - 2, cy + 4, cx + 4, cy)
    elseif i == 4 then
        color(activo and C.amarillo or C.gris)
        love.graphics.polygon("fill", cx, cy - 5, cx + 5, cy, cx + 2, cy, cx + 2, cy + 5, cx - 2, cy + 5, cx - 2, cy, cx - 5, cy)
    else
        color(activo and C.amarillo or C.gris)
        love.graphics.circle("line", cx, cy, 4)
        for k = 0, 5 do
            local an = k * math.pi / 3 + tiempo * (activo and 1 or 0)
            love.graphics.rectangle("fill", floor(cx + cos(an) * 5) - 1, floor(cy + sin(an) * 5) - 1, 2, 2)
        end
    end
end

function Lob.alerta(i)
    if i == 1 then return save.llaves >= 1 end
    if i == 4 then
        for _, m in ipairs(MEJORAS) do
            local nv = save[m.id]
            if nv < maxNivel(m) and save.dinero >= m.precios[nv + 1] then return true end
        end
    end
    return false
end

function Dib.barraInferior()
    local lob = G.lob
    local y0 = 170
    color(C.panel); love.graphics.rectangle("fill", 0, y0, W, H - y0)
    color(C.oscuro); love.graphics.rectangle("fill", 0, y0, W, 1)
    for i, nombre in ipairs(Lob.TABS) do
        local x = (i - 1) * 40
        local activo = i == lob.tab
        local yy = activo and y0 - 2 or y0
        if activo then
            color(C.fondo); love.graphics.rectangle("fill", x + 1, yy, 38, H - yy)
            color(C.amarillo); love.graphics.rectangle("line", x + 1.5, yy + 0.5, 37, H - yy)
        end
        Dib.iconoTab(i, x + 20, yy + 11, activo)
        texto(nombre, x + 20 - textoAncho(nombre) / 2, yy + 21, 1, activo and C.amarillo or C.gris)
        if Lob.alerta(i) then
            color(C.rojo); love.graphics.circle("fill", x + 33, yy + 5, 3)
            texto("!", x + 32, yy + 3, 1, C.blanco)
        end
    end
    --[[ (antes) flechas que parpadeaban
    if lob.foco == "barra" and floor(tiempo * 3) % 2 == 0 then
        local x = (lob.tab - 1) * 40
        texto("<", x + 2, y0 + 9, 1, C.amarillo)
        texto(">", x + 35, y0 + 9, 1, C.amarillo)
    end
    ]]
    if lob.foco == "barra" then   -- (menu) flechas que se mueven, como en EXCAVABOT
        local x = (lob.tab - 1) * 40
        local b = floor(tiempo * 4) % 2
        texto("<", x + 2 - b, y0 + 9, 1, C.amarillo)
        texto(">", x + 35 + b, y0 + 9, 1, C.amarillo)
    end
end

function Dib.tabJugar()
    local lob = G.lob
    textoArcoiris("MINERO GALACTICO", 21, 2, true)
    local M = Lob.MODOS[lob.modo]
    local x, y, w, h = 22, 36, 156, 128
    -- color({M.col[1] * 0.15, M.col[2] * 0.15, M.col[3] * 0.25}); love.graphics.rectangle("fill", x, y, w, h)   (antes: tabla nueva en cada cuadro)
    love.graphics.setColor(M.col[1] * 0.15, M.col[2] * 0.15, M.col[3] * 0.25, 1); love.graphics.rectangle("fill", x, y, w, h)   -- (menu)
    local enfoque = lob.foco == "contenido"
    color(M.col, enfoque and 1 or 0.5); love.graphics.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1)
    -- textoCentro("MODO " .. M.nombre, y + 5, 1, M.col)   (antes)
    textoCentro(Taller.V4.cat("modo", "MODO ", M.nombre), y + 5, 1, M.col)   -- (4.0)
    -- if enfoque and floor(tiempo * 3) % 2 == 0 then   (antes: parpadeaban)
    --     texto("<", x + 4, y + 5, 1, C.amarillo); texto(">", x + w - 7, y + 5, 1, C.amarillo)
    -- end
    if enfoque then   -- (menu) flechas que se mueven
        local b = floor(tiempo * 4) % 2
        texto("<", x + 4 - b, y + 5, 1, C.amarillo); texto(">", x + w - 7 + b, y + 5, 1, C.amarillo)
    end
    -- un planeta y tu nave volando
    -- local P = PLANETAS[(save.sector - 1) % #PLANETAS + 1]   (antes)
    local P = PLANETAS[(save.sector - 1) % 20 + 1]   -- (galaxia doom)
    --[==[ antes:
    color(P.roca); love.graphics.circle("fill", 140, y + 50, 16)
    color(P.tierra); love.graphics.circle("fill", 137, y + 47, 13)
    color(P.borde, 0.7); love.graphics.circle("fill", 132, y + 42, 4)
    ]==]
    -- Dib.planeta(140, y + 50, 16, (save.sector - 1) % #PLANETAS + 1)   -- ARTE: planeta dibujado de verdad   (antes)
    Dib.planeta(140, y + 50, 16, (save.sector - 1) % 20 + 1)   -- (galaxia doom) solo los 20 normales
    Dib.nave(70 + sin(tiempo) * 12, y + 44 + cos(tiempo * 1.3) * 3, save.nave, 2, true)
    local l = envolver(M.txt, w - 10)
    for k, s in ipairs(l) do textoCentro(s, y + 74 + (k - 1) * 7, 1, C.gris) end
    --[[ (antes) se armaban en cada cuadro
    local hecho = (save.sector > 1 or save.total > 0) and ("SEGUIR EN EL SECTOR " .. save.sector) or "EMPEZAR LA AVENTURA"
    textoCentro(hecho, y + 92, 1, C.blanco)
    textoCentro("JEFES " .. save.jefes .. "   COFRES " .. save.cofres, y + 101, 1, C.gris)
    botones({{"A", "JUGAR"}, {"L1/R1", "PESTANAS"}}, y + 114)
    ]]
    local V4 = Taller.V4   -- (4.0)
    local hecho = (save.sector > 1 or save.total > 0) and V4.cat("seguir", "SEGUIR EN EL SECTOR ", save.sector) or "EMPEZAR LA AVENTURA"
    textoCentro(hecho, y + 92, 1, C.blanco)
    textoCentro(V4.cat("jefes", "JEFES ", save.jefes, V4.cat("cofresN", "   COFRES ", save.cofres)), y + 101, 1, C.gris)
    V4.BOT_JUGAR = V4.BOT_JUGAR or {{"A", "JUGAR"}, {"X", "FORJA"}, {"L1/R1", "TABS"}}   -- (4.0) X abre la FORJA
    botones(V4.BOT_JUGAR, y + 114)
end

function Dib.tabCofres()
    local lob = G.lob
    textoCentro("COFRES", 21, 1, C.amarillo)
    for i, R in ipairs(RAREZAS) do
        local cx = (i % 2 == 1) and 52 or 148
        local cy = (i <= 2) and 60 or 118
        local sel = (lob.cofreSel == i)
        local alcanza = save.llaves >= R.llaves
        color(sel and C.panel or C.fondo, 0.9); love.graphics.rectangle("fill", cx - 46, cy - 29, 92, 55)
        color(sel and (lob.foco == "contenido" and C.amarillo or C.gris) or C.oscuro)
        love.graphics.rectangle("line", cx - 45.5, cy - 28.5, 91, 54)
        local brinco = (sel and alcanza) and floor(abs(sin(tiempo * 4)) * 2) or 0
        if alcanza then color(R.col, 0.15 + 0.1 * sin(tiempo * 3 + i)); love.graphics.circle("fill", cx, cy - 8, 15) end
        Dib.cofreDibujo(cx, cy - 8 - brinco, alcanza and R.col or {R.col[1] * 0.5, R.col[2] * 0.5, R.col[3] * 0.5}, 2, false)
        textoCentroEn(R.nombre, cx, cy + 9, alcanza and R.col or C.gris)
        local s = R.llaves .. ((R.llaves == 1) and " LLAVE" or " LLAVES")
        local ws = textoAncho(s) + 11
        Dib.llave(cx - ws / 2, cy + 18, alcanza and C.amarillo or C.gris)
        texto(s, cx - ws / 2 + 11, cy + 17, 1, alcanza and C.amarillo or C.gris)
    end
    textoCentro("LLAVES: NUCLEOS, PLANETAS MINADOS Y JEFES", 150, 1, C.gris)
    textoCentro("A: ABRIR", 159, 1, C.blanco)
end

function Dib.tabEquipo()
    local lob = G.lob
    local function contar(t, f) local n = 0 for i = 1, #t do if f(i) then n = n + 1 end end return n end
    local filas = {
        {"NAVE", NAVES[save.nave].nombre, NAVES[save.nave].txt, contar(NAVES, function(i) return save.naves[i] end) .. "/" .. #NAVES},
        {"PUNTA", puntaInfo(save.punta).nombre, puntaInfo(save.punta).txt, contar(PUNTAS, function(i) return save.puntas[PUNTAS[i].id] end) .. "/" .. #PUNTAS},
        {"ARMA", ARMAS[save.arma].nombre .. " NV" .. save.armas[save.arma], ARMAS[save.arma].txt, contar(ARMAS, function(i) return (save.armas[i] or 0) > 0 end) .. "/" .. #ARMAS},
    }
    for k, f in ipairs(filas) do
        local y = 21 + (k - 1) * 47
        local sel = lob.equipoSel == k and lob.foco == "contenido"
        color(sel and C.panel or C.fondo, 0.9); love.graphics.rectangle("fill", 3, y, 194, 45)
        color(sel and C.amarillo or C.oscuro); love.graphics.rectangle("line", 3.5, y + 0.5, 193, 44)
        texto(f[1], 8, y + 4, 1, C.gris)
        texto("TIENES " .. f[4], 8, y + 12, 1, C.gris)
        local colN = (k == 3) and ARMAS[save.arma].col or ((k == 2) and puntaInfo(save.punta).col or C.cian)
        local nx = 100 - textoAncho(f[2]) / 2
        texto(f[2], nx, y + 6, 1, colN)
        if sel and floor(tiempo * 3) % 2 == 0 then texto("<", nx - 8, y + 6, 1, C.amarillo); texto(">", nx + textoAncho(f[2]) + 4, y + 6, 1, C.amarillo) end
        local l = envolver(f[3], 150)
        for i2 = 1, min(3, #l) do texto(l[i2], 8, y + 21 + (i2 - 1) * 7, 1, C.blanco, 0.85) end
        -- dibujo a la derecha
        if k == 1 then Dib.nave(178, y + 24, save.nave, 2, true)
        elseif k == 2 then Dib.punta(178, y + 24, puntaInfo(save.punta), 2)
        else
            local a = ARMAS[save.arma]
            for b = 0, 2 do color(a.col, 1 - b * 0.25); love.graphics.rectangle("fill", 172 + b * 5, y + 30 - b * 8 - (floor(tiempo * 8) % 3), 2, 5) end
        end
    end
    if lob.foco == "contenido" then textoCentro("IZQ/DER: CAMBIAR", 162, 1, C.gris) end
end

function Dib.tabMejoras()
    local lob = G.lob
    textoCentro("MEJORAS", 21, 1, C.amarillo)
    for i, m in ipairs(MEJORAS) do
        local y = 31 + (i - 1) * 11
        local sel = lob.tienda == i and lob.foco == "contenido"
        if sel then color(C.amarillo, 0.22); love.graphics.rectangle("fill", 4, y - 2, 192, 10); texto(">", 3, y, 1, C.amarillo) end
        texto(m.nombre, 9, y, 1, C.blanco)
        local medio, precio = S.info("MEJORAS", i)
        texto(medio, 90, y, 1, C.cian)
        local ps = precio and ("$" .. precio) or "MAX"
        texto(ps, 194 - textoAncho(ps), y, 1, precio and ((save.dinero >= precio) and C.amarillo or C.rojo) or C.gris)
    end
    local _, _, desc = S.info("MEJORAS", lob.tienda)
    panel(3, 110, 194, 40, C.oscuro)
    local l = envolver(desc, 186)
    for k = 1, min(4, #l) do texto(l[k], 7, 113 + (k - 1) * 8, 1, C.blanco) end
    textoCentro("A: MEJORAR. MAS COSAS EN LA ESTACION", 156, 1, C.gris)
end

function Dib.tabAjustes()
    local lob = G.lob
    textoCentro("AJUSTES", 21, 1, C.amarillo)
    local nm = 0
    for i = 1, #MEDALLAS do if save.medallas[i] then nm = nm + 1 end end
    for k, op in ipairs(Lob.AJUSTES) do
        local s = op
        if op == "SONIDO" then s = "SONIDO: " .. (save.sonido and "SI" or "NO")
        elseif op == "MUSICA" then s = "MUSICA: " .. (save.musica and "SI" or "NO")
        elseif op == "DISPARO" then s = "DISPARO EN VIAJES: " .. (save.autoDisparo and "SOLO" or "CON A")
        elseif op == "NOVEDADES" then s = "QUE HAY DE NUEVO?"
        elseif op == "MEDALLAS" then s = "MEDALLAS " .. nm .. "/" .. #MEDALLAS
        elseif op == "LOGROS" then s = Taller.LG.textoMenu()   -- (logros) "LOGROS  120 PM"
        elseif op == "FORJA" then s = Taller.V4.F.textoMenu()   -- (4.0)
        elseif op == "NUEVA PARTIDA" and lob.confirmar then s = "SEGURO? A OTRA VEZ" end
        -- local y = 36 + (k - 1) * 16   (antes)
        -- local y = 36 + (k - 1) * ((#Lob.AJUSTES > 8) and 14 or 16)   -- (logros) 9 opciones: un poco mas juntas   (antes)
        local y = 36 + (k - 1) * ((#Lob.AJUSTES > 9) and 13 or ((#Lob.AJUSTES > 8) and 14 or 16))   -- (4.0) 10 opciones
        local sel = lob.ajusteSel == k and lob.foco == "contenido"
        color(sel and C.panel or C.fondo, 0.9); love.graphics.rectangle("fill", 40, y - 4, 120, 13)
        color(sel and C.amarillo or C.oscuro); love.graphics.rectangle("line", 40.5, y - 3.5, 119, 12)
        if sel then local b = floor(tiempo * 4) % 2; texto(">", 44 + b, y, 1, C.amarillo); texto("<", 153 - b, y, 1, C.amarillo) end   -- (menu) flechas como EXCAVABOT
        textoCentro(s, y, 1, sel and C.amarillo or ((op == "NUEVA PARTIDA" and lob.confirmar) and C.rojo or C.blanco))
    end
    -- textoCentro("TU PROGRESO SE GUARDA SOLO", 140, 1, C.gris)   (antes: con 8 opciones quedaba encima de los paneles)
    -- textoCentro("TU PROGRESO SE GUARDA SOLO", max(140, 48 + (#Lob.AJUSTES - 1) * 16), 1, C.gris)   -- (menu) abajo del ultimo panel   (antes)
    -- textoCentro("TU PROGRESO SE GUARDA SOLO", max(140, 48 + (#Lob.AJUSTES - 1) * ((#Lob.AJUSTES > 8) and 14 or 16)), 1, C.gris)   -- (logros)   (antes)
    textoCentro("TU PROGRESO SE GUARDA SOLO", max(140, 46 + (#Lob.AJUSTES - 1) * ((#Lob.AJUSTES > 9) and 13 or ((#Lob.AJUSTES > 8) and 14 or 16))), 1, C.gris)   -- (4.0)
end

function Dib.ayudaControles()
    color(C.negro, 0.85); love.graphics.rectangle("fill", 0, 0, W, H)
    panel(6, 10, 188, 180, C.amarillo)
    textoCentro("CONTROLES", 16, 2, C.amarillo)
    local l = {
        {"MENU", C.cian}, {"L1 R1: PESTANAS  A: ACEPTAR  B: ATRAS", C.blanco}, {"START: JUGAR", C.blanco},
        {"MAPA", C.cian}, {"CRUCETA: ELEGIR  A: VIAJAR  B: MENU", C.blanco},
        {"VIAJE", C.cian}, {"CRUCETA: MOVER. LA NAVE DISPARA SOLA", C.blanco}, {"B: BOMBA  L1 R1 X: CAMBIAR ARMA", C.blanco},
        {"MINA", C.cian}, {"ABAJO O LADOS: CAVAR", C.blanco}, {"A O ARRIBA: VOLAR  B: DINAMITA", C.blanco},
        {"X: TELEPORTE  L1: BOTIQUIN  R1: BIDON", C.blanco},
        {"META: LLEGA AL NUCLEO DE CADA PLANETA", C.amarillo},
    }
    for k, s in ipairs(l) do textoCentro(s[1], 32 + (k - 1) * 10, 1, s[2]) end
    botones({{"A", "LISTO"}}, 176)
end

function Dib.cofreAbriendo()
    local c = G.cofre
    local R = RAREZAS[c.r]
    color(C.negro, min(0.85, c.t * 2)); love.graphics.rectangle("fill", 0, 0, W, H)
    textoCentro("COFRE " .. R.nombre, 20, 2, R.col)
    if not c.abierto then
        local dx = sin(c.t * 45) * min(3, c.t * 3)
        color(R.col, 0.15 + c.t * 0.3); love.graphics.circle("fill", 100, 92, 18 + c.t * 10)
        Dib.cofreDibujo(100, 96, R.col, 3, false, dx)
    else
        -- rayos que giran
        for k = 0, 11 do
            local a = k / 12 * 6.283 + tiempo * 0.8
            color(R.col, 0.25)
            love.graphics.polygon("fill", 100, 92, 100 + cos(a) * 90, 92 + sin(a) * 90, 100 + cos(a + 0.18) * 90, 92 + sin(a + 0.18) * 90)
        end
        Dib.cofreDibujo(100, 120, R.col, 3, true)
        local p = c.premio
        local sube = min(1, (c.t - 1.1) * 3)
        local iy = 92 - sube * 22
        if p.icono == "nave" then Dib.nave(100, iy, p.id, 3, false)
        elseif p.icono == "punta" then Dib.punta(100, iy, puntaInfo(p.id), 2)
        elseif p.icono == "arma" then
            for b = -1, 1 do color(ARMAS[p.id].col); love.graphics.rectangle("fill", 99 + b * 6, iy - 6 + abs(b) * 3, 2, 8) end
        elseif p.icono == "gema" then Dib.gema(100, iy, C.rosa, 8)
        elseif p.icono == "mejora" then
            color(C.verde); love.graphics.polygon("fill", 100, iy - 9, 109, iy, 104, iy, 104, iy + 8, 96, iy + 8, 96, iy, 91, iy)
        elseif p.icono == "objeto" then
            color(C.naranja); love.graphics.rectangle("fill", 92, iy - 6, 16, 12); color(C.rojo); love.graphics.rectangle("fill", 92, iy - 1, 16, 2)
        else
            for k = 0, 3 do color(C.amarillo); love.graphics.ellipse("fill", 100, iy + 6 - k * 4, 8, 3); color({0.7, 0.55, 0.1}); love.graphics.ellipse("line", 100, iy + 6 - k * 4, 8, 3) end
        end
        if c.t > 1.3 then
            panel(10, 140, 180, 34, R.col)
            if p.nuevo then texto("NUEVO!", 14, 143, 1, C.rojo) end
            textoCentro(p.txt, 145, 1, p.col)
            local l = envolver(p.sub, 170)
            for k = 1, min(2, #l) do textoCentro(l[k], 154 + (k - 1) * 8, 1, C.blanco) end
        end
        if c.t > 1.6 then botones({{"A", "GENIAL!"}}, 184) end
    end
    for _, pa in ipairs(parts) do
        color(pa.col, min(1, pa.vida * 3)); love.graphics.rectangle("fill", floor(pa.x), floor(pa.y), 2, 2)
    end
    if G.flash > 0 then color(C.blanco, G.flash); love.graphics.rectangle("fill", 0, 0, W, H) end
end

function Dib.titulo()
    color(C.fondo); love.graphics.rectangle("fill", 0, 0, W, H)
    ARTE.fondoEspacio(ARTE.TINTE_MENU, false)   -- ARTE: nebulosa de fondo
    Dib.estrellas(false)
    local tab = Lob.TABS[G.lob.tab]
    if tab == "JUGAR" then Dib.tabJugar()
    elseif tab == "COFRES" then Dib.tabCofres()
    elseif tab == "EQUIPO" then Dib.tabEquipo()
    elseif tab == "MEJORAS" then Dib.tabMejoras()
    else Dib.tabAjustes() end
    Dib.barraSuperior()
    Dib.barraInferior()
    if not G.cofre then Dib.avisos(140) end
    if G.lob.ayuda then Dib.ayudaControles() end
    if G.cofre then Dib.cofreAbriendo() end
end

function Dib.medallas()
    color(C.fondo); love.graphics.rectangle("fill", 0, 0, W, H)
    ARTE.fondoEspacio(ARTE.TINTE_MENU, false)   -- ARTE: nebulosa de fondo
    Dib.estrellas(false)
    textoCentro("MEDALLAS", 6, 2, C.amarillo)
    local n = 0
    for i, m in ipairs(MEDALLAS) do
        -- local y = 24 + (i - 1) * 9   (antes: no cabian mas de 17)
        local y = 24 + (i - 1) * min(9, floor(152 / #MEDALLAS))
        local tiene = save.medallas[i]
        if tiene then n = n + 1 end
        color(tiene and C.amarillo or C.oscuro); love.graphics.circle("fill", 14, y + 2, 3)
        if tiene then color(C.naranja); love.graphics.circle("fill", 14, y + 2, 1.5) end
        texto(m.nombre, 24, y, 1, tiene and C.blanco or C.gris)
    end
    textoCentro(n .. " DE " .. #MEDALLAS, 180, 1, C.cian)
    botones({{"B", "VOLVER"}}, 190)
end

local AYUDA_PAUSA = {
    mapa = {"CRUCETA: ELEGIR PLANETA", "A: VIAJAR O ATERRIZAR"},
    viaje = {"CRUCETA: MOVER. DISPARAS SOLO", "B: BOMBA   L1 R1 X: CAMBIAR ARMA"},
    mina = {"ABAJO/LADOS: CAVAR  A/ARRIBA: VOLAR", "B: DINAMITA  X: TELEPORTE  Y: ARMA", "L1: BOTIQUIN  R1: BIDON"},
}

function Dib.pausa()
    --[[ (antes) opciones sin panel y una flecha quieta
    color(C.negro, 0.6); love.graphics.rectangle("fill", 0, 0, W, H)
    panel(16, 44, 168, 132, C.amarillo)
    textoCentro("PAUSA", 52, 2, C.amarillo)
    for k, op in ipairs(PAUSA_OPS) do
        local s = op
        if op == "SONIDO" then s = "SONIDO: " .. (save.sonido and "SI" or "NO") end
        local y = 72 + (k - 1) * 12
        local sel = G.menu.pausa == k
        if sel then color(C.amarillo, 0.2); love.graphics.rectangle("fill", 40, y - 2, 120, 9); texto(">", 44, y, 1, C.amarillo) end
        textoCentro(s, y, 1, sel and C.amarillo or C.blanco)
    end
    local ay = AYUDA_PAUSA[G.pausaDe]
    if ay then for k, l in ipairs(ay) do textoCentro(l, 116 + (k - 1) * 9, 1, C.gris) end end
    botones({{"A", "ELEGIR"}, {"START", "SEGUIR"}}, 162)
    ]]
    -- (menu) PAUSA como el menu de EXCAVABOT: cada opcion en su panel, la elegida brilla y las flechas se mueven
    local lg = love.graphics
    color(C.negro, 0.6); lg.rectangle("fill", 0, 0, W, H)
    panel(16, 40, 168, 136, C.amarillo)
    color(C.negro, 0.45); lg.rectangle("fill", 20, 44, 160, 17)
    for i = 1, 5 do   -- PAUSA con letras que suben y bajan
        local ch = Taller.NV.PAUSA_L[i]
        local dy = floor(sin(tiempo * 3 + i) * 1.5)
        texto(ch, 81 + (i - 1) * 8 + 1, 47 + dy + 1, 2, C.negro, 0.6)
        texto(ch, 81 + (i - 1) * 8, 47 + dy, 2, C.amarillo)
    end
    local b = floor(tiempo * 4) % 2
    for k, op in ipairs(PAUSA_OPS) do
        local s = op
        if op == "SONIDO" then s = save.sonido and "SONIDO: SI" or "SONIDO: NO" end   -- textos fijos: sin basura
        if op == "LOGROS" then s = Taller.LG.textoMenu() end   -- (logros) "LOGROS  120 PM"
        if op == "FORJA" then s = Taller.V4.F.textoMenu() end   -- (4.0) "FORJA" o "FORJA !"
        -- local y = 66 + (k - 1) * 13   (antes)
        -- local y = 66 + (k - 1) * ((#PAUSA_OPS > 4) and 11 or 13)   -- (logros) 5 opciones: un poco mas juntas   (antes)
        local y = 66 + (k - 1) * ((#PAUSA_OPS > 5) and 10 or ((#PAUSA_OPS > 4) and 11 or 13))   -- (4.0) 6 opciones
        local sel = G.menu.pausa == k
        panel(36, y - 3, 128, 11, sel and C.amarillo or C.oscuro)
        if sel then
            color(C.amarillo, 0.15); lg.rectangle("fill", 37, y - 2, 126, 9)
            texto(">", 40 + b, y, 1, C.amarillo); texto("<", 157 - b, y, 1, C.amarillo)
        end
        textoCentro(s, y, 1, sel and C.amarillo or C.blanco)
    end
    local ay = AYUDA_PAUSA[G.pausaDe]
    -- if ay then for k, l in ipairs(ay) do textoCentro(l, 122 + (k - 1) * 9, 1, C.gris) end end   (antes)
    local ay0 = (#PAUSA_OPS > 5) and 126 or 122   -- (4.0) con 6 opciones la ayuda baja un poquito
    if ay then for k, l in ipairs(ay) do textoCentro(l, ay0 + (k - 1) * 8, 1, C.gris) end end
    botones(Taller.NV.BOT_PAUSA, 162)
end

-- =====================================================================
-- (ideas de Maximo) PLANETAS CORRUPTOS, EXPLOSIONES Y EL AGUJERO NEGRO
--  * Algunos planetas estan CORRUPTOS (morados): mas peligrosos pero mas ricos.
--    Rompe su NUCLEO para curarlo. Cada vez que viajas, la corrupcion puede
--    SALTAR a otro planeta. Si hay 3 o mas corruptos, el portal se bloquea.
--  * Si un planeta esta MUY CORRUPTO, al romper su nucleo empieza una CUENTA
--    REGRESIVA: sal a la superficie antes de 0 o explotas junto con el planeta.
--  * Desde el sector 3 aparece un AGUJERO NEGRO: una vez al mes te deja viajar
--    a OTRA GALAXIA (el viaje es muy largo). Cada galaxia paga +50%.
-- =====================================================================
Corr.LIMITE = 3
Corr.GALAXIAS = {"VIA MAXIMA", "ANDROMAX", "NEBULOSA ROJA", "OJO DE GATO", "REMOLINO", "CORAZON AZUL", "SOMBRERO", "ESPIRAL DORADA"}
function Corr.nombreGalaxia(g) g = g or save.galaxia or 1; return Corr.GALAXIAS[(g - 1) % #Corr.GALAXIAS + 1] .. ((g > #Corr.GALAXIAS) and (" " .. g) or "") end
function Corr.mes() return tonumber(os.date("%Y%m", Mapa.ahora())) or 0 end

function Corr.colorEstela()
    local e = ESTILO[save.estela or 0]
    if not e then return nil end
    if e.arcoiris then return ARCOIRIS[floor(tiempo * 12) % 6 + 1] end
    return e.col
end

-- el gorro sobre la cabeza del robot (x, y = esquina del robot)
function Corr.dibGorro(x, y, mira)
    local e = ESTILO[save.gorro or 0]
    if not e then return end
    local lg = love.graphics
    local hx = x + 1      -- la cabeza va de hx a hx+3
    local top = y - 2     -- arriba de la cabeza
    local function px(dx, dy, w, h, c, a) color(c, a); lg.rectangle("fill", hx + dx, top + dy, w or 1, h or 1) end
    local id = e.id
    if id == "gorra" then
        px(0, -2, 4, 2, C.rojo); px((mira > 0) and 3 or -1, -1, 2, 1, C.rojo); px(1, -2, 1, 1, C.blanco)
    elseif id == "antena" then
        px(0, -3, 1, 3, C.gris); px(3, -3, 1, 3, C.gris)
        local b = 0.6 + 0.4 * sin(tiempo * 6)
        px(0, -4, 1, 1, C.rojo, b); px(3, -4, 1, 1, C.verde, b)
    elseif id == "mono" then
        px(0, -2, 1, 2, C.rosa); px(1, -1, 2, 1, C.rosa); px(3, -2, 1, 2, C.rosa); px(1, -1, 2, 1, C.blanco, 0.4)
    elseif id == "cuernos" then
        px(-1, -2, 1, 2, C.rojo); px(-1, -3, 1, 1, C.rojo); px(4, -2, 1, 2, C.rojo); px(4, -3, 1, 1, C.rojo)
    elseif id == "mago" then
        px(-1, -1, 6, 1, C.azul); px(0, -3, 4, 2, C.azul); px(1, -5, 2, 2, C.azul); px(2, -6, 1, 1, C.azul)
        px(1, -3, 1, 1, C.amarillo, 0.6 + 0.4 * sin(tiempo * 5))
    elseif id == "corona" or id == "corrupta" then
        local c = (id == "corona") and C.amarillo or C.morado
        px(0, -2, 4, 2, c); px(0, -3, 1, 1, c); px(2, -3, 1, 1, c); px(3, -3, 1, 1, c)
        px(1, -1, 1, 1, (id == "corona") and C.rojo or C.verde)
        if id == "corrupta" then px(2, -4 - floor(tiempo * 3) % 3, 1, 1, C.morado, 0.6) end
    elseif id == "vikingo" then
        px(0, -2, 4, 2, C.gris); px(-1, -3, 1, 2, C.blanco); px(4, -3, 1, 2, C.blanco); px(0, -1, 4, 1, C.amarillo)
    elseif id == "aureola" then
        px(0, -4, 4, 1, C.amarillo, 0.7 + 0.3 * sin(tiempo * 4)); px(-1, -3, 1, 1, C.amarillo, 0.6); px(4, -3, 1, 1, C.amarillo, 0.6)
    end
end

-- nivel de corrupcion de un lugar del mapa: 0 limpio, 1 corrupto, 2 MUY corrupto
function Corr.nivel(i)
    local n = G.nodos[i]
    if not n or n.tipo ~= "planeta" or n.cometa or save.destruidos[i] then return 0 end
    return save.corr[i] or 0
end
function Corr.cuantos() local c = 0 for i = 1, #G.nodos do if Corr.nivel(i) > 0 then c = c + 1 end end return c end

function Corr.iniciarSector()
    save.corr, save.destruidos = {}, {}
    save.corrSector = save.sector
    local s = save.sector
    local cuantos = (s <= 1) and 0 or min(3, 1 + floor(s / 4))
    local g = love.math.newRandomGenerator(save.semilla * 13 + s * 101 + (save.galaxia or 1) * 7)
    local lista = {}
    for i, n in ipairs(G.nodos) do if n.tipo == "planeta" and not n.cometa then lista[#lista + 1] = i end end
    for k = 1, min(cuantos, #lista - 1) do
        local p = table.remove(lista, g:random(1, #lista))
        save.corr[p] = (k == 1 and s >= 3) and 2 or 1
    end
end

-- a donde saltaria la corrupcion de este planeta (el planeta limpio mas cercano)
function Corr.objetivo(i)
    local a = G.nodos[i]
    local mejor, md = nil, 1e9
    for k, n in ipairs(G.nodos) do
        if k ~= i and n.tipo == "planeta" and not n.cometa and not save.destruidos[k] and (save.corr[k] or 0) == 0 and not save.nucleos[k] then
            local d = (n.x - a.x) ^ 2 + (n.y - a.y) ^ 2
            if d < md then mejor, md = k, d end
        end
    end
    return mejor
end

-- cada viaje: la corrupcion puede saltar (o empeorar)
function Corr.saltar(dest)
    local fuentes = {}
    for i = 1, #G.nodos do if Corr.nivel(i) > 0 then fuentes[#fuentes + 1] = i end end
    if #fuentes == 0 or rnd() > 0.5 then return nil end
    local f = fuentes[rnd(1, #fuentes)]
    local o = Corr.objetivo(f)
    if o and o ~= dest then
        save.corr[o] = 1; minas[o] = nil
        return "LA CORRUPCION SALTO DE " .. G.nodos[f].nombre .. " A " .. G.nodos[o].nombre .. "!"
    elseif save.corr[f] == 1 and f ~= dest then
        save.corr[f] = 2; minas[f] = nil
        return G.nodos[f].nombre .. " AHORA ESTA MUY CORRUPTO! SI ROMPES SU NUCLEO VA A EXPLOTAR"
    end
    return nil
end

-- ---------------------------------------------------------------- la mina corrupta
local generarBase = Mina.generar
function Mina.generar(nodo)
    local lv = Corr.nivel(nodo.i)
    if lv == 0 or G.nodos[nodo.i] ~= nodo then return generarBase(nodo) end
    local P0 = PLANETAS[nodo.pt]
    local P = {}
    for k, v in pairs(P0) do P[k] = v end
    P.rico = min(0.6, P0.rico * 1.6 + 0.04 * lv)   -- mas minerales...
    P.bono = P0.bono + 12 * lv                     -- ...y mejores
    -- P.txt = (lv == 2) and "MUY CORRUPTO! SI ROMPES EL NUCLEO EXPLOTA" or "CORRUPTO: PELIGROSO PERO RICO"   (antes)
    P.txt = (lv == 2) and "MUY CORRUPTO! ROCA MUCHO MAS DURA. SI ROMPES EL NUCLEO EXPLOTA" or "CORRUPTO: PELIGROSO PERO RICO"
    PLANETAS[nodo.pt] = P
    local sec = save.sector
    save.sector = sec + 2 * lv                     -- mas bichos, como si fuera un sector mas lejano
    local ok, m = pcall(generarBase, nodo)
    save.sector = sec
    PLANETAS[nodo.pt] = P0
    if not ok then error(m) end
    m.corr = lv
    -- (idea de Maximo) MUY CORRUPTO: la roca se vuelve mas dura (la tierra es roca, la roca es roca dura...)
    if lv == 2 then
        local g = love.math.newRandomGenerator((nodo.semilla or 1) + 4242)
        for r = SUP + 6, m.prof - 2 do
            local fila = m.mapa[r]
            for c = 1, COLS do
                local ch = fila[c]
                if ch == "t" then fila[c] = "r"
                elseif ch == "r" then if g:random() < 0.75 then fila[c] = "p" end
                elseif ch == "p" and r > SUP + 25 then if g:random() < 0.5 then fila[c] = "d" end end
            end
        end
    end
    return m
end

local entrarBase = Mina.entrar
function Mina.entrar(i)
    G.boom = nil
    entrarBase(i)
    local lv = Corr.nivel(i)
    if lv > 0 and not save.nucleos[i] then
        avisar(G.nodos[i].nombre .. ((lv == 2) and ": MUY CORRUPTO! SI ROMPES EL NUCLEO TIENES QUE ESCAPAR ANTES DE QUE EXPLOTE"
            or ": PLANETA CORRUPTO! ROMPE SU NUCLEO PARA CURARLO"), C.morado, 4)
    end
end

-- se llama cuando rompes un nucleo
function Corr.nucleoRoto(cx, cy)
    local i = mina.nodo.i
    local lv = Corr.nivel(i)
    if lv == 0 then return end
    if lv == 1 then
        save.corr[i] = 0; mina.corr = 0
        save.curados = (save.curados or 0) + 1
        local premio = 1500 * save.sector
        save.dinero = save.dinero + premio; save.total = save.total + premio
        ganarLlaves(2, "CURASTE EL PLANETA! +$" .. (premio + 500 * save.sector) .. " Y")
        medalla("curar")
        chispazo(cx, cy, 30, {C.morado, C.blanco, C.verde})
    else
        local filas = Mina.filaNucleo() - SUP
        -- local seg = 20 + floor(filas * 0.3)   (antes)
        local seg = 15 + floor(filas * 0.3)   -- (idea de Maximo) mas hondo = mas tiempo; 50 m ~ 30 s
        local extra = 0
        if (save.reloj or 0) > 0 then save.reloj = save.reloj - 1; extra = 20 end
        G.boom = {t = seg + extra, total = seg + extra, beep = 0}
        avisar("EL PLANETA VA A EXPLOTAR! REGRESA ARRIBA ANTES DE QUE LLEGUE A 0!" .. ((extra > 0) and " TU RELOJ DIO +20 S" or ""), C.rojo, 4)
        sonar(SFX.alarma)
    end
    guardar()
end

function Corr.escapar()
    local i = mina.nodo.i
    G.boom = nil
    save.destruidos[i] = true; save.corr[i] = 0
    save.curados = (save.curados or 0) + 1
    local premio = 4000 * save.sector
    save.dinero = save.dinero + premio; save.total = save.total + premio
    local n = G.nodos[i]
    Mapa.entrar()
    G.explosionMapa = {x = n.x, y = n.y, t0 = tiempo}
    G.flash = 0.8
    sonar(SFX.boom)
    medalla("boom"); medalla("curar")
    ganarLlaves(4, "ESCAPASTE! EL PLANETA EXPLOTO Y SOLTO UN TESORO: +$" .. premio .. " Y")
    G.aviso.t = 5
    revisarMedallas()
    guardar()
end

function Corr.explotar()
    G.boom = {exp = 0}
    G.rescate = nil
    G.flash = 1
    sonar(SFX.boom)
end

function Corr.finExplosion()
    local i = mina.nodo.i
    G.boom = nil
    save.destruidos[i] = true; save.corr[i] = 0
    local asegurado = (save.seguro or 0) > 0 and cargaTotal() > 0
    if asegurado then save.seguro = save.seguro - 1 else save.carga = {} end
    local multa = floor(save.dinero * 0.1)
    save.dinero = save.dinero - multa
    local n = G.nodos[i]
    Mapa.entrar()
    G.explosionMapa = {x = n.x, y = n.y, t0 = tiempo}
    sonar(SFX.boom)
    avisar("EXPLOTASTE JUNTO CON EL PLANETA! " .. (asegurado and "TU SEGURO SALVO LA CARGA." or "PERDISTE TODA LA CARGA.")
        .. " ROBOT NUEVO: -$" .. multa, C.rojo, 5)
    guardar()
end

local actMinaBase = Mina.actualizar
function Mina.actualizar(dt)
    local b = G.boom
    if b and b.exp then
        b.exp = b.exp + dt
        G.temblor = 0.4
        if rnd() < 0.6 then chispazo(j.x + rnd(-90, 90), j.y + rnd(-70, 70), 8, {C.naranja, C.rojo, C.amarillo, C.morado}) end
        if b.exp > 1.8 then Corr.finExplosion() end
        return
    end
    if b and G.rescate then Corr.explotar(); return end
    actMinaBase(dt)
    b = G.boom
    if not b then return end
    if G.estado == "naveMenu" or metros() <= 0 then Corr.escapar(); return end
    b.t = b.t - dt
    G.temblor = max(G.temblor, 0.1 + 0.2 * (1 - b.t / b.total))
    b.beep = b.beep - dt
    if b.beep <= 0 then b.beep = (b.t < 10) and 0.5 or 1; sonar(SFX.alarma) end
    if rnd() < dt * 3 then chispazo(j.x + rnd(-80, 80), j.y + rnd(-60, 60), 4, {C.morado, C.rojo}) end
    if b.t <= 0 then Corr.explotar() end
end

local dibMinaBase = Dib.mina
function Dib.mina()
    dibMinaBase()
    local lg = love.graphics
    if mina and (mina.corr or 0) > 0 and not save.nucleos[mina.nodo.i] then
        color(C.morado, 0.10 + 0.04 * sin(tiempo * 2)); lg.rectangle("fill", G.camXi or 0, 0, W, H)
    end
    local b = G.boom
    if b and b.exp then
        color(C.blanco, max(0, 1 - b.exp * 0.6)); lg.rectangle("fill", G.camXi or 0, 0, W, H)
        color(C.naranja, min(0.7, b.exp * 0.5)); lg.rectangle("fill", G.camXi or 0, 0, W, H)
    elseif b then
        local a = 0.08 + 0.08 * sin(tiempo * ((b.t < 10) and 14 or 7))
        color(C.rojo, a); lg.rectangle("fill", G.camXi or 0, 0, W, H)
    end
end

local hudMinaBase = Dib.hudMina
function Dib.hudMina()
    hudMinaBase()
    local b = G.boom
    if b and not b.exp then
        local s = tostring(max(0, math.ceil(b.t)))
        local parp = floor(tiempo * ((b.t < 10) and 8 or 4)) % 2 == 0
        color(C.negro, 0.7); love.graphics.rectangle("fill", 40, 44, 120, 24)
        textoCentro("ESCAPA! SUBE A LA SUPERFICIE", 46, 1, parp and C.rojo or C.blanco)
        textoCentro(s, 55, 2, (b.t < 10) and C.rojo or C.amarillo)
    elseif mina and (mina.corr or 0) > 0 and not save.nucleos[mina.nodo.i] then
        local s = (mina.corr == 2) and "MUY CORRUPTO" or "CORRUPTO"
        color(C.negro, 0.5); love.graphics.rectangle("fill", 0, H - 17, textoAncho(s) + 4, 8)
        texto(s, 2, H - 15, 1, C.morado)
    end
end

-- ---------------------------------------------------------------- el mapa
local generarMapaBase = Mapa.generar
function Mapa.generar(s)
    generarMapaBase(s)
    if save.sector >= 3 then   -- el AGUJERO NEGRO: va antes del portal (el cometa siempre va al final)
        local cands = {{100, 147}, {62, 147}, {138, 147}, {100, 36}, {62, 36}, {138, 36}, {22, 147}, {22, 36}}
        local mejor, mejorD = cands[1], -1
        for _, c in ipairs(cands) do
            local d = 1e9
            for _, o in ipairs(G.nodos) do d = min(d, (o.x - c[1]) ^ 2 + (o.y - c[2]) ^ 2) end
            if d >= 24 * 24 then mejor = c; break end
            if d > mejorD then mejor, mejorD = c, d end
        end
        local ip
        for k, n in ipairs(G.nodos) do if n.tipo == "portal" then ip = k end end
        ip = ip or (#G.nodos + 1)
        table.insert(G.nodos, ip, {tipo = "agujero", x = mejor[1], y = mejor[2], nombre = "AGUJERO NEGRO", radio = 7})
        for k, n in ipairs(G.nodos) do n.i = k end
        if save.nodo > #G.nodos then save.nodo = 1 end
    end
    if save.corrSector ~= save.sector then Corr.iniciarSector() end
end

local aceptarBase = Mapa.aceptar
function Mapa.aceptar()
    local n = G.nodos[G.sel]
    if save.destruidos[G.sel] and n.tipo == "planeta" then
        sonar(SFX.no); avisar("ESE PLANETA EXPLOTO. YA NO EXISTE", C.gris, 2); return
    end
    if n.tipo == "portal" and Corr.cuantos() >= Corr.LIMITE then
        sonar(SFX.no)
        avisar("LA CORRUPCION BLOQUEO EL PORTAL! CURA PLANETAS CORRUPTOS: HAY " .. Corr.cuantos() .. ", TIENEN QUE SER MENOS DE " .. Corr.LIMITE, C.morado, 3.5)
        return
    end
    if n.tipo == "agujero" then
        if save.agujeroMes == Corr.mes() then
            sonar(SFX.no); avisar("EL AGUJERO NEGRO ESTA DORMIDO. SE ABRE OTRA VEZ EL PRIMER DIA DEL PROXIMO MES", C.morado, 3.5); return
        end
        V.empezar(G.sel)
        viaje.largo = 90
        viaje.agujero = true
        avisar("ENTRASTE AL AGUJERO NEGRO! EL VIAJE A OTRA GALAXIA ES MUY LARGO: AGUANTA!", C.morado, 4)
        return
    end
    aceptarBase()
end

local empezarViajeBase = V.empezar
function V.empezar(dest)
    empezarViajeBase(dest)
    local b = G.nodos[dest]
    if b and b.tipo ~= "agujero" then
        local msg = Corr.saltar(dest)
        if msg then avisar(msg, C.morado, 3.5) end
    end
end

local llegarBase = Mapa.llegar
function Mapa.llegar(i)
    local n = G.nodos[i]
    if n and n.tipo == "agujero" then Corr.otraGalaxia(); return end
    llegarBase(i)
end

function Corr.otraGalaxia()
    save.agujeroMes = Corr.mes()
    save.galaxia = (save.galaxia or 1) + 1
    medalla("galaxia")
    Mapa.siguienteSector()
    G.flash = 1
    avisar("LLEGASTE A LA GALAXIA " .. Corr.nombreGalaxia() .. "! LOS MINERALES VALEN +" .. ((save.galaxia - 1) * 50) .. "%", C.morado, 5)
    guardar()
end

local dibViajeBase = Dib.viaje
-- (idea de Maximo) DENTRO DEL AGUJERO NEGRO: fondo negro-morado y estrellas que se van al centro en espiral
function Corr.fondoAgujero()
    local lg = love.graphics
    color({0.03, 0.0, 0.06}); lg.rectangle("fill", 0, 0, W, H)
    for k = 6, 1, -1 do   -- anillos morados que palpitan
        color(C.morado, 0.05 + 0.02 * sin(tiempo * 2 + k))
        lg.circle("fill", 100, 100, 18 + k * 16 + 4 * sin(tiempo * 1.5 + k))
    end
    for k = 1, 70 do   -- estrellas que caen al centro dando vueltas
        local f = ((k * 0.137 + tiempo * 0.18) % 1)
        local r = 150 * (1 - f)
        local an = k * 2.399 + f * 6 + tiempo * 0.5
        local c = (k % 3 == 0) and C.rosa or ((k % 3 == 1) and C.morado or C.blanco)
        color(c, 0.25 + 0.6 * f)
        lg.rectangle("fill", floor(100 + cos(an) * r), floor(100 + sin(an) * r), (f > 0.7) and 1 or 2, 1)
    end
    color({0, 0, 0}); lg.circle("fill", 100, 100, 10 + 2 * sin(tiempo * 3))   -- el centro: negro total
    color(C.naranja, 0.5); lg.circle("line", 100, 100, 12 + 2 * sin(tiempo * 3))
end
function Dib.viaje()
    -- dibViajeBase()   (antes: con el fondo normal del espacio)
    if viaje and viaje.agujero then
        local fondoAntes, estrellasAntes, fondoC = ARTE.fondoEspacio, Dib.estrellas, C.fondo
        ARTE.fondoEspacio = function() Corr.fondoAgujero() end
        Dib.estrellas = function() end
        C.fondo = {0.03, 0.0, 0.06}
        local ok, err = pcall(dibViajeBase)
        ARTE.fondoEspacio, Dib.estrellas, C.fondo = fondoAntes, estrellasAntes, fondoC
        if not ok then error(err) end
    else
        dibViajeBase()
    end
    if viaje and viaje.agujero then   -- remolino del agujero negro alrededor de la pantalla
        local lg = love.graphics
        for k = 1, 24 do
            local an = tiempo * 2 + k * 0.2618
            local r = 92 + 6 * sin(tiempo * 3 + k)
            color((k % 2 == 0) and C.morado or C.naranja, 0.5)
            lg.rectangle("fill", floor(100 + cos(an) * r), floor(100 + sin(an) * r), 2, 2)
        end
        color(C.morado, 0.07); lg.rectangle("fill", 0, 0, W, H)
    end
end

function Corr.dibAgujero(n)
    local lg = love.graphics
    local dormido = save.agujeroMes == Corr.mes()
    local a = dormido and 0.45 or 1
    color(C.morado, 0.15 * a); lg.circle("fill", n.x, n.y, 12)
    for k = 0, 15 do   -- disco de gas girando
        local an = tiempo * (dormido and 0.6 or 2) + k * 0.3927
        local rx, ry = 11, 4
        local c = (k % 3 == 0) and C.amarillo or ((k % 3 == 1) and C.naranja or C.rosa)
        color(c, (sin(an) > 0 and 0.9 or 0.45) * a)
        lg.rectangle("fill", floor(n.x + cos(an) * rx), floor(n.y + sin(an) * ry), 1, 1)
    end
    color(C.negro); lg.circle("fill", n.x, n.y, 5)
    color(C.morado, 0.8 * a); lg.circle("line", n.x, n.y, 5.5)
end

function Corr.panelAgujero(s)
    texto("AGUJERO NEGRO", 7, 160, 1, C.morado)
    if save.agujeroMes == Corr.mes() then
        texto("DORMIDO: SE ABRE EL PROXIMO MES", 7, 168, 1, C.gris)
    else
        texto("ABIERTO! 1 VIAJE POR MES A OTRA GALAXIA", 7, 168, 1, C.amarillo)
    end
    texto("EL VIAJE ES MUY LARGO. GALAXIA " .. (save.galaxia or 1), 7, 176, 1, C.gris)
end

local dibMapaBase = Dib.mapa
function Dib.mapa()
    dibMapaBase()
    local lg = love.graphics
    for i, n in ipairs(G.nodos) do
        if n.tipo == "planeta" and not n.cometa and save.destruidos[i] then
            color(C.fondo); lg.circle("fill", n.x, n.y, (n.radio or 6) + 1)
            for k = 0, 9 do
                local an = k * 0.628 + tiempo * 0.2
                local r = (n.radio or 6) * (0.5 + (k % 3) * 0.3)
                color((k % 2 == 0) and C.gris or C.naranja, 0.8)
                lg.rectangle("fill", floor(n.x + cos(an) * r), floor(n.y + sin(an) * r), 1, 1)
            end
        else
            local lv = Corr.nivel(i)
            if lv > 0 then
                local r = (n.radio or 6) + 2 + sin(tiempo * 4) * 0.8
                color((lv == 2) and C.rojo or C.morado, 0.85); lg.circle("line", n.x, n.y, r)
                color(C.morado, 0.25); lg.circle("fill", n.x, n.y, (n.radio or 6))
                for k = 0, 3 do   -- grietas que brillan
                    local an = k * 1.5708 + 0.6
                    color(C.morado, 0.6 + 0.4 * sin(tiempo * 5 + k))
                    lg.rectangle("fill", floor(n.x + cos(an) * (n.radio - 2)), floor(n.y + sin(an) * (n.radio - 2)), 1, 1)
                end
                if lv == 2 then texto("!!", n.x - 3, n.y - n.radio - 9, 1, (floor(tiempo * 4) % 2 == 0) and C.rojo or C.morado) end
                local o = Corr.objetivo(i)   -- linea de a donde va a saltar
                if o then
                    local b = G.nodos[o]
                    local d = sqrt((b.x - n.x) ^ 2 + (b.y - n.y) ^ 2)
                    local pasos = floor(d / 4)
                    for k = 2, pasos - 2 do
                        if (k + floor(tiempo * 4)) % 3 == 0 then
                            local p = k / pasos
                            color(C.morado, 0.55); lg.rectangle("fill", floor(n.x + (b.x - n.x) * p), floor(n.y + (b.y - n.y) * p), 1, 1)
                        end
                    end
                end
            end
            if n.tipo == "portal" and Corr.cuantos() >= Corr.LIMITE then
                texto("BLOQUEADO", n.x - 18, n.y - 16, 1, C.morado)
            end
        end
    end
    local e = G.explosionMapa
    if e then
        local t = tiempo - e.t0
        if t > 2.5 then G.explosionMapa = nil
        else
            for k = 0, 2 do
                local r = t * 30 - k * 6
                if r > 0 then color(({C.blanco, C.naranja, C.morado})[k + 1], max(0, 1 - t / 2.5)); lg.circle("line", e.x, e.y, r) end
            end
        end
    end
    -- datos del planeta elegido
    local s = G.nodos[G.sel]
    if s and s.tipo == "planeta" and not s.cometa then
        local lv = Corr.nivel(G.sel)
        local x0 = 7 + textoAncho(s.nombre) + 6
        if save.destruidos[G.sel] then
            color(C.panel); lg.rectangle("fill", x0 - 2, 159, 194 - x0, 7)
            texto("EXPLOTO!", x0, 160, 1, C.naranja)
        elseif lv > 0 then
            color(C.panel); lg.rectangle("fill", x0 - 2, 159, 194 - x0, 7)
            texto((lv == 2) and "MUY CORRUPTO: EXPLOTA" or "CORRUPTO: CURALO", x0, 160, 1, (lv == 2) and C.rojo or C.morado)
        end
    end
    local c = Corr.cuantos()
    if c > 0 then
        local t = "CORRUPTOS " .. c .. "/" .. Corr.LIMITE
        color(C.negro, 0.6); lg.rectangle("fill", W - textoAncho(t) - 4, 146, textoAncho(t) + 4, 8)
        texto(t, W - textoAncho(t) - 2, 147, 1, (c >= Corr.LIMITE) and C.rojo or C.morado)
    end
end

local function dibujarEscena(e)
    if e == "titulo" then Dib.titulo()
    elseif e == "medallas" then Dib.medallas()
    elseif e == "mapa" then Dib.mapa()
    elseif e == "viaje" then Dib.viaje()
    elseif e == "mina" or e == "naveMenu" then
        Dib.mina(); Dib.hudMina()
        if e == "naveMenu" then Dib.naveMenu() end
    elseif e == "tienda" then Dib.tienda()
    elseif e == "taller" then Dib.mina(); Dib.hudMina(); Taller.dibujar()   -- (idea de Maximo)
    end
end

function love.draw()
    love.graphics.setCanvas(canvas)
    love.graphics.clear(C.fondo[1], C.fondo[2], C.fondo[3], 1)
    if G.estado == "pausa" then
        dibujarEscena(G.pausaDe)
        Dib.pausa()
    else
        dibujarEscena(G.estado)
    end
    love.graphics.setCanvas()
    love.graphics.clear(0, 0, 0, 1)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(canvas, offX, offY, 0, escala, escala)
end

-- =====================================================================
-- (ideas de Maximo) PLANETAS GIGANTES Y PUESTOS DE AVANZADA
--  * Desde el sector 2, en cada sector hay un PLANETA GIGANTE (desde el 6, dos):
--    su nucleo esta de 500 a 1000 metros. Mientras mas hondo, la roca es mas dura:
--    roca dura, roca negra y hasta abajo ROCA DE MAGMA (fuerza 7). Hay que mejorar el taladro.
--  * PUESTO DE AVANZADA (objeto de la tienda): en la mina, START > PUESTO DE AVANZADA.
--    Se arma en 2 minutos (aunque apagues la consola). Ya listo: al tocarlo vendes,
--    llenas gasolina y vida, como en tu nave. Hasta 3 por planeta.
-- =====================================================================
Gig.MIN, Gig.MAX = 500, 1000
Puesto.TARDA = 120        -- segundos para armarlo (2 minutos)
Puesto.MAX = 3            -- puestos por planeta

Gig.generarMapaGig = Mapa.generar
function Mapa.generar(s)
    Gig.generarMapaGig(s)
    s = save.sector
    if s < 2 then return end
    local g = love.math.newRandomGenerator(save.semilla * 7 + s * 31 + (save.galaxia or 1) * 3 + 5)
    local lista = {}
    for i, n in ipairs(G.nodos) do
        if n.tipo == "planeta" and not n.cometa and B(n.pt) ~= 5 then lista[#lista + 1] = i end
    end
    local cuantos = (s >= 6) and 2 or 1
    local tope = min(Gig.MAX, Gig.MIN + (s - 1) * 70)
    for k = 1, min(cuantos, #lista) do
        local n = G.nodos[table.remove(lista, g:random(1, #lista))]
        n.gigante = true
        n.prof = g:random(Gig.MIN / 10, tope / 10) * 10
        n.radio = 11
    end
end

-- la roca se pone mas dura mientras mas hondo
Gig.generarMinaGig = Mina.generar
function Mina.generar(nodo)
    local m = Gig.generarMinaGig(nodo)
    if not nodo.gigante then return m end
    local g = love.math.newRandomGenerator(nodo.semilla + 777)
    local mapa = m.mapa
    for r = SUP + 120, m.prof - 7 do
        local d = r - SUP
        local f = min(0.7, (d - 120) / 700)
        local fila = mapa[r]
        for c = 1, COLS do
            local ch = fila[c]
            local x = g:random()
            if ch == "t" and x < f then fila[c] = "r"
            elseif ch == "r" and x < f * 0.8 then fila[c] = "p"
            elseif ch == "p" and d >= 350 and x < f * 0.7 then fila[c] = "d" end
            ch = fila[c]
            if (ch == "d" or ch == "p") and d >= 600 and g:random() < min(0.6, (d - 600) / 500) then fila[c] = "x" end
        end
    end
    return m
end

Gig.entrarGig = Mina.entrar
function Mina.entrar(i)
    Gig.entrarGig(i)
    local n = G.nodos[i]
    if n and n.gigante and not save.nucleos[i] and (mina.corr or 0) == 0 then
        avisar("PLANETA GIGANTE! EL NUCLEO ESTA A " .. (Mina.filaNucleo() - SUP) .. " M. ABAJO LA ROCA ES MAS DURA", C.naranja, 4.5)
    end
    Puesto.revisarSector()
end

-- ---------------------------------------------------------------- puestos
function Puesto.revisarSector()
    local clave = save.sector * 100 + (save.galaxia or 1)
    if save.puestosDe ~= clave then save.puestos = {}; save.puestosDe = clave end
end

function Puesto.deAqui()
    local r = {}
    if not mina then return r end
    for _, q in ipairs(save.puestos) do if q.i == mina.nodo.i then r[#r + 1] = q end end
    return r
end

function Puesto.poner()
    if G.pausaDe ~= "mina" then avisar("EL PUESTO SE ARMA DENTRO DE LA MINA", C.gris, 2); sonar(SFX.no); return end
    G.estado = "mina"
    if (save.puesto or 0) <= 0 then avisar("NO TIENES PUESTO DE AVANZADA. COMPRALO EN LA TIENDA", C.gris, 2.5); sonar(SFX.no); return end
    if G.boom then avisar("NO HAY TIEMPO! ESCAPA", C.rojo, 1.5); sonar(SFX.no); return end
    if metros() < 5 then avisar("ARMALO MAS ABAJO: AQUI ARRIBA YA ESTA TU NAVE", C.gris, 2); sonar(SFX.no); return end
    Puesto.revisarSector()
    local aqui = Puesto.deAqui()
    if #aqui >= Puesto.MAX then avisar("YA TIENES " .. Puesto.MAX .. " PUESTOS EN ESTE PLANETA", C.gris, 2); sonar(SFX.no); return end
    local c = floor((j.x + 3) / T) + 1
    local r = floor((j.y + j.h - 1) / T) + 1
    if not j.suelo or letra(c, r) ~= "." or not solido(c, r + 1) then
        avisar("PARATE EN EL PISO, EN UN LUGAR VACIO", C.gris, 2); sonar(SFX.no); return
    end
    for _, q in ipairs(aqui) do
        if abs(q.c - c) <= 2 and abs(q.r - r) <= 2 then avisar("AQUI YA HAY UN PUESTO", C.gris, 1.5); sonar(SFX.no); return end
    end
    save.puesto = save.puesto - 1
    save.puestos[#save.puestos + 1] = {i = mina.nodo.i, c = c, r = r, fin = os.time() + Puesto.TARDA}
    j.enPuesto = true
    sonar(SFX.compra)
    chispazo((c - 1) * T + 4, (r - 1) * T + 4, 16, {C.amarillo, C.naranja, C.blanco})
    avisar("ARMANDO EL PUESTO DE AVANZADA... ESTARA LISTO EN 2 MINUTOS", C.amarillo, 3)
    guardar()
end

function Puesto.falta(q) return max(0, q.fin - os.time()) end
function Puesto.reloj(seg) return floor(seg / 60) .. ":" .. string.format("%02d", seg % 60) end

Gig.actMinaGig = Mina.actualizar
function Mina.actualizar(dt)
    Gig.actMinaGig(dt)
    if G.estado ~= "mina" or G.rescate or not mina then return end
    local cerca = false
    for _, q in ipairs(Puesto.deAqui()) do
        local listo = Puesto.falta(q) <= 0
        if listo and q.armando then
            q.armando = nil
            sonar(SFX.gema)
            avisar("TU PUESTO DE AVANZADA ESTA LISTO!", C.verde, 3)
            chispazo((q.c - 1) * T + 4, (q.r - 1) * T, 20, {C.verde, C.amarillo, C.blanco})
        elseif not listo then q.armando = true end
        local px, py = (q.c - 1) * T + 4, q.r * T
        if listo and abs(j.x + 3 - px) < 7 and abs(j.y + j.h - py) < 3 then cerca = true end
    end
    if cerca and not j.enPuesto and not G.boom then
        j.enPuesto = true
        Mina.abrirNave()
    elseif not cerca then j.enPuesto = false end
end

function Puesto.dibujar(q, cam)
    local lg = love.graphics
    local x, yb = (q.c - 1) * T - 2, q.r * T - cam   -- yb: el piso
    if yb < -20 or yb > H + 4 then return end
    local falta = Puesto.falta(q)
    -- base
    color({0.35, 0.35, 0.42}); lg.rectangle("fill", x, yb - 2, 12, 2)
    if falta > 0 then
        -- andamios mientras se arma
        local p = 1 - falta / Puesto.TARDA
        local alto = 2 + floor(9 * p)
        color({0.85, 0.6, 0.2}); lg.rectangle("fill", x + 1, yb - 2 - alto, 1, alto); lg.rectangle("fill", x + 10, yb - 2 - alto, 1, alto)
        for k = 0, alto - 1, 3 do lg.rectangle("fill", x + 1, yb - 3 - k, 10, 1) end
        color({0.5, 0.55, 0.65}); lg.rectangle("fill", x + 3, yb - 2 - floor(alto * 0.7), 6, floor(alto * 0.7))
        if floor(tiempo * 6) % 2 == 0 then chispazo(x + 3 + rnd(0, 6), yb - 2 - alto, 1, {C.amarillo, C.blanco}) end
        -- barra y tiempo
        color(C.negro, 0.7); lg.rectangle("fill", x - 6, yb - 22, 24, 9)
        color(C.amarillo); lg.rectangle("fill", x - 5, yb - 15, floor(22 * p), 1)
        texto(Puesto.reloj(falta), x + 6 - textoAncho(Puesto.reloj(falta)) / 2, yb - 21, 1, C.amarillo)
    else
        -- casita con antena y luz
        color({0.55, 0.6, 0.72}); lg.rectangle("fill", x + 1, yb - 9, 10, 7)
        color({0.35, 0.4, 0.5}); lg.rectangle("fill", x, yb - 10, 12, 2)
        color(C.cian, 0.9); lg.rectangle("fill", x + 3, yb - 7, 2, 2); lg.rectangle("fill", x + 7, yb - 7, 2, 2)
        color({0.3, 0.3, 0.35}); lg.rectangle("fill", x + 5, yb - 6, 2, 4)
        color(C.gris); lg.rectangle("fill", x + 9, yb - 15, 1, 5)
        local on = floor(tiempo * 2) % 2 == 0
        color(on and C.verde or C.oscuro); lg.rectangle("fill", x + 8, yb - 16, 3, 2)
        if on then color(C.verde, 0.25); lg.circle("fill", x + 9.5, yb - 15, 4) end
    end
end

Gig.dibMinaGig = Dib.mina
function Dib.mina()
    Gig.dibMinaGig()
    local cam = floor(G.camY + 0.5)
    for _, q in ipairs(Puesto.deAqui()) do Puesto.dibujar(q, cam) end
end

Gig.hudMinaGig = Dib.hudMina
function Dib.hudMina()
    Gig.hudMinaGig()
    local y = H - 25
    for _, q in ipairs(Puesto.deAqui()) do
        local f = Puesto.falta(q)
        if f > 0 then
            local s = "PUESTO " .. Puesto.reloj(f)
            color(C.negro, 0.5); love.graphics.rectangle("fill", 0, y - 1, textoAncho(s) + 4, 8)
            texto(s, 2, y, 1, C.amarillo)
            y = y - 8
        end
    end
end

Gig.dibMapaGig = Dib.mapa
function Dib.mapa()
    Gig.dibMapaGig()
    for _, n in ipairs(G.nodos or {}) do
        if n.gigante then
            local s = "GIGANTE " .. n.prof .. "M"
            local w = textoAncho(s)
            local x = max(1, min(W - w - 1, n.x - w / 2))
            local y = n.y + n.radio + 3
            if y > 148 then y = n.y - n.radio - 9 end
            color(C.negro, 0.55); love.graphics.rectangle("fill", x - 1, y - 1, w + 2, 7)
            texto(s, x, y, 1, (floor(tiempo * 2) % 2 == 0) and C.naranja or C.amarillo)
        end
    end
end

-- =====================================================================
-- (ideas de Maximo) 10 MINERALES NUEVOS Y EL TALLER DE TALADROS
--  * Cada taladro se fabrica con UN solo mineral. Mientras mas raro, mas fuerte.
--  * Al vender en tu nave (o en un puesto), lo que falta para un taladro mas fuerte
--    que el tuyo se GUARDA solo para el TALLER.
--  * TALLER: en el menu de tu nave. A fabrica el taladro. Siempre usas el mas fuerte.
-- =====================================================================
Taller.TAL = {   -- [mineral] = cuantos se necesitan y la FUERZA del taladro
    {cant = 20, f = 1}, {cant = 20, f = 2}, {cant = 15, f = 3}, {cant = 15, f = 4}, {cant = 12, f = 5},
    {cant = 12, f = 6}, {cant = 10, f = 7}, {cant = 10, f = 8}, {cant = 8, f = 9}, {cant = 8, f = 10},
    {cant = 8, f = 11}, {cant = 8, f = 12}, {cant = 6, f = 13}, {cant = 6, f = 14}, {cant = 5, f = 15},   -- magmita..prismita
    {cant = 10, f = 11}, {cant = 8, f = 12}, {cant = 6, f = 13}, {cant = 10, f = 11}, {cant = 3, f = 16},  -- verdelio..coronita
}
Taller.FILAS = 11
-- despues del nivel 8 el taladro de la tienda cava 1% mas rapido por nivel
function Taller.rapidez() return 1 + max(0, (save.taladro or 1) - 8) * 0.01 end
-- en la tienda se ve la rapidez del taladro
Taller.infoBase = S.info
function S.info(tab, i)
    local a, b, c, d = Taller.infoBase(tab, i)
    if tab == "MEJORAS" and MEJORAS[i].id == "taladro" and save.taladro >= 8 then
        local nv = save.taladro
        local m = MEJORAS[i]
        local function txt(lv) return "FUERZA " .. m.val[lv] .. " Y RAPIDEZ +" .. (lv - 8) .. "%" end
        c = "CAVA MAS RAPIDO Y ROMPE ROCAS MAS DURAS. AHORA: " .. txt(nv)
        if nv < #m.val then c = c .. "  SIGUIENTE: " .. txt(nv + 1) end
    end
    return a, b, c, d
end

-- la fuerza de tu taladro: el de la tienda o el mas fuerte que fabricaste
function Taller.base()
    -- local b = save.taladro or 1   (antes)
    local b = valorDe("taladro") or 1   -- (nivel 100) la tienda da fuerza hasta 14
    for i, t in ipairs(Taller.TAL) do if save.fab and save.fab[i] and t.f > b then b = t.f end end
    return b
end

function Taller.guardar(i, n)
    local t = Taller.TAL[i]
    if not t or n <= 0 or save.fab[i] or t.f <= Taller.base() then return 0 end
    local falta = t.cant - (save.almacen[i] or 0)
    local g = max(0, min(n, falta))
    save.almacen[i] = (save.almacen[i] or 0) + g
    return g
end

-- donde salen los minerales nuevos
Taller.generarBase = Mina.generar
function Mina.generar(nodo)
    local m = Taller.generarBase(nodo)
    Taller.ponerMinerales(m, nodo)
    return m
end

function Taller.ponerMinerales(m, nodo)
    local P = m.p or {}
    local nom = P.nombre or ""
    local g = love.math.newRandomGenerator((nodo.semilla or 1) + 4242)
    local hondo = m.prof - SUP
    local nucleo = Mina.filaNucleo and (m.prof - 3 - SUP) or hondo
    local puestos = 0
    for r = SUP + 3, m.prof - 7 do
        local d = r - SUP
        local fila = m.mapa[r]
        for c = 1, COLS do
            local ch = fila[c]
            if ch == "t" or ch == "r" or ch == "p" or ch == "d" or ch == "x" or ch == "h" then
                local x = g:random()
                local nuevo
                if d >= 500 and x < 0.010 then nuevo = 11                                       -- MAGMITA
                elseif d >= 600 and x < 0.018 then nuevo = 12                                   -- CRIOLITO
                elseif d >= 700 and x < 0.025 then nuevo = 13                                   -- RAYONITA
                elseif d >= 800 and x < 0.031 then nuevo = 14                                   -- OSCURIO
                elseif nodo.prof and nodo.prof >= 900 and d >= nucleo - 60 and x < 0.045 then nuevo = 15   -- PRISMITA
                elseif d >= 400 and x < 0.006 then nuevo = 17                                   -- TITANIO
                elseif (nom == "SELVA" or nom == "TOXICO") and d >= 20 and x < 0.012 then nuevo = 16   -- VERDELIO
                elseif (m.corr or 0) > 0 and d >= 30 and x < 0.012 then nuevo = 18              -- SANGRITA
                elseif (nom == "HIELO" or nom == "TUNDRA") and d >= 40 and x < 0.012 then nuevo = 19   -- NUBELIO
                end
                if nuevo then fila[c] = MINCH[nuevo]; puestos = puestos + 1 end
            end
        end
    end
    if puestos > 0 then
        local total = 0
        for r = SUP, m.prof do for c = 1, COLS do local q = CUADRO[m.mapa[r][c]]; if q and q.mineral then total = total + 1 end end end
        m.minTotal = max(1, total)
    end
end

-- ---------------------------------------------------------------- el menu del TALLER
function Taller.abrir()
    G.estado = "taller"
    G.menu.taller = G.menu.taller or 1
    G.menu.tallerScroll = G.menu.tallerScroll or 0
    sonar(SFX.menu)
end

function Taller.accion(a)
    local n = #Taller.TAL
    local m = G.menu
    if a == "arriba" then m.taller = (m.taller - 2) % n + 1; sonar(SFX.menu)
    elseif a == "abajo" then m.taller = m.taller % n + 1; sonar(SFX.menu)
    elseif a == "aceptar" then Taller.fabricar(m.taller)
    elseif a == "atras" or a == "start" then G.estado = "naveMenu"; sonar(SFX.menu) end
    if m.taller <= m.tallerScroll then m.tallerScroll = m.taller - 1 end
    if m.taller > m.tallerScroll + Taller.FILAS then m.tallerScroll = m.taller - Taller.FILAS end
end

function Taller.encontrarHorno(donde)
    if save.horno then return end
    save.horno = true
    sonar(SFX.raro)
    G.flash = 0.5
    avisar(((donde == "nucleo") and "EL NUCLEO GIGANTE TENIA UN HORNO" or "LA CAJA TENIA UN HORNO") .. " ESTELAR! YA PUEDES FABRICAR TALADROS EN EL TALLER", C.naranja, 5)
    guardar()
end

function Taller.fabricar(i)
    local t = Taller.TAL[i]
    local nombre = MIN[i].nombre
    if not save.horno then
        avisar("NECESITAS UN HORNO ESTELAR. ESTA EN EL NUCLEO DE LOS PLANETAS GIGANTES O, MUY RARA VEZ, EN LAS CAJAS", C.naranja, 4); sonar(SFX.no); return
    end
    if save.fab[i] then avisar("YA TIENES EL TALADRO DE " .. nombre, C.gris, 1.5); sonar(SFX.no); return end
    local tiene = save.almacen[i] or 0
    if tiene < t.cant then
        avisar("TE FALTAN " .. (t.cant - tiene) .. " DE " .. nombre .. ". SE GUARDAN SOLOS AL VENDER", C.rojo, 2.5); sonar(SFX.no); return
    end
    local antes = Taller.base()
    save.almacen[i] = tiene - t.cant
    save.fab[i] = true
    sonar(SFX.compra)
    if t.f > antes then avisar("FABRICASTE EL TALADRO DE " .. nombre .. "! AHORA TU FUERZA ES " .. t.f, C.verde, 3)
    else avisar("FABRICASTE EL TALADRO DE " .. nombre .. " - FUERZA " .. t.f, C.verde, 2.5) end
    guardar()
end

function Taller.dibujar()
    local lg = love.graphics
    color(C.negro, 0.6); lg.rectangle("fill", 0, 0, W, H)
    panel(4, 8, 192, 178, C.naranja)
    textoCentro("TALLER DE TALADROS", 13, 1, C.naranja)
    textoCentro("FUERZA DE TU TALADRO: " .. Taller.base(), 22, 1, C.blanco)
    -- el HORNO (dibujito arriba a la derecha)
    local hx, hy = 176, 11
    color(save.horno and {0.45, 0.4, 0.42} or C.oscuro); lg.rectangle("fill", hx, hy, 14, 14)
    color(save.horno and ((floor(tiempo * 6) % 2 == 0) and C.naranja or C.amarillo) or C.negro); lg.rectangle("fill", hx + 3, hy + 6, 8, 6)
    color(C.gris); lg.rectangle("fill", hx + 10, hy - 3, 3, 4)
    local m = G.menu
    for k = 1, Taller.FILAS do
        local i = m.tallerScroll + k
        local t = Taller.TAL[i]
        if t then
            local y = 33 + (k - 1) * 11
            local sel = (i == m.taller)
            if sel then color(C.naranja, 0.22); lg.rectangle("fill", 7, y - 2, 186, 10); texto(">", 8, y, 1, C.naranja) end
            local mc = MIN[i].col
            -- el taladro del color de su mineral
            color(mc); lg.polygon("fill", 15, y, 21, y, 18, y + 6)
            color(C.gris); lg.rectangle("fill", 16, y - 1, 4, 2)
            texto(MIN[i].nombre, 25, y, 1, mc)
            texto("F" .. t.f, 92, y, 1, C.blanco)
            local estado, col
            local tiene = save.almacen[i] or 0
            if save.fab[i] then estado, col = "HECHO", C.verde
            elseif i == 20 and tiene == 0 then estado, col = "ROBOT", C.gris
            elseif tiene >= t.cant then estado, col = "LISTO!", (floor(tiempo * 4) % 2 == 0) and C.amarillo or C.blanco
            else estado, col = tiene .. "/" .. t.cant, (t.f > Taller.base()) and C.cian or C.gris end
            texto(estado, 192 - textoAncho(estado), y, 1, col)
        end
    end
    -- flechitas si hay mas
    if m.tallerScroll > 0 then textoCentro("^", 152, 1, C.gris) end
    local i = m.taller
    local t = Taller.TAL[i]
    local ayuda
    if not save.horno then ayuda = "NECESITAS EL HORNO ESTELAR: NUCLEO GIGANTE"
    elseif save.fab[i] then ayuda = "YA LO TIENES"
    elseif i == 20 then ayuda = "CADA ROBOT EXCAVADOR SUELTA 1 CORONITA"
    elseif t.f <= Taller.base() then ayuda = "TU TALADRO YA ES IGUAL O MAS FUERTE"
    else ayuda = "JUNTA " .. t.cant .. " DE " .. MIN[i].nombre .. ": SE GUARDAN AL VENDER" end
    textoCentro(ayuda, 160, 1, C.gris)
    botones({{"A", "FABRICAR"}, {"B", "SALIR"}}, 172)
end

-- =====================================================================
-- (idea de Maximo) EL ROBOT EXCAVADOR ANTIGUO
--  * Vive en una sala grande justo arriba del NUCLEO de los PLANETAS GIGANTES.
--  * El piso de la sala no se rompe: tienes que vencerlo para bajar al nucleo.
--  * Para pegarle: cae encima de su CRISTAL (el de arriba) o explotale DINAMITA cerca.
--  * Ataques: camina hacia ti, y con su taladro hace caer piedras del techo.
--  * Al vencerlo suelta 1 CORONITA: para el mejor taladro del TALLER necesitas vencer a 3 robots.
-- =====================================================================
Gig.R = {ALTO = 10, W = 34, H = 26}
local R = Gig.R   -- (antes no existia) un solo local nuevo

function R.clave(nodo) return (save.galaxia or 1) .. ":" .. save.sector .. ":" .. nodo.i end
function R.vencido(nodo) return (save.robots or ""):find(";" .. R.clave(nodo) .. ";", 1, true) ~= nil end

R.generarBase = Mina.generar
function Mina.generar(nodo)
    local m = R.generarBase(nodo)
    if nodo.gigante and not save.nucleos[nodo.i] and not R.vencido(nodo) then
        local piso = m.prof - 7                      -- fila del piso que no se rompe
        local a0 = piso - R.ALTO                     -- techo de la sala
        for r = a0, piso - 1 do for c = 2, COLS - 1 do m.mapa[r][c] = "." end end
        for c = 1, COLS do m.mapa[piso][c] = "b" end
        -- sin bichos en la sala
        for k = #m.bichos, 1, -1 do
            local b = m.bichos[k]
            if b.y >= (a0 - 2) * T and b.y <= piso * T then quitar(m.bichos, k) end
        end
        m.robot = {x = COLS * T / 2 - R.W / 2, y = (piso - 1) * T - R.H, piso = piso, a0 = a0, hp = 0, max = 0,
        -- (antes) m.robot = {x = W / 2 - R.W / 2, y = (piso - 1) * T - R.H, piso = piso, a0 = a0, hp = 0, max = 0,
            estado = "dormido", t = 0, vx = 0, golpe = 0, inv = 0, ataque = 3, piedras = {}, dir = 1}
        local hp = 8 + floor(save.sector / 3)
        m.robot.hp, m.robot.max = hp, hp
    end
    return m
end

function R.danarRobot(b, n, x, y)
    if b.inv > 0 or b.hp <= 0 then return end
    b.hp = b.hp - n
    b.golpe, b.inv = 0.25, 0.5
    sonar(SFX.golpe)
    G.temblor = 0.2
    chispazo(x, y, 14, {C.cian, C.blanco, C.amarillo})
    flotar("-" .. n, x - 4, y - 10, C.amarillo)
    if b.hp <= 0 then R.ganar(b) end
end

function R.ganar(b)
    b.estado = "roto"
    b.t = 0
    local cc = math.ceil(COLS / 2)
    -- se abre el piso hacia el nucleo
    for c = cc - 1, cc + 1 do mina.mapa[b.piso][c] = "." end
    -- (antes: 3 coronitas) idea de Maximo: suelta POQUITA, solo 1, para que sea un reto
    local c0 = floor((b.x + R.W / 2) / T) + 1
    for k, dc in ipairs({4}) do
        local c = max(2, min(COLS - 1, c0 + dc))
        if c >= cc - 1 and c <= cc + 1 then c = cc + 3 end
        mina.mapa[b.piso - 1][c] = MINCH[20]
    end
    local premio = 3000 * save.sector
    save.dinero = save.dinero + premio
    save.total = save.total + premio
    save.robots = (save.robots or ";") .. R.clave(mina.nodo) .. ";"
    save.robotsVencidos = (save.robotsVencidos or 0) + 1
    sonar(SFX.boom)
    G.temblor = 0.8
    G.flash = 0.5
    chispazo(b.x + R.W / 2, b.y + R.H / 2, 40, {C.naranja, C.amarillo, C.rojo, C.gris, C.blanco})
    avisar("VENCISTE AL ROBOT EXCAVADOR ANTIGUO! +$" .. premio .. ". SOLTO 1 CORONITA Y SE ABRIO EL CAMINO AL NUCLEO", C.amarillo, 5)
    tocarMusica("mina")
    guardar()
end

R.actBase = Mina.actualizar
function Mina.actualizar(dt)
    local b = mina and mina.robot
    -- las dinamitas que estan por explotar
    local dins = {}
    if b then for _, d in ipairs(G.dinamitas) do dins[#dins + 1] = d end end
    R.actBase(dt)
    if not b or G.estado ~= "mina" or not mina or mina.robot ~= b then return end
    -- dinamita que exploto cerca del robot
    for _, d in ipairs(dins) do
        local sigue = false
        for _, d2 in ipairs(G.dinamitas) do if d2 == d then sigue = true end end
        if not sigue and b.hp > 0 and abs(d.x - (b.x + R.W / 2)) < 26 and abs(d.y - (b.y + R.H / 2)) < 24 then
            b.inv = 0
            R.danarRobot(b, 3, d.x, d.y)
        end
    end
    local py = j.y + j.h
    b.t = b.t + dt
    b.golpe = max(0, b.golpe - dt)
    b.inv = max(0, b.inv - dt)
    -- piedras que caen
    local suelo = (b.piso - 1) * T
    for k = #b.piedras, 1, -1 do
        local p = b.piedras[k]
        p.vy = p.vy + 220 * dt
        p.y = p.y + p.vy * dt
        if p.y + 5 >= suelo then
            chispazo(p.x + 2, suelo - 1, 5, {C.gris, C.oscuro})
            quitar(b.piedras, k)
        elseif abs(p.x + 2 - (j.x + 3)) < 5 and abs(p.y + 2 - (j.y + 3.5)) < 5 then
            danar(8 + save.sector, "UNA PIEDRA DEL ROBOT EXCAVADOR")
            quitar(b.piedras, k)
        end
    end
    if b.estado == "roto" then
        if b.t < 2 and floor(b.t * 10) % 3 == 0 then chispazo(b.x + rnd(0, R.W), b.y + rnd(0, R.H), 3, {C.naranja, C.gris}) end
        if b.t > 2.5 then mina.robot = nil end
        return
    end
    if b.estado == "dormido" then
        if floor(py / T) + 1 >= b.a0 + 1 then
            b.estado, b.t = "camina", 0
            sonar(SFX.jefe)
            tocarMusica("jefe")
            G.temblor = 0.6
            avisar("EL ROBOT EXCAVADOR ANTIGUO DESPERTO! CAE ENCIMA DE SU CRISTAL O USA DINAMITA", C.rojo, 4)
        end
        return
    end
    local enojado = b.hp <= b.max / 2
    -- camina hacia el robot minero; luego ataca con el taladro
    if b.estado == "camina" then
        local dx = (j.x + 3) - (b.x + R.W / 2)
        b.dir = (dx >= 0) and 1 or -1
        local vel = enojado and 34 or 22
        if abs(dx) > 4 then b.x = b.x + b.dir * vel * dt end
        b.x = max(T + 1, min(COLS * T - T - R.W - 1, b.x))
        -- (antes) b.x = max(T + 1, min(W - T - R.W - 1, b.x))
        b.ataque = b.ataque - dt
        if b.ataque <= 0 then b.estado, b.t = "taladra", 0; sonar(SFX.mecha) end
    elseif b.estado == "taladra" then
        G.temblor = max(G.temblor, 0.1)
        if b.t > 0.6 and not b.tiro then
            b.tiro = true
            local n = enojado and 7 or 5
            for k = 1, n do
                b.piedras[#b.piedras + 1] = {x = max(10, min(COLS * T - 14, j.x - 90 + rnd() * 180)), y = (b.a0 - 1) * T + 1 - rnd() * 20, vy = 0}
                -- (antes) b.piedras[#b.piedras + 1] = {x = 10 + rnd() * (W - 24), y = (b.a0 - 1) * T + 1 - rnd() * 20, vy = 0}
            end
            sonar(SFX.boom)
        end
        if b.t > 1.4 then b.estado, b.tiro, b.ataque = "camina", nil, enojado and 2.2 or 3.5 end
    end
    -- PISOTON: el robot minero cae encima del cristal
    local arriba = b.y + 2
    local cx = j.x + 3
    local py0 = b.prevPy or py   -- donde estaba el cuadro anterior
    if py0 <= arriba + 2 and py >= arriba and cx > b.x + 6 and cx < b.x + R.W - 6 then
        R.danarRobot(b, 1, cx, arriba)
        j.vy = -150
        j.y = arriba - j.h - 4
    elseif cx > b.x + 2 and cx < b.x + R.W - 2 and py > arriba + 5 and j.y < b.y + R.H then
        -- chocar con su cuerpo o su taladro
        if tienePoder("laser") then R.danarRobot(b, 1, cx, j.y)
        else
            danar(12 + save.sector, "TE PEGO EL ROBOT EXCAVADOR")
            j.vx = (cx < b.x + R.W / 2) and -90 or 90
            j.vy = -80
        end
    end
    b.prevPy = j.y + j.h
end

function R.dibujar(b, cam)
    local lg = love.graphics
    local x, y = floor(b.x), floor(b.y - cam)
    if y < -40 or y > H + 10 then return end
    local roto = b.estado == "roto"
    local blanco = b.golpe > 0 and floor(b.golpe * 30) % 2 == 0
    local function col(c, a) if blanco then color(C.blanco, a) else color(c, a) end end
    local bronce, oxido, osc = {0.62, 0.42, 0.22}, {0.42, 0.28, 0.16}, {0.18, 0.13, 0.1}
    local sacude = (b.estado == "taladra") and rnd(-1, 1) or 0
    x = x + sacude
    -- orugas
    col(osc); lg.rectangle("fill", x + 1, y + 19, R.W - 2, 7)
    col({0.35, 0.32, 0.3})
    local paso = floor((b.x + tiempo * 8) % 4)
    for k = 0, R.W - 4, 4 do lg.rectangle("fill", x + 2 + k + (paso % 2), y + 21, 2, 3) end
    -- cuerpo
    col(oxido); lg.rectangle("fill", x + 3, y + 7, R.W - 6, 13)
    col(bronce); lg.rectangle("fill", x + 4, y + 8, R.W - 8, 10)
    -- simbolos antiguos
    col({0.2, 0.85, 0.75}, roto and 0.2 or (0.5 + 0.3 * sin(tiempo * 3)))
    lg.rectangle("fill", x + 8, y + 11, 1, 4); lg.rectangle("fill", x + 8, y + 11, 3, 1)
    lg.rectangle("fill", x + 14, y + 13, 3, 1); lg.rectangle("fill", x + 15, y + 11, 1, 5)
    lg.rectangle("fill", x + 20, y + 11, 3, 1); lg.rectangle("fill", x + 22, y + 11, 1, 4); lg.rectangle("fill", x + 20, y + 14, 3, 1)
    -- cabeza con un ojo
    local hx = (b.dir > 0) and (x + R.W - 13) or (x + 3)
    col(oxido); lg.rectangle("fill", hx, y + 2, 10, 7)
    col(bronce); lg.rectangle("fill", hx + 1, y + 3, 8, 5)
    local ojo = roto and C.oscuro or ((b.estado == "dormido") and {0.4, 0.15, 0.1} or C.rojo)
    col(ojo); lg.rectangle("fill", hx + 3 + b.dir, y + 4, 3, 3)
    if not roto and b.estado ~= "dormido" then color(C.rojo, 0.3); lg.circle("fill", hx + 4.5 + b.dir, y + 5.5, 4) end
    -- el CRISTAL de arriba (su punto debil)
    local kx = x + R.W / 2
    local brillo = roto and 0.2 or (0.7 + 0.3 * sin(tiempo * 6))
    col({0.3, 0.95, 1}, brillo)
    lg.polygon("fill", kx - 3, y + 7, kx + 3, y + 7, kx, y - 1)
    col(C.blanco, brillo); lg.rectangle("fill", kx - 1, y + 3, 1, 2)
    -- el TALADRO gigante
    local tx = (b.dir > 0) and (x + R.W - 1) or (x + 1)
    local largo = (b.estado == "taladra") and 14 or 10
    col({0.6, 0.62, 0.68})
    lg.polygon("fill", tx, y + 9, tx, y + 19, tx + b.dir * largo, y + 14)
    col({0.35, 0.37, 0.42})
    local giro = floor(tiempo * ((b.estado == "taladra") and 30 or 8)) % 3
    for k = 0, 2 do
        local px = tx + b.dir * (2 + k * 3 + giro)
        if abs(px - tx) < largo - 1 then lg.rectangle("fill", px, y + 11 + k, 1, 6 - k * 2) end
    end
    -- piedras que caen
    for _, p in ipairs(b.piedras) do
        color({0.5, 0.45, 0.42}); lg.rectangle("fill", p.x, p.y - cam, 5, 5)
        color({0.3, 0.27, 0.25}); lg.rectangle("fill", p.x + 1, p.y - cam + 3, 3, 2)
    end
    -- avisos de piedras (sombritas en el techo)
    if b.estado == "taladra" and not b.tiro then
        color(C.rojo, 0.5)
        for k = 0, 5 do lg.rectangle("fill", 14 + k * 33, (b.a0 - 1) * T - cam, 6, 2) end
    end
end

R.dibBase = Dib.mina
function Dib.mina()
    R.dibBase()
    if mina and mina.robot then R.dibujar(mina.robot, floor(G.camY + 0.5)) end
end

R.hudBase = Dib.hudMina
function Dib.hudMina()
    R.hudBase()
    local b = mina and mina.robot
    if b and b.estado ~= "dormido" and b.estado ~= "roto" then
        local lg = love.graphics
        -- abajo, para no tapar los avisos de arriba
        local y = H - 36
        color(C.negro, 0.6); lg.rectangle("fill", 24, y, 152, 13)
        textoCentro("ROBOT EXCAVADOR ANTIGUO", y + 1, 1, C.naranja)
        color(C.oscuro); lg.rectangle("fill", 30, y + 9, 140, 3)
        color(C.rojo); lg.rectangle("fill", 30, y + 9, floor(140 * max(0, b.hp) / b.max), 3)
    end
end

-- =====================================================================
-- (ideas de Maximo) MEJORES DIBUJOS Y MAS PERSONALIZACION
--  * El robot se dibuja con su PINTURA y su CARITA (se arma una imagen y se guarda).
--  * El taladro normal sale del color del mejor taladro que fabricaste en el TALLER.
--  * PROBADOR: en la tienda (ESTILO) ves como queda tu robot antes de comprar.
-- =====================================================================
Taller.E = {cache = {}}
-- el robot mirando a la derecha (7 x 9). h claro, w cuerpo, d sombra, v vidrio, b cinturon
Taller.E.CUERPO = {
    "....a..",
    "..hwwd.",
    ".hwvvvv",
    ".hwvvvv",
    "ghwwwwd",
    "gbbbybb",
    "ghwswdd",
}
Taller.E.PIES = {q = {".ss..ss", ".kk..kk"}, p = {"..ssss.", "..kkkk."}, v = {"..s..s.", "......."}}
-- caritas: el vidrio (columnas 4 a 7, filas 3 y 4). k negro, n vidrio oscuro, l brillo
Taller.E.CARAS = {
    [""]        = {"vvlv", "vvvv"},
    feliz       = {"vkvk", "vvkk"},
    enojado     = {"nrnr", "nnnn"},
    lentes      = {"lnnn", "nnnn"},
    corazones   = {"vpvp", "vvvv"},
    estrellas   = {"vyvy", "vvvv"},
    dormido     = {"vvvv", "vkvk"},
}

function Taller.E.estilo(campo, sobre)
    local i = sobre and sobre[campo]
    if i == nil then i = save[campo] or 0 end
    return ESTILO[i]
end

-- arma la imagen del robot
function Taller.E.imagen(pose, sobre)
    local E = Taller.E
    local pin, car = E.estilo("pintura", sobre), E.estilo("cara", sobre)
    local fase = (pin and pin.arcoiris) and (floor(tiempo * 8) % 6) or 0
    local clave = pose .. ":" .. (pin and pin.id or "") .. ":" .. (car and car.id or "") .. ":" .. fase
    if E.cache[clave] then return E.cache[clave] end
    local base = pin and pin.col or {0.92, 0.93, 1}
    local function tono(r, c, letra)
        local b = base
        if pin and pin.arcoiris then b = ARCOIRIS[(r + fase) % 6 + 1]
        elseif pin and pin.camo then
            local h = (c * 7 + r * 13) % 5
            b = (h == 0) and {0.45, 0.32, 0.18} or ((h == 2) and {0.2, 0.35, 0.15} or base)
        end
        if letra == "h" then return ARTE.claro(b, 0.4) elseif letra == "d" then return ARTE.mul(b, 0.65) end
        return b
    end
    local pal = {v = C.cian, l = {1, 1, 1}, k = {0.1, 0.1, 0.16}, n = {0.12, 0.12, 0.18}, r = C.rojo, p = C.rosa, y = C.amarillo,
        s = {0.62, 0.66, 0.8}, g = C.gris, a = C.amarillo, b = (pin and pin.id == "dorada") and C.rojo or C.azul}
    if pin and pin.id == "antigua" then pal.b = {0.2, 0.85, 0.75}; pal.a = {0.2, 0.85, 0.75} end
    local filas = {}
    for k, f in ipairs(E.CUERPO) do filas[k] = f end
    local pies = E.PIES[pose] or E.PIES.q
    filas[8], filas[9] = pies[1], pies[2]
    local cara = E.CARAS[car and car.id or ""] or E.CARAS[""]
    filas[3] = filas[3]:sub(1, 3) .. cara[1]
    filas[4] = filas[4]:sub(1, 3) .. cara[2]
    local id = love.image.newImageData(9, 11)
    local lleno = {}
    for r = 1, 9 do
        lleno[r] = {}
        for c = 1, 7 do
            local ch = filas[r]:sub(c, c)
            if ch ~= "." then
                local col = (ch == "w" or ch == "h" or ch == "d") and tono(r, c, ch) or pal[ch] or C.blanco
                -- la PINTURA ANTIGUA tiene simbolos que brillan
                if pin and pin.id == "antigua" and ch == "w" and (r + c) % 4 == 0 then col = {0.2, 0.85, 0.75} end
                id:setPixel(c, r, col[1], col[2], col[3], 1)
                lleno[r][c] = true
            end
        end
    end
    local O = ARTE.OSC
    for r = 0, 10 do for c = 0, 8 do
        local dentro = lleno[r] and lleno[r][c]
        if not dentro then
            local vecino = (lleno[r] and (lleno[r][c - 1] or lleno[r][c + 1])) or (lleno[r - 1] and lleno[r - 1][c]) or (lleno[r + 1] and lleno[r + 1][c])
            if vecino then id:setPixel(c, r, O[1], O[2], O[3], 1) end
        end
    end end
    if Taller.TEX then Taller.TEX.robot(id, lleno) end   -- (texturas) brillo y remaches
    local img = love.graphics.newImage(id)
    img:setFilter("nearest", "nearest")
    E.cache[clave] = img
    return img
end

function Taller.dibRobot(pose, x, y, mira, sobre)
    local img = Taller.E.imagen(pose, sobre)
    love.graphics.setColor(1, 1, 1, 1)
    if mira > 0 then love.graphics.draw(img, x - 2, y - 3) else love.graphics.draw(img, x + 8, y - 3, 0, -1, 1) end
    -- brillito de la pintura dorada y Zzz de la carita dormida
    local pin, car = Taller.E.estilo("pintura", sobre), Taller.E.estilo("cara", sobre)
    if pin and pin.id == "dorada" and floor(tiempo * 3) % 4 == 0 then
        color(C.blanco, 0.9); love.graphics.rectangle("fill", x + ((mira > 0) and 0 or 4), y + 2, 1, 1)
    end
    if car and car.id == "dormido" then
        local t = (tiempo * 0.8) % 1
        texto("Z", x + ((mira > 0) and 6 or -3) + t * 2, y - 6 - t * 6, 1, C.blanco, 1 - t)
    end
end

-- el taladro normal del color del mejor taladro fabricado
function Taller.colorTaladro()
    local mejor, f = nil, valorDe("taladro") or 1
    for i, t in ipairs(Taller.TAL) do if save.fab and save.fab[i] and t.f >= f then mejor, f = i, t.f end end
    if not mejor then return nil end
    if mejor == 15 then return ARCOIRIS[floor(tiempo * 10) % 6 + 1] end   -- prismita
    return MIN[mejor].col
end

-- PROBADOR: tu robot grande con lo que estas viendo en la tienda
function Taller.probador(i)
    local e = ESTILO[i]
    if not e then return end
    local lg = love.graphics
    local sobre = {}
    sobre[e.tipo] = i
    local px, py = 158, 149
    color(C.negro, 0.5); lg.rectangle("fill", px, py, 38, 34)
    color(C.oscuro); lg.rectangle("line", px + 0.5, py + 0.5, 37, 33)
    lg.push()
    lg.translate(px + 10, py + 11)
    lg.scale(3, 3)
    local guardaG, guardaE = save.gorro, save.estela
    if e.tipo == "gorro" then save.gorro = i end
    local pose = (floor(tiempo * 2) % 2 == 0) and "q" or "p"
    if e.tipo == "estela" then
        -- la llama del cohete con ese color
        save.estela = i
        pose = "v"
        local fl = 2 + floor(tiempo * 24) % 2
        color(Corr.colorEstela() or C.naranja); lg.rectangle("fill", -1, 5, 1, fl)
        color(C.amarillo); lg.rectangle("fill", -1, 5, 1, 1)
    end
    Taller.dibRobot(pose, 0, 0, 1, sobre)
    Corr.dibGorro(0, 0, 1)
    save.gorro, save.estela = guardaG, guardaE
    lg.pop()
    -- textoCentroEn("PROBADOR", px + 19, py + 27, C.gris)   (antes: tapaba los pies)
end

-- gorros nuevos
Taller.E.gorroBase = Corr.dibGorro
function Corr.dibGorro(x, y, mira)
    local e = ESTILO[save.gorro or 0]
    if not e then return end
    local id = e.id
    if id ~= "minero" and id ~= "vaquero" and id ~= "audifonos" and id ~= "pirata" and id ~= "fiesta" then
        return Taller.E.gorroBase(x, y, mira)
    end
    local lg = love.graphics
    local hx, top = x + 1, y - 2
    local f = (mira > 0) and 1 or -1
    local function px(dx, dy, w, h, c, a)
        -- dx se voltea si mira a la izquierda (la cabeza va de 0 a 3)
        if f < 0 then dx = 4 - dx - (w or 1) end
        color(c, a); lg.rectangle("fill", hx + dx, top + dy, w or 1, h or 1)
    end
    if id == "minero" then
        px(0, -2, 4, 2, C.amarillo); px(-1, 0, 6, 1, {0.8, 0.65, 0.1})
        px(3, -2, 2, 2, C.blanco)
        color(C.amarillo, 0.1)
        if f > 0 then lg.polygon("fill", hx + 5, top - 2, hx + 16, top - 6, hx + 16, top + 4) else lg.polygon("fill", hx - 1, top - 2, hx - 12, top - 6, hx - 12, top + 4) end
    elseif id == "vaquero" then
        local cafe, osc = {0.6, 0.38, 0.18}, {0.4, 0.24, 0.1}
        px(-2, 0, 8, 1, cafe); px(0, -2, 4, 2, cafe); px(1, -3, 2, 1, cafe); px(0, -1, 4, 1, osc)
    elseif id == "audifonos" then
        px(0, -2, 4, 1, C.gris); px(-1, -1, 1, 2, C.gris); px(4, -1, 1, 2, C.gris)
        px(-1, 1, 1, 2, C.rojo); px(4, 1, 1, 2, C.rojo)
        if floor(tiempo * 2) % 2 == 0 then px(6, -4, 1, 2, C.cian); px(7, -4, 1, 1, C.cian) end   -- notita musical
    elseif id == "pirata" then
        local n = {0.12, 0.12, 0.16}
        px(-1, 0, 6, 1, n); px(0, -2, 4, 2, n); px(1, -3, 2, 1, n)
        px(1, -2, 2, 1, C.blanco); px(1, -1, 1, 1, C.blanco)
    elseif id == "fiesta" then
        px(0, -1, 4, 1, C.rosa); px(1, -3, 2, 2, C.azul); px(1, -2, 2, 1, C.amarillo); px(1, -4, 1, 1, C.rosa)
        px(1, -5, 1, 1, ARCOIRIS[floor(tiempo * 6) % 6 + 1])
    end
end

-- =====================================================================
-- (ideas de Maximo) PERKS, COFRES BONITOS CON PROBABILIDADES, FABRICAR PUNTAS
--  * PERKS como en los juegos .io: salen en los cofres y SUBEN DE NIVEL si te sale
--    otra vez (hasta nivel 5). Te pones uno en EQUIPO.
--  * Los COFRES muestran que tan probable es cada premio.
--  * En EQUIPO: FABRICAR PUNTAS con un solo mineral (se guardan solos al vender).
--  * Perk SUERTE: a veces el COMETA HALLEY pasa 2 veces en la misma semana.
-- =====================================================================
Taller.P = {MAX = 5}
Taller.P.ORDEN = {"ninguno", "llavero", "cofrero", "suerte", "minero", "robusto"}
Taller.P.INFO = {
    ninguno = {nombre = "NINGUNO", col = C.gris, txt = function() return "LOS PERKS SALEN EN COFRES RAROS, EPICOS Y LEGENDARIOS" end},
    llavero = {nombre = "LLAVERO", col = C.amarillo, txt = function(n) return (15 * n) .. "% DE 1 LLAVE DE MAS CADA VEZ QUE GANAS" end},
    cofrero = {nombre = "COFRERO", col = C.naranja, txt = function(n) return (8 * n) .. "% DE QUE UN COFRE TE SALGA GRATIS" end},
    suerte  = {nombre = "SUERTE",  col = C.verde, txt = function(n) return (5 * n) .. "% COFRE MEJOR. " .. (4 * n) .. "% HALLEY 2 VECES X SEMANA" end},
    minero  = {nombre = "MINERO",  col = C.cian, txt = function(n) return "LOS MINERALES PAGAN +" .. (6 * n) .. "%" end},
    robusto = {nombre = "ROBUSTO", col = C.rojo, txt = function(n) return "+" .. (8 * n) .. "% DE VIDA PARA TU ROBOT" end},
}
function Taller.P.nivel(id) return (save.perks or {})[id] or 0 end
function Taller.P.activo(id) return save.perk == id and Taller.P.nivel(id) or 0 end

-- ---------------------------------------------------------------- PERK LLAVERO: llaves de mas
Taller.P.updBase = love.update
function love.update(dt)
    Taller.P.updBase(dt)
    if not save then return end
    local antes = Taller.P.llavesAntes
    Taller.P.llavesAntes = save.llaves
    if antes and save.llaves > antes and Taller.P.activo("llavero") > 0 and not G.cofre then
        if rnd() < 0.15 * Taller.P.activo("llavero") then
            save.llaves = save.llaves + 1
            Taller.P.llavesAntes = save.llaves
            avisar("PERK LLAVERO: +1 LLAVE DE MAS!", C.amarillo, 2)
            sonar(SFX.gema)
            guardar()
        end
    end
end

-- ---------------------------------------------------------------- SUERTE: HALLEY 2 VECES
Taller.P.halleyBase = Mapa.esDiaHalley
function Mapa.esDiaHalley(dia)
    if Taller.P.halleyBase(dia) then return true end
    local n = Taller.P.activo("suerte")
    if n <= 0 then return false end
    local semana = floor(dia / 7)
    local g = love.math.newRandomGenerator(semana * 7919 + 17)
    if g:random() >= 0.04 * n then return false end
    -- el dia extra: 3 dias despues del HALLEY normal de esa semana
    local normal = (semana * 5 + 2) % 7
    return dia % 7 == (normal + 3) % 7
end

-- ---------------------------------------------------------------- COFRES con tabla de probabilidades
-- cada renglon: {probabilidad, tipo, dato, nombre que se ve}
Taller.P.TABLAS = {
    {{35, "oro", 150, "MONEDAS"}, {25, "objetos", nil, "OBJETOS"}, {12, "gema", 1, "1 GEMA"},
     {12, "punta", {"diamante", "fuego"}, "PUNTA"}, {10, "municion", nil, "MUNICION"}, {6, "arma", {"abanico"}, "ARMA"}},
    {{22, "oro", 450, "MONEDAS"}, {20, "punta", {"hielo", "iman", "turbo"}, "PUNTA"}, {15, "arma", {"abanico", "laser"}, "ARMA"},
     {12, "nave", {2, 3}, "NAVE"}, {16, "mejora", 1, "MEJORA"}, {10, "municion", nil, "MUNICION"}, {5, "perk", nil, "PERK"}},
    {{13, "oro", 1300, "MONEDAS"}, {18, "punta", {"ancha", "laser"}, "PUNTA"}, {18, "arma", {"misiles", "onda"}, "ARMA"},
     {15, "nave", {4, 5}, "NAVE"}, {14, "mejora", 2, "2 MEJORAS"}, {10, "gema", 3, "3 GEMAS"}, {12, "perk", nil, "PERK"}},
    {{26, "punta", {"galactica", "meteoro"}, "PUNTA DIVINA"}, {16, "arma", {"plasma"}, "PLASMA"}, {26, "nave", {6, 7, 8}, "NAVE TOP"},
     {12, "oro", 6000, "MONEDAS"}, {20, "perk", nil, "PERK"}},
}

function Taller.P.darPerk()
    local lista = {}
    for _, id in ipairs(Taller.P.ORDEN) do if id ~= "ninguno" and Taller.P.nivel(id) < Taller.P.MAX then lista[#lista + 1] = id end end
    if #lista == 0 then
        local v = floor(5000 * (1 + (save.sector - 1) * 0.15))
        save.dinero = save.dinero + v; save.total = save.total + v
        return {txt = "$" .. v, sub = "YA TIENES TODOS LOS PERKS AL MAXIMO", col = C.amarillo, icono = "oro"}
    end
    local id = lista[rnd(1, #lista)]
    local I = Taller.P.INFO[id]
    local nuevo = Taller.P.nivel(id) == 0
    save.perks[id] = Taller.P.nivel(id) + 1
    if save.perk == "ninguno" then save.perk = id end
    return {txt = "PERK " .. I.nombre .. " NV" .. save.perks[id], sub = nuevo and "PERK NUEVO! PONLO EN EQUIPO" or "TU PERK SUBIO DE NIVEL!", col = I.col, icono = "perk", id = id, nuevo = nuevo}
end

Taller.P.premioBase = S.premioCofre
function S.premioCofre(r)
    -- SUERTE: a veces el premio sale de un cofre mejor
    local n = Taller.P.activo("suerte")
    local mejor = false
    if r < 4 and n > 0 and rnd() < 0.05 * n then r = r + 1; mejor = true end
    local tabla = Taller.P.TABLAS[r]
    local x = rnd() * 100
    local fila = tabla[#tabla]
    for _, f in ipairs(tabla) do
        if x < f[1] then fila = f; break end
        x = x - f[1]
    end
    local p
    if fila[2] == "perk" then p = Taller.P.darPerk()
    else
        -- el resto de premios los da la funcion de siempre: le pedimos ese tipo
        p = Taller.P.premioDeTipo(r, fila)
    end
    if mejor then p.sub = "SUERTE! " .. p.sub end
    return p
end

-- usa la funcion de antes pero forzando el tipo de premio
function Taller.P.premioDeTipo(r, fila)
    -- la funcion de antes elige con rnd(); probamos hasta que salga el tipo pedido (maximo 60 veces)
    local quiere = fila[2]
    for k = 1, 60 do
        local gD, gT = save.dinero, save.total
        local copia = Taller.P.copiar()
        local p = Taller.P.premioBase(r)
        local t = Taller.P.tipoDe(p)
        if t == quiere or (quiere == "arma" and t == "municion") then return p end
        Taller.P.restaurar(copia)
        save.dinero, save.total = gD, gT
    end
    return Taller.P.premioBase(r)
end
function Taller.P.tipoDe(p)
    if p.icono == "oro" then return "oro" elseif p.icono == "objeto" then return "objetos" elseif p.icono == "gema" then return "gema"
    elseif p.icono == "punta" then return "punta" elseif p.icono == "nave" then return "nave" elseif p.icono == "mejora" then return "mejora"
    elseif p.icono == "arma" then return (p.txt:sub(1, 8) == "MUNICION") and "municion" or "arma" end
    return "?"
end
-- copia de lo que un premio puede cambiar (para deshacerlo)
function Taller.P.copiar()
    local c = {puntas = {}, naves = {}, armas = {}, gemas = save.gemas, mej = {}, obj = {}}
    for k, v in pairs(save.puntas) do c.puntas[k] = v end
    for k, v in pairs(save.naves) do c.naves[k] = v end
    for k, v in pairs(save.armas) do c.armas[k] = v end
    for _, m in ipairs(MEJORAS) do c.mej[m.id] = save[m.id] end
    for _, o in ipairs(OBJETOS) do c.obj[o.id] = save[o.id] end
    return c
end
function Taller.P.restaurar(c)
    save.puntas, save.naves, save.armas, save.gemas = c.puntas, c.naves, c.armas, c.gemas
    for _, m in ipairs(MEJORAS) do save[m.id] = c.mej[m.id] end
    for _, o in ipairs(OBJETOS) do save[o.id] = c.obj[o.id] end
end

-- COFRERO: a veces el cofre sale gratis
Taller.P.abrirBase = S.abrirCofre
function S.abrirCofre(r)
    local antes = save.llaves
    Taller.P.abrirBase(r)
    if G.cofre and save.llaves < antes then
        local n = Taller.P.activo("cofrero")
        if n > 0 and rnd() < 0.08 * n then
            save.llaves = antes
            G.cofre.gratis = true
            guardar()
        end
    end
    Taller.P.llavesAntes = save.llaves
end

-- ---------------------------------------------------------------- COFRES MAS BONITOS
Taller.P.cofreBase = Dib.cofreDibujo
--[==[ antes: (creaba una tabla y una funcion nuevas en cada cofre, en cada cuadro)
function Dib.cofreDibujo(cx, cy, col, e, abierto, dx)
    e = e or 1
    local lg = love.graphics
    local r = 0
    for k, R in ipairs(RAREZAS) do if R.col == col then r = k end end
    -- aura de los cofres buenos
    if r >= 3 then
        color(col, 0.12 + 0.08 * sin(tiempo * 4)); lg.circle("fill", cx + (dx or 0), cy, 13 * e)
    end
    Taller.P.cofreBase(cx, cy, col, e, abierto, dx)
    if r == 0 then return end
    local x, y = floor(cx - 8 * e + (dx or 0)), floor(cy - 6 * e)
    local plata = {0.82, 0.85, 0.92}
    local function px(a, b, w, h, c, al) color(c, al); lg.rectangle("fill", x + a * e, y + b * e, w * e, h * e) end
    -- esquinas de metal
    local metal = (r == 4) and C.amarillo or plata
    px(0, 11, 2, 2, metal); px(14, 11, 2, 2, metal)
    if not abierto then px(0, 0, 2, 2, metal); px(14, 0, 2, 2, metal) else px(0, -2, 2, 2, metal); px(14, -2, 2, 2, metal) end
    -- joyas segun la rareza
    if r >= 2 and not abierto then
        local joya = (r == 2) and C.azul or ((r == 3) and C.morado or C.rojo)
        px(7, 1, 2, 1, joya); px(7, 0, 2, 1, ARTE.claro(joya, 0.5))
    end
    if r >= 3 then
        px(2, 8, 1, 2, C.rosa); px(13, 8, 1, 2, C.rosa)
    end
    if r == 4 then
        -- coronita encima del legendario
        local top = abierto and -5 or -3
        px(5, top, 6, 1, C.amarillo); px(5, top - 1, 1, 1, C.amarillo); px(7.5, top - 2, 1, 2, C.amarillo); px(10, top - 1, 1, 1, C.amarillo)
        -- chispitas
        for k = 0, 2 do
            local a = tiempo * 2 + k * 2.1
            local sx, sy = cx + cos(a) * 11 * e + (dx or 0), cy + sin(a * 1.3) * 7 * e
            color(C.blanco, 0.5 + 0.5 * sin(tiempo * 8 + k)); lg.rectangle("fill", floor(sx), floor(sy), e, e)
        end
    end
    -- brillo que pasa por el cofre
    local f = (tiempo * 0.6 + r * 0.25) % 1.6
    if f < 1 and not abierto then
        local bx = floor(f * 16)
        color(C.blanco, 0.35)
        for k = 0, 9 do
            local cxk = bx - k + 3
            if cxk >= 1 and cxk <= 14 then lg.rectangle("fill", x + cxk * e, y + (1 + k) * e, e, e) end
        end
    end
end
]==]
-- (3.0) optimizado: igualito pero sin basura
Taller.P.PLATA = {0.82, 0.85, 0.92}
Taller.P.PX = {x = 0, y = 0, e = 1}
function Taller.P.px(a, b, w, h, c, al)
    local Q = Taller.P.PX
    color(c, al); love.graphics.rectangle("fill", Q.x + a * Q.e, Q.y + b * Q.e, w * Q.e, h * Q.e)
end
function Dib.cofreDibujo(cx, cy, col, e, abierto, dx)
    e = e or 1
    local lg = love.graphics
    local r = 0
    for k, R in ipairs(RAREZAS) do if R.col == col then r = k end end
    -- aura de los cofres buenos
    if r >= 3 then
        color(col, 0.12 + 0.08 * sin(tiempo * 4)); lg.circle("fill", cx + (dx or 0), cy, 13 * e)
    end
    Taller.P.cofreBase(cx, cy, col, e, abierto, dx)
    if r == 0 then return end
    local x, y = floor(cx - 8 * e + (dx or 0)), floor(cy - 6 * e)
    -- local plata = {0.82, 0.85, 0.92}   (antes)
    -- local function px(a, b, w, h, c, al) color(c, al); lg.rectangle("fill", x + a * e, y + b * e, w * e, h * e) end   (antes)
    local plata, px = Taller.P.PLATA, Taller.P.px   -- (3.0) sin crear tabla ni funcion cada vez
    local Q = Taller.P.PX; Q.x, Q.y, Q.e = x, y, e
    -- esquinas de metal
    local metal = (r == 4) and C.amarillo or plata
    px(0, 11, 2, 2, metal); px(14, 11, 2, 2, metal)
    if not abierto then px(0, 0, 2, 2, metal); px(14, 0, 2, 2, metal) else px(0, -2, 2, 2, metal); px(14, -2, 2, 2, metal) end
    -- joyas segun la rareza
    if r >= 2 and not abierto then
        local joya = (r == 2) and C.azul or ((r == 3) and C.morado or C.rojo)
        px(7, 1, 2, 1, joya); px(7, 0, 2, 1, ARTE.claro(joya, 0.5))
    end
    if r >= 3 then
        px(2, 8, 1, 2, C.rosa); px(13, 8, 1, 2, C.rosa)
    end
    if r == 4 then
        -- coronita encima del legendario
        local top = abierto and -5 or -3
        px(5, top, 6, 1, C.amarillo); px(5, top - 1, 1, 1, C.amarillo); px(7.5, top - 2, 1, 2, C.amarillo); px(10, top - 1, 1, 1, C.amarillo)
        -- chispitas
        for k = 0, 2 do
            local a = tiempo * 2 + k * 2.1
            local sx, sy = cx + cos(a) * 11 * e + (dx or 0), cy + sin(a * 1.3) * 7 * e
            color(C.blanco, 0.5 + 0.5 * sin(tiempo * 8 + k)); lg.rectangle("fill", floor(sx), floor(sy), e, e)
        end
    end
    -- brillo que pasa por el cofre
    local f = (tiempo * 0.6 + r * 0.25) % 1.6
    if f < 1 and not abierto then
        local bx = floor(f * 16)
        color(C.blanco, 0.35)
        for k = 0, 9 do
            local cxk = bx - k + 3
            if cxk >= 1 and cxk <= 14 then lg.rectangle("fill", x + cxk * e, y + (1 + k) * e, e, e) end
        end
    end
end

-- la pestana COFRES con las probabilidades
Taller.P.tabCofresBase = Dib.tabCofres
function Dib.tabCofres()
    local lob = G.lob
    textoCentro("COFRES", 21, 1, C.amarillo)
    for i, R in ipairs(RAREZAS) do
        local cx = (i % 2 == 1) and 52 or 148
        local cy = (i <= 2) and 56 or 104
        local sel = (lob.cofreSel == i)
        local alcanza = save.llaves >= R.llaves
        color(sel and C.panel or C.fondo, 0.9); love.graphics.rectangle("fill", cx - 46, cy - 26, 92, 46)
        color(sel and (lob.foco == "contenido" and R.col or C.gris) or C.oscuro)
        love.graphics.rectangle("line", cx - 45.5, cy - 25.5, 91, 45)
        local brinco = (sel and alcanza) and floor(abs(sin(tiempo * 4)) * 2) or 0
        if alcanza then color(R.col, 0.15 + 0.1 * sin(tiempo * 3 + i)); love.graphics.circle("fill", cx, cy - 8, 14) end
        Dib.cofreDibujo(cx, cy - 8 - brinco, alcanza and R.col or {R.col[1] * 0.5, R.col[2] * 0.5, R.col[3] * 0.5}, 2, false)
        textoCentroEn(R.nombre, cx, cy + 6, alcanza and R.col or C.gris)
        local s = R.llaves .. ((R.llaves == 1) and " LLAVE" or " LLAVES")
        local ws = textoAncho(s) + 11
        Dib.llave(cx - ws / 2, cy + 14, alcanza and C.amarillo or C.gris)
        texto(s, cx - ws / 2 + 11, cy + 13, 1, alcanza and C.amarillo or C.gris)
    end
    -- PROBABILIDADES del cofre elegido
    local R = RAREZAS[lob.cofreSel]
    local tabla = Taller.P.TABLAS[lob.cofreSel]
    color(C.negro, 0.55); love.graphics.rectangle("fill", 3, 129, 194, 40)
    color(R.col, 0.7); love.graphics.rectangle("line", 3.5, 129.5, 193, 39)
    texto("PROBABILIDADES " .. R.nombre, 7, 131, 1, R.col)
    for k, f in ipairs(tabla) do
        local col = (k - 1) % 2
        local fy = 139 + floor((k - 1) / 2) * 7
        local fx = 7 + col * 96
        texto(f[4], fx, fy, 1, C.blanco)
        local ps = f[1] .. "%"
        texto(ps, fx + 88 - textoAncho(ps), fy, 1, (f[1] <= 6) and C.rosa or ((f[1] <= 15) and C.cian or C.gris))
    end
    local extras = {}
    if Taller.P.activo("suerte") > 0 then extras[#extras + 1] = "SUERTE +" .. (5 * Taller.P.activo("suerte")) .. "%" end
    if Taller.P.activo("cofrero") > 0 then extras[#extras + 1] = "GRATIS " .. (8 * Taller.P.activo("cofrero")) .. "%" end
    if #extras > 0 then local t = table.concat(extras, "  "); texto(t, 193 - textoAncho(t), 131, 1, C.verde) end
end

-- al abrir: aviso de cofre gratis y dibujo del perk
Taller.P.abriendoBase = Dib.cofreAbriendo
function Dib.cofreAbriendo()
    local c = G.cofre
    local p = c and c.premio
    local esPerk = p and p.icono == "perk"
    if esPerk then p.icono = "oro_no" end   -- que no dibuje monedas
    Taller.P.abriendoBase()
    if esPerk then
        p.icono = "perk"
        if c.abierto then
            local sube = min(1, (c.t - 1.1) * 3)
            local iy = 92 - sube * 22
            Taller.P.dibIcono(100, iy, p.id, 3)
        end
    end
    if c and c.gratis and c.t > 1.3 then textoCentro("PERK COFRERO: TE SALIO GRATIS!", 36, 1, C.naranja) end
end

-- icono de un perk: un escudito con su color y su letra
function Taller.P.dibIcono(cx, cy, id, e)
    local I = Taller.P.INFO[id] or Taller.P.INFO.ninguno
    local lg = love.graphics
    e = e or 1
    color(ARTE.OSC); lg.polygon("fill", cx - 6 * e, cy - 6 * e, cx + 6 * e, cy - 6 * e, cx + 6 * e, cy + 1 * e, cx, cy + 7 * e, cx - 6 * e, cy + 1 * e)
    color(I.col); lg.polygon("fill", cx - 5 * e, cy - 5 * e, cx + 5 * e, cy - 5 * e, cx + 5 * e, cy + 1 * e, cx, cy + 6 * e, cx - 5 * e, cy + 1 * e)
    color(C.blanco, 0.35); lg.rectangle("fill", cx - 4 * e, cy - 4 * e, 8 * e, e)
    local letra = I.nombre:sub(1, 1)
    if e >= 2 then texto(letra, cx - 2 * e, cy - 3 * e, e - 1, C.negro) else texto(letra, cx - 2, cy - 3, 1, C.negro) end
end

-- ---------------------------------------------------------------- FABRICAR PUNTAS (con un solo mineral)
Taller.P.RECETAS = {
    {punta = "iman",      mineral = 2,  cant = 25},
    {punta = "turbo",     mineral = 3,  cant = 20},
    {punta = "ancha",     mineral = 4,  cant = 20},
    {punta = "hielo",     mineral = 5,  cant = 15},
    {punta = "laser",     mineral = 6,  cant = 12},
    {punta = "fuego",     mineral = 7,  cant = 15},
    {punta = "diamante",  mineral = 8,  cant = 12},
    {punta = "galactica", mineral = 10, cant = 8},
    {punta = "meteoro",   mineral = 11, cant = 6},
    {punta = "supernova", mineral = 15, cant = 4},
}
-- al vender tambien se guarda lo que falta para las puntas que no tienes
Taller.P.guardarBase = Taller.guardar
function Taller.guardar(i, n)
    local g = Taller.P.guardarBase(i, n)
    n = n - g
    if n <= 0 then return g end
    local quiere = 0
    for _, rc in ipairs(Taller.P.RECETAS) do if rc.mineral == i and not save.puntas[rc.punta] then quiere = quiere + rc.cant end end
    -- lo del taladro ya se guardo arriba; aqui solo lo que falta para las puntas
    local tieneT = 0
    local t = Taller.TAL[i]
    if t and not save.fab[i] and t.f > Taller.base() then tieneT = t.cant end
    local falta = quiere + tieneT - (save.almacen[i] or 0)
    local extra = max(0, min(n, falta))
    save.almacen[i] = (save.almacen[i] or 0) + extra
    return g + extra
end

function Taller.P.fabricarPunta(k)
    local rc = Taller.P.RECETAS[k]
    local p = puntaInfo(rc.punta)
    local m = MIN[rc.mineral]
    if save.puntas[rc.punta] then avisar("YA TIENES LA " .. p.nombre, C.gris, 1.5); sonar(SFX.no); return end
    if not save.horno then avisar("NECESITAS EL HORNO ESTELAR: ESTA EN EL NUCLEO DE LOS PLANETAS GIGANTES", C.naranja, 3); sonar(SFX.no); return end
    local tiene = save.almacen[rc.mineral] or 0
    if tiene < rc.cant then avisar("TE FALTAN " .. (rc.cant - tiene) .. " DE " .. m.nombre .. ". SE GUARDAN SOLOS AL VENDER", C.rojo, 2.5); sonar(SFX.no); return end
    save.almacen[rc.mineral] = tiene - rc.cant
    save.puntas[rc.punta] = true
    save.punta = rc.punta
    sonar(SFX.compra)
    G.flash = 0.3
    avisar("FABRICASTE LA " .. p.nombre .. "! YA LA TIENES PUESTA", C.verde, 3)
    guardar()
end

-- ---------------------------------------------------------------- EQUIPO: 5 renglones (NAVE, PUNTA, ARMA, PERK, FABRICAR)
Taller.P.accionBase = Lob.accion
function Lob.accion(a)
    local lob = G.lob
    -- dentro de FABRICAR PUNTAS
    if lob.fabricar and not G.cofre then
        local n = #Taller.P.RECETAS
        if a == "arriba" then lob.fabSel = (lob.fabSel - 2) % n + 1; sonar(SFX.menu)
        elseif a == "abajo" then lob.fabSel = lob.fabSel % n + 1; sonar(SFX.menu)
        elseif a == "aceptar" then Taller.P.fabricarPunta(lob.fabSel)
        elseif a == "atras" or a == "start" then lob.fabricar = false; sonar(SFX.menu) end
        return
    end
    if Lob.TABS[lob.tab] == "EQUIPO" and lob.foco == "contenido" and not G.cofre and not lob.ayuda and a ~= "l1" and a ~= "r1" and a ~= "start" and a ~= "atras" then
        if a == "arriba" then lob.equipoSel = max(1, lob.equipoSel - 1); sonar(SFX.menu); return
        elseif a == "abajo" then
            if lob.equipoSel >= 5 then lob.foco = "barra" else lob.equipoSel = lob.equipoSel + 1 end
            sonar(SFX.menu); return
        end
        if lob.equipoSel == 4 then
            if a == "izq" or a == "der" or a == "aceptar" then Taller.P.cambiarPerk((a == "izq") and -1 or 1) end
            return
        elseif lob.equipoSel == 5 then
            if a == "aceptar" or a == "der" then lob.fabricar = true; lob.fabSel = lob.fabSel or 1; sonar(SFX.menu) end
            return
        end
    end
    return Taller.P.accionBase(a)
end

function Taller.P.cambiarPerk(d)
    local O = Taller.P.ORDEN
    local i = 1
    for k, id in ipairs(O) do if id == save.perk then i = k end end
    for k = 1, #O do
        i = (i - 1 + d) % #O + 1
        if O[i] == "ninguno" or Taller.P.nivel(O[i]) > 0 then break end
    end
    save.perk = O[i]
    sonar(SFX.menu)
    guardar()
end

Taller.P.tabEquipoBase = Dib.tabEquipo
function Dib.tabEquipo()
    local lob = G.lob
    local lg = love.graphics
    local function contar(t, f) local n = 0 for i = 1, #t do if f(i) then n = n + 1 end end return n end
    local nPerks = 0
    for _, id in ipairs(Taller.P.ORDEN) do if id ~= "ninguno" and Taller.P.nivel(id) > 0 then nPerks = nPerks + 1 end end
    local I = Taller.P.INFO[save.perk] or Taller.P.INFO.ninguno
    local nvP = Taller.P.nivel(save.perk)
    local nFab = 0
    for _, rc in ipairs(Taller.P.RECETAS) do if save.puntas[rc.punta] then nFab = nFab + 1 end end
    local filas = {
        {"NAVE", NAVES[save.nave].nombre, NAVES[save.nave].txt, contar(NAVES, function(i) return save.naves[i] end) .. "/" .. #NAVES, C.cian},
        {"PUNTA", puntaInfo(save.punta).nombre, puntaInfo(save.punta).txt, contar(PUNTAS, function(i) return save.puntas[PUNTAS[i].id] end) .. "/" .. #PUNTAS, puntaInfo(save.punta).col},
        {"ARMA", ARMAS[save.arma].nombre .. " NV" .. save.armas[save.arma], ARMAS[save.arma].txt, contar(ARMAS, function(i) return (save.armas[i] or 0) > 0 end) .. "/" .. #ARMAS, ARMAS[save.arma].col},
        {"PERK", I.nombre .. ((nvP > 0) and (" NV" .. nvP) or ""), I.txt(nvP), nPerks .. "/" .. (#Taller.P.ORDEN - 1), I.col},
        {"FABRICAR", "FABRICAR PUNTAS", "PUNTAS CON UN SOLO MINERAL. A: ENTRAR", nFab .. "/" .. #Taller.P.RECETAS, C.naranja},
    }
    for k, f in ipairs(filas) do
        local y = 20 + (k - 1) * 29
        local sel = lob.equipoSel == k and lob.foco == "contenido"
        color(sel and C.panel or C.fondo, 0.9); lg.rectangle("fill", 3, y, 194, 28)
        color(sel and C.amarillo or C.oscuro); lg.rectangle("line", 3.5, y + 0.5, 193, 27)
        texto(f[1], 7, y + 3, 1, C.gris)
        texto(f[4], 7, y + 10, 1, C.gris)
        local nx = 95 - textoAncho(f[2]) / 2
        texto(f[2], nx, y + 3, 1, f[5])
        -- if sel and floor(tiempo * 3) % 2 == 0 and k <= 4 then texto("<", nx - 8, y + 3, 1, C.amarillo); texto(">", nx + textoAncho(f[2]) + 4, y + 3, 1, C.amarillo) end   (antes)
        if sel and k <= 4 then local b = floor(tiempo * 4) % 2; texto("<", nx - 8 - b, y + 3, 1, C.amarillo); texto(">", nx + textoAncho(f[2]) + 4 + b, y + 3, 1, C.amarillo) end   -- (menu) se mueven
        local l = envolver(f[3], 122)
        for i2 = 1, min(2, #l) do texto(l[i2], 44, y + 11 + (i2 - 1) * 7, 1, C.blanco, 0.85) end
        -- dibujo a la derecha
        local dx, dy = 180, y + 14
        if k == 1 then Dib.nave(dx, dy, save.nave, 1, true)
        elseif k == 2 then Dib.punta(dx, dy, puntaInfo(save.punta), 1)
        elseif k == 3 then
            local a = ARMAS[save.arma]
            for b = 0, 2 do color(a.col, 1 - b * 0.25); lg.rectangle("fill", 175 + b * 4, dy + 4 - b * 5 - (floor(tiempo * 8) % 3), 2, 4) end
        elseif k == 4 then Taller.P.dibIcono(dx, dy, save.perk, 1)
        else
            -- yunque
            color(C.gris); lg.rectangle("fill", dx - 7, dy - 3, 14, 3); lg.rectangle("fill", dx - 3, dy, 6, 3); lg.rectangle("fill", dx - 6, dy + 3, 12, 2)
            if floor(tiempo * 4) % 2 == 0 then color(C.naranja); lg.rectangle("fill", dx - 1 + rnd(-3, 3), dy - 6, 1, 1) end
        end
    end
    if lob.foco == "contenido" then textoCentro("IZQ/DER: CAMBIAR", 165, 1, C.gris) end
end

-- la ventana de FABRICAR PUNTAS va encima de todo (tambien de las barras)
Taller.P.tituloBase = Dib.titulo
function Dib.titulo()
    Taller.P.tituloBase()
    if G.lob.fabricar and Lob.TABS[G.lob.tab] == "EQUIPO" then Taller.P.dibFabricar() end
end

function Taller.P.dibFabricar()
    local lob = G.lob
    local lg = love.graphics
    color(C.negro, 0.75); lg.rectangle("fill", 0, 0, W, H)
    panel(4, 6, 192, 186, C.naranja)
    textoCentro("FABRICAR PUNTAS", 10, 1, C.naranja)
    textoCentro(save.horno and "TU HORNO ESTELAR ESTA LISTO" or "NECESITAS EL HORNO ESTELAR", 19, 1, save.horno and C.verde or C.rojo)
    for k, rc in ipairs(Taller.P.RECETAS) do
        local y = 30 + (k - 1) * 12
        local p = puntaInfo(rc.punta)
        local m = MIN[rc.mineral]
        local sel = (k == lob.fabSel)
        if sel then color(C.naranja, 0.22); lg.rectangle("fill", 7, y - 2, 186, 11); texto(">", 8, y, 1, C.naranja) end
        local pc = p.arcoiris and ARCOIRIS[floor(tiempo * 6) % 6 + 1] or p.col
        color(pc); lg.draw(ARTE.img, ARTE.TAL.abajo[1], 15, y - 1)
        texto(p.nombre:gsub("PUNTA ", ""), 24, y, 1, pc)
        texto(rc.cant .. " " .. m.nombre, 84, y, 1, m.col)
        local tiene = save.almacen[rc.mineral] or 0
        local estado, col
        if save.puntas[rc.punta] then estado, col = "TUYA", C.verde
        elseif tiene >= rc.cant then estado, col = "LISTA!", (floor(tiempo * 4) % 2 == 0) and C.amarillo or C.blanco
        else estado, col = tiene .. "/" .. rc.cant, C.cian end
        texto(estado, 191 - textoAncho(estado), y, 1, col)
    end
    local rc = Taller.P.RECETAS[lob.fabSel]
    local l = envolver(puntaInfo(rc.punta).txt, 180)
    for k = 1, min(2, #l) do textoCentro(l[k], 154 + (k - 1) * 8, 1, C.gris) end
    botones({{"A", "FABRICAR"}, {"B", "SALIR"}}, 176)
    if G.aviso then
        local a = G.aviso
        color(C.negro, 0.85); lg.rectangle("fill", 6, 128, 188, #a.lineas * 7 + 4)
        for k, ln in ipairs(a.lineas) do textoCentro(ln, 130 + (k - 1) * 7, 1, a.col) end
    end
end

-- =====================================================================
-- (idea de Maximo) COFRES EN LA MINA
--  * En las cuevas hay cofres escondidos. Mientras mas hondo, mejores.
--  * En los PLANETAS GIGANTES hay mas cofres y salen mas legendarios.
--  * Los tocas con tu robot y se abren ahi mismo, gratis (sin llaves).
--  * Cada cofre se abre una sola vez en cada sector.
-- =====================================================================
Taller.CM = {}
function Taller.CM.clave(nodo, k) return (save.galaxia or 1) .. ":" .. save.sector .. ":" .. nodo.i .. ":" .. k end
function Taller.CM.tomado(nodo, k) return (save.cofresMina or ""):find(";" .. Taller.CM.clave(nodo, k) .. ";", 1, true) ~= nil end

Taller.CM.generarBase = Mina.generar
function Mina.generar(nodo)
    local m = Taller.CM.generarBase(nodo)
    -- sector nuevo: se borran los cofres abiertos de antes
    local de = (save.galaxia or 1) * 1000 + save.sector
    if save.cofresMinaDe ~= de then save.cofresMinaDe, save.cofresMina = de, ";" end
    local g = love.math.newRandomGenerator((nodo.semilla or 1) + 777)
    -- local cuantos = 1 + ((nodo.prof or 0) >= 150 and 1 or 0) + (nodo.gigante and 3 or 0) + (nodo.cometa and 1 or 0)   (antes)
    -- (idea de Maximo) en los COMETAS hay MUCHOS cofres: 6 en un cometa, 10 en el HALLEY
    local halley = nodo.cometa and nodo.tc and nodo.tc.id == "halley"
    local cuantos = 1 + ((nodo.prof or 0) >= 150 and 1 or 0) + (nodo.gigante and 3 or 0) + (nodo.cometa and (halley and 9 or 5) or 0)
    local cand = {}
    local arenaA, arenaB = m.robot and m.robot.a0 - 1 or -1, m.robot and m.robot.piso or -1
    for r = SUP + 8, m.prof - 8 do
        if r < arenaA or r > arenaB then
            for c = 2, COLS - 1 do
                if m.mapa[r][c] == "." and m.mapa[r + 1][c] ~= "." and m.mapa[r + 1][c] ~= "~" and m.mapa[r - 1][c] == "." then cand[#cand + 1] = {c, r} end
            end
        end
    end
    m.cofres = {}
    for k = 1, min(cuantos, #cand) do
        local p = table.remove(cand, g:random(1, #cand))
        local d = p[2] - SUP
        -- la rareza segun la profundidad
        local x = g:random()
        local leg = min(0.2, d / 4000) + (nodo.gigante and 0.05 or 0)
        local epi = leg + min(0.3, d / 1200)
        local rar = epi + 0.3
        local r = (x < leg) and 4 or ((x < epi) and 3 or ((x < rar) and 2 or 1))
        -- (idea de Maximo) en el HALLEY no hay comunes: salen RAROS y EPICOS, y rara vez LEGENDARIO (6%)
        if halley then r = (x < 0.06) and 4 or ((x < 0.45) and 3 or 2)
        elseif nodo.cometa and r == 1 and x < 0.6 then r = 2 end   -- en los otros cometas casi no hay comunes
        if not Taller.CM.tomado(nodo, k) then m.cofres[#m.cofres + 1] = {c = p[1], r = p[2], rar = r, k = k} end
    end
    return m
end

Taller.CM.actBase = Mina.actualizar
function Mina.actualizar(dt)
    if G.cofre and G.estado == "mina" then return end   -- mientras se abre el cofre, la mina espera
    Taller.CM.actBase(dt)
    if G.estado ~= "mina" or not mina or not mina.cofres or G.rescate then return end
    for i = #mina.cofres, 1, -1 do
        local q = mina.cofres[i]
        local px, py = (q.c - 1) * T + 4, q.r * T
        if abs(j.x + 3 - px) < 7 and abs(j.y + j.h - py) < 6 then
            table.remove(mina.cofres, i)
            save.cofresMina = (save.cofresMina or ";") .. Taller.CM.clave(mina.nodo, q.k) .. ";"
            save.cofres = save.cofres + 1
            G.cofre = {r = q.rar, t = 0, premio = S.premioCofre(q.rar), abierto = false, golpe = 0, enMina = true}
            medalla("cofre")
            if q.rar == 4 then medalla("legendario") end
            sonar(SFX.raro)
            guardar()
            break
        end
    end
end

Taller.CM.dibBase = Dib.mina
function Dib.mina()
    Taller.CM.dibBase()
    if not mina or not mina.cofres then return end
    local cam = floor(G.camY + 0.5)
    for _, q in ipairs(mina.cofres) do
        local cx, yb = (q.c - 1) * T + 4, q.r * T - cam
        if yb > -10 and yb < H + 10 then
            local R = RAREZAS[q.rar]
            color(R.col, 0.15 + 0.1 * sin(tiempo * 3 + q.k)); love.graphics.circle("fill", cx, yb - 4, 7)
            Dib.cofreDibujo(cx, yb - 3.5 - floor(abs(sin(tiempo * 2 + q.k)) * 1.5), R.col, 0.5, false)
        end
    end
end

Taller.CM.hudBase = Dib.hudMina
function Dib.hudMina()
    Taller.CM.hudBase()
    if G.cofre and G.estado == "mina" then Dib.cofreAbriendo() end
end

-- =====================================================================
-- (idea de Maximo) EQUIPO COMO EN SUPERHERO.IO
--  * Tu robot GRANDE en medio, y alrededor sus cuadritos: ARMA, PUNTA, NAVE, PERK,
--    ARMADURA, GORRO, PINTURA, CARA, ESTELA y FABRICAR.
--  * Abajo: tu INVENTARIO de ese cuadrito, con lo REPETIDO (x2, x3...).
--  * Con A entras al inventario; izq/der eliges y se pone al momento.
-- =====================================================================
Taller.EQ = {}
--[==[ antes:
Taller.EQ.SLOTS = {
    {id = "arma", nombre = "ARMA"}, {id = "punta", nombre = "PUNTA"}, {id = "nave", nombre = "NAVE"}, {id = "perk", nombre = "PERK"}, {id = "armadura", nombre = "ARMAD."},
    {id = "gorro", nombre = "GORRO"}, {id = "pintura", nombre = "PINTURA"}, {id = "cara", nombre = "CARA"}, {id = "estela", nombre = "ESTELA"}, {id = "fabricar", nombre = "HACER"},
}
]==]
-- (idea de Maximo) FABRICAR PUNTAS se cambio al TALLER de la nave; aqui queda el ARMA del robot
Taller.EQ.SLOTS = {
    {id = "armaMina", nombre = "ARMA"}, {id = "punta", nombre = "PUNTA"}, {id = "arma", nombre = "DISPARO"}, {id = "nave", nombre = "NAVE"}, {id = "perk", nombre = "PERK"},
    {id = "armadura", nombre = "ARMAD."}, {id = "gorro", nombre = "GORRO"}, {id = "pintura", nombre = "PINTURA"}, {id = "cara", nombre = "CARA"}, {id = "estela", nombre = "ESTELA"},
}
Taller.EQ.POR_FILA = 11

-- ---------------------------------------------------------------- REPETIDOS: cuantas veces te salio cada cosa
Taller.EQ.premioBase = S.premioCofre
function S.premioCofre(r)
    local p = Taller.EQ.premioBase(r)
    save.rep = save.rep or {}
    local clave
    if p.icono == "perk" and not p.nuevo then clave = "perk:" .. p.id
    elseif p.sub and p.sub:sub(1, 8) == "REPETIDA" and p.id then clave = p.icono .. ":" .. p.id end
    if clave then save.rep[clave] = (save.rep[clave] or 0) + 1 end
    return p
end
function Taller.EQ.rep(icono, id) return (save.rep or {})[icono .. ":" .. tostring(id)] or 0 end

-- ---------------------------------------------------------------- lo que hay en cada cuadrito
function Taller.EQ.items(slot)
    local L = {}
    local function add(t) L[#L + 1] = t end
    if slot == "arma" then
        for i, a in ipairs(ARMAS) do if (save.armas[i] or 0) > 0 then
            add({nombre = a.nombre .. " NV" .. save.armas[i], txt = a.txt, col = a.col, puesto = save.arma == i, rep = Taller.EQ.rep("arma", i),
                icono = function(cx, cy) for b = -1, 1 do color(a.col); love.graphics.rectangle("fill", cx + b * 3, cy - 3 + abs(b) * 2, 1, 5) end end,
                poner = function() save.arma = i end})
        end end
    elseif slot == "punta" then
        for _, p in ipairs(PUNTAS) do if save.puntas[p.id] then
            add({nombre = p.nombre, txt = p.txt, col = p.col, puesto = save.punta == p.id, rep = Taller.EQ.rep("punta", p.id),
                icono = function(cx, cy) color(p.arcoiris and ARCOIRIS[floor(tiempo * 6) % 6 + 1] or p.col); love.graphics.draw(ARTE.img, ARTE.TAL.abajo[1], cx - 3, cy - 3) end,
                poner = function() save.punta = p.id end})
        end end
    elseif slot == "nave" then
        for i, n in ipairs(NAVES) do if save.naves[i] then
            add({nombre = n.nombre, txt = n.txt, col = C.cian, puesto = save.nave == i, rep = Taller.EQ.rep("nave", i),
                icono = function(cx, cy) Dib.nave(cx, cy, i, 1, false) end, poner = function() save.nave = i end})
        end end
    elseif slot == "perk" then
        for _, id in ipairs(Taller.P.ORDEN) do
            local nv = Taller.P.nivel(id)
            if id == "ninguno" or nv > 0 then
                local I = Taller.P.INFO[id]
                add({nombre = I.nombre .. ((nv > 0) and (" NV" .. nv) or ""), txt = I.txt(nv), col = I.col, puesto = save.perk == id, rep = Taller.EQ.rep("perk", id),
                    icono = function(cx, cy) Taller.P.dibIcono(cx, cy, id, 1) end, poner = function() save.perk = id end})
            end
        end
    elseif slot == "armadura" then
        local nv = save.blindaje
        add({nombre = "BLINDAJE NV" .. nv, txt = "TU ARMADURA: " .. valorDe("blindaje") .. " DE VIDA. A: IR A MEJORARLA", col = C.gris, puesto = true, rep = 0,
            icono = function(cx, cy) Taller.EQ.escudo(cx, cy, nv) end,
            usar = function() G.lob.tab = 4; G.lob.tienda = 4; G.lob.eqFoco = "slots"; sonar(SFX.menu) end})
    elseif slot == "armaMina" then
        for _, a in ipairs(Taller.AR.MINA) do if save.armasMina[a.id] then
            add({nombre = a.nombre, txt = a.txt .. ". Y: ATACAR. HAZ MAS EN EL TALLER", col = a.col, puesto = save.armaMina == a.id, rep = 0,
                icono = function(cx, cy) Taller.AR.icono(a.id, cx, cy, 1) end, poner = function() save.armaMina = a.id end})
        end end
    elseif slot == "fabricar" then
        for k, rc in ipairs(Taller.P.RECETAS) do
            local p = puntaInfo(rc.punta)
            local m = MIN[rc.mineral]
            local tiene = save.almacen[rc.mineral] or 0
            add({nombre = p.nombre, txt = save.puntas[rc.punta] and "YA LA TIENES" or ("NECESITA " .. rc.cant .. " DE " .. m.nombre .. " (TIENES " .. tiene .. "). A: FABRICAR"),
                col = p.col, puesto = save.puntas[rc.punta], rep = 0, listo = (not save.puntas[rc.punta]) and tiene >= rc.cant,
                icono = function(cx, cy)
                    color(p.arcoiris and ARCOIRIS[floor(tiempo * 6) % 6 + 1] or p.col); love.graphics.draw(ARTE.img, ARTE.TAL.abajo[1], cx - 3, cy - 4)
                    color(m.col); love.graphics.rectangle("fill", cx + 3, cy + 3, 2, 2)
                end,
                usar = function() Taller.P.fabricarPunta(k) end})
        end
    else   -- gorro, pintura, cara, estela (de ESTILO)
        add({nombre = "NINGUNO", txt = "SIN " .. slot:upper() .. ". COMPRA MAS EN LA ESTACION (ESTILO)", col = C.gris, puesto = (save[slot] or 0) == 0, rep = 0,
            icono = function(cx, cy) color(C.oscuro); love.graphics.rectangle("line", cx - 3.5, cy - 3.5, 7, 7); love.graphics.line(cx - 3, cy + 3, cx + 3, cy - 3) end,
            poner = function() save[slot] = 0 end})
        for i, e in ipairs(ESTILO) do
            local tiene = save.estilos[i] or (e.curar and (save.curados or 0) >= e.curar) or (e.robot and (save.robotsVencidos or 0) >= e.robot)
            if e.tipo == slot and tiene then
                add({nombre = e.nombre, txt = e.txt, col = e.col or C.blanco, puesto = save[slot] == i, rep = 0,
                    icono = function(cx, cy) Taller.EQ.iconoEstilo(cx, cy, slot, i) end,
                    poner = function() save[slot] = i; save.estilos[i] = true end})
            end
        end
    end
    return L
end

function Taller.EQ.escudo(cx, cy, nv)
    local lg = love.graphics
    color(ARTE.OSC); lg.polygon("fill", cx - 5, cy - 5, cx + 5, cy - 5, cx + 5, cy + 1, cx, cy + 6, cx - 5, cy + 1)
    color({0.6, 0.64, 0.75}); lg.polygon("fill", cx - 4, cy - 4, cx + 4, cy - 4, cx + 4, cy + 1, cx, cy + 5, cx - 4, cy + 1)
    color(C.blanco, 0.5); lg.rectangle("fill", cx - 3, cy - 3, 6, 1)
    color(C.azul); lg.rectangle("fill", cx - 1, cy - 2, 2, 5)
end

-- un robot chiquito con ese estilo puesto
function Taller.EQ.iconoEstilo(cx, cy, slot, i)
    if slot == "estela" then
        local e = ESTILO[i]
        color(e.arcoiris and ARCOIRIS[floor(tiempo * 8) % 6 + 1] or e.col); love.graphics.rectangle("fill", cx - 1, cy - 4, 3, 7)
        color(C.amarillo); love.graphics.rectangle("fill", cx - 1, cy - 4, 3, 2)
        return
    end
    local sobre = {}
    sobre[slot] = i
    local g = save.gorro
    if slot == "gorro" then save.gorro = i end
    Taller.dibRobot("q", cx - 3, cy - 2, 1, sobre)
    Corr.dibGorro(cx - 3, cy - 2, 1)
    save.gorro = g
end

-- ---------------------------------------------------------------- controles
Taller.EQ.accionBase = Lob.accion
function Lob.accion(a)
    local lob = G.lob
    if lob.fabricar or G.cofre or lob.ayuda or Lob.TABS[lob.tab] ~= "EQUIPO" or lob.foco ~= "contenido" or a == "l1" or a == "r1" or a == "start" then
        return Taller.EQ.accionBase(a)
    end
    lob.eqSlot = lob.eqSlot or 1
    lob.eqFoco = lob.eqFoco or "slots"
    local s = lob.eqSlot
    if lob.eqFoco == "slots" then
        local col, fila = (s <= 5) and 1 or 2, (s - 1) % 5 + 1
        if a == "arriba" then if fila > 1 then lob.eqSlot = s - 1 end; sonar(SFX.menu)
        elseif a == "abajo" then if fila < 5 then lob.eqSlot = s + 1 else lob.foco = "barra" end; sonar(SFX.menu)
        elseif a == "izq" or a == "der" then lob.eqSlot = (col == 1) and s + 5 or s - 5; sonar(SFX.menu)
        elseif a == "aceptar" then
            local L = Taller.EQ.items(Taller.EQ.SLOTS[s].id)
            lob.eqInv = 1
            for k, it in ipairs(L) do if it.puesto then lob.eqInv = k end end
            lob.eqFoco = "inv"; sonar(SFX.menu)
        elseif a == "atras" then return Taller.EQ.accionBase(a) end
        return
    end
    -- en el INVENTARIO
    local L = Taller.EQ.items(Taller.EQ.SLOTS[s].id)
    local n = #L
    local k = min(lob.eqInv or 1, max(1, n))
    local P = Taller.EQ.POR_FILA
    if a == "izq" then k = (k - 2) % n + 1
    elseif a == "der" then k = k % n + 1
    elseif a == "arriba" then if k > P then k = k - P else lob.eqFoco = "slots" end
    elseif a == "abajo" then if k + P <= n then k = k + P end
    elseif a == "atras" then lob.eqFoco = "slots"; sonar(SFX.menu); return
    elseif a == "aceptar" then
        local it = L[k]
        if it and it.usar then it.usar() else lob.eqFoco = "slots"; sonar(SFX.menu) end
        guardar()
        return
    end
    lob.eqInv = k
    sonar(SFX.menu)
    -- se pone al momento (para verlo en tu robot)
    local it = L[k]
    if it and it.poner and lob.eqFoco == "inv" then it.poner(); guardar() end
end

-- ---------------------------------------------------------------- dibujo
function Dib.tabEquipo()
    local lob = G.lob
    local lg = love.graphics
    lob.eqSlot = lob.eqSlot or 1
    lob.eqFoco = lob.eqFoco or "slots"
    local activo = lob.foco == "contenido"
    -- el ROBOT grande en medio, sobre una plataforma
    local cx, cy = 100, 62
    color(C.morado, 0.12 + 0.05 * sin(tiempo * 2)); lg.circle("fill", cx, cy, 34)
    color({0.25, 0.25, 0.38}); lg.ellipse("fill", cx, cy + 30, 26, 5)
    color(C.cian, 0.5); lg.ellipse("line", cx, cy + 30, 26, 5)
    local flota = floor(sin(tiempo * 2.5) * 2)
    lg.push()
    lg.translate(cx - 14, cy - 16 + flota)
    lg.scale(4, 4)
    -- llama del cohete (estela)
    local fl = 2 + floor(tiempo * 20) % 2
    color(Corr.colorEstela() or C.naranja); lg.rectangle("fill", 1, 7, 1, fl); lg.rectangle("fill", 4, 7, 1, fl)
    Taller.dibRobot("v", 0, 0, 1)
    Corr.dibGorro(0, 0, 1)
    -- el taladro con su punta
    local p = puntaInfo(save.punta)
    local pc = p.arcoiris and ARCOIRIS[floor(tiempo * 10) % 6 + 1] or p.col
    if save.punta == "normal" then pc = Taller.colorTaladro() or pc end
    color(pc); lg.draw(ARTE.img, ARTE.TAL.lado[floor(tiempo * 12) % 2 + 1], 6, 1)
    Taller.AR.icono(save.armaMina, -2, 4, -1)   -- el arma del robot en su otra mano
    lg.pop()
    -- el arma (disparitos que salen del robot)
    local a = ARMAS[save.arma]
    local t = (tiempo * 1.5) % 1
    color(a.col, 1 - t); lg.rectangle("fill", cx + 24 + t * 14, cy - 6 + flota, 3, 1)
    -- los cuadritos alrededor
    for i, S2 in ipairs(Taller.EQ.SLOTS) do
        local col, fila = (i <= 5) and 1 or 2, (i - 1) % 5 + 1
        local x = (col == 1) and 3 or 157
        local y = 20 + (fila - 1) * 17
        local sel = activo and lob.eqSlot == i
        local L = Taller.EQ.items(S2.id)
        local puesto
        for _, it in ipairs(L) do if it.puesto then puesto = it end end
        if S2.id == "fabricar" then puesto = L[1] end
        color(sel and C.panel or C.fondo, 0.92); lg.rectangle("fill", x, y, 40, 16)
        color(sel and ((lob.eqFoco == "inv") and C.verde or C.amarillo) or C.oscuro); lg.rectangle("line", x + 0.5, y + 0.5, 39, 15)
        texto(S2.nombre, x + 14, y + 2, 1, sel and C.amarillo or C.gris)
        local cuenta = (S2.id == "armadura") and ("NV" .. save.blindaje) or tostring(#L)
        if S2.id == "gorro" or S2.id == "pintura" or S2.id == "cara" or S2.id == "estela" then cuenta = tostring(#L - 1) end
        if S2.id == "perk" then cuenta = tostring(#L - 1) end
        if S2.id == "fabricar" then
            local listas = 0
            for _, it in ipairs(L) do if it.listo then listas = listas + 1 end end
            cuenta = (listas > 0) and (listas .. " LISTA") or ""
        end
        texto(cuenta, x + 14, y + 9, 1, (S2.id == "fabricar") and C.verde or C.cian)
        if puesto and puesto.icono then puesto.icono(x + 7, y + 8) end
        -- linea al robot
        if sel then color(C.amarillo, 0.3); lg.line((col == 1) and x + 40 or x, y + 8, cx, cy) end
    end
    -- INVENTARIO de abajo
    local S2 = Taller.EQ.SLOTS[lob.eqSlot]
    local L = Taller.EQ.items(S2.id)
    local P = Taller.EQ.POR_FILA
    local k = min(lob.eqInv or 1, max(1, #L))
    local enInv = activo and lob.eqFoco == "inv"
    local it = enInv and L[k] or nil
    if not it then for _, x in ipairs(L) do if x.puesto then it = x end end end
    it = it or L[1]
    -- nombre y que hace
    color(C.negro, 0.55); lg.rectangle("fill", 3, 106, 194, 17)
    if it then
        texto(it.nombre, 6, 108, 1, it.col)
        local l = envolver(it.txt or "", 188)
        if l[1] then texto(l[1], 6, 115, 1, C.blanco, 0.8) end
    end
    texto("INVENTARIO: " .. S2.nombre, 4, 126, 1, enInv and C.verde or C.gris)
    texto(enInv and "A: ELEGIR  B: VOLVER" or "A: VER INVENTARIO", 196 - textoAncho(enInv and "A: ELEGIR  B: VOLVER" or "A: VER INVENTARIO"), 126, 1, C.gris)
    local pag = floor((k - 1) / (P * 2))
    for q = 1, P * 2 do
        local idx = pag * P * 2 + q
        local x = 4 + ((q - 1) % P) * 17.5
        local y = 134 + floor((q - 1) / P) * 17
        local e = L[idx]
        color(C.fondo, 0.9); lg.rectangle("fill", x, y, 16, 16)
        if e then
            local bc = C.oscuro
            if e.puesto then bc = C.verde end
            if e.listo then bc = (floor(tiempo * 4) % 2 == 0) and C.amarillo or C.verde end
            if enInv and idx == k then bc = C.amarillo end
            color(bc); lg.rectangle("line", x + 0.5, y + 0.5, 15, 15)
            e.icono(floor(x + 8), floor(y + 8))
            if e.rep and e.rep > 0 then
                local r = "X" .. (e.rep + 1)
                color(C.negro, 0.8); lg.rectangle("fill", x + 16 - textoAncho(r) - 1, y + 10, textoAncho(r) + 1, 6)
                texto(r, x + 16 - textoAncho(r), y + 10, 1, C.amarillo)
            end
        else
            color(C.oscuro, 0.4); lg.rectangle("line", x + 0.5, y + 0.5, 15, 15)
        end
    end
    if #L > P * 2 then texto((pag + 1) .. "/" .. (floor((#L - 1) / (P * 2)) + 1), 186, 162, 1, C.gris) end
end

-- =====================================================================
-- (idea de Maximo) ARMAS
--  * ARMAS DEL ROBOT para la mina (Y para atacar): espada, pistola laser,
--    martillo, bumeran, bazuca y baston galactico. Se ven en su mano.
--  * 5 ARMAS NUEVAS para la NAVE (en la estacion y en los cofres).
--  * En el TALLER de la nave hay 3 pestanas: TALADROS, PUNTAS y ARMAS.
--  * AJUSTES: DISPARO SOLO o CON A en los viajes.
-- =====================================================================
Taller.AR = {tiros = {}, cd = 0, anim = 0}

-- ---------------------------------------------------------------- NAVE: armas nuevas
for _, a in ipairs({
    {id = "escopeta",  nombre = "ESCOPETA",  precio = 15000,  mejoras = {9000, 20000, 40000, 75000},      col = C.amarillo, txt = "MUCHOS PERDIGONES DE CERCA. CADA NIVEL, MAS"},
    {id = "anillo",    nombre = "ANILLO",    precio = 25000,  mejoras = {14000, 30000, 60000, 110000},    col = C.rosa,     txt = "DISPARA PARA TODOS LADOS A LA VEZ"},
    {id = "enjambre",  nombre = "ENJAMBRE",  precio = 40000,  mejoras = {20000, 45000, 90000, 160000},    col = C.rojo,     txt = "MUCHOS MISILES QUE BUSCAN SOLITOS"},
    {id = "tridente",  nombre = "TRIDENTE",  precio = 55000,  mejoras = {28000, 60000, 120000, 220000},   col = C.cian,     txt = "3 RAYOS LASER QUE ATRAVIESAN. NIVEL 4: 5 RAYOS"},
    {id = "nova",      nombre = "SUPERNOVA", precio = 150000, mejoras = {80000, 160000, 300000, 500000},  col = C.blanco,   txt = "BOLA DE PLASMA GIGANTE CON UN ANILLO DE CHISPAS"},
}) do ARMAS[#ARMAS + 1] = a end
CADENCIA.escopeta = {0.5, 0.46, 0.42, 0.38, 0.34}
CADENCIA.anillo   = {0.62, 0.56, 0.5, 0.45, 0.4}
CADENCIA.enjambre = {0.85, 0.78, 0.7, 0.62, 0.55}
CADENCIA.tridente = {0.15, 0.14, 0.12, 0.11, 0.1}
CADENCIA.nova     = {0.7, 0.64, 0.58, 0.52, 0.46}

Taller.AR.NAVE = {
    escopeta = function(L, x, y)
        local n = 4 + L
        local dmg = 0.7 + 0.15 * (L - 1)
        for k = 1, n do
            local ang = -math.pi / 2 + (k - (n + 1) / 2) * 0.11 + (rnd() - 0.5) * 0.05
            nuevoDisparo(x, y, cos(ang) * 210, sin(ang) * 210, dmg, "blaster")
        end
    end,
    anillo = function(L, x, y)
        local n = 8 + 2 * L
        local dmg = 0.8 + 0.2 * (L - 1)
        for k = 1, n do
            local ang = (k / n) * math.pi * 2 + tiempo
            nuevoDisparo(x, y + 4, cos(ang) * 150, sin(ang) * 150, dmg, "abanico")
        end
    end,
    enjambre = function(L, x, y)
        local n = 2 + L
        local dmg = 2 + 0.5 * (L - 1)
        for k = 1, n do nuevoDisparo(x + (k - (n + 1) / 2) * 4, y + 3, (k - (n + 1) / 2) * 25, -90, dmg, "misil") end
    end,
    tridente = function(L, x, y)
        local dmg = 0.6 + 0.15 * (L - 1)
        local angs = (L >= 4) and {-0.3, -0.15, 0, 0.15, 0.3} or {-0.18, 0, 0.18}
        for _, a in ipairs(angs) do nuevoDisparo(x, y, sin(a) * 310, -cos(a) * 310, dmg, "laser", true) end
    end,
    nova = function(L, x, y)
        nuevoDisparo(x, y, 0, -130, 6 + 2 * (L - 1), "plasma", true, 5)
        for k = 1, 6 do
            local ang = (k / 6) * math.pi * 2
            nuevoDisparo(x, y, cos(ang) * 120, sin(ang) * 120, 1 + 0.25 * (L - 1), "abanico")
        end
    end,
}

-- ---------------------------------------------------------------- ROBOT: armas de la mina
Taller.AR.MINA = {
    {id = "espada",   nombre = "ESPADA ESTELAR",  col = C.cian,     mineral = 1,  cant = 15, cad = 0.32, tipo = "corte",   dmg = 1, txt = "CORTE RAPIDO DE CERCA. LA PRIMERA ESPADA"},
    {id = "pistola",  nombre = "PISTOLA LASER",   col = C.verde,    mineral = 2,  cant = 20, cad = 0.4,  tipo = "tiro",    dmg = 1, txt = "DISPARA UN RAYO DERECHO HASTA LA PARED"},
    {id = "martillo", nombre = "MARTILLO GIGANTE", col = C.naranja, mineral = 4,  cant = 18, cad = 0.85, tipo = "golpe",   dmg = 2, txt = "GOLPE AL PISO QUE PEGA A TODOS ALREDEDOR"},
    {id = "bumeran",  nombre = "BUMERAN",         col = C.amarillo, mineral = 6,  cant = 12, cad = 0.7,  tipo = "bumeran", dmg = 1, txt = "VA Y REGRESA. ATRAVIESA PAREDES Y BICHOS"},
    {id = "bazuca",   nombre = "BAZUCA",          col = C.rojo,     mineral = 7,  cant = 15, cad = 1.1,  tipo = "cohete",  dmg = 3, txt = "COHETE QUE EXPLOTA Y PEGA A TODOS CERCA"},
    {id = "baston",   nombre = "BASTON GALACTICO", col = C.morado,  mineral = 10, cant = 8,  cad = 0.55, tipo = "estrellas", dmg = 2, txt = "3 ESTRELLAS MAGICAS QUE PEGAN FUERTE"},
}
function Taller.AR.info(id)
    for _, a in ipairs(Taller.AR.MINA) do if a.id == id then return a end end
    return Taller.AR.MINA[1]
end

-- dibujito de cada arma del robot (cx, cy = centro; mira = 1 derecha, -1 izquierda)
--[==[ antes: (creaba una funcion y tablas de colores nuevas cada vez: basura en cada cuadro)
function Taller.AR.icono(id, cx, cy, mira)
    local lg = love.graphics
    mira = mira or 1
    local function px(x, y, w, h) lg.rectangle("fill", cx + ((mira > 0) and x or (-x - w)), cy + y, w, h) end
    if id == "espada" then
        color(C.blanco); px(-1, -4, 1, 5); color(C.cian); px(0, -4, 1, 5)
        color(C.amarillo); px(-2, 1, 4, 1); color({0.5, 0.3, 0.15}); px(-1, 2, 2, 2)
    elseif id == "pistola" then
        color(C.gris); px(-3, -1, 6, 2); color(C.verde); px(3, -1, 1, 1); color({0.3, 0.3, 0.35}); px(-3, 1, 2, 2)
    elseif id == "martillo" then
        color({0.55, 0.55, 0.6}); px(-3, -3, 6, 3); color(C.naranja); px(-3, -3, 6, 1); color({0.5, 0.3, 0.15}); px(-1, 0, 2, 4)
    elseif id == "bumeran" then
        color(C.amarillo); px(-3, -3, 2, 2); px(-2, -1, 2, 2); px(0, 0, 2, 2); px(2, -1, 2, 2); px(3, -3, 1, 2)
    elseif id == "bazuca" then
        color(C.rojo); px(-3, -2, 7, 3); color(C.oscuro); px(4, -2, 1, 3); color(C.amarillo); px(-2, -2, 1, 1); color({0.3, 0.3, 0.35}); px(-1, 1, 2, 2)
    elseif id == "baston" then
        color({0.5, 0.3, 0.15}); px(0, -1, 1, 5)
        color((floor(tiempo * 6) % 2 == 0) and C.amarillo or C.blanco); px(-1, -4, 3, 1); px(0, -5, 1, 3)
        color(C.morado); px(0, -4, 1, 1)
    end
end
]==]
-- (3.0) optimizado: se dibuja igualito, pero sin crear funciones ni tablas en cada cuadro
Taller.AR.COL = {cafe = {0.5, 0.3, 0.15}, gris = {0.3, 0.3, 0.35}, metal = {0.55, 0.55, 0.6}}
Taller.AR.PX = {cx = 0, cy = 0, mira = 1}
function Taller.AR.px(x, y, w, h)
    local P = Taller.AR.PX
    love.graphics.rectangle("fill", P.cx + ((P.mira > 0) and x or (-x - w)), P.cy + y, w, h)
end
function Taller.AR.icono(id, cx, cy, mira)
    local P, px, K = Taller.AR.PX, Taller.AR.px, Taller.AR.COL
    P.cx, P.cy, P.mira = cx, cy, mira or 1
    if id == "espada" then
        color(C.blanco); px(-1, -4, 1, 5); color(C.cian); px(0, -4, 1, 5)
        color(C.amarillo); px(-2, 1, 4, 1); color(K.cafe); px(-1, 2, 2, 2)
    elseif id == "pistola" then
        color(C.gris); px(-3, -1, 6, 2); color(C.verde); px(3, -1, 1, 1); color(K.gris); px(-3, 1, 2, 2)
    elseif id == "martillo" then
        color(K.metal); px(-3, -3, 6, 3); color(C.naranja); px(-3, -3, 6, 1); color(K.cafe); px(-1, 0, 2, 4)
    elseif id == "bumeran" then
        color(C.amarillo); px(-3, -3, 2, 2); px(-2, -1, 2, 2); px(0, 0, 2, 2); px(2, -1, 2, 2); px(3, -3, 1, 2)
    elseif id == "bazuca" then
        color(C.rojo); px(-3, -2, 7, 3); color(C.oscuro); px(4, -2, 1, 3); color(C.amarillo); px(-2, -2, 1, 1); color(K.gris); px(-1, 1, 2, 2)
    elseif id == "baston" then
        color(K.cafe); px(0, -1, 1, 5)
        color((floor(tiempo * 6) % 2 == 0) and C.amarillo or C.blanco); px(-1, -4, 3, 1); px(0, -5, 1, 3)
        color(C.morado); px(0, -4, 1, 1)
    end
end

-- ---------------------------------------------------------------- pegarle a algo
function Taller.AR.pegar(x, y, rx, ry, dmg)
    local alguien = false
    for i = #mina.bichos, 1, -1 do
        local b = mina.bichos[i]
        if abs(b.x + 3 - x) < rx and abs(b.y + 3 - y) < ry then
            local premio = premioBicho(b)
            save.dinero = save.dinero + premio
            save.total = save.total + premio
            flotar("+$" .. premio, b.x - 4, b.y - 6, C.amarillo)
            chispazo(b.x + 3, b.y + 3, 10, {C.blanco, C.amarillo})
            quitar(mina.bichos, i)
            alguien = true
        end
    end
    local r = mina.robot
    if r and r.estado ~= "dormido" and r.estado ~= "roto" then
        local R2 = Gig.R
        if x + rx > r.x and x - rx < r.x + R2.W and y + ry > r.y and y - ry < r.y + R2.H then
            R2.danarRobot(r, dmg, x, y)
            alguien = true
        end
    end
    if alguien then sonar(SFX.explota) end
    return alguien
end

function Taller.AR.atacar()
    if Taller.AR.cd > 0 or G.rescate or not mina then return end
    local a = Taller.AR.info(save.armaMina)
    if not save.armasMina[a.id] then return end
    Taller.AR.cd = a.cad
    Taller.AR.anim = 0.2
    local m = j.mira or 1
    local cx, cy = j.x + 3, j.y + 3.5
    if a.tipo == "corte" then
        chispazo(cx + m * 8, cy, 4, {C.cian, C.blanco})
        Taller.AR.pegar(cx + m * 8, cy, 9, 8, a.dmg)
        sonar(SFX.golpe)
    elseif a.tipo == "golpe" then
        G.temblor = 0.18
        chispazo(cx, cy + 4, 12, {C.naranja, C.gris})
        Taller.AR.pegar(cx, cy, 22, 14, a.dmg)
        sonar(SFX.golpe)
    else
        local T2 = Taller.AR.tiros
        if a.tipo == "tiro" then T2[#T2 + 1] = {x = cx + m * 4, y = cy, vx = m * 200, vy = 0, t = 0, tipo = "tiro", dmg = a.dmg}
        elseif a.tipo == "bumeran" then T2[#T2 + 1] = {x = cx, y = cy, vx = m * 150, vy = 0, t = 0, tipo = "bumeran", dmg = a.dmg, golpeados = {}}
        elseif a.tipo == "cohete" then T2[#T2 + 1] = {x = cx + m * 4, y = cy, vx = m * 120, vy = 0, t = 0, tipo = "cohete", dmg = a.dmg}
        elseif a.tipo == "estrellas" then
            for k = -1, 1 do T2[#T2 + 1] = {x = cx + m * 4, y = cy, vx = m * 150, vy = k * 45, t = 0, tipo = "estrella", dmg = a.dmg} end
        end
        sonar(SFX.disparo)
    end
end

function Taller.AR.explotar(x, y, dmg)
    G.temblor = 0.2
    chispazo(x, y, 16, {C.rojo, C.naranja, C.amarillo})
    Taller.AR.pegar(x, y, 20, 20, dmg)
    sonar(SFX.explota)
end

function Taller.AR.actualizar(dt)
    Taller.AR.cd = max(0, Taller.AR.cd - dt)
    Taller.AR.anim = max(0, Taller.AR.anim - dt)
    local T2 = Taller.AR.tiros
    for i = #T2, 1, -1 do
        local s = T2[i]
        s.t = s.t + dt
        local quitarlo = false
        if s.tipo == "bumeran" then
            if s.t > 0.35 then
                local dx, dy = j.x + 3 - s.x, j.y + 3 - s.y
                local d = max(1, sqrt(dx * dx + dy * dy))
                s.vx, s.vy = dx / d * 170, dy / d * 170
                if d < 6 or s.t > 2 then quitarlo = true end
            end
            s.x, s.y = s.x + s.vx * dt, s.y + s.vy * dt
            for k, b in ipairs(mina.bichos) do
                if not s.golpeados[b] and abs(b.x + 3 - s.x) < 6 and abs(b.y + 3 - s.y) < 6 then s.golpeados[b] = true end
            end
            Taller.AR.pegar(s.x, s.y, 5, 5, s.dmg)
        else
            s.x, s.y = s.x + s.vx * dt, s.y + s.vy * dt
            local c, r = floor(s.x / T) + 1, floor(s.y / T) + 1
            if s.x < 0 or s.x > COLS * T or s.t > 1.5 or solido(c, r) then
            -- (antes) if s.x < 0 or s.x > W or s.t > 1.5 or solido(c, r) then
                quitarlo = true
                if s.tipo == "cohete" then Taller.AR.explotar(s.x, s.y, s.dmg)
                else chispazo(s.x, s.y, 3, {C.blanco}) end
            elseif Taller.AR.pegar(s.x, s.y, 5, 5, s.dmg) then
                quitarlo = true
                if s.tipo == "cohete" then Taller.AR.explotar(s.x, s.y, s.dmg) end
            end
        end
        if quitarlo then quitar(T2, i) end
    end
end

Taller.AR.generarBase = Mina.generar
function Mina.generar(nodo)
    Taller.AR.tiros = {}
    return Taller.AR.generarBase(nodo)
end

Taller.AR.actBase = Mina.actualizar
function Mina.actualizar(dt)
    Taller.AR.actBase(dt)
    if G.estado == "mina" and mina and not G.cofre then Taller.AR.actualizar(dt) end
end

Taller.AR.dibBase = Dib.mina
function Dib.mina()
    Taller.AR.dibBase()
    if not mina then return end
    local lg = love.graphics
    local cam = floor(G.camY + 0.5)
    for _, s in ipairs(Taller.AR.tiros) do
        local x, y = floor(s.x), floor(s.y) - cam
        if s.tipo == "tiro" then color(C.verde); lg.rectangle("fill", x - 3, y, 6, 1); color(C.blanco); lg.rectangle("fill", x - 1, y, 2, 1)
        elseif s.tipo == "bumeran" then
            lg.push(); lg.translate(x, y); lg.rotate(s.t * 18)
            color(C.amarillo); lg.rectangle("fill", -3, -1, 6, 2); lg.rectangle("fill", -1, -3, 2, 3)
            lg.pop()
        elseif s.tipo == "cohete" then color(C.rojo); lg.rectangle("fill", x - 2, y - 1, 4, 2); color(C.amarillo); lg.rectangle("fill", x - ((s.vx > 0) and 3 or -2), y - 1, 1, 2)
        elseif s.tipo == "estrella" then
            color((floor(tiempo * 12) % 2 == 0) and C.amarillo or C.morado)
            lg.rectangle("fill", x - 1, y - 2, 2, 4); lg.rectangle("fill", x - 2, y - 1, 4, 2)
        end
    end
end

-- el arma en la mano del robot (y el corte cuando ataca)
Taller.AR.robotBase = Dib.robot
function Dib.robot(x, y, mira, helice, parpadeo)
    Taller.AR.robotBase(x, y, mira, helice, parpadeo)
    if G.estado ~= "mina" or not save.armasMina or not save.armasMina[save.armaMina] then return end
    local m = mira or 1
    local an = Taller.AR.anim
    if an > 0 then
        -- atacando: el arma va al frente
        Taller.AR.icono(save.armaMina, floor(x + 3 + m * 7), floor(y + 3), m)
        local a = Taller.AR.info(save.armaMina)
        if a.tipo == "corte" then color(C.blanco, an * 4); love.graphics.arc("line", "open", x + 3 + m * 3, y + 3, 9, (m > 0) and -1.2 or 1.94, (m > 0) and 1.2 or 4.34) end
    else
        -- guardada en la espalda
        Taller.AR.icono(save.armaMina, floor(x + 3 - m * 5), floor(y + 2), -m)
    end
end

-- ---------------------------------------------------------------- TALLER: 3 pestanas
Taller.AR.TABS = {"TALADROS", "PUNTAS", "ARMAS"}

function Taller.AR.lista(tab)
    local L = {}
    if tab == 2 then
        for k, rc in ipairs(Taller.P.RECETAS) do
            local p = puntaInfo(rc.punta)
            L[#L + 1] = {nombre = p.nombre:gsub("PUNTA ", ""), col = p.arcoiris and ARCOIRIS[floor(tiempo * 6) % 6 + 1] or p.col, mineral = rc.mineral, cant = rc.cant,
                tuya = save.puntas[rc.punta], txt = p.txt, horno = true,
                icono = function(x, y, c) color(c); love.graphics.draw(ARTE.img, ARTE.TAL.abajo[1], x - 3, y - 4) end,
                fabricar = function() Taller.P.fabricarPunta(k) end}
        end
    else
        for _, a in ipairs(Taller.AR.MINA) do
            L[#L + 1] = {nombre = a.nombre, col = a.col, mineral = a.mineral, cant = a.cant, tuya = save.armasMina[a.id], txt = a.txt,
                icono = function(x, y) Taller.AR.icono(a.id, x, y, 1) end,
                fabricar = function() Taller.AR.fabricar(a) end}
        end
    end
    return L
end

function Taller.AR.fabricar(a)
    local m = MIN[a.mineral]
    if save.armasMina[a.id] then
        save.armaMina = a.id
        avisar("TE PUSISTE " .. a.nombre, a.col, 1.5); sonar(SFX.menu); guardar(); return
    end
    local tiene = save.almacen[a.mineral] or 0
    if tiene < a.cant then avisar("TE FALTAN " .. (a.cant - tiene) .. " DE " .. m.nombre .. ". SE GUARDAN SOLOS AL VENDER", C.rojo, 2.5); sonar(SFX.no); return end
    save.almacen[a.mineral] = tiene - a.cant
    save.armasMina[a.id] = true
    save.armaMina = a.id
    sonar(SFX.compra)
    G.flash = 0.3
    avisar("FABRICASTE " .. a.nombre .. "! Y: ATACAR EN LA MINA", C.verde, 3)
    guardar()
end

Taller.AR.accionBase = Taller.accion
function Taller.accion(a)
    local m = G.menu
    m.tTab = m.tTab or 1
    if a == "izq" or a == "der" or a == "l1" or a == "r1" then
        m.tTab = (m.tTab - 1 + ((a == "izq" or a == "l1") and -1 or 1)) % 3 + 1
        m.tSel = 1
        sonar(SFX.menu)
        return
    end
    if m.tTab == 1 then return Taller.AR.accionBase(a) end
    local L = Taller.AR.lista(m.tTab)
    local n = #L
    m.tSel = min(m.tSel or 1, n)
    if a == "arriba" then m.tSel = (m.tSel - 2) % n + 1; sonar(SFX.menu)
    elseif a == "abajo" then m.tSel = m.tSel % n + 1; sonar(SFX.menu)
    elseif a == "aceptar" then L[m.tSel].fabricar()
    elseif a == "atras" or a == "start" then G.estado = "naveMenu"; sonar(SFX.menu) end
end

Taller.AR.dibujarBase = Taller.dibujar
function Taller.dibujar()
    local lg = love.graphics
    local m = G.menu
    m.tTab = m.tTab or 1
    if m.tTab == 1 then
        Taller.AR.dibujarBase()
    else
        color(C.negro, 0.6); lg.rectangle("fill", 0, 0, W, H)
        panel(4, 8, 192, 178, C.naranja)
        local L = Taller.AR.lista(m.tTab)
        m.tSel = min(m.tSel or 1, #L)
        textoCentro((m.tTab == 2) and "FABRICAR PUNTAS" or "ARMAS DE TU ROBOT", 13, 1, C.naranja)
        if m.tTab == 2 then textoCentro(save.horno and "TU HORNO ESTELAR ESTA LISTO" or "NECESITAS EL HORNO ESTELAR", 22, 1, save.horno and C.verde or C.rojo)
        else textoCentro("CON UN SOLO MINERAL. Y: ATACAR EN LA MINA", 22, 1, C.blanco) end
        local paso = (m.tTab == 2) and 11 or 18
        for k, it in ipairs(L) do
            local y = 33 + (k - 1) * paso
            local sel = (k == m.tSel)
            if sel then color(C.naranja, 0.22); lg.rectangle("fill", 7, y - 2, 186, paso - 1); texto(">", 8, y, 1, C.naranja) end
            it.icono(18, y + 2, it.col)
            texto(it.nombre, 26, y, 1, it.col)
            local mn = MIN[it.mineral]
            texto(it.cant .. " " .. mn.nombre, 104, y, 1, mn.col)
            local tiene = save.almacen[it.mineral] or 0
            local estado, col
            if it.tuya then
                estado, col = "TUYA", C.verde
                if m.tTab == 3 and save.armaMina == Taller.AR.MINA[k].id then estado = "PUESTA" end
            elseif tiene >= it.cant then estado, col = "LISTA!", (floor(tiempo * 4) % 2 == 0) and C.amarillo or C.blanco
            else estado, col = tiene .. "/" .. it.cant, C.cian end
            texto(estado, 192 - textoAncho(estado), y, 1, col)
            if m.tTab == 3 then texto(it.txt, 26, y + 7, 1, C.gris, 0.8) end
        end
        if m.tTab == 2 then
            local l = envolver(L[m.tSel].txt or "", 180)
            if l[1] then textoCentro(l[1], 156, 1, C.gris) end
        end
        botones({{"A", (m.tTab == 3 and L[m.tSel].tuya) and "PONER" or "FABRICAR"}, {"B", "SALIR"}}, 172)
    end
    -- pestanas arriba
    for k, nm in ipairs(Taller.AR.TABS) do
        local x = 4 + (k - 1) * 64
        local sel = (k == m.tTab)
        color(sel and C.naranja or C.fondo, sel and 1 or 0.9); lg.rectangle("fill", x, 0, 62, 8)
        texto(nm, x + 31 - textoAncho(nm) / 2, 2, 1, sel and C.negro or C.gris)
    end
    texto("<", 0, 2, 1, C.amarillo); texto(">", W - 4, 2, 1, C.amarillo)
    if m.tTab ~= 1 and G.aviso then
        local a = G.aviso
        color(C.negro, 0.85); lg.rectangle("fill", 6, 136, 188, #a.lineas * 7 + 4)
        for k, ln in ipairs(a.lineas) do textoCentro(ln, 138 + (k - 1) * 7, 1, a.col) end
    end
end

-- los minerales para las armas tambien se guardan solos al vender
Taller.AR.guardarBase = Taller.guardar
function Taller.guardar(i, n)
    local g = Taller.AR.guardarBase(i, n)
    n = n - g
    if n <= 0 then return g end
    local quiere = 0
    for _, rc in ipairs(Taller.P.RECETAS) do if rc.mineral == i and not save.puntas[rc.punta] then quiere = quiere + rc.cant end end
    for _, a in ipairs(Taller.AR.MINA) do if a.mineral == i and not save.armasMina[a.id] then quiere = quiere + a.cant end end
    local t = Taller.TAL[i]
    if t and not save.fab[i] and t.f > Taller.base() then quiere = quiere + t.cant end
    local extra = max(0, min(n, quiere - (save.almacen[i] or 0)))
    save.almacen[i] = (save.almacen[i] or 0) + extra
    return g + extra
end

-- =====================================================================
-- (idea de Maximo) QUE HAY DE NUEVO?
--  * La primera vez que entras despues de una actualizacion sale esta
--    ventana con todo lo nuevo. Tambien esta en AJUSTES.
--  * Cada actualizacion: subir Taller.NV.VER y poner arriba lo nuevo (v = VER).
-- =====================================================================
-- Taller.NV = {VER = 11}   (antes)
-- Taller.NV = {VER = 12}   (antes)
-- Taller.NV = {VER = 13}   (antes)
-- Taller.NV = {VER = 14}   (antes)
-- Taller.NV = {VER = 15}   (antes)
-- Taller.NV = {VER = 16}   -- (3.0)   (antes)
-- Taller.NV = {VER = 17}   -- (galaxia doom)   (antes)
-- Taller.NV = {VER = 18}   -- (logros) (texturas)   (antes)
Taller.NV = {VER = 19}   -- (4.0)
local function nvRoca(x, y)
    color({0.25, 0.1, 0.15}); love.graphics.rectangle("fill", x - 4, y - 4, 8, 8)
    color(C.rojo); love.graphics.rectangle("fill", x - 2, y - 2, 2, 2); love.graphics.rectangle("fill", x + 1, y + 1, 2, 1)
end
Taller.NV.LISTA = {
    -- (3.0) ACTUALIZACION 3.0 DOOMSDAY
    {v = 16, col = C.rojo,     t = "ACTUALIZACION 3.0: DOOMSDAY!", d = "UN EVENTO EPICO, ENEMIGO NUEVO, PERKS, PREMIOS Y MAS",
        i = function(x, y) texto("3.0", x - 6, y - 2, 1, (floor(tiempo * 4) % 2 == 0) and C.rojo or C.amarillo) end},
    {v = 16, col = C.rojo,     t = "!! DOOMSDAY !!",            d = "A VECES EL NUCLEO SE VUELVE INESTABLE. AGUANTA LA CUENTA O ESCAPA A TU NAVE",
        i = function(x, y) color(C.rojo, 0.5 + 0.5 * sin(tiempo * 8)); love.graphics.circle("fill", x, y, 5); texto("!", x - 1, y - 2, 1, C.amarillo) end},
    {v = 16, col = C.rojo,     t = "CHOQUE DE MUNDOS",          d = "A VECES DOS PLANETAS CHOCAN EN EL MAPA Y NACE EL PLANETA DOOMSDAY",
        i = function(x, y) Taller.V3.dibPlanetaDoom(x, y, 4) end},
    {v = 16, col = C.rosa,     t = "DOOMSITA",                  d = "MINERAL NUEVO DEL PLANETA DOOMSDAY. LO SUELTAN LOS METEORITOS Y EL REY",
        i = function(x, y) Taller.V3.dibDoomsita(x - 2, y - 3) end},
    {v = 16, col = {1, 0.45, 0.2}, t = "FABRICA DOOMSDAY",      d = "CON DOOMSITA, EN TIENDA ESTILO: TALADRO, TRAJE ANTILAVA Y NAVE BLINDADA",
        i = function(x, y) Taller.V3.dibDoomsita(x - 2, y - 3); color(C.amarillo); love.graphics.rectangle("fill", x + 2, y + 2, 2, 2) end},
    -- {v = 16, col = C.morado,   t = "EL REY DEL FIN",            d = "EL VILLANO DEL DOOMSDAY. AL FINAL BAJA COMO JEFE: VENCELO O AGUANTA!",   (antes)
    {v = 16, col = C.cian,     t = "EL REY DEL FIN",            d = "VILLANO DE TRAJE AZUL Y CORONA. ES EL JEFE FINAL: VENCELO O AGUANTA",
        i = function(x, y) Taller.V3.dibRey(x, y + 1, 0.4) end},
    {v = 16, col = C.naranja,  t = "METEORITOS Y MAGMA",        d = "EN EL DOOMSDAY CAEN METEORITOS Y EL MAGMA SUBE. VUELA HACIA ARRIBA!",
        i = function(x, y) Taller.V3.dibMeteoro(x + 1, y + 1, 1) end},
    {v = 16, col = C.amarillo, t = "ESTRELLAS FUGACES",         d = "ALGUNOS METEORITOS DEJAN UNA ESTRELLA QUE VALE MUCHO DINERO",
        i = function(x, y) Taller.V3.dibEstrella(x - 2, y - 2) end},
    {v = 16, col = C.rojo,     t = "PINTURA Y CASCO DOOMSDAY",  d = "PREMIOS EXCLUSIVOS: SOBREVIVE 1 Y 3 DOOMSDAY. SE PONEN EN EQUIPO",
        i = function(x, y) Taller.V3.iconoDoom(x, y) end},
    {v = 16, col = C.amarillo, t = "FIEBRE DE ORO",             d = "A VECES, 20 SEGUNDOS EN QUE CADA MINERAL TE DA DINERO EXTRA",
        i = function(x, y) color(MIN[4].col); love.graphics.polygon("fill", x - 3, y - 2, x + 3, y - 2, x, y + 4); color(C.blanco, 0.5 + 0.5 * sin(tiempo * 6)); love.graphics.rectangle("fill", x - 1, y - 1, 1, 1) end},
    {v = 16, col = {0.85, 0.55, 0.4}, t = "GUSANO DE ROCA",     d = "ENEMIGO DESDE 25 M QUE ATRAVIESA LA PIEDRA. PEGALE CON TU ARMA",
        i = function(x, y) Taller.V3.dibGusanito(x, y) end},
    {v = 16, col = {1, 0.45, 0.1}, t = "PERKS ANTIMAGMA Y TESORERO", d = "SALEN EN COFRES: MENOS DANO EN EL DOOMSDAY Y MAS DINERO DE LAS GEMAS",
        i = function(x, y) Taller.P.dibIcono(x, y, "antimagma", 1) end},
    {v = 16, col = C.amarillo, t = "4 MEDALLAS NUEVAS",         d = "DOOMSDAY, 5 DOOMSDAY, FIEBRE DE ORO Y GUSANO DE ROCA",
        i = function(x, y) color(C.amarillo); love.graphics.circle("fill", x, y, 3); color(C.naranja); love.graphics.circle("fill", x, y, 1.5) end},
    {v = 15, col = C.azul,     t = "COFRES EN LOS COMETAS",     d = "6 COFRES EN CADA COMETA Y 10 EN EL HALLEY",
        i = function(x, y) Dib.cofreDibujo(x, y, RAREZAS[3].col, 0.5, false) end},
    {v = 15, col = C.amarillo, t = "HALLEY: RAROS Y EPICOS",    d = "Y A VECES... UN COFRE LEGENDARIO!",
        i = function(x, y) Dib.cofreDibujo(x, y, RAREZAS[4].col, 0.5, false) end},
    {v = 14, col = C.amarillo, t = "ACTUALIZACION 2.0!",        d = "PERKS NUEVOS, COMBOS Y TODO MAS RAPIDO",
        i = function(x, y) texto("2.0", x - 6, y - 2, 1, C.amarillo) end},
    {v = 14, col = C.verde,    t = "PERK REGENERA",             d = "SI NO TE PEGAN, TU ROBOT SE CURA SOLITO",
        i = function(x, y) Taller.P.dibIcono(x, y, "regenera", 1) end},
    {v = 14, col = C.naranja,  t = "PERK GASOLINERO",           d = "TU ROBOT GASTA MENOS GASOLINA",
        i = function(x, y) Taller.P.dibIcono(x, y, "gasolinero", 1) end},
    {v = 14, col = C.amarillo, t = "PERK VELOZ",                d = "TU ROBOT CAMINA MAS RAPIDO",
        i = function(x, y) Taller.P.dibIcono(x, y, "veloz", 1) end},
    {v = 14, col = C.naranja,  t = "COMBOS DE MINERALES",       d = "SACA MINERALES SEGUIDO Y GANA DINERO EXTRA",
        i = function(x, y) texto("X3", x - 4, y - 2, 1, C.naranja) end},
    {v = 13, col = C.cian,     t = "EL PLANETA ES REDONDO",     d = "CAMINA HACIA UN LADO Y DARAS LA VUELTA AL PLANETA",
        i = function(x, y) color(C.cian); love.graphics.circle("line", x, y, 4); love.graphics.rectangle("fill", x + 3, y - 1, 2, 2) end},
    {v = 13, col = C.rojo,     t = "ESCAPE COMO PELICULA",      d = "LA NAVE VIENE AL FRENTE Y EL PLANETA EXPLOTA AL FONDO",
        i = function(x, y) color(C.negro); love.graphics.rectangle("fill", x - 5, y - 4, 10, 2); love.graphics.rectangle("fill", x - 5, y + 2, 10, 2); color(C.naranja); love.graphics.circle("fill", x + 2, y, 2) end},
    {v = 12, col = C.naranja,  t = "PLANETAS GIGANTES ANCHOS",  d = "3 PANTALLAS DE ANCHO. LA CAMARA TE SIGUE A LOS LADOS",
        i = function(x, y) color(C.naranja); texto("<", x - 5, y - 2, 1, C.naranja); texto(">", x + 2, y - 2, 1, C.naranja) end},
    {v = 12, col = C.rojo,     t = "ESCAPE CON EXPLOSION",      d = "TU ROBOT SUBE A LA NAVE Y EL PLANETA EXPLOTA ATRAS. 5 TIPOS",
        i = function(x, y) color(ARCOIRIS[floor(tiempo * 6) % 6 + 1]); love.graphics.circle("fill", x, y, 3 + sin(tiempo * 5)) end},
    {v = 12, col = C.gris,     t = "DERRUMBES Y PERSECUCION",   d = "SI EL PLANETA VA A EXPLOTAR SE CAE EL TECHO. SUENA MUSICA DE PERSECUCION",
        i = function(x, y) color({0.5, 0.45, 0.4}); love.graphics.rectangle("fill", x - 2, y - 4 + (floor(tiempo * 8) % 6), 4, 4) end},
    {v = 12, col = C.rosa,     t = "EL PARASITO",               d = "EN PLANETAS CORRUPTOS. MENOS DE 80%: VENCELO Y SE SALVA. 80% O MAS: HUYE!",
        i = function(x, y) color({0.55, 0.12, 0.6}); love.graphics.ellipse("fill", x, y, 4, 3); color(C.amarillo); love.graphics.circle("fill", x, y - 1, 1.5) end},
    {v = 12, col = C.verde,    t = "MEJORA DE SUERTE",          d = "EN MEJORAS: MINERALES DOBLES Y COFRES MEJORES. HASTA NIVEL 100",
        i = function(x, y) color(C.verde); love.graphics.circle("fill", x - 1.5, y - 1.5, 1.6); love.graphics.circle("fill", x + 1.5, y - 1.5, 1.6); love.graphics.circle("fill", x - 1.5, y + 1.5, 1.6); love.graphics.circle("fill", x + 1.5, y + 1.5, 1.6) end},
    {v = 12, col = C.rosa,     t = "TIENDA DE GEMAS",           d = "EN MEJORAS > GEMAS: COFRE EXCLUSIVO Y ARMAS DEL ROBOT HASTA NIVEL 100",
        i = function(x, y) color(C.rosa); love.graphics.polygon("fill", x, y - 4, x + 4, y, x, y + 4, x - 4, y) end},
    {v = 12, col = C.amarillo, t = "ROCA CON GAS MAS VISIBLE",  d = "AHORA TIENE UNA GRIETA AMARILLA QUE BRILLA",
        i = function(x, y) color({0.3, 0.3, 0.3}); love.graphics.rectangle("fill", x - 4, y - 4, 8, 8); color(C.amarillo); love.graphics.rectangle("fill", x - 1, y - 1, 2, 2) end},
    {v = 11, col = C.rojo,     t = "ROCA MUCHO MAS DURA",       d = "EN PLANETAS MUY CORRUPTOS: SIN TIERRA Y 3 VECES MAS LENTO", i = nvRoca},
    {v = 11, col = C.amarillo, t = "QUE HAY DE NUEVO?",         d = "ESTA VENTANA! TAMBIEN LA VES EN AJUSTES",
        i = function(x, y) color(C.amarillo); love.graphics.rectangle("fill", x - 3, y - 4, 6, 8); color(C.negro); texto("!", x - 1, y - 2, 1, C.negro) end},
    {v = 10, col = C.cian,     t = "ARMAS PARA TU ROBOT",       d = "Y EN LA MINA: ESPADA, PISTOLA, MARTILLO, BUMERAN, BAZUCA Y BASTON", i = function(x, y) Taller.AR.icono("espada", x, y, 1) end},
    {v = 10, col = C.rosa,     t = "5 ARMAS NUEVAS DE NAVE",    d = "ESCOPETA, ANILLO, ENJAMBRE, TRIDENTE Y SUPERNOVA",
        i = function(x, y) for k = 0, 5 do local a = k / 6 * 6.28 + tiempo; color(C.rosa); love.graphics.rectangle("fill", x + cos(a) * 3, y + sin(a) * 3, 1, 1) end; color(C.blanco); love.graphics.circle("fill", x, y, 1.5) end},
    {v = 10, col = C.naranja,  t = "TALLER CON PESTANAS",       d = "TALADROS, PUNTAS Y ARMAS. IZQUIERDA Y DERECHA PARA CAMBIAR",
        i = function(x, y) color({0.45, 0.4, 0.42}); love.graphics.rectangle("fill", x - 4, y - 4, 8, 8); color((floor(tiempo * 6) % 2 == 0) and C.naranja or C.amarillo); love.graphics.rectangle("fill", x - 2, y, 4, 3) end},
    {v = 10, col = C.verde,    t = "DISPARO EN VIAJES",         d = "EN AJUSTES ELIGES SI LA NAVE DISPARA SOLA O CON A", i = function(x, y) Dib.nave(x, y + 1, save.nave, 1, false) end},
    {v = 9,  col = C.morado,   t = "EQUIPO COMO SUPERHERO.IO",  d = "TU ROBOT EN MEDIO, TU EQUIPO ALREDEDOR Y TU INVENTARIO CON REPETIDOS", i = function(x, y) Taller.dibRobot("q", x - 3, y - 3, 1) end},
    {v = 8,  col = C.amarillo, t = "COFRES EN LA MINA",         d = "ESCONDIDOS EN LAS CUEVAS. GRATIS, Y MEJORES MIENTRAS MAS HONDO", i = function(x, y) Dib.cofreDibujo(x, y, RAREZAS[4].col, 0.5, false) end},
    {v = 7,  col = C.verde,    t = "PERKS HASTA NIVEL 5",       d = "LLAVERO, COFRERO, SUERTE, MINERO Y ROBUSTO. SALEN EN COFRES", i = function(x, y) Taller.P.dibIcono(x, y, "suerte", 1) end},
    {v = 7,  col = C.azul,     t = "COFRES CON PROBABILIDADES", d = "VES LO QUE TE PUEDE SALIR EN CADA COFRE", i = function(x, y) Dib.cofreDibujo(x, y, RAREZAS[2].col, 0.5, false) end},
    {v = 7,  col = C.rojo,     t = "MODO DIFICIL",              d = "LOS ENEMIGOS PEGAN MAS FUERTE, PERO LOS MINERALES PAGAN +50%", i = nvRoca},
    {v = 7,  col = C.amarillo, t = "DINERO HASTA 999 BILLONES", d = "Y CON SUERTE EL COMETA HALLEY PUEDE PASAR 2 VECES",
        i = function(x, y) love.graphics.setColor(1, 1, 1); love.graphics.draw(ARTE.img, ARTE.MONEDA[floor(tiempo * 10) % 4 + 1], x - 4, y - 4) end},
    {v = 6,  col = C.morado,   t = "AGUJERO NEGRO MORADO",      d = "EL VIAJE POR EL AGUJERO NEGRO SE VE COMO UN TUNEL",
        i = function(x, y) color(C.morado); love.graphics.circle("line", x, y, 4); color(C.negro); love.graphics.circle("fill", x, y, 2) end},
    {v = 5,  col = C.rosa,     t = "PINTURAS, CARAS Y GORROS",  d = "Y UN PROBADOR PARA VERTE ANTES DE COMPRAR", i = function(x, y) Taller.dibRobot("q", x - 3, y - 3, 1) end},
    {v = 4,  col = C.naranja,  t = "PLANETAS GIGANTES",         d = "DE 500 A 1000 METROS, CON EL ROBOT EXCAVADOR ANTIGUO",
        i = function(x, y) color(C.naranja); love.graphics.circle("fill", x, y, 4); color(C.amarillo); love.graphics.rectangle("fill", x - 2, y - 2, 2, 2) end},
    {v = 4,  col = C.cian,     t = "10 MINERALES Y HORNO",      d = "FABRICA TALADROS CON UN SOLO MINERAL. MEJORAS HASTA NIVEL 100", i = function(x, y) color(MIN[13].col); love.graphics.polygon("fill", x - 3, y - 2, x + 3, y - 2, x, y + 4) end},
}
Taller.NV.FILAS = 6

function Taller.NV.abrir() G.nuevo = {s = 0}; sonar(SFX.menu) end
function Taller.NV.cerrar()
    G.nuevo = nil
    if (save.novedad or 0) < Taller.NV.VER then save.novedad = Taller.NV.VER; guardar() end
    sonar(SFX.menu)
end

-- sale sola la primera vez despues de actualizar
Taller.NV.tituloBase = Dib.titulo
function Dib.titulo()
    if not Taller.NV.revisado then
        Taller.NV.revisado = true
        if (save.novedad or 0) < Taller.NV.VER then G.nuevo = {s = 0} end
    end
    Taller.NV.tituloBase()
    if G.nuevo then Taller.NV.dibujar() end
end

Taller.NV.accionBase = Lob.accion
function Lob.accion(a)
    if not G.nuevo then return Taller.NV.accionBase(a) end
    local maxS = max(0, #Taller.NV.LISTA - Taller.NV.FILAS)
    if a == "arriba" then G.nuevo.s = max(0, G.nuevo.s - 1); sonar(SFX.menu)
    elseif a == "abajo" then G.nuevo.s = min(maxS, G.nuevo.s + 1); sonar(SFX.menu)
    elseif a == "aceptar" or a == "atras" or a == "start" then Taller.NV.cerrar() end
end

function Taller.NV.dibujar()
    local lg = love.graphics
    color(C.negro, 0.8); lg.rectangle("fill", 0, 0, W, H)
    panel(4, 6, 192, 186, C.amarillo)
    local tt = "QUE HAY DE NUEVO?"
    for k = 1, #tt do
        local ch = tt:sub(k, k)
        texto(ch, 100 - textoAncho(tt) / 2 + textoAncho(tt:sub(1, k - 1)), 11 + floor(sin(tiempo * 5 + k * 0.5) * 1.5), 1, ARCOIRIS[(k + floor(tiempo * 4)) % 6 + 1])
    end
    -- textoCentro("MINERO GALACTICO  VERSION " .. Taller.NV.VER, 21, 1, C.gris)   (antes)
    -- textoCentro("MINERO GALACTICO  VERSION 2.0", 21, 1, C.gris)   -- (2.0) la version que sale en el menu de la consola   (antes)
    -- textoCentro("MINERO GALACTICO  VERSION 2.1", 21, 1, C.gris)   (antes)
    -- textoCentro("MINERO GALACTICO  VERSION 3.0", 21, 1, C.gris)   -- (3.0)   (antes)
    -- textoCentro("MINERO GALACTICO  VERSION 3.1", 21, 1, C.gris)   -- (galaxia doom)   (antes)
    textoCentro("MINERO GALACTICO  VERSION 4.0", 21, 1, C.gris)   -- (4.0)
    local s = G.nuevo.s
    for k = 1, Taller.NV.FILAS do
        local it = Taller.NV.LISTA[s + k]
        if it then
            local y = 31 + (k - 1) * 23
            color(it.col, 0.1); lg.rectangle("fill", 8, y - 2, 184, 21)
            color(it.col, 0.5); lg.rectangle("fill", 8, y - 2, 2, 21)
            color(C.fondo); lg.rectangle("fill", 13, y, 15, 15)
            it.i(20, y + 7)
            texto(it.t, 32, y, 1, it.col)
            if it.v == Taller.NV.VER then
                local n = "NUEVO!"
                texto(n, 190 - textoAncho(n), y, 1, (floor(tiempo * 4) % 2 == 0) and C.amarillo or C.blanco)
            end
            local l = envolver(it.d, 156)
            for q = 1, min(2, #l) do texto(l[q], 32, y + 7 + (q - 1) * 6, 1, C.blanco, 0.75) end
        end
    end
    if s > 0 then textoCentro("^", 26, 1, C.amarillo) end
    if s < #Taller.NV.LISTA - Taller.NV.FILAS then textoCentro("V MAS ABAJO", 168, 1, C.amarillo) end
    botones({{"A", "GENIAL!"}}, 178)
end

-- =====================================================================
-- (ideas de Maximo y su papa) REVISION 13
--  * PLANETAS GIGANTES MAS ANCHOS: 3 pantallas de ancho, la camara te sigue a los lados.
--  * ESCAPE: al huir de un planeta que va a explotar, el robot se mete a la nave, despega
--    y el planeta explota atras (5 tipos de explosion). Apenas alcanzas a salir!
--  * DERRUMBES: cuando el planeta esta por explotar se cae el techo de la cueva.
--  * MUSICA DE PERSECUCION mientras escapas.
--  * PARASITO: los planetas corruptos tienen un PARASITO junto al nucleo.
--    Menos de 80% de corrupcion: vencelo y el planeta se salva.
--    80% o mas: ya no hay salvacion. Vencelo, se rompe el nucleo y huye!
--  * GEMAS: COFRE EXCLUSIVO y mejorar las armas del robot hasta el nivel 100.
-- =====================================================================

-- ---------------------------------------------------------------- PLANETAS GIGANTES ANCHOS
Gig.ANCHO = 75   -- columnas (75 x 8 = 600 = 3 pantallas)
G.camX, G.camXi = 0, 0
Gig.anchoGen = Mina.generar
function Mina.generar(nodo)
    COLS = (nodo and nodo.gigante) and Gig.ANCHO or 25
    return Gig.anchoGen(nodo)
end
Gig.anchoEntrar = Mina.entrar
function Mina.entrar(i)
    local n = G.nodos[i]
    if minas[i] then COLS = #minas[i].mapa[SUP] elseif n then COLS = n.gigante and Gig.ANCHO or 25 end
    G.camX, G.camXi = 0, 0
    Gig.anchoEntrar(i)
    if mina then COLS = #mina.mapa[SUP] end
end
Gig.anchoAct = Mina.actualizar
function Mina.actualizar(dt)
    Gig.anchoAct(dt)
    if not mina or not j then return end
    -- local obj = max(0, min(COLS * T - W, j.x + 3 - W / 2))   (antes: la camara paraba en las orillas)
    local ancho = COLS * T
    -- (idea de Maximo) planeta redondo: si sales por un lado, entras por el otro
    if j.x + 3 < 0 then j.x = j.x + ancho; G.camX = (G.camX or 0) + ancho
    elseif j.x + 3 >= ancho then j.x = j.x - ancho; G.camX = (G.camX or 0) - ancho end
    local obj = j.x + 3 - W / 2
    local cx = G.camX or 0
    if abs(obj - cx) > W then cx = obj end   -- teleporte: la camara salta
    G.camX = cx + (obj - cx) * min(1, dt * 8)
end
Gig.anchoDib = Dib.mina
function Dib.mina()
    -- local cx = floor((G.camX or 0) + 0.5)   (antes)
    -- if COLS <= 25 then cx = 0 end           (antes)
    local cx = G.camDib or floor((G.camX or 0) + 0.5)
    G.camXi = cx
    if cx == 0 then return Gig.anchoDib() end
    love.graphics.push()
    love.graphics.translate(-cx, 0)
    Gig.anchoDib()
    love.graphics.pop()
end
Gig.anchoHud = Dib.hudMina
function Dib.hudMina()
    Gig.anchoHud()
    if not mina then return end
    local a = 0.5 + 0.4 * sin(tiempo * 4)
    -- (antes) flechitas < > en las orillas: ya no hay orillas, el planeta es redondo
    -- la nave: por el lado mas corto
    local ancho = COLS * T
    local d = (30 - (j.x + 3) + ancho / 2) % ancho - ancho / 2
    if metros() < 3 and d < -W / 2 then texto("< NAVE", 2, 30, 1, C.amarillo, a)
    elseif metros() < 3 and d > W / 2 then texto("NAVE >", W - 26, 30, 1, C.amarillo, a) end
end

-- ---------------------------------------------------------------- MUSICA DE PERSECUCION
Gig.ES = {DURA = 6.2}
function Gig.ES.musica()
    if not MUS.persecucion then
        local _ = false
        MUS.persecucion = componer(176,
            {0,_,3,_,7,_,3,_, 8,_,7,_,3,_,7,_, 0,_,3,_,7,_,3,_, 10,_,8,_,7,_,3,_,
             1,_,5,_,8,_,5,_, 10,_,8,_,5,_,8,_, 12,_,10,_,8,_,7,_, 5,_,3,_,2,_,_,_},
            330, patronBajo({0, 0, 1, -2}), 82, true)
    end
    tocarMusica("persecucion")
end
Gig.ES.rotoBase = Corr.nucleoRoto
function Corr.nucleoRoto(cx, cy)
    Gig.ES.rotoBase(cx, cy)
    if G.boom and not G.boom.exp then Gig.ES.musica(); G.derr, G.derrT = {}, 1.5 end
end
Gig.ES.explotarBase = Corr.explotar
function Corr.explotar()
    Gig.ES.explotarBase()
    G.derr = {}
    tocarMusica(nil)
end

-- ---------------------------------------------------------------- DERRUMBES
function Gig.ES.techo(c, r)
    -- sube desde la fila r hasta encontrar el techo (maximo 12 filas)
    for k = 0, 12 do
        local rr = r - k
        if rr <= SUP then return nil end
        if solido(c, rr) then return rr end
    end
    return nil
end
function Gig.ES.derrumbe(dt)
    local b = G.boom
    G.derr = G.derr or {}
    local lista = G.derr
    if b and not b.exp then
        G.derrT = (G.derrT or 1) - dt
        if G.derrT <= 0 then
            local prisa = 1 - b.t / b.total             -- 0 al empezar, 1 al final
            G.derrT = max(0.35, 1.3 - 0.95 * prisa)
            local cuantas = (prisa > 0.66) and rnd(2, 3) or 1
            local c0 = floor((j.x + 3) / T) + 1
            local r0 = floor((j.y + 3) / T) + 1
            for k = 1, cuantas do
                local c = max(1, min(COLS, c0 + rnd(-6, 6)))
                local rt = Gig.ES.techo(c, r0)
                if rt and letra(c, rt + 1) == "." then
                    lista[#lista + 1] = {x = (c - 1) * T + 1, y = rt * T, vy = 0, aviso = 0.55, c = c, grande = rnd() < 0.3}
                end
            end
        end
        -- polvito que cae del techo
        if rnd() < dt * 6 then
            local c = floor((j.x + 3) / T) + 1 + rnd(-8, 8)
            local rt = Gig.ES.techo(max(1, min(COLS, c)), floor((j.y + 3) / T) + 1)
            if rt then chispazo((c - 1) * T + rnd(0, 7), rt * T + 1, 1, {mina.p.roca, mina.p.tierra}) end
        end
    end
    for i = #lista, 1, -1 do
        local p = lista[i]
        if p.aviso > 0 then
            p.aviso = p.aviso - dt
            if rnd() < 0.5 then chispazo(p.x + rnd(0, 5), p.y + 1, 1, {mina.p.roca, C.gris}) end
        else
            p.vy = min(240, p.vy + 300 * dt)
            p.y = p.y + p.vy * dt
            local s = p.grande and 8 or 6
            if abs(p.x + 3 - (j.x + 3)) < 3 + s / 2 and abs(p.y + s / 2 - (j.y + 3.5)) < 3 + s / 2 then
                danar((p.grande and 9 or 6) + save.sector, "DERRUMBE! CUIDADO CON EL TECHO")
                chispazo(p.x + 3, p.y + 3, 8, {mina.p.roca, C.gris})
                quitar(lista, i)
            else
                local rb = floor((p.y + s) / T) + 1
                if solido(p.c, rb) or rb > mina.prof then
                    local rl = rb - 1
                    -- a veces la piedra se queda y tapa el camino
                    local jc, jr = floor((j.x + 3) / T) + 1, floor((j.y + 3) / T) + 1
                    if rl > SUP + 1 and letra(p.c, rl) == "." and not (p.c == jc and (rl == jr or rl == jr + 1)) and rnd() < (p.grande and 0.8 or 0.4) then
                        mina.mapa[rl][p.c] = "r"
                    end
                    chispazo(p.x + 3, (rb - 1) * T, 6, {mina.p.roca, C.gris, mina.p.tierra})
                    sonar(SFX.golpe)
                    G.temblor = max(G.temblor, 0.12)
                    quitar(lista, i)
                end
            end
        end
    end
end
Gig.ES.actBase = Mina.actualizar
function Mina.actualizar(dt)
    Gig.ES.actBase(dt)
    if G.estado == "mina" and mina and not G.rescate then Gig.ES.derrumbe(dt) end
end
Gig.ES.dibBase = Dib.mina
function Dib.mina()
    Gig.ES.dibBase()
    if not G.derr or #G.derr == 0 or not mina then return end
    local lg = love.graphics
    local cam = floor(G.camY + 0.5)
    local cx = G.camXi or 0
    if cx ~= 0 then lg.push(); lg.translate(-cx, 0) end   -- (antes: solo gigantes y cx positivo)
    for _, p in ipairs(G.derr) do
        local x, y = floor(p.x), floor(p.y - cam)
        if p.aviso > 0 then
            -- aviso: la grieta del techo parpadea
            if floor(tiempo * 12) % 2 == 0 then color(C.rojo, 0.8); lg.rectangle("fill", x, y, 6, 1) end
        else
            local s = p.grande and 8 or 6
            color(C.negro, 0.5); lg.rectangle("fill", x - 1, y - 1, s + 2, s + 2)
            color(mina.p.roca); lg.rectangle("fill", x, y, s, s)
            color(C.blanco, 0.25); lg.rectangle("fill", x, y, s, 1)
            color(C.negro, 0.3); lg.rectangle("fill", x + 1, y + s - 2, s - 2, 1)
        end
    end
    if cx ~= 0 then lg.pop() end
end

-- ---------------------------------------------------------------- ESCAPE ANIMADO
Gig.ES.TIPOS = {"SUPERNOVA", "EN PEDAZOS", "ANILLO", "AGUJERO NEGRO", "ARCOIRIS"}
Gig.ES.escaparBase = Corr.escapar
function Corr.escapar()
    local b = G.boom
    local nodo = mina.nodo
    local g = love.math.newRandomGenerator(os.time() + nodo.i)
    local piezas = {}
    for k = 1, 16 do
        local a = k / 16 * math.pi * 2 + g:random() * 0.3
        piezas[k] = {a = a, v = 25 + g:random() * 45, r = g:random() * 6, s = g:random(2, 5)}
    end
    G.esc = {t = 0, tipo = g:random(1, #Gig.ES.TIPOS), sobra = b and b.t or 0, P = mina.p, pt = mina.pt,
        nombre = nodo.nombre, piezas = piezas, son = {}}
    G.boom = nil
    G.derr = {}
    G.estado = "escape"
    j.dig = nil; j.suelo = true
    sonar(SFX.tele)
end
function Gig.ES.fin()
    local e = G.esc
    G.esc = nil
    G.estado = "mina"
    G.boom = {t = e.sobra, total = 1, beep = 0}
    Gig.ES.escaparBase()
end
function Gig.ES.sonido(e, clave, s)
    if not e.son[clave] then e.son[clave] = true; sonar(s) end
end
function Gig.ES.actualizarV1(dt)   -- (antes)
    local e = G.esc
    if not e then G.estado = "mapa"; return end
    e.t = e.t + dt
    local t = e.t
    if t > 1.15 then Gig.ES.sonido(e, "despega", SFX.despegue) end
    if t > 3.55 then Gig.ES.sonido(e, "boom", SFX.boom); Gig.ES.sonido(e, "boom2", SFX.explota) end
    if t > 3.9 then Gig.ES.sonido(e, "boom3", SFX.boom) end
    if t > 3.6 and t < 4.6 then G.temblor = 0.3 end
    if t >= Gig.ES.DURA then Gig.ES.fin() end
end
function Gig.ES.mezcla(a, b, k) return {a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k} end
function Gig.ES.dibujarV1()   -- (antes)
    local e = G.esc
    if not e then return end
    local lg = love.graphics
    local t = e.t
    local P = e.P
    local tiembla = (t < 2.4) and rnd(-1, 1) or ((t > 3.6 and t < 4.6) and rnd(-2, 2) or 0)
    lg.push()
    lg.translate(tiembla, 0)
    if t < 2.4 then
        -- 1) EN LA SUPERFICIE: el robot corre a la nave y despega
        local piso = 150
        color(P.cielo); lg.rectangle("fill", -4, 0, W + 8, piso)
        color(C.rojo, 0.15 + 0.1 * sin(t * 12)); lg.rectangle("fill", -4, 0, W + 8, piso)
        for k = 1, 30 do local s = ESTRELLAS[k]; color(C.blanco, s.b * 0.5); lg.rectangle("fill", floor(s.x), floor(s.y * 0.6), 1, 1) end
        color(P.tierra); lg.rectangle("fill", -4, piso, W + 8, H - piso)
        color(P.borde); lg.rectangle("fill", -4, piso, W + 8, 2)
        -- grietas con lava que se abren
        local ab = min(1, t / 2)
        for k = 0, 5 do
            local x = 12 + k * 34
            color(C.naranja, 0.6 + 0.4 * sin(t * 10 + k)); lg.rectangle("fill", x, piso + 2, 2, 10 + 30 * ab)
            lg.rectangle("fill", x + 2, piso + 12 + 20 * ab, 6 * ab, 2)
            color(C.amarillo, 0.8); lg.rectangle("fill", x, piso + 2, 1, 8 + 20 * ab)
        end
        -- la nave
        local ny = 127
        local sube = 0
        if t > 1.2 then sube = (t - 1.2) ^ 2 * 120 end
        Dib.nave(120, ny - sube, save.nave, 3, t > 1.0)
        if t > 1.0 and t < 1.6 then chispazo(120 + rnd(-8, 8), piso, 2, {C.gris, C.naranja}) end
        -- el robot corre
        if t < 0.95 then
            local rx = 30 + 80 * (t / 0.95)
            j.mira = 1
            Dib.robot(rx, piso - 7, 1, 0, false)
            if floor(t * 10) % 2 == 0 then chispazo(rx, piso - 1, 1, {P.tierra}) end
        elseif t < 1.1 then
            color(C.blanco, 1 - (t - 0.95) / 0.15); lg.circle("fill", 116, piso - 5, 6)
        end
        -- piedras que caen del cielo
        for k = 1, 6 do
            local x = (k * 47 + floor(t * 3) * 31) % W
            local y = ((t * 140 + k * 40) % (piso + 10)) - 10
            color(P.roca); lg.rectangle("fill", x, y, 3, 3)
        end
        textoCentro("CORRE A LA NAVE!", 20, 2, (floor(t * 6) % 2 == 0) and C.rojo or C.amarillo)
    else
        -- 2) EN EL ESPACIO: la nave se aleja y el planeta explota atras
        color({0.02, 0.02, 0.06}); lg.rectangle("fill", -4, 0, W + 8, H)
        for k = 1, #ESTRELLAS do
            local s = ESTRELLAS[k]
            local x = (s.x - (t - 2.4) * 30 * s.b) % W
            color(C.blanco, s.b * 0.8); lg.rectangle("fill", floor(x), floor(s.y), 1, 1)
        end
        local px, py, pr = 52, 138, 34
        local te = t - 3.6   -- tiempo desde la explosion
        local tipo = Gig.ES.TIPOS[e.tipo]
        if te < 0 then
            -- el planeta tiembla y se agrieta
            local k = (t - 2.4) / 1.2
            local sx = rnd(-1, 1) * k * 2
            Dib.planeta(px + sx, py, pr, e.pt, false, 1)
            if tipo == "AGUJERO NEGRO" then color(C.negro, 0.9); lg.circle("fill", px + sx, py, pr * 0.8 * k); color(C.morado, 0.6); lg.circle("line", px + sx, py, pr * 0.8 * k + 1) end
            color(C.rojo, 0.2 + 0.3 * k + 0.1 * sin(t * 20)); lg.circle("fill", px + sx, py, pr)
            for g2 = 1, 6 do
                local a = g2 * 1.05
                color(C.amarillo, 0.5 + 0.5 * k)
                lg.line(px + sx, py, px + sx + cos(a) * pr * k, py + sin(a) * pr * k)
            end
        else
            -- la EXPLOSION (5 tipos)
            local f = max(0, 1 - te * 1.6)
            if tipo == "SUPERNOVA" then
                for k = 3, 1, -1 do
                    local r = te * (60 + k * 40)
                    color(({C.blanco, C.amarillo, C.naranja})[k], max(0, 0.8 - te * 0.35)); lg.circle("fill", px, py, r * 0.5)
                end
                for k = 1, 12 do
                    local a = k / 12 * 6.283 + te * 0.6
                    color(C.amarillo, max(0, 0.9 - te * 0.4)); lg.setLineWidth(2)
                    lg.line(px, py, px + cos(a) * te * 120, py + sin(a) * te * 120)
                    lg.setLineWidth(1)
                end
            elseif tipo == "EN PEDAZOS" then
                color(C.naranja, max(0, 0.9 - te * 0.5)); lg.circle("fill", px, py, 10 + te * 20)
                for _, q in ipairs(e.piezas) do
                    local d = q.r + te * q.v * 1.6
                    local x, y = px + cos(q.a) * d, py + sin(q.a) * d
                    color(P.roca); lg.rectangle("fill", x - q.s / 2, y - q.s / 2, q.s, q.s)
                    color(C.naranja, 0.7); lg.rectangle("fill", x - q.s / 2, y - q.s / 2, q.s, 1)
                end
            elseif tipo == "ANILLO" then
                color(C.blanco, max(0, 0.9 - te * 0.6)); lg.circle("fill", px, py, 20 + te * 15)
                for k = 0, 2 do
                    local r = te * 110 - k * 6
                    if r > 0 then color(C.cian, max(0, 0.9 - te * 0.35 - k * 0.2)); lg.setLineWidth(3 - k); lg.ellipse("line", px, py, r, r * 0.22); lg.setLineWidth(1) end
                end
            elseif tipo == "AGUJERO NEGRO" then
                local r = (te < 0.4) and (12 * (1 - te / 0.4) + 2) or 2
                for k = 1, 10 do
                    local a = k / 10 * 6.283 + te * 8
                    local d = 4 + (k % 3) * 5
                    color(C.morado, 0.8); lg.rectangle("fill", px + cos(a) * d, py + sin(a) * d, 2, 2)
                end
                color(C.negro); lg.circle("fill", px, py, r + 3)
                if te > 0.4 then
                    local q = te - 0.4
                    color(C.morado, max(0, 0.9 - q * 0.5)); lg.setLineWidth(3); lg.circle("line", px, py, q * 130); lg.setLineWidth(1)
                    color(C.rosa, max(0, 0.7 - q * 0.4)); lg.circle("line", px, py, q * 100)
                end
            else   -- ARCOIRIS
                for k = 1, 6 do
                    local q = te - (k - 1) * 0.12
                    if q > 0 then
                        local cx2, cy2 = px + cos(k * 1.7) * 18, py + sin(k * 1.7) * 18
                        for s = 1, 10 do
                            local a = s / 10 * 6.283
                            color(ARCOIRIS[(k + s) % 6 + 1], max(0, 1 - q * 0.6))
                            lg.rectangle("fill", cx2 + cos(a) * q * 45, cy2 + sin(a) * q * 45, 2, 2)
                        end
                    end
                end
            end
            -- destello que llena la pantalla
            if f > 0 then color(C.blanco, f * 0.8); lg.rectangle("fill", -4, 0, W + 8, H) end
        end
        -- la nave se aleja hacia arriba a la derecha (y la onda casi la alcanza)
        local k = min(1, (t - 2.4) / 3.0)
        local nx = 98 + 80 * k
        local ny = 98 - 70 * k
        local esc = 2 + floor(k * 2)
        local empujon = 0
        if te > 0.15 and te < 0.9 then empujon = sin(te * 40) * 3 end
        Dib.nave(nx + empujon, ny, save.nave, esc, true)
        if te > 0 then textoCentro("EXPLOSION: " .. tipo, 178, 1, C.gris) end
        if te > 0.6 then
            textoCentro("APENAS ALCANZASTE A SALIR!", 12, 1, (floor(t * 6) % 2 == 0) and C.amarillo or C.blanco)
            textoCentro("QUEDABAN " .. string.format("%.1f", max(0, e.sobra)) .. " SEGUNDOS", 22, 1, C.rojo)
        end
    end
    lg.pop()
end
-- (idea de Maximo) ESCAPE MEJORADO: rampa, despegue con humo, la camara sube con la nave,
-- grietas que crecen, camara lenta en la explosion, onda que alcanza la nave, pedazos que pasan.
-- (antes: Gig.ES.actualizarV1 y Gig.ES.dibujarV1, de 6 segundos)
Gig.ES.DURA = 8.4
Gig.ES.BOOM = 4.6   -- segundo en que explota el planeta
-- (idea de Maximo) como PELICULA: el planeta queda al fondo abajo a la derecha y la nave viene hacia el frente, arriba a la izquierda
Gig.ES.PX, Gig.ES.PY, Gig.ES.PR = 152, 146, 22
function Gig.ES.parte(e, p) e.parts[#e.parts + 1] = p end
function Gig.ES.actualizar(dt)
    local e = G.esc
    if not e then G.estado = "mapa"; return end
    e.parts = e.parts or {}
    -- camara lenta justo al explotar
    local te = e.t - Gig.ES.BOOM
    local vel = (te > 0 and te < 0.7) and 0.45 or 1
    dt = dt * vel
    e.t = e.t + dt
    local t = e.t
    -- sonidos
    if t > 1.15 then Gig.ES.sonido(e, "puerta", SFX.menu) end
    if t > 1.6 then Gig.ES.sonido(e, "carga", SFX.motor) end
    if t > 2.1 then Gig.ES.sonido(e, "despega", SFX.despegue) end
    if t > 3.4 then Gig.ES.sonido(e, "grieta", SFX.alarma) end
    if t > Gig.ES.BOOM then Gig.ES.sonido(e, "boom", SFX.boom); Gig.ES.sonido(e, "boom2", SFX.explota) end
    if t > Gig.ES.BOOM + 0.5 then Gig.ES.sonido(e, "boom3", SFX.boom) end
    if t > Gig.ES.BOOM + 1.0 then Gig.ES.sonido(e, "onda", SFX.golpe) end
    -- humo del despegue (en el piso)
    if t > 1.6 and t < 3.2 and rnd() < 0.8 then
        local fuerza = min(1, (t - 1.6) / 0.6)
        Gig.ES.parte(e, {k = "humo", x = 120 + rnd(-6, 6), y = 0, vx = rnd(-70, 70) * fuerza, vy = -rnd(5, 25), r = 3 + rnd() * 3, v = 1.2 + rnd() * 0.6, vida = 1.2 + rnd() * 0.6})
    end
    -- lava que salta de las grietas
    if t < 3.2 and rnd() < 0.25 then
        Gig.ES.parte(e, {k = "lava", x = 12 + rnd(0, 5) * 34, y = 0, vx = rnd(-15, 15), vy = -rnd(60, 110), vida = 1.2, v = 1.2})
    end
    -- estela de la nave en el espacio
    if t > 3.2 and e.nave then
        local a = e.nave.ang or 0
        local bx, by = e.nave.x - sin(a) * e.nave.esc * 7, e.nave.y + cos(a) * e.nave.esc * 7
        Gig.ES.parte(e, {k = "estela", x = bx, y = by, vx = -sin(a) * 30 + rnd(-6, 6), vy = cos(a) * 30 + rnd(-6, 6), vida = 0.7, v = 0.7, s = e.nave.esc})
    end
    -- pedazos del planeta que pasan cerca de la camara
    if te > 0.3 and te < 2.2 and rnd() < 0.35 then
        local a = rnd() * 6.283
        Gig.ES.parte(e, {k = "pedazo", x = Gig.ES.PX, y = Gig.ES.PY, vx = cos(a) * (120 + rnd(0, 120)), vy = sin(a) * (120 + rnd(0, 120)), s = 2, crece = 6 + rnd() * 10, vida = 1.6, v = 1.6, rot = rnd() * 6})
    end
    -- chispas cuando la onda alcanza la nave
    if te > 0.9 and te < 1.6 and e.nave and rnd() < 0.7 then
        Gig.ES.parte(e, {k = "chispa", x = e.nave.x + rnd(-6, 6), y = e.nave.y + rnd(-6, 6), vx = rnd(-60, 60), vy = rnd(-60, 60), vida = 0.4, v = 0.4})
    end
    for i = #e.parts, 1, -1 do
        local p = e.parts[i]
        p.vida = p.vida - dt
        if p.vida <= 0 then quitar(e.parts, i)
        else
            p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
            if p.k == "lava" then p.vy = p.vy + 200 * dt end
            if p.k == "humo" then p.vx = p.vx * (1 - dt * 1.5); p.r = p.r + dt * 6 end
            if p.k == "pedazo" then p.s = p.s + p.crece * dt; p.rot = p.rot + dt * 3 end
        end
    end
    if (te > 0 and te < 1.4) or t < 2.6 then G.temblor = max(G.temblor or 0, (te > 0) and 0.3 or 0.12) end
    if t >= Gig.ES.DURA then Gig.ES.fin() end
end

function Gig.ES.dibujar()
    local e = G.esc
    if not e then return end
    e.parts = e.parts or {}
    local lg = love.graphics
    local t = e.t
    local P = e.P
    local te = t - Gig.ES.BOOM
    local tiembla = 0
    if t < 3.2 then tiembla = rnd(-1, 1) * ((t > 1.6) and 2 or 1) elseif te > 0 and te < 1.4 then tiembla = rnd(-3, 3) end
    lg.push()
    lg.translate(tiembla, rnd(-1, 1) * ((te > 0 and te < 1.4) and 2 or 0))
    if t < 3.2 then
        -- ===== EN LA SUPERFICIE (la camara sube con la nave) =====
        local alt = 0
        if t > 2.1 then alt = (t - 2.1) ^ 2 * 160 end          -- que tan alto subio la camara
        local esp = min(1, alt / 260)                          -- 0 cielo, 1 espacio
        local cielo = Gig.ES.mezcla(P.cielo, {0.02, 0.02, 0.06}, esp)
        color(cielo); lg.rectangle("fill", -4, 0, W + 8, H)
        color(C.rojo, (0.12 + 0.1 * sin(t * 12)) * (1 - esp)); lg.rectangle("fill", -4, 0, W + 8, H)
        for k = 1, #ESTRELLAS do
            local s = ESTRELLAS[k]
            color(C.blanco, s.b * (0.25 + 0.6 * esp)); lg.rectangle("fill", floor(s.x), floor((s.y + alt * 0.3) % H), 1, 1)
        end
        local piso = 150 + alt
        if piso < H + 40 then
            color(P.tierra); lg.rectangle("fill", -4, piso, W + 8, H + 40)
            color(P.borde); lg.rectangle("fill", -4, piso, W + 8, 2)
            -- grietas que se abren con lava
            local ab = min(1, t / 2.5)
            for k = 0, 5 do
                local x = 12 + k * 34
                color(C.rojo, 0.8); lg.polygon("fill", x - 1, piso + 2, x + 3 + 3 * ab, piso + 2, x + 1, piso + 14 + 26 * ab)
                color(C.naranja, 0.7 + 0.3 * sin(t * 10 + k)); lg.polygon("fill", x, piso + 2, x + 2 + 2 * ab, piso + 2, x + 1, piso + 10 + 18 * ab)
                color(C.amarillo, 0.25 + 0.2 * sin(t * 8 + k)); lg.circle("fill", x + 1, piso, 4 + 3 * ab)
            end
        end
        -- particulas de la superficie
        for _, p in ipairs(e.parts) do
            if p.k == "humo" then
                local a = min(1, p.vida / p.v) * 0.7
                color(C.gris, a); lg.circle("fill", p.x, piso - 2 + p.y, p.r)
                color(C.blanco, a * 0.4); lg.circle("fill", p.x - 1, piso - 3 + p.y, p.r * 0.6)
            elseif p.k == "lava" then
                color(C.naranja); lg.rectangle("fill", floor(p.x), floor(piso + p.y), 2, 2)
                color(C.amarillo); lg.rectangle("fill", floor(p.x), floor(piso + p.y), 1, 1)
            end
        end
        -- la nave con su rampa
        local nx, ny = 120, 150 - 23
        local sube = 0
        if t > 2.1 then sube = min(55, (t - 2.1) * 90) - alt * 0 end
        local shipY = ny - sube + alt
        if t > 2.1 then shipY = ny - min(60, (t - 2.1) * 70) end   -- la camara la sigue: se queda cerca del centro
        if t < 1.6 then
            local rampa = (t < 1.3) and 1 or max(0, 1 - (t - 1.3) / 0.3)
            color(C.gris); lg.polygon("fill", nx - 6, ny + 6, nx - 6 - 14 * rampa, 150, nx - 2 - 14 * rampa, 150, nx - 2, ny + 6)
            color(C.oscuro); lg.rectangle("fill", nx - 6 - 14 * rampa, 149, 4, 1)
            color(C.amarillo, 0.6); lg.rectangle("fill", nx - 4, ny + 2, 3, 4)   -- la puerta con luz
        end
        -- el resplandor de los motores cargando
        if t > 1.5 and t < 2.2 then
            local c = min(1, (t - 1.5) / 0.6)
            color(C.naranja, 0.25 * c + 0.1 * sin(t * 30)); lg.circle("fill", nx, shipY + 20, 6 + 10 * c)
            color(C.amarillo, 0.3 * c); lg.circle("fill", nx, shipY + 18, 3 + 5 * c)
        end
        Dib.nave(nx, shipY, save.nave, 3, t > 1.8)
        -- el robot corre y sube por la rampa
        if t < 1.3 then
            local rx, ry
            if t < 0.9 then rx, ry = 20 + 76 * (t / 0.9), 150 - 7
            else local k = (t - 0.9) / 0.4; rx, ry = 96 + 18 * k, 150 - 7 - 16 * k end
            j.mira = 1
            Dib.robot(rx, ry, 1, 0, false)
            if t < 0.9 and floor(t * 12) % 2 == 0 then chispazo(rx, 149, 1, {P.tierra}) end
        elseif t < 1.45 then
            color(C.blanco, 1 - (t - 1.3) / 0.15); lg.circle("fill", nx - 3, ny + 4, 5)
        end
        -- piedras que caen del cielo
        for k = 1, 7 do
            local x = (k * 47 + floor(t * 3) * 31) % W
            local y = ((t * 150 + k * 40) % (H + 10)) - 10
            color(P.roca, 1 - esp); lg.rectangle("fill", x, y, 3, 3)
        end
        -- (antes: el texto grande estaba aqui; ahora va en la franja de cine)
    else
        -- ===== EN EL ESPACIO =====
        color({0.02, 0.02, 0.06}); lg.rectangle("fill", -4, 0, W + 8, H)
        for k = 1, #ESTRELLAS do
            local s = ESTRELLAS[k]
            local x = (s.x - (t - 3.2) * 40 * s.b) % W
            local y = (s.y + (t - 3.2) * 25 * s.b) % H
            color(C.blanco, s.b * 0.8); lg.rectangle("fill", floor(x), floor(y), 1, 1)
            if te > 0 and te < 2 then color(C.blanco, s.b * 0.3); lg.rectangle("fill", floor(x), floor(y), 1 + floor(s.b * 6), 1) end   -- rayas de velocidad
        end
        local px, py, pr = Gig.ES.PX, Gig.ES.PY, Gig.ES.PR
        local tipo = Gig.ES.TIPOS[e.tipo]
        if te < 0 then
            -- el planeta se agrieta cada vez mas
            local k = min(1, (t - 3.2) / (Gig.ES.BOOM - 3.2))
            local sx = rnd(-1, 1) * k * 2
            color(C.rojo, 0.25 * k); lg.circle("fill", px + sx, py, pr + 6 + 3 * sin(t * 15))
            Dib.planeta(px + sx, py, pr, e.pt, false, 1)
            color(C.rojo, 0.15 + 0.35 * k + 0.1 * sin(t * (10 + 20 * k))); lg.circle("fill", px + sx, py, pr)
            for g2 = 1, 7 do
                local a = g2 * 0.9 + 0.3
                local l = pr * min(1, k * 1.4)
                local mx, my = px + sx + cos(a) * l * 0.55, py + sin(a) * l * 0.55
                color(C.amarillo, 0.6 + 0.4 * k)
                lg.line(px + sx, py, mx, my)
                lg.line(mx, my, px + sx + cos(a + 0.25) * l, py + sin(a + 0.25) * l)
                if k > 0.5 then lg.line(mx, my, px + sx + cos(a - 0.3) * l * 0.85, py + sin(a - 0.3) * l * 0.85) end
            end
            color(C.blanco, k * k * 0.9); lg.circle("fill", px + sx, py, 3 + 6 * k)
            if tipo == "AGUJERO NEGRO" then color(C.negro, 0.9); lg.circle("fill", px + sx, py, pr * 0.7 * k); color(C.morado, 0.7); lg.circle("line", px + sx, py, pr * 0.7 * k + 1) end
        else
            local f = max(0, 1 - te * 1.4)
            if tipo == "SUPERNOVA" then
                for k = 3, 1, -1 do
                    color(({C.blanco, C.amarillo, C.naranja})[k], max(0, 0.85 - te * 0.3)); lg.circle("fill", px, py, te * (40 + k * 30))
                end
                lg.setLineWidth(2)
                for k = 1, 14 do
                    local a = k / 14 * 6.283 + te * 0.5
                    color(C.amarillo, max(0, 0.9 - te * 0.35))
                    lg.line(px + cos(a) * te * 30, py + sin(a) * te * 30, px + cos(a) * te * 140, py + sin(a) * te * 140)
                end
                lg.setLineWidth(1)
            elseif tipo == "EN PEDAZOS" then
                color(C.naranja, max(0, 0.9 - te * 0.4)); lg.circle("fill", px, py, 10 + te * 25)
                color(C.amarillo, max(0, 0.9 - te * 0.6)); lg.circle("fill", px, py, 5 + te * 12)
                for _, q in ipairs(e.piezas) do
                    local d = q.r + te * q.v * 1.8
                    local x, y = px + cos(q.a) * d, py + sin(q.a) * d
                    lg.push(); lg.translate(x, y); lg.rotate(te * 2 + q.a)
                    color(P.roca); lg.rectangle("fill", -q.s, -q.s, q.s * 2, q.s * 2)
                    color(C.naranja, 0.8); lg.rectangle("fill", -q.s, -q.s, q.s * 2, 1)
                    lg.pop()
                end
            elseif tipo == "ANILLO" then
                color(C.blanco, max(0, 0.9 - te * 0.5)); lg.circle("fill", px, py, 15 + te * 20)
                for k = 0, 3 do
                    local r = te * 130 - k * 8
                    if r > 0 then color(({C.blanco, C.cian, C.azul, C.morado})[k + 1], max(0, 0.9 - te * 0.3 - k * 0.15)); lg.setLineWidth(3); lg.ellipse("line", px, py, r, r * 0.25); lg.setLineWidth(1) end
                end
            elseif tipo == "AGUJERO NEGRO" then
                local r = (te < 0.5) and (16 * (1 - te / 0.5) + 2) or 2
                for k = 1, 16 do
                    local a = k / 16 * 6.283 + te * 9
                    local d = 4 + (k % 4) * 5
                    color((k % 2 == 0) and C.morado or C.rosa, 0.8); lg.rectangle("fill", px + cos(a) * d, py + sin(a) * d, 2, 2)
                end
                color(C.negro); lg.circle("fill", px, py, r + 3)
                if te > 0.5 then
                    local q = te - 0.5
                    lg.setLineWidth(3)
                    color(C.morado, max(0, 0.9 - q * 0.4)); lg.circle("line", px, py, q * 140)
                    lg.setLineWidth(1)
                    color(C.rosa, max(0, 0.7 - q * 0.35)); lg.circle("line", px, py, q * 110)
                    color(C.blanco, max(0, 0.6 - q * 0.4)); lg.circle("line", px, py, q * 80)
                end
            else   -- ARCOIRIS
                for k = 1, 7 do
                    local q = te - (k - 1) * 0.12
                    if q > 0 then
                        local cx2, cy2 = px + cos(k * 1.7) * 20, py + sin(k * 1.7) * 20
                        for s = 1, 12 do
                            local a = s / 12 * 6.283
                            color(ARCOIRIS[(k + s) % 6 + 1], max(0, 1 - q * 0.5))
                            lg.rectangle("fill", cx2 + cos(a) * q * 50, cy2 + sin(a) * q * 50, 2, 2)
                        end
                    end
                end
            end
            -- la ONDA que casi alcanza la nave
            if te > 0.1 and te < 2.2 then
                local ro = te * 110
                color(C.blanco, max(0, 0.7 - te * 0.3)); lg.setLineWidth(2); lg.circle("line", px, py, ro); lg.setLineWidth(1)
                color(C.blanco, max(0, 0.15 - te * 0.06)); lg.circle("fill", px, py, ro)
            end
            if f > 0 then color(C.blanco, f * 0.85); lg.rectangle("fill", -4, 0, W + 8, H) end
        end
        -- la nave: sale del planeta (al fondo, chiquita) y viene hacia el frente arriba a la izquierda (grande)
        -- (antes: la nave subia hacia la derecha y el planeta estaba abajo a la izquierda)
        local k = min(1, (t - 3.2) / 3.4)
        local suave = k * k * (3 - 2 * k)
        local nx = Gig.ES.PX - 8 - 92 * suave
        local ny = Gig.ES.PY - 14 - 78 * suave
        local esc = 0.5 + 3.5 * suave
        if t > 6.6 then local q = (t - 6.6) / 1.2; nx = nx - q * q * 90; ny = ny - q * q * 80; esc = esc + q * q * 5 end
        esc = floor(esc * 2 + 0.5) / 2
        local empujon = 0
        if te > 0.9 and te < 1.6 then empujon = sin(te * 50) * 3 end
        local ang = -0.8 + sin(t * 2) * 0.05
        e.nave = {x = nx + empujon, y = ny, esc = esc, ang = ang}
        for _, p in ipairs(e.parts) do
            if p.k == "estela" then
                local a = p.vida / p.v
                local s = max(1, floor((p.s or 2) * 0.8))
                color(C.cian, a * 0.8); lg.rectangle("fill", floor(p.x), floor(p.y), s, s)
            end
        end
        lg.push(); lg.translate(nx + empujon, ny); lg.rotate(ang)
        Dib.nave(0, 0, save.nave, esc, true)
        lg.pop()
        for _, p in ipairs(e.parts) do
            local a = min(1, p.vida / p.v)
            if p.k == "pedazo" then
                lg.push(); lg.translate(p.x, p.y); lg.rotate(p.rot)
                color(P.roca, a); lg.rectangle("fill", -p.s / 2, -p.s / 2, p.s, p.s)
                color(C.naranja, a * 0.8); lg.rectangle("fill", -p.s / 2, -p.s / 2, p.s, 1)
                lg.pop()
            elseif p.k == "chispa" then
                color((floor(p.vida * 30) % 2 == 0) and C.amarillo or C.blanco, a); lg.rectangle("fill", floor(p.x), floor(p.y), 1, 1)
            end
        end
        if te > 0 then textoCentro("EXPLOSION: " .. tipo, 188, 1, C.gris) end
        if te > 0.9 and te < 1.3 then textoCentro("LA ONDA TE ALCANZO!", 6, 1, C.rojo) end
        if te > 1.3 then
            textoCentro("APENAS ALCANZASTE A SALIR!", 3, 1, (floor(t * 6) % 2 == 0) and C.amarillo or C.blanco)
            textoCentro("QUEDABAN " .. string.format("%.1f", max(0, e.sobra)) .. " SEGUNDOS", 10, 1, C.rojo)
        end
    end
    -- franjas negras de CINE arriba y abajo (los textos de arriba se dibujan despues encima)
    lg.pop(); lg.push()
    color(C.negro); lg.rectangle("fill", -4, 0, W + 8, 18); lg.rectangle("fill", -4, H - 18, W + 8, 18)
    if t < 3.2 then
        local txt = (t < 1.3) and "CORRE A LA NAVE!" or ((t < 2.1) and "DESPEGANDO..." or "SAL DEL PLANETA!")
        textoCentro(txt, 6, 1, (floor(t * 6) % 2 == 0) and C.rojo or C.amarillo)
    else
        if te > 0 then textoCentro("EXPLOSION: " .. Gig.ES.TIPOS[e.tipo], 188, 1, C.gris) end
        if te > 0.9 and te < 1.3 then textoCentro("LA ONDA TE ALCANZO!", 6, 1, C.rojo)
        elseif te > 1.3 then
            textoCentro("APENAS ALCANZASTE A SALIR!", 3, 1, (floor(t * 6) % 2 == 0) and C.amarillo or C.blanco)
            textoCentro("QUEDABAN " .. string.format("%.1f", max(0, e.sobra)) .. " SEGUNDOS", 10, 1, C.rojo)
        end
    end
    -- se va a negro al final
    if t > Gig.ES.DURA - 0.4 then color(C.negro, (t - (Gig.ES.DURA - 0.4)) / 0.4); lg.rectangle("fill", -4, 0, W + 8, H) end
    lg.pop()
end

Gig.ES.updBase = love.update
function love.update(dt)
    if G.estado == "escape" then
        tiempo = tiempo + dt
        G.temblor = max(0, (G.temblor or 0) - dt)
        G.flash = max(0, (G.flash or 0) - dt)
        Gig.ES.actualizar(dt)
        return
    end
    Gig.ES.updBase(dt)
end
Gig.ES.drawBase = love.draw
function love.draw()
    local enEscape = G.estado == "escape" or (G.estado == "pausa" and G.pausaDe == "escape")
    if not enEscape then return Gig.ES.drawBase() end
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0, 0, 0, 1)
    Gig.ES.dibujar()
    if G.estado == "pausa" then Dib.pausa() end
    love.graphics.setCanvas()
    love.graphics.clear(0, 0, 0, 1)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(canvas, offX, offY, 0, escala, escala)
end

-- ---------------------------------------------------------------- PARASITO Y % DE CORRUPCION
Gig.PA = {W = 24, H = 18}
function Gig.PA.pct(i)
    local lv = Corr.nivel(i)
    if lv == 0 then return 0 end
    save.corrPct = save.corrPct or {}
    local p = save.corrPct[i]
    if not p then
        p = (lv == 2) and (82 + (i * 7) % 15) or (35 + (i * 17) % 40)
        save.corrPct[i] = p
    end
    if lv == 2 and p < 80 then p = 80 + (i * 7) % 15; save.corrPct[i] = p end
    if lv == 1 and p >= 80 then p = 79; save.corrPct[i] = p end
    return p
end
Gig.PA.sectorBase = Corr.iniciarSector
function Corr.iniciarSector()
    Gig.PA.sectorBase()
    save.corrPct = {}
end
Gig.PA.saltarBase = Corr.saltar
function Corr.saltar(dest)
    local msg = Gig.PA.saltarBase(dest)
    -- cada viaje la corrupcion crece un poquito
    for i = 1, #G.nodos do
        if Corr.nivel(i) > 0 and i ~= dest then
            local p = Gig.PA.pct(i) + rnd(3, 8)
            if p >= 80 and save.corr[i] == 1 then
                save.corr[i] = 2; minas[i] = nil
                msg = msg or (G.nodos[i].nombre .. " LLEGO AL 80% DE CORRUPCION! YA NO SE PUEDE SALVAR")
            end
            save.corrPct[i] = min(100, p)
        end
    end
    return msg
end
Gig.PA.genBase = Mina.generar
function Mina.generar(nodo)
    local m = Gig.PA.genBase(nodo)
    if Corr.nivel(nodo.i) == 0 or G.nodos[nodo.i] ~= nodo then return m end
    -- la sala del nucleo se hace mas ancha para pelear
    local cc = math.ceil(COLS / 2)
    local rn = m.prof - 3
    local arriba = m.robot and (rn - 3) or (rn - 6)
    for r = arriba, rn do for c = max(2, cc - 9), min(COLS - 1, cc + 9) do
        if m.mapa[r][c] ~= "n" then m.mapa[r][c] = "." end
    end end
    for c = max(2, cc - 9), min(COLS - 1, cc + 9) do m.mapa[rn + 1][c] = "b" end
    -- el parasito tapa el nucleo
    local fuerte = Gig.PA.pct(nodo.i) >= 80
    local hp = floor((10 + save.sector / 2) * (fuerte and 1.5 or 1))
    m.parasito = {x = (cc - 1) * T + 4 - Gig.PA.W / 2, y = rn * T - Gig.PA.H, hp = hp, max = hp, estado = "dormido",
        t = 0, inv = 0, golpe = 0, tiro = 2, esporas = {}, cc = cc, rn = rn, nucleo = m.mapa[rn][cc] == "n", arriba = arriba}
    if m.parasito.nucleo then m.mapa[rn][cc] = "b" end
    -- sin bichos en la sala
    for k = #m.bichos, 1, -1 do
        local b = m.bichos[k]
        if b.y >= (arriba - 2) * T then quitar(m.bichos, k) end
    end
    return m
end
function Gig.PA.danar(p, n, x, y)
    if p.inv > 0 or p.hp <= 0 or p.estado == "dormido" then return end
    n = floor(n * 10 + 0.5) / 10
    p.hp = p.hp - n
    p.golpe, p.inv = 0.25, 0.35
    sonar(SFX.golpe)
    G.temblor = max(G.temblor, 0.15)
    chispazo(x, y, 12, {C.morado, C.rosa, C.blanco})
    flotar("-" .. n, x - 4, y - 10, C.rosa)
    if p.hp <= 0 then Gig.PA.ganar(p) end
end
function Gig.PA.ganar(p)
    local i = mina.nodo.i
    local cx, cy = p.x + Gig.PA.W / 2, p.y + Gig.PA.H / 2
    mina.parasito = nil
    if p.nucleo then mina.mapa[p.rn][p.cc] = "n" end
    chispazo(cx, cy, 40, {C.morado, C.rosa, C.blanco, C.verde})
    G.flash = 0.5
    sonar(SFX.boom)
    if Gig.PA.pct(i) < 80 then
        -- SE SALVO EL PLANETA
        save.corr[i] = 0; mina.corr = 0; save.corrPct[i] = nil
        save.curados = (save.curados or 0) + 1
        local premio = 2000 * save.sector
        save.dinero = save.dinero + premio; save.total = save.total + premio
        ganarLlaves(2, "VENCISTE AL PARASITO Y SALVASTE EL PLANETA! +$" .. premio .. " Y")
        G.aviso.t = 5
        medalla("curar")
        tocarMusica("mina")
    else
        -- YA NO HAY SALVACION: el nucleo se rompe con el parasito
        if p.nucleo then
            mina.mapa[p.rn][p.cc] = "."
            local premio = 500 * save.sector
            save.nucleos[i] = true
            save.dinero = save.dinero + premio; save.total = save.total + premio
            medalla("nucleo")
        end
        Corr.nucleoRoto(cx, cy)
        avisar("EL PARASITO SE LLEVO EL NUCLEO! EL PLANETA VA A EXPLOTAR. HUYE A LA SUPERFICIE!", C.rojo, 4.5)
    end
    revisarMedallas()
    guardar()
end
Gig.PA.pegarBase = Taller.AR.pegar
function Taller.AR.pegar(x, y, rx, ry, dmg)
    dmg = dmg * Gig.GE.mult(save.armaMina)
    local alguien = Gig.PA.pegarBase(x, y, rx, ry, dmg)
    local p = mina and mina.parasito
    if p and p.estado ~= "dormido" and x + rx > p.x and x - rx < p.x + Gig.PA.W and y + ry > p.y and y - ry < p.y + Gig.PA.H then
        Gig.PA.danar(p, dmg, x, y)
        alguien = true
    end
    return alguien
end
Gig.PA.actBase = Mina.actualizar
function Mina.actualizar(dt)
    local p = mina and mina.parasito
    local dins = {}
    if p then for _, d in ipairs(G.dinamitas) do dins[#dins + 1] = d end end
    Gig.PA.actBase(dt)
    if not p or G.estado ~= "mina" or not mina or mina.parasito ~= p or G.rescate then return end
    local PW, PH = Gig.PA.W, Gig.PA.H
    local cx, cy = p.x + PW / 2, p.y + PH / 2
    -- dinamita que exploto cerca
    for _, d in ipairs(dins) do
        local sigue = false
        for _, d2 in ipairs(G.dinamitas) do if d2 == d then sigue = true end end
        if not sigue and abs(d.x - cx) < 26 and abs(d.y - cy) < 24 then p.inv = 0; Gig.PA.danar(p, 3, d.x, d.y) end
    end
    if not mina.parasito then return end
    p.t = p.t + dt
    p.inv = max(0, p.inv - dt)
    p.golpe = max(0, p.golpe - dt)
    local jr = floor((j.y + j.h) / T) + 1
    if p.estado == "dormido" then
        if jr >= p.arriba - 1 and abs(j.x + 3 - cx) < 90 then
            p.estado, p.t = "pelea", 0
            sonar(SFX.jefe); tocarMusica("jefe")
            G.temblor = 0.5
            local pc = Gig.PA.pct(mina.nodo.i)
            if pc < 80 then avisar("UN PARASITO! CORRUPCION " .. pc .. "%. VENCELO Y EL PLANETA SE SALVA. PISALO O USA TUS ARMAS", C.rosa, 4.5)
            else avisar("CORRUPCION " .. pc .. "%: YA NO HAY SALVACION! VENCE AL PARASITO Y HUYE ANTES DE QUE EXPLOTE", C.rojo, 4.5) end
        end
        return
    end
    -- esporas
    local enojado = p.hp <= p.max / 2
    p.tiro = p.tiro - dt
    if p.tiro <= 0 then
        p.tiro = enojado and 1.0 or 1.6
        local n = enojado and 3 or 2
        for k = 1, n do
            local dx, dy = (j.x + 3) - cx, (j.y + 3) - (p.y + 3)
            local d = max(1, sqrt(dx * dx + dy * dy))
            local a = math.atan2(dy, dx) + (k - (n + 1) / 2) * 0.35
            p.esporas[#p.esporas + 1] = {x = cx, y = p.y + 3, vx = cos(a) * 55, vy = sin(a) * 55, t = 0}
        end
        sonar(SFX.raro)
    end
    for k = #p.esporas, 1, -1 do
        local s = p.esporas[k]
        s.t = s.t + dt
        s.x, s.y = s.x + s.vx * dt, s.y + s.vy * dt
        if s.t > 3 or solido(floor(s.x / T) + 1, floor(s.y / T) + 1) then quitar(p.esporas, k)
        elseif abs(s.x - (j.x + 3)) < 4 and abs(s.y - (j.y + 3.5)) < 4 then
            danar(5 + save.sector, "TE PEGO UNA ESPORA DEL PARASITO")
            quitar(p.esporas, k)
        end
    end
    -- pisarlo o chocar con el
    local py = j.y + j.h
    local jx = j.x + 3
    local py0 = p.prevPy or py
    if py0 <= p.y + 2 and py >= p.y and jx > p.x + 2 and jx < p.x + PW - 2 then
        Gig.PA.danar(p, 1, jx, p.y)
        j.vy = -150
        j.y = p.y - j.h - 4
    elseif jx > p.x and jx < p.x + PW and py > p.y + 4 and j.y < p.y + PH then
        if tienePoder("laser") then Gig.PA.danar(p, 1, jx, j.y)
        else
            danar(8 + save.sector, "EL PARASITO TE ATRAPO")
            j.vx = (jx < cx) and -100 or 100
            j.vy = -90
        end
    end
    p.prevPy = j.y + j.h
end
function Gig.PA.dibujar(p, cam)
    local lg = love.graphics
    local x, y = floor(p.x), floor(p.y - cam)
    if y < -40 or y > H + 20 then return end
    local PW, PH = Gig.PA.W, Gig.PA.H
    local dorm = p.estado == "dormido"
    local lat = dorm and 0.5 or (1 + 0.15 * sin(tiempo * ((p.hp <= p.max / 2) and 10 or 5)))
    local cuerpo = (p.golpe > 0) and C.blanco or {0.55, 0.12, 0.6}
    -- tentaculos
    for k = 0, 4 do
        local bx = x + 3 + k * 4.5
        local a = sin(tiempo * 3 + k) * (dorm and 1 or 3)
        color({0.4, 0.08, 0.45})
        for s = 0, 4 do lg.rectangle("fill", bx + a * s / 4, y + PH - 2 - s * 2 + 6, 2, 2) end
    end
    -- cuerpo
    color({0.3, 0.05, 0.35}); lg.ellipse("fill", x + PW / 2, y + PH / 2 + 2, PW / 2 + 1, PH / 2 * lat + 1)
    color(cuerpo); lg.ellipse("fill", x + PW / 2, y + PH / 2 + 2, PW / 2, PH / 2 * lat)
    color(C.rosa, 0.6); lg.circle("fill", x + 6, y + 6, 2); lg.circle("fill", x + PW - 6, y + 8, 1.5); lg.circle("fill", x + 9, y + PH - 4, 1.5)
    -- ojo
    if dorm then
        color(C.negro); lg.rectangle("fill", x + PW / 2 - 4, y + PH / 2 + 1, 8, 1)
    else
        local dx = (j.x + 3 > x + PW / 2) and 1 or -1
        color(C.amarillo); lg.circle("fill", x + PW / 2, y + PH / 2, 4)
        color(C.rojo); lg.circle("fill", x + PW / 2 + dx, y + PH / 2, 2)
    end
    -- esporas
    for _, s in ipairs(p.esporas) do
        color(C.rosa, 0.4); lg.circle("fill", s.x, s.y - cam, 3)
        color(C.verde); lg.rectangle("fill", floor(s.x) - 1, floor(s.y - cam) - 1, 2, 2)
    end
end
Gig.PA.dibBase = Dib.mina
function Dib.mina()
    Gig.PA.dibBase()
    local p = mina and mina.parasito
    if not p then return end
    local cx = G.camXi or 0
    if cx ~= 0 then love.graphics.push(); love.graphics.translate(-cx, 0) end   -- (antes: solo gigantes y cx positivo)
    Gig.PA.dibujar(p, floor(G.camY + 0.5))
    if cx ~= 0 then love.graphics.pop() end
end
Gig.PA.hudBase = Dib.hudMina
function Dib.hudMina()
    Gig.PA.hudBase()
    if not mina then return end
    local i = mina.nodo.i
    local pc = Gig.PA.pct(i)
    if pc > 0 and not G.boom then
        local s = "CORRUPCION " .. pc .. "%"
        color(C.negro, 0.6); love.graphics.rectangle("fill", 0, H - 26, textoAncho(s) + 4, 8)
        texto(s, 2, H - 25, 1, (pc >= 80) and C.rojo or C.morado)
    end
    local p = mina.parasito
    if p and p.estado ~= "dormido" then
        local w = 120
        color(C.negro, 0.7); love.graphics.rectangle("fill", 40, 32, w, 12)
        texto("PARASITO", 42, 33, 1, C.rosa)
        color(C.oscuro); love.graphics.rectangle("fill", 42, 40, w - 4, 2)
        color(C.rosa); love.graphics.rectangle("fill", 42, 40, floor((w - 4) * max(0, p.hp) / p.max), 2)
    end
end

-- ---------------------------------------------------------------- GEMAS: COFRE EXCLUSIVO Y ARMAS HASTA NIVEL 100
Gig.GE = {COFRE = 15}
function Gig.GE.nivel(id) return (save.armaNv or {})[id] or 1 end
function Gig.GE.mult(id) return 1 + 0.05 * (Gig.GE.nivel(id) - 1) end
function Gig.GE.precio(id) return 1 + floor(Gig.GE.nivel(id) / 10) end
function Gig.GE.filas() return 1 + #Taller.AR.MINA end
function Gig.GE.comprar(k)
    if k == 1 then
        if G.cofre then return end
        if save.gemas < Gig.GE.COFRE then sonar(SFX.no); avisar("TE FALTAN " .. (Gig.GE.COFRE - save.gemas) .. " GEMAS. BUSCALAS EN LAS CAJAS DE LA MINA", C.rojo, 2.5); return end
        save.gemas = save.gemas - Gig.GE.COFRE
        save.cofres = save.cofres + 1
        local premio = S.premioCofre(4)
        if rnd() < 0.5 then
            -- EXCLUSIVO: ademas te da un regalo de dinero
            local extra = 5000 * save.sector
            save.dinero = save.dinero + extra; save.total = save.total + extra
            avisar("COFRE EXCLUSIVO! TAMBIEN TE DIO $" .. extra, C.rosa, 3)
        end
        G.cofre = {r = 4, t = 0, premio = premio, abierto = false, golpe = 0}
        medalla("cofre"); medalla("legendario")
        revisarMedallas()
        guardar()
        return
    end
    local a = Taller.AR.MINA[k - 1]
    if not a then return end
    if not save.armasMina[a.id] then sonar(SFX.no); avisar("PRIMERO FABRICA " .. a.nombre .. " EN EL TALLER DE LA NAVE", C.gris, 2.5); return end
    local nv = Gig.GE.nivel(a.id)
    if nv >= 100 then sonar(SFX.no); avisar(a.nombre .. " YA ESTA EN EL NIVEL 100!", C.amarillo, 2); return end
    local pr = Gig.GE.precio(a.id)
    if save.gemas < pr then sonar(SFX.no); avisar("TE FALTAN " .. (pr - save.gemas) .. " GEMAS", C.rojo, 2); return end
    save.gemas = save.gemas - pr
    save.armaNv = save.armaNv or {}
    save.armaNv[a.id] = nv + 1
    sonar(SFX.compra)
    avisar(a.nombre .. " NIVEL " .. (nv + 1) .. "! PEGA " .. floor(Gig.GE.mult(a.id) * 100) .. "%", C.cian, 2)
    guardar()
end
Gig.GE.accionBase = Lob.accion
function Lob.accion(a)
    local lob = G.lob
    if G.nuevo or G.cofre or lob.ayuda or lob.fabricar or Lob.TABS[lob.tab] ~= "MEJORAS" or lob.foco ~= "contenido" then return Gig.GE.accionBase(a) end
    lob.mejPag = lob.mejPag or 1
    if a == "izq" or a == "der" then
        lob.mejPag = 3 - lob.mejPag; lob.gemSel = lob.gemSel or 1; sonar(SFX.menu); return
    end
    if lob.mejPag == 1 then return Gig.GE.accionBase(a) end
    local n = Gig.GE.filas()
    lob.gemSel = lob.gemSel or 1
    if a == "arriba" then lob.gemSel = max(1, lob.gemSel - 1); sonar(SFX.menu)
    elseif a == "abajo" then
        if lob.gemSel >= n then lob.foco = "barra" else lob.gemSel = lob.gemSel + 1 end
        sonar(SFX.menu)
    elseif a == "aceptar" then Gig.GE.comprar(lob.gemSel)
    else return Gig.GE.accionBase(a) end
end
-- Dib.tabMejoras: (antes) solo la lista con dinero. Ahora 2 paginas: DINERO y GEMAS
Gig.GE.tabBase = Dib.tabMejoras
function Dib.tabMejoras()
    local lob = G.lob
    lob.mejPag = lob.mejPag or 1
    -- pestanitas
    local function pest(x, s, on) color(on and C.amarillo or C.oscuro, on and 0.3 or 0.6); love.graphics.rectangle("fill", x, 19, 60, 10); texto(s, x + 30 - textoAncho(s) / 2, 21, 1, on and C.amarillo or C.gris) end
    if lob.mejPag == 1 then
        -- pagina de DINERO (la de antes, con las filas un poco mas juntas para que quepa SUERTE)
        for i, m in ipairs(MEJORAS) do
            local y = 32 + (i - 1) * 9.5
            y = floor(y)
            local sel = lob.tienda == i and lob.foco == "contenido"
            -- if sel then color(C.amarillo, 0.22); love.graphics.rectangle("fill", 4, y - 1, 192, 9); texto(">", 3, y, 1, C.amarillo) end   (antes)
            if sel then color(C.amarillo, 0.22); love.graphics.rectangle("fill", 4, y - 1, 192, 9); texto(">", 3 + floor(tiempo * 4) % 2, y, 1, C.amarillo) end   -- (menu) se mueve
            texto(m.nombre, 9, y, 1, (m.id == "suerte") and C.verde or C.blanco)
            local medio, precio = S.info("MEJORAS", i)
            texto(medio, 90, y, 1, C.cian)
            local ps = precio and ("$" .. precio) or "MAX"
            texto(ps, 194 - textoAncho(ps), y, 1, precio and ((save.dinero >= precio) and C.amarillo or C.rojo) or C.gris)
        end
        local _, _, desc = S.info("MEJORAS", lob.tienda)
        panel(3, 112, 194, 38, C.oscuro)
        local l = envolver(desc, 186)
        for k = 1, min(4, #l) do texto(l[k], 7, 115 + (k - 1) * 8, 1, C.blanco) end
        textoCentro("A: MEJORAR  IZQ/DER: GEMAS", 156, 1, C.gris)
    else
        -- pagina de GEMAS
        local gs = "TIENES " .. save.gemas .. " GEMAS"
        texto(gs, 194 - textoAncho(gs), 32, 1, C.rosa)
        local n = Gig.GE.filas()
        for k = 1, n do
            local y = 42 + (k - 1) * 10
            local sel = lob.gemSel == k and lob.foco == "contenido"
            -- if sel then color(C.rosa, 0.22); love.graphics.rectangle("fill", 4, y - 1, 192, 9); texto(">", 3, y, 1, C.rosa) end   (antes)
            if sel then color(C.rosa, 0.22); love.graphics.rectangle("fill", 4, y - 1, 192, 9); texto(">", 3 + floor(tiempo * 4) % 2, y, 1, C.rosa) end   -- (menu) se mueve
            if k == 1 then
                texto("COFRE EXCLUSIVO", 9, y, 1, RAREZAS[4].col)
                local ps = Gig.GE.COFRE .. " GEMAS"
                texto(ps, 194 - textoAncho(ps), y, 1, (save.gemas >= Gig.GE.COFRE) and C.rosa or C.rojo)
            else
                local a = Taller.AR.MINA[k - 1]
                local tiene = save.armasMina[a.id]
                texto(a.nombre, 9, y, 1, tiene and a.col or C.oscuro)
                local nv = Gig.GE.nivel(a.id)
                texto("NV " .. nv .. "/100", 104, y, 1, C.cian)
                local ps = (nv >= 100) and "MAX" or (Gig.GE.precio(a.id) .. " GEMAS")
                texto(ps, 194 - textoAncho(ps), y, 1, (nv >= 100) and C.gris or ((save.gemas >= Gig.GE.precio(a.id)) and C.rosa or C.rojo))
            end
        end
        local desc
        local k = lob.gemSel or 1
        if k == 1 then desc = "UN COFRE LEGENDARIO SIN LLAVES. LA MITAD DE LAS VECES TAMBIEN TE REGALA DINERO"
        else
            local a = Taller.AR.MINA[k - 1]
            desc = a.txt .. ". CADA NIVEL PEGA 5% MAS. AHORA PEGA " .. floor(Gig.GE.mult(a.id) * 100) .. "%"
            if not save.armasMina[a.id] then desc = "PRIMERO FABRICALA EN EL TALLER DE LA NAVE. " .. desc end
        end
        panel(3, 114, 194, 36, C.oscuro)
        local l = envolver(desc, 186)
        for q = 1, min(4, #l) do texto(l[q], 7, 117 + (q - 1) * 8, 1, C.blanco) end
        textoCentro("A: COMPRAR  IZQ/DER: DINERO", 156, 1, C.gris)
    end
    pest(38, "DINERO", lob.mejPag == 1)
    pest(102, "GEMAS", lob.mejPag == 2)
end

-- ---------------------------------------------------------------- (idea de Maximo) EL PLANETA ES REDONDO
-- Si caminas hacia un lado sales por el otro. En la costura se dibuja la mina 2 veces:
-- el final de la vuelta a la izquierda y el principio a la derecha.
-- (3.0) lo del DOOMSDAY, el GUSANO y las ESTRELLAS se dibuja aqui, ANTES del planeta redondo,
-- para que en la costura se dibuje 2 veces (cada mitad con su recorte), igual que la mina
Gig.V3dib = Dib.mina
function Dib.mina()
    Gig.V3dib()
    if mina and Taller.V3 then Taller.V3.dibMundo() end
end

Gig.VU = {}
Gig.VU.dibBase = Dib.mina
function Dib.mina()
    if not mina then return Gig.VU.dibBase() end
    local lg = love.graphics
    local ancho = COLS * T
    local cx = floor((G.camX or 0) + 0.5) % ancho
    local resto = ancho - cx           -- cuanto de esta vuelta cabe en la pantalla
    if resto >= W then
        G.camDib = cx; Gig.VU.dibBase(); G.camDib = nil
        return
    end
    local sx = floor(lg.transformPoint(resto, 0) + 0.5)
    -- (arreglo, aviso de Maximo) el robot en la costura se cortaba con una linea: en cada mitad
    -- se dibujaba solo en su lado. Ahora en cada mitad se pone del lado que se ve, y se ve completo.
    local jx = j and j.x
    lg.setScissor(0, 0, max(0, sx), H)
    if jx and jx < ancho / 2 then j.x = jx + ancho end   -- (arreglo) en la mitad izquierda (el final de la vuelta)
    G.camDib = cx; Gig.VU.dibBase()
    if jx then j.x = jx end
    lg.setScissor(max(0, sx), 0, W, H)
    if jx and jx > ancho / 2 then j.x = jx - ancho end   -- (arreglo) en la mitad derecha (el principio de la vuelta)
    G.camDib = cx - ancho; Gig.VU.dibBase()
    if jx then j.x = jx end
    lg.setScissor()
    G.camDib = nil
end

-- ---------------------------------------------------------------- ACTUALIZACION 2.0 (idea de Maximo: perks, habilidades y cosas que se noten)
--  * 3 PERKS NUEVOS (salen en cofres, hasta nivel 5): REGENERA, GASOLINERO y VELOZ
--  * COMBO: si sacas minerales seguido sube el COMBO y te da dinero extra
--  * VERSION 2.0 en la pantalla de titulo
Taller.V2 = {}
for _, id in ipairs({"regenera", "gasolinero", "veloz"}) do Taller.P.ORDEN[#Taller.P.ORDEN + 1] = id end
Taller.P.INFO.regenera   = {nombre = "REGENERA",   col = C.verde,    txt = function(n) return "SI NO TE PEGAN EN 4 SEG RECUPERAS " .. n .. " DE VIDA CADA SEGUNDO" end}
Taller.P.INFO.gasolinero = {nombre = "GASOLINERO", col = C.naranja,  txt = function(n) return "TU ROBOT GASTA " .. (8 * n) .. "% MENOS GASOLINA" end}
Taller.P.INFO.veloz      = {nombre = "VELOZ",      col = C.amarillo, txt = function(n) return "TU ROBOT CAMINA " .. (7 * n) .. "% MAS RAPIDO" end}

Taller.V2.actBase = Mina.actualizar
function Mina.actualizar(dt)
    local V = Taller.V2
    G.velMult = 1 + 0.07 * Taller.P.activo("veloz")
    local gasAntes = j and j.gas
    local vidaAntes = j and j.vida
    local cargaAntes = cargaTotal()
    V.actBase(dt)
    if not mina or not j or G.estado ~= "mina" then return end
    -- GASOLINERO: te regresa parte de lo que gastaste
    local ng = Taller.P.activo("gasolinero")
    if ng > 0 and gasAntes and j.gas < gasAntes then j.gas = j.gas + (gasAntes - j.gas) * 0.08 * ng end
    -- REGENERA: despues de 4 segundos sin golpes
    local nr = Taller.P.activo("regenera")
    if vidaAntes and j.vida < vidaAntes then V.sinGolpe = 0 end
    V.sinGolpe = (V.sinGolpe or 0) + dt
    if nr > 0 and V.sinGolpe > 4 and j.vida > 0 and j.vida < valorDe("blindaje") and not G.rescate then
        V.reg = (V.reg or 0) + dt * nr
        if V.reg >= 1 then
            local n = floor(V.reg)
            V.reg = V.reg - n
            j.vida = min(valorDe("blindaje"), j.vida + n)
            flotar("+" .. n, j.x - 2, j.y - 6, C.verde)
        end
    end
    -- COMBO: minerales seguidos
    local cargaAhora = cargaTotal()
    if cargaAhora > cargaAntes then
        V.combo = ((V.comboT or 0) > 0) and (V.combo or 0) + 1 or 1
        V.comboT = 2.5
        V.comboPop = 0.35
        if V.combo >= 3 then
            local extra = floor(8 * multSector() * min(V.combo, 15))
            save.dinero = save.dinero + extra; save.total = save.total + extra
            flotar("COMBO +$" .. extra, j.x - 14, j.y - 14, C.amarillo)
            if V.combo % 5 == 0 then sonar(SFX.gema) end
        end
    end
    if (V.comboT or 0) > 0 then
        V.comboT = V.comboT - dt
        if V.comboT <= 0 then V.combo = 0 end
    end
    V.comboPop = max(0, (V.comboPop or 0) - dt)
end
Taller.V2.entrarBase = Mina.entrar
function Mina.entrar(i)
    Taller.V2.entrarBase(i)
    Taller.V2.combo, Taller.V2.comboT, Taller.V2.sinGolpe = 0, 0, 0
end
Taller.V2.hudBase = Dib.hudMina
function Dib.hudMina()
    Taller.V2.hudBase()
    local V = Taller.V2
    if not mina or (V.combo or 0) < 2 or (V.comboT or 0) <= 0 then return end
    local e = (V.comboPop > 0) and 2 or 1
    local col = (V.combo >= 10) and ARCOIRIS[floor(tiempo * 8) % 6 + 1] or ((V.combo >= 5) and C.naranja or C.amarillo)
    local s = "COMBO X" .. V.combo
    texto(s, W - #s * 4 * e - 3, 46, e, col)
    -- barrita del tiempo que queda
    color(col, 0.8); love.graphics.rectangle("fill", W - 40, 46 + 7 * e, 37 * (V.comboT / 2.5), 1)
end
Taller.V2.tituloBase = Dib.tabJugar
function Dib.tabJugar(...)
    Taller.V2.tituloBase(...)
    -- texto("V2.0", W - 22, 24, 1, C.amarillo, 0.6 + 0.3 * sin(tiempo * 3))   (antes)
    -- texto("V3.0", W - 22, 24, 1, C.amarillo, 0.6 + 0.3 * sin(tiempo * 3))   -- (3.0)   (antes)
    -- texto("V3.1", W - 22, 24, 1, C.amarillo, 0.6 + 0.3 * sin(tiempo * 3))   -- (galaxia doom)   (antes)
    texto("V4.0", W - 22, 24, 1, C.amarillo, 0.6 + 0.3 * sin(tiempo * 3))   -- (4.0)
end
-- =====================================================================
-- (3.0) ACTUALIZACION 3.0 DOOMSDAY (pedido de Maximo: "muchas cosas a todos los juegos y un evento de DOOMSDAY")
--  * DOOMSDAY: a veces, al cavar, el nucleo del planeta se vuelve inestable. Suena la sirena, tiembla,
--    caen METEORITOS que rompen la roca y el MAGMA sube poco a poco desde abajo.
--    Aguanta la cuenta regresiva (premio completo) o escapa a la superficie (premio menor).
--    Premios exclusivos: PINTURA DOOMSDAY (1 vez) y CASCO DOOMSDAY (3 veces). Se guarda cuantos sobreviviste.
--  * ESTRELLAS FUGACES: algunos meteoritos dejan una estrella que vale dinero.
--  * FIEBRE DE ORO: evento chiquito de 20 segundos: cada mineral te da dinero extra al momento.
--  * GUSANO DE ROCA: enemigo nuevo desde 25 M que atraviesa la piedra. Se vence con el arma del robot.
--  * EL REY DEL FIN (villano original, pedido de Maximo): aparece al empezar el DOOMSDAY y al final de la
--    cuenta baja como JEFE FINAL. Vencelo o aguanta 25 segundos: premio todavia mas grande.
--  * PERKS nuevos: ANTIMAGMA y TESORERO.  * 4 MEDALLAS nuevas.  * V3.0 en el menu.
--  * Optimizado: textos partidos, equipo, cometa, iconos de armas y cofres ya no hacen basura en cada cuadro.
-- Todo vive en la tabla Taller.V3 (el archivo ya tiene casi 200 variables locales).
-- =====================================================================
Taller.V3 = {DD = nil, fin = nil, minaT = 0, ESPERA = 150, DURA = 45, met = {}, est = {}, gus = {}, cg = {}, bolas = {},
    fiebreT = 0, fiebreCuenta = 0, gusT = 40, cometaC = {}, eqC = {}, joyL = nil, joyN = -1,
    FUEGO = {C.naranja, C.amarillo, C.rojo}, DORADO = {C.amarillo, C.blanco, C.naranja}, POLVO = {C.gris, C.gris}}

-- medallas, estilos exclusivos y perks nuevos (van al final de sus listas: las partidas viejas siguen igual)
MEDALLAS[#MEDALLAS + 1] = {id = "doomsday", nombre = "SOBREVIVISTE AL DOOMSDAY"}
MEDALLAS[#MEDALLAS + 1] = {id = "doom5", nombre = "SOBREVIVISTE A 5 DOOMSDAY"}
MEDALLAS[#MEDALLAS + 1] = {id = "fiebre", nombre = "FIEBRE DE ORO"}
MEDALLAS[#MEDALLAS + 1] = {id = "gusano", nombre = "VENCISTE A UN GUSANO DE ROCA"}
ESTILO[#ESTILO + 1] = {tipo = "pintura", id = "doomsday", nombre = "PINTURA DOOMSDAY", doom = 1, col = {0.45, 0.07, 0.09},
    txt = "SE GANA SOBREVIVIENDO AL DOOMSDAY: ROJO VOLCAN CON GRIETAS DE MAGMA"}
ESTILO[#ESTILO + 1] = {tipo = "gorro", id = "doomcasco", nombre = "CASCO DOOMSDAY", doom = 3,
    txt = "SE GANA SOBREVIVIENDO 3 DOOMSDAY: CASCO NEGRO CON LLAMAS"}
for _, id in ipairs({"antimagma", "tesorero"}) do Taller.P.ORDEN[#Taller.P.ORDEN + 1] = id end
Taller.P.INFO.antimagma = {nombre = "ANTIMAGMA", col = {1, 0.4, 0.1}, txt = function(n) return "EL MAGMA Y LOS METEORITOS DEL DOOMSDAY TE QUITAN " .. (15 * n) .. "% MENOS VIDA" end}
Taller.P.INFO.tesorero  = {nombre = "TESORERO",  col = C.rosa, txt = function(n) return "LAS GEMAS RARAS TE DAN +" .. (20 * n) .. "% DE DINERO" end}

-- ---------------------------------------------------------------- ayudantes
function Taller.V3.dxW(a, b)   -- distancia en x en el planeta redondo (por el lado mas corto)
    local an = COLS * T
    return (a - b + an / 2) % an - an / 2
end
function Taller.V3.red() return 1 - 0.15 * Taller.P.activo("antimagma") end
function Taller.V3.idEstilo(id) for i, e in ipairs(ESTILO) do if e.id == id then return i end end return 0 end
function Taller.V3.libre()   -- no empieza un DOOMSDAY si estas peleando con el robot o el parasito
    local r, p = mina.robot, mina.parasito
    if r and r.estado ~= "dormido" and r.estado ~= "roto" then return false end
    if p and p.estado ~= "dormido" then return false end
    return not G.boom and not G.rescate
end
function Taller.V3.vaciar(t) for i = #t, 1, -1 do t[i] = nil end end

-- ---------------------------------------------------------------- DOOMSDAY
function Taller.V3.empezarDD()
    local V = Taller.V3
    if not mina or not j or G.boom then return false end
    local fondo = (mina.prof - 3) * T
    V.DD = {t = V.DURA, total = V.DURA, magma = min(fondo, j.y + 15 * T), metT = 3, big = 3, sir = 0, temb = 1, fase = "cuenta"}
    V.vaciar(V.met); V.vaciar(V.bolas)
    G.temblor = max(G.temblor, 0.5)
    G.flash = 0.35
    V.lluvia = 0
    sonar(V.sirena)
    Gig.ES.musica()
    -- avisar("!! DOOMSDAY !! EL NUCLEO SE VOLVIO INESTABLE. AGUANTA " .. V.DURA .. " SEGUNDOS O ESCAPA A TU NAVE!", C.rojo, 5)   (antes: tapaba la escena de cine)
    return true
end

function Taller.V3.terminarDD(modo)   -- "aguanto", "escapo" o "perdio"
    local V = Taller.V3
    V.DD = nil
    V.minaT = 0
    V.vaciar(V.met); V.vaciar(V.bolas)
    tocarMusica("mina")
    if modo == "perdio" then avisar("EL DOOMSDAY TE GANO ESTA VEZ... UN DRON TE RESCATA", C.naranja, 3); return end
    if V.enDoom and modo ~= "escapo" then V.doomHecho[save.doomClave] = true end
    local gx = 1 + ((save.galaxia or 1) - 1) * 0.5
    -- local premio = floor(((modo == "aguanto") and 5000 or 3000) * save.sector * gx)   (antes)
    local premio = floor(((modo == "vencio") and 9000 or ((modo == "aguanto") and 6000 or 3000)) * save.sector * gx)   -- (3.0) REY DEL FIN
    local llaves = (modo == "vencio") and 6 or ((modo == "aguanto") and 4 or 2)
    save.dinero = min(999000000000000, save.dinero + premio)
    save.total = save.total + premio
    save.llaves = min(9999, save.llaves + llaves)
    if modo == "aguanto" then save.gemas = save.gemas + 2 end
    if modo == "vencio" then save.gemas = save.gemas + 3 end
    local ds = (modo == "vencio") and 5 or ((modo == "aguanto") and 3 or 1)   -- (3.0) DOOMSITA
    save.doomsita = (save.doomsita or 0) + ds
    if V.enDoom then V.doomHecho[save.doomClave] = true end
    G.temblor = max(G.temblor, 0.4)
    save.doomsday = (save.doomsday or 0) + 1
    medalla("doomsday")
    if save.doomsday >= 5 then medalla("doom5") end
    local nuevo
    for i, e in ipairs(ESTILO) do
        if e.doom and save.doomsday >= e.doom and not save.estilos[i] then save.estilos[i] = true; nuevo = e.nombre end
    end
    V.fin = {t = 6, modo = modo, premio = premio, llaves = llaves, nuevo = nuevo, ds = ds}
    G.flash = 0.6
    sonar(SFX.gema)
    revisarMedallas()
    guardar()
end

function Taller.V3.impacto(m)
    local V = Taller.V3
    local c, r = floor(m.x / T) + 1, floor(m.ty / T) + 1
    for dr = -1, 1 do for dc = -1, 1 do
        local rr = r + dr
        if rr > SUP + 1 and rr <= mina.prof then
            local cc = (c + dc - 1) % COLS + 1
            local l = mina.mapa[rr][cc]
            if l == "t" or l == "r" or l == "h" then mina.mapa[rr][cc] = "." end   -- solo tierra, roca y hielo (los minerales no)
        end
    end end
    chispazo(m.x, m.ty, 14, V.FUEGO)
    sonar(SFX.explota)
    G.temblor = max(G.temblor, 0.18)
    if abs(V.dxW(j.x + 3, m.x)) < 11 and abs(j.y + 3.5 - m.ty) < 11 then
        danar(max(1, floor((8 + save.sector) * V.red())), "UN METEORITO TE PEGO!")
    end
    if V.enDoom and rnd() < 0.4 then V.soltarDoomsita(m.x - 2, m.ty - 6)   -- (3.0) en el PLANETA DOOMSDAY sueltan DOOMSITA
    elseif rnd() < 0.35 and #V.est < 8 then V.est[#V.est + 1] = {x = m.x - 2, y = m.ty - 6, vy = -40, t = 14} end
end

function Taller.V3.actDD(dt)
    local V, D = Taller.V3, Taller.V3.DD
    if G.rescate then V.terminarDD("perdio"); return end
    if G.estado == "naveMenu" or metros() <= 0 then V.terminarDD("escapo"); return end
    if G.estado ~= "mina" then return end
    D.t = D.t - dt
    D.big = max(0, D.big - dt)
    if D.fase ~= "cuenta" then V.actRey(dt); return end
    if D.t <= 0 then V.empezarRey(); return end
    local prisa = 1 - D.t / D.total
    -- sacudidas suaves de vez en cuando (terremoto), no todo el tiempo
    D.temb = D.temb - dt
    if D.temb <= 0 then
        D.temb = 1.4 + rnd() * 1.4 - prisa * 0.6
        G.temblor = max(G.temblor, 0.25)
        for k = 1, 3 do chispazo(j.x + 3 + rnd(-70, 70), G.camY + rnd(14, 60), 1, V.POLVO) end
    end
    -- sirena: al empezar y en los ultimos 10 segundos
    D.sir = D.sir - dt
    if D.sir <= 0 and (D.t > D.total - 4 or D.t < 10) then D.sir = 1; sonar(V.sirena) end
    -- el magma sube poco a poco (nunca llega a la superficie)
    D.magma = max((SUP + 1) * T, D.magma - (3.4 + 1.6 * prisa) * dt)
    if j.y + j.h > D.magma + 1 then
        danar(max(1, floor((valorDe("blindaje") * 0.1 + 3) * V.red())), "AY! EL MAGMA SUBE! VUELA HACIA ARRIBA!")
    end
    for i = #mina.bichos, 1, -1 do   -- los bichos que toca el magma se queman
        local b = mina.bichos[i]
        if b.y > D.magma then chispazo(b.x + 3, D.magma, 4, V.FUEGO); quitar(mina.bichos, i) end
    end
    -- meteoritos: primero sale la marca roja de donde va a caer
    D.metT = D.metT - dt
    if D.metT <= 0 and #V.met < 10 then
        D.metT = 2.4 - 1.4 * prisa
        V.nuevoMeteoro()
    end
    -- (antes: aqui se movian los meteoritos; ahora en Taller.V3.actMeteoros, tambien para la LLUVIA DE METEORITOS)
end
function Taller.V3.nuevoMeteoro()
    local an = COLS * T
    local ty = max((SUP - 1) * T, j.y + 3 + rnd(-10, 14))
    Taller.V3.met[#Taller.V3.met + 1] = {x = (j.x + 3 + rnd(-56, 56)) % an, y = ty - 150, ty = ty, aviso = 0.9, vy = 190}
end
function Taller.V3.actMeteoros(dt)
    local V = Taller.V3
    for i = #V.met, 1, -1 do
        local m = V.met[i]
        if m.aviso > 0 then m.aviso = m.aviso - dt
        else
            m.y = m.y + m.vy * dt
            if m.y >= m.ty then V.impacto(m); quitar(V.met, i) end
        end
    end
end

-- ---------------------------------------------------------------- EL REY DEL FIN (villano original del DOOMSDAY)
Taller.V3.REY = {W = 26, H = 30, HP = 15, DURA = 25}
function Taller.V3.empezarRey()
    local V, D = Taller.V3, Taller.V3.DD
    D.fase = "rey"
    D.rey = {x = (j.x + 3) % (COLS * T), y = j.y - 90, hp = V.REY.HP, max = V.REY.HP, t = V.REY.DURA, inv = 0, tiro = 2.5, golpe = 0}
    V.vaciar(V.met)
    G.temblor = max(G.temblor, 0.5); G.flash = 0.3
    sonar(SFX.jefe)
    avisar("EL REY DEL FIN BAJA! PEGALE CON TU ARMA: BOTON Y. O AGUANTA " .. V.REY.DURA .. " SEGUNDOS", C.cian, 4)
end
function Taller.V3.danarRey(n, x, y)
    local D = Taller.V3.DD
    local r = D and D.rey
    if not r or D.fase ~= "rey" or r.inv > 0 then return end
    r.hp = r.hp - n
    r.inv, r.golpe = 0.3, 0.2
    flotar("-" .. (floor(n * 10 + 0.5) / 10), r.x - 4, r.y - 20, C.cian)
    chispazo(x, y, 8, Taller.V3.DORADO)
    sonar(SFX.golpe)
    if r.hp <= 0 then
        D.fase, D.vencido, D.salir = "sale", true, 2
        G.temblor = max(G.temblor, 0.6); G.flash = 0.5
        for k = 1, 3 do Taller.V3.soltarDoomsita(r.x - 8 + k * 4, r.y) end   -- (3.0) el REY suelta DOOMSITA
        sonar(SFX.boom)
    end
end
function Taller.V3.actRey(dt)
    local V, D = Taller.V3, Taller.V3.DD
    local r = D.rey
    local an = COLS * T
    r.inv = max(0, r.inv - dt)
    r.golpe = max(0, r.golpe - dt)
    if D.fase == "sale" then
        -- se va derrotado: sube temblando y echando chispas
        D.salir = D.salir - dt
        r.y = r.y - 55 * dt
        r.x = r.x + rnd(-1, 1)
        if rnd() < 0.5 then chispazo(r.x + rnd(-10, 10), r.y + rnd(-12, 12), 2, V.FUEGO) end
        if D.salir <= 0 then V.terminarDD(D.vencido and "vencio" or "aguanto") end
    else
        r.t = r.t - dt
        if r.t <= 0 then D.fase, D.vencido, D.salir = "sale", false, 2; sonar(SFX.boom); return end
        -- flota arriba del robot y lo sigue despacito
        local dx = V.dxW(j.x + 3, r.x)
        local ty = max((SUP + 1) * T, j.y - 34 + sin(tiempo * 1.5) * 6)
        r.x = (r.x + max(-26, min(26, dx * 1.5)) * dt) % an
        r.y = r.y + (ty - r.y) * min(1, dt * 1.5)
        -- avienta bolas de fuego lentas hacia el robot (se pueden esquivar)
        r.tiro = r.tiro - dt
        if r.tiro <= 0 and #V.bolas < 8 then
            r.tiro = (r.hp < r.max / 2) and 1.3 or 1.8
            local bx, by = r.x, r.y + 8
            local ex, ey = V.dxW(j.x + 3, bx), j.y + 3.5 - by
            local d = max(1, sqrt(ex * ex + ey * ey))
            V.bolas[#V.bolas + 1] = {x = bx, y = by, vx = ex / d * 48, vy = ey / d * 48, t = 4}
            sonar(SFX.disparo)
        end
        -- tocarlo tambien pega
        if abs(V.dxW(j.x + 3, r.x)) < V.REY.W / 2 and abs(j.y + 3.5 - r.y) < V.REY.H / 2 then
            danar(max(1, floor((6 + save.sector) * V.red())), "EL REY DEL FIN TE EMPUJO!")
        end
    end
    for i = #V.bolas, 1, -1 do
        local b = V.bolas[i]
        b.t = b.t - dt
        b.x, b.y = (b.x + b.vx * dt) % an, b.y + b.vy * dt
        if abs(V.dxW(j.x + 3, b.x)) < 4 and abs(j.y + 3.5 - b.y) < 4 then
            danar(max(1, floor((5 + save.sector) * V.red())), "UNA BOLA DE FUEGO DEL REY!")
            chispazo(b.x, b.y, 6, V.FUEGO)
            quitar(V.bolas, i)
        elseif b.t <= 0 or D.fase == "sale" then quitar(V.bolas, i) end
    end
end
-- el REY DEL FIN: robot rey gigante de metal oscuro, corona dorada de picos y ojos rojos (x, y = centro)
-- Taller.V3.METAL = {0.18, 0.12, 0.26}   (antes: morado)
-- Taller.V3.METAL2 = {0.32, 0.22, 0.45}   (antes)
Taller.V3.METAL = {0.14, 0.3, 0.72}    -- (3.0) idea de Maximo: TRAJE AZUL
Taller.V3.METAL2 = {0.62, 0.66, 0.74}  -- detalles de metal
Taller.V3.AZUL3 = {0.08, 0.17, 0.45}
function Taller.V3.dibRey(x, y, e, blanco)
    local lg = love.graphics
    local M, M2 = Taller.V3.METAL, Taller.V3.METAL2
    if blanco then M, M2 = C.blanco, C.blanco end
    local brillo = 0.6 + 0.4 * sin(tiempo * 6)
    -- aura
    color(C.azul, 0.18 * brillo); lg.circle("fill", x, y, 17 * e)
    -- brazos y manos
    color(M); lg.rectangle("fill", x - 13 * e, y - 3 * e, 4 * e, 11 * e); lg.rectangle("fill", x + 9 * e, y - 3 * e, 4 * e, 11 * e)
    color(M2); lg.circle("fill", x - 11 * e, y + 9 * e, 2.5 * e); lg.circle("fill", x + 11 * e, y + 9 * e, 2.5 * e)
    -- cuerpo con el pecho que brilla
    color(M); lg.rectangle("fill", x - 9 * e, y - 4 * e, 18 * e, 15 * e)
    color(M2); lg.rectangle("fill", x - 9 * e, y - 4 * e, 18 * e, 2 * e)
    if not blanco then   -- (3.0) placas de la armadura y remaches de metal
        color(Taller.V3.AZUL3); lg.rectangle("fill", x - 9 * e, y + 6 * e, 18 * e, e); lg.rectangle("fill", x - e * 0.5, y - 2 * e, e, 8 * e)
        color(M2); lg.rectangle("fill", x - 8 * e, y - e, e, e); lg.rectangle("fill", x + 7 * e, y - e, e, e)
        lg.rectangle("fill", x - 13 * e, y - 3 * e, 4 * e, e); lg.rectangle("fill", x + 9 * e, y - 3 * e, 4 * e, e)
    end
    color(C.rojo, brillo); lg.circle("fill", x, y + 3 * e, 2.5 * e)
    color(C.amarillo, 0.8); lg.rectangle("fill", x - 7 * e, y + 9 * e, 14 * e, e)
    -- piernas
    color(M); lg.rectangle("fill", x - 7 * e, y + 11 * e, 5 * e, 4 * e); lg.rectangle("fill", x + 2 * e, y + 11 * e, 5 * e, 4 * e)
    -- cabeza
    color(M); lg.rectangle("fill", x - 6 * e, y - 13 * e, 12 * e, 9 * e)
    color(M2); lg.rectangle("fill", x - 6 * e, y - 13 * e, 12 * e, e); lg.rectangle("fill", x - 7 * e, y - 11 * e, e, 5 * e); lg.rectangle("fill", x + 6 * e, y - 11 * e, e, 5 * e)
    -- ojos rojos que brillan
    color(C.negro); lg.rectangle("fill", x - 5 * e, y - 11 * e, 10 * e, 3 * e)   -- (3.0) visor oscuro
    color(C.rojo, 0.35 * brillo); lg.circle("fill", x - 3 * e, y - 9 * e, 3 * e); lg.circle("fill", x + 3 * e, y - 9 * e, 3 * e)
    color(C.rojo); lg.rectangle("fill", x - 4 * e, y - 10 * e, 2 * e, 2 * e); lg.rectangle("fill", x + 2 * e, y - 10 * e, 2 * e, 2 * e)
    color(C.blanco, brillo); lg.rectangle("fill", x - 4 * e, y - 10 * e, e, e); lg.rectangle("fill", x + 2 * e, y - 10 * e, e, e)
    -- boca de rejilla
    color(C.negro); lg.rectangle("fill", x - 3 * e, y - 6 * e, 6 * e, e)
    -- corona dorada de picos
    color(C.amarillo); lg.rectangle("fill", x - 7 * e, y - 16 * e, 14 * e, 3 * e)
    for k = 0, 4 do lg.polygon("fill", x + (-7 + k * 3) * e, y - 16 * e, x + (-5.5 + k * 3) * e, y - 21 * e, x + (-4 + k * 3) * e, y - 16 * e) end
    color(C.rojo); lg.rectangle("fill", x - e, y - 15 * e, 2 * e, e)
    color(C.cian); lg.rectangle("fill", x - 5 * e, y - 15 * e, e, e); lg.rectangle("fill", x + 4 * e, y - 15 * e, e, e)
end

-- ---------------------------------------------------------------- ESTRELLAS FUGACES (premios)
function Taller.V3.actEstrellas(dt)
    local V = Taller.V3
    for i = #V.est, 1, -1 do
        local s = V.est[i]
        s.t = s.t - dt
        local cAb, rAb = floor((s.x + 2) / T) + 1, floor((s.y + 5) / T) + 1
        if s.vy >= 0 and solido(cAb, rAb) then s.vy = 0; s.y = (rAb - 1) * T - 5
        else s.vy = min(80, s.vy + 160 * dt); s.y = s.y + s.vy * dt end
        if abs(V.dxW(j.x + 3, s.x + 2)) < 6 and abs(j.y + 3.5 - (s.y + 2)) < 7 then
            local v = floor(150 * multSector() * (1 + ((save.galaxia or 1) - 1) * 0.5))
            save.dinero = save.dinero + v; save.total = save.total + v
            flotar("ESTRELLA +$" .. v, s.x - 16, s.y - 8, C.amarillo)
            chispazo(s.x + 2, s.y + 2, 10, V.DORADO)
            sonar(SFX.moneda)
            quitar(V.est, i)
        elseif s.t <= 0 or s.y > mina.prof * T then quitar(V.est, i) end
    end
end

-- ---------------------------------------------------------------- FIEBRE DE ORO
function Taller.V3.empezarFiebre()
    local V = Taller.V3
    V.fiebreT = 20
    V.fiebreCuenta = 0
    for i = 1, #MIN do V.cg[i] = save.carga[i] or 0 end
    avisar("FIEBRE DE ORO! 20 SEGUNDOS: CADA MINERAL QUE SAQUES TE DA DINERO EXTRA!", C.amarillo, 3.5)
    sonar(SFX.gema)
    medalla("fiebre")
end
function Taller.V3.actFiebre(dt)
    local V = Taller.V3
    if V.fiebreT > 0 then
        V.fiebreT = V.fiebreT - dt
        for i = 1, #MIN do
            local n = save.carga[i] or 0
            local antes = V.cg[i] or 0
            if n > antes then
                local v = floor(precioMineral(i) * 0.5) * (n - antes)
                save.dinero = save.dinero + v; save.total = save.total + v
                flotar("ORO +$" .. v, j.x - 10, j.y - 20, C.amarillo)
                chispazo(j.x + 3, j.y + 3, 6, V.DORADO)
            end
            V.cg[i] = n
        end
        if V.fiebreT <= 0 then avisar("SE ACABO LA FIEBRE DE ORO", C.amarillo, 1.5) end
    else
        V.fiebreCuenta = V.fiebreCuenta + dt
        if V.fiebreCuenta > 140 and not V.DD and metros() >= 3 and rnd() < dt * 0.05 then V.empezarFiebre() end
    end
end

-- ---------------------------------------------------------------- GUSANO DE ROCA
function Taller.V3.nuevoGusano()
    local V = Taller.V3
    if #V.gus >= 2 or not mina then return end
    local an = COLS * T
    local lado = (rnd() < 0.5) and -1 or 1
    local x = (j.x + 3 + lado * rnd(60, 80)) % an
    local y = max((SUP + 2) * T, j.y + rnd(-30, 30))
    local g = {x = x, y = y, hp = 3, max = 3, t = 30, inv = 0, hu = 0, fase = 0, seg = {}}
    for k = 1, 4 do g.seg[k] = {x = x, y = y} end
    V.gus[#V.gus + 1] = g
    avisar("CUIDADO! UN GUSANO DE ROCA VIENE ATRAVESANDO LA PIEDRA. PEGALE CON TU ARMA: BOTON Y", C.naranja, 3)
    sonar(SFX.golpe)
end
function Taller.V3.ganarGusano(i)
    local V = Taller.V3
    local g = V.gus[i]
    local v = floor(90 * multSector())
    save.dinero = save.dinero + v; save.total = save.total + v
    flotar("+$" .. v, g.x - 6, g.y - 10, C.amarillo)
    chispazo(g.x, g.y, 16, V.POLVO)
    chispazo(g.x, g.y, 8, V.DORADO)
    sonar(SFX.explota)
    quitar(V.gus, i)
    medalla("gusano")
    if rnd() < 0.25 then save.llaves = min(9999, save.llaves + 1); avisar("EL GUSANO DE ROCA SOLTO UNA LLAVE!", C.amarillo, 2) end
end
function Taller.V3.danarGusano(i, n, x, y)
    local g = Taller.V3.gus[i]
    if not g or g.inv > 0 then return end
    g.hp = g.hp - n
    g.inv = 0.3
    g.hu = 0.8
    flotar("-" .. (floor(n * 10 + 0.5) / 10), g.x - 4, g.y - 10, C.naranja)
    chispazo(x, y, 6, Taller.V3.POLVO)
    if g.hp <= 0 then Taller.V3.ganarGusano(i) end
end
function Taller.V3.actGusanos(dt)
    local V = Taller.V3
    local an = COLS * T
    if not V.DD and #V.gus == 0 and metros() >= 25 and not G.boom then
        V.gusT = V.gusT - dt
        if V.gusT <= 0 then V.gusT = 50 + rnd() * 40; V.nuevoGusano() end
    end
    for i = #V.gus, 1, -1 do
        local g = V.gus[i]
        g.t = g.t - dt
        g.inv = max(0, g.inv - dt)
        g.fase = g.fase + dt * 8
        if g.congelado then
            g.congelado = g.congelado - dt
            if g.congelado <= 0 then g.congelado = nil end
        else
            local dx, dy = V.dxW(j.x + 3, g.x), (j.y + 3.5) - g.y
            local d = sqrt(dx * dx + dy * dy)
            local vel = 17
            if g.hu > 0 then g.hu = g.hu - dt; vel = -22 end   -- despues de morder (o de un golpe) se aleja un ratito
            if g.t <= 0 then vel = -30 end                        -- ya se va
            if d > 1 then g.x = (g.x + dx / d * vel * dt) % an; g.y = g.y + dy / d * vel * dt end
            g.y = max((SUP + 1) * T, min(mina.prof * T - 4, g.y))
        end
        -- el cuerpo sigue a la cabeza
        local px, py = g.x, g.y
        for k = 1, #g.seg do
            local s = g.seg[k]
            local ddx, ddy = V.dxW(px, s.x), py - s.y
            local dd = sqrt(ddx * ddx + ddy * ddy)
            if dd > 3.5 then s.x = (s.x + ddx * (dd - 3.5) / dd) % an; s.y = s.y + ddy * (dd - 3.5) / dd end
            px, py = s.x, s.y
        end
        if solido(floor(g.x / T) + 1, floor(g.y / T) + 1) and rnd() < dt * 8 then chispazo(g.x, g.y, 1, V.POLVO) end
        -- toca al robot
        if not G.rescate and g.t > 0 and abs(V.dxW(j.x + 3, g.x)) < 5 and abs(j.y + 3.5 - g.y) < 5 then
            if tienePoder("laser") then V.ganarGusano(i); g = nil
            elseif tienePoder("hielo") then
                if not g.congelado then g.congelado = 4; flotar("CONGELADO!", g.x - 16, g.y - 8, C.cian); sonar(SFX.golpe) end
            elseif not g.congelado then
                danar(min(30, 5 + floor(save.sector * 0.7)), "UN GUSANO DE ROCA TE MORDIO!")
                g.hu = 1.5
            end
        end
        if g and g.t < -3 then quitar(V.gus, i) end
    end
end

-- las armas del robot tambien le pegan al gusano
Taller.V3.pegarBase = Taller.AR.pegar
function Taller.AR.pegar(x, y, rx, ry, dmg)
    local alguien = Taller.V3.pegarBase(x, y, rx, ry, dmg)
    local V = Taller.V3
    for i = #V.gus, 1, -1 do
        local g = V.gus[i]
        if g and abs(V.dxW(x, g.x)) < rx + 3 and abs(y - g.y) < ry + 3 then
            V.danarGusano(i, dmg * Gig.GE.mult(save.armaMina), x, y)
            alguien = true
        end
    end
    local r = V.DD and V.DD.rey   -- (3.0) el REY DEL FIN
    if r and V.DD.fase == "rey" and abs(V.dxW(x, r.x)) < rx + V.REY.W / 2 and abs(y - r.y) < ry + V.REY.H / 2 then
        V.danarRey(dmg * Gig.GE.mult(save.armaMina), x, y)
        alguien = true
    end
    return alguien
end

-- ---------------------------------------------------------------- en la mina
Taller.V3.actBase = Mina.actualizar
function Mina.actualizar(dt)
    local V = Taller.V3
    local cavando = j and j.dig ~= nil
    local gemas = save.gemas
    V.actBase(dt)
    if not mina or not j then return end
    -- perk TESORERO: las gemas raras dan mas dinero
    local nt = Taller.P.activo("tesorero")
    if nt > 0 and save.gemas > gemas then
        local v = floor(200 * save.sector * 0.2 * nt) * (save.gemas - gemas)
        save.dinero = save.dinero + v; save.total = save.total + v
        flotar("TESORERO +$" .. v, j.x - 18, j.y - 16, C.rosa)
    end
    if G.boom and V.DD then V.DD = nil; V.vaciar(V.met); V.vaciar(V.bolas) end   -- el planeta corrupto va a explotar: eso manda
    if V.DD then V.actDD(dt)
    elseif G.estado == "mina" and not G.rescate then
        V.minaT = V.minaT + dt
        -- al terminar de cavar un cuadro, a veces el nucleo se vuelve inestable
        if cavando and not j.dig and V.minaT >= V.ESPERA and metros() >= 12 and V.libre() and rnd() < 0.03 then V.empezarDD() end
    end
    if G.estado ~= "mina" or G.rescate then return end
    V.actEstrellas(dt)
    V.actGusanos(dt)
    V.actFiebre(dt)
end
Taller.V3.entrarBase = Mina.entrar
function Mina.entrar(i)
    local V = Taller.V3
    V.DD, V.fin = nil, nil
    V.vaciar(V.met); V.vaciar(V.est); V.vaciar(V.gus); V.vaciar(V.bolas)
    V.fiebreT, V.gusT = 0, 40
    Taller.V3.entrarBase(i)
end

Taller.V3.updBase = love.update
function love.update(dt)
    Taller.V3.updBase(dt)
    local V = Taller.V3
    if V.fin and G.estado == "mina" then
        V.fin.t = V.fin.t - min(dt, 0.05)
        if V.fin.t <= 0 then V.fin = nil end
    end
    if V.DD and G.estado ~= "mina" and G.estado ~= "pausa" and G.estado ~= "naveMenu" then V.DD = nil; V.vaciar(V.met); V.vaciar(V.bolas) end
end

Taller.V3.loadBase = love.load
function love.load(...)
    Taller.V3.loadBase(...)
    -- la SIRENA del DOOMSDAY: sube y baja (se hace una sola vez)
    Taller.V3.sirena = generar(1.0, function(t)
        local fase = 560 * t - 160 / (6.283 * 1.5) * cos(6.283 * 1.5 * t)
        return (sin(6.283 * fase) >= 0) and 0.8 or -0.8
    end, 0.07)
end

-- ---------------------------------------------------------------- dibujos
function Taller.V3.dibMeteoro(x, y, e)
    local lg = love.graphics
    color(C.rojo, 0.35); lg.circle("fill", x - 2 * e, y - 5 * e, 2 * e)
    color(C.naranja, 0.6); lg.circle("fill", x - 1 * e, y - 3 * e, 2.5 * e)
    color(C.naranja); lg.circle("fill", x, y, 3.5 * e)
    color(C.amarillo); lg.circle("fill", x + 0.5 * e, y + 0.5 * e, 2 * e)
    color({0.35, 0.25, 0.22}); lg.rectangle("fill", x - e, y - e, 2 * e, 2 * e)
end
function Taller.V3.dibEstrella(x, y)   -- x, y = esquina de 5x5
    local lg = love.graphics
    local b = 0.6 + 0.4 * sin(tiempo * 8 + x)
    color(C.amarillo, 0.25 * b); lg.circle("fill", x + 2.5, y + 2.5, 5)
    color(C.amarillo); lg.rectangle("fill", x + 2, y, 1, 5); lg.rectangle("fill", x, y + 2, 5, 1); lg.rectangle("fill", x + 1, y + 1, 3, 3)
    color(C.blanco, b); lg.rectangle("fill", x + 2, y + 2, 1, 1)
end
function Taller.V3.dibGusanito(x, y)   -- el icono de la ventana de novedades
    local lg = love.graphics
    for k = 3, 0, -1 do
        color((k == 0) and {0.85, 0.55, 0.4} or {0.65, 0.4, 0.3}); lg.circle("fill", x - 4 + k * 2.6, y + sin(tiempo * 6 + k) * 1.2, (k == 0) and 2.6 or 2)
    end
    color(C.negro); lg.rectangle("fill", x - 5, y - 1, 1, 1)
end
function Taller.V3.iconoDoom(x, y)
    local p, g = save.pintura, save.gorro
    save.pintura, save.gorro = Taller.V3.idEstilo("doomsday"), Taller.V3.idEstilo("doomcasco")
    Taller.dibRobot("q", x - 3, y - 2, 1)
    Corr.dibGorro(x - 3, y - 2, 1)
    save.pintura, save.gorro = p, g
end

-- en el mundo de la mina (se llama en cada mitad de la costura; G.camXi ya es el de esa mitad)
function Taller.V3.dibMundo()
    local V = Taller.V3
    local D = V.DD
    if not D and #V.gus == 0 and #V.est == 0 and #V.met == 0 and #V.dsita == 0 then return end   -- (las bolas del rey solo hay con DOOMSDAY)
    local lg = love.graphics
    local cam = floor(G.camY + 0.5)
    local cx = G.camXi or 0
    lg.push()
    lg.translate(-cx, -cam)
    -- estrellas fugaces
    for _, s in ipairs(V.est) do
        if s.t > 3 or floor(tiempo * 8) % 2 == 0 then V.dibEstrella(floor(s.x), floor(s.y)) end
    end
    -- gusanos de roca (con borde oscuro para que se vean dentro de la piedra)
    for _, g in ipairs(V.gus) do
        local a = (g.t < 0) and max(0, 1 + g.t / 3) or 1
        local hielo = g.congelado ~= nil
        for k = #g.seg, 1, -1 do
            local s = g.seg[k]
            local r = 2.6 - k * 0.2
            color(ARTE.OSC, a); lg.circle("fill", s.x, s.y, r + 1)
            if hielo then color(C.cian, a) elseif k % 2 == 0 then color({0.62, 0.38, 0.3}, a) else color({0.72, 0.46, 0.36}, a) end
            lg.circle("fill", s.x, s.y + sin(g.fase + k) * 0.6, r)
        end
        local parp = g.inv > 0 and floor(tiempo * 20) % 2 == 0
        color(ARTE.OSC, a); lg.circle("fill", g.x, g.y, 4)
        color(parp and C.blanco or (hielo and C.cian or {0.88, 0.58, 0.44}), a); lg.circle("fill", g.x, g.y, 3.2)
        local mira = (V.dxW(j.x + 3, g.x) >= 0) and 1 or -1
        color(C.negro, a); lg.rectangle("fill", floor(g.x + mira * 1), floor(g.y - 2), 1, 1)
        color(C.rosa, a); lg.rectangle("fill", floor(g.x + mira * 2), floor(g.y), 1, 1)
        if g.hp < g.max then
            color(C.negro, 0.6 * a); lg.rectangle("fill", floor(g.x - 5), floor(g.y - 8), 10, 2)
            color(C.naranja, a); lg.rectangle("fill", floor(g.x - 5), floor(g.y - 8), floor(10 * max(0, g.hp) / g.max + 0.5), 2)
        end
    end
    -- (3.0) DOOMSITA: cristales rojos y morados que brillan
    for _, c in ipairs(V.dsita) do V.dibDoomsita(floor(c.x), floor(c.y)) end
    -- meteoritos y sus marcas (del DOOMSDAY o de la LLUVIA DE METEORITOS)
    do
        for _, m in ipairs(V.met) do
            if m.aviso > 0 then
                if floor(tiempo * 10) % 2 == 0 then
                    color(C.rojo, 0.9); lg.circle("line", m.x, m.ty, 5)
                    lg.rectangle("fill", m.x - 3, m.ty, 7, 1); lg.rectangle("fill", m.x, m.ty - 3, 1, 7)
                end
            else
                color(C.amarillo, 0.25); lg.rectangle("fill", m.x - 1, m.y - 24, 3, 22)
                V.dibMeteoro(m.x, m.y, 1)
            end
        end
    end
    if D then
        -- el REY DEL FIN y sus bolas de fuego
        if D.rey then
            local r = D.rey
            local parp = r.golpe > 0 and floor(tiempo * 20) % 2 == 0
            V.dibRey(floor(r.x), floor(r.y), 1, parp)
        end
        for _, b in ipairs(V.bolas) do
            color(C.rojo, 0.5); lg.circle("fill", b.x - b.vx * 0.05, b.y - b.vy * 0.05, 2)
            color(C.morado); lg.circle("fill", b.x, b.y, 2.5)
            color(C.rosa); lg.circle("fill", b.x, b.y, 1.2)
        end
        -- el MAGMA que sube
        local y = floor(D.magma)
        if y < cam + H then
            local x0 = floor(cx / 8) * 8
            color(C.rojo, 0.12); lg.rectangle("fill", cx, y - 14, W, 14)
            color(C.rojo, 0.12); lg.rectangle("fill", cx, y - 6, W, 6)
            color({0.7, 0.12, 0.03}, 0.92); lg.rectangle("fill", cx, y + 2, W, cam + H - y)
            for k = 0, 26 do
                local xx = x0 + k * 8
                local h = 2 + floor(sin(tiempo * 3 + xx * 0.15) * 1.5 + 0.5)
                color(C.naranja); lg.rectangle("fill", xx, y + 2 - h, 8, h + 3)
                color(C.amarillo, 0.8); lg.rectangle("fill", xx + 1, y + 2 - h, 5, 1)
                -- burbujas
                local b = (tiempo * 0.7 + k * 0.37) % 1
                if b < 0.5 and k % 3 == 0 then color(C.amarillo, 0.7 * (1 - b * 2)); lg.circle("fill", xx + 4, y + 10 + (1 - b) * 12, 1 + b * 2) end
            end
        end
    end
    lg.pop()
end

-- en la pantalla (encima de todo lo de la mina)
Taller.V3.hudBase = Dib.hudMina
function Dib.hudMina()
    Taller.V3.hudBase()
    if not mina then return end
    local V = Taller.V3
    local lg = love.graphics
    local D = V.DD
    if D then
        local rapido = D.t < 10
        color(C.rojo, 0.06 + 0.07 * (0.5 + 0.5 * sin(tiempo * (rapido and 12 or 6)))); lg.rectangle("fill", 0, 0, W, H)
        color(C.rojo, 0.5); lg.rectangle("line", 0.5, 0.5, W - 1, H - 1)
        local parp = floor(tiempo * 6) % 2 == 0
        if D.big > 0 then
            -- (3.0) EL REY DEL FIN aparece grande: "HA LLEGADO EL DOOMSDAY"
            local k = min(1, (3 - D.big) * 3)
            color(C.negro, 0.75 * k); lg.rectangle("fill", 0, 14, W, 150)
            V.dibRey(100, 86 + floor((1 - k) * 20), 2.6)
            textoCentro("HA LLEGADO EL DOOMSDAY", 130, 2, parp and C.rojo or C.amarillo)
            textoCentro("SOY EL REY DEL FIN!", 146, 1, C.cian)
            textoCentro("AGUANTA O ESCAPA A TU NAVE", 154, 1, C.blanco)
            V.barrasCine(k)   -- (3.0) escena de cine
        end
        if D.rey then
            local r = D.rey
            local w = 150
            color(C.negro, 0.75); lg.rectangle("fill", (W - w) / 2, H - 29, w, 19)
            color(C.cian); lg.rectangle("line", (W - w) / 2 + 0.5, H - 28.5, w - 1, 18)
            textoCentro("REY DEL FIN  " .. ((D.fase == "rey") and math.ceil(r.t) or ""), H - 26, 1, C.cian)
            color(C.oscuro); lg.rectangle("fill", (W - w) / 2 + 5, H - 18, w - 10, 4)
            color(C.rojo); lg.rectangle("fill", (W - w) / 2 + 5, H - 18, floor((w - 10) * max(0, r.hp) / r.max), 4)
        elseif D.big <= 0 then   -- (3.0) durante la escena de cine no se tapa
            local s = "!! DOOMSDAY !!  " .. math.ceil(D.t)
            local w = textoAncho(s) + 8
            color(C.negro, 0.75); lg.rectangle("fill", (W - w) / 2, H - 27, w, 17)
            color(C.rojo); lg.rectangle("line", (W - w) / 2 + 0.5, H - 26.5, w - 1, 16)
            textoCentro(s, H - 24, 1, (rapido and parp) and C.blanco or C.rojo)
            textoCentro("SOBREVIVE O ESCAPA", H - 17, 1, C.amarillo)
        end
    end
    if V.enDoom and not D then   -- (3.0) en el PLANETA DOOMSDAY el cielo se ve rojo
        color(C.rojo, 0.07); lg.rectangle("fill", 0, 0, W, H)
    end
    if V.lluvia > 0 and not D then
        local s = "LLUVIA DE METEORITOS! " .. math.ceil(V.lluvia)
        local w = textoAncho(s) + 6
        color(C.negro, 0.7); lg.rectangle("fill", (W - w) / 2, H - 25, w, 9)
        textoCentro(s, H - 23, 1, (floor(tiempo * 6) % 2 == 0) and C.naranja or C.amarillo)
    end
    if (V.enDoom or D or #V.dsita > 0) and not (D and D.big > 0) then   -- cuanta DOOMSITA tienes
        local s = "" .. (save.doomsita or 0)
        color(C.negro, 0.55); lg.rectangle("fill", 1, 11, textoAncho(s) + 11, 9)
        V.dibDoomsita(2, 12)
        texto(s, 9, 13, 1, C.rosa)
    end
    if V.fiebreT > 0 then
        local a = 0.5 + 0.5 * sin(tiempo * 8)
        color(C.amarillo, 0.35 * a); lg.rectangle("line", 1.5, 12.5, W - 3, H - 22)
        for k = 1, 6 do   -- chispitas doradas en las orillas
            local x = (k * 61 + floor(tiempo * 9) * 17) % W
            color(C.amarillo, a); lg.rectangle("fill", x, 13 + (k % 2) * (H - 24), 1, 1)
        end
        local s = "FIEBRE DE ORO " .. math.ceil(V.fiebreT)
        color(C.negro, 0.5); lg.rectangle("fill", W - textoAncho(s) - 4, H - 17, textoAncho(s) + 4, 8)
        texto(s, W - textoAncho(s) - 2, H - 15, 1, ARCOIRIS[floor(tiempo * 6) % 2 + 2])
    end
    local F = V.fin
    if F and G.estado == "mina" then
        local k = min(1, (6 - F.t) * 4)
        if F.t > 3 then V.barrasCine(min(1, (F.t - 3) * 2)) end   -- (3.0) escena de cine al terminar
        color(C.negro, 0.75 * k); lg.rectangle("fill", 8, 58, W - 16, F.nuevo and 70 or 60)
        color(C.amarillo, k); lg.rectangle("line", 8.5, 58.5, W - 17, (F.nuevo and 70 or 60) - 1)
        -- (3.0) si aguantaste o venciste al REY DEL FIN sale "DERROTASTE AL REY DEL FIN"
        textoArcoiris((F.modo == "escapo") and "SOBREVIVISTE AL DOOMSDAY!" or "DERROTASTE AL REY DEL FIN!", 63, 1, true)
        textoCentro((F.modo == "vencio") and "LO VENCISTE CON TU ARMA!" or ((F.modo == "aguanto") and "AGUANTASTE Y SE FUE! SOBREVIVISTE" or "ESCAPASTE A TIEMPO!"), 74, 1, C.blanco)
        textoCentro("+$" .. F.premio, 83, 2, C.amarillo)
        textoCentro("+" .. F.llaves .. " LLAVES" .. ((F.modo == "vencio") and "  +3 GEMAS" or ((F.modo == "aguanto") and "  +2 GEMAS" or "")) .. "   TOTAL: " .. (save.doomsday or 0), 97, 1, C.cian)
        textoCentro("+" .. (F.ds or 0) .. " DOOMSITA   TIENES " .. (save.doomsita or 0), 107, 1, C.rosa)   -- (3.0)
        if F.nuevo then textoCentro("PREMIO EXCLUSIVO: " .. F.nuevo .. "!", 117, 1, (floor(tiempo * 6) % 2 == 0) and C.rojo or C.naranja) end
    end
end

-- en el menu: cuantos DOOMSDAY sobreviviste
Taller.V3.tabJugarBase = Dib.tabJugar
function Dib.tabJugar(...)
    Taller.V3.tabJugarBase(...)
    local n = save.doomsday or 0
    -- textoCentro("DOOMSDAY SOBREVIVIDOS: " .. n, 50, 1, (n > 0) and C.rojo or C.gris)   (antes)
    -- textoCentro("DOOMSDAY: " .. n .. "    DOOMSITA: " .. (save.doomsita or 0), 50, 1, (n > 0) and C.rojo or C.gris)   (antes)
    textoCentro(Taller.V4.cat("ddMenu", "DOOMSDAY: ", n, Taller.V4.cat("dsMenu", "    DOOMSITA: ", save.doomsita or 0)), 50, 1, (n > 0) and C.rojo or C.gris)   -- (4.0)
end

-- PINTURA DOOMSDAY: grietas de magma que brillan sobre el robot
Taller.V3.CRACKS = {5, 2, 3, 5, 5, 5, 4, 7}
Taller.V3.robotBase = Taller.dibRobot
function Taller.dibRobot(pose, x, y, mira, sobre)
    Taller.V3.robotBase(pose, x, y, mira, sobre)
    local pin = Taller.E.estilo("pintura", sobre)
    if not (pin and pin.id == "doomsday") then return end
    local K = Taller.V3.CRACKS
    for q = 1, #K, 2 do
        local c, r = K[q], K[q + 1]
        color((floor(tiempo * 5 + q) % 3 == 0) and C.amarillo or C.naranja, 0.65 + 0.35 * sin(tiempo * 6 + q))
        love.graphics.rectangle("fill", (mira > 0) and (x - 2 + c) or (x + 7 - c), y - 3 + r, 1, 1)
    end
end

-- CASCO DOOMSDAY: casco negro con visera roja y una llamita
Taller.V3.G = {hx = 0, top = 0, f = 1}
function Taller.V3.gpx(dx, dy, w, h, c, a)
    local G2 = Taller.V3.G
    if G2.f < 0 then dx = 4 - dx - w end
    color(c, a); love.graphics.rectangle("fill", G2.hx + dx, G2.top + dy, w, h)
end
Taller.V3.CASCO = {0.16, 0.13, 0.16}
Taller.V3.gorroBase = Corr.dibGorro
function Corr.dibGorro(x, y, mira)
    local e = ESTILO[save.gorro or 0]
    if not (e and e.id == "doomcasco") then return Taller.V3.gorroBase(x, y, mira) end
    local G2, px = Taller.V3.G, Taller.V3.gpx
    G2.hx, G2.top, G2.f = x + 1, y - 2, (mira > 0) and 1 or -1
    local fl = floor(tiempo * 10) % 2
    px(-1, 0, 6, 1, Taller.V3.CASCO); px(0, -2, 4, 2, Taller.V3.CASCO)
    px(0, -1, 4, 1, C.rojo, 0.7 + 0.3 * sin(tiempo * 6)); px(3, -1, 2, 1, C.rojo)
    px(1, -4 - fl, 2, 2 + fl, C.naranja); px(1, -3, 1, 1, C.amarillo); px(2, -5 - fl, 1, 1, C.rojo, 0.8)
end

-- la tienda: los estilos DOOMSDAY no se venden, se ganan
Taller.V3.infoBase = S.info
function S.info(tab, i)
    if tab == "ESTILO" then
        local e = ESTILO[i]
        if e and e.doom and not save.estilos[i] then return min(save.doomsday or 0, e.doom) .. "/" .. e.doom, nil, e.txt, nil end
    end
    return Taller.V3.infoBase(tab, i)
end
Taller.V3.comprarBase = S.comprar
function S.comprar(tab, i)
    local t, k = tab or S.TABS[G.menu.tab], i or G.menu.tienda
    local e = (t == "ESTILO") and ESTILO[k]
    if e and e.doom and not save.estilos[k] then
        sonar(SFX.no)
        avisar("NO SE VENDE: SOBREVIVE " .. e.doom .. ((e.doom == 1) and " DOOMSDAY" or " DOOMSDAY") .. " PARA GANARLO", C.rojo, 2)
        return
    end
    return Taller.V3.comprarBase(tab, i)
end

-- =====================================================================
-- (3.0) ideas de Maximo para el DOOMSDAY, "como una pelicula":
--  * CHOQUE DE MUNDOS: en el mapa, a veces un planeta errante choca con otro y nace el PLANETA DOOMSDAY
--    (rojo y agrietado). Al llegar hay LLUVIA DE METEORITOS, temblores, y luego el DOOMSDAY con el REY DEL FIN.
--  * DOOMSITA: el mineral nuevo del evento. Cristal rojo y morado. Solo en el planeta DOOMSDAY,
--    en los meteoritos que caen ahi y en el REY DEL FIN.
--  * FABRICA DOOMSDAY (en la tienda, pestana ESTILO): TALADRO DOOMSDAY, TRAJE ANTILAVA y NAVE BLINDADA,
--    se fabrican con DOOMSITA.
-- =====================================================================
Taller.V3.dsita = {}
Taller.V3.lluvia = 0
Taller.V3.lluviaT = 0
Taller.V3.enDoom = false
Taller.V3.doomHecho = {}
Taller.V3.ddEspera = 0
Taller.V3.cine = nil
Taller.V3.cineP = {}
Taller.V3.cineSh = 0
Taller.V3.ROJO2 = {0.55, 0.08, 0.1}
Taller.V3.MORADO2 = {0.55, 0.2, 0.75}

ESTILO[#ESTILO + 1] = {tipo = "doomitem", id = "dtaladro", nombre = "TALADRO DOOMSDAY", dsita = 6, col = {1, 0.35, 0.2},
    txt = "EXCLUSIVO DEL EVENTO: CAVAS 30% MAS RAPIDO. FUNCIONA SOLO"}
ESTILO[#ESTILO + 1] = {tipo = "doomitem", id = "dtraje", nombre = "TRAJE ANTILAVA", dsita = 8, col = {1, 0.55, 0.1},
    txt = "EXCLUSIVO DEL EVENTO: EL MAGMA, LOS METEORITOS Y EL REY DEL FIN TE QUITAN LA MITAD"}
ESTILO[#ESTILO + 1] = {tipo = "doomitem", id = "dnave", nombre = "NAVE BLINDADA DOOMSDAY", dsita = 10, col = {0.95, 0.3, 0.5},
    txt = "EXCLUSIVO DEL EVENTO: TU NAVE TIENE 30% MAS VIDA EN LOS VIAJES"}
function Taller.V3.tiene(id) local k = Taller.V3.idEstilo(id); return k > 0 and save.estilos[k] == true end

-- (antes) function Taller.V3.red() return 1 - 0.15 * Taller.P.activo("antimagma") end
function Taller.V3.red()   -- (3.0) tambien cuenta el TRAJE ANTILAVA
    local r = 1 - 0.15 * Taller.P.activo("antimagma")
    if Taller.V3.tiene("dtraje") then r = r * 0.5 end
    return r
end
Taller.V3.rapidezBase = Taller.rapidez
function Taller.rapidez()
    local r = Taller.V3.rapidezBase()
    if Taller.V3.tiene("dtaladro") then r = r * 1.3 end
    return r
end
Taller.V3.viajeBase = V.empezar
function V.empezar(dest)
    Taller.V3.viajeBase(dest)
    if Taller.V3.tiene("dnave") and nave.max then nave.max = floor(nave.max * 1.3); nave.hp = nave.max end
end

-- ---------------------------------------------------------------- escenas de cine
function Taller.V3.barrasCine(k)   -- barras negras arriba y abajo (k de 0 a 1)
    local h = floor(20 * k)
    color(C.negro); love.graphics.rectangle("fill", 0, 0, W, h); love.graphics.rectangle("fill", 0, H - h, W, h)
end

-- ---------------------------------------------------------------- DOOMSITA
function Taller.V3.dibDoomsita(x, y)   -- x, y = esquina de un cristal de 5x7
    local lg = love.graphics
    local b = 0.55 + 0.45 * sin(tiempo * 5 + x * 0.7)
    color(C.rojo, 0.22 * b); lg.circle("fill", x + 2.5, y + 3.5, 5)
    color(Taller.V3.ROJO2); lg.polygon("fill", x + 2.5, y, x + 5, y + 3, x + 2.5, y + 7, x, y + 3)
    color(C.rojo); lg.polygon("fill", x + 2.5, y + 1, x + 4, y + 3, x + 2.5, y + 5, x + 1, y + 3)
    color(Taller.V3.MORADO2); lg.rectangle("fill", x + 2, y + 3, 2, 2)
    color(C.blanco, b); lg.rectangle("fill", x + 2, y + 1, 1, 1)
end
function Taller.V3.soltarDoomsita(x, y)
    local V = Taller.V3
    if #V.dsita < 30 then V.dsita[#V.dsita + 1] = {x = x, y = y, vy = -45} end
end
function Taller.V3.actDoomsita(dt)
    local V = Taller.V3
    for i = #V.dsita, 1, -1 do
        local c = V.dsita[i]
        local cc, rr = floor((c.x + 2) / T) + 1, floor((c.y + 3) / T) + 1
        if c.vy == 0 and solido(cc, rr) then
            -- sigue dentro de la roca: hay que cavar para sacarla
        else
            local rAb = floor((c.y + 7) / T) + 1
            if c.vy >= 0 and solido(cc, rAb) then c.vy = 0; c.y = (rAb - 1) * T - 7
            else c.vy = min(80, c.vy + 160 * dt); if c.vy == 0 then c.vy = 0.01 end; c.y = c.y + c.vy * dt end
            if abs(V.dxW(j.x + 3, c.x + 2)) < 6 and abs(j.y + 3.5 - (c.y + 3)) < 7 then
                local v = floor(400 * multSector())
                save.doomsita = (save.doomsita or 0) + 1
                save.dinero = save.dinero + v; save.total = save.total + v
                flotar("DOOMSITA! +$" .. v, c.x - 22, c.y - 8, C.rosa)
                chispazo(c.x + 2, c.y + 3, 10, V.FUEGO)
                sonar(SFX.gema)
                quitar(V.dsita, i)
            elseif c.y > mina.prof * T then quitar(V.dsita, i) end
        end
    end
end

-- ---------------------------------------------------------------- el PLANETA DOOMSDAY en la mina
function Taller.V3.clave(i) return ((save.galaxia or 1) * 1000 + save.sector) * 100 + i end
Taller.V3.entrarDoomBase = Mina.entrar
function Mina.entrar(i)
    local V = Taller.V3
    V.vaciar(V.dsita)
    V.lluvia, V.enDoom = 0, false
    Taller.V3.entrarDoomBase(i)
    local n = G.nodos and G.nodos[i]
    if not (n and n.doom and mina) then return end
    V.enDoom = true
    -- la DOOMSITA esta escondida en la roca
    local g = love.math.newRandomGenerator((n.semilla or 1) + 4242)
    local hasta = min(mina.prof - 2, SUP + 70)
    for k = 1, 16 do
        local r, c = g:random(SUP + 3, hasta), g:random(1, COLS)
        V.dsita[#V.dsita + 1] = {x = (c - 1) * T + 1, y = (r - 1) * T, vy = 0}
    end
    if not V.doomHecho[save.doomClave] then
        V.lluvia, V.lluviaT, V.ddEspera = 12, 0.6, 30
        G.temblor = max(G.temblor, 0.4)
        avisar("PLANETA DOOMSDAY! LLUVIA DE METEORITOS! CAVA PARA BUSCAR DOOMSITA", C.rojo, 4)
    else
        avisar("PLANETA DOOMSDAY: YA LO CALMASTE. AUN QUEDA DOOMSITA EN LA ROCA", C.naranja, 3)
    end
end
Taller.V3.actDoomBase = Mina.actualizar
function Mina.actualizar(dt)
    Taller.V3.actDoomBase(dt)
    local V = Taller.V3
    if not mina or not j or G.estado ~= "mina" or G.rescate then return end
    V.actMeteoros(dt)
    V.actDoomsita(dt)
    if V.lluvia > 0 then   -- LLUVIA DE METEORITOS al llegar
        V.lluvia = V.lluvia - dt
        V.lluviaT = V.lluviaT - dt
        if V.lluviaT <= 0 and #V.met < 6 then V.lluviaT = 1.3; V.nuevoMeteoro(); G.temblor = max(G.temblor, 0.12) end
    end
    if V.enDoom and not V.DD and not V.doomHecho[save.doomClave] and V.lluvia <= 0 then
        V.ddEspera = V.ddEspera - dt
        if (V.ddEspera <= 0 or metros() >= 10) and V.libre() then V.empezarDD() end
    end
end

-- ---------------------------------------------------------------- CHOQUE DE MUNDOS en el mapa
function Taller.V3.marcarDoom()
    local V = Taller.V3
    local c = save.doomClave or 0
    for i, n in ipairs(G.nodos or {}) do
        if n.doom then n.doom = nil; if n.nombreAntes then n.nombre = n.nombreAntes end end
        if c > 0 and V.clave(i) == c and n.tipo == "planeta" then
            n.doom = true; n.nombreAntes = n.nombre; n.nombre = "PLANETA DOOMSDAY"
        end
    end
end
Taller.V3.generarBase = Mapa.generar
function Mapa.generar(s)
    Taller.V3.generarBase(s)
    Taller.V3.marcarDoom()
end
function Taller.V3.empezarChoque()
    local V = Taller.V3
    local lista = {}
    for i, n in ipairs(G.nodos or {}) do
        if n.tipo == "planeta" and i ~= save.nodo and not n.cometa and not n.gigante and not n.doom then lista[#lista + 1] = i end
    end
    if #lista == 0 then return false end
    local i = lista[rnd(1, #lista)]
    V.cine = {t = 0, i = i, sx = W + 24, sy = -24, pegado = false}
    V.vaciar(V.cineP)
    sonar(SFX.jefe)
    return true
end
function Taller.V3.choqueYa()   -- el momento del choque
    local V, c = Taller.V3, Taller.V3.cine
    c.pegado = true
    save.doomClave = V.clave(c.i)
    V.marcarDoom()
    V.doomHecho[save.doomClave] = nil
    local n = G.nodos[c.i]
    for k = 1, 40 do
        local an = rnd() * 6.283
        local v = 15 + rnd() * 45
        V.cineP[k] = {x = n.x, y = n.y, vx = cos(an) * v, vy = sin(an) * v, t = 0.6 + rnd() * 0.9, c = (k % 3 == 0) and C.amarillo or ((k % 3 == 1) and C.naranja or C.rojo)}
    end
    V.cineSh = 0.7
    G.flash = 0.5
    sonar(SFX.boom)
    guardar()
end
Taller.V3.mapaEntrarBase = Mapa.entrar
function Mapa.entrar()
    Taller.V3.mapaEntrarBase()
    local V = Taller.V3
    local aqui = (save.galaxia or 1) * 1000 + save.sector
    if not V.cine and save.sector >= 2 and floor((save.doomClave or 0) / 100) ~= aqui and rnd() < 0.1 then V.empezarChoque() end
end
Taller.V3.aceptarBase = Mapa.aceptar
function Mapa.aceptar(...) if Taller.V3.cine then return end return Taller.V3.aceptarBase(...) end
Taller.V3.moverBase = Mapa.mover
function Mapa.mover(...) if Taller.V3.cine then return end return Taller.V3.moverBase(...) end

Taller.V3.updCineBase = love.update
function love.update(dt)
    Taller.V3.updCineBase(dt)
    local V = Taller.V3
    local c = V.cine
    if c then
        if G.estado ~= "mapa" then if not c.pegado then V.choqueYa() end; V.cine = nil
        else
            c.t = c.t + min(dt, 0.05)
            if c.t >= 2.6 and not c.pegado then V.choqueYa() end
            if c.t >= 6.5 then V.cine = nil end
        end
    end
    V.cineSh = max(0, V.cineSh - dt)
    for k = #V.cineP, 1, -1 do
        local p = V.cineP[k]
        p.t = p.t - dt
        p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
        if p.t <= 0 then quitar(V.cineP, k) end
    end
end

function Taller.V3.dibPlanetaDoom(x, y, r)
    local lg = love.graphics
    local b = 0.5 + 0.5 * sin(tiempo * 4)
    color(C.rojo, 0.15 + 0.1 * b); lg.circle("fill", x, y, r + 4)
    color(Taller.V3.ROJO2); lg.circle("fill", x, y, r)
    color(C.rojo); lg.circle("fill", x - 1, y - 1, r - 2)
    -- grietas de lava que brillan
    color(C.amarillo, 0.6 + 0.4 * b)
    lg.line(x - r + 2, y - 1, x - 2, y + 1, x + 1, y - 2, x + r - 2, y + 1)
    lg.line(x - 1, y - r + 2, x, y - 2)
    lg.line(x + 1, y + 2, x - 1, y + r - 2)
    color(C.naranja, 0.8); lg.rectangle("fill", x - 3, y + 3, 1, 1); lg.rectangle("fill", x + 3, y - 4, 1, 1)
end
Taller.V3.mapaDibBase = Dib.mapa
function Dib.mapa()
    local V = Taller.V3
    local lg = love.graphics
    local c = V.cine
    local n = c and G.nodos[c.i]
    local p = 0
    if c and not c.pegado then p = max(0, min(1, (c.t - 0.6) / 2)) end
    local ox = 0
    if n and not c.pegado then ox = floor(p * p * 5); n.x = n.x + ox end   -- el planeta tambien se acerca
    lg.push()
    if V.cineSh > 0 then lg.translate(rnd(-2, 2) * V.cineSh / 0.7, rnd(-2, 2) * V.cineSh / 0.7) end
    V.mapaDibBase()
    for _, m in ipairs(G.nodos or {}) do
        if m.doom then
            V.dibPlanetaDoom(m.x, m.y, m.radio or 8)
            local s = "DOOMSDAY"
            local y = m.y + (m.radio or 8) + 3
            if y > 148 then y = m.y - (m.radio or 8) - 9 end
            color(C.negro, 0.55); lg.rectangle("fill", m.x - 17, y - 1, 34, 7)
            texto(s, m.x - 16, y, 1, (floor(tiempo * 3) % 2 == 0) and C.rojo or C.amarillo)
        end
    end
    if c then
        if not c.pegado and n then
            -- el planeta errante viene con cola de fuego
            local q = p * p
            local x, y = c.sx + (n.x - c.sx) * q, c.sy + (n.y - c.sy) * q
            local dx, dy = c.sx - n.x, c.sy - n.y
            local d = max(1, sqrt(dx * dx + dy * dy))
            for k = 5, 1, -1 do
                color((k % 2 == 0) and C.naranja or C.rojo, 0.15 * (6 - k))
                lg.circle("fill", x + dx / d * k * 4, y + dy / d * k * 4, 6 - k * 0.6)
            end
            color(Taller.V3.MORADO2); lg.circle("fill", x, y, 6)
            color(V.METAL); lg.circle("fill", x - 1, y - 1, 4)
            color(C.rojo, 0.8); lg.rectangle("fill", x - 2, y, 4, 1)
        end
        for _, q in ipairs(V.cineP) do color(q.c, min(1, q.t * 2)); lg.rectangle("fill", floor(q.x), floor(q.y), 2, 2) end
        if c.pegado and c.t < 3.1 then color(C.blanco, (3.1 - c.t) * 1.6); lg.rectangle("fill", -4, -4, W + 8, H + 8) end
    end
    lg.pop()
    if n and not c.pegado then n.x = n.x - ox end
    if c then
        local k = min(1, c.t * 3, (6.5 - c.t) * 3)
        V.barrasCine(k)
        if c.t > 0.3 and c.t < 2.6 then
            textoCentro("CHOQUE DE MUNDOS!", H - 16, 2, (floor(tiempo * 6) % 2 == 0) and C.rojo or C.amarillo)
            textoCentro("UN PLANETA ERRANTE SE ACERCA...", 7, 1, C.blanco)
        elseif c.t >= 2.6 then
            textoCentro("NACIO EL PLANETA DOOMSDAY!", 7, 1, (floor(tiempo * 6) % 2 == 0) and C.rojo or C.amarillo)
            textoCentro("MUY PELIGROSO, PERO AHI ESTA LA DOOMSITA", H - 13, 1, C.rosa)
        end
    end
end

-- ---------------------------------------------------------------- la FABRICA DOOMSDAY en la tienda (pestana ESTILO)
Taller.V3.infoDoomBase = S.info
function S.info(tab, i)
    local e = (tab == "ESTILO") and ESTILO[i]
    if e and e.tipo == "doomitem" then
        local n = save.doomsita or 0
        if save.estilos[i] then return "TUYO", nil, e.txt, nil end
        return e.dsita .. " DOOMSITA", nil, e.txt .. ". TIENES " .. n .. " DOOMSITA", (n >= e.dsita) and "FABRICAR" or nil
    end
    return Taller.V3.infoDoomBase(tab, i)
end
Taller.V3.comprarDoomBase = S.comprar
function S.comprar(tab, i)
    local t, k = tab or S.TABS[G.menu.tab], i or G.menu.tienda
    local e = (t == "ESTILO") and ESTILO[k]
    if e and e.tipo == "doomitem" then
        if save.estilos[k] then sonar(SFX.no); avisar("YA LO TIENES: FUNCIONA SOLO", C.gris, 1.5); return end
        if (save.doomsita or 0) < e.dsita then
            sonar(SFX.no)
            avisar("TE FALTA DOOMSITA. SALE EN EL PLANETA DOOMSDAY, SUS METEORITOS Y EL REY DEL FIN", C.rojo, 2.5)
            return
        end
        save.doomsita = save.doomsita - e.dsita
        save.estilos[k] = true
        avisar("FABRICASTE: " .. e.nombre .. "!", C.rosa, 2)
        sonar(SFX.compra)
        guardar()
        return
    end
    return Taller.V3.comprarDoomBase(tab, i)
end
Taller.V3.probadorBase = Taller.probador
function Taller.probador(i)
    local e = ESTILO[i]
    if not (e and e.tipo == "doomitem") then return Taller.V3.probadorBase(i) end
    local lg = love.graphics
    local px, py = 158, 149
    color(C.negro, 0.5); lg.rectangle("fill", px, py, 38, 34)
    color(C.rojo); lg.rectangle("line", px + 0.5, py + 0.5, 37, 33)
    lg.push(); lg.translate(px + 13, py + 6); lg.scale(2, 2)
    Taller.V3.dibDoomsita(0, 0)
    lg.pop()
    texto("" .. e.dsita, px + 3, py + 25, 1, C.rosa)
end

-- ---------------------------------------------------------------- (3.0) OPTIMIZACIONES (se ve y se juega igual)
-- EQUIPO: la lista de cada cuadrito se armaba 11 veces en cada cuadro (tablas y funciones nuevas).
-- Ahora se guarda y se vuelve a armar al apretar un boton o cada segundo.
Taller.V3.itemsBase = Taller.EQ.items
function Taller.EQ.items(slot)
    local c = Taller.V3.eqC
    if c.sucio or not c.t or tiempo - c.t >= 1 or tiempo < c.t then
        for k in pairs(c) do c[k] = nil end
        c.t = tiempo
    end
    local L = c[slot]
    if not L then L = Taller.V3.itemsBase(slot); c[slot] = L end
    return L
end
Taller.V3.accionBase = Lob.accion
function Lob.accion(a)
    Taller.V3.eqC.sucio = true
    local r = Taller.V3.accionBase(a)
    Taller.V3.eqC.sucio = true
    return r
end
-- COMETA: la hora del cometa se calculaba en cada cuadro con tablas de fecha; ahora una vez por segundo
Taller.V3.cometaBase = Mapa.estadoCometa
function Mapa.estadoCometa()
    local t = Mapa.ahora()
    local c = Taller.V3.cometaC
    if c.t ~= t or c.p ~= save.perk then c.t, c.p = t, save.perk; c[1], c[2], c[3], c[4] = Taller.V3.cometaBase() end
    return c[1], c[2], c[3], c[4]
end
-- CONTROLES: la lista de controles se pedia 2 veces por cuadro (una tabla nueva cada vez); ahora solo si cambia
Taller.V3.joyBase = love.joystick.getJoysticks
function love.joystick.getJoysticks()
    local V = Taller.V3
    local n = love.joystick.getJoystickCount()
    if n ~= V.joyN or not V.joyL then V.joyN = n; V.joyL = V.joyBase() end
    return V.joyL
end
-- (3.0) para las pruebas: Taller.V3.empezarDD(), Taller.V3.empezarRey(), Taller.V3.empezarFiebre() y Taller.V3.nuevoGusano()

-- MaximotOS: MENU RAPIDO (SELECT en la consola, F1 en la PC): seguir, guardar, cargar, brillo, volumen, salir, apagar
-- =====================================================================
-- (menu) MENU COMO EL DE EXCAVABOT (pedido de Maximo)
--  * PAUSA con paneles y flechas que se mueven.
--  * En la pestana JUGAR pasan cosas atras: tu nave sube por la orilla, un asteroide
--    gira del otro lado y a veces cruza una estrella fugaz.
--  * Las flechas de las pestanas, del modo y de los menus ya no parpadean: se mueven.
--  Todo vive en Taller.NV (el archivo ya tiene casi 200 variables locales). Nada se crea en cada cuadro.
-- =====================================================================
Taller.NV.PAUSA_L = {"P", "A", "U", "S", "A"}
Taller.NV.BOT_PAUSA = {{"A", "ELEGIR"}, {"START", "SEGUIR"}}
Taller.NV.ROCA = {0.45, 0.38, 0.34}
Taller.NV.ROCA_OSC = {0.28, 0.23, 0.21}

function Taller.NV.escenaMenu()
    local lg = love.graphics
    local t = tiempo
    -- estrella fugaz en la franja del logo (cada 7 segundos)
    local ft = t % 7
    if ft < 1.2 then
        local fx = -20 + ft * 190
        local fy = 20 + ft * 10
        for q = 0, 5 do color(C.blanco, 0.5 - q * 0.08); lg.rectangle("fill", fx - q * 4, fy - q * 0.2, 3, 1) end
        color(C.amarillo); lg.rectangle("fill", fx + 2, fy - 1, 2, 2)
    end
    -- tu nave sube por la orilla izquierda con su estela
    local ny = 176 - (t * 22) % 190
    for q = 1, 4 do color(C.naranja, 0.5 - q * 0.1); lg.rectangle("fill", 10 + (q % 2), ny + 6 + q * 3, 2, 2) end
    Dib.nave(11, ny, save.nave, 1, true)
    -- un asteroide que gira y baja despacio por la orilla derecha
    local ay = 38 + (t * 8) % 150   -- aparece abajo del V3.0 y se esconde atras de las pestanas
    local ax = 189 + sin(t * 0.7) * 2
    local a = t * 1.3
    local al = min(1, (ay - 38) / 10)
    color(Taller.NV.ROCA, al)
    lg.polygon("fill", ax + cos(a) * 6, ay + sin(a) * 6, ax + cos(a + 1.2) * 5, ay + sin(a + 1.2) * 5,
        ax + cos(a + 2.3) * 6, ay + sin(a + 2.3) * 6, ax + cos(a + 3.4) * 4, ay + sin(a + 3.4) * 4,
        ax + cos(a + 4.4) * 6, ay + sin(a + 4.4) * 6, ax + cos(a + 5.4) * 5, ay + sin(a + 5.4) * 5)
    color(Taller.NV.ROCA_OSC, al)
    lg.rectangle("fill", floor(ax + cos(a + 0.6) * 2) - 1, floor(ay + sin(a + 0.6) * 2) - 1, 2, 2)
    lg.rectangle("fill", floor(ax + cos(a + 3) * 3), floor(ay + sin(a + 3) * 3), 1, 1)
    -- polvito brillante del asteroide (tope de 3)
    for q = 1, 3 do color(C.cian, (0.6 - q * 0.15) * al); lg.rectangle("fill", floor(ax + sin(t * 2 + q) * 3), floor(ay - 6 - q * 4), 1, 1) end
end

Taller.NV.tabJugarBase = Dib.tabJugar
function Dib.tabJugar(...)
    Taller.NV.escenaMenu()   -- (menu) atras de todo lo de la pestana
    return Taller.NV.tabJugarBase(...)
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
-- ---- lo de este juego (Minero Galactico) ----
DMus.TONO, DMus.PULSO = -4, 0.3
DMus.BPM_DOOM, DMus.BPM_JEFE = 146, 170
DMus.ORDEN_DOOM, DMus.ORDEN_JEFE = {3, 4, 1, 2}, {1, 3, 2, 4}
DMus.CAMBIOS_DOOM, DMus.CAMBIOS_JEFE = {}, {}
-- el Doomsday vive en Taller.V3.DD; el REY DEL FIN pelea en la fase "rey"
-- y "sale" (el rey se va, vencido o cansado) solo llega despues del rey
function DMus.quiere()
    local d = Taller and Taller.V3 and Taller.V3.DD
    if not d then return nil end
    if d.fase == "rey" or d.fase == "sale" then return DMus.jefe end
    return DMus.doom
end
-- la musica de siempre es musicaActual (en el Doomsday el juego pone "persecucion"; esa tambien se baja)
function DMus.normal() return musicaActual end
-- AJUSTES: MUSICA SI / NO (el SONIDO apaga todo el audio solo)
function DMus.ajuste() return (save and save.musica) and 1 or 0 end
function DMus.pausado()
    if G.estado == "pausa" then return "pausa" end
    if G.estado ~= "mina" then return "menu" end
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


-- ===== (galaxia doom) INICIO =====
-- =====================================================================
-- (galaxia doom) ACTUALIZACION 3.1: LA GALAXIA DOOMSDAY (pedido de Maximo: "crea el mundo doomsday en minero galactico",
-- eligio "Galaxia entera")
--  * PORTAL DOOMSDAY en el mapa (rojo y morado). Se abre UNA vez pagando 15 DOOMSITA. Si no tienes, te dice
--    donde conseguirla. Entras con una escena de cine y un letrero grande: GALAXIA DOOMSDAY.
--  * Un mundo aparte: cielo rojo oscuro con estrellas que caen, 4 SECTORES DOOMSDAY (cada uno mas dificil),
--    4 PLANETAS NUEVOS (CENIZA, MAGMA NEGRO, CRISTAL ROJO y CORONA DEL FIN) con su color, su roca y su peligro,
--    4 MINERALES NUEVOS que valen mucho (ASCUA, OBSIDIANA, CARMESITA y REALITA), ESBIRROS DEL REY en la mina
--    y en los viajes, METEOROS, GOTAS DE MAGMA y CENTINELAS CORONADOS.
--  * El ultimo planeta es el CASTILLO DEL REY DEL FIN: BATALLA FINAL con 3 fases y ataques nuevos.
--    Al ganar: escena de victoria, premios exclusivos (PINTURA DEL FIN, CORONA DEL CONQUISTADOR, ESTELA DEL FIN)
--    y la medalla CONQUISTASTE LA GALAXIA DOOMSDAY. Despues se abre el NIVEL 2, 3... (mas dificil, mas premios).
--  * Siempre puedes VOLVER A CASA con el portal de salida, sin perder nada. Tu avance DOOMSDAY se guarda aparte
--    (gdDentro, gdSector...) y las partidas viejas cargan sin problema.
-- Todo vive en la tabla Taller.GD (el archivo ya tiene casi 200 variables locales).
-- =====================================================================
Taller.GD = {activo = false, otro = nil, guardando = false, cine = nil, rey = nil, reyPrev = nil, fin = nil, faseTxt = nil,
    PRECIO = 15, SECTORES = 4, esb = {}, geis = {}, esq = {}, balas = {}, ondas = {}, pop = {}, pt = 4, et = 18,
    -- lo de la partida que es distinto en cada galaxia (se intercambia al entrar y al salir)
    LISTA = {"sector", "nodo", "visitados", "nucleos", "minados", "corr", "destruidos", "corrPct", "corrSector",
        "puestos", "puestosDe", "cofresMina", "cofresMinaDe", "robots"},
    CIELO = {0.13, 0.015, 0.04}, NUBE1 = {0.55, 0.05, 0.12}, NUBE2 = {0.4, 0.08, 0.5}, ESTRCOL = {1, 0.75, 0.8},
    MORADO = {0.5, 0.15, 0.7}, MORADO_OSC = {0.16, 0.02, 0.16}, PIEDRA = {0.2, 0.17, 0.24}, PIEDRA2 = {0.3, 0.26, 0.34},
    ORO = {1, 0.8, 0.25}, ESTR = nil}

-- ---------------------------------------------------------------- 5 tipos de planeta nuevos (21 a 25, solo en la GALAXIA DOOMSDAY)
PLANETAS[#PLANETAS + 1] = {nombre = "CENIZA", base = 1, tierra = {0.34, 0.3, 0.31}, roca = {0.23, 0.2, 0.22}, hueco = {0.08, 0.04, 0.05},
    cielo = {0.38, 0.06, 0.08}, borde = {0.78, 0.72, 0.74}, grav = 1, fric = 1, lava = 0, cuevas = 20, bono = 30, rico = 0.11, fav = 21,
    enemigos = {"bicho", "dron"}, txt = "LLUEVEN CENIZA Y METEORITOS", gd = 1}
PLANETAS[#PLANETAS + 1] = {nombre = "MAGMA NEGRO", base = 4, tierra = {0.17, 0.08, 0.09}, roca = {0.12, 0.06, 0.08}, hueco = {0.13, 0.02, 0.02},
    cielo = {0.5, 0.05, 0.03}, borde = {1, 0.32, 0.1}, grav = 1, fric = 1, lava = 50, cuevas = 16, bono = 38, rico = 0.12, fav = 22,
    enemigos = {"lava", "bicho"}, txt = "GEISERES DE MAGMA", gd = 2}
PLANETAS[#PLANETAS + 1] = {nombre = "CRISTAL ROJO", base = 6, tierra = {0.55, 0.12, 0.2}, roca = {0.4, 0.08, 0.18}, hueco = {0.14, 0.02, 0.06},
    cielo = {0.4, 0.05, 0.2}, borde = {1, 0.38, 0.52}, grav = 0.85, fric = 1, lava = 0, cuevas = 26, bono = 45, rico = 0.13, fav = 23, gas = 0.07,
    enemigos = {"fantasma", "dron"}, txt = "CAEN ESQUIRLAS DE CRISTAL", gd = 3}
PLANETAS[#PLANETAS + 1] = {nombre = "CORONA DEL FIN", base = 2, tierra = {0.3, 0.18, 0.42}, roca = {0.2, 0.12, 0.3}, hueco = {0.05, 0.02, 0.08},
    cielo = {0.22, 0.02, 0.18}, borde = {1, 0.8, 0.3}, grav = 0.6, fric = 1, lava = 0, cuevas = 24, bono = 52, rico = 0.13, fav = 24, duro = 25,
    enemigos = {"fantasma", "dron"}, txt = "LOS ESBIRROS DEL REY VIGILAN", gd = 4}
PLANETAS[#PLANETAS + 1] = {nombre = "TRONO", base = 6, tierra = {0.26, 0.22, 0.3}, roca = {0.18, 0.16, 0.24}, hueco = {0.07, 0.03, 0.08},
    cielo = {0.3, 0.02, 0.1}, borde = {0.78, 0.25, 0.92}, grav = 1, fric = 1, lava = 0, cuevas = 10, bono = 55, rico = 0.1, fav = 24, duro = 20,
    enemigos = {"dron"}, txt = "EL TRONO DEL REY DEL FIN", gd = 5}

-- ---------------------------------------------------------------- 4 minerales nuevos (21 a 24): solo los pone Taller.GD en la mina
MIN[#MIN + 1] = {nombre = "ASCUA",     val = 3000, desde = 99999, peso = 1, nec = 3, col = {1, 0.38, 0.12}}
MIN[#MIN + 1] = {nombre = "OBSIDIANA", val = 4200, desde = 99999, peso = 1, nec = 4, col = {0.42, 0.22, 0.55}}
MIN[#MIN + 1] = {nombre = "CARMESITA", val = 6000, desde = 99999, peso = 1, nec = 5, col = {0.95, 0.1, 0.3}}
MIN[#MIN + 1] = {nombre = "REALITA",   val = 9000, desde = 99999, peso = 1, nec = 6, col = {1, 0.72, 0.95}}
for k, ch in ipairs({"K", "L", "M", "N"}) do
    MINCH[#MINCH + 1] = ch
    TIPOS[#TIPOS + 1] = ch
    CUADRO[ch] = {dureza = 2 + floor(k / 2), nec = MIN[20 + k].nec, mineral = 20 + k}
end
Taller.GD.MINS = {21, 22, 23, 24}
Taller.GD.HONDO = {2, 10, 22, 36}     -- desde que metros sale cada uno
Taller.GD.PESO = {4, 3, 2, 1.2}

-- ---------------------------------------------------------------- medalla y premios exclusivos (al final de sus listas)
MEDALLAS[#MEDALLAS + 1] = {id = "galaxiadoom", nombre = "CONQUISTASTE LA GALAXIA DOOMSDAY"}
ESTILO[#ESTILO + 1] = {tipo = "pintura", id = "gdfin", nombre = "PINTURA DEL FIN", gd = 1, col = {0.38, 0.1, 0.45},
    txt = "SE GANA CONQUISTANDO LA GALAXIA DOOMSDAY: MORADO REAL"}
ESTILO[#ESTILO + 1] = {tipo = "gorro", id = "gdcorona", nombre = "CORONA DEL CONQUISTADOR", gd = 1,
    txt = "SE GANA CONQUISTANDO LA GALAXIA DOOMSDAY: LA CORONA DEL REY"}
ESTILO[#ESTILO + 1] = {tipo = "estela", id = "gdestela", nombre = "ESTELA DEL FIN", gd = 2, col = {1, 0.15, 0.4},
    txt = "SE GANA CONQUISTANDO EL NIVEL 2 DE LA GALAXIA DOOMSDAY"}

-- ---------------------------------------------------------------- enemigos nuevos de los viajes (esbirros del REY DEL FIN)
V.HP.esbirro, V.HP.meteoro, V.HP.gotamagma, V.HP.centinela = 4, 5, 3, 9
V.RADIO.esbirro, V.RADIO.meteoro, V.RADIO.gotamagma, V.RADIO.centinela = 5, 6, 4, 7
NOMBRE_ENE.esbirro = "ESBIRROS DEL REY"
NOMBRE_ENE.meteoro = "METEOROS DEL FIN"
NOMBRE_ENE.gotamagma = "GOTAS DE MAGMA"
NOMBRE_ENE.centinela = "CENTINELAS CORONADOS"
Taller.GD.REG = {
    [21] = {"meteoro", "esbirro", "zumbador"},
    [22] = {"gotamagma", "llamarada", "meteoro"},
    [23] = {"esbirro", "medusa", "gotamagma"},
    [24] = {"centinela", "esbirro", "kamikaze"},
    [25] = {"centinela", "meteoro", "esbirro"},
    [0]  = {"esbirro", "meteoro", "gotamagma"},
}
Taller.GD.MOVER = {esbirro = true, meteoro = true, gotamagma = true, centinela = true}

-- ---------------------------------------------------------------- textos y botones (se hacen una sola vez)
Taller.GD.AVISO = {
    "PLANETA CENIZA: CUIDADO, LLUEVEN METEORITOS DEL FIN",
    "PLANETA MAGMA NEGRO: SI VES LA MARCA ROJA, MUEVETE! SALE UN GEISER",
    "PLANETA CRISTAL ROJO: CAEN ESQUIRLAS DEL TECHO Y HAY ROCAS CON GAS",
    "PLANETA CORONA DEL FIN: LOS ESBIRROS DEL REY TE BUSCAN. PEGALES CON Y",
}
Taller.GD.FASES = {"", "FASE 2: LLUVIA DEL FIN!", "FASE 3: LA FURIA DEL REY!"}
Taller.GD.BOT_ABRIR = {{"A", "PAGAR Y ABRIR"}, {"B", "MENU"}}
Taller.GD.BOT_ENTRAR = {{"A", "ENTRAR"}, {"B", "MENU"}}
Taller.GD.BOT_VER = {{"A", "VER"}, {"B", "MENU"}}
Taller.GD.BOT_CASA = {{"A", "VOLVER A CASA"}, {"B", "MENU"}}
Taller.GD.BOT_OTRA = {{"A", "JUGAR OTRA VEZ"}, {"B", "MENU"}}
Taller.GD.PLATAF = {{6, 3, 4}, {6, 19, 4}, {11, 11, 4}}   -- plataformas del salon del trono: fila, columna, largo

-- ---------------------------------------------------------------- datos de la partida
function Taller.GD.datos()
    local d = save.gd
    if type(d) ~= "table" then
        d = {dentro = false, abierto = false, sector = 1, nodo = 1, nivel = 1, ganado = 0, mejor = 0, vencido = false,
            vis = {}, nuc = {}, min = {}}
        save.gd = d
    end
    return d
end
-- se escribe dentro de guardar() (lo llama con su "poner")
function Taller.GD.poner(poner)
    local d = Taller.GD.datos()
    poner("gdDentro", d.dentro and true or false)
    poner("gdAbierto", d.abierto and true or false)
    poner("gdSector", d.sector)
    poner("gdNodo", d.nodo)
    poner("gdNivel", d.nivel)
    poner("gdGanado", d.ganado)
    poner("gdMejor", d.mejor)
    poner("gdVencido", d.vencido and true or false)
    poner("gdVis", bits(d.vis, 10))
    poner("gdNuc", bits(d.nuc, 10))
    poner("gdMin", bits(d.min, 10))
end
-- se lee al final de cargarGuardado(); si la partida es vieja todo empieza en su valor normal
function Taller.GD.leer(t)
    save.gd = nil
    local d = Taller.GD.datos()
    if type(t) ~= "table" then return end
    d.dentro = (t.gdDentro == true)
    d.abierto = (t.gdAbierto == true)
    d.sector = entero(t.gdSector, 1, Taller.GD.SECTORES, 1)
    d.nodo = entero(t.gdNodo, 1, 10, 1)
    d.nivel = entero(t.gdNivel, 1, 99, 1)
    d.ganado = entero(t.gdGanado, 0, 99999, 0)
    d.mejor = entero(t.gdMejor, 0, Taller.GD.SECTORES, 0)
    d.vencido = (t.gdVencido == true)
    d.vis = leerBits(t.gdVis, 10)
    d.nuc = leerBits(t.gdNuc, 10)
    d.min = leerBits(t.gdMin, 10)
end
-- intercambia lo de la galaxia normal con lo de la GALAXIA DOOMSDAY
function Taller.GD.cambiar()
    local GD = Taller.GD
    for _, k in ipairs(GD.LISTA) do save[k], GD.otro[k] = GD.otro[k], save[k] end
end
-- que tan dificil: el sector donde ibas + el sector DOOMSDAY + 2 por cada nivel
function Taller.GD.efectivo()
    local GD, d = Taller.GD, Taller.GD.datos()
    local base = (GD.otro and GD.otro.sector) or save.sector
    return min(999, base + d.sector + 2 * (d.nivel - 1))
end
function Taller.GD.ponerDoom()
    local d = Taller.GD.datos()
    save.visitados, save.nucleos, save.minados = d.vis, d.nuc, d.min
    save.nodo = d.nodo
    save.sector = Taller.GD.efectivo()
    save.corr, save.destruidos, save.corrPct = {}, {}, {}
    save.corrSector = save.sector
    save.puestos, save.puestosDe = {}, 0
    save.cofresMina, save.cofresMinaDe = ";", 0
    save.robots = ";"
end

-- ---------------------------------------------------------------- entrar, salir, sectores y niveles
function Taller.GD.entrar(silencio)
    local GD = Taller.GD
    local d = GD.datos()
    if GD.activo then return end
    GD.otro = {}
    for _, k in ipairs(GD.LISTA) do GD.otro[k] = save[k] end
    GD.activo = true
    d.dentro = true
    GD.ponerDoom()
    minas = {}
    mina = nil
    Mapa.generar(save.sector)
    Mapa.entrar()
    guardar()
    if not silencio then
        avisar("GALAXIA DOOMSDAY! SECTOR " .. d.sector .. " DE " .. GD.SECTORES .. ". LLEGA AL CASTILLO DEL REY DEL FIN", C.rojo, 4)
    end
end
function Taller.GD.salir()
    local GD = Taller.GD
    if not GD.activo then return end
    local d = GD.datos()
    d.nodo = save.nodo
    d.dentro = false
    for _, k in ipairs(GD.LISTA) do save[k] = GD.otro[k] end
    GD.otro = nil
    GD.activo = false
    GD.limpiarMina()
    minas = {}
    mina = nil
    Mapa.generar(save.sector)
    Mapa.entrar()
    for i, n in ipairs(G.nodos) do if n.tipo == "gdportal" then G.sel = i end end
    guardar()
    avisar("REGRESASTE A TU GALAXIA. NO PERDISTE NADA: TU AVANCE DOOMSDAY SE GUARDO", C.cian, 4)
end
function Taller.GD.siguiente()
    local GD = Taller.GD
    local d = GD.datos()
    d.sector = min(GD.SECTORES, d.sector + 1)
    d.mejor = max(d.mejor, d.sector)
    d.vis, d.nuc, d.min = {}, {}, {}
    d.nodo = 1
    GD.ponerDoom()
    Mapa.generar(save.sector)
    guardar()
    Mapa.entrar()
    sonar(SFX.tele)
    GD.empezarCine("sector")
    avisar((d.sector == GD.SECTORES) and "ULTIMO SECTOR! AHI ESTA EL CASTILLO DEL REY DEL FIN" or
        ("SECTOR DOOMSDAY " .. d.sector .. " DE " .. GD.SECTORES .. ": MAS PELIGRO Y MINERALES MAS CAROS"), C.rojo, 4)
end
function Taller.GD.otraVez()
    local GD = Taller.GD
    local d = GD.datos()
    d.nivel = min(99, d.nivel + 1)
    d.sector, d.vencido = 1, false
    d.vis, d.nuc, d.min = {}, {}, {}
    d.nodo = 1
    GD.reyPrev = nil
    GD.ponerDoom()
    Mapa.generar(save.sector)
    guardar()
    Mapa.entrar()
    sonar(SFX.jefe)
    avisar("NIVEL " .. d.nivel .. " DE LA GALAXIA DOOMSDAY: MAS DIFICIL Y CON MAS PREMIOS!", C.amarillo, 4)
end

-- ---------------------------------------------------------------- el mapa de la GALAXIA DOOMSDAY
function Taller.GD.armarMapa(sinMinas)
    local GD = Taller.GD
    local d = GD.datos()
    local k = d.sector
    local g = love.math.newRandomGenerator(save.semilla * 17 + k * 7919 + d.nivel * 104729)
    local nodos = {}
    nodos[1] = {tipo = "estacion", x = 20, y = g:random(36, 96), nombre = "ESTACION", i = 1}
    local tipos = ({{21, 22}, {21, 22, 23}, {22, 23, 24}, {23, 24}})[k] or {23, 24}
    local n = (k == 1 or k == 4) and 4 or 5
    for q = 1, n do
        local x = 48 + (q - 1) * (108 / (n - 1)) + g:random(-5, 5)
        local y
        for intento = 1, 30 do
            y = g:random(38, 140)
            local bien = true
            for _, o in ipairs(nodos) do if (o.x - x) ^ 2 + (o.y - y) ^ 2 < 26 * 26 then bien = false end end
            if bien then break end
        end
        local pt = (q <= #tipos) and tipos[q] or tipos[g:random(1, #tipos)]
        local riqueza = g:random(2, 3)
        local prof = min(260, floor((50 + riqueza * 6) * 1.25 ^ (k - 1) * (1 + 0.2 * (d.nivel - 1))))
        nodos[#nodos + 1] = {tipo = "planeta", pt = pt, x = x, y = y, nombre = SILABAS[g:random(1, #SILABAS)] .. "-" .. g:random(2, 9),
            i = #nodos + 1, semilla = g:random(1, 9999999), riqueza = riqueza, prof = prof, radio = g:random(6, 8), gd = true}
    end
    if k < GD.SECTORES then
        nodos[#nodos + 1] = {tipo = "portal", x = 182, y = g:random(50, 120), nombre = (k == 3) and "PORTAL ROJO CON JEFE" or "PORTAL ROJO",
            jefe = (k == 3), i = #nodos + 1, gd = true}
    else
        nodos[#nodos + 1] = {tipo = "planeta", pt = 25, x = 176, y = g:random(50, 104), nombre = "CASTILLO DEL REY", i = #nodos + 1,
            semilla = g:random(1, 9999999), riqueza = 3, prof = 50, radio = 10, gd = true, castillo = true}
        if d.vencido then
            nodos[#nodos + 1] = {tipo = "gdportal", otraVez = true, x = 182, y = 146, nombre = "PORTAL NIVEL " .. (d.nivel + 1), i = #nodos + 1, radio = 8}
        end
    end
    nodos[#nodos + 1] = {tipo = "gdportal", salida = true, x = 14, y = 146, nombre = "VOLVER A CASA", i = #nodos + 1, radio = 8}
    G.nodos = nodos
    if not sinMinas then minas = {} end
    if save.nodo > #nodos or nodos[save.nodo].tipo == "gdportal" then save.nodo = 1 end
    G.sel = save.nodo
end

-- el PORTAL DOOMSDAY en el mapa normal: siempre va al final de la lista (despues del cometa)
function Taller.GD.ponerPortal()
    local GD = Taller.GD
    local cands = {{100, 147}, {62, 147}, {138, 147}, {100, 30}, {62, 30}, {138, 30}, {22, 147}, {22, 30}, {178, 147}, {178, 30}}
    local mejor, mejorD = cands[1], -1
    for _, c in ipairs(cands) do
        local dd = 1e9
        for _, o in ipairs(G.nodos) do dd = min(dd, (o.x - c[1]) ^ 2 + (o.y - c[2]) ^ 2) end
        if dd >= 26 * 26 then mejor = c; break end
        if dd > mejorD then mejor, mejorD = c, dd end
    end
    G.nodos[#G.nodos + 1] = {tipo = "gdportal", x = mejor[1], y = mejor[2], nombre = "PORTAL DOOMSDAY", i = #G.nodos + 1, radio = 8}
end
-- saca los portales del final de la lista (para que el mapa de siempre no los dibuje como planetas)
function Taller.GD.sacarPortales()
    local GD, P = Taller.GD, Taller.GD.pop
    local nodos = G.nodos
    local n = 0
    while nodos and #nodos > 0 and nodos[#nodos].tipo == "gdportal" do
        n = n + 1; P[n] = nodos[#nodos]; nodos[#nodos] = nil
    end
    return n
end
function Taller.GD.regresarPortales(n)
    local P = Taller.GD.pop
    for q = n, 1, -1 do G.nodos[#G.nodos + 1] = P[q]; P[q].i = #G.nodos; P[q] = nil end
end

Taller.GD.generarBase = Mapa.generar
function Mapa.generar(s)
    local GD = Taller.GD
    if GD.activo then return GD.armarMapa() end
    GD.generarBase(s)
    GD.ponerPortal()
end
Taller.GD.cometaBase = Mapa.revisarCometa
function Mapa.revisarCometa(silencio)
    local GD = Taller.GD
    if GD.activo then return end   -- en la GALAXIA DOOMSDAY no pasa el cometa
    local sel = G.sel
    local n = GD.sacarPortales()
    local antes = G.nodos and #G.nodos or 0
    GD.cometaBase(silencio)
    GD.regresarPortales(n)
    if sel and sel > antes then G.sel = sel + ((G.nodos and #G.nodos or 0) - n - antes) end   -- seguia elegido el portal
end
Taller.GD.sigBase = Mapa.siguienteSector
function Mapa.siguienteSector()
    if Taller.GD.activo then return Taller.GD.siguiente() end
    return Taller.GD.sigBase()
end
Taller.GD.corrBase = Corr.nivel
function Corr.nivel(i)
    if Taller.GD.activo then return 0 end   -- en la GALAXIA DOOMSDAY no hay corrupcion
    return Taller.GD.corrBase(i)
end
Taller.GD.choqueBase = Taller.V3.empezarChoque
function Taller.V3.empezarChoque(...)
    if Taller.GD.activo then return false end   -- ahi no hay CHOQUE DE MUNDOS
    return Taller.GD.choqueBase(...)
end
Taller.GD.ddBase = Taller.V3.empezarDD
function Taller.V3.empezarDD(...)
    if Taller.GD.activo and mina and mina.nodo and mina.nodo.castillo then return false end   -- en el castillo manda el REY
    return Taller.GD.ddBase(...)
end
Taller.GD.impactoBase = Taller.V3.impacto
function Taller.V3.impacto(m)
    Taller.GD.impactoBase(m)
    if Taller.GD.activo and mina and not Taller.V3.enDoom and rnd() < 0.15 then Taller.V3.soltarDoomsita(m.x - 2, m.ty - 6) end
end

-- ---------------------------------------------------------------- usar el portal (boton A)
function Taller.GD.usarPortal(n)
    local GD = Taller.GD
    local d = GD.datos()
    if n.salida then GD.empezarCine("salir", n); return end
    if n.otraVez then GD.empezarCine("nivel", n); return end
    if not d.abierto then
        local tiene = save.doomsita or 0
        if tiene < GD.PRECIO then
            sonar(SFX.no)
            avisar("TE FALTAN " .. (GD.PRECIO - tiene) .. " DOOMSITA. SALE EN EL PLANETA DOOMSDAY DEL CHOQUE DE MUNDOS, EN SUS METEORITOS, " ..
                "AL VENCER AL REY DEL FIN Y AL SOBREVIVIR UN DOOMSDAY", C.rosa, 6)
            return
        end
        save.doomsita = tiene - GD.PRECIO
        d.abierto = true
        guardar()
        avisar("PAGASTE " .. GD.PRECIO .. " DOOMSITA: EL PORTAL DOOMSDAY QUEDO ABIERTO PARA SIEMPRE!", C.rosa, 3)
    end
    GD.empezarCine("entrar", n)
end
function Taller.GD.empezarCine(modo, n)
    local cambio = (modo == "entrar") and 1.8 or 1.2
    Taller.GD.cine = {t = 0, modo = modo, x = n and n.x or 100, y = n and n.y or 100, hecho = (modo == "sector"),
        cambio = cambio, fin = (modo == "sector") and 2.6 or (cambio + 2.4)}
    sonar((modo == "salir") and SFX.tele or SFX.jefe)
end

Taller.GD.aceptarBase = Mapa.aceptar
function Mapa.aceptar(...)
    local GD = Taller.GD
    if GD.cine or Taller.V3.cine then return end
    local n = G.nodos and G.nodos[G.sel]
    if n and n.tipo == "gdportal" then GD.usarPortal(n); return end
    return GD.aceptarBase(...)
end
Taller.GD.moverBase = Mapa.mover
function Mapa.mover(...)
    if Taller.GD.cine then return end
    return Taller.GD.moverBase(...)
end
Taller.GD.mapaEntrarBase = Mapa.entrar
function Mapa.entrar(...)
    Taller.GD.limpiarMina()   -- al salir de la mina se van los esbirros (si el REY no fue vencido, espera en su fase)
    return Taller.GD.mapaEntrarBase(...)
end
Taller.GD.lobEntrarBase = Lob.entrar
function Lob.entrar(...)
    if Taller.GD.cine and G.estado == "mapa" then return end   -- no se sale a la mitad de la escena
    return Taller.GD.lobEntrarBase(...)
end
Taller.GD.jugarBase = Lob.jugar
function Lob.jugar(...)
    local GD = Taller.GD
    local d = GD.datos()
    if not d.dentro then
        if GD.activo then GD.salir() end
        return GD.jugarBase(...)
    end
    save.modo = G.lob.modo
    sonar(SFX.despegue)
    if GD.activo then Mapa.generar(save.sector); Mapa.entrar() else GD.entrar(true) end
    avisar("SIGUES EN LA GALAXIA DOOMSDAY: SECTOR " .. d.sector .. " DE " .. GD.SECTORES ..
        ((d.nivel > 1) and ("  NIVEL " .. d.nivel) or "") .. ". EL PORTAL VOLVER A CASA ESTA ABAJO", C.rojo, 4)
end
Taller.GD.nuevaBase = Lob.nuevaPartida
function Lob.nuevaPartida(...)
    local GD = Taller.GD
    GD.activo, GD.otro, GD.cine = false, nil, nil
    GD.limpiarMina()
    return GD.nuevaBase(...)
end

-- ---------------------------------------------------------------- los viajes
Taller.GD.listaBase = V.listaEnemigos
function V.listaEnemigos(dest)
    local GD = Taller.GD
    if not GD.activo then return GD.listaBase(dest) end
    local d = GD.datos()
    local n = G.nodos[dest]
    local R = GD.REG[(n and n.pt) or 0] or GD.REG[0]
    local lista = {}
    for _, t in ipairs(R) do lista[#lista + 1] = t end
    lista[#lista + 1] = R[1]
    lista[#lista + 1] = "esbirro"
    if d.sector >= 2 then lista[#lista + 1] = "centinela" end
    if d.sector >= 3 then lista[#lista + 1] = "kamikaze"; lista[#lista + 1] = "tirador" end
    if d.nivel >= 2 then lista[#lista + 1] = "meteoro" end
    return lista
end
Taller.GD.viajeActBase = V.actualizar
function V.actualizar(dt)
    Taller.GD.viajeActBase(dt)
    local GD = Taller.GD
    if not GD.activo or G.estado ~= "viaje" or not viaje or viaje.perdio then return end
    local vb = velBala()
    for _, e in ipairs(enemigos) do
        local tp = e.tipo
        if GD.MOVER[tp] then
            if not e.gd then
                e.gd = true
                if tp == "meteoro" then e.vx, e.vy = (rnd() - 0.5) * 50, 75 + rnd() * 25 end
                e.ang = rnd() * 6.283
            end
            if tp == "esbirro" then
                if e.t < 8 then
                    e.y = e.y + (e.ystop - e.y) * min(1, dt * 1.4)
                    e.x = e.x0 + sin(e.t * 1.8) * 22
                    e.disparo = e.disparo - dt
                    if e.disparo <= 0 then e.disparo = 2.2; apuntar(e.x, e.y + 4, vb * 0.9, -0.15); apuntar(e.x, e.y + 4, vb * 0.9, 0.15) end
                else e.y = e.y + 50 * dt end
            elseif tp == "meteoro" then
                e.x = e.x + e.vx * dt; e.y = e.y + e.vy * dt
            elseif tp == "gotamagma" then
                e.y = e.y + 30 * dt
                e.x = e.x0 + sin(e.t * 2) * 8
                if e.y > e.ystop + 50 and e.y < H then   -- revienta en 6 gotitas
                    for q = 1, 6 do local a = q / 6 * 6.283 + e.ang; balaEnemiga(e.x, e.y, cos(a) * vb * 0.6, sin(a) * vb * 0.6) end
                    chispazo(e.x, e.y, 8, Taller.V3.FUEGO)
                    e.y = H + 100   -- el juego lo quita solo
                end
            elseif tp == "centinela" then
                e.ang = e.ang + dt * 3
                if e.t < 10 then
                    e.y = e.y + (e.ystop - e.y) * min(1, dt * 1.2)
                    if (e.t % 3) < 1.5 then
                        e.disparo = e.disparo - dt
                        if e.disparo <= 0 then
                            e.disparo = 0.24
                            balaEnemiga(e.x, e.y, cos(e.ang) * vb * 0.6, sin(e.ang) * vb * 0.6)
                            balaEnemiga(e.x, e.y, -cos(e.ang) * vb * 0.6, -sin(e.ang) * vb * 0.6)
                        end
                    end
                else e.y = e.y + 40 * dt end
            end
        end
    end
end

-- dibujos de los enemigos nuevos
function Taller.GD.dibEsbirro(x, y, e, blanco)   -- (x, y = centro; e = tamano)
    local lg = love.graphics
    local ala = (floor(tiempo * 12) % 2 == 0) and 1 or 0
    color(blanco and C.blanco or Taller.GD.MORADO, 0.9)
    lg.polygon("fill", x - 3 * e, y, x - 7 * e, y - (2 + ala) * e, x - 6 * e, y + 2 * e)
    lg.polygon("fill", x + 3 * e, y, x + 7 * e, y - (2 + ala) * e, x + 6 * e, y + 2 * e)
    color(blanco and C.blanco or Taller.V3.METAL); lg.circle("fill", x, y, 3.5 * e)
    color(Taller.V3.METAL2); lg.rectangle("fill", x - 3 * e, y + e, 6 * e, e)
    color(C.rojo, 0.4 + 0.3 * sin(tiempo * 8)); lg.circle("fill", x, y - 0.5 * e, 2 * e)
    color(C.rojo); lg.rectangle("fill", x - e, y - 1.5 * e, 2 * e, 2 * e)
    color(C.amarillo); lg.rectangle("fill", x - 3 * e, y - 4.5 * e, 6 * e, e)
    lg.rectangle("fill", x - 3 * e, y - 6 * e, e, 1.5 * e); lg.rectangle("fill", x - 0.5 * e, y - 6.5 * e, e, 2 * e); lg.rectangle("fill", x + 2 * e, y - 6 * e, e, 1.5 * e)
end
function Taller.GD.dibCentinela(x, y, ang, blanco)
    local lg = love.graphics
    color(C.rojo, 0.15 + 0.1 * sin(tiempo * 5)); lg.circle("fill", x, y, 10)
    color(blanco and C.blanco or Taller.GD.MORADO_OSC); lg.circle("fill", x, y, 6.5)
    color(blanco and C.blanco or Taller.GD.MORADO); lg.circle("line", x, y, 6.5)
    for q = 0, 3 do
        local a = ang + q * 1.5708
        color(C.amarillo); lg.polygon("fill", x + cos(a) * 6, y + sin(a) * 6, x + cos(a + 0.35) * 10, y + sin(a + 0.35) * 10, x + cos(a + 0.6) * 6, y + sin(a + 0.6) * 6)
    end
    color(C.rojo); lg.circle("fill", x, y, 2.5)
    color(C.blanco, 0.8); lg.rectangle("fill", x - 1, y - 1, 1, 1)
end
function Taller.GD.dibGota(x, y, blanco)
    local lg = love.graphics
    local b = 0.6 + 0.4 * sin(tiempo * 9 + x)
    color(C.rojo, 0.3 * b); lg.circle("fill", x, y, 6)
    color(blanco and C.blanco or C.naranja); lg.circle("fill", x, y, 4)
    color(C.amarillo, b); lg.circle("fill", x - 1, y - 1, 2)
    color({0.3, 0.05, 0.02}); lg.rectangle("fill", x + 1, y + 1, 1, 1)
end
Taller.GD.eneBase = Dib.enemigo
function Dib.enemigo(e)
    local GD = Taller.GD
    local tp = e.tipo
    if not GD.MOVER[tp] then return GD.eneBase(e) end
    local x, y = floor(e.x), floor(e.y)
    local blanco = e.golpe > 0
    if tp == "esbirro" then GD.dibEsbirro(x, y, 1.2, blanco)
    elseif tp == "centinela" then GD.dibCentinela(x, y, e.ang or 0, blanco)
    elseif tp == "gotamagma" then GD.dibGota(x, y, blanco)
    else
        color(C.rojo, 0.35); love.graphics.rectangle("fill", x - (e.vx or 0) * 0.12 - 1, y - 14, 3, 12)
        Taller.V3.dibMeteoro(x, y, blanco and 1.5 or 1.3)
    end
end

-- ---------------------------------------------------------------- el fondo: cielo rojo oscuro con estrellas que caen
function Taller.GD.nada() end
function Taller.GD.fondo(vel)
    local GD = Taller.GD
    local lg = love.graphics
    if not GD.ESTR then   -- estrellitas quietas (se hacen una sola vez)
        local g = love.math.newRandomGenerator(77)
        GD.ESTR = {}
        for k = 1, 40 do GD.ESTR[#GD.ESTR + 1] = g:random(0, W - 1); GD.ESTR[#GD.ESTR + 1] = g:random(0, H - 1); GD.ESTR[#GD.ESTR + 1] = 1 + g:random(0, 2) end
    end
    color(GD.CIELO); lg.rectangle("fill", 0, 0, W, H)
    color(GD.NUBE1, 0.2 + 0.05 * sin(tiempo * 0.7)); lg.circle("fill", 50, 70, 55)
    color(GD.NUBE2, 0.16 + 0.05 * sin(tiempo * 0.9 + 1)); lg.circle("fill", 160, 125, 50)
    color(C.rojo, 0.07); lg.circle("fill", 120, 28, 40)
    local E = GD.ESTR
    for k = 1, #E, 3 do
        local y = vel and ((E[k + 1] + tiempo * E[k + 2] * 18) % H) or E[k + 1]
        color(GD.ESTRCOL, 0.3 + 0.3 * sin(tiempo * 2 + k))
        lg.rectangle("fill", E[k], floor(y), 1, 1)
    end
    -- estrellas fugaces que caen (todo sale del reloj: no se crea nada en cada cuadro)
    for k = 1, 7 do
        local f = tiempo * (0.3 + (k % 3) * 0.07) * (vel and 1.6 or 1) + k * 0.371
        local p = f % 1
        local x = ((k * 47 + floor(f) * 61) % 230) - 15 + p * 40
        local y = -10 + p * 185
        for q = 7, 1, -1 do   -- la cola va detras, en la direccion en que cae
            color((q <= 3) and C.amarillo or C.rosa, 0.75 - q * 0.09)
            lg.rectangle("fill", floor(x - q * 0.45), floor(y - q * 2.1), 2, 2)
        end
        color(C.blanco); lg.rectangle("fill", floor(x), floor(y), 2, 2)
    end
end
function Taller.GD.fondoMapa() Taller.GD.fondo(false) end
function Taller.GD.fondoViaje() Taller.GD.fondo(true) end

Taller.GD.viajeDibBase = Dib.viaje
function Dib.viaje()
    local GD = Taller.GD
    if not (GD.activo and viaje and not viaje.agujero) then return GD.viajeDibBase() end
    local f, e = ARTE.fondoEspacio, Dib.estrellas
    ARTE.fondoEspacio, Dib.estrellas = GD.fondoViaje, GD.nada
    local ok, err = pcall(GD.viajeDibBase)
    ARTE.fondoEspacio, Dib.estrellas = f, e
    if not ok then error(err) end
end

-- ---------------------------------------------------------------- dibujos del mapa
function Taller.GD.dibPortal(n)
    local GD = Taller.GD
    local lg = love.graphics
    local x, y = n.x, n.y
    if n.salida or n.otraVez then
        local c = n.salida and C.cian or C.amarillo
        color(c, 0.14 + 0.06 * sin(tiempo * 3)); lg.circle("fill", x, y, 10)
        for q = 0, 2 do color(c, 0.4 + q * 0.2); lg.circle("line", x, y, 8 - q * 2.2 + sin(tiempo * 3 + q)) end
        for q = 0, 3 do
            local an = -tiempo * 2.5 + q * 1.5708
            color(C.blanco, 0.8); lg.rectangle("fill", floor(x + cos(an) * 6), floor(y + sin(an) * 6), 1, 1)
        end
        local s = n.salida and "CASA" or ("NV" .. (GD.datos().nivel + 1))
        color(C.negro, 0.55); lg.rectangle("fill", x - textoAncho(s) / 2 - 1, y - 18, textoAncho(s) + 2, 7)
        texto(s, x - textoAncho(s) / 2, y - 17, 1, c)
        return
    end
    local ab = GD.datos().abierto
    local a = ab and 1 or 0.6
    color(C.rojo, (0.16 + 0.08 * sin(tiempo * 3)) * a); lg.circle("fill", x, y, 12)
    color(GD.MORADO_OSC); lg.circle("fill", x, y, 7)
    for q = 0, 2 do
        color((q % 2 == 0) and C.rojo or C.morado, (0.5 + q * 0.2) * a)
        lg.circle("line", x, y, 9 - q * 2.5 + sin(tiempo * 3 + q))
    end
    if ab then
        for q = 0, 5 do
            local an = tiempo * ((q % 2 == 0) and 2.5 or -2) + q * 1.047
            color((q % 2 == 0) and C.rojo or C.rosa); lg.rectangle("fill", floor(x + cos(an) * 8), floor(y + sin(an) * 8), 1, 1)
        end
        color(C.amarillo, 0.6 + 0.4 * sin(tiempo * 6)); lg.rectangle("fill", x - 1, y - 1, 2, 2)
    else   -- candado
        color(C.amarillo); lg.rectangle("fill", x - 2, y - 1, 5, 4)
        lg.rectangle("fill", x - 2, y - 4, 1, 3); lg.rectangle("fill", x + 2, y - 4, 1, 3); lg.rectangle("fill", x - 1, y - 4, 3, 1)
        color(C.negro); lg.rectangle("fill", x, y, 1, 2)
    end
    local s = "DOOM"
    local ty = (y > 140) and (y - 19) or (y + 12)
    color(C.negro, 0.55); lg.rectangle("fill", x - 9, ty - 1, 18, 7)
    texto(s, x - 8, ty, 1, (floor(tiempo * 3) % 2 == 0) and C.rojo or C.rosa)
end
function Taller.GD.dibCastillo(x, y, r)
    local GD = Taller.GD
    local lg = love.graphics
    local top = y - r + 1
    color(GD.PIEDRA); lg.rectangle("fill", x - 7, top - 7, 14, 8)
    lg.rectangle("fill", x - 10, top - 10, 4, 11); lg.rectangle("fill", x + 6, top - 10, 4, 11)
    color(GD.PIEDRA2)
    for q = 0, 2 do lg.rectangle("fill", x - 7 + q * 5, top - 9, 3, 2) end
    lg.rectangle("fill", x - 10, top - 12, 1, 2); lg.rectangle("fill", x - 7, top - 12, 1, 2); lg.rectangle("fill", x + 6, top - 12, 1, 2); lg.rectangle("fill", x + 9, top - 12, 1, 2)
    color(C.rojo, 0.6 + 0.4 * sin(tiempo * 4)); lg.rectangle("fill", x - 9, top - 7, 2, 2); lg.rectangle("fill", x + 7, top - 7, 2, 2); lg.rectangle("fill", x - 1, top - 4, 2, 3)
    color(GD.MORADO); lg.rectangle("fill", x, top - 16, 1, 7)
    color(C.rojo); lg.rectangle("fill", x + 1, top - 16 + floor(sin(tiempo * 5) + 0.5), 4, 2)
end

Taller.GD.mapaDibBase = Dib.mapa
function Dib.mapa()
    local GD = Taller.GD
    local lg = love.graphics
    local sel = G.sel
    local n = GD.sacarPortales()
    if sel and G.nodos and sel > #G.nodos then G.sel = 0 end
    local f, e = ARTE.fondoEspacio, Dib.estrellas
    if GD.activo then ARTE.fondoEspacio, Dib.estrellas = GD.fondoMapa, GD.nada end
    local ok, err = pcall(GD.mapaDibBase)
    ARTE.fondoEspacio, Dib.estrellas = f, e
    G.sel = sel
    GD.regresarPortales(n)
    if not ok then error(err) end
    local d = GD.datos()
    local s = G.nodos and G.nodos[G.sel]
    for i, q in ipairs(G.nodos or {}) do
        if q.tipo == "gdportal" then
            GD.dibPortal(q)
            if i == G.sel then
                local r = 12 + floor(sin(tiempo * 6) + 0.5)
                color(C.amarillo)
                for sx = -1, 1, 2 do for sy = -1, 1, 2 do
                    lg.rectangle("fill", q.x + sx * r - ((sx > 0) and 2 or 0), q.y + sy * r, 3, 1)
                    lg.rectangle("fill", q.x + sx * r, q.y + sy * r - ((sy > 0) and 2 or 0), 1, 3)
                end end
            end
        elseif GD.activo and q.tipo == "portal" then   -- el portal de la GALAXIA DOOMSDAY es rojo
            color(GD.MORADO_OSC); lg.circle("fill", q.x, q.y, 9)
            for k = 0, 2 do color((k % 2 == 0) and C.rojo or C.rosa, 0.45 + k * 0.2); lg.circle("line", q.x, q.y, 8 - k * 2 + sin(tiempo * 3 + k)) end
            color(C.amarillo); lg.rectangle("fill", q.x - 1, q.y - 1, 2, 2)
        elseif q.castillo then GD.dibCastillo(q.x, q.y, q.radio or 10)
            if d.vencido then texto("TUYO!", q.x - 9, q.y + 13, 1, C.amarillo) end
        end
    end
    if GD.activo then   -- arriba: en que sector DOOMSDAY vas
        color(C.negro); lg.rectangle("fill", 0, 0, W, 11)
        color(C.rojo, 0.35); lg.rectangle("fill", 0, 11, W, 1)
        texto("DOOM " .. d.sector .. "/" .. GD.SECTORES .. ((d.nivel > 1) and (" NV" .. d.nivel) or ""), 2, 3, 1, (floor(tiempo * 2) % 2 == 0) and C.rojo or C.rosa)
        Taller.V3.dibDoomsita(60, 2)
        texto(save.doomsita or 0, 67, 3, 1, C.rosa)
        Dib.llave(102, 4)
        texto(save.llaves, 113, 3, 1, C.amarillo)
        local dn = "$" .. save.dinero
        texto(dn, W - 2 - textoAncho(dn), 3, 1, C.amarillo)
    end
    -- abajo: lo del lugar elegido
    if s and (s.tipo == "gdportal" or (GD.activo and s.tipo == "portal")) then
        panel(2, 156, 196, 42, C.oscuro)
        if s.tipo == "portal" then
            texto(s.nombre, 7, 160, 1, C.rojo)
            texto(s.jefe and "VENCE AL JEFE PARA PASAR AL SECTOR " .. (d.sector + 1) or ("LLEVA AL SECTOR DOOMSDAY " .. (d.sector + 1) .. " DE " .. GD.SECTORES), 7, 168, 1, C.gris)
            texto("MAS PELIGRO Y MINERALES MAS CAROS", 7, 176, 1, C.gris)
            botones((G.sel == save.nodo) and GD.BOT_ENTRAR or GD.BOT_VER, 187)
        elseif s.salida then
            texto("VOLVER A CASA", 7, 160, 1, C.cian)
            texto("A TU GALAXIA NORMAL. NO PIERDES NADA", 7, 168, 1, C.gris)
            texto("TU AVANCE DOOMSDAY SE GUARDA", 7, 176, 1, C.gris)
            botones(GD.BOT_CASA, 187)
        elseif s.otraVez then
            texto("JUGAR OTRA VEZ: NIVEL " .. (d.nivel + 1), 7, 160, 1, C.amarillo)
            texto("MAS DIFICIL, CON MAS PREMIOS", 7, 168, 1, C.gris)
            texto("EMPIEZAS EN EL SECTOR 1", 7, 176, 1, C.gris)
            botones(GD.BOT_OTRA, 187)
        else
            texto("PORTAL DOOMSDAY", 7, 160, 1, C.rojo)
            if d.abierto then
                texto("ABIERTO! A LA GALAXIA DOOMSDAY", 7, 168, 1, C.rosa)
                texto("SECTOR " .. d.sector .. " DE " .. GD.SECTORES .. ((d.nivel > 1) and ("  NIVEL " .. d.nivel) or "") ..
                    ((d.ganado > 0) and ("  GANADA " .. d.ganado .. " VEZ") or ""), 7, 176, 1, C.gris)
                botones(GD.BOT_ENTRAR, 187)
            else
                local tiene = save.doomsita or 0
                Taller.V3.dibDoomsita(7, 167)
                texto("CUESTA " .. GD.PRECIO .. " DOOMSITA. TIENES " .. tiene, 15, 168, 1, (tiene >= GD.PRECIO) and C.amarillo or C.rosa)
                texto((tiene >= GD.PRECIO) and "SE PAGA UNA VEZ Y QUEDA ABIERTO" or "SALE EN EL PLANETA DOOMSDAY Y EL REY", 7, 176, 1, C.gris)
                botones(GD.BOT_ABRIR, 187)
            end
        end
    end
    -- la escena de cine del portal
    local c = GD.cine
    if c then
        local k = min(1, c.t * 3, (c.fin - c.t) * 3)
        if not c.hecho then   -- el portal se abre y te traga
            local p = c.t / c.cambio
            color(C.negro, 0.5 * p); lg.rectangle("fill", 0, 0, W, H)
            for q = 0, 5 do
                local r = 8 + (p * p) * 180 - q * 14
                if r > 0 then
                    color((q % 2 == 0) and ((c.modo == "salir") and C.cian or C.rojo) or ((c.modo == "nivel") and C.amarillo or C.morado), 0.7)
                    lg.circle("line", c.x, c.y, r)
                end
            end
            color(C.blanco, max(0, p - 0.7) * 3); lg.rectangle("fill", 0, 0, W, H)
            color(C.negro, 0.6); lg.rectangle("fill", 0, 136, W, 11)
            textoCentro((c.modo == "salir") and "DE REGRESO A CASA..." or ((c.modo == "nivel") and "OTRA VEZ, MAS DIFICIL..." or "EL PORTAL DOOMSDAY SE ABRE..."), 139, 1, C.blanco)
        else
            local a = min(1, (c.fin - c.t) * 2)
            if c.t < c.cambio + 0.5 then color(C.blanco, max(0, (c.cambio + 0.5 - c.t) * 2)); lg.rectangle("fill", 0, 0, W, H) end
            if c.modo == "salir" then
                textoCentro("DE REGRESO A CASA", 78, 2, C.cian, a)
                textoCentro("TU GALAXIA TE ESPERABA", 96, 1, C.blanco, a)
            else
                color(C.negro, 0.55 * a); lg.rectangle("fill", 0, 64, W, 48)
                local s = "GALAXIA DOOMSDAY"
                textoCentro(s, 72, 2, (floor(tiempo * 6) % 2 == 0) and C.rojo or C.amarillo, a)
                local sub = (c.modo == "nivel") and ("NIVEL " .. d.nivel .. ": MAS DIFICIL!") or
                    ((d.sector == GD.SECTORES) and "ULTIMO SECTOR: EL CASTILLO DEL REY" or ("SECTOR " .. d.sector .. " DE " .. GD.SECTORES))
                textoCentro(sub, 92, 1, C.rosa, a)
                textoCentro("CONQUISTA EL CASTILLO DEL REY DEL FIN", 102, 1, C.blanco, a)
            end
        end
        Taller.V3.barrasCine(k)
    end
end

-- ---------------------------------------------------------------- la mina: minerales nuevos y el salon del trono
Taller.GD.minaGenBase = Mina.generar
function Mina.generar(nodo)
    local GD = Taller.GD
    local m = GD.minaGenBase(nodo)
    local P = PLANETAS[nodo.pt]
    if not (P and P.gd) or nodo.cometa then return m end
    local d = GD.datos()
    local g = love.math.newRandomGenerator((nodo.semilla or 1) + 6060)
    local prob = 0.012 + 0.002 * d.sector + 0.001 * (d.nivel - 1)
    for r = SUP + 3, m.prof - 7 do
        local dd = r - SUP
        local fila = m.mapa[r]
        for c = 1, COLS do
            local ch = fila[c]
            if (ch == "t" or ch == "r" or ch == "p" or ch == "d") and g:random() < prob then
                local total = 0
                for q = 1, 4 do if dd >= GD.HONDO[q] then total = total + GD.PESO[q] * ((GD.MINS[q] == P.fav) and 3 or 1) end end
                if total > 0 then
                    local tiro = g:random() * total
                    for q = 1, 4 do
                        if dd >= GD.HONDO[q] then
                            tiro = tiro - GD.PESO[q] * ((GD.MINS[q] == P.fav) and 3 or 1)
                            if tiro <= 0 then fila[c] = MINCH[GD.MINS[q]]; break end
                        end
                    end
                end
            end
        end
    end
    if nodo.castillo then   -- el SALON DEL TRONO: una sala grande hasta abajo
        local top, piso = m.prof - 20, m.prof - 2
        for r = top, piso - 1 do for c = 1, COLS do if m.mapa[r][c] ~= "n" then m.mapa[r][c] = "." end end end
        for _, pl in ipairs(GD.PLATAF) do for c = pl[2], pl[2] + pl[3] - 1 do m.mapa[top + pl[1]][c] = "b" end end
        m.gdArena = {top = top, piso = piso}
        for k = #m.bichos, 1, -1 do if m.bichos[k].y >= (top - 2) * T then quitar(m.bichos, k) end end
        if m.cofres then for k = #m.cofres, 1, -1 do if m.cofres[k].r >= top - 1 then quitar(m.cofres, k) end end end
    end
    local total = 0
    for r = SUP, m.prof do for c = 1, COLS do local q = CUADRO[m.mapa[r][c]]; if q and q.mineral then total = total + 1 end end end
    m.minTotal = max(1, total)
    return m
end

function Taller.GD.limpiarMina()
    local GD, V = Taller.GD, Taller.V3
    V.vaciar(GD.esb); V.vaciar(GD.geis); V.vaciar(GD.esq); V.vaciar(GD.balas); V.vaciar(GD.ondas)
    GD.rey, GD.fin, GD.faseTxt = nil, nil, nil
end
Taller.GD.minaEntrarBase = Mina.entrar
function Mina.entrar(i)
    local GD = Taller.GD
    GD.limpiarMina()
    GD.minaEntrarBase(i)
    if not (GD.activo and mina and mina.p and mina.p.gd) then return end
    local tipo = mina.p.gd
    GD.pt, GD.et = 4, (tipo == 4) and 6 or 18
    if mina.nodo.castillo then
        if GD.datos().vencido then avisar("EL CASTILLO ES TUYO! EL REY DEL FIN YA FUE VENCIDO", C.amarillo, 3.5)
        else
            avisar("CASTILLO DEL REY DEL FIN! BAJA HASTA EL SALON DEL TRONO PARA LA BATALLA FINAL", C.rojo, 4.5)
            GD.nuevoEsbirro(); GD.nuevoEsbirro()
        end
    else
        avisar(GD.AVISO[tipo] or "GALAXIA DOOMSDAY", C.rojo, 3.5)
    end
end

-- ---------------------------------------------------------------- peligros de la mina
function Taller.GD.dano(base)
    local d = Taller.GD.datos()
    return max(1, floor((base + save.sector * 0.5 + (d.nivel - 1) * 2) * Taller.V3.red()))
end
function Taller.GD.nuevoEsbirro(x, y)
    local GD = Taller.GD
    if #GD.esb >= 4 or not j then return end
    local d = GD.datos()
    local lado = (rnd() < 0.5) and -1 or 1
    local an = COLS * T
    x = x or (j.x + 3 + lado * rnd(50, 80))
    y = y or max((SUP - 2) * T, j.y - rnd(10, 40))
    local hp = 2 + floor(d.sector / 2) + (d.nivel - 1)
    GD.esb[#GD.esb + 1] = {x = x % an, y = y, hp = hp, max = hp, t = 0, tiro = 2 + rnd(), inv = 0, golpe = 0, fase = rnd() * 6}
end
function Taller.GD.danarEsb(i, n, x, y)
    local GD = Taller.GD
    local e = GD.esb[i]
    if not e or e.inv > 0 then return end
    e.hp = e.hp - n
    e.inv, e.golpe = 0.25, 0.15
    chispazo(x, y, 5, Taller.V3.DORADO)
    if e.hp <= 0 then
        local v = floor(120 * multSector())
        save.dinero = save.dinero + v; save.total = save.total + v
        flotar("+$" .. v, e.x - 8, e.y - 10, C.amarillo)
        chispazo(e.x, e.y, 12, Taller.V3.FUEGO)
        if rnd() < 0.2 then Taller.V3.soltarDoomsita(e.x - 2, e.y - 4) end
        sonar(SFX.explota)
        quitar(GD.esb, i)
    end
end
function Taller.GD.bala(x, y, ang, vel)
    local B2 = Taller.GD.balas
    if #B2 >= 40 then return end
    B2[#B2 + 1] = {x = x, y = y, vx = cos(ang) * vel, vy = sin(ang) * vel, t = 4}
end
function Taller.GD.actEsbirros(dt)
    local GD, V = Taller.GD, Taller.V3
    local an = COLS * T
    for i = #GD.esb, 1, -1 do
        local e = GD.esb[i]
        e.t = e.t + dt
        e.inv = max(0, e.inv - dt); e.golpe = max(0, e.golpe - dt)
        local tx = j.x + 3 + cos(e.t * 0.8 + e.fase) * 30
        local ty = j.y - 18 + sin(e.t * 1.3 + e.fase) * 10
        if e.t > 40 then ty = j.y - 200 end   -- ya se va
        local dx, dy = V.dxW(tx, e.x), ty - e.y
        local dd = max(1, sqrt(dx * dx + dy * dy))
        local vel = min(32, dd * 2)
        e.x = (e.x + dx / dd * vel * dt) % an
        e.y = max((SUP - 6) * T, e.y + dy / dd * vel * dt)
        e.tiro = e.tiro - dt
        if e.tiro <= 0 and e.t < 40 then
            e.tiro = 2.6 + rnd() * 0.6
            local ex, ey = V.dxW(j.x + 3, e.x), j.y + 3.5 - e.y
            if ex * ex + ey * ey < 110 * 110 then GD.bala(e.x, e.y + 2, math.atan2(ey, ex), 55); sonar(SFX.disparo) end
        end
        if abs(V.dxW(j.x + 3, e.x)) < 5 and abs(j.y + 3.5 - e.y) < 5 then danar(GD.dano(4), "UN ESBIRRO DEL REY TE PEGO!") end
        if e.t > 46 then quitar(GD.esb, i) end
    end
end
function Taller.GD.actBalas(dt)
    local GD, V = Taller.GD, Taller.V3
    local an = COLS * T
    for i = #GD.balas, 1, -1 do
        local b = GD.balas[i]
        b.t = b.t - dt
        b.x, b.y = (b.x + b.vx * dt) % an, b.y + b.vy * dt
        if abs(V.dxW(j.x + 3, b.x)) < 4 and abs(j.y + 3.5 - b.y) < 4 then
            danar(GD.dano(5), "UNA BOLA DEL REY DEL FIN!")
            chispazo(b.x, b.y, 5, V.FUEGO)
            quitar(GD.balas, i)
        elseif b.t <= 0 or (b.y > (SUP + 1) * T and solido(floor(b.x / T) + 1, floor(b.y / T) + 1)) then
            quitar(GD.balas, i)
        end
    end
end
function Taller.GD.nuevoGeiser()
    local GD = Taller.GD
    if #GD.geis >= 3 then return end
    GD.geis[#GD.geis + 1] = {x = (j.x + 3 + rnd(-40, 40)) % (COLS * T), y = j.y + 3.5 + 30, aviso = 1.1, t = 0.9}
end
function Taller.GD.actGeiser(dt)
    local GD, V = Taller.GD, Taller.V3
    for i = #GD.geis, 1, -1 do
        local g = GD.geis[i]
        if g.aviso > 0 then
            g.aviso = g.aviso - dt
            if g.aviso <= 0 then G.temblor = max(G.temblor, 0.15); sonar(SFX.gas) end
        else
            g.t = g.t - dt
            local py = j.y + 3.5
            if abs(V.dxW(j.x + 3, g.x)) < 5 and py > g.y - 70 and py < g.y + 4 then danar(GD.dano(6), "UN GEISER DE MAGMA!") end
            if g.t <= 0 then quitar(GD.geis, i) end
        end
    end
end
function Taller.GD.nuevaEsquirla()
    local GD = Taller.GD
    if #GD.esq >= 5 then return end
    GD.esq[#GD.esq + 1] = {x = (j.x + 3 + rnd(-30, 30)) % (COLS * T), y = j.y - 60, aviso = 0.7, vy = 0}
end
function Taller.GD.actEsquirlas(dt)
    local GD, V = Taller.GD, Taller.V3
    for i = #GD.esq, 1, -1 do
        local s = GD.esq[i]
        if s.aviso > 0 then s.aviso = s.aviso - dt
        else
            s.vy = min(160, s.vy + 300 * dt)
            s.y = s.y + s.vy * dt
            if abs(V.dxW(j.x + 3, s.x)) < 4 and abs(j.y + 3.5 - s.y) < 5 then
                danar(GD.dano(4), "UNA ESQUIRLA DE CRISTAL!")
                chispazo(s.x, s.y, 6, Taller.GD.CRISTAL)
                quitar(GD.esq, i)
            elseif s.y > j.y + 120 or (s.y > (SUP + 1) * T and solido(floor(s.x / T) + 1, floor((s.y + 3) / T) + 1)) then
                chispazo(s.x, s.y, 4, Taller.GD.CRISTAL)
                quitar(GD.esq, i)
            end
        end
    end
end
Taller.GD.CRISTAL = {C.rojo, C.rosa, C.blanco}
function Taller.GD.actOndas(dt)
    local GD, V = Taller.GD, Taller.V3
    local an = COLS * T
    for i = #GD.ondas, 1, -1 do
        local o = GD.ondas[i]
        o.t = o.t - dt
        o.x = (o.x + o.v * dt) % an
        if abs(V.dxW(j.x + 3, o.x)) < 5 and abs(j.y + j.h - o.y) < 7 then danar(GD.dano(6), "LA ONDA DEL REY DEL FIN!") end
        if o.t <= 0 then quitar(GD.ondas, i) end
    end
end

-- ---------------------------------------------------------------- EL REY DEL FIN: BATALLA FINAL (3 fases)
function Taller.GD.hpRey() return floor(45 * (1 + 0.4 * (Taller.GD.datos().nivel - 1))) end
function Taller.GD.empezarRey()
    local GD, V = Taller.GD, Taller.V3
    local A = mina.gdArena
    local hp = GD.hpRey()
    local fase = GD.reyPrev or 1
    local vida = (fase == 1) and hp or ((fase == 2) and floor(hp * 0.66) or floor(hp * 0.33))
    GD.rey = {x = (j.x + 3) % (COLS * T), y = (A.top - 6) * T, hp = vida, max = hp, fase = fase, estado = "entra", et = 3,
        inv = 0, golpe = 0, tiro = 2, t = 0, ola = 3, suma = 5, dash = nil}
    V.vaciar(V.met); V.vaciar(GD.balas)
    G.temblor = max(G.temblor, 0.5); G.flash = 0.3
    sonar(SFX.jefe)
end
function Taller.GD.disparoRey(n, sep, vel)
    local GD, V, r = Taller.GD, Taller.V3, Taller.GD.rey
    local a = math.atan2(j.y + 3.5 - (r.y + 8), V.dxW(j.x + 3, r.x))
    for q = 1, n do GD.bala(r.x, r.y + 8, a + (q - (n + 1) / 2) * sep, vel) end
    sonar(SFX.disparo)
end
function Taller.GD.anilloRey(n, vel)
    local GD, r = Taller.GD, Taller.GD.rey
    local giro = rnd() * 0.6
    for q = 1, n do GD.bala(r.x, r.y, giro + q / n * 6.283, vel) end
    sonar(SFX.disparo)
end
function Taller.GD.danarRey(n, x, y)
    local GD, V = Taller.GD, Taller.V3
    local r = GD.rey
    if not r or r.estado ~= "pelea" or r.inv > 0 then return end
    r.hp = r.hp - n
    r.inv, r.golpe = 0.25, 0.2
    flotar("-" .. (floor(n * 10 + 0.5) / 10), r.x - 4, r.y - 22, C.cian)
    chispazo(x, y, 8, V.DORADO)
    sonar(SFX.golpe)
    local nueva = nil
    if r.hp <= 0 then
        r.estado, r.et = "muere", 2.6
        V.vaciar(GD.balas); V.vaciar(GD.esb); V.vaciar(GD.ondas); V.vaciar(V.met)
        G.temblor = max(G.temblor, 0.7); G.flash = 0.6
        sonar(SFX.boom)
        return
    elseif r.fase == 1 and r.hp <= r.max * 0.66 then nueva = 2
    elseif r.fase == 2 and r.hp <= r.max * 0.33 then nueva = 3 end
    if nueva then
        r.fase, r.estado, r.et, r.dash = nueva, "cambio", 1.6, nil
        GD.reyPrev = nueva
        V.vaciar(GD.balas)
        GD.faseTxt = {t = 2, txt = GD.FASES[nueva]}
        G.flash = 0.35; G.temblor = max(G.temblor, 0.5)
        sonar(SFX.jefe)
    end
end
function Taller.GD.actRey(dt)
    local GD, V = Taller.GD, Taller.V3
    local r = GD.rey
    local an = COLS * T
    local A = mina.gdArena
    local yTop, yBot = (A.top + 2) * T, (A.piso - 1) * T - 20
    local niv = GD.datos().nivel
    r.t = r.t + dt
    r.inv = max(0, r.inv - dt); r.golpe = max(0, r.golpe - dt)
    if r.estado == "entra" then
        r.et = r.et - dt
        r.y = r.y + (yTop + 12 - r.y) * min(1, dt * 1.2)
        if r.et <= 0 then r.estado = "pelea" end
        return
    elseif r.estado == "cambio" then
        r.et = r.et - dt
        r.y = r.y + (yTop + 6 - r.y) * min(1, dt * 2)
        if rnd() < 0.4 then chispazo(r.x + rnd(-12, 12), r.y + rnd(-14, 14), 2, V.FUEGO) end
        if r.et <= 0 then r.estado = "pelea" end
        return
    elseif r.estado == "muere" then
        r.et = r.et - dt
        r.y = r.y - 18 * dt
        r.x = (r.x + rnd(-1, 1)) % an
        if rnd() < 0.6 then chispazo(r.x + rnd(-14, 14), r.y + rnd(-16, 16), 3, (rnd() < 0.5) and V.FUEGO or V.DORADO) end
        G.temblor = max(G.temblor, 0.2)
        if r.et <= 0 then GD.ganar() end
        return
    end
    if j.y < A.top * T - 48 then return end   -- si te subes lejos, el rey espera en su salon
    local dx = V.dxW(j.x + 3, r.x)
    if r.fase == 1 then   -- FASE 1: te sigue y avienta bolas de fuego de 3 en 3
        local ty = max(yTop, min(yBot, j.y - 30 + sin(r.t * 1.5) * 6))
        r.x = (r.x + max(-30, min(30, dx * 1.5)) * dt) % an
        r.y = r.y + (ty - r.y) * min(1, dt * 1.5)
        r.tiro = r.tiro - dt
        if r.tiro <= 0 then r.tiro = max(1, 1.7 - 0.1 * niv); GD.disparoRey(3, 0.3, 50) end
    elseif r.fase == 2 then   -- FASE 2: LLUVIA DEL FIN (anillos, meteoritos y esbirros)
        local tx = j.x + 3 + sin(r.t * 0.7) * 50
        r.x = (r.x + max(-40, min(40, V.dxW(tx, r.x) * 1.2)) * dt) % an
        r.y = r.y + (yTop + 4 + sin(r.t * 0.9) * 6 - r.y) * min(1, dt * 2)
        r.tiro = r.tiro - dt
        if r.tiro <= 0 then r.tiro = max(1.6, 2.5 - 0.1 * niv); GD.anilloRey(8, 44) end
        r.ola = r.ola - dt
        if r.ola <= 0 then r.ola = 1.8; if #V.met < 4 then V.nuevoMeteoro() end end
        r.suma = r.suma - dt
        if r.suma <= 0 then r.suma = 7; if #GD.esb < 3 then GD.nuevoEsbirro(r.x, r.y) end end
    else   -- FASE 3: LA FURIA DEL REY (embestidas, ondas en el piso y rafagas)
        if r.dash then
            r.dash.t = r.dash.t - dt
            if r.dash.t > 1.1 then   -- se prepara: tiembla y brilla
                r.x = (r.x + rnd(-1, 1)) % an
            else
                r.x = (r.x + r.dash.vx * dt) % an
                r.y = r.y + (r.dash.y - r.y) * min(1, dt * 4)
                if rnd() < 0.5 then chispazo(r.x - r.dash.vx * 0.06, r.y, 1, V.FUEGO) end
            end
            if r.dash.t <= 0 then
                r.dash = nil
                r.tiro = max(1, 1.6 - 0.1 * niv)
                GD.anilloRey(10, 48)
                G.temblor = max(G.temblor, 0.3)
                local py = (A.piso - 1) * T
                GD.ondas[#GD.ondas + 1] = {x = r.x, y = py, v = 90, t = 1.6}
                GD.ondas[#GD.ondas + 1] = {x = r.x, y = py, v = -90, t = 1.6}
            end
        else
            local ty = max(yTop, min(yBot, j.y - 24))
            r.x = (r.x + max(-20, min(20, dx)) * dt) % an
            r.y = r.y + (ty - r.y) * min(1, dt * 1.2)
            r.tiro = r.tiro - dt
            if r.tiro <= 0 then
                r.dash = {t = 1.6, vx = ((dx >= 0) and 1 or -1) * 120, y = max(yTop, min(yBot, j.y + 3.5))}
                sonar(SFX.alarma)
            end
        end
        r.ola = r.ola - dt
        if r.ola <= 0 then r.ola = 2.4; GD.disparoRey(5, 0.22, 56) end
    end
    if abs(V.dxW(j.x + 3, r.x)) < 13 and abs(j.y + 3.5 - r.y) < 15 then danar(GD.dano(6), "EL REY DEL FIN TE EMPUJO!") end
end

-- GANASTE: escena de victoria y premios
function Taller.GD.ganar()
    local GD, V = Taller.GD, Taller.V3
    local d = GD.datos()
    GD.rey, GD.reyPrev = nil, nil
    V.vaciar(GD.balas); V.vaciar(GD.esb); V.vaciar(GD.ondas)
    local gx = 1 + ((save.galaxia or 1) - 1) * 0.5
    local premio = floor(25000 * save.sector * (1 + (d.nivel - 1) * 0.5) * gx)
    local ds = 10 + 5 * (d.nivel - 1)
    save.dinero = min(999000000000000, save.dinero + premio)
    save.total = save.total + premio
    save.doomsita = (save.doomsita or 0) + ds
    save.gemas = save.gemas + 10
    save.llaves = min(9999, save.llaves + 10)
    d.ganado = d.ganado + 1
    d.vencido = true
    local nuevos, nn = {}, 0
    for i, e in ipairs(ESTILO) do
        if e.gd and d.nivel >= e.gd and not save.estilos[i] then save.estilos[i] = true; nn = nn + 1; nuevos[nn] = e.nombre end
    end
    GD.fin = {t = 10, premio = premio, ds = ds, nuevos = nuevos, nivel = d.nivel, fuego = 0}
    medalla("galaxiadoom")
    G.flash = 0.8
    sonar(SFX.gema)
    GD.armarMapa(true)   -- en el mapa aparece el PORTAL al NIVEL siguiente
    for i, n in ipairs(G.nodos) do if n.castillo then save.nodo = i; G.sel = i end end
    revisarMedallas()
    guardar()
end

-- ---------------------------------------------------------------- cada cuadro en la mina
function Taller.GD.actMina(dt)
    local GD, V = Taller.GD, Taller.V3
    local tipo = mina.p and mina.p.gd
    if not tipo then return end
    if G.rescate then
        if GD.rey and GD.rey.estado ~= "muere" then
            GD.rey = nil
            V.vaciar(GD.balas); V.vaciar(GD.ondas)
            avisar("EL REY DEL FIN TE GANO ESTA VEZ... BAJA OTRA VEZ AL TRONO: SIGUES EN LA FASE " .. (GD.reyPrev or 1), C.naranja, 4)
        end
        return
    end
    if GD.fin then return end
    local d = GD.datos()
    local k = d.sector + (d.nivel - 1)
    if not V.DD and not GD.rey then
        GD.pt = GD.pt - dt
        if GD.pt <= 0 then
            if tipo == 1 or tipo == 4 then
                GD.pt = max(3, 8 - k) * (0.8 + rnd() * 0.4) * ((tipo == 4) and 2 or 1)
                if #V.met < 3 then V.nuevoMeteoro() end
            elseif tipo == 2 then GD.pt = max(2.5, 6 - k * 0.6); GD.nuevoGeiser()
            elseif tipo == 3 then GD.pt = max(1.4, 3.6 - k * 0.4); GD.nuevaEsquirla()
            else GD.pt = 5 end
        end
        GD.et = GD.et - dt
        if GD.et <= 0 then
            GD.et = (tipo == 4) and max(6, 12 - k) or max(14, 30 - k * 3)
            if metros() >= 5 and #GD.esb < ((tipo == 4) and 3 or 2) then GD.nuevoEsbirro() end
        end
    end
    GD.actGeiser(dt); GD.actEsquirlas(dt); GD.actEsbirros(dt); GD.actBalas(dt); GD.actOndas(dt)
    if mina.nodo.castillo and mina.gdArena then
        if GD.rey then GD.actRey(dt)
        elseif not d.vencido and j.y + j.h >= (mina.gdArena.top + 2) * T then GD.empezarRey() end
    end
end
Taller.GD.minaActBase = Mina.actualizar
function Mina.actualizar(dt)
    Taller.GD.minaActBase(dt)
    if Taller.GD.activo and G.estado == "mina" and mina and j and not G.cofre then Taller.GD.actMina(dt) end
end

-- las armas del robot le pegan a los esbirros y al REY DEL FIN
Taller.GD.pegarBase = Taller.AR.pegar
function Taller.AR.pegar(x, y, rx, ry, dmg)
    local GD, V = Taller.GD, Taller.V3
    local alguien = GD.pegarBase(x, y, rx, ry, dmg)
    if not GD.activo or not mina then return alguien end
    local m = Gig.GE.mult(save.armaMina)
    for i = #GD.esb, 1, -1 do
        local e = GD.esb[i]
        if e and abs(V.dxW(x, e.x)) < rx + 4 and abs(y - e.y) < ry + 4 then GD.danarEsb(i, dmg * m, x, y); alguien = true end
    end
    local r = GD.rey
    if r and r.estado == "pelea" and abs(V.dxW(x, r.x)) < rx + 13 and abs(y - r.y) < ry + 15 then GD.danarRey(dmg * m, x, y); alguien = true end
    return alguien
end

-- ---------------------------------------------------------------- dibujos de la mina (en el mundo: se dibuja en cada mitad de la costura)
Taller.GD.dibMundoBase = Taller.V3.dibMundo
function Taller.V3.dibMundo()
    Taller.GD.dibMundoBase()
    local GD = Taller.GD
    if not (GD.activo and mina and mina.p and mina.p.gd) then return end
    local lg = love.graphics
    local cam = floor(G.camY + 0.5)
    local cx = G.camXi or 0
    lg.push()
    lg.translate(-cx, -cam)
    local A = mina.gdArena
    if A and (A.top - 1) * T < cam + H then   -- el SALON DEL TRONO: estandartes, antorchas y el trono
        local yt, yp = A.top * T, (A.piso - 1) * T
        for q = 0, 1 do
            local bx = 18 + q * 156
            color(C.rojo, 0.85); lg.rectangle("fill", bx, yt, 8, 22); lg.polygon("fill", bx, yt + 22, bx + 4, yt + 27, bx + 8, yt + 22)
            color(C.amarillo); lg.rectangle("fill", bx + 2, yt + 6, 4, 4); lg.rectangle("fill", bx + 3, yt + 4, 2, 1)
            local fx = 50 + q * 100
            color(GD.PIEDRA2); lg.rectangle("fill", fx, yp - 26, 2, 8)
            color((floor(tiempo * 10 + q) % 2 == 0) and C.naranja or C.amarillo); lg.rectangle("fill", fx - 1, yp - 30, 4, 4)
            color(C.naranja, 0.15); lg.circle("fill", fx + 1, yp - 28, 9)
        end
        color(GD.MORADO_OSC); lg.rectangle("fill", 88, yp - 26, 24, 26)
        color(GD.MORADO); lg.rectangle("fill", 90, yp - 24, 20, 14); lg.rectangle("fill", 86, yp - 10, 28, 4)
        color(C.amarillo); lg.rectangle("fill", 88, yp - 28, 3, 3); lg.rectangle("fill", 99, yp - 30, 2, 4); lg.rectangle("fill", 109, yp - 28, 3, 3)
    end
    for _, g in ipairs(GD.geis) do   -- geiseres: primero la marca roja, despues el chorro
        if g.aviso > 0 then
            if floor(tiempo * 10) % 2 == 0 then color(C.rojo, 0.9); lg.rectangle("fill", g.x - 4, g.y - 1, 9, 2); lg.rectangle("fill", g.x, g.y - 4, 1, 3) end
            color(C.naranja, 0.6); lg.circle("fill", g.x + sin(tiempo * 20) * 2, g.y - 3, 1)
        else
            local h = 70 * min(1, (0.9 - g.t) * 6 + 0.2)
            color(C.rojo, 0.35); lg.rectangle("fill", g.x - 5, g.y - h, 11, h)
            color(C.naranja); lg.rectangle("fill", g.x - 3, g.y - h, 7, h)
            color(C.amarillo); lg.rectangle("fill", g.x - 1, g.y - h, 3, h)
            color(C.amarillo); lg.circle("fill", g.x + 0.5, g.y - h, 4)
        end
    end
    for _, s in ipairs(GD.esq) do   -- esquirlas de cristal rojo
        if s.aviso > 0 then
            if floor(tiempo * 12) % 2 == 0 then color(C.rosa); lg.rectangle("fill", s.x - 1, s.y, 3, 1); lg.rectangle("fill", s.x, s.y - 1, 1, 3) end
        else
            color(C.rojo, 0.3); lg.rectangle("fill", s.x - 1, s.y - 8, 2, 6)
            color(C.rojo); lg.polygon("fill", s.x - 2, s.y - 3, s.x + 2, s.y - 3, s.x, s.y + 3)
            color(C.blanco, 0.8); lg.rectangle("fill", s.x - 1, s.y - 2, 1, 2)
        end
    end
    for _, e in ipairs(GD.esb) do GD.dibEsbirro(floor(e.x), floor(e.y), 0.8, e.golpe > 0) end
    for _, o in ipairs(GD.ondas) do
        color(C.naranja, min(1, o.t)); lg.rectangle("fill", o.x - 3, o.y - 5, 7, 5)
        color(C.amarillo, min(1, o.t)); lg.rectangle("fill", o.x - 1, o.y - 7, 3, 3)
    end
    local r = GD.rey
    if r then
        local parp = (r.golpe > 0 or r.estado == "cambio" or (r.dash and r.dash.t > 1.1)) and floor(tiempo * 20) % 2 == 0
        if r.fase >= 3 then color(C.rojo, 0.2 + 0.1 * sin(tiempo * 10)); lg.circle("fill", r.x, r.y, 22) end
        Taller.V3.dibRey(floor(r.x), floor(r.y), 1, parp)
    end
    for _, b in ipairs(GD.balas) do
        color(C.rojo, 0.5); lg.circle("fill", b.x - b.vx * 0.05, b.y - b.vy * 0.05, 2)
        color(C.rojo); lg.circle("fill", b.x, b.y, 2.5)
        color(C.amarillo); lg.circle("fill", b.x, b.y, 1.2)
    end
    lg.pop()
end

-- en la pantalla de la mina
Taller.GD.hudBase = Dib.hudMina
function Dib.hudMina()
    Taller.GD.hudBase()
    local GD = Taller.GD
    if not (GD.activo and mina and mina.p and mina.p.gd) then return end
    local lg = love.graphics
    local tipo = mina.p.gd
    color(C.rojo, 0.05); lg.rectangle("fill", 0, 0, W, H)   -- todo se ve un poquito rojo
    if tipo == 1 then   -- ceniza que cae
        for k = 1, 24 do
            local x = (k * 37 + tiempo * 8 * (1 + k % 3)) % W
            local y = (k * 53 + tiempo * (12 + (k % 5) * 3)) % H
            color(C.gris, 0.45); lg.rectangle("fill", floor(x), floor(y), 1, 1)
        end
    end
    local r = GD.rey
    if r then
        if r.estado == "entra" then   -- escena de cine: "BATALLA FINAL"
            local k = min(1, (3 - r.et) * 3, r.et * 3)
            color(C.negro, 0.75 * k); lg.rectangle("fill", 0, 14, W, 150)
            Taller.V3.dibRey(100, 84 + floor((1 - k) * 20), 2.6)
            textoCentro("BATALLA FINAL!", 128, 2, (floor(tiempo * 6) % 2 == 0) and C.rojo or C.amarillo)
            textoCentro("EL REY DEL FIN TE ESPERABA EN SU TRONO", 146, 1, C.cian)
            textoCentro("PEGALE CON TU ARMA: BOTON Y", 154, 1, C.blanco)
            Taller.V3.barrasCine(k)
        else
            local w = 150
            color(C.negro, 0.75); lg.rectangle("fill", (W - w) / 2, H - 29, w, 19)
            color((r.fase >= 3) and C.rojo or C.cian); lg.rectangle("line", (W - w) / 2 + 0.5, H - 28.5, w - 1, 18)
            textoCentro("REY DEL FIN  FASE " .. r.fase .. "/3", H - 26, 1, (r.fase >= 3) and C.rojo or C.cian)
            color(C.oscuro); lg.rectangle("fill", (W - w) / 2 + 5, H - 18, w - 10, 4)
            color(C.rojo); lg.rectangle("fill", (W - w) / 2 + 5, H - 18, floor((w - 10) * max(0, r.hp) / r.max), 4)
            color(C.blanco, 0.6); lg.rectangle("fill", (W - w) / 2 + 5 + floor((w - 10) * 0.66), H - 18, 1, 4); lg.rectangle("fill", (W - w) / 2 + 5 + floor((w - 10) * 0.33), H - 18, 1, 4)
        end
    end
    local ft = GD.faseTxt
    if ft then
        local k = min(1, (2 - ft.t) * 4, ft.t * 3)
        color(C.negro, 0.6 * k); lg.rectangle("fill", 0, 52, W, 26)
        textoCentro(ft.txt, 58, 2, (floor(tiempo * 8) % 2 == 0) and C.rojo or C.amarillo, k)
        Taller.V3.barrasCine(k)
    end
    local F = GD.fin
    if F then   -- escena de VICTORIA
        local k = min(1, (10 - F.t) * 3)
        Taller.V3.barrasCine(min(1, k, F.t))
        color(C.negro, 0.78 * k); lg.rectangle("fill", 6, 34, W - 12, 128)
        color(C.amarillo, k); lg.rectangle("line", 6.5, 34.5, W - 13, 127)
        textoArcoiris("CONQUISTASTE LA", 40, 1, true)
        textoArcoiris("GALAXIA DOOMSDAY!", 50, 2, true)
        textoCentro("EL REY DEL FIN FUE VENCIDO" .. ((F.nivel > 1) and (": NIVEL " .. F.nivel) or ""), 68, 1, C.cian)
        textoCentro("+$" .. F.premio, 78, 2, C.amarillo)
        textoCentro("+" .. F.ds .. " DOOMSITA  +10 GEMAS  +10 LLAVES", 94, 1, C.rosa)
        local y = 104
        for q = 1, #F.nuevos do
            textoCentro("PREMIO EXCLUSIVO: " .. F.nuevos[q] .. "!", y, 1, (floor(tiempo * 6 + q) % 2 == 0) and C.rojo or C.naranja)
            y = y + 8
        end
        textoCentro("MEDALLA: CONQUISTASTE LA GALAXIA DOOMSDAY", y + 2, 1, C.amarillo)
        textoCentro("EN EL MAPA YA ESTA EL PORTAL AL NIVEL " .. (F.nivel + 1), y + 14, 1, C.blanco)
        textoCentro("O VUELVE A CASA CUANDO QUIERAS", y + 22, 1, C.gris)
    end
end

-- ---------------------------------------------------------------- cada cuadro: escenas de cine, fases y victoria
Taller.GD.updBase = love.update
function love.update(dt)
    Taller.GD.updBase(dt)
    local GD = Taller.GD
    local c = GD.cine
    if c then
        if G.estado == "mapa" then
            c.t = c.t + min(dt, 0.05)
            if not c.hecho and c.t >= c.cambio then
                c.hecho = true
                if c.modo == "entrar" then GD.entrar()
                elseif c.modo == "salir" then GD.salir()
                elseif c.modo == "nivel" then GD.otraVez() end
                G.flash = 0.6
            end
            if c.t >= c.fin then GD.cine = nil end
        elseif G.estado ~= "pausa" then
            GD.cine = nil
        end
    end
    if G.estado == "mina" then
        local ft = GD.faseTxt
        if ft then ft.t = ft.t - min(dt, 0.05); if ft.t <= 0 then GD.faseTxt = nil end end
        local F = GD.fin
        if F then
            F.t = F.t - min(dt, 0.05)
            F.fuego = F.fuego - dt
            if F.fuego <= 0 and j then   -- fuegos artificiales
                F.fuego = 0.35
                chispazo(j.x + 3 + rnd(-70, 70), G.camY + rnd(30, 110), 12, ARCOIRIS)
            end
            if F.t <= 0 then GD.fin = nil end
        end
    end
end

-- ---------------------------------------------------------------- la musica: en la GALAXIA DOOMSDAY suena la del Doomsday
-- (y la del jefe con el REY DEL FIN), menos en el menu
Taller.GD.musQuiereBase = DMus.quiere
function DMus.quiere()
    local GD = Taller.GD
    local q = GD.musQuiereBase()
    if not GD.activo then return q end
    if (GD.rey and G.estado == "mina") or q == DMus.jefe then return DMus.jefe end
    return DMus.doom
end
Taller.GD.musPausaBase = DMus.pausado
function DMus.pausado()
    if not Taller.GD.activo then return Taller.GD.musPausaBase() end
    if G.estado == "pausa" then return "pausa" end
    if G.estado == "titulo" or G.estado == "medallas" then return "menu" end
    return nil
end

-- ---------------------------------------------------------------- premios exclusivos: no se venden, se ganan
Taller.GD.infoBase = S.info
function S.info(tab, i)
    if tab == "ESTILO" then
        local e = ESTILO[i]
        if e and e.gd and not save.estilos[i] then return "GANALA", nil, e.txt, nil end
    end
    return Taller.GD.infoBase(tab, i)
end
Taller.GD.comprarBase = S.comprar
function S.comprar(tab, i)
    local t, k = tab or S.TABS[G.menu.tab], i or G.menu.tienda
    local e = (t == "ESTILO") and ESTILO[k]
    if e and e.gd and not save.estilos[k] then
        sonar(SFX.no)
        avisar("NO SE VENDE: SE GANA CONQUISTANDO LA GALAXIA DOOMSDAY" .. ((e.gd > 1) and (" EN EL NIVEL " .. e.gd) or ""), C.rojo, 2.5)
        return
    end
    return Taller.GD.comprarBase(tab, i)
end
-- CORONA DEL CONQUISTADOR: la corona del rey, dorada con joyas
Taller.GD.gorroBase = Corr.dibGorro
function Corr.dibGorro(x, y, mira)
    local e = ESTILO[save.gorro or 0]
    if not (e and e.id == "gdcorona") then return Taller.GD.gorroBase(x, y, mira) end
    local G2, px = Taller.V3.G, Taller.V3.gpx
    G2.hx, G2.top, G2.f = x + 1, y - 2, (mira > 0) and 1 or -1
    px(-1, -1, 6, 2, C.amarillo)
    px(-1, -3, 1, 2, C.amarillo); px(1, -4, 2, 3, C.amarillo); px(4, -3, 1, 2, C.amarillo)
    px(1, -1, 2, 1, C.rojo, 0.7 + 0.3 * sin(tiempo * 6))
    px(-1, -1, 1, 1, C.morado); px(4, -1, 1, 1, C.cian)
end

-- en el menu: si estas en la GALAXIA DOOMSDAY
Taller.GD.tabBase = Dib.tabJugar
function Dib.tabJugar(...)
    local GD = Taller.GD
    local sec = save.sector
    if GD.activo and GD.otro then save.sector = GD.otro.sector end   -- el menu muestra tu sector de siempre
    local ok, err = pcall(GD.tabBase, ...)
    save.sector = sec
    if not ok then error(err) end
    local d = GD.datos()
    if d.dentro then textoCentro("ESTAS EN LA GALAXIA DOOMSDAY: " .. d.sector .. "/" .. GD.SECTORES, 58, 1, (floor(tiempo * 2) % 2 == 0) and C.rojo or C.rosa)
    elseif d.ganado > 0 then textoCentro("CONQUISTASTE LA GALAXIA DOOMSDAY X" .. d.ganado, 58, 1, C.amarillo) end
end

-- ---------------------------------------------------------------- QUE HAY DE NUEVO? (3.1)
function Taller.GD.iconoPortal(x, y)   -- el portal chiquito de la ventana de novedades
    local lg = love.graphics
    color(Taller.GD.MORADO_OSC); lg.circle("fill", x, y, 5)
    color(C.rojo); lg.circle("line", x, y, 5.5)
    color(C.morado); lg.circle("line", x, y, 3.5 + sin(tiempo * 3) * 0.5)
    color(C.rosa); lg.rectangle("fill", floor(x + cos(tiempo * 2.5) * 5), floor(y + sin(tiempo * 2.5) * 5), 1, 1)
    color(C.amarillo); lg.rectangle("fill", x - 1, y - 1, 2, 2)
end
for k, it in ipairs({
    {v = 17, col = C.rojo,     t = "3.1: LA GALAXIA DOOMSDAY!", d = "UN MUNDO APARTE CON PORTAL, 4 SECTORES Y BATALLA FINAL",
        i = function(x, y) texto("3.1", x - 6, y - 2, 1, (floor(tiempo * 4) % 2 == 0) and C.rojo or C.amarillo) end},
    {v = 17, col = C.rosa,     t = "PORTAL DOOMSDAY",           d = "EN EL MAPA. SE ABRE UNA VEZ CON 15 DOOMSITA. VUELVES CUANDO QUIERAS",
        i = function(x, y) Taller.GD.iconoPortal(x, y) end},
    {v = 17, col = C.rojo,     t = "4 SECTORES DOOMSDAY",       d = "CIELO ROJO Y ESTRELLAS QUE CAEN. CADA SECTOR ES MAS DIFICIL",
        i = function(x, y) color(Taller.GD.CIELO); love.graphics.rectangle("fill", x - 6, y - 6, 13, 13); local p = (tiempo * 0.8) % 1
            color(C.rosa, 0.6); love.graphics.rectangle("fill", x - 5 + p * 8, y - 5 + p * 8, 2, 1); color(C.blanco); love.graphics.rectangle("fill", x - 3 + p * 8, y - 4 + p * 8, 1, 1) end},
    {v = 17, col = {1, 0.38, 0.52}, t = "4 PLANETAS NUEVOS",    d = "CENIZA, MAGMA NEGRO, CRISTAL ROJO Y CORONA DEL FIN",
        i = function(x, y) Dib.planeta(x, y, 5, 21 + floor(tiempo) % 4) end},
    {v = 17, col = C.rosa,     t = "4 MINERALES DOOMSDAY",      d = "ASCUA, OBSIDIANA, CARMESITA Y REALITA. VALEN MUCHISIMO",
        i = function(x, y) color(MIN[21 + floor(tiempo * 2) % 4].col); love.graphics.polygon("fill", x, y - 4, x + 4, y, x, y + 4, x - 4, y) end},
    {v = 17, col = C.morado,   t = "ESBIRROS DEL REY",          d = "EN LA MINA Y EN LOS VIAJES, CON METEOROS Y GOTAS DE MAGMA",
        i = function(x, y) Taller.GD.dibEsbirro(x, y + 1, 0.8, false) end},
    {v = 17, col = C.cian,     t = "CASTILLO DEL REY DEL FIN",  d = "LA BATALLA FINAL: 3 FASES, LLUVIA DEL FIN, EMBESTIDAS Y ONDAS",
        i = function(x, y) Taller.V3.dibRey(x, y + 1, 0.4) end},
    {v = 17, col = C.amarillo, t = "PREMIOS DEL CONQUISTADOR",  d = "PINTURA, CORONA Y ESTELA DEL FIN, Y UNA MEDALLA NUEVA",
        i = function(x, y) color(C.amarillo); love.graphics.rectangle("fill", x - 3, y, 7, 2); love.graphics.rectangle("fill", x - 3, y - 2, 1, 2)
            love.graphics.rectangle("fill", x, y - 3, 1, 3); love.graphics.rectangle("fill", x + 3, y - 2, 1, 2); color(C.rojo); love.graphics.rectangle("fill", x, y, 1, 1) end},
    {v = 17, col = C.naranja,  t = "OTRA VEZ, MAS DIFICIL",     d = "AL GANAR SE ABRE EL NIVEL 2, 3... CON MAS PREMIOS",
        i = function(x, y) texto("NV2", x - 6, y - 2, 1, C.naranja) end},
}) do table.insert(Taller.NV.LISTA, k, it) end
-- (galaxia doom) fin
-- =====================================================================
-- (texturas) (idea de Maximo) TEXTURAS NUEVAS EN LA MINA
--   Todo se pinta UNA sola vez en el atlas de la mina (crearAtlas llama a Taller.TEX.final y a
--   Taller.TEX.capas): motitas claras y oscuras, terroncitos con luz y sombra, grietas con su orilla
--   clara, capas en el fondo de las cuevas, minerales con orilla de luz y un detalle propio en cada
--   planeta de la GALAXIA DOOMSDAY. En la mina cada lugar elige su dibujo con un numero fijo (antes
--   salian diagonales) y en 4 de cada 31 lugares sale una calcomania transparente.
--   El robot tiene un brillo arriba y 2 remaches. Nada nuevo se calcula en cada cuadro.
--   Todo vive en Taller.TEX (el archivo ya tiene casi 200 variables locales).
-- =====================================================================
Taller.TEX = {NDECAL = 4, QD = nil, CAPAS = {2, 5},
    CENIZA = {0.82, 0.78, 0.8}, MAGMA = {1, 0.4, 0.08}, MAGMA2 = {1, 0.78, 0.3}, CRISTAL = {1, 0.62, 0.72}, ORO = {1, 0.82, 0.3},
    NEGRO = {0, 0, 0}, BLANCO = {1, 1, 1}}
function Taller.TEX.h(x, y, s)   -- un numero fijo de 0 a 1 para cada pixel de cada cuadro (sin azar)
    return ((x * 92821 + y * 68917 + s * 7919 + (x * y + s) % 13 * 331) % 997) / 997
end
-- se llama con cada cuadro del atlas, ya pintado, antes de guardarlo
function Taller.TEX.final(tipo, z, v, P, mi)
    local TX = Taller.TEX
    local A, h = TX.api, TX.h
    if not A then return end
    local multi, esMarca, pon = A.multi, A.esMarca, A.pon
    local s = z * 37 + v * 11 + #tipo * 3 + (mi or 0) * 5   -- la semilla fija de este cuadro
    if tipo == "t" or tipo == "r" or mi then
        -- motitas claras (x1.14) y oscuras (x0.8) sobre lo que ya esta (al mineral no lo tocan)
        for y = 0, 7 do for x = 0, 7 do
            if not esMarca(x, y) then
                local n = h(x, y, s)
                if n < 0.06 then multi(x, y, 1.14) elseif n > 0.93 then multi(x, y, 0.8) end
            end
        end end
    end
    if tipo == "t" and v == 2 then   -- un terroncito: luz arriba a la izquierda, sombra abajo a la derecha
        local x, y = 1 + floor(h(3, 5, s) * 4), 1 + floor(h(5, 3, s) * 4)
        multi(x, y, 1.25); multi(x + 1, y, 1.12); multi(x, y + 1, 1.08)
        multi(x + 2, y + 1, 0.78); multi(x + 1, y + 2, 0.72); multi(x + 2, y + 2, 0.66)
    elseif tipo == "r" and v == 3 then   -- grieta: raya oscura (x0.55) con su orilla clara (x1.18) abajo
        local y = 2 + floor(h(2, 6, s) * 3)
        for x = 1, 6 do
            local yy = y + ((x % 3 == 0) and 1 or 0)
            multi(x, yy, 0.55); multi(x, yy + 1, 1.18)
        end
    elseif tipo == "hueco" then   -- fondo de la cueva: capas con huequitos y alguna piedrita
        for _, y in ipairs(TX.CAPAS) do
            for x = 0, 7 do if h(x, y, s) > 0.3 then multi(x, y, 0.86) end end
        end
        if v == 1 then
            local x = 1 + floor(h(1, 1, s) * 5)
            multi(x, 6, 1.35); multi(x + 1, 6, 1.15); multi(x, 7, 0.7); multi(x + 1, 7, 0.62)
        end
    end
    if mi then   -- el mineral se ve "salido": orilla de luz arriba
        for y = 7, 1, -1 do for x = 0, 7 do
            if esMarca(x, y) and not esMarca(x, y - 1) then multi(x, y, 1.15) end
        end end
    end
    -- los planetas de la GALAXIA DOOMSDAY tienen su detalle propio
    local k = P.gd
    if k and (tipo == "t" or tipo == "r" or tipo == "hueco") then
        local x, y = floor(h(7, 1, s) * 7), floor(h(1, 7, s) * 7)
        local roca = tipo ~= "hueco"
        if k == 1 then   -- CENIZA: copos de ceniza
            pon(x, y, TX.CENIZA, roca and 1 or 0.6)
            if roca then pon((x + 4) % 8, (y + 3) % 8, TX.CENIZA, 0.85) end
        elseif k == 2 then   -- MAGMA NEGRO: una venita de magma que brilla
            if roca and v == 1 then
                for q = 0, 2 do pon(min(7, x + q), min(7, y + q % 2), (q == 1) and TX.MAGMA2 or TX.MAGMA) end
            elseif not roca then pon(x, y, TX.MAGMA, 0.55) end
        elseif k == 3 then   -- CRISTAL ROJO: una astillita de cristal
            pon(x, y, TX.CRISTAL); pon(x, min(7, y + 1), TX.CRISTAL, 0.6)
            if roca then pon(min(7, x + 1), min(7, y + 1), TX.CRISTAL, 0.8) end
        elseif k == 4 then   -- CORONA DEL FIN: pepitas de oro
            if roca then pon(x, y, TX.ORO); pon(min(7, x + 1), y, TX.ORO, 0.7) end
        elseif k == 5 and roca and v == 2 then   -- TRONO: una runa morada
            pon(x, y, P.borde, 0.8); pon(x, min(7, y + 1), P.borde, 0.8); pon(min(7, x + 1), min(7, y + 1), P.borde, 0.8)
        end
    end
end
-- calcomanias transparentes (negro y blanco con alfa: sirven en todos los planetas)
function Taller.TEX.capas(capa, limpiar, base)
    local TX = Taller.TEX
    local pon, N, B = TX.api.pon, TX.NEGRO, TX.BLANCO
    TX.QD = {}
    limpiar()   -- 1: grieta
    for _, p in ipairs({{1, 2}, {2, 3}, {3, 3}, {4, 4}, {5, 4}, {6, 5}}) do pon(p[1], p[2], N, 1, 0.42); pon(p[1], p[2] + 1, B, 1, 0.16) end
    TX.QD[1] = capa(base)
    limpiar()   -- 2: piedritas con luz y sombra
    for _, p in ipairs({{1, 5}, {5, 1}, {4, 5}}) do
        pon(p[1], p[2], B, 1, 0.3); pon(p[1] + 1, p[2], B, 1, 0.12); pon(p[1], p[2] + 1, N, 1, 0.2); pon(p[1] + 1, p[2] + 1, N, 1, 0.38)
    end
    TX.QD[2] = capa(base + 1)
    limpiar()   -- 3: fosil (un caracolito muy suave)
    for _, p in ipairs({{3, 2}, {4, 2}, {5, 3}, {5, 4}, {4, 5}, {3, 5}, {2, 4}, {2, 3}, {4, 3}, {4, 4}}) do pon(p[1], p[2], B, 1, 0.22) end
    TX.QD[3] = capa(base + 2)
    limpiar()   -- 4: vetas (capas de la roca)
    for x = 0, 7 do
        if x ~= 3 then pon(x, 2, N, 1, 0.18) end
        if x ~= 0 and x ~= 6 then pon(x, 6, B, 1, 0.1) end
    end
    TX.QD[4] = capa(base + 3)
end
-- el robot: un brillo arriba a la izquierda y 2 remaches en el pecho
function Taller.TEX.robot(id, lleno)
    local function k(c, r, f)
        if lleno[r] and lleno[r][c] then
            local cr, cg, cb, ca = id:getPixel(c, r)
            id:setPixel(c, r, min(1, cr * f), min(1, cg * f), min(1, cb * f), ca)
        end
    end
    k(3, 2, 1.18); k(4, 2, 1.08); k(3, 5, 0.68); k(5, 5, 0.68)
end
-- (texturas) fin

-- =====================================================================
-- (logros) (idea de Maximo) LOGROS: GANA PUNTOS MAXIMOT
--   El modulo comun es logros.lua (el mismo en todos los juegos). Aqui esta la lista de
--   Minero Galactico y donde se ganan. Las MEDALLAS siguen igual; las que tambien son logro
--   dan su cartel de logro en vez del aviso viejo (sin aviso doble).
--   Todo vive en Taller.LG y Taller.LGX (el archivo ya tiene casi 200 variables locales).
-- =====================================================================
Taller.LGX = {}
Taller.LGX.LISTA = {
    -- cavar
    {id = "primer_picazo",  nombre = "PRIMER PICAZO",       txt = "CAVA TU PRIMER BLOQUE",            pts = 10,  cuenta = "cavar", meta = 1},
    {id = "cavar_1000",     nombre = "TOPO ESPACIAL",       txt = "CAVA 1000 BLOQUES",                pts = 25,  cuenta = "cavar", meta = 1000},
    {id = "cavar_10000",    nombre = "TALADRO INCANSABLE",  txt = "CAVA 10000 BLOQUES",               pts = 50,  cuenta = "cavar", meta = 10000},
    {id = "primer_mineral", nombre = "PRIMER TESORO",       txt = "SACA TU PRIMER MINERAL",           pts = 10},
    {id = "gema",           nombre = "GEMA RARA",           txt = "ENCUENTRA UNA GEMA RARA",          pts = 10},
    {id = "nucleo",         nombre = "CORAZON DE PLANETA",  txt = "ROMPE EL NUCLEO DE UN PLANETA",    pts = 25},
    -- dinero
    {id = "venta",          nombre = "PRIMERA VENTA",       txt = "VENDE MINERALES EN TU NAVE",       pts = 10},
    {id = "total_1m",       nombre = "MILLONARIO",          txt = "GANA $1000000 EN TOTAL",           pts = 50,  meta = 1000000},
    -- viajes y sectores
    {id = "viaje",          nombre = "PRIMER VIAJE",        txt = "VIAJA A OTRO PLANETA",             pts = 10},
    {id = "s10",            nombre = "SECTOR 10",           txt = "LLEGA AL SECTOR 10",               pts = 50},
    {id = "tipos",          nombre = "EXPLORADOR TOTAL",    txt = "VISITA LOS 20 TIPOS DE PLANETA",   pts = 100},
    {id = "galaxia",        nombre = "OTRA GALAXIA",        txt = "CRUZA EL AGUJERO NEGRO",           pts = 50},
    -- naves y jefes
    {id = "naves_100",      nombre = "PILOTO AS",           txt = "DERRIBA 100 NAVES ENEMIGAS",       pts = 25,  cuenta = "naves", meta = 100},
    {id = "jefe",           nombre = "CAZAJEFES",           txt = "VENCE A UN JEFE DEL PORTAL",       pts = 25},
    {id = "robot",          nombre = "ROBOT ANTIGUO",       txt = "VENCE AL ROBOT EXCAVADOR",         pts = 50},
    -- cofres, cometas y corrupcion
    {id = "legendario",     nombre = "COFRE LEGENDARIO",    txt = "ABRE UN COFRE LEGENDARIO",         pts = 50},
    {id = "cometa",         nombre = "CAZACOMETAS",         txt = "MINA UN COMETA",                   pts = 25},
    {id = "curar",          nombre = "DOCTOR DE PLANETAS",  txt = "CURA UN PLANETA CORRUPTO",         pts = 25},
    -- DOOMSDAY (3.0)
    {id = "doomsday",       nombre = "SOBREVIVIENTE",       txt = "SOBREVIVE A UN DOOMSDAY",          pts = 25},
    {id = "rey_fin",        nombre = "REY DESTRONADO",      txt = "VENCE AL REY DEL FIN EN DOOMSDAY", pts = 50},
    {id = "gusano",         nombre = "ROMPEGUSANOS",        txt = "VENCE A UN GUSANO DE ROCA",        pts = 25},
    -- GALAXIA DOOMSDAY (3.1)
    {id = "gd_portal",      nombre = "PORTAL ABIERTO",      txt = "ABRE EL PORTAL DOOMSDAY",          pts = 25},
    {id = "gd_ceniza",      nombre = "LLUVIA DE CENIZA",    txt = "ATERRIZA EN EL PLANETA CENIZA",    pts = 10},
    {id = "gd_magma",       nombre = "MAGMA NEGRO",         txt = "ATERRIZA EN MAGMA NEGRO",          pts = 25},
    {id = "gd_cristal",     nombre = "CRISTAL ROJO",        txt = "ATERRIZA EN CRISTAL ROJO",         pts = 25},
    {id = "gd_corona",      nombre = "CORONA DEL FIN",      txt = "ATERRIZA EN CORONA DEL FIN",       pts = 50},
    {id = "gd_ascua",       nombre = "ASCUA",               txt = "SACA UNA ASCUA",                   pts = 10},
    {id = "gd_obsidiana",   nombre = "OBSIDIANA",           txt = "SACA UNA OBSIDIANA",               pts = 25},
    {id = "gd_carmesita",   nombre = "CARMESITA",           txt = "SACA UNA CARMESITA",               pts = 25},
    {id = "gd_realita",     nombre = "REALITA",             txt = "SACA UNA REALITA",                 pts = 50},
    {id = "gd_rey",         nombre = "CONQUISTADOR",        txt = "VENCE AL REY EN SU CASTILLO",      pts = 100},
    {id = "gd_nivel2",      nombre = "REY DEL NIVEL 2",     txt = "CONQUISTA EL NIVEL 2 DOOMSDAY",    pts = 100},
    -- secretos (salen como ??? hasta que los ganas)
    {id = "rescate",        nombre = "AL RESCATE",          txt = "UN DRON TE RESCATO",               pts = 10,  secreto = true},
    {id = "halley",         nombre = "NUCLEO DEL HALLEY",   txt = "ROMPE EL NUCLEO DEL HALLEY",       pts = 50,  secreto = true},
    {id = "boom",           nombre = "POR UN PELO",         txt = "ESCAPA DE UN PLANETA QUE EXPLOTA", pts = 25,  secreto = true},
    -- (4.0) la FORJA, el COBRE ESPECIAL y el CHOQUE DE PLANETAS (al final: los logros de antes no se mueven)
    {id = "cobre_1",        nombre = "COBRE ESPECIAL",      txt = "SACA TU PRIMER COBRE ESPECIAL",    pts = 10},
    {id = "forja_1",        nombre = "HERRERO",             txt = "FABRICA ALGO EN LA FORJA",         pts = 10,  meta = 1},
    {id = "forja_10",       nombre = "MAESTRO HERRERO",     txt = "FABRICA 10 COSAS EN LA FORJA",     pts = 25,  meta = 10},
    {id = "taladro_ds",     nombre = "TALADRO DOOMSITA",    txt = "FABRICA EL TALADRO DOOMSITA",      pts = 50},
    {id = "choque",         nombre = "CHOQUE DE PLANETAS",  txt = "MIRA CHOCAR LOS PLANETAS",         pts = 25},
    {id = "cofre_ds",       nombre = "COFRE DEL FIN",       txt = "ABRE UN COFRE DOOMSITA",           pts = 50},
    {id = "golem",          nombre = "ROMPEGOLEMS",         txt = "VENCE A UN GOLEM DE COBRE",        pts = 25,  secreto = true},
}
-- las MEDALLAS que tambien son logro (medalla -> logro)
Taller.LGX.MED = {gema = "gema", nucleo = "nucleo", venta = "venta", viaje = "viaje", s10 = "s10", tipos = "tipos",
    galaxia = "galaxia", jefe = "jefe", legendario = "legendario", cometa = "cometa", curar = "curar",
    doomsday = "doomsday", gusano = "gusano", galaxiadoom = "gd_rey", halley = "halley", boom = "boom"}
Taller.LGX.GDPLAN = {"gd_ceniza", "gd_magma", "gd_cristal", "gd_corona"}          -- planetas 21 a 24
Taller.LGX.GDMIN = {"gd_ascua", "gd_obsidiana", "gd_carmesita", "gd_realita"}     -- minerales 21 a 24
-- la llama medalla(): true si la medalla tambien es logro nuevo (entonces no sale el aviso viejo)
function Taller.LGX.medalla(id)
    local lid = Taller.LGX.MED[id]
    if not lid or not Taller.LG then return false end
    return Taller.LG.ganar(lid)
end
-- cada bloque que se cava (lo llama sacarCuadro)
function Taller.LGX.cavo(ch)
    if Taller.LG then Taller.LG.sumar("cavar", 1) end
end
-- cada mineral que entra a la bodega (lo llama sacarCuadro)
function Taller.LGX.mineral(k)
    local LG = Taller.LG
    if not LG then return end
    LG.ganar("primer_mineral")
    local id = Taller.LGX.GDMIN[k - 20]
    if id then LG.ganar(id) end
end
-- cada nave enemiga derribada en los viajes (lo llama matarEnemigo)
function Taller.LGX.nave()
    if Taller.LG then Taller.LG.sumar("naves", 1) end
end
-- el REY DEL FIN del DOOMSDAY (3.0): vencerlo termina el DOOMSDAY con "vencio"
Taller.LGX.ddBase = Taller.V3.terminarDD
function Taller.V3.terminarDD(modo)
    Taller.LGX.ddBase(modo)
    if modo == "vencio" and Taller.LG then Taller.LG.ganar("rey_fin") end
end
-- cada medio segundo: las medallas y los contadores que el juego ya guarda
function Taller.LGX.revisar()
    local LG = Taller.LG
    if not save or not save.medallas then return end
    local MED = Taller.LGX.MED
    for i, m in ipairs(MEDALLAS) do
        if save.medallas[i] and MED[m.id] then LG.ganar(MED[m.id]) end
    end
    LG.progreso("total_1m", save.total or 0)
    if (save.robotsVencidos or 0) >= 1 then LG.ganar("robot") end
    local d = Taller.GD.datos()
    if d.abierto then LG.ganar("gd_portal") end
    for k, id in ipairs(Taller.LGX.GDPLAN) do if save.tipos[20 + k] then LG.ganar(id) end end
    for k, id in ipairs(Taller.LGX.GDMIN) do
        if (save.carga[20 + k] or 0) > 0 or ((save.almacen or {})[20 + k] or 0) > 0 then LG.ganar(id) end
    end
    if (d.ganado or 0) >= 1 then LG.ganar("gd_rey") end
    if (d.ganado or 0) >= 2 then LG.ganar("gd_nivel2") end
    if G.rescate then LG.ganar("rescate") end
    if Taller.V4 and Taller.V4.revisarLogros then Taller.V4.revisarLogros(LG) end   -- (4.0) la FORJA y el COBRE ESPECIAL
end
-- el fondo de la pantalla de LOGROS: el del menu (nebulosa, estrellas y la nave volando)
function Taller.LGX.fondo()
    color(C.fondo); love.graphics.rectangle("fill", 0, 0, W, H)
    ARTE.fondoEspacio(ARTE.TINTE_MENU, false)
    Dib.estrellas(false)
    Dib.nave(100 + sin(tiempo * 0.7) * 70, 186 + cos(tiempo * 1.3) * 3, save and save.nave or 1, 1, true)
end
Taller.LG = require("logros")
Taller.LG.iniciar({
    juego = "minerogalactico", ancho = W, alto = H,
    lista = Taller.LGX.LISTA,
    fondo = Taller.LGX.fondo,
    actualizarFondo = function(dt) tiempo = tiempo + dt end,   -- la nave del fondo sigue volando
    revisar = Taller.LGX.revisar,
    sonarMenu = function() sonar(SFX.menu) end,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.oscuro, fondo = C.fondo},
})
Taller.LG.enganchar()
-- la opcion LOGROS en AJUSTES (antes de MEDALLAS) y en la PAUSA (antes de MENU PRINCIPAL)
for k, op in ipairs(Lob.AJUSTES) do if op == "MEDALLAS" then table.insert(Lob.AJUSTES, k, "LOGROS"); break end end
table.insert(PAUSA_OPS, #PAUSA_OPS, "LOGROS")
-- QUE HAY DE NUEVO? (version 18)
for k, it in ipairs({
    {v = 18, col = C.amarillo, t = "LOGROS: PUNTOS MAXIMOT",    d = "35 LOGROS CON CARTEL Y PM. LOS VES EN AJUSTES Y EN LA PAUSA",
        i = function(x, y) color(C.amarillo); love.graphics.rectangle("fill", x - 3, y - 4, 7, 4); love.graphics.rectangle("fill", x - 1, y, 3, 2)
            love.graphics.rectangle("fill", x - 2, y + 2, 5, 1); color(C.blanco); love.graphics.rectangle("fill", x - 2, y - 3, 1, 2) end},
    {v = 18, col = C.naranja,  t = "TEXTURAS NUEVAS",           d = "LA MINA TIENE MAS DETALLE: GRIETAS, PIEDRITAS, CAPAS Y FOSILES",
        i = function(x, y) love.graphics.setColor(1, 1, 1); love.graphics.draw(ATLAS, QUAD.r[1][3], x - 4, y - 4) end},
}) do table.insert(Taller.NV.LISTA, k, it) end
-- (logros) fin

-- =====================================================================
-- (4.0) ACTUALIZACION 4.0 (pedido de Maximo: "mejoralo mucho")
--  * DOOMSDAY 2 "CHOQUE DE PLANETAS": el DOOMSDAY empieza y termina con la escena de los planetas
--    que chocan (evento.lua) y el REY DEL FIN ahora es el de la MASCARA DE METAL y traje azul.
--    Mientras dura caen pedazos de planeta ardiendo. El evento es por TIEMPO LIMITADO (hasta el 28 FEB):
--    despues ya no llega el DOOMSDAY ni el CHOQUE DE MUNDOS y el menu dice que termino.
--  * LA FORJA (forja.lua): con DOOMSITA, COBRE ESPECIAL y dinero se fabrican TALADROS, ARMADURAS,
--    MUNICION, BLOQUES y OBJETOS. Se abre en la PAUSA, en AJUSTES, con X en el menu, en la tienda y en la nave.
--  * COBRE ESPECIAL: mineral nuevo (rosa con venas turquesa). Poquito en los primeros sectores, mas en los
--    planetas de dificultad media y muchisimo en el DOOMSDAY, la GALAXIA DOOMSDAY y el PLANETA DOOMSDAY.
--  * BLOQUES como en los juegos de bloques: ESCALERA (subes sin gasolina), ANTORCHA (alumbra),
--    SOPORTE (te cubre de meteoritos y derrumbes) y BLOQUE DE COBRE (una plataforma para pararte).
--    ARRIBA + Y pone el bloque, ABAJO + Y cambia de bloque.
--  * COFRES NUEVOS: madera con veta, hierro con remaches, cristal, oro y el COFRE DOOMSITA (sale en el
--    DOOMSDAY). La tapa se abre de verdad. Las texturas se hacen UNA vez al empezar.
--  * GOLEM DE COBRE: enemigo nuevo de los planetas medios. Vencelo con tu arma: suelta COBRE ESPECIAL.
--  * 7 LOGROS nuevos, V4.0 en el menu y optimizado (textos del menu y del mapa sin basura).
-- Todo vive en la tabla Taller.V4 (el archivo ya tiene casi 200 variables locales).
-- =====================================================================
Taller.V4 = {EV = require("evento"), F = require("forja"), CC = {}, tapa = nil, sel = 1, enMina = false,
    COBRE = {1, 0.55, 0.45}, COBRE2 = {0.62, 0.3, 0.22}, VENA = {0.25, 1, 0.85}, COL_DS = {0.7, 0.25, 1},
    BLOQUES = {"escaleras", "antorchas", "soportes", "plataformas"},
    NOMBRE_B = {escaleras = "ESCALERA", antorchas = "ANTORCHA", soportes = "SOPORTE", plataformas = "BLOQUE DE COBRE"},
    LETRA_B = {escaleras = "l", antorchas = "a", soportes = "s"},
    POLVO_C = {{1, 0.55, 0.45}, {0.25, 1, 0.85}, {1, 1, 1}}, FUEGO_DS = {{0.7, 0.25, 1}, {1, 0.4, 0.8}, {1, 1, 1}},
    lluviaN = 0}

-- ---------------------------------------------------------------- textos que no hacen basura en cada cuadro
-- regresa a..b..c, pero solo arma el texto otra vez si algo cambio
function Taller.V4.cat(k, a, b, c)
    local CC = Taller.V4.CC
    local e = CC[k]
    if not e then e = {}; CC[k] = e end
    if e.s and e.a == a and e.b == b and e.c == c then return e.s end
    e.a, e.b, e.c = a, b, c
    e.s = tostring(a) .. ((b ~= nil) and tostring(b) or "") .. ((c ~= nil) and tostring(c) or "")
    return e.s
end

-- ---------------------------------------------------------------- COBRE ESPECIAL y BLOQUE DE COBRE (cuadros nuevos del atlas)
CUADRO.e = {dureza = 2, nec = 2}   -- (4.0) COBRE ESPECIAL (no va a la bodega: lo guarda la FORJA)
CUADRO.f = {dureza = 2, nec = 1}   -- (4.0) BLOQUE DE COBRE (el que pones tu; al cavarlo regresa)
TIPOS[#TIPOS + 1] = "e"            -- al final: los dibujos de antes no se mueven
TIPOS[#TIPOS + 1] = "f"
Taller.V4.DIB_COBRE = {   -- o orilla, c cobre, h brillo, d sombra, t vena turquesa, w vena que brilla
    {"...t....", ".occ.t..", "ohccd.t.", ".odd..t.", "..t..occ", ".t..ohcd", "t....odw", "..t....."},
    {"....t...", "..t.occ.", ".t.ohccd", "..t.odd.", "occ...t.", "hccd..t.", "odd....w", "....t..."},
    {"t.......", ".t..occ.", "..tohccd", "...todd.", ".occ.t..", "ohccd.t.", ".odd...w", "......t."},
}
function Taller.V4.pintar(P, dib, pal, ox, oy)
    for y = 1, #dib do
        local fila = dib[y]
        for x = 1, #fila do
            local c = pal[fila:sub(x, x)]
            if c then P(x - 1 + (ox or 0), y - 1 + (oy or 0), c) end
        end
    end
end
Taller.V4.texFinalBase = Taller.TEX.final
function Taller.TEX.final(tipo, z, v, P, mi)
    Taller.V4.texFinalBase(tipo, z, v, P, mi)
    if tipo ~= "e" and tipo ~= "f" then return end
    local A = Taller.TEX.api
    if not A then return end
    local pon = A.pon
    local cu = Taller.V4.COBRE
    if tipo == "e" then   -- roca del planeta con pepitas de cobre rosa y venas turquesa
        local rc = P.roca
        for y = 0, 7 do for x = 0, 7 do pon(x, y, rc, 0.6 + ((x * 7 + y * 13 + v * 5) % 5) * 0.035) end end
        for x = 0, 6 do pon(x, 0, rc, 0.85); pon(0, x, rc, 0.8) end
        for x = 1, 7 do pon(x, 7, rc, 0.42); pon(7, x, rc, 0.45) end
        local pal = {o = {cu[1] * 0.45, cu[2] * 0.4, cu[3] * 0.4}, c = cu, h = {1, 0.86, 0.78},
            d = {cu[1] * 0.72, cu[2] * 0.62, cu[3] * 0.6}, t = Taller.V4.VENA, w = {0.85, 1, 1}}
        Taller.V4.pintar(function(x, y, c) pon(x, y, c) end, Taller.V4.DIB_COBRE[v], pal)
    else   -- BLOQUE DE COBRE: placa con orilla de luz, sombra y 4 remaches
        for y = 0, 7 do for x = 0, 7 do pon(x, y, cu, 0.72 + ((x + y * 3 + v) % 3) * 0.04) end end
        for k = 0, 7 do pon(k, 0, cu, 1); pon(0, k, cu, 0.95); pon(k, 7, cu, 0.42); pon(7, k, cu, 0.48) end
        for k = 2, 5 do pon(k, 3 + (v % 2), Taller.V4.VENA, 0.75) end
        for _, p in ipairs({{1, 1}, {6, 1}, {1, 6}, {6, 6}}) do pon(p[1], p[2], {1, 0.92, 0.85}) end
    end
end

-- ---------------------------------------------------------------- el COBRE ESPECIAL se siembra en la roca
Taller.V4.genBase = Mina.generar
function Mina.generar(nodo)
    local m = Taller.V4.genBase(nodo)
    if m and m.mapa then Taller.V4.sembrar(m, nodo) end
    return m
end
function Taller.V4.probCobre(nodo)
    local P = PLANETAS[nodo.pt]
    local sec = save.sector
    local prob
    if (P and P.gd) or nodo.doom then prob = 0.022              -- GALAXIA DOOMSDAY y PLANETA DOOMSDAY: muchisimo
    elseif sec <= 1 then prob = 0.0025                         -- al principio casi no hay
    elseif sec <= 6 then prob = 0.009                          -- dificultad media: aqui sale mas
    else prob = 0.006 end
    if nodo.cometa then prob = prob * 0.5 end
    return prob
end
function Taller.V4.sembrar(m, nodo)
    local prob = Taller.V4.probCobre(nodo)
    local g = love.math.newRandomGenerator((nodo.semilla or 1) + 4040)
    local n = 0
    for r = SUP + 4, m.prof - 5 do
        local fila = m.mapa[r]
        for c = 1, COLS do
            local ch = fila[c]
            if (ch == "t" or ch == "r" or ch == "p") and g:random() < prob then
                fila[c] = "e"; n = n + 1
                local c2 = c % COLS + 1
                local ch2 = fila[c2]
                if g:random() < 0.5 and (ch2 == "t" or ch2 == "r" or ch2 == "p") then fila[c2] = "e"; n = n + 1 end
            end
        end
    end
    m.cobreN = n
end
-- pone vetas de cobre cerca del robot (al empezar el DOOMSDAY)
function Taller.V4.vetasCerca(n)
    if not mina or not j then return 0 end
    local c0, r0 = floor((j.x + 3) / T) + 1, floor((j.y + 3) / T) + 1
    local puestas = 0
    for k = 1, n * 8 do
        if puestas >= n then break end
        local c, r = (c0 + rnd(-8, 8) - 1) % COLS + 1, r0 + rnd(-3, 9)
        if r > SUP + 1 and r < mina.prof - 2 then
            local ch = mina.mapa[r][c]
            if ch == "t" or ch == "r" or ch == "p" or ch == "d" then mina.mapa[r][c] = "e"; puestas = puestas + 1 end
        end
    end
    return puestas
end

-- ---------------------------------------------------------------- cavar COBRE ESPECIAL y el BLOQUE DE COBRE
Taller.V4.sacarBase = sacarCuadro
sacarCuadro = function(c, r, porDinamita)
    local ch = mina and letra(c, r)
    Taller.V4.sacarBase(c, r, porDinamita)
    if ch == "e" then Taller.V4.ganarCobre(((c - 1) % COLS) * T + 4, (r - 1) * T + 4)
    elseif ch == "f" then Taller.V4.F.devolver("plataformas", 1) end
end
function Taller.V4.ganarCobre(cx, cy)
    local V4 = Taller.V4
    local n = 1
    if Taller.V3.DD then n = n + 1 end                                  -- en el DOOMSDAY sale doble
    if rnd() * 100 < valorDe("suerte") then n = n + 1 end               -- la SUERTE tambien cuenta
    V4.F.agregar("cobreesp", n)
    flotar(V4.cat("cobreTxt", "+", n, " COBRE ESP"), cx - 22, cy - 6, V4.COBRE)
    chispazo(cx, cy, 10, V4.POLVO_C)
    sonar(SFX.raro)
    if Taller.LG then Taller.LG.ganar("cobre_1") end
end

-- ---------------------------------------------------------------- los taladros de la FORJA (al final de la lista: las partidas no se mueven)
PUNTAS[#PUNTAS + 1] = {id = "cobre_esp", nombre = "TALADRO DE COBRE", forja = true, col = {1, 0.55, 0.45},
    txt = "FORJA: 50% MAS RAPIDO, IMAN Y +1 DE FUERZA"}
PUNTAS[#PUNTAS + 1] = {id = "doomsita_f", nombre = "TALADRO DOOMSITA", forja = true, col = {0.75, 0.25, 1},
    txt = "FORJA: TODOS LOS PODERES, +4 FUERZA Y RAPIDISIMO"}
RAPIDEZ_PUNTA.cobre_esp, FUERZA_PUNTA.cobre_esp = 0.5, 1
RAPIDEZ_PUNTA.doomsita_f, FUERZA_PUNTA.doomsita_f = 0.15, 4
PODERES.iman.cobre_esp = true
for _, t in pairs(PODERES) do t.doomsita_f = true end
Taller.V4.infoBase = S.info
function S.info(tab, i)
    if tab == "PUNTAS" then
        local p = PUNTAS[i]
        if p and p.forja and not save.puntas[p.id] then return "FORJA", nil, p.txt .. ". SE HACE EN LA FORJA", nil end
    end
    return Taller.V4.infoBase(tab, i)
end
Taller.V4.comprarBase = S.comprar
function S.comprar(tab, i)
    local t = tab or S.TABS[G.menu.tab]
    local k = i or G.menu.tienda
    if t == "PUNTAS" and PUNTAS[k] and PUNTAS[k].forja and not save.puntas[PUNTAS[k].id] then
        sonar(SFX.no)
        avisar("ESA NO SE VENDE: SE FABRICA EN LA FORJA. BOTON X", C.naranja, 2.5)
        return
    end
    return Taller.V4.comprarBase(tab, i)
end

-- ---------------------------------------------------------------- ARMADURAS, BOTAS y BOMBA DE CHOQUE
Taller.V4.danarBase = danar
danar = function(n, txt)
    local F = Taller.V4.F
    if txt == "PUM! CAISTE MUY FUERTE" and F.tiene("botas") then return end   -- las BOTAS DE COBRE
    if F.tiene("armadura_ds") then n = max(1, floor(n * 0.65 + 0.5))
    elseif F.tiene("armadura_cobre") then n = max(1, floor(n * 0.85 + 0.5)) end
    Taller.V4.danarBase(n, txt)
    Taller.V4.revisarBomba()
end
function Taller.V4.revisarBomba()
    local F = Taller.V4.F
    if not mina or not j or G.rescate or j.vida <= 0 then return end
    if F.cantidad("bomba_choque") <= 0 then return end
    local tope = valorDe("blindaje")
    if j.vida >= tope * 0.3 then return end
    F.usar("bomba_choque", 1)
    local x, y = j.x + 3, j.y + 3.5
    j.vida = min(tope, j.vida + floor(tope * 0.4))
    j.inv = 2
    for i = #mina.bichos, 1, -1 do
        local b = mina.bichos[i]
        if abs(Taller.V3.dxW(b.x + 3, x)) < 48 and abs(b.y + 3 - y) < 48 then chispazo(b.x + 3, b.y + 3, 6, Taller.V4.FUEGO_DS); quitar(mina.bichos, i) end
    end
    Taller.V4.danarGolems(x, y, 48, 48, 12)
    local V = Taller.V3
    V.vaciar(V.bolas); V.vaciar(V.met)
    if Taller.GD and Taller.GD.balas then V.vaciar(Taller.GD.balas) end
    G.flash = 0.5; G.temblor = max(G.temblor, 0.4)
    chispazo(x, y, 30, Taller.V4.FUEGO_DS)
    sonar(SFX.boom)
    avisar("BOMBA DE CHOQUE! TE SALVO DE LOS ENEMIGOS", C.rosa, 2.5)
end

-- ---------------------------------------------------------------- MUNICION DE COBRE (el arma del robot pega mas)
Taller.V4.pegarBase = Taller.AR.pegar
function Taller.AR.pegar(x, y, rx, ry, dmg)
    local V4 = Taller.V4
    if V4.F.cantidad("municion_cobre") > 0 then dmg = dmg * 1.6 end
    local alguien = V4.pegarBase(x, y, rx, ry, dmg)
    if V4.danarGolems(x, y, rx, ry, dmg * Gig.GE.mult(save.armaMina)) then alguien = true end
    return alguien
end
Taller.V4.atacarBase = Taller.AR.atacar
function Taller.AR.atacar()
    local antes = Taller.AR.cd
    Taller.V4.atacarBase()
    if antes <= 0 and Taller.AR.cd > 0 then Taller.V4.F.usar("municion_cobre", 1) end   -- cada disparo gasta 1
end

-- ---------------------------------------------------------------- DINAMITA DOOMSITA (B la usa primero): explota 5x5
function Taller.V4.dinamitaDS()
    if not Taller.V4.F.usar("dinamita_ds", 1) then return false end
    G.dinamitas[#G.dinamitas + 1] = {x = j.x + 3, y = j.y + j.h - 2, t = 1.3, ds = true}
    sonar(SFX.mecha)
    avisar("DINAMITA DOOMSITA! ALEJATE MUCHO!", C.rosa, 1.3)
    return true
end
Taller.V4.explotarBase = explotar
explotar = function(d)
    Taller.V4.explotarBase(d)
    if not d.ds then return end
    local c, r = floor(d.x / T) + 1, floor(d.y / T) + 1
    for dr = -2, 2 do for dc = -2, 2 do
        if abs(dr) == 2 or abs(dc) == 2 then
            local l = letra(c + dc, r + dr)
            if l ~= "." and l ~= "b" and l ~= "n" and r + dr >= SUP then sacarCuadro(c + dc, r + dr, true) end
        end
    end end
    for i = #mina.bichos, 1, -1 do
        local b = mina.bichos[i]
        if abs(b.x + 3 - d.x) < 36 and abs(b.y + 3 - d.y) < 36 then quitar(mina.bichos, i) end
    end
    Taller.V4.danarGolems(d.x, d.y, 36, 36, 14)
    local V = Taller.V3   -- tambien le pega al REY DEL FIN si esta cerca
    if V.DD and V.DD.rey and abs(V.dxW(d.x, V.DD.rey.x)) < 40 and abs(d.y - V.DD.rey.y) < 40 then V.danarRey(3, d.x, d.y) end
    if Taller.GD.rey and abs(V.dxW(d.x, Taller.GD.rey.x)) < 40 and abs(d.y - Taller.GD.rey.y) < 40 then Taller.GD.danarRey(4, d.x, d.y) end
    G.temblor = 0.6
    chispazo(d.x, d.y, 30, Taller.V4.FUEGO_DS)
end

-- ---------------------------------------------------------------- BODEGA DE COBRE (+20% por nivel)
Taller.V4.valorBase = valorDe
valorDe = function(id)
    local v = Taller.V4.valorBase(id)
    if id == "bodega" and v then
        local n = Taller.V4.F.nivel("bodega_cobre")
        if n > 0 then v = floor(v * (1 + 0.2 * n)) end
    end
    return v
end

-- ---------------------------------------------------------------- BLOQUES: ESCALERA, ANTORCHA, SOPORTE y BLOQUE DE COBRE
-- (la escalera, la antorcha y el soporte van en mina.v4b encima del hueco: el mapa sigue diciendo "." y
--  nada de lo de antes cambia; el BLOQUE DE COBRE si es un cuadro solido "f")
function Taller.V4.bloqueEn(c, r)
    local b = mina and mina.v4b
    if not b then return nil end
    c = (c - 1) % COLS + 1
    local l = b[r * 100 + c]
    if l and letra(c, r) == "." then return l end
    return nil
end
function Taller.V4.hayBloques()
    local F = Taller.V4.F
    for _, id in ipairs(Taller.V4.BLOQUES) do if F.cantidad(id) > 0 then return true end end
    return false
end
function Taller.V4.bloqueSel()
    local V4 = Taller.V4
    local id = V4.BLOQUES[V4.sel]
    if V4.F.cantidad(id) > 0 then return id end
    for k, b in ipairs(V4.BLOQUES) do if V4.F.cantidad(b) > 0 then V4.sel = k; return b end end
    return nil
end
function Taller.V4.cambiarBloque()
    local V4 = Taller.V4
    for k = 1, #V4.BLOQUES do
        local s = (V4.sel + k - 1) % #V4.BLOQUES + 1
        if V4.F.cantidad(V4.BLOQUES[s]) > 0 then V4.sel = s; break end
    end
    local id = V4.BLOQUES[V4.sel]
    sonar(SFX.menu)
    flotar(V4.NOMBRE_B[id], j.x - 10, j.y - 10, V4.COBRE)
end
function Taller.V4.ponerBloque()
    local V4 = Taller.V4
    if not mina or not j or metros() < 1 then return false end
    local id = V4.bloqueSel()
    if not id then return false end
    local cc = floor((j.x + 3) / T) + 1
    local c = (cc - 1) % COLS + 1
    if id == "plataformas" then   -- debajo de los pies (para pararte en el aire o tapar un hoyo)
        local r = floor((j.y + j.h + 0.5) / T) + 1
        if r <= SUP or r > mina.prof or letra(c, r) ~= "." or (mina.v4b and mina.v4b[r * 100 + c]) then
            sonar(SFX.no); flotar("AQUI NO", j.x - 8, j.y - 8, C.gris); return true
        end
        mina.mapa[r][c] = "f"
        j.vy = min(j.vy, 0)
        V4.F.usar(id, 1)
        chispazo((c - 1) * T + 4, (r - 1) * T + 2, 8, V4.POLVO_C)
        sonar(SFX.golpe)
        return true
    end
    local r = floor((j.y + 3.5) / T) + 1
    mina.v4b = mina.v4b or {}
    if r < SUP or letra(c, r) ~= "." or mina.v4b[r * 100 + c] then
        sonar(SFX.no); flotar("YA HAY ALGO", j.x - 12, j.y - 8, C.gris); return true
    end
    mina.v4b[r * 100 + c] = V4.LETRA_B[id]
    V4.F.usar(id, 1)
    chispazo((c - 1) * T + 4, (r - 1) * T + 4, 6, V4.POLVO_C)
    sonar(SFX.golpe)
    return true
end
-- la escalera: el centro o los pies del robot estan en una
function Taller.V4.enEscalera()
    if not mina or not mina.v4b then return false end
    local c = floor((j.x + 3) / T) + 1
    return Taller.V4.bloqueEn(c, floor((j.y + 3.5) / T) + 1) == "l" or Taller.V4.bloqueEn(c, floor((j.y + j.h - 1) / T) + 1) == "l"
end
Taller.V4.robotBase = actualizarRobot
actualizarRobot = function(dt)
    local V4 = Taller.V4
    if j.dig or not V4.enEscalera() then return V4.robotBase(dt) end
    local e, P = G.entrada, mina.p
    if e.abajo then   -- baja despacito (y si llega al piso, cava como siempre)
        V4.robotBase(dt)
        if j.vy > 45 then j.vy = 45 end
        return
    end
    -- sube (o se queda agarrado) SIN gastar gasolina del propulsor y sin golpe al caer
    local sube = e.volar or e.arriba
    local ea, ev, g0 = e.arriba, e.volar, P.grav
    e.arriba, e.volar, P.grav = false, false, 0
    j.vy = sube and -44 or 0
    local ok, err = pcall(V4.robotBase, dt)
    e.arriba, e.volar, P.grav = ea, ev, g0
    if not ok then error(err) end
    j.helice = j.helice + dt * (sube and 10 or 2)
end
-- el SOPORTE: los meteoritos que caen cerca no rompen la roca ni te pegan
function Taller.V4.soporteCerca(x, y, rad)
    local b = mina and mina.v4b
    if not b then return false end
    local c0, r0 = floor(x / T) + 1, floor(y / T) + 1
    for dr = -rad, rad do for dc = -rad, rad do
        if Taller.V4.bloqueEn(c0 + dc, r0 + dr) == "s" then return true end
    end end
    return false
end
Taller.V4.impactoBase = Taller.V3.impacto
function Taller.V3.impacto(m)
    local V4 = Taller.V4
    if V4.soporteCerca(m.x, m.ty, 2) then
        chispazo(m.x, m.ty, 10, V4.POLVO_C)
        sonar(SFX.golpe)
        flotar("SOPORTE!", m.x - 14, m.ty - 8, V4.COBRE)
        return
    end
    Taller.V4.impactoBase(m)
    if rnd() < 0.3 and mina then   -- (4.0) el meteorito a veces deja COBRE ESPECIAL pegado en la roca
        local c, r = floor(m.x / T) + 1, floor(m.ty / T) + 2
        c = (c - 1) % COLS + 1
        if r > SUP + 1 and r < mina.prof - 1 then
            local l = mina.mapa[r][c]
            if l == "t" or l == "r" or l == "p" then mina.mapa[r][c] = "e" end
        end
    end
end
-- el SOPORTE tambien detiene los DERRUMBES (las piedras que van a caer cerca se quitan)
function Taller.V4.filtrarDerrumbe()
    local L = G.derr
    if not L or #L == 0 or not mina.v4b then return end
    for i = #L, 1, -1 do
        local p = L[i]
        if p.aviso > 0 and Taller.V4.soporteCerca(p.x + 3, p.y + 12, 2) then quitar(L, i) end
    end
end

-- dibujos de los bloques (se hacen UNA vez): escalera, antorcha, soporte
Taller.V4.ARTE_B = {
    function(P)   -- ESCALERA de madera
        local m, mc, mo = {0.62, 0.42, 0.2}, {0.8, 0.58, 0.3}, {0.38, 0.24, 0.1}
        for y = 0, 7 do P(1, y, mc); P(2, y, m); P(5, y, m); P(6, y, mo) end
        for _, y in ipairs({1, 5}) do for x = 2, 5 do P(x, y, mc) end; for x = 3, 4 do P(x, y + 1, mo) end end
    end,
    function(P)   -- ANTORCHA: palito, cabeza de metal y llama
        local palo, palo2 = {0.55, 0.33, 0.13}, {0.72, 0.48, 0.22}
        for y = 4, 7 do P(3, y, palo2); P(4, y, palo) end
        P(2, 3, {0.32, 0.32, 0.38}); P(3, 3, {0.55, 0.55, 0.62}); P(4, 3, {0.45, 0.45, 0.52}); P(5, 3, {0.28, 0.28, 0.33})
        P(3, 0, {1, 0.95, 0.55})
        for x = 2, 5 do P(x, 1, {1, 0.55, 0.12}); P(x, 2, {1, 0.4, 0.08}) end
        P(3, 1, {1, 0.92, 0.5}); P(4, 1, {1, 0.85, 0.35}); P(3, 2, {1, 1, 0.8}); P(4, 2, {1, 0.9, 0.5})
    end,
    function(P)   -- SOPORTE: marco de vigas con cruz y tornillos (se ve el hueco atras)
        local viga, clara, cruz = {0.58, 0.38, 0.18}, {0.78, 0.55, 0.28}, {0.46, 0.3, 0.14}
        for k = 1, 6 do P(k, k, cruz); P(7 - k, k, cruz) end
        for x = 0, 7 do P(x, 0, clara); P(x, 1, viga) end
        for y = 0, 7 do P(0, y, viga); P(1, y, clara); P(6, y, viga); P(7, y, viga) end
        P(1, 1, {0.85, 0.87, 0.92}); P(6, 1, {0.85, 0.87, 0.92}); P(1, 6, {0.7, 0.72, 0.78}); P(6, 6, {0.7, 0.72, 0.78})
    end,
}
Taller.V4.QB = {}
function Taller.V4.hornearBloques()
    local V4 = Taller.V4
    local id = love.image.newImageData(8 * 3, 8)
    for k, f in ipairs(V4.ARTE_B) do
        f(function(x, y, c) if x >= 0 and x < 8 and y >= 0 and y < 8 then id:setPixel((k - 1) * 8 + x, y, c[1], c[2], c[3], 1) end end)
    end
    V4.imgB = love.graphics.newImage(id)
    V4.imgB:setFilter("nearest", "nearest")
    for k, l in ipairs({"l", "a", "s"}) do V4.QB[l] = love.graphics.newQuad((k - 1) * 8, 0, 8, 8, 24, 8) end
end

-- ---------------------------------------------------------------- COFRES NUEVOS (texturas hechas una vez)
-- 1 COMUN = madera con veta, 2 RARO = hierro con remaches, 3 EPICO = cristal, 4 LEGENDARIO = oro, 5 DOOMSITA
Taller.V4.PAL_COFRE = {   -- o orilla, L tapa clara, S brillo, W madera, G veta, B fleje, R remache, K candado, k cerradura, D sombra
    {o = {0.16, 0.09, 0.04}, L = {0.82, 0.57, 0.28}, S = {1, 0.95, 0.8}, W = {0.62, 0.38, 0.16}, G = {0.42, 0.24, 0.09},
     B = {0.52, 0.55, 0.6}, R = {0.88, 0.9, 0.95}, K = {1, 0.82, 0.2}, k = {0.35, 0.22, 0.05}, D = {0.34, 0.2, 0.08}},
    {o = {0.1, 0.08, 0.08}, L = {0.62, 0.47, 0.32}, S = {1, 1, 1}, W = {0.46, 0.33, 0.22}, G = {0.3, 0.2, 0.12},
     B = {0.38, 0.43, 0.53}, R = {0.78, 0.84, 0.95}, K = {0.85, 0.88, 0.95}, k = {0.15, 0.15, 0.2}, D = {0.24, 0.18, 0.12}},
    {o = {0.08, 0.04, 0.14}, L = {0.75, 0.6, 1}, S = {1, 1, 1}, W = {0.45, 0.25, 0.75}, G = {0.62, 0.42, 0.95},
     B = {0.55, 0.6, 0.75}, R = {0.9, 0.92, 1}, K = {0.3, 0.95, 1}, k = {0.05, 0.2, 0.3}, D = {0.25, 0.12, 0.42}},
    {o = {0.2, 0.1, 0.02}, L = {0.62, 0.25, 0.18}, S = {1, 1, 0.8}, W = {0.45, 0.15, 0.12}, G = {0.3, 0.08, 0.07},
     B = {0.95, 0.72, 0.15}, R = {1, 0.95, 0.55}, K = {1, 0.2, 0.3}, k = {0.5, 0.05, 0.1}, D = {0.25, 0.08, 0.06}},
    {o = {0.04, 0.01, 0.06}, L = {0.32, 0.13, 0.42}, S = {1, 0.85, 1}, W = {0.18, 0.07, 0.25}, G = {0.1, 0.03, 0.14},
     B = {0.7, 0.2, 1}, R = {1, 0.65, 1}, K = {1, 0.15, 0.3}, k = {1, 0.8, 0.85}, D = {0.1, 0.03, 0.14}},
}
Taller.V4.DIB_COFRE = {   -- 16 x 14: renglones 1 a 5 son la TAPA, 6 a 14 el cuerpo
    ".oooooooooooooo.",
    "oSSLLLLLLLLLLLLo",
    "oLWWGWWWWWWGWWLo",
    "oBWGWWWWGWWWWGBo",
    "oBBBBBBKKBBBBBBo",
    "oRWWWWWKKWWWWWRo",
    "oBWGWWWKkWWWGWBo",
    "oBWWWGWWWWGWWWBo",
    "oBGWWWWWWWWWWGBo",
    "oBBBBBBBBBBBBBBo",
    "oBWWGWWWWWGWWWBo",
    "oRWWWWWGWWWWWWRo",
    "oDDDDDDDDDDDDDDo",
    ".oooooooooooooo.",
}
Taller.V4.QC = {}
function Taller.V4.hornearCofres()
    local V4 = Taller.V4
    local id = love.image.newImageData(16 * 5, 14)
    for k, pal in ipairs(V4.PAL_COFRE) do
        V4.pintar(function(x, y, c) id:setPixel(x, y, c[1], c[2], c[3], 1) end, V4.DIB_COFRE, pal, (k - 1) * 16, 0)
    end
    V4.imgCofre = love.graphics.newImage(id)
    V4.imgCofre:setFilter("nearest", "nearest")
    for k = 1, 5 do
        V4.QC[k] = {tapa = love.graphics.newQuad((k - 1) * 16, 0, 16, 5, 80, 14), cuerpo = love.graphics.newQuad((k - 1) * 16, 5, 16, 9, 80, 14)}
    end
end
function Taller.V4.tipoCofre(col)
    if col == Taller.V4.COL_DS then return 5, false end
    for k, R in ipairs(RAREZAS) do
        if col == R.col then return k, false end
        if abs(col[1] - R.col[1] * 0.5) < 0.01 and abs(col[2] - R.col[2] * 0.5) < 0.01 and abs(col[3] - R.col[3] * 0.5) < 0.01 then return k, true end
    end
    return 1, true   -- el gris de la pestana sin llaves
end
Taller.V4.cofreAntes = Dib.cofreDibujo   -- (antes) el cofre de rectangulos (ya no se usa)
function Dib.cofreDibujo(cx, cy, col, e, abierto, dx)
    local V4 = Taller.V4
    if not V4.imgCofre then V4.hornearCofres() end
    e = e or 1
    dx = dx or 0
    local lg = love.graphics
    local tipo, osc = V4.tipoCofre(col)
    local x, y = floor(cx - 8 * e + dx), floor(cy - 6 * e)
    if (tipo >= 3) and not osc then   -- aura de los cofres buenos
        color(col, 0.12 + 0.08 * sin(tiempo * 4)); lg.circle("fill", cx + dx, cy, 13 * e)
    end
    lg.setColor(0, 0, 0, 0.35); lg.rectangle("fill", x + e, y + 14 * e, 14 * e, max(1, e))   -- sombrita
    local k = osc and 0.5 or 1
    local Q = V4.QC[tipo]
    lg.setColor(k, k, k, 1)
    lg.draw(V4.imgCofre, Q.cuerpo, x, y + 5 * e, 0, e, e)
    if abierto then
        local a = V4.tapa or 1
        color(C.amarillo, (0.45 + 0.3 * sin(tiempo * 10)) * a); lg.rectangle("fill", x + e, y + 5 * e, 14 * e, 2 * e)   -- luz de adentro
        lg.setColor(k, k, k, 1)
        lg.draw(V4.imgCofre, Q.tapa, x, y + 5 * e, -1.25 * a, e, e, 0, 5)   -- la tapa gira en su bisagra
    else
        lg.draw(V4.imgCofre, Q.tapa, x, y, 0, e, e)
    end
    if osc then return end
    if tipo == 4 or tipo == 5 then   -- coronita (oro) o corazon rojo (doomsita) y chispitas
        local cc = (tipo == 4) and C.amarillo or C.rojo
        if not abierto then
            color(cc); lg.rectangle("fill", x + 5 * e, y - 2 * e, 6 * e, e)
            lg.rectangle("fill", x + 5 * e, y - 3 * e, e, e); lg.rectangle("fill", x + 7.5 * e, y - 4 * e, e, 2 * e); lg.rectangle("fill", x + 10 * e, y - 3 * e, e, e)
        end
        for q = 0, 2 do
            local an = tiempo * 2 + q * 2.1
            color(C.blanco, 0.5 + 0.5 * sin(tiempo * 8 + q))
            lg.rectangle("fill", floor(cx + cos(an) * 11 * e + dx), floor(cy + sin(an * 1.3) * 7 * e), max(1, e), max(1, e))
        end
    end
    if tipo == 5 then color(C.rojo, 0.25 + 0.25 * sin(tiempo * 6)); lg.rectangle("fill", x + 7 * e, y + 4 * e, 2 * e, 3 * e) end
    local f = (tiempo * 0.6 + tipo * 0.25) % 1.6   -- brillo que pasa por el cofre
    if f < 1 and not abierto and e >= 1 then
        local bx = floor(f * 16)
        color(C.blanco, 0.3)
        for q = 0, 9 do
            local cq = bx - q + 3
            if cq >= 1 and cq <= 14 then lg.rectangle("fill", x + cq * e, y + (1 + q) * e, e, e) end
        end
    end
end
-- al abrir un cofre la tapa se levanta poco a poco
Taller.V4.abriendoBase = Dib.cofreAbriendo
function Dib.cofreAbriendo()
    local c = G.cofre
    if c and c.abierto then
        if not c.v4t then c.v4t = c.t end
        Taller.V4.tapa = min(1, (c.t - c.v4t) * 3)
    end
    Taller.V4.abriendoBase()
    Taller.V4.tapa = nil
end

-- ---------------------------------------------------------------- COFRE DOOMSITA (en la mina, durante el DOOMSDAY y en el PLANETA DOOMSDAY)
function Taller.V4.ponerCofreDS(cerca)
    if not mina or not j then return false end
    mina.v4cds = mina.v4cds or {}
    if #mina.v4cds >= 4 then return false end
    local c0, r0 = floor((j.x + 3) / T) + 1, floor((j.y + 3) / T) + 1
    for k = 1, 160 do
        local c = (c0 + rnd(-10, 10) - 1) % COLS + 1
        local r = cerca and (r0 + rnd(-2, 6)) or rnd(SUP + 4, min(mina.prof - 3, SUP + 60))
        if r > SUP and r < mina.prof - 1 and letra(c, r) == "." and letra(c, r + 1) ~= "." and not (c == (c0 - 1) % COLS + 1 and r == r0) then
            mina.v4cds[#mina.v4cds + 1] = {c = c, r = r, abierto = false, t = 0}
            return true
        end
    end
    return false
end
function Taller.V4.actCofresDS(dt)
    local L = mina.v4cds
    if not L then return end
    local V4 = Taller.V4
    local jc, jr = floor((j.x + 3) / T) + 1, floor((j.y + 3.5) / T) + 1
    for i = #L, 1, -1 do
        local q = L[i]
        if q.abierto then
            q.t = q.t + dt
            if q.t > 3 then quitar(L, i) end
        elseif (jc - 1) % COLS + 1 == q.c and (jr == q.r or jr == q.r - 1) then
            V4.abrirCofreDS(q)
        end
    end
end
function Taller.V4.abrirCofreDS(q)
    local V4 = Taller.V4
    q.abierto, q.t = true, 0
    local ds, cu = rnd(2, 4), rnd(3, 6)
    local din = 2000 * save.sector
    save.doomsita = (save.doomsita or 0) + ds
    V4.F.agregar("cobreesp", cu)
    save.dinero = min(999000000000000, save.dinero + din)
    save.total = save.total + din
    local x, y = (q.c - 1) * T + 4, (q.r - 1) * T
    chispazo(x, y, 24, V4.FUEGO_DS)
    flotar("+" .. ds .. " DOOMSITA", x - 22, y - 10, C.rosa)
    flotar("+" .. cu .. " COBRE ESP", x - 22, y - 18, V4.COBRE)
    avisar("COFRE DOOMSITA! +" .. ds .. " DOOMSITA, +" .. cu .. " COBRE Y +$" .. din, C.rosa, 3)
    sonar(SFX.gema)
    G.flash = 0.3
    if Taller.LG then Taller.LG.ganar("cofre_ds") end
    guardar()
end

-- ---------------------------------------------------------------- GOLEM DE COBRE (enemigo nuevo de los planetas medios)
function Taller.V4.ponerGolems()
    if mina.v4golem then return end
    mina.v4golem = {}
    local nodo = mina.nodo
    if save.sector < 2 or (nodo and (nodo.cometa or nodo.castillo)) then return end
    local n = (save.sector >= 5) and 2 or 1
    for k = 1, 300 do
        if #mina.v4golem >= n then break end
        local c, r = rnd(1, COLS), rnd(SUP + 15, max(SUP + 16, min(mina.prof - 4, SUP + 90)))
        if letra(c, r) == "." and letra(c, r - 1) == "." and letra(c, r + 1) ~= "." then
            mina.v4golem[#mina.v4golem + 1] = {x = (c - 1) * T, y = (r - 1) * T - 2, vx = (rnd() < 0.5) and -12 or 12,
                hp = 6 + save.sector, max = 6 + save.sector, golpe = 0, fase = rnd() * 6}
        end
    end
end
function Taller.V4.actGolems(dt)
    local L = mina.v4golem
    if not L or #L == 0 then return end
    local V = Taller.V3
    local cam = G.camY
    local an = COLS * T
    for i = #L, 1, -1 do
        local g = L[i]
        if g.y > cam - 120 and g.y < cam + H + 120 then
            g.fase = g.fase + dt * 4
            g.golpe = max(0, g.golpe - dt)
            local cAb = floor((g.x + 4) / T) + 1
            local rAb = floor((g.y + 10 + 1) / T) + 1
            if not solido(cAb, rAb) then
                g.y = g.y + 40 * dt
            else
                local nx = g.x + g.vx * dt
                local cl = (g.vx > 0) and floor((nx + 8) / T) + 1 or floor(nx / T) + 1
                local rFila = floor((g.y + 4) / T) + 1
                if solido(cl, rFila) or not solido(cl, rAb) then g.vx = -g.vx else g.x = nx % an end
            end
            if abs(V.dxW(j.x + 3, g.x + 4)) < 7 and abs(j.y + 3.5 - (g.y + 5)) < 8 then
                danar(5 + save.sector, "UN GOLEM DE COBRE TE GOLPEO!")
            end
        end
    end
end
function Taller.V4.danarGolems(x, y, rx, ry, dmg)
    local L = mina and mina.v4golem
    if not L or #L == 0 then return false end
    local V = Taller.V3
    local alguien = false
    for i = #L, 1, -1 do
        local g = L[i]
        if abs(V.dxW(x, g.x + 4)) < rx + 4 and abs(y - (g.y + 5)) < ry + 5 and g.golpe <= 0 then
            g.hp = g.hp - dmg
            g.golpe = 0.2
            alguien = true
            chispazo(g.x + 4, g.y + 4, 6, Taller.V4.POLVO_C)
            if g.hp <= 0 then
                local cu = rnd(3, 5)
                Taller.V4.F.agregar("cobreesp", cu)
                local premio = floor(80 * multSector())
                save.dinero = save.dinero + premio; save.total = save.total + premio
                flotar("+" .. cu .. " COBRE ESP", g.x - 16, g.y - 10, Taller.V4.COBRE)
                flotar("+$" .. premio, g.x - 4, g.y - 18, C.amarillo)
                chispazo(g.x + 4, g.y + 4, 18, Taller.V4.POLVO_C)
                sonar(SFX.boom)
                quitar(L, i)
                if Taller.LG then Taller.LG.ganar("golem") end
            end
        end
    end
    return alguien
end
function Taller.V4.dibGolem(x, y, golpe, fase)   -- x, y = esquina de 8 x 10
    local lg = love.graphics
    local cu = Taller.V4.COBRE
    if golpe then lg.setColor(1, 1, 1, 1) else lg.setColor(cu[1] * 0.55, cu[2] * 0.5, cu[3] * 0.5, 1) end
    local paso = (floor(fase) % 2 == 0) and 0 or 1
    lg.rectangle("fill", x + 1, y + 8 - paso, 2, 2 + paso); lg.rectangle("fill", x + 5, y + 7 + paso, 2, 3 - paso)   -- piernas
    if not golpe then color(cu) end
    lg.rectangle("fill", x, y + 3, 8, 5)                    -- cuerpo
    lg.rectangle("fill", x + 1, y, 6, 4)                    -- cabeza
    if not golpe then
        lg.setColor(1, 0.85, 0.75, 1); lg.rectangle("fill", x + 1, y, 6, 1); lg.rectangle("fill", x, y + 3, 1, 4)
        color(Taller.V4.VENA); lg.rectangle("fill", x + 2, y + 1, 1, 1); lg.rectangle("fill", x + 5, y + 1, 1, 1)   -- ojos turquesa
        lg.rectangle("fill", x + 3, y + 5, 2, 1)
        lg.setColor(cu[1] * 0.45, cu[2] * 0.4, cu[3] * 0.4, 1); lg.rectangle("fill", x + 7, y + 4, 1, 4)
    end
end

-- ---------------------------------------------------------------- dibujar en la mina (antes que el robot: el robot queda encima)
function Taller.V4.dibMundo()
    local V4 = Taller.V4
    V4.dibHecho = true
    local lg = love.graphics
    local cam = floor(G.camY + 0.5)
    local r1, r2 = floor(cam / T), floor((cam + H) / T) + 2
    local b = mina.v4b
    if b then
        if not V4.imgB then V4.hornearBloques() end
        lg.setColor(1, 1, 1, 1)
        for k, l in pairs(b) do
            local r = floor(k / 100)
            if r >= r1 and r <= r2 then
                local c = k - r * 100
                if letra(c, r) == "." then lg.draw(V4.imgB, V4.QB[l], (c - 1) * T, (r - 1) * T - cam) end
            end
        end
        lg.setBlendMode("add")   -- la luz de las ANTORCHAS
        for k, l in pairs(b) do
            if l == "a" then
                local r = floor(k / 100)
                if r >= r1 - 3 and r <= r2 + 3 then
                    local c = k - r * 100
                    local fl = 0.1 + 0.03 * sin(tiempo * 9 + c)
                    lg.setColor(1, 0.55, 0.15, fl); lg.circle("fill", (c - 1) * T + 4, (r - 1) * T + 2 - cam, 22, 16)
                    lg.setColor(1, 0.75, 0.3, fl); lg.circle("fill", (c - 1) * T + 4, (r - 1) * T + 2 - cam, 11, 12)
                end
            end
        end
        lg.setBlendMode("alpha")
    end
    local L = mina.v4cds
    if L then
        for _, q in ipairs(L) do
            local y = (q.r - 1) * T - cam
            if y > -20 and y < H + 10 then
                V4.tapa = q.abierto and min(1, q.t * 3) or nil
                Dib.cofreDibujo((q.c - 1) * T + 4, y + 4.5, V4.COL_DS, 0.5, q.abierto)
                V4.tapa = nil
                if q.abierto and q.t < 1.5 then
                    color(C.rosa, 1 - q.t / 1.5); lg.circle("line", (q.c - 1) * T + 4, y + 3, 4 + q.t * 14)
                end
            end
        end
    end
    local G2 = mina.v4golem
    if G2 then
        for _, g in ipairs(G2) do
            local y = floor(g.y - cam)
            if y > -12 and y < H + 12 then
                V4.dibGolem(floor(g.x), y, g.golpe > 0, g.fase)
                if g.hp < g.max then
                    color(C.negro, 0.6); lg.rectangle("fill", floor(g.x), y - 3, 8, 1)
                    color(V4.VENA); lg.rectangle("fill", floor(g.x), y - 3, floor(8 * g.hp / g.max), 1)
                end
            end
        end
    end
end
Taller.V4.minaDibBase = Dib.mina
function Dib.mina()
    Taller.V4.enMina = true
    Taller.V4.dibHecho = false
    local ok, err = pcall(Taller.V4.minaDibBase)
    Taller.V4.enMina = false
    if not ok then error(err) end
    if not Taller.V4.dibHecho and mina and G.estado ~= "titulo" then Taller.V4.dibMundo() end   -- (en el rescate no sale el robot)
end
Taller.V4.robotDibBase = Dib.robot
function Dib.robot(...)
    if Taller.V4.enMina and mina and G.estado ~= "titulo" then Taller.V4.dibMundo() end
    return Taller.V4.robotDibBase(...)
end

-- ---------------------------------------------------------------- en la mina, cada cuadro
Taller.V4.actBase = Mina.actualizar
function Mina.actualizar(dt)
    Taller.V4.actBase(dt)
    if G.estado ~= "mina" or not mina or not j or G.rescate then return end
    local V4 = Taller.V4
    V4.actGolems(dt)
    V4.actCofresDS(dt)
    V4.filtrarDerrumbe()
end
Taller.V4.entrarBase = Mina.entrar
function Mina.entrar(i)
    Taller.V4.entrarBase(i)
    local V4, V = Taller.V4, Taller.V3
    if not mina then return end
    V4.EV.limpiarLluvia()
    V4.ponerGolems()
    if V.enDoom then
        if not V4.EV.activo() then   -- el evento ya termino: el PLANETA DOOMSDAY se quedo tranquilo
            V.lluvia = 0
            V.doomHecho[save.doomClave] = true
            avisar(V4.EV.textoAviso(), C.naranja, 3)
        elseif not mina.v4dsPuesto then
            mina.v4dsPuesto = true
            V4.ponerCofreDS(false); V4.ponerCofreDS(false)
        end
    end
end

-- ---------------------------------------------------------------- DOOMSDAY 2: CHOQUE DE PLANETAS y el REY DEL FIN con mascara
-- (el evento es por tiempo limitado: si ya termino, no empieza el DOOMSDAY ni el CHOQUE DE MUNDOS)
Taller.V4.empezarDDBase = Taller.V3.empezarDD
function Taller.V3.empezarDD()
    local V4 = Taller.V4
    if not V4.EV.activo() then return false end
    local ok = V4.empezarDDBase()
    if ok then
        V4.vetasCerca(10)        -- el choque deja COBRE ESPECIAL cerca
        V4.ponerCofreDS(true)    -- y un COFRE DOOMSITA
        V4.vioDD = true
    end
    return ok
end
Taller.V4.choqueBase = Taller.V3.empezarChoque
function Taller.V3.empezarChoque()
    if not Taller.V4.EV.activo() then return false end
    return Taller.V4.choqueBase()
end
Taller.V4.portalBase = Taller.GD.usarPortal
function Taller.GD.usarPortal(n)
    if not n.salida and not Taller.V4.EV.activo() then
        sonar(SFX.no)
        avisar(Taller.V4.EV.textoAviso() .. ". EL PORTAL SE CERRO", C.naranja, 3)
        return
    end
    return Taller.V4.portalBase(n)
end
-- el REY DEL FIN: ahora es el de evento.lua (mascara de metal plateada, visor rojo, traje y capa azules)
Taller.V4.dibReyAntes = Taller.V3.dibRey   -- (antes) el robot rey con corona de picos
function Taller.V4.modoRey()
    local GR = Taller.GD.rey
    if GR then
        if GR.estado == "muere" then return "derrota" end
        if GR.estado == "entra" then return "risa" end
        if GR.fase >= 3 or GR.estado == "cambio" then return "furia" end
        return "parado"
    end
    local D = Taller.V3.DD
    if D then
        if D.big > 0 then return "risa" end
        if D.fase == "sale" then return D.vencido and "derrota" or "risa" end
        if D.rey and D.rey.hp < D.rey.max / 2 then return "furia" end
    end
    return "parado"
end
function Taller.V4.tCine()
    local GR, D = Taller.GD.rey, Taller.V3.DD
    if GR and GR.estado == "entra" then return (3 - GR.et) * 1.5 end
    if D and D.big > 0 then return (3 - D.big) * 1.5 end
    return tiempo % 4.5
end
function Taller.V3.dibRey(x, y, e, blanco)
    local V4 = Taller.V4
    if e >= 2 then   -- la escena grande: los planetas chocan atras del REY
        local lg = love.graphics
        V4.EV.dibujarChoque(V4.tCine(), 0, 14, W, 150, 1, "una")
        lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", 0, 124, W, 40)
    end
    V4.EV.dibujarVillano(x, y - 21 * e, e * 0.9, tiempo, V4.modoRey(), blanco)
end
-- la pantalla de la mina: pedazos de planeta que caen y la escena al terminar
Taller.V4.hudBase = Dib.hudMina
function Dib.hudMina()
    local V4, V = Taller.V4, Taller.V3
    local F = V.fin
    if mina and G.estado == "mina" then
        V4.EV.dibujarLluvia(W, H)
        if F and F.t > 3 then V4.EV.dibujarChoque(3 + (6 - F.t), 0, 0, W, H, 0.7, "una") end   -- el planeta queda ardiendo
    end
    Taller.V4.hudBase()
    if not mina or G.estado ~= "mina" then return end
    if F and F.modo ~= "escapo" then   -- el REY DEL FIN vencido, de rodillas
        V4.EV.dibujarVillano(100, 130, 0.8, tiempo, "derrota", false)
    end
    V4.dibHUD()
end
-- abajo a la izquierda: tu COBRE ESPECIAL y el bloque que vas a poner
function Taller.V4.dibHUD()
    local V4 = Taller.V4
    local F = V4.F
    if Taller.V3.DD or Taller.V3.fin or G.cofre then return end
    local cu = F.material("cobreesp")
    local id = V4.hayBloques() and V4.bloqueSel()
    if cu <= 0 and not id then return end
    local lg = love.graphics
    local s = V4.cat("hudCobre", cu)
    local w = textoAncho(s) + 10
    if id then w = w + 14 + textoAncho(V4.cat("hudB", F.cantidad(id))) end
    color(C.negro, 0.55); lg.rectangle("fill", 1, H - 11, w, 10)
    color(V4.COBRE); lg.rectangle("fill", 3, H - 9, 5, 5)
    color(V4.VENA); lg.rectangle("fill", 4, H - 8, 1, 1); lg.rectangle("fill", 6, H - 6, 1, 1)
    texto(s, 10, H - 9, 1, V4.COBRE)
    if id then
        local x = 12 + textoAncho(s)
        if id == "plataformas" then lg.setColor(1, 1, 1, 1); lg.draw(ATLAS, QUAD.f[1][1], x, H - 10)
        else
            if not V4.imgB then V4.hornearBloques() end
            lg.setColor(1, 1, 1, 1); lg.draw(V4.imgB, V4.QB[V4.LETRA_B[id]], x, H - 10)
        end
        texto(V4.cat("hudB", F.cantidad(id)), x + 10, H - 9, 1, C.blanco)
    end
end
-- en el mapa: el CHOQUE DE MUNDOS se ve en una ventanita de cine
Taller.V4.mapaBase = Dib.mapa
function Dib.mapa()
    Taller.V4.mapaBase()
    local V4, c = Taller.V4, Taller.V3.cine
    if not c or c.t > 5.4 then return end
    local lg = love.graphics
    local k = min(1, c.t * 3, (5.4 - c.t) * 3)
    local x, y, w, h = 26, 30, 148, 100
    color(C.negro, 0.8 * k); lg.rectangle("fill", x - 2, y - 2, w + 4, h + 4)
    local sx, sy = lg.transformPoint(x, y)
    local ex, ey = lg.transformPoint(x + w, y + h)
    lg.setScissor(sx, sy, ex - sx, ey - sy)
    V4.EV.dibujarChoque(max(0, c.t - 1.0), x, y, w, h, 1, "una")
    V4.EV.dibujarVillano(x + 26, y + 46 + floor((1 - k) * 30), 1, tiempo, "risa", false)
    lg.setScissor()
    color(C.rojo, k); lg.rectangle("line", x - 1.5, y - 1.5, w + 3, h + 3)
    if c.t > 2 and Taller.LG then Taller.LG.ganar("choque") end
end
-- cada cuadro: la lluvia de pedazos de planeta
Taller.V4.updBase = love.update
function love.update(dt)
    Taller.V4.updBase(dt)
    local V4, V = Taller.V4, Taller.V3
    if G.estado == "mina" and mina then
        local n = 0
        if V.DD then n = 40 elseif V.enDoom and V.lluvia > 0 then n = 20 end
        V4.EV.lluvia(dt, n)
    end
end

-- ---------------------------------------------------------------- LA FORJA: recetas
Taller.V4.ICONO = {}
function Taller.V4.ICONO.escaleras(x, y) local V4 = Taller.V4; if not V4.imgB then V4.hornearBloques() end; love.graphics.setColor(1, 1, 1); love.graphics.draw(V4.imgB, V4.QB.l, x, y, 0, 2, 2) end
function Taller.V4.ICONO.antorchas(x, y) local V4 = Taller.V4; if not V4.imgB then V4.hornearBloques() end; love.graphics.setColor(1, 1, 1); love.graphics.draw(V4.imgB, V4.QB.a, x, y, 0, 2, 2) end
function Taller.V4.ICONO.soportes(x, y) local V4 = Taller.V4; if not V4.imgB then V4.hornearBloques() end; love.graphics.setColor(1, 1, 1); love.graphics.draw(V4.imgB, V4.QB.s, x, y, 0, 2, 2) end
function Taller.V4.ICONO.plataformas(x, y) love.graphics.setColor(1, 1, 1); love.graphics.draw(ATLAS, QUAD.f[1][1], x, y, 0, 2, 2) end
function Taller.V4.ICONO.vender_cobre(x, y)
    local lg = love.graphics
    color(Taller.V4.COBRE); lg.polygon("fill", x + 8, y + 2, x + 14, y + 8, x + 8, y + 14, x + 2, y + 8)
    color(Taller.V4.VENA); lg.rectangle("fill", x + 6, y + 6, 2, 2); lg.rectangle("fill", x + 9, y + 9, 2, 2)
    color(C.amarillo); texto("$", x + 10, y, 1)
end
function Taller.V4.ICONO.bodega_cobre(x, y)
    local lg = love.graphics
    color(Taller.V4.COBRE2); lg.rectangle("fill", x + 2, y + 5, 12, 9)
    color(Taller.V4.COBRE); lg.rectangle("fill", x + 2, y + 3, 12, 3); lg.rectangle("fill", x + 7, y + 6, 2, 3)
    color(Taller.V4.VENA); lg.rectangle("fill", x + 4, y + 10, 8, 1)
end
Taller.V4.RECETAS = {
    {id = "taladro_cobre", nombre = "TALADRO DE COBRE", cat = "TALADROS", txt = "50% MAS RAPIDO, IMAN Y +1 FUERZA",
     costo = {cobreesp = 12, dinero = 20000}, col = {1, 0.55, 0.45}},
    {id = "taladro_ds", nombre = "TALADRO DOOMSITA", cat = "TALADROS", txt = "TODOS LOS PODERES Y +4 DE FUERZA",
     costo = {doomsita = 30, cobreesp = 20}, requiere = "taladro_cobre", col = {0.75, 0.25, 1}},
    {id = "armadura_cobre", nombre = "ARMADURA DE COBRE", cat = "ARMADURAS", txt = "TE QUITAN 15% MENOS DE VIDA",
     costo = {cobreesp = 10, dinero = 15000}, col = {1, 0.55, 0.45}},
    {id = "armadura_ds", nombre = "ARMADURA DOOMSITA", cat = "ARMADURAS", txt = "TE QUITAN 35% MENOS DE VIDA",
     costo = {doomsita = 25, cobreesp = 15}, requiere = "armadura_cobre", col = {0.75, 0.25, 1}},
    {id = "botas", nombre = "BOTAS DE COBRE", cat = "ARMADURAS", txt = "YA NO TE LASTIMAS AL CAER",
     costo = {cobreesp = 6, dinero = 5000}, col = {0.85, 0.45, 0.35}},
    {id = "dinamita_ds", nombre = "DINAMITA DOOMSITA", cat = "MUNICION", txt = "B: EXPLOTA 5X5 Y LE PEGA AL REY",
     costo = {doomsita = 10, cobreesp = 2}, cuantos = 3, max = 9, col = {0.75, 0.25, 1}},
    {id = "bomba_choque", nombre = "BOMBA DE CHOQUE", cat = "MUNICION", txt = "SE USA SOLA SI TE QUEDA POCA VIDA",
     costo = {doomsita = 12, cobreesp = 4}, cuantos = 2, max = 4, col = {1, 0.3, 0.6}},
    {id = "municion_cobre", nombre = "MUNICION DE COBRE", cat = "MUNICION", txt = "TU ARMA PEGA 60% MAS. 20 TIROS",
     costo = {cobreesp = 3, dinero = 2000}, cuantos = 20, max = 60, col = {1, 0.55, 0.45}},
    {id = "escaleras", nombre = "ESCALERAS", cat = "BLOQUES", txt = "ARRIBA+Y: SUBE SIN GASOLINA",
     costo = {cobreesp = 1, dinero = 300}, cuantos = 10, max = 60},
    {id = "antorchas", nombre = "ANTORCHAS", cat = "BLOQUES", txt = "ARRIBA+Y: ALUMBRA LA CUEVA",
     costo = {cobreesp = 1, dinero = 200}, cuantos = 8, max = 48},
    {id = "soportes", nombre = "SOPORTES", cat = "BLOQUES", txt = "TE CUBRE DE METEORITOS Y DERRUMBES",
     costo = {cobreesp = 2, dinero = 500}, cuantos = 6, max = 36},
    {id = "plataformas", nombre = "BLOQUES DE COBRE", cat = "BLOQUES", txt = "ARRIBA+Y: UN PISO BAJO TUS PIES",
     costo = {cobreesp = 2, dinero = 400}, cuantos = 10, max = 60},
    {id = "bodega_cobre", nombre = "BODEGA DE COBRE", cat = "OBJETOS", txt = "+20% DE BODEGA POR NIVEL", max = 2,
     costo = {cobreesp = 6, dinero = 8000}, costos = {{cobreesp = 6, dinero = 8000}, {cobreesp = 14, doomsita = 10}}},
    {id = "vender_cobre", nombre = "VENDER COBRE ESPECIAL", cat = "OBJETOS", txt = "TE PAGAN $1500 POR CADA UNO",
     costo = {cobreesp = 1}, repetir = true},
}
for _, r in ipairs(Taller.V4.RECETAS) do r.icono = Taller.V4.ICONO[r.id] end
Taller.V4.PRECIO_COBRE = 1500
function Taller.V4.alFabricar(id, nivel)
    local V4 = Taller.V4
    if id == "taladro_cobre" or id == "taladro_ds" then
        local pid = (id == "taladro_cobre") and "cobre_esp" or "doomsita_f"
        save.puntas[pid] = true
        save.punta = pid
        avisar("YA TRAES EL " .. ((id == "taladro_cobre") and "TALADRO DE COBRE" or "TALADRO DOOMSITA"), C.naranja, 2.5)
    elseif id == "vender_cobre" then
        save.dinero = min(999000000000000, save.dinero + V4.PRECIO_COBRE)
        save.total = save.total + V4.PRECIO_COBRE
    elseif V4.NOMBRE_B[id] then
        for k, b in ipairs(V4.BLOQUES) do if b == id then V4.sel = k end end
    end
    revisarMedallas()
    guardar()
end
Taller.V4.F.iniciar({
    juego = "minerogalactico", ancho = W, alto = H,
    materiales = {
        {id = "doomsita", nombre = "DOOMSITA", corto = "DOOMSITA", col = {0.7, 0.25, 1},
         tener = function() return save and save.doomsita or 0 end,
         gastar = function(n) save.doomsita = max(0, (save.doomsita or 0) - n) end},
        {id = "cobreesp", nombre = "COBRE ESPECIAL", corto = "COBRE", col = Taller.V4.COBRE},   -- lo guarda la FORJA
        {id = "dinero", nombre = "DINERO", dinero = true,
         tener = function() return save and save.dinero or 0 end,
         gastar = function(n) save.dinero = max(0, save.dinero - n) end},
    },
    recetas = Taller.V4.RECETAS,
    sonarMenu = function() sonar(SFX.menu) end,
    alFabricar = Taller.V4.alFabricar,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.oscuro, fondo = C.fondo},
})
-- al cargar: si la FORJA ya hizo un taladro, el taladro es tuyo (por si la partida se guardo antes)
Taller.V4.loadBase = love.load
function love.load(...)
    Taller.V4.loadBase(...)
    local V4 = Taller.V4
    V4.hornearCofres()
    V4.hornearBloques()
    if save and save.puntas then
        if V4.F.tiene("taladro_cobre") then save.puntas.cobre_esp = true end
        if V4.F.tiene("taladro_ds") then save.puntas.doomsita_f = true end
    end
end

-- ---------------------------------------------------------------- donde se abre la FORJA
-- PAUSA (antes de LOGROS), AJUSTES (antes de LOGROS), X en el menu, X en la tienda y X en la nave
for k, op in ipairs(PAUSA_OPS) do if op == "LOGROS" then table.insert(PAUSA_OPS, k, "FORJA"); break end end
for k, op in ipairs(Lob.AJUSTES) do if op == "LOGROS" then table.insert(Lob.AJUSTES, k, "FORJA"); break end end
Taller.V4.accionBase = accion
accion = function(a)
    local V4, e = Taller.V4, G.estado
    local F = V4.F
    if e == "pausa" and a == "aceptar" and PAUSA_OPS[G.menu.pausa] == "FORJA" then sonar(SFX.menu); F.pantalla(); return end
    if (e == "tienda" or e == "naveMenu") and (a == "teleporte" or a == "atacar") then F.pantalla(); return end
    if e == "titulo" and (a == "teleporte" or a == "atacar") and not G.nuevo and not G.lob.ayuda and not G.lob.fabricar then F.pantalla(); return end
    if e == "mina" and not G.cofre and not G.rescate then
        local en = G.entrada
        if a == "atacar" and en.arriba and V4.ponerBloque() then return end
        if a == "atacar" and en.abajo and V4.hayBloques() then V4.cambiarBloque(); return end
        if a == "dinamita" and F.cantidad("dinamita_ds") > 0 and metros() >= 1 and V4.dinamitaDS() then return end
    end
    return V4.accionBase(a)
end
Taller.V4.lobAccionBase = Lob.accion
function Lob.accion(a)
    local lob = G.lob
    if a == "aceptar" and not G.nuevo and lob.foco == "contenido" and Lob.TABS[lob.tab] == "AJUSTES" and Lob.AJUSTES[lob.ajusteSel] == "FORJA" then
        sonar(SFX.menu); Taller.V4.F.pantalla(); return
    end
    return Taller.V4.lobAccionBase(a)
end
Taller.V4.tiendaBase = Dib.tienda
function Dib.tienda(...)
    Taller.V4.tiendaBase(...)
    local s = Taller.V4.F.textoMenu()
    local t = Taller.V4.cat("tiendaF", "X ", s)
    texto(t, W - 4 - textoAncho(t), 3, 1, (s == "FORJA !") and C.naranja or C.gris)
end
Taller.V4.naveMenuBase = Dib.naveMenu
function Dib.naveMenu(...)
    Taller.V4.naveMenuBase(...)
    textoCentro((Taller.V4.F.textoMenu() == "FORJA !") and "X: FORJA !  PUEDES FABRICAR" or "X: FORJA", 176, 1, C.naranja)
end
-- en la PAUSA abajo: cuanto falta para que termine el evento
Taller.V4.pausaBase = Dib.pausa
function Dib.pausa(...)
    Taller.V4.pausaBase(...)
    local EV = Taller.V4.EV
    textoCentro(EV.textoAviso(), 180, 1, EV.activo() and C.rojo or C.gris)
end

-- ---------------------------------------------------------------- el menu: V4.0, cuanto falta del evento y lo NUEVO 4.0
Taller.V4.NOVEDAD = {   -- (antes no habia; salen una por una abajo del titulo)
    "NUEVO 4.0: LA FORJA. BOTON X",
    "NUEVO 4.0: COBRE ESPECIAL",
    "NUEVO 4.0: ESCALERAS Y ANTORCHAS",
    "NUEVO 4.0: CHOQUE DE PLANETAS",
    "NUEVO 4.0: COFRES NUEVOS",
    "NUEVO 4.0: GOLEM DE COBRE",
}
Taller.V4.tabBase = Dib.tabJugar
function Dib.tabJugar(...)
    Taller.V4.tabBase(...)
    local V4 = Taller.V4
    local d = Taller.GD.datos()
    if d.dentro or (d.ganado or 0) > 0 then return end   -- ahi esta el letrero de la GALAXIA DOOMSDAY
    local fase = floor(tiempo / 3) % 2
    if fase == 0 then
        local EV = V4.EV
        if EV.activo() then textoCentro(EV.textoAviso(), 58, 1, (floor(tiempo * 2) % 2 == 0) and C.rojo or C.naranja)
        else textoCentro("EL DOOMSDAY TERMINO. GRACIAS!", 58, 1, C.gris) end   -- (el aviso entero no cabe en el cuadro)
    else
        local s = V4.NOVEDAD[floor(tiempo / 6) % #V4.NOVEDAD + 1]
        textoCentro(s, 58, 1, V4.COBRE)
    end
end
-- QUE HAY DE NUEVO? (version 19)
for k, it in ipairs({
    {v = 19, col = C.rojo,     t = "4.0: CHOQUE DE PLANETAS",   d = "EL DOOMSDAY 2. EL REY DEL FIN CON MASCARA. SOLO HASTA EL 28 FEB",
        i = function(x, y) Taller.V4.EV.dibujarVillano(x, y - 7, 0.35, tiempo, "risa", false) end},
    {v = 19, col = C.naranja,  t = "LA FORJA",                  d = "TALADROS, ARMADURAS, MUNICION Y BLOQUES. BOTON X O EN LA PAUSA",
        i = function(x, y) color(C.gris); love.graphics.rectangle("fill", x - 5, y, 10, 3); love.graphics.rectangle("fill", x - 2, y + 3, 4, 3)
            color(C.naranja); love.graphics.rectangle("fill", x - 1, y - 6, 2, 6); color(C.amarillo); love.graphics.rectangle("fill", x - 3, y - 6, 6, 2) end},
    {v = 19, col = Taller.V4.COBRE, t = "COBRE ESPECIAL",       d = "MINERAL NUEVO: MAS EN LOS PLANETAS MEDIOS Y EN EL DOOMSDAY",
        i = function(x, y) love.graphics.setColor(1, 1, 1); love.graphics.draw(ATLAS, QUAD.e[1][1], x - 4, y - 4) end},
    {v = 19, col = C.amarillo, t = "BLOQUES",                   d = "ESCALERA, ANTORCHA, SOPORTE Y BLOQUE DE COBRE. ARRIBA+Y",
        i = function(x, y) Taller.V4.ICONO.escaleras(x - 8, y - 8) end},
    {v = 19, col = C.morado,   t = "COFRES NUEVOS",             d = "MADERA, HIERRO, CRISTAL, ORO Y EL COFRE DOOMSITA",
        i = function(x, y) Dib.cofreDibujo(x, y, Taller.V4.COL_DS, 0.75, false) end},
    {v = 19, col = Taller.V4.VENA, t = "GOLEM DE COBRE",        d = "ENEMIGO NUEVO. VENCELO Y SUELTA COBRE ESPECIAL",
        i = function(x, y) Taller.V4.dibGolem(x - 4, y - 5, false, tiempo * 4) end},
}) do table.insert(Taller.NV.LISTA, k, it) end

-- ---------------------------------------------------------------- LOGROS 4.0 (la lista ya los tiene; aqui se revisan)
function Taller.V4.revisarLogros(LG)
    local F = Taller.V4.F
    LG.progreso("forja_1", F.fabricadas or 0)
    LG.progreso("forja_10", F.fabricadas or 0)
    if F.tiene("taladro_ds") then LG.ganar("taladro_ds") end
    if F.material("cobreesp") > 0 then LG.ganar("cobre_1") end
end

Taller.V4.F.enganchar()
-- (4.0) fin

require("menurapido").poner({nombre = "MINERO GALACTICO", guardar = function() guardar() end})
