-- =====================================================================
-- ASPIRABOT  -  juego original de Maximoto Games para MaximotOS (LOVE 11.5)
-- =====================================================================
-- Eres ASPIRABOT, un robotito con una aspiradora en la espalda.
-- En cada pantalla hay enemigos: ASPIRALOS (manten B), y al soltar B
-- sale una BOLA que rueda y tumba a todos los que encuentre (COMBO!).
--   * 6 mundos x 8 etapas: CIUDAD, PLAYA, SELVA, HIELO, VOLCAN, ESPACIO
--   * un JEFE al final de cada mundo, estrellas por etapa, mapa de mundos
--   * TALLER con monedas: mejoras, bombas, escudos y pinturas
--   * letras S-U-P-E-R dan una vida extra
--   * modo SIN FIN que se desbloquea al vencer al jefe de la PLAYA
--   * CONTENIDO NUEVO: mundo 7 NUBES (jefe REY TRUENO), enemigos ERIZO,
--     SAPO, NUBE GRUNONA, ABEJA y ESCUDITO, armas COHETE, CONGELADOR,
--     DRON AMIGO y ESTRELLA (L1/R1 eligen, X/Y usan), poderes TRIPLE y VELOZ
--   * VERSION 2.0: ALAS (doble salto), GELATINA DORADA (lluvia de monedas),
--     poder RELOJ (tiempo lento), GORROS en el taller y RACHA de capturas
--   * VERSION 3.0 (3.0): evento DOOMSDAY "LA SUPER MUGRE" (tormenta de polvo +
--     MONTANA DE BASURA gigante con cuenta regresiva), gorro DOOMSDAY, enemigo
--     PELUSA, poderes MEGA ASPIRADORA y MONEDAS x2, mejora SUERTE, HORA DORADA,
--     gorros VAQUERO y CASCO, pinturas MENTA y GALAXIA
--     Y EL REY DEL FIN: escenas de cine, la basura se transforma en el jefe final
--     (traje azul), cristales DOOMSITA y la corona REY DEL FIN en el taller.
--     Mas: enemigo RATON TRAVIESO, poder LLUVIA DE MONEDAS, COFRE SORPRESA,
--     gorro PIRATA y letreros flotantes que ya no se enciman.
--   * VERSION 4.0 (4.0) "DOOMSDAY: CHOQUE DE PLANETAS": dos planetas chocan y el REY DEL FIN
--     trae su MASCARA DE METAL (evento.lua), lluvia de pedazos de planeta y enemigo PEDRUSCO,
--     evento por tiempo limitado (hasta el 28 de febrero de 2027), LA FORJA (forja.lua) con
--     TUERCAS y DOOMSITA, BLOQUES (PLATAFORMA y TORRETA), COFRES de MADERA, HIERRO, ORO y
--     DOOMSITA, pintura DOOMSITA y gorro CASCO DE PLANETA.
--
-- Consola: cruceta/stick camina, A salta (abajo+A baja de la plataforma),
--          B mantener = aspirar, soltar = disparar la bola,
--          X/Y bomba, START pausa, SELECT+START salir
-- PC:      flechas, Z salta, X aspira, C bomba, Enter pausa, Q/E pestanas
-- =====================================================================
local W, H = 200, 200
local T = 8                  -- tamano de un cuadro
local COLS, FILAS = 25, 23   -- 25 x 8 = 200 de ancho, 23 x 8 = 184 de alto
local OY = 16                -- arriba hay 16 pixeles para el marcador
local PISO = OY + (FILAS - 1) * T   -- y de arriba del piso (192)
local canvas
local escala, offX, offY = 3.6, 0, 0
local rnd = love.math.random
local floor, min, max, sin, cos, abs, sqrt, pi = math.floor, math.min, math.max, math.sin, math.cos, math.abs, math.sqrt, math.pi
local lg = love.graphics
local tiempo = 0
local save
local G = {estado = "titulo", entrada = {}, fueraTexto = 0, temblor = 0, flash = 0}
G.txAncho, G.txLimpio, G.txN = {}, {}, 0   -- (4.0) RAPIDEZ: el ancho y la limpieza de cada texto se calculan UNA vez

-- ------------------------------------------------------------------ colores
local C = {
    fondo    = {0.06, 0.06, 0.11},
    panel    = {0.12, 0.12, 0.2},
    panel2   = {0.18, 0.18, 0.28},
    negro    = {0, 0, 0},
    blanco   = {1, 1, 1},
    gris     = {0.55, 0.55, 0.65},
    oscuro   = {0.3, 0.3, 0.4},
    rojo     = {1, 0.25, 0.25},
    naranja  = {1, 0.62, 0.15},
    amarillo = {1, 0.9, 0.25},
    verde    = {0.3, 0.85, 0.45},
    azul     = {0.3, 0.55, 1},
    morado   = {0.65, 0.4, 1},
    rosa     = {1, 0.45, 0.8},
    cian     = {0.35, 0.95, 1},
}
local ARCOIRIS = {C.rojo, C.naranja, C.amarillo, C.verde, C.azul, C.morado}
local function color(c, a) lg.setColor(c[1], c[2], c[3], a or 1) end

local Arte = {}
-- (2.0) GORROS para el robot (se compran en el TALLER, pestana GORROS). El 1 es "sin gorro".
Arte.GORROS = {
    {nombre = "SIN GORRO", precio = 0},
    {nombre = "GORRA",     precio = 80,  spr = "gorra"},
    {nombre = "LAZO",      precio = 80,  spr = "lazo"},
    {nombre = "CHEF",      precio = 120, spr = "chef"},
    {nombre = "HELICE",    precio = 150, spr = "helice"},
    {nombre = "MAGO",      precio = 200, spr = "mago"},
    {nombre = "CORONA",    precio = 400, spr = "coronaG"},
    {nombre = "VAQUERO",   precio = 120, spr = "vaquero"},   -- (3.0)
    {nombre = "CASCO",     precio = 150, spr = "casco"},     -- (3.0)
    {nombre = "DOOMSDAY",  doom = true,  spr = "doomG"},     -- (3.0) solo se gana sobreviviendo al DOOMSDAY
    {nombre = "REY DEL FIN", dsita = 8,  spr = "reyG"},      -- (3.0) se compra con 8 DOOMSITAS (exclusivo del evento)
    {nombre = "PIRATA",    precio = 180, spr = "pirata"},    -- (3.0)
}

-- ------------------------------------------------------------------ fuente pixel 3x5 (la de los juegos Maximoto)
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
    ["<"]={"001","010","100","010","001"}, [" "]={"000","000","000","000","000"}, ["$"]={"011","110","010","011","110"},
    ["("]={"01","10","10","10","01"}, [")"]={"10","01","01","01","10"}, ["="]={"000","111","000","111","000"},
    ["'"]={"1","1","0","0","0"},
}
local function glifo(ch) return GLIFOS[ch] or GLIFOS[ch:upper()] or GLIFOS[" "] end

function Arte.crearFuente()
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
    Arte.fuente = lg.newImageFont(id, table.concat(chars), 1)
    Arte.fuente:setFilter("nearest", "nearest")
    local clase = {}
    for _, ch in ipairs(chars) do clase[#clase + 1] = ch:match("%w") and ch or ("%" .. ch) end
    Arte.raro = "[^" .. table.concat(clase) .. "]"
    lg.setFont(Arte.fuente)
end

local function textoAncho(s, t)
    -- (antes) return max(0, Arte.fuente:getWidth(s) - 1) * (t or 1)
    local a = G.txAncho[s]   -- (4.0) se mide una vez y se recuerda (los textos se repiten cada cuadro)
    if not a then
        a = max(0, Arte.fuente:getWidth(s) - 1)
        G.txN = G.txN + 1
        if G.txN > 800 then G.txAncho, G.txLimpio, G.txN = {}, {}, 0 end   -- tope: que no crezca para siempre
        G.txAncho[s] = a
    end
    return a * (t or 1)
end

-- todo el texto pasa por aqui; si algo se sale de la pantalla se cuenta (la prueba lo revisa)
local function texto(s, x, y, t, col, a)
    t = t or 1
    if col then color(col, a) end
    if type(s) ~= "string" then s = tostring(s) end
    -- (antes) if s:find(Arte.raro) then s = s:gsub(Arte.raro, " ") end
    local l = G.txLimpio[s]   -- (4.0) la letra rara se busca una sola vez por texto
    if not l then l = s:find(Arte.raro) and (s:gsub(Arte.raro, " ")) or s; G.txLimpio[s] = l end
    s = l
    x, y = floor(x), floor(y)
    if x < 0 or y < 0 or x + textoAncho(s, t) > W or y + 5 * t > H then
        G.fueraTexto = G.fueraTexto + 1; G.ultimoFuera = s
    end
    lg.print(s, x, y, 0, t, t)
end
local function textoCentro(s, y, t, col, a) texto(s, floor((W - textoAncho(s, t)) / 2), y, t, col, a) end
local function textoCentroEn(s, cx, y, col) texto(s, floor(cx - textoAncho(s) / 2), y, 1, col) end
local function textoSombra(s, x, y, col, t)
    t = t or 1
    texto(s, x + t, y + t, t, C.negro, 0.8); texto(s, x, y, t, col)
end
local function textoCentroSombra(s, y, col, t) textoSombra(s, floor((W - textoAncho(s, t)) / 2), y, col, t) end

local function textoArcoiris(s, y, t, ondula)
    local x = floor((W - textoAncho(s, t)) / 2)
    for i = 1, #s do
        local ch = s:sub(i, i)
        local dy = ondula and floor(sin(tiempo * 3 + i) * 2) or 0
        texto(ch, x + t, y + dy + t, t, C.negro, 0.7)
        texto(ch, x, y + dy, t, ARCOIRIS[(i - 1) % 6 + 1])
        x = x + (#glifo(ch)[1] + 1) * t
    end
end

local function envolver(s, ancho)
    local lineas, actual = {}, ""
    for palabra in tostring(s):gmatch("%S+") do
        local prueba = (actual == "") and palabra or (actual .. " " .. palabra)
        if textoAncho(prueba) > ancho and actual ~= "" then lineas[#lineas + 1] = actual; actual = palabra
        else actual = prueba end
    end
    if actual ~= "" then lineas[#lineas + 1] = actual end
    return lineas
end

-- numeros como texto sin crear basura cada cuadro: solo se rehace si cambia
local CACHE_NUM = {}
local function numTxt(clave, v, prefijo)
    local c = CACHE_NUM[clave]
    if not c then c = {}; CACHE_NUM[clave] = c end
    if c.v ~= v then c.v = v; c.s = (prefijo or "") .. tostring(v) end
    return c.s
end

-- ------------------------------------------------------------------ sonidos generados
local SFX = {}
local cargarSonidos, sonar, aireSonando, tocarMusica
do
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
local function cuadrada(f, t) return (sin(2 * pi * f * t) >= 0) and 1 or -1 end
local function ruido() return love.math.random() * 2 - 1 end

function cargarSonidos()
    SFX.salto   = generar(0.12, function(t, p) return cuadrada(330 + 500 * p, t) end, 0.07)
    SFX.captura = generar(0.16, function(t, p) return cuadrada(900 - 600 * p, t) * 0.7 + ruido() * 0.3 end, 0.09)
    SFX.disparo = generar(0.22, function(t, p) return ruido() * (1 - p) * 0.6 + cuadrada(200 + 300 * p, t) * 0.4 end, 0.12)
    SFX.golpe   = generar(0.14, function(t, p) return cuadrada(520 - 300 * p, t) end, 0.09)
    SFX.combo   = generar(0.3, function(t, p) return cuadrada(({784, 988, 1175, 1568})[min(4, floor(p * 4) + 1)], t) end, 0.08)
    SFX.moneda  = generar(0.12, function(t, p) return cuadrada((p < 0.35) and 1318 or 1760, t) end, 0.06)
    SFX.dulce   = generar(0.1, function(t, p) return cuadrada(660 + 660 * p, t) end, 0.06)
    SFX.poder   = generar(0.45, function(t, p) return cuadrada(400 + 900 * p, t) * ((floor(p * 16) % 2 == 0) and 1 or 0.5) end, 0.09)
    SFX.danio   = generar(0.3, function(t, p) return cuadrada(300 - 180 * p, t) * ((floor(p * 10) % 2 == 0) and 1 or 0.3) end, 0.13)
    SFX.boom    = generar(0.55, function(t, p) return ruido() * (1 - p) + cuadrada(55, t) * 0.5 end, 0.25)
    SFX.jefeGolpe = generar(0.2, function(t, p) return cuadrada(140 - 60 * p, t) * 0.7 + ruido() * 0.3 end, 0.16)
    SFX.menu    = generar(0.04, function(t) return cuadrada(660, t) end, 0.07)
    SFX.compra  = generar(0.35, function(t, p) return cuadrada((p < 0.3) and 988 or 1318, t) end, 0.1)
    SFX.no      = generar(0.18, function(t, p) return cuadrada((p < 0.5) and 220 or 165, t) end, 0.1)
    SFX.letra   = generar(0.25, function(t, p) return cuadrada((p < 0.5) and 1046 or 1318, t) end, 0.08)
    SFX.vida    = generar(0.9, function(t, p) return cuadrada(({523, 659, 784, 1046, 1318, 1568, 2093, 2093})[min(8, floor(p * 8) + 1)], t) end, 0.1)
    SFX.limpio  = generar(1.0, function(t, p) return cuadrada(({784, 659, 784, 1046, 988, 1046, 1318, 1318})[min(8, floor(p * 8) + 1)], t) end, 0.09)
    SFX.aire    = generar(0.5, function(t, p) return ruido() * (0.6 + 0.4 * sin(p * 40)) end, 0.05)
    SFX.aire:setLooping(true)
    SFX.bala    = generar(0.1, function(t, p) return cuadrada(900 - 500 * p, t) end, 0.05)
    -- (2.0) doble salto, gelatina dorada y reloj
    SFX.salto2  = generar(0.16, function(t, p) return cuadrada(520 + 900 * p, t) * ((floor(p * 6) % 2 == 0) and 1 or 0.6) end, 0.07)
    SFX.dorada  = generar(0.6, function(t, p) return cuadrada(({1318, 1568, 1760, 2093, 1760, 2093})[min(6, floor(p * 6) + 1)], t) end, 0.07)
    SFX.reloj   = generar(0.5, function(t, p) return cuadrada((floor(p * 8) % 2 == 0) and 1046 or 784, t) * ((floor(p * 16) % 2 == 0) and 1 or 0) end, 0.07)
    -- (3.0) sirena del DOOMSDAY (sube y baja) y premio grande
    SFX.sirena  = generar(1.2, function(t, p) return cuadrada(520 + 380 * abs(sin(p * pi * 2)), t) end, 0.08)
    SFX.premioDoom = generar(1.2, function(t, p) return cuadrada(({523, 659, 784, 1046, 784, 1046, 1318, 1568, 2093, 2093})[min(10, floor(p * 10) + 1)], t) end, 0.1)
end

local voces = {}
function sonar(s)
    if not s or not save or not save.sonido then return end
    local p = voces[s]
    if not p then p = {i = 0}; voces[s] = p end
    p.i = p.i % 4 + 1
    local v = p[p.i]
    if not v then v = s:clone(); p[p.i] = v end
    v:stop(); v:play()
end
function aireSonando(si)
    if not SFX.aire then return end
    if si and save.sonido then
        if not SFX.aire:isPlaying() then SFX.aire:play() end
    elseif SFX.aire:isPlaying() then SFX.aire:stop() end
end

-- ------------------------------------------------------------------ musica (chiptune original, se compone la primera vez que suena)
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
        local base = (s - 1) * porPaso
        for i = 0, porPaso - 1 do
            local p = i / porPaso
            local v = 0
            if fm then
                fase1 = fase1 + fm / sr
                v = v + ((fase1 % 1 < 0.5) and 0.07 or -0.07) * (1 - p * 0.6)
            end
            if fb then
                fase2 = fase2 + fb / sr
                v = v + (4 * abs(fase2 % 1 - 0.5) - 1) * 0.15 * (1 - p * 0.3)
            end
            if bateria and s % 4 == 1 and p < 0.3 then
                semilla = (semilla * 1103515245 + 12345) % 2147483648
                v = v + (semilla / 2147483648 - 0.5) * 0.08 * (1 - p * 3)
            end
            sd:setSample(base + i, max(-1, min(1, v)))
        end
    end
    local src = love.audio.newSource(sd, "static")
    src:setLooping(true)
    src:setVolume(0.8)
    return src
end
local function patronBajo(raices)
    local t = {}
    for _, r in ipairs(raices) do
        for k = 0, 15 do
            if k % 4 == 0 then t[#t + 1] = r elseif k % 4 == 2 then t[#t + 1] = r + 7 else t[#t + 1] = false end
        end
    end
    return t
end
local _ = false
local PARTITURAS = {
    titulo = {120, {0,_,4,_,7,_,9,_, 7,_,4,_,7,_,_,_, 5,_,9,_,12,_,9,_, 7,_,_,_,_,_,_,_,
                    0,_,4,_,7,_,9,_, 12,_,11,_,9,_,7,_, 5,_,4,_,2,_,4,_, 0,_,_,_,_,_,_,_}, 392, {0, 0, 5, 7}, 98, false},
    mundoA = {132, {0,_,0,2,4,_,0,_, 7,_,_,5,4,_,2,_, 0,_,0,2,4,_,7,_, 9,_,7,_,_,_,_,_,
                    9,_,9,7,5,_,4,_, 2,_,4,_,5,_,_,_, 7,_,5,_,4,_,2,_, 0,_,_,_,_,_,_,_}, 330, {0, 5, 7, 0}, 82, true},
    mundoB = {116, {0,_,3,_,5,_,7,_, 10,_,7,_,5,_,3,_, 5,_,7,_,3,_,0,_, -2,_,0,_,_,_,_,_,
                    0,_,3,_,5,_,7,_, 12,_,10,_,7,_,5,_, 3,_,5,_,7,_,10,_, 7,_,_,_,_,_,_,_}, 294, {0, -2, 3, 5}, 73, true},
    mundoC = {140, {0,_,7,_,12,_,7,_, 0,_,7,_,10,_,8,_, 5,_,12,_,17,_,12,_, 3,_,10,_,15,_,14,_,
                    0,_,7,_,12,_,7,_, 0,_,7,_,10,_,12,_, 13,_,12,_,10,_,8,_, 7,_,_,_,_,_,_,_}, 262, {0, 0, 5, 3}, 65, true},
    jefe   = {150, {0,_,0,_,6,_,0,_, 5,_,0,_,3,_,2,_, 0,_,0,_,6,_,0,_, 7,_,6,_,5,_,3,_,
                    0,_,12,_,0,_,11,_, 0,_,10,_,0,_,9,_, 8,_,7,_,6,_,5,_, 6,_,_,_,_,_,_,_}, 262, {0, 0, 1, -1}, 65, true},
    taller = {108, {0,_,4,_,7,_,4,_, 9,_,7,_,4,_,_,_, 2,_,5,_,9,_,5,_, 11,_,_,_,7,_,_,_,
                    0,_,4,_,7,_,12,_, 11,_,9,_,7,_,4,_, 5,_,7,_,4,_,2,_, 0,_,_,_,_,_,_,_}, 440, {0, 2, 7, 0}, 110, false},
    -- NUEVO: musica del mundo 7 NUBES
    mundoD = {126, {7,_,9,_,12,_,9,_, 7,_,4,_,2,_,4,_, 5,_,7,_,9,_,12,_, 14,_,_,_,12,_,_,_,
                    7,_,9,_,12,_,14,_, 16,_,14,_,12,_,9,_, 7,_,5,_,4,_,2,_, 0,_,_,_,_,_,_,_}, 349, {0, -3, 5, 7}, 87, true},
}
function tocarMusica(nombre)
    G.musicaPedida = nombre
    local m = nil
    if save and save.musica and nombre then
        m = MUS[nombre]
        if not m and PARTITURAS[nombre] then
            local p = PARTITURAS[nombre]
            m = componer(p[1], p[2], p[3], patronBajo(p[4]), p[5], p[6])
            MUS[nombre] = m
        end
    end
    if m == musicaActual then return end
    if musicaActual then musicaActual:stop() end
    musicaActual = m
    if m then m:play() end
end
end -- sonido

-- ------------------------------------------------------------------ datos del juego
local MUNDOS = {
    {nombre = "CIUDAD",  tipos = {"gelatina", "bicho", "robot"},        musica = "mundoA", dulces = {1, 2, 8},
     cielo = {{0.98, 0.62, 0.36}, {0.55, 0.3, 0.55}, {0.2, 0.15, 0.35}}, plat = {{0.62, 0.66, 0.72}, {0.36, 0.4, 0.5}, {0.2, 0.22, 0.3}}},
    {nombre = "PLAYA",   tipos = {"bicho", "gelatina", "globo"},        musica = "mundoA", dulces = {5, 3, 7},
     cielo = {{0.45, 0.8, 1}, {0.65, 0.9, 1}, {0.95, 0.95, 0.85}}, plat = {{0.95, 0.78, 0.45}, {0.72, 0.48, 0.25}, {0.45, 0.28, 0.15}}},
    {nombre = "SELVA",   tipos = {"bicho", "gelatina", "fantasmita"},   musica = "mundoB", dulces = {1, 6, 5},
     cielo = {{0.25, 0.55, 0.35}, {0.15, 0.4, 0.28}, {0.08, 0.22, 0.16}}, plat = {{0.45, 0.82, 0.3}, {0.5, 0.33, 0.18}, {0.3, 0.19, 0.1}}},
    {nombre = "HIELO",   tipos = {"globo", "gelatina", "robot"},        musica = "mundoB", dulces = {3, 4, 7}, hielo = true,
     cielo = {{0.75, 0.88, 1}, {0.55, 0.72, 0.95}, {0.35, 0.5, 0.8}}, plat = {{0.92, 0.98, 1}, {0.55, 0.8, 0.95}, {0.3, 0.5, 0.75}}},
    {nombre = "VOLCAN",  tipos = {"fantasmita", "bicho", "robot"},      musica = "mundoC", dulces = {4, 8, 2},
     cielo = {{0.45, 0.1, 0.1}, {0.25, 0.06, 0.08}, {0.1, 0.03, 0.05}}, plat = {{0.5, 0.42, 0.42}, {0.3, 0.24, 0.26}, {0.16, 0.12, 0.14}}},
    {nombre = "ESPACIO", tipos = {"globo", "robot", "fantasmita", "gelatina"}, musica = "mundoC", dulces = {6, 7, 4}, espacio = true,
     cielo = {{0.12, 0.05, 0.25}, {0.05, 0.03, 0.14}, {0.01, 0.01, 0.05}}, plat = {{0.55, 0.6, 0.95}, {0.3, 0.32, 0.6}, {0.15, 0.15, 0.35}}},
    -- NUEVO: mundo 7, reino de las nubes (se abre al vencer al OVNI SUPREMO)
    {nombre = "NUBES",   tipos = {"nube", "abeja", "erizo", "rana", "escudito"}, musica = "mundoD", dulces = {3, 6, 7},
     cielo = {{0.5, 0.72, 1}, {0.72, 0.84, 1}, {1, 0.86, 0.92}}, plat = {{1, 1, 1}, {0.86, 0.88, 0.98}, {0.62, 0.66, 0.86}}},
}
-- NUEVO: desde la etapa 4 de cada mundo viejo sale tambien un enemigo nuevo
MUNDOS[1].nuevo = "escudito"; MUNDOS[2].nuevo = "rana"; MUNDOS[3].nuevo = "abeja"
MUNDOS[4].nuevo = "erizo"; MUNDOS[5].nuevo = "nube"; MUNDOS[6].nuevo = "abeja"
local ETAPAS = 8
local TOTAL_ETAPAS = #MUNDOS * ETAPAS

local DIFS = {
    {nombre = "FACIL",   corazones = 4, vel = 0.7,  enojo = 40, jefeHp = 0.6, premio = 0.18, desc = "PARA EMPEZAR: ENEMIGOS LENTOS"},
    {nombre = "NORMAL",  corazones = 3, vel = 0.9,  enojo = 26, jefeHp = 1.0, premio = 0.12, desc = "UN RETO JUSTO"},
    {nombre = "DIFICIL", corazones = 2, vel = 1.12, enojo = 16, jefeHp = 1.4, premio = 0.08, desc = "SOLO PARA EXPERTOS"},
}

local ENEMIGOS = {
    gelatina   = {nombre = "GELATINA",   vel = 32, peso = 0.8, puntos = 100},
    bicho      = {nombre = "BICHO",      vel = 38, peso = 1.0, puntos = 150},
    robot      = {nombre = "ROBOT LOCO", vel = 50, peso = 1.3, puntos = 200},
    fantasmita = {nombre = "FANTASMITA", vel = 24, peso = 1.1, puntos = 200, vuela = true},
    globo      = {nombre = "GLOBO",      vel = 28, peso = 0.9, puntos = 150, vuela = true},
    -- NUEVOS
    erizo      = {nombre = "ERIZO",      vel = 30, peso = 1.0, puntos = 250},              -- se hace bola y rueda: asi no se aspira
    rana       = {nombre = "SAPO",       vel = 34, peso = 1.0, puntos = 200},              -- salta hacia ti
    nube       = {nombre = "NUBE GRUNONA", vel = 26, peso = 0.9, puntos = 250, vuela = true}, -- te tira gotas desde arriba
    abeja      = {nombre = "ABEJA",      vel = 34, peso = 0.8, puntos = 250, vuela = true}, -- zumba y se lanza contra ti
    escudito   = {nombre = "ESCUDITO",   vel = 22, peso = 1.2, puntos = 300},              -- con escudo: aspiralo por la espalda
    -- (2.0) GELATINA DORADA: sale a veces, huye de ti y no hace dano. Si la atrapas: lluvia de monedas
    dorada     = {nombre = "GELATINA DORADA", vel = 46, peso = 0.75, puntos = 1000},
    -- (3.0) PELUSA: bolita de polvo facil de aspirar, suelta monedas extra (sale en el DOOMSDAY y en etapas 6-7)
    pelusa     = {nombre = "PELUSA", vel = 30, peso = 0.6, puntos = 120},
    -- (3.0) RATON TRAVIESO: corre muy rapido, pesa poquito y suelta 2 monedas (etapas 3 a 5)
    raton      = {nombre = "RATON TRAVIESO", vel = 58, peso = 0.5, puntos = 180},
}

local DULCES = {
    {id = "manzana", pts = 100}, {id = "dona", pts = 200}, {id = "helado", pts = 300}, {id = "pastel", pts = 500},
    {id = "sandia", pts = 250}, {id = "cereza", pts = 150}, {id = "paleta", pts = 400}, {id = "galleta", pts = 120},
}

-- (antes) local PODERES = {"turbo", "tanque", "escudo", "iman", "bomba", "corazon"}
-- (antes) local PODERES = {"turbo", "tanque", "escudo", "iman", "bomba", "corazon", "triple", "veloz", "cohete"}
-- (antes) local PODERES = {"turbo", "tanque", "escudo", "iman", "bomba", "corazon", "triple", "veloz", "cohete", "reloj"}   -- (2.0) RELOJ
-- (antes) local PODERES = {"turbo", "tanque", "escudo", "iman", "bomba", "corazon", "triple", "veloz", "cohete", "reloj", "mega", "doble"}   -- (3.0) MEGA y DOBLE
local PODERES = {"turbo", "tanque", "escudo", "iman", "bomba", "corazon", "triple", "veloz", "cohete", "reloj", "mega", "doble", "lluvia"}   -- (3.0) MEGA, DOBLE y LLUVIA
local NOMBRE_PODER = {lluvia = "LLUVIA DE MONEDAS!", turbo = "ASPIRADORA TURBO!", tanque = "TANQUE GRANDE!", escudo = "ESCUDO!", iman = "IMAN!", bomba = "+1 BOMBA", corazon = "+1 CORAZON",
    triple = "BOLA TRIPLE!", veloz = "SUPER VELOZ!", cohete = "+1 COHETE", reloj = "TIEMPO LENTO!",
    mega = "MEGA ASPIRADORA!", doble = "MONEDAS x2!"}   -- (3.0)

local PALABRA = {"S", "U", "P", "E", "R"}

local MEJORAS = {
    {id = "motor",    nombre = "MOTOR",     max = 5, precios = {40, 90, 160, 260},  desc = "ASPIRA MAS RAPIDO A LOS ENEMIGOS."},
    {id = "tanque",   nombre = "TANQUE",    max = 3, precios = {120, 300},          desc = "CABEN MAS ENEMIGOS: LA BOLA SALE MAS GRANDE."},
    {id = "potencia", nombre = "POTENCIA",  max = 4, precios = {80, 180, 320},      desc = "LA BOLA PEGA MAS FUERTE A LOS JEFES Y REBOTA MAS."},
    {id = "botas",    nombre = "BOTAS",     max = 3, precios = {60, 150},           desc = "SALTAS MAS ALTO."},
    {id = "corazon",  nombre = "CORAZONES", max = 3, precios = {150, 350},          desc = "EMPIEZAS CADA ETAPA CON UN CORAZON MAS."},
    {id = "iman",     nombre = "IMAN",      max = 4, precios = {50, 110, 200},      desc = "JALA MONEDAS Y DULCES DESDE MAS LEJOS."},
    -- (2.0) ALAS: doble salto (las partidas viejas empiezan en NV 1 = sin alas)
    {id = "alas",     nombre = "ALAS",      max = 2, precios = {220},               desc = "DOBLE SALTO! EN EL AIRE PULSA A OTRA VEZ."},
    -- (3.0) SUERTE: los enemigos sueltan mas poderes y letras
    {id = "suerte",   nombre = "SUERTE",    max = 4, precios = {100, 220, 400},     desc = "LOS ENEMIGOS SUELTAN MAS PODERES Y LETRAS."},
}
local OBJETOS = {
    {id = "bombas",  nombre = "BOMBA",      precio = 60,  max = 9, desc = "X O Y: EXPLOTA, TUMBA A LOS CERCANOS Y MAREA A LOS DEMAS."},
    {id = "escudos", nombre = "ESCUDO",     precio = 80,  max = 5, desc = "EMPIEZAS LA SIGUIENTE ETAPA CON UN ESCUDO."},
    {id = "vidas",   nombre = "VIDA EXTRA", precio = 200, max = 9, desc = "UNA VIDA MAS PARA SEGUIR JUGANDO."},
    -- NUEVAS ARMAS (se abren al vencer al jefe del mundo "jefe")
    {id = "cohetes",     nombre = "COHETE",     precio = 50,  max = 9, jefe = 1, desc = "L1/R1 ELIGE EL ARMA, X O Y LA USA. EL COHETE VA DERECHO Y TUMBA AL PRIMERO."},
    {id = "hielos",      nombre = "CONGELADOR", precio = 70,  max = 9, jefe = 2, desc = "CONGELA A TODOS UN RATO. CONGELADOS SE ASPIRAN MUY RAPIDO."},
    {id = "drones",      nombre = "DRON AMIGO", precio = 90,  max = 9, jefe = 3, desc = "UN DRON TE SIGUE 20 SEGUNDOS Y MAREA A LOS ENEMIGOS CON CHISPAS."},
    {id = "invencibles", nombre = "ESTRELLA",   precio = 120, max = 5, jefe = 4, desc = "8 SEGUNDOS SIN DANO. TUMBAS A TODOS LOS QUE TOQUES."},
}
-- NUEVO: armas que se eligen con L1/R1 en el juego y se usan con X/Y
local ARMAS = {
    {save = "bombas",      nombre = "BOMBA",    icono = "bomba"},
    {save = "cohetes",     nombre = "COHETE",   icono = "cohete",    jefe = 1},
    {save = "hielos",      nombre = "HIELO",    icono = "hielo",     jefe = 2},
    {save = "drones",      nombre = "DRON",     icono = "dron",      jefe = 3},
    {save = "invencibles", nombre = "ESTRELLA", icono = "estrellaI", jefe = 4},
}
for k, a in ipairs(ARMAS) do a.pref = a.nombre .. " "; a.clave = "arma" .. k end   -- textos hechos una vez (sin basura en el HUD)
local PINTURAS = {
    {nombre = "AZUL",     precio = 0,   c1 = {0.35, 0.65, 1},    c2 = {0.2, 0.38, 0.75}},
    {nombre = "ROJO",     precio = 100, c1 = {1, 0.4, 0.35},     c2 = {0.7, 0.2, 0.2}},
    {nombre = "VERDE",    precio = 100, c1 = {0.45, 0.9, 0.45},  c2 = {0.2, 0.6, 0.3}},
    {nombre = "AMARILLO", precio = 150, c1 = {1, 0.88, 0.3},     c2 = {0.8, 0.6, 0.15}},
    {nombre = "MORADO",   precio = 150, c1 = {0.72, 0.5, 1},     c2 = {0.45, 0.28, 0.75}},
    {nombre = "ROSA",     precio = 200, c1 = {1, 0.6, 0.85},     c2 = {0.8, 0.35, 0.6}},
    {nombre = "BLANCO",   precio = 250, c1 = {0.95, 0.95, 0.98}, c2 = {0.65, 0.68, 0.78}},
    {nombre = "DORADO",   precio = 500, c1 = {1, 0.8, 0.2},      c2 = {0.75, 0.5, 0.1}},
    {nombre = "MENTA",    precio = 300, c1 = {0.55, 1, 0.85},    c2 = {0.25, 0.7, 0.6}},    -- (3.0)
    {nombre = "GALAXIA",  precio = 600, c1 = {0.4, 0.3, 0.85},   c2 = {0.15, 0.1, 0.4}},    -- (3.0)
}

-- formas de las pantallas: {fila, columna inicial, columna final}
-- (columnas 2..24 son el interior; filas 7..20 las plataformas, la 23 es el piso)
local PATRONES = {
    {{19, 2, 8}, {19, 18, 24}, {15, 9, 17}, {11, 2, 8}, {11, 18, 24}, {7, 9, 17}},
    {{19, 5, 21}, {15, 2, 9}, {15, 17, 24}, {11, 6, 20}, {7, 2, 7}, {7, 19, 24}},
    {{19, 2, 6}, {19, 11, 15}, {19, 20, 24}, {15, 4, 10}, {15, 16, 22}, {11, 2, 6}, {11, 11, 15}, {11, 20, 24}, {7, 7, 19}},
    {{19, 2, 14}, {15, 12, 24}, {11, 2, 14}, {7, 12, 24}},
    {{19, 3, 23}, {15, 6, 20}, {11, 9, 17}, {7, 11, 15}},
    {{19, 2, 7}, {19, 19, 24}, {17, 10, 16}, {13, 3, 9}, {13, 17, 23}, {9, 10, 16}},
    {{19, 2, 5}, {19, 9, 17}, {19, 21, 24}, {15, 2, 10}, {15, 16, 24}, {11, 6, 20}, {7, 2, 9}, {7, 17, 24}},
    {{19, 6, 10}, {19, 16, 20}, {15, 2, 5}, {15, 11, 15}, {15, 21, 24}, {11, 6, 10}, {11, 16, 20}, {7, 2, 5}, {7, 11, 15}, {7, 21, 24}},
    {{20, 3, 8}, {20, 18, 23}, {17, 9, 17}, {14, 3, 8}, {14, 18, 23}, {11, 9, 17}, {8, 3, 8}, {8, 18, 23}},
    {{19, 2, 4}, {19, 8, 18}, {19, 22, 24}, {15, 2, 4}, {15, 10, 16}, {15, 22, 24}, {11, 2, 4}, {11, 8, 18}, {11, 22, 24}, {7, 2, 10}, {7, 16, 24}},
}
local PATRON_JEFE = {{19, 2, 6}, {19, 20, 24}, {15, 6, 10}, {15, 16, 20}}

-- ------------------------------------------------------------------ guardado
local porDefecto, guardar, cargarGuardado
do
function porDefecto()
    local s = {monedas = 0, vidas = 3, dif = 2, musica = true, sonido = true, pintura = 1,
        bombas = 1, escudos = 0, recordSinFin = 0, olaSinFin = 0, puntos = 0, mundo = 1,
        estrellas = {}, jefes = {}, letras = {}, pinturas = {true}, sinFin = false, finVisto = false}
    for i = 1, TOTAL_ETAPAS do s.estrellas[i] = 0 end
    for _, m in ipairs(MEJORAS) do s[m.id] = 1 end
    -- NUEVO: armas nuevas, arma elegida y final del mundo 7
    s.cohetes, s.hielos, s.drones, s.invencibles, s.arma, s.finVisto2 = 0, 0, 0, 0, 1, false
    s.gorro, s.gorros = 1, {true}   -- (2.0) gorros
    s.doomsday = 0   -- (3.0) cuantos DOOMSDAY sobreviviste
    s.doomsita, s.reyes = 0, 0   -- (3.0) cristales DOOMSITA y veces que venciste al REY DEL FIN
    return s
end

local function entero(v, a, b, def)
    if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return def end
    return max(a, min(b, floor(v)))
end
local function bits(t, n) local r = {} for i = 1, n do r[i] = t[i] and "1" or "0" end return table.concat(r) end
local function leerBits(s, n) local t = {} if type(s) == "string" then for i = 1, n do t[i] = s:sub(i, i) == "1" end end return t end

local ARCHIVO, RESPALDO = "partida.lua", "partida-respaldo.lua"

local function textoGuardado()
    local partes = {"return {"}
    local function poner(k, v)
        if type(v) == "string" then partes[#partes + 1] = k .. "=" .. string.format("%q", v) .. ","
        else partes[#partes + 1] = k .. "=" .. tostring(v) .. "," end
    end
    -- (antes) for _, k in ipairs({"monedas", "vidas", "dif", "musica", "sonido", "pintura", "bombas", "escudos",
    -- (antes)     "recordSinFin", "olaSinFin", "puntos", "mundo", "sinFin", "finVisto"}) do poner(k, save[k]) end
    -- (antes) for _, k in ipairs({"monedas", "vidas", "dif", "musica", "sonido", "pintura", "bombas", "escudos",
    -- (antes)     "recordSinFin", "olaSinFin", "puntos", "mundo", "sinFin", "finVisto",
    -- (antes)     "cohetes", "hielos", "drones", "invencibles", "arma", "finVisto2"}) do poner(k, save[k]) end
    -- (antes) for _, k in ipairs({"monedas", "vidas", "dif", "musica", "sonido", "pintura", "bombas", "escudos",
    -- (antes)     "recordSinFin", "olaSinFin", "puntos", "mundo", "sinFin", "finVisto",
    -- (antes)     "cohetes", "hielos", "drones", "invencibles", "arma", "finVisto2", "gorro"}) do poner(k, save[k]) end   -- (2.0) gorro
    for _, k in ipairs({"monedas", "vidas", "dif", "musica", "sonido", "pintura", "bombas", "escudos",
        "recordSinFin", "olaSinFin", "puntos", "mundo", "sinFin", "finVisto",
        "cohetes", "hielos", "drones", "invencibles", "arma", "finVisto2", "gorro", "doomsday", "doomsita", "reyes"}) do poner(k, save[k]) end   -- (3.0) doomsday, doomsita y reyes
    poner("gorros", bits(save.gorros, #Arte.GORROS))   -- (2.0)
    for _, m in ipairs(MEJORAS) do poner(m.id, save[m.id]) end
    local e = {}
    for i = 1, TOTAL_ETAPAS do e[i] = tostring(save.estrellas[i] or 0) end
    poner("estrellas", table.concat(e))
    poner("jefes", bits(save.jefes, #MUNDOS))
    poner("letras", bits(save.letras, #PALABRA))
    poner("pinturas", bits(save.pinturas, #PINTURAS))
    partes[#partes + 1] = "}"
    return table.concat(partes)
end

function guardar()
    if not save then return end
    local txt = textoGuardado()
    -- primero el respaldo, luego el bueno: si se apaga a medias uno de los dos queda entero
    love.filesystem.write(RESPALDO, txt)
    love.filesystem.write(ARCHIVO, txt)
end

local function leerArchivo(nombre)
    if not love.filesystem.getInfo(nombre) then return nil end
    local ok, d = pcall(function()
        local f = love.filesystem.load(nombre)
        setfenv(f, {})          -- el archivo no puede tocar nada del juego
        return f()
    end)
    if ok and type(d) == "table" then return d end
    return nil
end

function cargarGuardado()
    save = porDefecto()
    local d = leerArchivo(ARCHIVO) or leerArchivo(RESPALDO)
    if not d then return false end
    save.monedas = entero(d.monedas, 0, 999999, 0)
    save.vidas = entero(d.vidas, 1, 9, 3)
    save.dif = entero(d.dif, 1, #DIFS, 2)
    if type(d.musica) == "boolean" then save.musica = d.musica end
    if type(d.sonido) == "boolean" then save.sonido = d.sonido end
    save.bombas = entero(d.bombas, 0, 9, 1)
    save.escudos = entero(d.escudos, 0, 5, 0)
    save.recordSinFin = entero(d.recordSinFin, 0, 99999999, 0)
    save.olaSinFin = entero(d.olaSinFin, 0, 9999, 0)
    save.puntos = entero(d.puntos, 0, 999999999, 0)
    save.mundo = entero(d.mundo, 1, #MUNDOS, 1)
    save.sinFin = d.sinFin == true
    save.finVisto = d.finVisto == true
    for _, m in ipairs(MEJORAS) do save[m.id] = entero(d[m.id], 1, m.max, 1) end
    if type(d.estrellas) == "string" then
        for i = 1, TOTAL_ETAPAS do save.estrellas[i] = entero(tonumber(d.estrellas:sub(i, i)), 0, 3, 0) end
    end
    save.jefes = leerBits(d.jefes, #MUNDOS)
    save.letras = leerBits(d.letras, #PALABRA)
    save.pinturas = leerBits(d.pinturas, #PINTURAS); save.pinturas[1] = true
    save.pintura = entero(d.pintura, 1, #PINTURAS, 1)
    if not save.pinturas[save.pintura] then save.pintura = 1 end
    if save.jefes[2] then save.sinFin = true end
    -- NUEVO (si no estan, se quedan en 0: las partidas viejas cargan igual)
    save.cohetes = entero(d.cohetes, 0, 9, 0)
    save.hielos = entero(d.hielos, 0, 9, 0)
    save.drones = entero(d.drones, 0, 9, 0)
    save.invencibles = entero(d.invencibles, 0, 5, 0)
    save.arma = entero(d.arma, 1, #ARMAS, 1)
    save.finVisto2 = d.finVisto2 == true
    -- (2.0) gorros (si no estan: sin gorro)
    save.gorros = leerBits(d.gorros, #Arte.GORROS); save.gorros[1] = true
    save.gorro = entero(d.gorro, 1, #Arte.GORROS, 1)
    if not save.gorros[save.gorro] then save.gorro = 1 end
    save.doomsday = entero(d.doomsday, 0, 9999, 0)   -- (3.0) si no esta: 0
    save.doomsita = entero(d.doomsita, 0, 99999, 0)
    save.reyes = entero(d.reyes, 0, 9999, 0)
    return true
end
end -- guardado

local function etapaIdx(m, e) return (m - 1) * ETAPAS + e end
local function etapaAbierta(m, e)
    local i = etapaIdx(m, e)
    return i == 1 or (save.estrellas[i - 1] or 0) > 0
end
local function mundoAbierto(m) return etapaAbierta(m, 1) end
local function totalEstrellas()
    local n = 0
    for i = 1, TOTAL_ETAPAS do n = n + (save.estrellas[i] or 0) end
    return n
end
local function capacidad() return 3 + save.tanque + ((G.j and G.j.tanqueGrande) and 2 or 0) end
local function maxCorazones() return DIFS[save.dif].corazones + save.corazon - 1 end
local function dif() return DIFS[save.dif] end

local function avisar(txt, col, dur)
    G.aviso = {txt = txt, col = col or C.blanco, t = dur or 2}
end

-- =====================================================================
-- ARTE: todo se dibuja con codigo una sola vez en un ATLAS (una imagen)
-- y en cada cuadro se pinta con un solo SpriteBatch
-- =====================================================================
do -- arte
local PAL = {
    k = {0.08, 0.07, 0.12}, w = {1, 1, 1}, g = {0.78, 0.8, 0.87}, G = {0.42, 0.44, 0.52},
    r = {0.95, 0.27, 0.3}, R = {0.6, 0.12, 0.18}, o = {1, 0.6, 0.2}, y = {1, 0.9, 0.3}, Y = {0.82, 0.6, 0.15},
    l = {0.48, 0.9, 0.35}, L = {0.2, 0.58, 0.25}, b = {0.32, 0.58, 1}, B = {0.16, 0.3, 0.68},
    c = {0.5, 0.95, 1}, C = {0.1, 0.22, 0.38}, m = {1, 0.52, 0.76}, p = {0.75, 0.55, 1}, P = {0.45, 0.3, 0.72},
    n = {0.68, 0.44, 0.24}, N = {0.42, 0.25, 0.12},
}
local CONTORNO = PAL.k

local SPR = {
    robot = {
        idle = {
            "......y.....",
            "......G.....",
            "...XXXXXX...",
            "..XXXXXXXX..",
            "gGXCCCCCCX..",
            "gyXCCwCCwX..",
            "gGXCCCCCCX..",
            "gGxXXXXXXx..",
            "gG.xXXXXxGG.",
            ".g..XxxX....",
            "....X..X....",
            "...xx..xx...",
        },
        paso1 = {
            "......y.....",
            "......G.....",
            "...XXXXXX...",
            "..XXXXXXXX..",
            "gGXCCCCCCX..",
            "gyXCCwCCwX..",
            "gGXCCCCCCX..",
            "gGxXXXXXXx..",
            "gG.xXXXXxGG.",
            ".g..XxxX....",
            "...X....X...",
            "..xx....xx..",
        },
        paso2 = {
            "............",
            "......y.....",
            "...XXXXXX...",
            "..XXXXXXXX..",
            "gGXCCCCCCX..",
            "gyXCCwCCwX..",
            "gGXCCCCCCX..",
            "gGxXXXXXXx..",
            "gG.xXXXXxGG.",
            ".g..XxxX....",
            ".....XX.....",
            ".....xx.....",
        },
        salto = {
            ".....y......",
            "......G.....",
            "...XXXXXX...",
            "..XXXXXXXX..",
            "gGXCCCCCCX..",
            "gyXCCwCCwX..",
            "gGXCCCCCCXG.",
            "gGxXXXXXXxG.",
            "gG.xXXXXx...",
            ".g.XXxxXX...",
            "...x....x...",
            "............",
        },
        aspira = {
            "......y.....",
            "......G.....",
            "...XXXXXX...",
            "..XXXXXXXX..",
            "gGXCCCCCCX..",
            "gyXCCwCCwX..",
            "gGXCCCCCCX..",
            "gGxXXXXXXxGG",
            "gG.xXXXXxGgG",
            ".g..XxxX..GG",
            "....X..X....",
            "...xx..xx...",
        },
    },
    gelatina = {
        {
            "............",
            "............",
            "....llll....",
            "...llllll...",
            "..lwllllll..",
            "..lwlkllkl..",
            ".llllkllkll.",
            ".llllllllll.",
            ".lllLLLLlll.",
            ".LllllllllL.",
            "..LLLLLLLL..",
            "............",
        },
        {
            "............",
            "............",
            "............",
            "............",
            "...llllll...",
            ".lwllllllll.",
            "llwllkllklll",
            "lllllkllklll",
            "llllllllllll",
            "lllLLLLLLlll",
            ".LLLLLLLLLL.",
            "............",
        },
    },
    fantasmita = {
        {
            "....wwww....",
            "..wwwwwwww..",
            ".wwwwwwwwww.",
            ".wwkwwwwkww.",
            ".wwkwwwwkww.",
            ".wmwwwwwwmw.",
            ".wwwwrrwwww.",
            ".wwwwwwwwww.",
            ".wwwwwwwwww.",
            ".wPwwPwwPww.",
            ".P.wP.wP.wP.",
            "............",
        },
        {
            "............",
            "....wwww....",
            "..wwwwwwww..",
            ".wwwwwwwwww.",
            ".wwkwwwwkww.",
            ".wwkwwwwkww.",
            ".wmwwrrwwmw.",
            ".wwwwwwwwww.",
            ".wwwwwwwwww.",
            ".wwPwwPwwPw.",
            ".wP.wP.wP.w.",
            "............",
        },
    },
    robot_e = {
        {
            ".....y......",
            ".....G......",
            "..GGGGGGGG..",
            "..GggggggG..",
            "..GgrrggrG..",
            "..GggggggG..",
            "..GgkkkkgG..",
            "..GGGGGGGG..",
            "...GggggG...",
            "..g.GggG.g..",
            "....G..G....",
            "...GG..GG...",
        },
        {
            "......y.....",
            ".....G......",
            "..GGGGGGGG..",
            "..GggggggG..",
            "..GrgggrgG..",
            "..GggggggG..",
            "..GgkwkwgG..",
            "..GGGGGGGG..",
            "...GggggG...",
            ".g..GggG..g.",
            "...G....G...",
            "..GG....GG..",
        },
    },
    bicho = {
        {
            "............",
            "............",
            "............",
            "....BBBB....",
            "..BBbbbbBB..",
            ".BbcbbbbbbB.",
            ".BbcbbbbbbBw",
            "BbbbbbbbbbBk",
            "BBBBBBBBBBB.",
            ".k.k..k.k...",
            "k.k..k.k....",
            "............",
        },
        {
            "............",
            "............",
            "............",
            "....BBBB....",
            "..BBbbbbBB..",
            ".BbcbbbbbbB.",
            ".BbcbbbbbbBw",
            "BbbbbbbbbbBk",
            "BBBBBBBBBBB.",
            "k.k..k.k....",
            ".k.k..k.k...",
            "............",
        },
    },
    globo = {
        {
            "....oooo....",
            "..oooooooo..",
            ".oyooooooooo",
            ".oyokookooo.",
            ".oooooooooo.",
            ".ooorrrrooo.",
            "..oooooooo..",
            "...oooooo...",
            ".....oo.....",
            "......G.....",
            ".....G......",
            "......G.....",
        },
        {
            "....oooo....",
            "..oooooooo..",
            ".oyooooooooo",
            ".oyokookooo.",
            ".oooooooooo.",
            ".oooorrooo..",
            "..oooooooo..",
            "...oooooo...",
            ".....oo.....",
            ".....G......",
            "......G.....",
            ".....G......",
        },
    },
    -- NUEVOS ENEMIGOS (miran a la derecha)
    erizo = {
        {
            "............",
            "....N.N.N...",
            "...NNNNNNN..",
            "..NNNNNNNNN.",
            ".NNNNNNNnnn.",
            "NNNNNNNnnkn.",
            "NNNNNNnnnnnm",
            ".NNNNnnnnnn.",
            "..nnnnnnnn..",
            "...k...k....",
            "..kk..kk....",
            "............",
        },
        {
            "............",
            "...N.NN.N...",
            "..NNNNNNNN..",
            ".NNNNNNNNNN.",
            "NNNNnNNNNNNN",
            ".NNNNNNNnNN.",
            "NNNnNNNNNNNN",
            ".NNNNNNNNNN.",
            "NNNNNNNnNNNN",
            ".NNNNNNNNNN.",
            "..NN.NN.NN..",
            "............",
        },
    },
    rana = {
        {
            "............",
            "............",
            "............",
            "..ww...ww...",
            ".wkw..wkwl..",
            ".lllllllll..",
            "llrrrrrrlll.",
            "lllllllllll.",
            ".lyyyyyyll..",
            "LL.LLLL.LL..",
            "LL......LL..",
            "............",
        },
        {
            "..ww...ww...",
            ".wkw..wkwl..",
            ".lllllllll..",
            "llrrrrrrlll.",
            "lllllllllll.",
            ".lyyyyyyll..",
            "..LLLLLLL...",
            ".L.......L..",
            "L.........L.",
            "L.........L.",
            "............",
            "............",
        },
    },
    nube = {
        {
            "............",
            "....gggg....",
            "..gggggggg..",
            ".ggwwggggggg",
            "ggggGggggGgg",
            "gggkkGggGkkg",
            "gggkkggggkkg",
            "ggggggggggg.",
            ".gggGGGGggg.",
            "..GGGGGGGG..",
            "...b....b...",
            ".....b......",
        },
        {
            "............",
            "....gggg....",
            "..gggggggg..",
            ".ggwwggggggg",
            "ggggGggggGgg",
            "gggkkGggGkkg",
            "gggkkggggkkg",
            "ggggggggggg.",
            ".gggGGGGggg.",
            "..GGGGGGGG..",
            ".....b......",
            "..b.....b...",
        },
    },
    abeja = {
        {
            "............",
            "...ww..ww...",
            "...www.ww...",
            "....ww.w....",
            "...yykyyyy..",
            "..yykyykywk.",
            "kyykyykyyyy.",
            "..yykyykyyy.",
            "...yykyyyy..",
            "....k..k....",
            "............",
            "............",
        },
        {
            "............",
            "............",
            "..ww....ww..",
            "...wwwwww...",
            "...yykyyyy..",
            "..yykyykywk.",
            "kyykyykyyyy.",
            "..yykyykyyy.",
            "...yykyyyy..",
            "....k..k....",
            "............",
            "............",
        },
    },
    escudito = {
        {
            "............",
            "...GGGGG..B.",
            "..GgggggG.Bb",
            "..GgkgkgG.Bb",
            "..GgggggG.Bb",
            "..GGGGGGGgBb",
            "...GgggG.gBb",
            "...GgggG..Bb",
            "...GGGGG..B.",
            "....G..G....",
            "...GG..GG...",
            "............",
        },
        {
            "............",
            "...GGGGG..B.",
            "..GgggggG.Bb",
            "..GgkgkgG.Bb",
            "..GgggggG.Bb",
            "..GGGGGGGgBb",
            "...GgggG.gBb",
            "...GgggG..Bb",
            "...GGGGG..B.",
            "...G....G...",
            "..GG....GG..",
            "............",
        },
    },
    dulces = {
        manzana = {"....L...", "...L....", ".rrrrrr.", "rrwrrrrr", "rwrrrrrr", "rrrrrrrr", ".rrrrrr.", "..rrrr.."},
        dona    = {"..mmmm..", ".mwmymm.", "mmm..mym", "mm....mm", "nm....mn", "nnn..nnn", ".nnnnnn.", "..nnnn.."},
        helado  = {"..mmmm..", ".mwmmmm.", ".mmmmmm.", "..yyyy..", "..yYyy..", "...yy...", "...yY...", "....y..."},
        pastel  = {"......r.", "....wwww", "..wwwwww", "wwwwwwww", "nnnnnnnn", "mmmmmmmm", "nnnnnnnn", "........"},
        sandia  = {"........", "rrrrrrrr", "rkrrrkrr", ".rrrkrr.", ".wwwwww.", "..llll..", "...LL...", "........"},
        cereza  = {"....LL..", "...L..L.", "..L...L.", ".rr..rr.", "rwrrrwrr", "rrrrrrrr", ".rr..rr.", "........"},
        paleta  = {"..mmmm..", ".mywwym.", "mymmmmym", "mymyymym", ".mmyymm.", "..mmmm..", "....g...", "....g..."},
        galleta = {"..nnnn..", ".nnNnnn.", "nnnnnNnn", "nNnnnnnn", "nnnnNnnn", "nnNnnnNn", ".nnnnnn.", "..nnnn.."},
    },
    iconos = {
        turbo   = {"....yy..", "...yy...", "..yy....", ".yyyyyy.", "....yy..", "...yy...", "..yy....", ".y......"},
        tanque  = {"...ll...", "...ll...", "...ll...", "llllllll", "llllllll", "...ll...", "...ll...", "...ll..."},
        escudo  = {".bbbbbb.", "bwwbbbbb", "bwbbbbbb", "bbbbbbbb", ".bbbbbb.", ".bbbbbb.", "..bbbb..", "...bb..."},
        iman    = {"gg....gg", "rr....rr", "rr....rr", "rr....rr", "rrr..rrr", ".rrrrrr.", "..rrrr..", "........"},
        bomba   = {".....y..", "....o...", "...GG...", "..GGGG..", ".GwGGGG.", ".GwGGGG.", ".GGGGGG.", "..GGGG.."},
        corazon = {".rr..rr.", "rwrrrrrr", "rrrrrrrr", "rrrrrrrr", ".rrrrrr.", "..rrrr..", "...rr...", "........"},
        corazonV = {".GG..GG.", "GGGGGGGG", "GGGGGGGG", "GGGGGGGG", ".GGGGGG.", "..GGGG..", "...GG...", "........"},
        estrella = {"...yy...", "...yy...", "yyyyyyyy", ".yyyyyy.", "..yyyy..", ".yyyyyy.", "yy....yy", "........"},
        estrellaV = {"...GG...", "...GG...", "GGGGGGGG", ".GGGGGG.", "..GGGG..", ".GGGGGG.", "GG....GG", "........"},
        candado = {"..GGGG..", ".G....G.", ".G....G.", "yyyyyyyy", "yyyGGyyy", "yyyGGyyy", "yyyyyyyy", "........"},
        corona  = {"y..yy..y", "yy.yy.yy", "yyyyyyyy", "yryybyry", "yyyyyyyy", "YYYYYYYY", "........", "........"},
        moneda  = {".yyyy.", "yywyyy", "ywyyYy", "yyyyYy", "yyyYYy", ".yyyy."},
        moneda2 = {"..yy..", "..wy..", "..yY..", "..yY..", "..yY..", "..yy.."},
        corazonP  = {".r.r.", "rrrrr", "rrrrr", ".rrr.", "..r.."},
        corazonPV = {".G.G.", "GGGGG", "GGGGG", ".GGG.", "..G.."},
        estrellaP  = {".y.", "yyy", ".y."},
        estrellaPV = {".G.", "GGG", ".G."},
        pip     = {"cc", "cc", "cc", "cc"},
        pipV    = {"GG", "GG", "GG", "GG"},
        -- NUEVOS: armas y poderes
        cohete  = {"........", "..ww....", ".rwwggg.", "orrggggr", "orrggggr", ".rwwggg.", "..ww....", "........"},
        hielo   = {"...c....", ".c.c.c..", "..ccc...", "ccc.ccc.", "..ccc...", ".c.c.c..", "...c....", "........"},
        dron    = {"gggggggg", "...gg...", ".GGGGGG.", "GGcGGcGG", "GGGGGGGG", ".GrGGrG.", "..G..G..", "........"},
        estrellaI = {"...mm...", "...mm...", "mmmwmmmm", ".mmmmmm.", "..mmmm..", ".mmmmmm.", "mm....mm", "........"},
        triple  = {"..cc....", ".cwcc...", ".cccc.cc", "..cc.cwc", "cc...ccc", "cwc...cc", "ccc.....", ".c......"},
        veloz   = {"........", "....rr..", "yy.rrrr.", "...rrrrr", "yy.rrrr.", "...rwr..", "yy.k.k..", "........"},
        -- (2.0) poder RELOJ y los GORROS del robot
        reloj   = {"..yyyy..", ".ywwkwy.", "ywwwkwwy", "ywwwkkwy", "ywwwwwwy", ".ywwwwy.", "..yyyy..", "........"},
        gorra   = {"...rrrr...", "..rrwrrr..", ".rrrrrrrr.", ".RRRRRRRRR"},
        lazo    = {"mm...mm", "mmmRmmm", "mm...mm"},
        chef    = {".wwwwww.", "wwwwwwww", "wwwwwwww", ".wwwwww.", ".gggggg."},
        helice  = {"yyy.yyy", "...G...", ".rrbbb.", "rrrbbbb"},
        mago    = {".....p..", "....pp..", "...ppp..", "...pyp..", "..ppppp.", "..ppypp.", ".ppppppp", "PPPPPPPP"},
        coronaG = {"y..y..y", "yy.y.yy", "yyyyyyy", "yrybyry", "YYYYYYY"},
        -- (3.0) gorros nuevos, gorro DOOMSDAY y poderes MEGA y DOBLE
        vaquero = {"....nnn....", "...nnnnn...", "...NNNNN...", "nnnnnnnnnnn", ".NNNNNNNNN."},
        casco   = {"...yyyy...", "..yyyyyy..", ".yyywyyyy.", "YYYYYYYYYY"},
        doomG   = {"o...y...o", "r..yoy..r", "rrkkkkkrr", "kkkryrkkk", "RRRRRRRRR"},
        reyG    = {"y.y.y.y.y", "yyyyyyyyy", "YYYrYrYYY", "bbbbbbbbb", "bBrBBBrBb", "BBBBBBBBB"},
        dsita   = {"..pp..", ".prrp.", "prrwrp", "PrrrrP", ".PrrP.", "..PP.."},
        pirata  = {"...kkkkk...", "..kkkwkkk..", ".kkkwkwkkk.", "kkkkkwkkkkk", "rrrrrrrrrrr"},
        lluvia  = {".gggggg.", "gggwgggg", "GGGGGGGG", "..y..y..", ".y..y..y", "..y..y..", "y..y..y.", "........"},
        cofre   = {".NNNNNN.", "NnnnnnnN", "NNNyyNNN", "NnnyynnN", "NnnnnnnN", "NNNNNNNN"},
        mega    = {"cccccccc", ".cccccc.", "..cwcc..", "..cccc..", "...cc...", "...cc...", "..cc....", ".c......"},
        doble   = {".yyyyyy.", "yyYYYYyy", "yyyyyYyy", "yyyYYYyy", "yyYyyyyy", "yyYYYYyy", ".yyyyyy.", "........"},
        trofeoD = {"y.yyyy.y", "y.yyyy.y", ".yyyyyy.", "..yyyy..", "...yy...", "...yy...", "..YYYY..", ".YYYYYY."},
    },
    -- (3.0) PELUSA (bolita de polvo)
    pelusa = {
        {
            "............",
            "............",
            "...g.g.g....",
            "..gggggggg..",
            ".gGggggggGg.",
            ".ggwkggwkgg.",
            "gggwkggwkggg",
            ".gggggggggg.",
            "gGggGggGggGg",
            ".gggggggggg.",
            "..g.G..G.g..",
            "............",
        },
        {
            "............",
            "............",
            "............",
            "..g.g.g.g...",
            ".gggggggggg.",
            "ggwkggggwkgg",
            "ggwkggggwkgg",
            "gggggggggggg",
            "gGggGggGggGg",
            ".gggggggggg.",
            ".g.G....G.g.",
            "............",
        },
    },
    -- (3.0) RATON TRAVIESO
    raton = {
        {
            "............",
            "............",
            "............",
            "..GG........",
            ".GmmG.......",
            ".GGGGGGGG...",
            "GkGGGGGGGG..",
            "GGGGGGGGGGG.",
            ".mGGGGGGGGGm",
            "..GG...GG..m",
            "..k....k....",
            "............",
        },
        {
            "............",
            "............",
            "............",
            "..GG........",
            ".GmmG.......",
            ".GGGGGGGG...",
            "GkGGGGGGGG..",
            "GGGGGGGGGGG.",
            ".mGGGGGGGGG.",
            "...GG.GG...m",
            "...k...k..m.",
            "............",
        },
    },
}
local ORDEN_ROBOT = {"idle", "paso1", "paso2", "salto", "aspira"}

local atlasId
local cursor = {x = 0, y = 0, fila = 0}
Arte.s = {}

local function px(x, y, c, a)
    if x >= 0 and y >= 0 and x < atlasId:getWidth() and y < atlasId:getHeight() then
        atlasId:setPixel(x, y, c[1], c[2], c[3], a or 1)
    end
end
local function rect(x, y, w, h, c) for yy = y, y + h - 1 do for xx = x, x + w - 1 do px(xx, yy, c) end end end
local function elipse(cx, cy, rx, ry, c)
    for yy = floor(cy - ry), floor(cy + ry + 0.5) do
        for xx = floor(cx - rx), floor(cx + rx + 0.5) do
            local dx, dy = (xx - cx) / (rx + 0.35), (yy - cy) / (ry + 0.35)
            if dx * dx + dy * dy <= 1 then px(xx, yy, c) end
        end
    end
end
local function circulo(cx, cy, r, c) elipse(cx, cy, r, r, c) end
local function triangulo(x1, y1, x2, y2, x3, y3, c)
    local minx, maxx = floor(min(x1, x2, x3)), floor(max(x1, x2, x3) + 0.5)
    local miny, maxy = floor(min(y1, y2, y3)), floor(max(y1, y2, y3) + 0.5)
    for yy = miny, maxy do for xx = minx, maxx do
        local d1 = (xx - x2) * (y1 - y2) - (x1 - x2) * (yy - y2)
        local d2 = (xx - x3) * (y2 - y3) - (x2 - x3) * (yy - y3)
        local d3 = (xx - x1) * (y3 - y1) - (x3 - x1) * (yy - y1)
        local neg = (d1 < 0) or (d2 < 0) or (d3 < 0)
        local pos = (d1 > 0) or (d2 > 0) or (d3 > 0)
        if not (neg and pos) then px(xx, yy, c) end
    end end
end

local function pintarFilas(filas, ox, oy, extra)
    local ancho = #filas[1]
    for f = 1, #filas do
        local fila = filas[f]
        assert(#fila == ancho, "sprite con filas de distinto ancho: " .. fila)
        for c = 1, ancho do
            local ch = fila:sub(c, c)
            local col = (extra and extra[ch]) or PAL[ch]
            if col then px(ox + c - 1, oy + f - 1, col) end
        end
    end
end

-- contorno negro automatico alrededor de lo pintado
local function contorno(x0, y0, w, h)
    local marcar = {}
    for y = y0, y0 + h - 1 do for x = x0, x0 + w - 1 do
        local _, _, _, a = atlasId:getPixel(x, y)
        if a == 0 then
            local vecino = false
            for _, d in ipairs({{1, 0}, {-1, 0}, {0, 1}, {0, -1}}) do
                local nx, ny = x + d[1], y + d[2]
                if nx >= x0 and ny >= y0 and nx < x0 + w and ny < y0 + h then
                    local _, _, _, a2 = atlasId:getPixel(nx, ny)
                    if a2 > 0 then vecino = true end
                end
            end
            if vecino then marcar[#marcar + 1] = x; marcar[#marcar + 1] = y end
        end
    end end
    for i = 1, #marcar, 2 do px(marcar[i], marcar[i + 1], CONTORNO) end
end

-- reserva un lugar en el atlas, llama a dibujar(ox, oy) y guarda el quad
local function registrar(nombre, w, h, dibujar, sinContorno)
    local m = sinContorno and 0 or 1
    local cw, ch = w + 2 * m, h + 2 * m
    if cursor.x + cw + 1 > atlasId:getWidth() then cursor.x = 0; cursor.y = cursor.y + cursor.fila + 1; cursor.fila = 0 end
    local x0, y0 = cursor.x, cursor.y
    dibujar(x0 + m, y0 + m)
    if not sinContorno then contorno(x0, y0, cw, ch) end
    cursor.x = cursor.x + cw + 1
    cursor.fila = max(cursor.fila, ch)
    local s = {x = x0, y = y0, w = cw, h = ch}
    Arte.s[nombre] = s
    return s
end

-- ------------------------------------------------------------------ jefes dibujados con figuras
local DIBUJO_JEFE = {}
DIBUJO_JEFE[1] = function(ox, oy, f)   -- BASURON: bote de basura robot
    local metal, metal2, metal3 = {0.6, 0.66, 0.72}, {0.42, 0.47, 0.55}, {0.8, 0.85, 0.9}
    rect(ox + 3, oy + 10, 24, 20, metal)
    for x = 5, 25, 4 do rect(ox + x, oy + 11, 1, 18, metal2) end
    rect(ox + 4, oy + 11, 1, 18, metal3)
    local tapa = (f == 2) and 3 or 0
    elipse(ox + 15, oy + 8 - tapa, 14, 3, {0.35, 0.4, 0.48})
    rect(ox + 12, oy + 3 - tapa, 7, 2, {0.3, 0.33, 0.4})
    rect(ox + 6, oy + 6 - tapa, 3, 1, PAL.y); rect(ox + 7, oy + 5 - tapa, 2, 1, PAL.y)   -- cascara de platano
    circulo(ox + 10, oy + 15, 3, PAL.w); circulo(ox + 20, oy + 15, 3, PAL.w)
    rect(ox + 9, oy + 15, 2, 2, PAL.k); rect(ox + 19, oy + 15, 2, 2, PAL.k)
    rect(ox + 6, oy + 11, 6, 1, PAL.k); rect(ox + 18, oy + 11, 6, 1, PAL.k)
    rect(ox + 8, oy + 21, 14, 4, PAL.k)
    for x = 8, 20, 3 do px(ox + x + 1, oy + 21, PAL.w); px(ox + x + 2, oy + 22, PAL.w); px(ox + x, oy + 24, PAL.w) end
    rect(ox + 7, oy + 30, 5, 2, PAL.G); rect(ox + 19, oy + 30, 5, 2, PAL.G)
    if f == 2 then rect(ox + 7, oy + 31, 5, 1, PAL.k) end
end
DIBUJO_JEFE[2] = function(ox, oy, f)   -- PULPOTE: pulpo con lentes de sol
    local piel, piel2 = {1, 0.52, 0.46}, {0.82, 0.32, 0.36}
    for i = 0, 5 do
        local tx = 4 + i * 5
        for y = 17, 27 do
            local dx = floor(sin(y * 0.6 + i + f * 1.6) * 1.5)
            rect(ox + tx + dx, oy + y, 3, 1, (y % 3 == 0) and piel2 or piel)
        end
    end
    circulo(ox + 16, oy + 11, 10, piel)
    elipse(ox + 16, oy + 17, 9, 2, piel2)
    circulo(ox + 12, oy + 6, 3, {1, 0.75, 0.7})
    rect(ox + 6, oy + 9, 21, 2, PAL.k)
    rect(ox + 7, oy + 9, 8, 4, PAL.k); rect(ox + 18, oy + 9, 8, 4, PAL.k)
    px(ox + 8, oy + 10, PAL.w); px(ox + 19, oy + 10, PAL.w)
    circulo(ox + 16, oy + 15, 1, PAL.R)
end
DIBUJO_JEFE[3] = function(ox, oy, f)   -- FLOR TRAGONA
    rect(ox + 14, oy + 20, 4, 14, PAL.L)
    elipse(ox + 9, oy + 27, 5, 2, PAL.l); elipse(ox + 23, oy + 24, 5, 2, PAL.l)
    for k = 0, 7 do
        local a = k * pi / 4 + f * 0.2
        circulo(ox + 16 + cos(a) * 10, oy + 12 + sin(a) * 10, 4, (k % 2 == 0) and {1, 0.35, 0.4} or {1, 0.7, 0.25})
    end
    circulo(ox + 16, oy + 12, 8, {0.55, 0.85, 0.3})
    if f == 1 then
        circulo(ox + 16, oy + 14, 5, {0.45, 0.05, 0.1})
        for x = -3, 3, 2 do px(ox + 16 + x, oy + 10, PAL.w); px(ox + 16 + x, oy + 18, PAL.w) end
    else
        rect(ox + 11, oy + 14, 11, 2, {0.45, 0.05, 0.1})
        for x = -4, 4, 2 do px(ox + 16 + x, oy + 13, PAL.w) end
    end
    rect(ox + 12, oy + 7, 2, 2, PAL.k); rect(ox + 19, oy + 7, 2, 2, PAL.k)
end
DIBUJO_JEFE[4] = function(ox, oy, f)   -- CONGELOTE: muneco de nieve gigante
    local nieve, sombra = {0.96, 0.98, 1}, {0.7, 0.8, 0.95}
    local palo = PAL.n
    local by = (f == 1) and 16 or 26
    for t = 0, 6 do px(ox + 5 - t, oy + 22 - floor((22 - by) * t / 6), palo); px(ox + 23 + t, oy + 22 - floor((22 - by) * t / 6), palo) end
    circulo(ox + 14, oy + 27, 9, nieve)
    elipse(ox + 17, oy + 31, 6, 3, sombra)
    circulo(ox + 14, oy + 12, 7, nieve)
    elipse(ox + 16, oy + 16, 4, 2, sombra)
    rect(ox + 6, oy + 4, 17, 2, PAL.k)
    rect(ox + 9, oy + 0, 11, 5, PAL.k)
    rect(ox + 9, oy + 3, 11, 1, PAL.r)
    rect(ox + 11, oy + 10, 2, 2, PAL.k); rect(ox + 16, oy + 10, 2, 2, PAL.k)
    triangulo(ox + 14, oy + 12, ox + 14, oy + 14, ox + 20, oy + 13, PAL.o)
    for x = 11, 17, 2 do px(ox + x, oy + 16, PAL.k) end
    rect(ox + 6, oy + 18, 17, 3, PAL.r); rect(ox + 18, oy + 20, 3, 6, PAL.r); rect(ox + 6, oy + 19, 17, 1, PAL.R)
    rect(ox + 14, oy + 24, 2, 2, PAL.k); rect(ox + 14, oy + 28, 2, 2, PAL.k); rect(ox + 14, oy + 32, 2, 2, PAL.k)
end
DIBUJO_JEFE[5] = function(ox, oy, f)   -- DRAGON MAGMA
    local roj, roj2, panza = {0.92, 0.28, 0.2}, {0.62, 0.12, 0.12}, {1, 0.78, 0.3}
    if f == 1 then triangulo(ox + 13, oy + 11, ox + 20, oy + 0, ox + 27, oy + 11, roj2)
    else triangulo(ox + 13, oy + 14, ox + 20, oy + 25, ox + 27, oy + 14, roj2) end
    circulo(ox + 9, oy + 16, 3, roj); circulo(ox + 5, oy + 18, 2, roj); circulo(ox + 2, oy + 19, 1, PAL.o)
    px(ox + 0, oy + 19, PAL.y)
    elipse(ox + 20, oy + 15, 11, 6, roj)
    elipse(ox + 21, oy + 18, 8, 2, panza)
    circulo(ox + 33, oy + 10, 5, roj)
    rect(ox + 35, oy + 10, 5, 4, roj); rect(ox + 36, oy + 13, 4, 1, roj2)
    rect(ox + 33, oy + 7, 3, 3, PAL.w); rect(ox + 34, oy + 8, 2, 2, PAL.k)
    px(ox + 31, oy + 4, PAL.y); px(ox + 30, oy + 3, PAL.y); px(ox + 35, oy + 4, PAL.y)
    rect(ox + 16, oy + 21, 2, 3, roj2); rect(ox + 24, oy + 21, 2, 3, roj2)
    if f == 2 then px(ox + 39, oy + 11, PAL.o); px(ox + 39, oy + 12, PAL.y) end
end
DIBUJO_JEFE[6] = function(ox, oy, f)   -- OVNI SUPREMO
    elipse(ox + 18, oy + 9, 8, 7, {0.6, 0.92, 1})
    circulo(ox + 18, oy + 9, 3, PAL.l)
    px(ox + 17, oy + 8, PAL.k); px(ox + 19, oy + 8, PAL.k)
    px(ox + 14, oy + 5, PAL.w); px(ox + 15, oy + 4, PAL.w)
    elipse(ox + 18, oy + 14, 17, 4, {0.72, 0.74, 0.82})
    rect(ox + 3, oy + 15, 31, 2, {0.45, 0.46, 0.56})
    for k = 0, 4 do
        local col = ((k + f) % 2 == 0) and PAL.y or PAL.r
        rect(ox + 5 + k * 6, oy + 13, 2, 2, col)
    end
    rect(ox + 14, oy + 18, 9, 2, PAL.G)
    rect(ox + 16, oy + 19, 5, 1, PAL.c)
end
DIBUJO_JEFE[7] = function(ox, oy, f)   -- NUEVO: REY TRUENO, nube de tormenta con corona
    local gris, gris2, gris3 = {0.5, 0.52, 0.62}, {0.36, 0.37, 0.48}, {0.68, 0.7, 0.8}
    circulo(ox + 10, oy + 16, 8, gris); circulo(ox + 30, oy + 16, 8, gris)
    circulo(ox + 20, oy + 13, 11, gris); circulo(ox + 14, oy + 10, 6, gris3); circulo(ox + 27, oy + 10, 6, gris)
    elipse(ox + 20, oy + 21, 17, 4, gris2)
    circulo(ox + 13, oy + 8, 2, PAL.w)
    -- corona
    rect(ox + 14, oy + 1, 13, 3, PAL.y)
    px(ox + 14, oy + 0, PAL.y); px(ox + 20, oy + 0, PAL.y); px(ox + 26, oy + 0, PAL.y)
    px(ox + 17, oy + 2, PAL.r); px(ox + 23, oy + 2, PAL.b)
    -- ojos enojados
    rect(ox + 13, oy + 12, 4, 3, PAL.w); rect(ox + 23, oy + 12, 4, 3, PAL.w)
    rect(ox + 15, oy + 13, 2, 2, PAL.k); rect(ox + 23, oy + 13, 2, 2, PAL.k)
    rect(ox + 12, oy + 10, 5, 1, PAL.k); rect(ox + 23, oy + 10, 5, 1, PAL.k)
    px(ox + 17, oy + 11, PAL.k); px(ox + 22, oy + 11, PAL.k)
    if f == 1 then
        rect(ox + 16, oy + 18, 8, 1, PAL.k)
    else
        rect(ox + 16, oy + 17, 8, 3, PAL.k); rect(ox + 17, oy + 17, 6, 1, PAL.w)
    end
    -- rayitos abajo
    local dx = (f == 1) and 0 or 2
    for k = 0, 2 do
        local x = ox + 8 + k * 11 + dx
        px(x, oy + 24, PAL.y); px(x - 1, oy + 25, PAL.y); px(x, oy + 26, PAL.y); px(x - 1, oy + 27, PAL.y)
    end
end
-- (antes) Arte.TAM_JEFE = {{30, 32}, {32, 28}, {32, 34}, {28, 36}, {40, 26}, {36, 21}}
Arte.TAM_JEFE = {{30, 32}, {32, 28}, {32, 34}, {28, 36}, {40, 26}, {36, 21}, {40, 28}}
local TAM_JEFE = Arte.TAM_JEFE

function Arte.crearAtlas()
    atlasId = love.image.newImageData(512, 512)
    cursor.x, cursor.y, cursor.fila = 0, 0, 0
    -- robot en cada pintura
    Arte.robot = {}
    for i, p in ipairs(PINTURAS) do
        Arte.robot[i] = {}
        local extra = {X = p.c1, x = p.c2}
        for _, fr in ipairs(ORDEN_ROBOT) do
            Arte.robot[i][fr] = registrar("robot" .. i .. fr, 12, 12, function(ox, oy) pintarFilas(SPR.robot[fr], ox, oy, extra) end)
        end
    end
    -- enemigos
    Arte.ene = {}
    -- (antes) local mapaSpr = {gelatina = "gelatina", fantasmita = "fantasmita", robot = "robot_e", bicho = "bicho", globo = "globo"}
    local mapaSpr = {gelatina = "gelatina", fantasmita = "fantasmita", robot = "robot_e", bicho = "bicho", globo = "globo",
        erizo = "erizo", rana = "rana", nube = "nube", abeja = "abeja", escudito = "escudito",
        -- (antes) pelusa = "pelusa"}   -- (3.0)
        pelusa = "pelusa", raton = "raton"}   -- (3.0)
    for tipo, nombre in pairs(mapaSpr) do
        Arte.ene[tipo] = {}
        for k = 1, 2 do
            Arte.ene[tipo][k] = registrar(tipo .. k, 12, 12, function(ox, oy) pintarFilas(SPR[nombre][k], ox, oy) end)
        end
    end
    -- (2.0) la GELATINA DORADA: el dibujo de la gelatina pintado de oro
    Arte.ene.dorada = {}
    for k = 1, 2 do
        Arte.ene.dorada[k] = registrar("dorada" .. k, 12, 12, function(ox, oy) pintarFilas(SPR.gelatina[k], ox, oy, {l = PAL.y, L = PAL.Y}) end)
    end
    -- dulces e iconos
    Arte.dulce = {}
    for i, d in ipairs(DULCES) do
        Arte.dulce[i] = registrar("dulce" .. i, 8, 8, function(ox, oy) pintarFilas(SPR.dulces[d.id], ox, oy) end)
    end
    for nombre, filas in pairs(SPR.iconos) do
        registrar(nombre, #filas[1], #filas, function(ox, oy) pintarFilas(filas, ox, oy) end, nombre == "pip" or nombre == "pipV")
    end
    -- bolas (una por tamano: 1 a 6 enemigos adentro)
    Arte.bola = {}
    for n = 1, 6 do
        local r = 3 + n
        Arte.bola[n] = registrar("bola" .. n, 2 * r + 1, 2 * r + 1, function(ox, oy)
            for yy = 0, 2 * r do for xx = 0, 2 * r do
                local dx, dy = xx - r, yy - r
                local d = sqrt(dx * dx + dy * dy)
                if d <= r + 0.3 then
                    local col = {0.72, 0.95, 1}
                    if d > r - 1.2 then col = {0.3, 0.6, 0.9}
                    elseif floor((xx + yy) / 3) % 2 == 0 then col = {0.55, 0.85, 1} end
                    px(ox + xx, oy + yy, col)
                end
            end end
            circulo(ox + r - r * 0.45, oy + r - r * 0.45, max(1, floor(r / 4)), PAL.w)
        end)
    end
    -- burbuja de poderes y letras
    registrar("burbuja", 13, 13, function(ox, oy)
        for yy = 0, 12 do for xx = 0, 12 do
            local dx, dy = xx - 6, yy - 6
            local d = sqrt(dx * dx + dy * dy)
            if d <= 6.3 and d > 5.1 then px(ox + xx, oy + yy, {0.6, 0.95, 1}, 0.95)
            elseif d <= 5.1 then px(ox + xx, oy + yy, {0.5, 0.8, 1}, 0.25) end
        end end
        px(ox + 3, oy + 3, PAL.w); px(ox + 4, oy + 2, PAL.w)
    end, true)
    -- particulas y piezas
    registrar("px", 1, 1, function(ox, oy) px(ox, oy, PAL.w) end, true)
    registrar("px2", 2, 2, function(ox, oy) rect(ox, oy, 2, 2, PAL.w) end, true)
    registrar("chispa", 3, 3, function(ox, oy) px(ox + 1, oy, PAL.w); rect(ox, oy + 1, 3, 1, PAL.w); px(ox + 1, oy + 2, PAL.w) end, true)
    registrar("humo", 5, 5, function(ox, oy) circulo(ox + 2, oy + 2, 2, PAL.w) end, true)
    registrar("nodo", 9, 9, function(ox, oy) circulo(ox + 4, oy + 4, 4, PAL.w); circulo(ox + 3, oy + 3, 1, {0.8, 0.8, 0.8}) end)
    registrar("nodoJefe", 13, 13, function(ox, oy) circulo(ox + 6, oy + 6, 6, PAL.w); circulo(ox + 4, oy + 4, 2, {0.85, 0.85, 0.85}) end)
    -- balas de los jefes
    registrar("tinta", 5, 5, function(ox, oy) circulo(ox + 2, oy + 2, 2, {0.25, 0.1, 0.4}); px(ox + 1, oy + 1, PAL.p) end)
    registrar("semilla", 4, 4, function(ox, oy) circulo(ox + 1.5, oy + 1.5, 1.6, {0.55, 0.35, 0.15}); px(ox + 1, oy + 1, PAL.y) end)
    registrar("nieve", 8, 8, function(ox, oy) circulo(ox + 3.5, oy + 3.5, 3.6, {0.95, 0.97, 1}); px(ox + 5, oy + 5, {0.7, 0.8, 0.95}); px(ox + 2, oy + 2, PAL.w) end)
    registrar("fuego", 5, 6, function(ox, oy) circulo(ox + 2, oy + 3, 2, PAL.o); px(ox + 2, oy + 0, PAL.y); px(ox + 2, oy + 3, PAL.y); px(ox + 1, oy + 1, PAL.o) end)
    registrar("laser", 2, 7, function(ox, oy) rect(ox, oy, 2, 7, {0.5, 1, 0.5}); rect(ox, oy + 2, 1, 3, PAL.w) end)
    registrar("lata", 6, 6, function(ox, oy) rect(ox, oy + 1, 6, 4, PAL.r); rect(ox, oy, 6, 1, PAL.g); rect(ox, oy + 5, 6, 1, PAL.g); rect(ox + 1, oy + 2, 2, 2, PAL.w) end)
    registrar("chispaE", 5, 5, function(ox, oy) circulo(ox + 2, oy + 2, 2, PAL.y); px(ox + 2, oy + 2, PAL.w) end)
    -- NUEVO: gota de lluvia, rayo del REY TRUENO, chispa del dron, dron amigo
    registrar("gota", 3, 5, function(ox, oy) px(ox + 1, oy, PAL.c); rect(ox, oy + 1, 3, 3, PAL.b); px(ox + 1, oy + 4, PAL.b); px(ox, oy + 1, PAL.c) end)
    registrar("rayo", 5, 10, function(ox, oy)
        rect(ox + 2, oy, 3, 1, PAL.y); rect(ox + 1, oy + 1, 3, 1, PAL.y); rect(ox + 0, oy + 2, 3, 1, PAL.y)
        rect(ox + 0, oy + 3, 5, 1, PAL.w); rect(ox + 2, oy + 4, 3, 1, PAL.y); rect(ox + 1, oy + 5, 3, 1, PAL.y)
        rect(ox + 0, oy + 6, 3, 1, PAL.y); rect(ox + 1, oy + 7, 2, 1, PAL.y); px(ox + 1, oy + 8, PAL.y); px(ox, oy + 9, PAL.y)
    end)
    registrar("perdigon", 3, 3, function(ox, oy) px(ox + 1, oy, PAL.c); rect(ox, oy + 1, 3, 1, PAL.w); px(ox + 1, oy + 2, PAL.c) end, true)
    registrar("dronV", 10, 6, function(ox, oy)
        rect(ox, oy, 10, 1, PAL.g); rect(ox + 4, oy + 1, 2, 1, PAL.G)
        rect(ox + 1, oy + 2, 8, 3, PAL.b); rect(ox + 2, oy + 3, 2, 1, PAL.w); rect(ox + 6, oy + 3, 2, 1, PAL.w)
        rect(ox + 3, oy + 5, 4, 1, PAL.B)
    end)
    -- jefes (2 cuadros cada uno)
    Arte.jefe = {}
    -- (antes) for i = 1, 6 do
    for i = 1, #DIBUJO_JEFE do
        Arte.jefe[i] = {}
        for f = 1, 2 do
            Arte.jefe[i][f] = registrar("jefe" .. i .. "_" .. f, TAM_JEFE[i][1], TAM_JEFE[i][2], function(ox, oy) DIBUJO_JEFE[i](ox, oy, f) end)
        end
    end
    if Arte.TEX then Arte.TEX.atlas(atlasId) end   -- (texturas) luz y sombra en el robot, enemigos y jefes
    Arte.atlas = lg.newImage(atlasId)
    Arte.atlas:setFilter("nearest", "nearest")
    for _, s in pairs(Arte.s) do s.q = lg.newQuad(s.x, s.y, s.w, s.h, 512, 512) end
    Arte.lote = lg.newSpriteBatch(Arte.atlas, 2000, "stream")
    Arte.atlasUsado = cursor.y + cursor.fila
end

end -- arte
-- ------------------------------------------------------------------ dibujar en el lote
local lote
local function spr(s, x, y, flip, r, g, b, a, esc)
    esc = esc or 1
    lote:setColor(r or 1, g or 1, b or 1, a or 1)
    if flip then lote:add(s.q, floor(x) + s.w * esc, floor(y), 0, -esc, esc)
    else lote:add(s.q, floor(x), floor(y), 0, esc, esc) end
end
-- centrado en cx con los pies en "pie"
local function sprPie(s, cx, pie, flip, r, g, b, a)
    spr(s, cx - s.w / 2, pie - s.h + 1, flip, r, g, b, a)
end
local function sprCentro(s, cx, cy, r, g, b, a, esc, rot)
    esc = esc or 1
    lote:setColor(r or 1, g or 1, b or 1, a or 1)
    lote:add(s.q, floor(cx), floor(cy), rot or 0, esc, esc, s.w / 2, s.h / 2)
end
local function pixel(x, y, w, h, r, g, b, a)
    lote:setColor(r, g, b, a or 1)
    lote:add(Arte.s.px.q, floor(x), floor(y), 0, w, h)
end
-- (2.0) pone el gorro sobre un robot dibujado con spr(robot, x, y, flip, ..., esc)
function Arte.ponerGorro(x, y, flip, esc, g, a)
    local gr = Arte.GORROS[g or save.gorro or 1]
    if not gr or not gr.spr then return end
    local h = Arte.s[gr.spr]
    esc = esc or 1
    -- la cabeza del robot esta centrada en x + 7 (con o sin voltear) y empieza en y + 3
    spr(h, x + 7 * esc - h.w * esc / 2, y + (5 - h.h) * esc, flip, 1, 1, 1, a or 1, esc)
end

do -- fondos
-- ------------------------------------------------------------------ fondos de cada mundo (canvas hechos una vez)
local function cielo(m, rg)
    local c = MUNDOS[m].cielo
    local pasos = 14
    for y = 0, H - 1 do
        local t = y / (H - 1) * 2
        local i = min(1, floor(t))
        local f = t - i
        local v = f * pasos
        local b0 = floor(v)
        local function col(k)
            local ff = min(1, k / pasos)
            return c[i + 1][1] + (c[i + 2][1] - c[i + 1][1]) * ff, c[i + 1][2] + (c[i + 2][2] - c[i + 1][2]) * ff, c[i + 1][3] + (c[i + 2][3] - c[i + 1][3]) * ff
        end
        lg.setColor(col(b0))
        lg.rectangle("fill", 0, y, W, 1)
        if v - b0 > 0.5 then
            lg.setColor(col(b0 + 1))
            for x = y % 2, W - 1, 2 do lg.rectangle("fill", x, y, 1, 1) end
        end
    end
end

local DECORADO = {}
DECORADO[1] = function(rg)   -- CIUDAD al atardecer
    for k = 0, 6 do lg.setColor(1, 0.85 - k * 0.04, 0.45, 1); lg.circle("fill", 150, 112, 24 - k * 3) end
    lg.setColor(1, 0.9, 0.75, 0.7)
    for k = 1, 25 do lg.rectangle("fill", rg:random(0, W), rg:random(16, 60), 1, 1) end
    local x = -4
    while x < W do
        local w, h = rg:random(12, 24), rg:random(50, 110)
        lg.setColor(0.3, 0.18, 0.38); lg.rectangle("fill", x, H - h, w, h)
        lg.setColor(1, 0.85, 0.4, 0.75)
        for wy = H - h + 4, H - 6, 5 do for wx = x + 2, x + w - 3, 4 do
            if rg:random() < 0.35 then lg.rectangle("fill", wx, wy, 2, 2) end
        end end
        x = x + w + rg:random(1, 4)
    end
    x = -6
    while x < W do
        local w, h = rg:random(16, 30), rg:random(25, 60)
        lg.setColor(0.16, 0.1, 0.22); lg.rectangle("fill", x, H - h, w, h)
        lg.rectangle("fill", x + floor(w / 2) - 1, H - h - 6, 2, 6)
        lg.setColor(1, 0.3, 0.3); lg.rectangle("fill", x + floor(w / 2) - 1, H - h - 7, 2, 1)
        lg.setColor(1, 0.95, 0.6, 0.6)
        for wy = H - h + 4, H - 4, 6 do for wx = x + 3, x + w - 4, 5 do
            if rg:random() < 0.25 then lg.rectangle("fill", wx, wy, 2, 3) end
        end end
        x = x + w + rg:random(2, 8)
    end
end
DECORADO[2] = function(rg)   -- PLAYA
    lg.setColor(1, 0.95, 0.5); lg.circle("fill", 165, 38, 13)
    lg.setColor(1, 1, 0.8); lg.circle("fill", 162, 35, 5)
    for k = 1, 5 do
        local cx, cy = rg:random(10, 190), rg:random(25, 90)
        lg.setColor(1, 1, 1, 0.9)
        for b = 0, 3 do lg.circle("fill", cx + b * 6 - 9, cy + ((b % 2 == 0) and 0 or -3), 5) end
        lg.setColor(0.85, 0.92, 1, 0.9); lg.rectangle("fill", cx - 14, cy + 2, 26, 3)
    end
    for y = 130, 172 do
        local t = (y - 130) / 42
        lg.setColor(0.15 + t * 0.1, 0.55 + t * 0.15, 0.85 - t * 0.1)
        lg.rectangle("fill", 0, y, W, 1)
    end
    lg.setColor(1, 1, 1, 0.8)
    for k = 1, 40 do lg.rectangle("fill", rg:random(0, W), rg:random(132, 170), rg:random(2, 5), 1) end
    lg.setColor(0.98, 0.88, 0.62); lg.rectangle("fill", 0, 172, W, 28)
    lg.setColor(0.88, 0.74, 0.5)
    for k = 1, 60 do lg.rectangle("fill", rg:random(0, W), rg:random(174, 199), 1, 1) end
    for _, px0 in ipairs({16, 186}) do
        local dirP = (px0 < 100) and 1 or -1
        lg.setColor(0.55, 0.36, 0.2)
        for k = 0, 11 do lg.rectangle("fill", px0 + floor(dirP * k * k * 0.06), 174 - k * 7, 4, 7) end
        local tx, ty = px0 + floor(dirP * 121 * 0.06) + 2, 174 - 84
        lg.setColor(0.25, 0.7, 0.3)
        for a = 0, 5 do
            local ang = a * pi / 5 + pi
            for r = 0, 16 do lg.rectangle("fill", tx + cos(ang) * r, ty + sin(ang) * r * 0.6 + r * r * 0.03, 3, 2) end
        end
    end
end
DECORADO[3] = function(rg)   -- SELVA
    for k = 1, 14 do
        lg.setColor(0.1, 0.3 + rg:random() * 0.08, 0.18)
        lg.circle("fill", rg:random(0, W), rg:random(120, 170), rg:random(18, 30))
    end
    for k = 1, 7 do
        local x = rg:random(0, W)
        lg.setColor(0.3, 0.2, 0.12); lg.rectangle("fill", x, 0, rg:random(5, 9), H)
        lg.setColor(0.22, 0.14, 0.08); lg.rectangle("fill", x, 0, 2, H)
    end
    for k = 1, 10 do
        local x = rg:random(0, W)
        local largo = rg:random(25, 90)
        lg.setColor(0.25, 0.6, 0.25)
        for y = 16, 16 + largo do lg.rectangle("fill", x + floor(sin(y * 0.15) * 2), y, 1, 1) end
        lg.setColor(0.4, 0.8, 0.35)
        for y = 20, 16 + largo, 7 do lg.rectangle("fill", x + floor(sin(y * 0.15) * 2) + 1, y, 2, 2) end
    end
    lg.setColor(0.14, 0.45, 0.2)
    for k = 1, 9 do lg.ellipse("fill", rg:random(0, W), rg:random(180, 200), rg:random(10, 18), rg:random(4, 8)) end
    lg.setColor(1, 1, 0.5, 0.9)
    for k = 1, 18 do lg.rectangle("fill", rg:random(0, W), rg:random(30, 180), 1, 1) end
end
DECORADO[4] = function(rg)   -- HIELO
    for b = 0, 2 do
        lg.setColor(0.5 + b * 0.2, 1 - b * 0.2, 0.7 + b * 0.1, 0.25)
        for x = 0, W - 1, 2 do lg.rectangle("fill", x, 30 + b * 6 + floor(sin(x * 0.05 + b) * 8), 2, 4) end
    end
    local picos = {{-10, 60}, {40, 85}, {95, 55}, {150, 80}, {205, 60}}
    for _, p in ipairs(picos) do
        lg.setColor(0.45, 0.58, 0.85)
        lg.polygon("fill", p[1] - 50, H, p[1], H - p[2] - 40, p[1] + 50, H)
        lg.setColor(0.95, 0.98, 1)
        lg.polygon("fill", p[1] - 14, H - p[2] - 40 + 18, p[1], H - p[2] - 40, p[1] + 14, H - p[2] - 40 + 18)
    end
    lg.setColor(1, 1, 1, 0.9)
    for k = 1, 50 do lg.rectangle("fill", rg:random(0, W), rg:random(16, 200), 1, 1) end
end
DECORADO[5] = function(rg)   -- VOLCAN
    lg.setColor(0.35, 0.08, 0.1)
    lg.polygon("fill", -30, H, 40, 120, 90, H)
    lg.polygon("fill", 120, H, 185, 110, 240, H)
    lg.setColor(0.2, 0.06, 0.07)
    lg.polygon("fill", 30, H, 85, 75, 115, 75, 170, H)
    lg.setColor(1, 0.45, 0.1); lg.rectangle("fill", 86, 74, 28, 3)
    lg.setColor(1, 0.6, 0.15)
    for k = 0, 2 do
        local x = 92 + k * 8
        for y = 77, 199 do lg.rectangle("fill", x + floor(sin(y * 0.1 + k) * 3) + floor((y - 77) * (k - 1) * 0.3), y, 2, 1) end
    end
    lg.setColor(0.4, 0.3, 0.3, 0.6)
    for k = 1, 8 do lg.circle("fill", 100 + rg:random(-20, 20), 60 - k * 6, 6 + k) end
    lg.setColor(1, 0.6, 0.2, 0.9)
    for k = 1, 30 do lg.rectangle("fill", rg:random(0, W), rg:random(16, 190), 1, 1) end
end
DECORADO[6] = function(rg)   -- ESPACIO
    lg.setColor(0.5, 0.2, 0.6, 0.12)
    for k = 1, 10 do lg.circle("fill", rg:random(0, W), rg:random(20, 180), rg:random(15, 35)) end
    for k = 1, 90 do
        local v = rg:random()
        lg.setColor(0.8 + v * 0.2, 0.8 + v * 0.2, 1, 0.5 + v * 0.5)
        lg.rectangle("fill", rg:random(0, W), rg:random(0, H), 1, 1)
    end
    lg.setColor(1, 1, 0.9)
    for k = 1, 6 do
        local x, y = rg:random(5, 195), rg:random(20, 190)
        lg.rectangle("fill", x - 1, y, 3, 1); lg.rectangle("fill", x, y - 1, 1, 3)
    end
    lg.setColor(0.95, 0.6, 0.35); lg.circle("fill", 42, 62, 16)
    lg.setColor(0.8, 0.45, 0.25); lg.rectangle("fill", 27, 58, 31, 3); lg.rectangle("fill", 28, 66, 29, 2)
    lg.setColor(1, 0.85, 0.6); lg.setLineWidth(2); lg.ellipse("line", 42, 62, 27, 6); lg.setLineWidth(1)
    lg.setColor(0.95, 0.6, 0.35); lg.rectangle("fill", 30, 54, 24, 6)
    lg.setColor(0.8, 0.82, 0.9); lg.circle("fill", 162, 42, 9)
    lg.setColor(0.6, 0.62, 0.72); lg.circle("fill", 159, 40, 2); lg.circle("fill", 165, 46, 2)
end
DECORADO[7] = function(rg)   -- NUEVO: NUBES (arcoiris y castillo en el cielo)
    for k = 1, 6 do
        local c = ARCOIRIS[k]
        lg.setColor(c[1], c[2], c[3], 0.45)
        lg.setLineWidth(3)
        lg.arc("line", "open", 100, 150, 96 - k * 4, pi, 2 * pi)
    end
    lg.setLineWidth(1)
    -- castillo lejano
    lg.setColor(0.9, 0.8, 0.95)
    lg.rectangle("fill", 140, 60, 36, 30); lg.rectangle("fill", 136, 50, 10, 40); lg.rectangle("fill", 170, 50, 10, 40)
    lg.setColor(0.95, 0.55, 0.75)
    lg.polygon("fill", 134, 50, 141, 38, 148, 50); lg.polygon("fill", 168, 50, 175, 38, 182, 50)
    lg.setColor(0.6, 0.5, 0.75); lg.rectangle("fill", 154, 76, 8, 14)
    lg.setColor(1, 0.9, 0.4); lg.rectangle("fill", 140, 58, 2, 3); lg.rectangle("fill", 174, 58, 2, 3)
    -- nubes grandes
    for k = 1, 9 do
        local cx, cy = rg:random(0, W), rg:random(70, 190)
        lg.setColor(1, 1, 1, 0.85)
        for b = 0, 3 do lg.circle("fill", cx + b * 8 - 12, cy + ((b % 2 == 0) and 0 or -4), 7) end
        lg.setColor(0.85, 0.85, 1, 0.85); lg.rectangle("fill", cx - 18, cy + 3, 32, 3)
    end
    lg.setColor(1, 1, 0.8, 0.9)
    for k = 1, 20 do lg.rectangle("fill", rg:random(0, W), rg:random(16, 60), 1, 1) end
end

Arte.fondos = {}
function Arte.fondo(m)
    if Arte.fondos[m] then return Arte.fondos[m] end
    local cv = lg.newCanvas(W, H)
    cv:setFilter("nearest", "nearest")
    lg.push("all")
    lg.setCanvas(cv)
    lg.clear(0, 0, 0, 1)
    lg.origin()
    local rg = love.math.newRandomGenerator(1000 + m * 77)
    cielo(m, rg)
    DECORADO[m](rg)
    if Arte.TEX then Arte.TEX.fondo(m) end   -- (texturas) sombra de pixeles arriba y abajo (una vez)
    lg.pop()
    Arte.fondos[m] = cv
    return cv
end

-- un cuadro de plataforma con el estilo del mundo
local function bloque(m, x, y, tapa, solido, rg)
    local p = MUNDOS[m].plat
    local cl, cm, cd = p[1], p[2], p[3]
    if solido then cm = {cm[1] * 0.85, cm[2] * 0.85, cm[3] * 0.85} end
    lg.setColor(cm); lg.rectangle("fill", x, y, T, T)
    lg.setColor(cd); lg.rectangle("fill", x, y + T - 1, T, 1)
    if m == 1 then
        lg.setColor(cd); lg.line(x + 0.5, y + 1.5, x + 7.5, y + 6.5); lg.line(x + 7.5, y + 1.5, x + 0.5, y + 6.5)
        lg.setColor(cl); lg.rectangle("fill", x + 1, y + 3, 1, 1); lg.rectangle("fill", x + 6, y + 3, 1, 1)
    elseif m == 2 then
        lg.setColor(cd); lg.rectangle("fill", x + ((x / T) % 2) * 4, y + 2, 1, 5)
        lg.setColor(cl); lg.rectangle("fill", x + 2, y + 4, 2, 1)
    elseif m == 3 then
        lg.setColor(cd); lg.rectangle("fill", x + 1, y + 4, 5, 1)
        lg.setColor(cl[1] * 0.6, cl[2] * 0.6, cl[3] * 0.6); lg.rectangle("fill", x, y + 2, T, 1)
    elseif m == 4 then
        lg.setColor(1, 1, 1, 0.8); lg.rectangle("fill", x + 2, y + 3, 1, 1); lg.rectangle("fill", x + 3, y + 4, 1, 1)
        lg.setColor(cd); lg.rectangle("fill", x + 7, y, 1, T)
    elseif m == 5 then
        lg.setColor(1, 0.5, 0.1)
        if rg:random() < 0.6 then lg.rectangle("fill", x + rg:random(1, 5), y + rg:random(3, 5), 2, 1) end
        lg.setColor(cd); lg.rectangle("fill", x + 4, y + 2, 1, 1)
    -- (antes) else
    elseif m == 6 then
        lg.setColor(cd); lg.rectangle("line", x + 0.5, y + 0.5, T - 1, T - 1)
        lg.setColor(0.5, 1, 1); lg.rectangle("fill", x + 3, y + 4, 2, 1)
    else   -- NUEVO: bloque de nube
        lg.setColor(cl); lg.circle("fill", x + 2, y + 3, 2); lg.circle("fill", x + 6, y + 4, 2)
        lg.setColor(1, 0.8, 0.9, 0.7); lg.rectangle("fill", x + 3, y + 6, 2, 1)
    end
    if tapa then
        lg.setColor(cl); lg.rectangle("fill", x, y, T, 2)
        lg.setColor(1, 1, 1, 0.35); lg.rectangle("fill", x, y, T, 1)
        if m == 3 and rg:random() < 0.5 then lg.setColor(cl); lg.rectangle("fill", x + rg:random(0, 6), y - 1, 1, 1) end
        if m == 4 and rg:random() < 0.4 then lg.setColor(1, 1, 1); lg.rectangle("fill", x + rg:random(1, 6), y + 2, 1, 2) end
    end
    if Arte.TEX then Arte.TEX.bloque(m, x, y, tapa, solido) end   -- (texturas) mas detalle (se pinta una vez por etapa)
end

-- pinta la pantalla completa de una etapa (fondo + marcador + plataformas)
function Arte.pintarNivel(cv, m, grid)
    lg.push("all")
    lg.setCanvas(cv)
    lg.origin()
    lg.clear(0, 0, 0, 1)
    lg.setColor(1, 1, 1, 1)
    lg.draw(Arte.fondo(m), 0, 0)
    lg.setColor(0, 0, 0, 0.18); lg.rectangle("fill", 0, OY, W, H - OY)
    local rg = love.math.newRandomGenerator(55 + m)
    for f = 1, FILAS do for c = 1, COLS do
        local v = grid[f][c]
        if v > 0 then
            local arriba = (f > 1) and grid[f - 1][c] or 0
            bloque(m, (c - 1) * T, OY + (f - 1) * T, arriba == 0, v == 2, rg)
        end
    end end
    lg.setColor(0.07, 0.07, 0.13, 0.94); lg.rectangle("fill", 0, 0, W, OY)
    lg.setColor(0.35, 0.35, 0.5); lg.rectangle("fill", 0, OY - 1, W, 1)
    lg.pop()
end
end -- fondos

-- =====================================================================
-- NIVEL: cuadricula de cuadros. 0 vacio, 1 plataforma (se atraviesa
-- desde abajo y se baja con abajo+A), 2 solido (piso y paredes)
-- =====================================================================
local N = {grid = {}, segs = {}, mundo = 1, etapa = 1, patron = 1, espejo = false}
for f = 1, FILAS do N.grid[f] = {} for c = 1, COLS do N.grid[f][c] = 0 end end

local function celda(c, f)
    if c < 1 or c > COLS then return 2 end
    if f < 1 then return 0 end
    if f > FILAS then return 2 end
    return N.grid[f][c]
end

local function construirNivel(patron, espejo)
    for f = 1, FILAS do for c = 1, COLS do
        N.grid[f][c] = (f == FILAS or c == 1 or c == COLS) and 2 or 0
    end end
    N.segs = {}
    for _, s in ipairs(patron) do
        local c1, c2 = s[2], s[3]
        if espejo then c1, c2 = COLS + 1 - s[3], COLS + 1 - s[2] end
        for c = c1, c2 do N.grid[s[1]][c] = 1 end
        N.segs[#N.segs + 1] = {s[1], c1, c2}
    end
end

-- que etapa usa que forma de pantalla
local function patronDe(m, e)
    if e == ETAPAS then return PATRON_JEFE, false end
    local i = (m * 3 + e * 7) % #PATRONES + 1
    return PATRONES[i], ((m + e) % 2 == 1), i
end

-- =====================================================================
-- FISICA comun: cuerpos con x, y (arriba-izquierda), w, h, vx, vy
-- =====================================================================
local GRAV = 560
local function gravedad() return (MUNDOS[N.mundo] and MUNDOS[N.mundo].espacio) and 400 or GRAV end

-- mueve un cuerpo; regresa true si choco con una pared de lado
local function moverCuerpo(b, dt, grav, atraviesa)
    local chocoX = false
    b.x = b.x + b.vx * dt
    local f1 = floor((b.y - OY) / T) + 1
    local f2 = floor((b.y + b.h - 1 - OY) / T) + 1
    if b.vx < 0 then
        local c = floor(b.x / T) + 1
        for f = f1, f2 do if celda(c, f) == 2 then b.x = c * T; chocoX = true; break end end
    elseif b.vx > 0 then
        local c = floor((b.x + b.w) / T) + 1
        for f = f1, f2 do if celda(c, f) == 2 then b.x = (c - 1) * T - b.w; chocoX = true; break end end
    end
    b.vy = min(b.vy + grav * dt, 320)
    local pieAnt = b.y + b.h
    b.y = b.y + b.vy * dt
    b.suelo = false
    if b.vy >= 0 then
        local pie = b.y + b.h
        local fa = max(1, floor((pieAnt - OY) / T) + 1)
        local fb = min(FILAS, floor((pie - OY) / T) + 1)
        local c1 = floor((b.x + 1) / T) + 1
        local c2 = floor((b.x + b.w - 1) / T) + 1
        for f = fa, fb do
            local yTop = OY + (f - 1) * T
            if pieAnt <= yTop + 0.5 and pie >= yTop then
                local hay = false
                for c = c1, c2 do
                    local v = celda(c, f)
                    if v == 2 or (v == 1 and not atraviesa) then hay = true; break end
                end
                if hay then b.y = yTop - b.h; b.vy = 0; b.suelo = true; break end
            end
        end
    end
    if b.y < OY - b.h then b.y = OY - b.h; if b.vy < 0 then b.vy = 0 end end
    if b.y + b.h > PISO then b.y = PISO - b.h; b.vy = 0; b.suelo = true end
    return chocoX
end

-- hay plataforma (de las que se atraviesan) justo debajo de los pies?
local function sobrePlataforma(b)
    local f = floor((b.y + b.h + 1 - OY) / T) + 1
    local c1 = floor((b.x + 1) / T) + 1
    local c2 = floor((b.x + b.w - 1) / T) + 1
    for c = c1, c2 do if celda(c, f) == 1 then return true end end
    return false
end
local function hayPisoAdelante(b, dir)
    local x = (dir > 0) and (b.x + b.w + 1) or (b.x - 1)
    local c = floor(x / T) + 1
    local f = floor((b.y + b.h + 1 - OY) / T) + 1
    return celda(c, f) > 0
end
local function toca(a, b)
    return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

-- =====================================================================
-- POOLS: particulas, textos flotantes, objetos, balas, bolas (sin basura)
-- =====================================================================
local function nuevoPool(n, crear)
    local p = {n = 0, max = n}
    for i = 1, n do p[i] = crear() end
    return p
end
local function poolSacar(p)
    if p.n >= p.max then return nil end
    p.n = p.n + 1
    return p[p.n]
end
local function poolQuitar(p, i)   -- cambia el ultimo a este lugar
    local x = p[i]
    p[i] = p[p.n]
    p[p.n] = x
    p.n = p.n - 1
end
local function poolVaciar(p) p.n = 0 end

local parts = nuevoPool(260, function() return {x = 0, y = 0, vx = 0, vy = 0, vida = 0, vmax = 1, r = 1, g = 1, b = 1, grav = 0, tam = 1, haciaX = nil} end)
local flotantes = nuevoPool(14, function() return {x = 0, y = 0, t = 0, txt = "", col = C.blanco} end)
local items = nuevoPool(60, function() return {x = 0, y = 0, w = 8, h = 8, vx = 0, vy = 0, t = 0, clase = "", id = 1, suelo = false, jalado = false} end)
local balas = nuevoPool(40, function() return {x = 0, y = 0, w = 4, h = 4, vx = 0, vy = 0, grav = 0, tipo = "", t = 0, rueda = false, suelo = false} end)
-- (antes) local bolas = nuevoPool(4, function() return {x = 0, y = 0, w = 8, h = 8, vx = 0, vy = 0, n = 1, t = 0, rebotes = 0, maxReb = 3, kills = 0, rot = 0, tipos = {}, suelo = false} end)
local bolas = nuevoPool(9, function() return {x = 0, y = 0, w = 8, h = 8, vx = 0, vy = 0, n = 1, t = 0, rebotes = 0, maxReb = 3, kills = 0, rot = 0, tipos = {}, suelo = false, extra = false, nTipos = 0} end)
-- NUEVO: cohetes y chispas del dron (del jugador) + estado de lo nuevo
local misiles = nuevoPool(12, function() return {x = 0, y = 0, w = 6, h = 4, vx = 0, vy = 0, t = 0, tipo = "cohete"} end)
local NV = {dron = {t = 0, x = 0, y = 0, tDisp = 0}}
V3 = V3 or {hd = 0, doom = nil}   -- (3.0) lo de la version 3.0 (tabla global: ya hay muchos locales)

local function particula(x, y, vx, vy, vida, col, grav, tam)
    local p = poolSacar(parts)
    if not p then return end
    p.x, p.y, p.vx, p.vy, p.vida, p.vmax = x, y, vx, vy, vida, vida
    p.r, p.g, p.b = col[1], col[2], col[3]
    p.grav, p.tam, p.haciaX = grav or 0, tam or 1, nil
    return p
end
local function explosion(x, y, n, col, vel)
    for i = 1, n do
        local a = rnd() * pi * 2
        local v = (vel or 60) * (0.4 + rnd() * 0.8)
        particula(x, y, cos(a) * v, sin(a) * v - 20, 0.4 + rnd() * 0.4, col or C.amarillo, 120, (rnd() < 0.3) and 2 or 1)
    end
end
local function flotar(txt, x, y, col)
    -- (3.0) si ya hay un letrero en ese lugar, el nuevo se pone arriba (asi no se enciman)
    for _ = 1, 3 do
        local choca = false
        for i = 1, flotantes.n do
            local o = flotantes[i]
            if abs(o.y - y) < 7 and abs(o.x - x) < 30 then choca = true; y = o.y - 7 end
        end
        if not choca then break end
    end
    local f = poolSacar(flotantes)
    if not f then return end
    f.txt, f.x, f.y, f.t, f.col = txt, x, y, 1.1, col or C.blanco
end

-- =====================================================================
-- ESTADO DE LA ETAPA
-- =====================================================================
local j = {x = 0, y = 0, w = 8, h = 11, vx = 0, vy = 0, dir = 1, tq = {}, nt = 0, enCamino = 0}
G.j = j
local enemigos = {}
local jefe = nil
local E = {}   -- funciones de la etapa

local function puntos(n, x, y, col)
    G.puntos = G.puntos + n
    if x then flotar(numTxt("pts" .. (n % 97), n, "+"), x, y, col or C.blanco) end
end

-- enemigo nuevo (cayendo desde arriba con brillo)
local function nuevoEnemigo(tipo, x, y)
    local e = {tipo = tipo, x = x, y = y, w = 10, h = 10, vx = 0, vy = 0, dir = (rnd() < 0.5) and -1 or 1,
        suelo = false, t = rnd() * 2, succ = 0, aparece = 0.7, vida = 0, enojado = false, aturdido = 0,
        tSalto = 1.5 + rnd() * 2.5, tDisp = 2 + rnd() * 2, enHaz = false, muerto = false, entrando = 0, bajar = 0,
        rueda = 0, congelado = 0, carga = 0, tCarga = 2.5 + rnd() * 2, yObj = OY + 12 + rnd(0, 36)}   -- NUEVO: rueda, congelado, carga...
    if ENEMIGOS[tipo].vuela then e.vx = e.dir * 20; e.vy = 14 end
    enemigos[#enemigos + 1] = e
    explosion(x + 5, y + 5, 8, C.blanco, 40)
    return e
end

-- NUEVO: un enemigo dispara (gota de la nube)
function NV.disparoEnemigo(tipo, x, y, vx, vy, grav)
    local b = poolSacar(balas)
    if not b then return end
    local s = Arte.s[tipo]
    b.tipo, b.x, b.y, b.vx, b.vy, b.grav, b.rueda, b.t = tipo, x, y, vx, vy, grav or 0, false, 0
    b.w, b.h = s.w - 2, s.h - 2
    sonar(SFX.bala)
    return b
end

local function lugarAparicion(i)
    local segs = N.segs
    if #segs == 0 then return 20 + rnd(0, 160), 30 end
    local s = segs[(i * 5 + N.etapa) % #segs + 1]
    local c = rnd(s[2], s[3])
    return (c - 1) * T - 1, OY + (s[1] - 1) * T - 12
end

-- objetos que caen: dulces, monedas, letras, poderes
local function soltarItem(clase, id, x, y, vx, vy)
    local it = poolSacar(items)
    if not it then return end
    it.clase, it.id, it.x, it.y = clase, id, x, y
    it.vx, it.vy = vx or 0, vy or -90
    it.t, it.suelo, it.jalado = 0, false, false
    it.w, it.h = (clase == "moneda") and 6 or ((clase == "dulce") and 8 or 11), (clase == "moneda") and 6 or ((clase == "dulce") and 8 or 11)
    return it
end

local function letraFaltante()
    for i = 1, #PALABRA do if not save.letras[i] then return i end end
    return nil
end

local function derrotar(e, combo, desdeX)
    if e.muerto then return end
    e.muerto = true
    local d = ENEMIGOS[e.tipo]
    local mult = max(1, combo or 1)
    puntos(d.puntos * mult, e.x, e.y - 4, (mult > 1) and C.amarillo or C.blanco)
    explosion(e.x + 5, e.y + 5, 12, C.blanco, 70)
    if e.tipo == "dorada" then NV.premioDorado(e.x + 5, e.y + 5) end   -- (2.0)
    G.vencidos = G.vencidos + 1
    if G.LGX then G.LGX.vencio(e.tipo, mult) end   -- (logros) cuenta los enemigos y los combos
    local m = MUNDOS[N.mundo]
    local id = m.dulces[rnd(1, #m.dulces)]
    soltarItem("dulce", id, e.x + 1, e.y, (rnd() - 0.5) * 60, -110)
    if rnd() < 0.7 then soltarItem("moneda", 1, e.x + 2, e.y, (rnd() - 0.5) * 70, -130) end
    if mult >= 3 then soltarItem("moneda", 1, e.x + 2, e.y, (rnd() - 0.5) * 70, -150) end
    -- (antes) local premio = dif().premio
    local premio = dif().premio * (1 + 0.3 * ((save.suerte or 1) - 1))   -- (3.0) SUERTE
    if e.tipo == "pelusa" then soltarItem("moneda", 1, e.x + 2, e.y, (rnd() - 0.5) * 80, -140) end   -- (3.0) la PELUSA suelta monedas
    if e.tipo == "raton" then for k = 1, 2 do soltarItem("moneda", 1, e.x + 2, e.y, (rnd() - 0.5) * 90, -150) end end   -- (3.0) RATON: 2 monedas
    -- (antes) if rnd() < 0.04 * (1 + 0.3 * ((save.suerte or 1) - 1)) then soltarItem("cofre", 1, e.x + 1, e.y, 0, -130) end   -- (3.0) COFRE SORPRESA
    if rnd() < 0.04 * (1 + 0.3 * ((save.suerte or 1) - 1)) * G.V4.factorCofre() then soltarItem("cofre", G.V4.tipoCofre(), e.x + 1, e.y, 0, -130) end   -- (4.0) COFRES de MADERA, HIERRO, ORO y DOOMSITA
    if V3.hd > 0 then for k = 1, 2 do soltarItem("moneda", 1, e.x + 2, e.y, (rnd() - 0.5) * 90, -150) end end   -- (3.0) HORA DORADA
    local r = rnd()
    if r < premio * 0.8 and not G.sinFin then
        local l = letraFaltante()
        if l then soltarItem("letra", l, e.x, e.y, 0, -120) end
    elseif r < premio * 1.6 then
        soltarItem("poder", rnd(1, #PODERES), e.x, e.y, 0, -120)
    end
end

-- ------------------------------------------------------------------ jugador
local function velSalto() return 205 + (save.botas - 1) * 18 end

local function reaparecer()
    j.x, j.y = 12 * T, PISO - j.h
    j.vx, j.vy = 0, 0
    j.inv = 2
    j.dir = 1
end

local function perderVida()
    if G.sinFin then
        G.vidasSF = G.vidasSF - 1
        if G.vidasSF <= 0 then E.terminarSinFin(); return end
    else
        save.vidas = save.vidas - 1
        if save.vidas <= 0 then
            save.vidas = 0
            G.estado = "gameover"; G.menu = 1; G.tFin = 0; G.aviso = nil
            aireSonando(false)
            sonar(SFX.danio)
            return
        end
    end
    j.cor = maxCorazones()
    -- lo que estaba en el tanque se escapa
    for k = 1, j.nt do
        local x, y = lugarAparicion(k + 3)
        nuevoEnemigo(j.tq[k], x, y)
    end
    j.nt = 0
    reaparecer()
    avisar("UNA VIDA MENOS!", C.rojo, 1.5)
end

local function herir()
    if j.inv > 0 or G.fase ~= "jugando" or G.invencible then return end
    if (j.estrella or 0) > 0 then return end   -- NUEVO: con la ESTRELLA no te pasa nada
    if j.escudo then
        j.escudo = false; j.inv = 1.2
        explosion(j.x + 4, j.y + 5, 14, C.cian, 60)
        sonar(SFX.golpe)
        return
    end
    j.cor = j.cor - 1
    j.inv = 1.6
    G.sinDanio = false
    G.racha = 0   -- (2.0) un golpe corta la RACHA
    G.temblor = 0.25
    sonar(SFX.danio)
    explosion(j.x + 4, j.y + 5, 10, C.rojo, 60)
    if j.cor <= 0 then perderVida() end
end

local function disparar()
    if j.nt <= 0 then return end
    local b = poolSacar(bolas)
    if not b then return end
    local n = min(6, j.nt)
    local r = 3 + n
    b.n = n
    b.w, b.h = 2 * r + 1, 2 * r + 1
    b.x = j.x + j.w / 2 + j.dir * 6 - b.w / 2
    b.y = j.y + j.h - b.h
    b.x = max(T, min(W - T - b.w, b.x))
    b.vx = j.dir * 165
    b.vy = -30
    b.t, b.rebotes, b.kills, b.rot = 0, 0, 0, 0
    b.maxReb = 2 + save.potencia
    for k = 1, 6 do b.tipos[k] = j.tq[k] end
    b.nTipos = j.nt
    b.extra = false
    -- NUEVO: BOLA TRIPLE: salen dos bolas mas hacia arriba (no sueltan premios, al jefe le pegan 1)
    if (j.triple or 0) > 0 then
        for k = 1, 2 do
            local b2 = poolSacar(bolas)
            if b2 then
                b2.n, b2.w, b2.h, b2.x, b2.y = n, b.w, b.h, b.x, b.y - 2
                b2.vx = j.dir * 150
                b2.vy = (k == 1) and -170 or -280
                b2.t, b2.rebotes, b2.kills, b2.rot = 0, 0, 0, 0
                b2.maxReb = b.maxReb
                b2.nTipos = 0
                b2.extra = true
            end
        end
    end
    j.nt = 0
    j.vx = -j.dir * 40
    sonar(SFX.disparo)
end

local function usarBomba()
    if G.estado ~= "juego" or G.fase ~= "jugando" then return end
    if save.bombas <= 0 then avisar("NO TIENES BOMBAS", C.gris, 1); sonar(SFX.no); return end
    save.bombas = save.bombas - 1
    sonar(SFX.boom)
    G.temblor = 0.4; G.flash = 0.25
    local cx, cy = j.x + 4, j.y + 5
    explosion(cx, cy, 40, C.naranja, 120)
    for _, e in ipairs(enemigos) do
        if not e.muerto and e.entrando == 0 then
            local dx, dy = e.x + 5 - cx, e.y + 5 - cy
            if dx * dx + dy * dy < 55 * 55 then derrotar(e, 1)
            else e.aturdido = 4; e.succ = max(e.succ, 0.5) end
        end
    end
    if jefe and not jefe.muriendo then
        local dx, dy = jefe.x + jefe.w / 2 - cx, jefe.y + jefe.h / 2 - cy
        if dx * dx + dy * dy < 85 * 85 then E.danarJefe(3) end
    end
    V3.golpeArea(cx, cy, 85, 3)   -- (3.0) la bomba tambien le pega a la MONTANA DE BASURA
end

-- ------------------------------------------------------------------ NUEVO: armas (L1/R1 elige, X/Y usa)
function NV.armaAbierta(k)
    local a = ARMAS[k]
    return (not a.jefe) or save.jefes[a.jefe] or (save[a.save] or 0) > 0
end

function NV.cambiarArma(d)
    local k = save.arma or 1
    for _ = 1, #ARMAS do
        k = (k - 1 + d) % #ARMAS + 1
        if NV.armaAbierta(k) then break end
    end
    save.arma = k
    sonar(SFX.menu)
    avisar(ARMAS[k].nombre .. ": " .. (save[ARMAS[k].save] or 0), C.cian, 1)
end

function NV.lanzarMisil(tipo, x, y, vx, vy)
    local m = poolSacar(misiles)
    if not m then return end
    m.tipo, m.x, m.y, m.vx, m.vy, m.t = tipo, x, y, vx, vy, 0
    if tipo == "cohete" then m.w, m.h = 8, 5 else m.w, m.h = 3, 3 end
    return m
end

function NV.usarArma()
    if G.estado ~= "juego" or G.fase ~= "jugando" then return end
    local a = ARMAS[save.arma or 1] or ARMAS[1]
    if a.save == "bombas" then usarBomba(); return end
    if (save[a.save] or 0) <= 0 then avisar("NO TIENES " .. a.nombre, C.gris, 1); sonar(SFX.no); return end
    save[a.save] = save[a.save] - 1
    if a.save == "cohetes" then
        local nx, ny = j.x + j.w / 2 + j.dir * 7, j.y + 4
        NV.lanzarMisil("cohete", nx - 4, ny, j.dir * 175, 0)
        sonar(SFX.disparo)
    elseif a.save == "hielos" then
        G.flash = 0.15
        sonar(SFX.poder)
        for _, e in ipairs(enemigos) do
            if not e.muerto and e.entrando <= 0 then e.aturdido = 6; e.congelado = 6; e.rueda = 0; e.carga = 0 end
        end
        if jefe and not jefe.muriendo then jefe.congelado = 3 end
        explosion(j.x + 4, j.y + 5, 30, C.cian, 110)
        avisar("CONGELADOS!", C.cian, 1.2)
    elseif a.save == "drones" then
        local d = NV.dron
        d.t, d.x, d.y, d.tDisp = 20, j.x, j.y - 14, 0.5
        sonar(SFX.poder)
        avisar("DRON AMIGO!", C.cian, 1.2)
    elseif a.save == "invencibles" then
        j.estrella = 8
        sonar(SFX.vida)
        avisar("ESTRELLA! NADIE TE PARA", C.rosa, 1.5)
    end
end

local function actualizarJugador(dt)
    local e = G.entrada
    j.inv = max(0, j.inv - dt)
    j.turbo = max(0, j.turbo - dt)
    j.iman = max(0, j.iman - dt)
    j.bajar = max(0, j.bajar - dt)
    j.anim = j.anim + dt
    -- (antes) local vel = j.aspirando and 34 or 64
    j.triple = max(0, (j.triple or 0) - dt); j.veloz = max(0, (j.veloz or 0) - dt); j.estrella = max(0, (j.estrella or 0) - dt)
    local vel = (j.aspirando and 34 or 64) * ((j.veloz > 0) and 1.5 or 1)   -- NUEVO: SUPER VELOZ
    local objetivo = 0
    if e.izq then objetivo = -vel; j.dir = -1 elseif e.der then objetivo = vel; j.dir = 1 end
    if MUNDOS[N.mundo].hielo and j.suelo then
        j.vx = j.vx + (objetivo - j.vx) * min(1, dt * 3.5)
    elseif j.suelo or objetivo ~= 0 then
        j.vx = j.vx + (objetivo - j.vx) * min(1, dt * 18)
    end
    -- salto: el boton se lee de las dos fuentes (control y teclado) y solo cuenta el borde
    j.coyote = j.suelo and 0.09 or max(0, j.coyote - dt)
    if e.salto and not j.saltoAnt then j.buffer = 0.12 end
    j.buffer = max(0, j.buffer - dt)
    if j.buffer > 0 then
        if e.abajo and j.suelo and sobrePlataforma(j) then
            j.bajar = 0.25; j.y = j.y + 2; j.suelo = false; j.buffer = 0; j.coyote = 0
        elseif j.coyote > 0 then
            j.vy = -velSalto(); j.suelo = false; j.coyote = 0; j.buffer = 0
            sonar(SFX.salto)
        elseif save.alas >= 2 and not j.dobleUsado and e.salto and not j.saltoAnt then   -- (2.0) ALAS: doble salto
            j.vy = -velSalto() * 0.92; j.dobleUsado = true; j.buffer = 0; j.alaT = 0.4
            explosion(j.x + 4, j.y + j.h, 8, C.blanco, 35)
            sonar(SFX.salto2)
        end
    end
    if j.suelo then j.dobleUsado = false end   -- (2.0)
    j.reloj = max(0, (j.reloj or 0) - dt); j.alaT = max(0, (j.alaT or 0) - dt)   -- (2.0)
    j.mega = max(0, (j.mega or 0) - dt); j.doble = max(0, (j.doble or 0) - dt)   -- (3.0)
    if not e.salto and j.vy < -90 then j.vy = j.vy * 0.82 end   -- salto corto si sueltas A
    j.saltoAnt = e.salto
    moverCuerpo(j, dt, gravedad(), j.bajar > 0)
    -- aspiradora: mantener = aspira, soltar = dispara (cualquier fuente)
    if j.bloqueoAsp then
        if not e.aspirar then j.bloqueoAsp = false end
        j.aspirando = false
    elseif e.aspirar then
        j.aspirando = true
    elseif j.aspirando then
        j.aspirando = false
        disparar()
    end
    aireSonando(j.aspirando and G.estado == "juego")
end

-- el chorro de la aspiradora: punta y si un punto esta adentro
local function boquilla() return j.x + j.w / 2 + j.dir * 7, j.y + 7 end
-- (antes) local function largoHaz() return (j.turbo > 0) and 58 or 44 end
local function largoHaz() return ((j.mega or 0) > 0) and 72 or ((j.turbo > 0) and 58 or 44) end   -- (3.0) MEGA: mas largo
local function enHaz(cx, cy, medio)
    local nx, ny = boquilla()
    local dx = (cx - nx) * j.dir
    if dx < -5 or dx > largoHaz() then return false end
    return abs(cy - ny) < 5 + max(0, dx) * 0.32 + (medio or 0)
end

-- ------------------------------------------------------------------ NUEVO: como se mueven los enemigos nuevos
function NV.vuelaNuevo(e, dt, v)
    if e.tipo == "nube" then
        -- pasea arriba de lado a lado y te tira gotas si estas abajo
        e.vx = e.dir * v
        e.vy = (e.yObj + sin(e.t * 2) * 4 - e.y) * 2
        e.tDisp = e.tDisp - dt
        if e.tDisp <= 0 and abs((j.x + j.w / 2) - (e.x + 5)) < 12 and j.y > e.y + 8 then
            e.tDisp = 1.6 + rnd() * 1.2
            NV.disparoEnemigo("gota", e.x + 3, e.y + 10, 0, 30, 220)
        end
        return true
    elseif e.tipo == "abeja" then
        e.tCarga = e.tCarga - dt
        if e.carga > 0 then          -- se lanza contra ti
            e.carga = e.carga - dt
        elseif e.tCarga <= 0.5 then  -- aviso: se queda quieta temblando
            e.vx, e.vy = e.vx * 0.85, e.vy * 0.85
            if e.tCarga <= 0 then
                local dx, dy = (j.x - e.x), (j.y - e.y)
                local dist = max(1, sqrt(dx * dx + dy * dy))
                e.vx, e.vy = dx / dist * v * 3.2, dy / dist * v * 3.2
                e.carga = 0.7
                e.tCarga = 2.8 + rnd() * 1.5
            end
        else                         -- zumba en zigzag arriba de ti
            local ox, oy = j.x + sin(e.t * 1.3) * 40, j.y - 32
            e.vx = e.vx + ((ox - e.x) * 1.2 - e.vx) * min(1, dt * 2)
            e.vy = e.vy + ((oy - e.y) * 1.2 + sin(e.t * 8) * 30 - e.vy) * min(1, dt * 2)
            local lim = v * 1.5
            e.vx = max(-lim, min(lim, e.vx)); e.vy = max(-lim, min(lim, e.vy))
        end
        return true
    end
    return false
end

function NV.sueloNuevo(e, dt, v)
    if e.tipo == "dorada" then   -- (2.0) la GELATINA DORADA huye de ti dando brincos
        e.dir = (j.x + j.w / 2 > e.x + 5) and -1 or 1
        e.vx = e.dir * v
        e.tSalto = e.tSalto - dt
        if e.tSalto <= 0 then
            e.tSalto = 0.7 + rnd() * 0.9
            e.vy = -velSalto() * ((rnd() < 0.4) and 1 or 0.6)
        end
        return true
    end
    if e.tipo ~= "rana" then return false end
    -- el SAPO espera y luego salta hacia donde estas
    e.vx = 0
    e.tSalto = e.tSalto - dt
    if e.tSalto <= 0 then
        e.dir = (j.x > e.x) and 1 or -1
        e.vy = -velSalto() * ((j.y < e.y - 12) and 1.08 or 0.7)
        e.vx = e.dir * v * 2.2
        e.tSalto = 1.1 + rnd() * 0.8
    end
    return true
end

function NV.sueloExtra(e, dt, v)
    if e.tipo == "erizo" then
        if e.rueda > 0 then
            e.vx = e.dir * v * 3
        else
            e.tDisp = e.tDisp - dt
            if e.tDisp <= 0 and abs(j.y - e.y) < 14 then
                e.tDisp = 3 + rnd() * 2
                e.rueda = 1.6
                e.dir = (j.x > e.x) and 1 or -1
                flotar("!", e.x + 3, e.y - 6, C.naranja)
            end
        end
    elseif e.tipo == "escudito" then
        e.tDisp = e.tDisp - dt
        if e.tDisp <= 0 then
            e.tDisp = 1.2
            if abs(j.y - e.y) < 14 then e.dir = (j.x > e.x) and 1 or -1; e.vx = e.dir * v end
        end
    end
end

-- ------------------------------------------------------------------ enemigos
local function actualizarEnemigo(e, dt)
    local d = ENEMIGOS[e.tipo]
    e.t = e.t + dt
    if e.aparece > 0 then
        e.aparece = e.aparece - dt
        if not d.vuela then moverCuerpo(e, dt, gravedad(), false) end
        return
    end
    if e.entrando > 0 then   -- volando hacia la boquilla
        local nx, ny = boquilla()
        local k = min(1, dt * 18)
        e.x = e.x + (nx - 5 - e.x) * k
        e.y = e.y + (ny - 5 - e.y) * k
        e.entrando = e.entrando - dt
        if e.entrando <= 0 then
            e.muerto = true; e.capturado = true
            j.enCamino = max(0, j.enCamino - 1)
            j.nt = j.nt + 1
            j.tq[j.nt] = e.tipo
            G.capturas = G.capturas + 1
            sonar(SFX.captura)
            flotar("TANQUE " .. j.nt .. "/" .. capacidad(), j.x - 6, j.y - 8, C.cian)
            NV.sumarRacha(e)   -- (2.0) RACHA de capturas
        end
        return
    end
    e.vida = e.vida + dt
    if e.tipo == "dorada" and NV.doradaSeVa(e) then return end   -- (2.0) la GELATINA DORADA se escapa
    if not e.enojado and e.vida > dif().enojo and not G.sinFin then
        e.enojado = true
        flotar("GRR!", e.x - 2, e.y - 6, C.rojo)
    elseif G.sinFin and not e.enojado and e.vida > dif().enojo - min(12, G.ola) then
        e.enojado = true
    end
    e.aturdido = max(0, e.aturdido - dt)
    -- NUEVO: congelado (solo se ve) y el ERIZO hecho bola (asi no se puede aspirar)
    e.congelado = max(0, e.congelado - dt)
    e.rueda = (e.aturdido > 0) and 0 or max(0, e.rueda - dt)
    -- la aspiradora
    e.enHaz = false
    -- (antes) if j.aspirando and enHaz(e.x + 5, e.y + 5, 5) then
    if j.aspirando and enHaz(e.x + 5, e.y + 5, 5) and e.rueda <= 0 then
        e.enHaz = true
        local fuerza = (1.5 + 0.35 * (save.motor - 1)) * ((j.turbo > 0) and 1.8 or 1) / d.peso
        if e.enojado then fuerza = fuerza * 0.75 end
        if (j.mega or 0) > 0 then fuerza = fuerza * 2.2 end   -- (3.0) MEGA ASPIRADORA
        if e.aturdido > 0 then fuerza = fuerza * 2 end
        -- NUEVO: el ESCUDITO se tapa con su escudo si te mira
        if e.tipo == "escudito" and e.aturdido <= 0 and e.dir == ((j.x > e.x) and 1 or -1) then fuerza = fuerza * 0.3 end
        e.succ = min(1, e.succ + fuerza * dt)
        local nx, ny = boquilla()
        local jalon = 18 + 50 * e.succ
        local dx, dy = nx - (e.x + 5), ny - (e.y + 5)
        local dist = max(1, sqrt(dx * dx + dy * dy))
        e.x = e.x + dx / dist * jalon * dt
        if d.vuela then e.y = e.y + dy / dist * jalon * dt end
        -- cuenta tambien los que ya van volando hacia la boquilla
        if e.succ >= 1 and j.nt + j.enCamino < capacidad() then
            e.entrando = 0.14
            j.enCamino = j.enCamino + 1
            return
        end
    else
        e.succ = max(0, e.succ - dt * 0.7)
    end
    local quieto = e.enHaz or e.aturdido > 0
    local v = d.vel * dif().vel * (e.enojado and 1.6 or 1) * (G.sinFin and (1 + min(0.6, G.ola * 0.03)) or 1)
    if j.reloj > 0 then v = v * 0.45 end   -- (2.0) RELOJ: todos van lentos
    if d.vuela then
        if quieto then e.vx, e.vy = e.vx * 0.9, e.vy * 0.9
        elseif e.tipo == "fantasmita" then
            local dx, dy = (j.x - e.x), (j.y - e.y)
            local dist = max(1, sqrt(dx * dx + dy * dy))
            e.vx = e.vx + (dx / dist * v - e.vx) * min(1, dt * 1.5)
            e.vy = e.vy + (dy / dist * v + sin(e.t * 3) * 14 - e.vy) * min(1, dt * 1.5)
        elseif NV.vuelaNuevo(e, dt, v) then   -- NUEVO: NUBE GRUNONA y ABEJA
        else   -- globo: rebota por toda la pantalla
            if abs(e.vx) < 5 then e.vx = e.dir * v end
            if abs(e.vy) < 5 then e.vy = v * 0.8 end
            e.vx = (e.vx > 0) and v or -v
            e.vy = (e.vy > 0) and v * 0.8 or -v * 0.8
        end
        e.x = e.x + e.vx * dt
        e.y = e.y + e.vy * dt
        if e.x < T then e.x = T; e.vx = abs(e.vx); e.dir = 1 end
        if e.x + e.w > W - T then e.x = W - T - e.w; e.vx = -abs(e.vx); e.dir = -1 end
        if e.y < OY + 2 then e.y = OY + 2; e.vy = abs(e.vy) end
        if e.y + e.h > PISO then e.y = PISO - e.h; e.vy = -abs(e.vy) end
        if e.vx ~= 0 then e.dir = (e.vx > 0) and 1 or -1 end
    else
        e.bajar = max(0, e.bajar - dt)
        if quieto then
            e.vx = e.vx * 0.8
        elseif e.suelo then
            if e.tipo == "gelatina" then
                -- da saltitos
                e.vx = 0
                e.tSalto = e.tSalto - dt
                if e.tSalto <= 0 then
                    if not hayPisoAdelante(e, e.dir) and rnd() < 0.7 then e.dir = -e.dir end
                    if rnd() < 0.18 then e.vy = -velSalto() * 1.02 else e.vy = -110 end
                    e.vx = e.dir * v * 1.6
                    e.tSalto = 0.5 + rnd() * 0.6
                end
            elseif NV.sueloNuevo(e, dt, v) then   -- NUEVO: el SAPO salta hacia ti
            else
                e.vx = e.dir * v
                if not hayPisoAdelante(e, e.dir) and rnd() < 0.85 then e.dir = -e.dir; e.vx = e.dir * v end
                e.tSalto = e.tSalto - dt
                if e.tSalto <= 0 then
                    e.tSalto = 2 + rnd() * 3
                    if j.y < e.y - 12 or rnd() < 0.3 then e.vy = -velSalto() * 1.02
                    elseif sobrePlataforma(e) and j.y > e.y + 12 then e.bajar = 0.25; e.y = e.y + 2 end
                end
            end
            -- el robot loco avienta chispas si estas en su piso (desde la SELVA)
            if e.tipo == "robot" and N.mundo >= 3 then
                e.tDisp = e.tDisp - dt
                if e.tDisp <= 0 and abs(j.y - e.y) < 10 then
                    e.tDisp = 3 + rnd() * 2
                    local b = poolSacar(balas)
                    if b then
                        b.tipo, b.x, b.y, b.w, b.h = "chispaE", e.x + 3, e.y + 3, 5, 5
                        b.vx = ((j.x > e.x) and 1 or -1) * 80; b.vy = 0; b.grav = 0; b.t = 0; b.rueda = false
                        e.dir = (j.x > e.x) and 1 or -1
                        sonar(SFX.bala)
                    end
                end
            end
            NV.sueloExtra(e, dt, v)   -- NUEVO: ERIZO rueda, ESCUDITO voltea a verte
        end
        local choco = moverCuerpo(e, dt, gravedad(), e.bajar > 0)
        if choco then e.dir = -e.dir; e.vx = -e.vx end
    end
    -- tocar al jugador
    if (j.estrella or 0) > 0 and toca(e, j) then derrotar(e, 2); return end   -- NUEVO: ESTRELLA
    -- (antes) if e.succ < 0.25 and e.aturdido <= 0 and toca(e, j) then herir() end
    if e.succ < 0.25 and e.aturdido <= 0 and e.tipo ~= "dorada" and toca(e, j) then herir() end   -- (2.0) la dorada no lastima
end

-- ------------------------------------------------------------------ bolas
local function reventarBola(b)
    local cx, cy = b.x + b.w / 2, b.y + b.h / 2
    explosion(cx, cy, 18, C.cian, 80)
    sonar(SFX.golpe)
    for k = 1, b.nTipos do
        b.kills = b.kills + 1
        local d = ENEMIGOS[b.tipos[k]]
        puntos(d.puntos, nil)
        if b.tipos[k] == "dorada" then NV.premioDorado(cx, cy) end   -- (2.0)
        G.vencidos = G.vencidos + 1
        if G.LGX then G.LGX.vencio(b.tipos[k], b.kills) end   -- (logros) cuenta los que revientan en la bola
        local m = MUNDOS[N.mundo]
        soltarItem("dulce", m.dulces[rnd(1, #m.dulces)], cx - 4, cy - 4, (rnd() - 0.5) * 100, -140)
        if rnd() < 0.6 then soltarItem("moneda", 1, cx - 3, cy - 3, (rnd() - 0.5) * 100, -150) end
        local r = rnd()
        local premio = dif().premio * (1 + 0.3 * ((save.suerte or 1) - 1))   -- (3.0) SUERTE
        if V3.hd > 0 then soltarItem("moneda", 1, cx - 3, cy - 3, (rnd() - 0.5) * 100, -150); soltarItem("moneda", 1, cx - 3, cy - 3, (rnd() - 0.5) * 100, -150) end   -- (3.0) HORA DORADA
        if b.tipos[k] == "pelusa" then soltarItem("moneda", 1, cx - 3, cy - 3, (rnd() - 0.5) * 100, -150) end   -- (3.0) PELUSA
        -- (antes) if r < dif().premio * 0.6 and not G.sinFin then
        if r < premio * 0.6 and not G.sinFin then
            local l = letraFaltante()
            if l then soltarItem("letra", l, cx - 5, cy - 5, (rnd() - 0.5) * 60, -130) end
        -- (antes) elseif r < dif().premio * 1.2 then
        elseif r < premio * 1.2 then
            soltarItem("poder", rnd(1, #PODERES), cx - 5, cy - 5, (rnd() - 0.5) * 60, -130)
        end
    end
    b.nTipos = 0
    if b.kills >= 2 then
        G.mejorCombo = max(G.mejorCombo, b.kills)
        flotar(numTxt("combo" .. min(b.kills, 12), b.kills, "COMBO x"), cx - 18, cy - 14, C.amarillo)
        puntos(250 * b.kills * (b.kills - 1), nil)
        sonar(SFX.combo)
    end
end

local function actualizarBolas(dt)
    local i = 1
    while i <= bolas.n do
        local b = bolas[i]
        b.t = b.t + dt
        b.rot = b.rot + b.vx * dt * 0.15
        local choco = moverCuerpo(b, dt, gravedad(), false)
        if choco then
            b.vx = -b.vx; b.rebotes = b.rebotes + 1
            explosion(b.x + b.w / 2, b.y + b.h / 2, 4, C.blanco, 40)
        end
        local fin = b.rebotes > b.maxReb or b.t > 6
        -- tumbar enemigos en el camino
        for _, e in ipairs(enemigos) do
            if not e.muerto and e.entrando <= 0 and e.aparece <= 0 and toca(b, e) then
                b.kills = b.kills + 1
                derrotar(e, b.kills)
                if b.kills >= 2 then sonar(SFX.combo) else sonar(SFX.golpe) end
            end
        end
        if jefe and not jefe.muriendo and jefe.inv <= 0 and not jefe.escondido and toca(b, jefe) then
            -- (antes) E.danarJefe(b.n + save.potencia - 1)
            E.danarJefe(b.extra and 1 or (b.n + save.potencia - 1))   -- NUEVO: las bolas extra de la TRIPLE pegan 1
            fin = true
        end
        if V3.doom and V3.golpe(b, b.extra and 1 or (b.n + save.potencia - 1)) then fin = true end   -- (3.0) MONTANA DE BASURA
        if fin then
            reventarBola(b)
            poolQuitar(bolas, i)
        else
            i = i + 1
        end
    end
end

-- ------------------------------------------------------------------ objetos
local function recoger(it)
    if it.clase == "dulce" then
        puntos(DULCES[it.id].pts, it.x, it.y - 6, C.rosa)
        sonar(SFX.dulce)
        if rnd() < 0.35 then save.monedas = save.monedas + 1; G.monedasEtapa = G.monedasEtapa + 1 end
    elseif it.clase == "cofre" then   -- (3.0) COFRE SORPRESA: 25 monedas y chispas doradas
        -- (antes) save.monedas = save.monedas + 25; G.monedasEtapa = G.monedasEtapa + 25
        -- (antes) explosion(it.x + 4, it.y + 3, 14, C.amarillo, 70)
        -- (antes) avisar("COFRE SORPRESA! +25 MONEDAS", C.amarillo, 1.8)
        -- (antes) sonar(SFX.vida)
        G.V4.abrirCofre(it)   -- (4.0) cada tipo de cofre da su premio y se abre con animacion
        G.cofres = (G.cofres or 0) + 1
    elseif it.clase == "moneda" then
        save.monedas = save.monedas + 1; G.monedasEtapa = G.monedasEtapa + 1
        if (j.doble or 0) > 0 then save.monedas = save.monedas + 1; G.monedasEtapa = G.monedasEtapa + 1 end   -- (3.0) MONEDAS x2
        sonar(SFX.moneda)
    elseif it.clase == "letra" then
        save.letras[it.id] = true
        sonar(SFX.letra)
        flotar(PALABRA[it.id] .. "!", it.x, it.y - 6, C.amarillo)
        if not letraFaltante() then
            save.letras = {}
            save.vidas = min(9, save.vidas + 1)
            avisar("SUPER! VIDA EXTRA!", C.amarillo, 2.5)
            sonar(SFX.vida)
            if G.LG then G.LG.ganar("super") end   -- (logros) S-U-P-E-R
        end
    elseif it.clase == "poder" then
        local p = PODERES[it.id]
        if p == "turbo" then j.turbo = 12
        elseif p == "tanque" then j.tanqueGrande = true
        elseif p == "escudo" then j.escudo = true
        elseif p == "iman" then j.iman = 15
        elseif p == "bomba" then save.bombas = min(9, save.bombas + 1)
        elseif p == "corazon" then j.cor = min(maxCorazones(), j.cor + 1)
        -- NUEVOS poderes
        elseif p == "triple" then j.triple = 15
        elseif p == "veloz" then j.veloz = 12
        -- (antes) elseif p == "cohete" then save.cohetes = min(9, save.cohetes + 1) end
        elseif p == "cohete" then save.cohetes = min(9, save.cohetes + 1)
        -- (antes) elseif p == "reloj" then j.reloj = 10; sonar(SFX.reloj) end   -- (2.0) RELOJ: 10 segundos de tiempo lento
        elseif p == "reloj" then j.reloj = 10; sonar(SFX.reloj)   -- (2.0) RELOJ: 10 segundos de tiempo lento
        elseif p == "mega" then j.mega = 12                       -- (3.0) MEGA ASPIRADORA: chorro largo y fuerte
        -- (antes) elseif p == "doble" then j.doble = 15 end                 -- (3.0) MONEDAS x2
        elseif p == "doble" then j.doble = 15                      -- (3.0) MONEDAS x2
        elseif p == "lluvia" then                                  -- (3.0) LLUVIA DE MONEDAS: caen 12 monedas del techo
            for k = 1, 12 do soltarItem("moneda", 1, rnd(T + 6, W - T - 14), OY + 4 + rnd(0, 10), (rnd() - 0.5) * 40, 20) end
        end
        avisar(NOMBRE_PODER[p], C.cian, 1.6)
        sonar(SFX.poder)
        G.poderes = G.poderes + 1
    end
end

local function actualizarItems(dt)
    local radio = 10 + (save.iman - 1) * 8 + ((j.iman > 0) and 60 or 0)
    local jx, jy = j.x + j.w / 2, j.y + j.h / 2
    local i = 1
    while i <= items.n do
        local it = items[i]
        it.t = it.t + dt
        local cx, cy = it.x + it.w / 2, it.y + it.h / 2
        local dx, dy = jx - cx, jy - cy
        local d2 = dx * dx + dy * dy
        local jala = d2 < radio * radio or (j.aspirando and enHaz(cx, cy, 4)) or G.fase == "limpio" and G.tFase > 1.2
        if jala and it.t > 0.25 then
            local dist = max(1, sqrt(d2))
            local v = 150
            it.x = it.x + dx / dist * v * dt
            it.y = it.y + dy / dist * v * dt
            it.vy = 0
        elseif it.clase == "poder" or it.clase == "letra" then
            -- las burbujas flotan despacio
            it.vy = min(it.vy + 200 * dt, 18)
            it.x = it.x + it.vx * dt; it.vx = it.vx * (1 - dt)
            it.y = it.y + it.vy * dt
            if it.y + it.h > PISO then it.y = PISO - it.h; it.vy = 0 end
            it.x = max(T, min(W - T - it.w, it.x))
        else
            moverCuerpo(it, dt, gravedad(), false)
            if it.suelo then it.vx = it.vx * 0.8 end
        end
        local limite = (it.clase == "moneda" or it.clase == "dulce") and 12 or 16
        if toca(it, j) and it.t > 0.2 then
            recoger(it)
            poolQuitar(items, i)
        elseif it.t > limite then
            poolQuitar(items, i)
        else
            i = i + 1
        end
    end
end

-- ------------------------------------------------------------------ balas de jefes y robots
local function actualizarBalas(dt)
    local i = 1
    while i <= balas.n do
        local b = balas[i]
        b.t = b.t + dt
        local quitar = false
        if b.rueda then
            local choco = moverCuerpo(b, dt, gravedad(), true)
            if choco then quitar = true end
        else
            b.vy = b.vy + b.grav * dt
            b.x = b.x + b.vx * dt
            b.y = b.y + b.vy * dt
            if b.y + b.h >= PISO and b.vy > 0 then quitar = true; explosion(b.x + 2, PISO - 1, 5, C.naranja, 30) end
            if b.x < T or b.x + b.w > W - T then quitar = true end
        end
        if b.t > 7 then quitar = true end
        if not quitar and toca(b, j) then herir(); quitar = true end
        if quitar then poolQuitar(balas, i) else i = i + 1 end
    end
end
local function bala(tipo, x, y, vx, vy, grav, rueda)
    local b = poolSacar(balas)
    if not b then return end
    local s = Arte.s[tipo]
    b.tipo, b.x, b.y, b.vx, b.vy, b.grav, b.rueda, b.t = tipo, x, y, vx, vy, grav or 0, rueda or false, 0
    b.w, b.h = s.w - 2, s.h - 2
    return b
end

-- ------------------------------------------------------------------ NUEVO: cohetes, chispas del dron y el dron
function NV.actualizarMisiles(dt)
    local i = 1
    while i <= misiles.n do
        local m = misiles[i]
        m.t = m.t + dt
        m.x = m.x + m.vx * dt
        m.y = m.y + m.vy * dt
        local quitar = m.x < T - 2 or m.x + m.w > W - T + 2 or m.y < OY or m.y > PISO or m.t > 3
        if m.tipo == "cohete" and floor(m.t * 30) % 2 == 0 then
            particula(m.x + ((m.vx > 0) and 0 or m.w), m.y + 2, -m.vx * 0.2, (rnd() - 0.5) * 20, 0.25, C.naranja, 0, 1)
        end
        if not quitar then
            for _, e in ipairs(enemigos) do
                if not e.muerto and e.entrando <= 0 and e.aparece <= 0 and toca(m, e) then
                    if m.tipo == "cohete" then
                        derrotar(e, 1); sonar(SFX.boom); explosion(m.x + 4, m.y + 2, 16, C.naranja, 80)
                    else
                        e.aturdido = max(e.aturdido, 3); e.rueda = 0; e.carga = 0
                        explosion(m.x + 1, m.y + 1, 5, C.cian, 40)
                    end
                    quitar = true
                    break
                end
            end
        end
        if not quitar and m.tipo == "cohete" and jefe and not jefe.muriendo and not jefe.entrando and not jefe.escondido and toca(m, jefe) then
            E.danarJefe(3); explosion(m.x + 4, m.y + 2, 16, C.naranja, 80)
            quitar = true
        end
        if not quitar and V3.doom and V3.golpe(m, (m.tipo == "cohete") and 3 or 1) then quitar = true end   -- (3.0)
        if quitar then poolQuitar(misiles, i) else i = i + 1 end
    end
end

function NV.actualizarDron(dt)
    local d = NV.dron
    if d.t <= 0 then return end
    d.t = d.t - dt
    local ox, oy = j.x + j.w / 2 - j.dir * 10 - 5, j.y - 16 + sin(tiempo * 4) * 2
    d.x = d.x + (ox - d.x) * min(1, dt * 4)
    d.y = d.y + (oy - d.y) * min(1, dt * 4)
    d.tDisp = d.tDisp - dt
    if d.tDisp <= 0 then
        d.tDisp = 0.9
        -- busca al enemigo mas cercano
        local mejor, md = nil, 80 * 80
        for _, e in ipairs(enemigos) do
            if not e.muerto and e.entrando <= 0 and e.aparece <= 0 and e.aturdido <= 0 then
                local dx, dy = e.x + 5 - (d.x + 5), e.y + 5 - (d.y + 3)
                local d2 = dx * dx + dy * dy
                if d2 < md then mejor, md = e, d2 end
            end
        end
        if mejor then
            local dx, dy = mejor.x + 5 - (d.x + 5), mejor.y + 5 - (d.y + 3)
            local dist = max(1, sqrt(dx * dx + dy * dy))
            NV.lanzarMisil("perdigon", d.x + 4, d.y + 3, dx / dist * 150, dy / dist * 150)
            sonar(SFX.bala)
        end
    end
end

-- ------------------------------------------------------------------ particulas
local function actualizarParticulas(dt)
    local i = 1
    while i <= parts.n do
        local p = parts[i]
        p.vida = p.vida - dt
        if p.vida <= 0 then poolQuitar(parts, i)
        else
            if p.haciaX then
                local k = min(1, dt * 10)
                p.x = p.x + (p.haciaX - p.x) * k
                p.y = p.y + (p.haciaY - p.y) * k
            else
                p.vy = p.vy + p.grav * dt
                p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt
            end
            i = i + 1
        end
    end
    i = 1
    while i <= flotantes.n do
        local f = flotantes[i]
        f.t = f.t - dt
        f.y = f.y - 14 * dt
        if f.t <= 0 then poolQuitar(flotantes, i) else i = i + 1 end
    end
end

-- =====================================================================
-- JEFES (uno al final de cada mundo)
-- =====================================================================
local JEFES = {
    {nombre = "BASURON",      hp = 12, minion = {"gelatina", "bicho"}},
    {nombre = "PULPOTE",      hp = 14, minion = {"bicho", "globo"}},
    {nombre = "FLOR TRAGONA", hp = 16, minion = {"bicho", "gelatina"}},
    {nombre = "CONGELOTE",    hp = 18, minion = {"globo", "gelatina"}},
    {nombre = "DRAGON MAGMA", hp = 20, minion = {"fantasmita", "bicho"}},
    {nombre = "OVNI SUPREMO", hp = 22, minion = {"robot", "fantasmita"}},
    {nombre = "REY TRUENO",   hp = 24, minion = {"nube", "abeja", "erizo"}},   -- NUEVO
}
local FLOR_X = {20, 84, 148}

function E.nuevoJefe(m)
    local tam = Arte.TAM_JEFE[m]
    local b = {tipo = m, w = tam[1], h = tam[2], t = 0, anim = 0, inv = 0, dir = -1, vx = 0, vy = 0,
        est = "inicio", timer = 3, timer2 = 0, tDisp = 2, tMin = 1.5, escondido = false, escalaY = 1, pos = 2}
    b.hpMax = max(6, floor(JEFES[m].hp * dif().jefeHp + 0.5))
    b.hp = b.hpMax
    b.x = W / 2 - b.w / 2
    b.y = OY - b.h
    -- (antes) local volador = (m == 2 or m == 5 or m == 6)
    local volador = (m == 2 or m == 5 or m == 6 or m == 7)
    G.jefeAntes = save.jefes[m] and true or false   -- NUEVO: para regalar el arma nueva la primera vez
    b.yEntrada = volador and 26 or (PISO - b.h)
    b.entrando = true
    if m == 3 then b.x = FLOR_X[2] + 15 - b.w / 2 end
    return b
end

local function cxJefe(b) return b.x + b.w / 2 end
local function hacia(v, obj, paso) if v < obj then return min(obj, v + paso) else return max(obj, v - paso) end end

local COMPORTA = {}
COMPORTA[1] = function(b, dt, f2)   -- BASURON: camina, salta y suelta latas
    if b.est == "salta" then
        b.vy = b.vy + 600 * dt
        b.y = b.y + b.vy * dt
        b.x = b.x + b.vx * dt * 1.4
        if b.y >= PISO - b.h then
            b.y = PISO - b.h; b.est = "camina"
            G.temblor = 0.3; sonar(SFX.boom)
            explosion(cxJefe(b), PISO - 1, 12, C.gris, 60)
            local haciaJ = (j.x > cxJefe(b)) and 1 or -1
            bala("lata", cxJefe(b) - 3, PISO - 8, haciaJ * 70, -60, 0, true)
            if f2 then bala("lata", cxJefe(b) - 3, PISO - 8, -haciaJ * 70, -60, 0, true) end
        end
    else
        b.est = "camina"
        b.vx = b.dir * (f2 and 44 or 28) * dif().vel
        b.x = b.x + b.vx * dt
        b.timer = b.timer - dt
        if b.timer <= 0 then
            b.timer = f2 and 2.5 or 3.6
            b.est = "salta"; b.vy = -230
            b.dir = (j.x > cxJefe(b)) and 1 or -1
            b.vx = b.dir * 40
        end
    end
    if b.x < T then b.x = T; b.dir = 1 end
    if b.x + b.w > W - T then b.x = W - T - b.w; b.dir = -1 end
end
COMPORTA[2] = function(b, dt, f2)   -- PULPOTE: flota, tira tinta y baja a pelear
    if b.est == "baja" then
        b.y = hacia(b.y, PISO - b.h, 80 * dt)
        b.x = hacia(b.x, j.x - b.w / 2, 22 * dt)
        if b.y >= PISO - b.h then
            b.timer2 = b.timer2 - dt
            if b.timer2 <= 0 then b.est = "sube" end
        end
    elseif b.est == "sube" then
        b.y = hacia(b.y, 26, 70 * dt)
        if b.y <= 26 then b.est = "arriba"; b.timer = f2 and 5 or 6.5 end
    else
        b.est = "arriba"
        local obj = W / 2 - b.w / 2 + sin(b.t * 0.8) * 62
        b.x = hacia(b.x, obj, 60 * dt)
        b.y = hacia(b.y, 26, 40 * dt)
        b.tDisp = b.tDisp - dt
        if b.tDisp <= 0 then
            b.tDisp = f2 and 1.2 or 1.8
            bala("tinta", cxJefe(b) - 2, b.y + b.h - 4, (j.x - cxJefe(b)) * 0.35, 20, 200)
            sonar(SFX.bala)
        end
        b.timer = b.timer - dt
        if b.timer <= 0 then b.est = "baja"; b.timer2 = 3.8 end
    end
    b.x = max(T, min(W - T - b.w, b.x))
end
COMPORTA[3] = function(b, dt, f2)   -- FLOR TRAGONA: escupe semillas y cambia de lugar bajo tierra
    if b.est == "hunde" then
        b.escalaY = max(0, b.escalaY - dt * 2)
        if b.escalaY <= 0.3 then b.escondido = true end
        if b.escalaY <= 0 then
            local nueva = b.pos
            while nueva == b.pos do nueva = rnd(1, 3) end
            b.pos = nueva
            b.x = FLOR_X[nueva] + 15 - b.w / 2
            b.est = "sale"
        end
    elseif b.est == "sale" then
        b.escalaY = min(1, b.escalaY + dt * 2)
        if b.escalaY > 0.3 then b.escondido = false end
        if b.escalaY >= 1 then b.est = "planta"; b.timer = f2 and 4.5 or 6 end
    else
        b.est = "planta"
        b.y = PISO - b.h
        b.tDisp = b.tDisp - dt
        if b.tDisp <= 0 then
            b.tDisp = f2 and 1.4 or 2
            local d = (j.x > cxJefe(b)) and 1 or -1
            for k = -1, 1 do bala("semilla", cxJefe(b) - 2, b.y + 6, d * 50 + k * 38, -200 - abs(k) * 20, 330) end
            sonar(SFX.bala)
        end
        b.timer = b.timer - dt
        if b.timer <= 0 then b.est = "hunde"; sonar(SFX.golpe) end
    end
end
COMPORTA[4] = function(b, dt, f2)   -- CONGELOTE: resbala y rueda bolas de nieve
    b.y = PISO - b.h
    local obj = ((j.x > cxJefe(b)) and 1 or -1) * (f2 and 26 or 18) * dif().vel
    b.vx = b.vx + (obj - b.vx) * min(1, dt * 1.2)
    b.x = b.x + b.vx * dt
    if b.x < T then b.x = T; b.vx = abs(b.vx) end
    if b.x + b.w > W - T then b.x = W - T - b.w; b.vx = -abs(b.vx) end
    b.timer = b.timer - dt
    if b.timer <= 0 then
        b.timer = f2 and 2.3 or 3.2
        local d = (j.x > cxJefe(b)) and 1 or -1
        bala("nieve", cxJefe(b) + d * (b.w / 2) - 4, PISO - 9, d * 72, 0, 0, true)
        if f2 then b.timer2 = 0.6 end
        sonar(SFX.bala)
    end
    if b.timer2 > 0 then
        b.timer2 = b.timer2 - dt
        if b.timer2 <= 0 then
            local d = (j.x > cxJefe(b)) and 1 or -1
            bala("nieve", cxJefe(b) + d * (b.w / 2) - 4, PISO - 9, d * 90, 0, 0, true)
        end
    end
end
COMPORTA[5] = function(b, dt, f2)   -- DRAGON MAGMA: vuela, suelta fuego y barre el piso
    if b.est == "picada" then
        local lado = (b.dir > 0) and T + 2 or (W - T - 2 - b.w)
        b.x = hacia(b.x, lado, 110 * dt)
        b.y = hacia(b.y, PISO - b.h, 100 * dt)
        if b.x == lado and b.y >= PISO - b.h then b.est = "barre" end
    elseif b.est == "barre" then
        b.x = b.x + b.dir * (f2 and 75 or 62) * dif().vel * dt
        if b.x < T or b.x + b.w > W - T then
            b.x = max(T, min(W - T - b.w, b.x))
            b.est = "sube"
        end
    elseif b.est == "sube" then
        b.y = hacia(b.y, 26, 70 * dt)
        if b.y <= 26 then b.est = "vuela"; b.timer = f2 and 6 or 8 end
    else
        b.est = "vuela"
        local obj = W / 2 - b.w / 2 + sin(b.t * 0.7) * 66
        b.x = hacia(b.x, obj, 70 * dt)
        b.y = hacia(b.y, 26 + sin(b.t * 1.4) * 8, 40 * dt)
        b.tDisp = b.tDisp - dt
        if b.tDisp <= 0 then
            b.tDisp = f2 and 1.1 or 1.6
            bala("fuego", cxJefe(b) - 2, b.y + b.h - 4, 0, 40, 160)
            sonar(SFX.bala)
        end
        b.timer = b.timer - dt
        if b.timer <= 0 then b.est = "picada"; b.dir = (b.x + b.w / 2 < W / 2) and 1 or -1 end
    end
    if b.est == "barre" then b.flip = b.dir < 0 else b.flip = (j.x < b.x) end
end
COMPORTA[6] = function(b, dt, f2)   -- OVNI SUPREMO: rayos desde arriba y baja a recoger
    if b.est == "baja" then
        b.y = hacia(b.y, PISO - b.h - 1, 75 * dt)
        b.x = hacia(b.x, j.x - b.w / 2, 20 * dt)
        if b.y >= PISO - b.h - 1 then
            b.timer2 = b.timer2 - dt
            if b.timer2 <= 0 then b.est = "sube" end
        end
    elseif b.est == "sube" then
        b.y = hacia(b.y, 24, 70 * dt)
        if b.y <= 24 then b.est = "flota"; b.timer = f2 and 5.5 or 7 end
    else
        b.est = "flota"
        b.x = hacia(b.x, j.x - b.w / 2, (f2 and 50 or 35) * dt)
        b.y = hacia(b.y, 24, 40 * dt)
        b.tDisp = b.tDisp - dt
        if b.tDisp <= 0 then
            b.tDisp = f2 and 1.0 or 1.5
            bala("laser", cxJefe(b) - 1, b.y + b.h, 0, 140, 0)
            if f2 then
                bala("laser", cxJefe(b) - 12, b.y + b.h - 2, -25, 130, 0)
                bala("laser", cxJefe(b) + 10, b.y + b.h - 2, 25, 130, 0)
            end
            sonar(SFX.bala)
        end
        b.timer = b.timer - dt
        if b.timer <= 0 then b.est = "baja"; b.timer2 = 3.6 end
    end
    b.x = max(T, min(W - T - b.w, b.x))
end

COMPORTA[7] = function(b, dt, f2)   -- NUEVO: REY TRUENO: lluvia, rayos donde estas y baja a aplastar
    if b.est == "baja" then
        b.y = hacia(b.y, PISO - b.h, 85 * dt)
        b.x = hacia(b.x, j.x + j.w / 2 - b.w / 2, (f2 and 34 or 24) * dt)
        if b.y >= PISO - b.h then
            if not b.piso then b.piso = true; G.temblor = 0.3; sonar(SFX.boom); explosion(cxJefe(b), PISO - 1, 14, C.blanco, 70) end
            b.timer2 = b.timer2 - dt
            if b.timer2 <= 0 then b.est = "sube" end
        end
    elseif b.est == "sube" then
        b.piso = false
        b.y = hacia(b.y, 24, 70 * dt)
        if b.y <= 24 then b.est = "arriba"; b.timer = f2 and 5 or 6.5 end
    else
        b.est = "arriba"
        local obj = W / 2 - b.w / 2 + sin(b.t * 0.9) * 62
        b.x = hacia(b.x, obj, 60 * dt)
        b.y = hacia(b.y, 24 + sin(b.t * 2) * 3, 40 * dt)
        b.tDisp = b.tDisp - dt
        if b.tDisp <= 0 then
            b.tDisp = f2 and 0.9 or 1.3
            bala("gota", b.x + 6 + rnd() * (b.w - 12), b.y + b.h - 4, 0, 30, 220)
            sonar(SFX.bala)
            b.cuenta = (b.cuenta or 0) + 1
            if b.cuenta >= (f2 and 2 or 3) then b.cuenta = 0; b.aviso = 0.7 end
        end
        if b.aviso and b.aviso > 0 then   -- brilla y luego suelta el rayo
            b.aviso = b.aviso - dt
            if b.aviso <= 0 then
                bala("rayo", cxJefe(b) - 2, b.y + b.h - 2, 0, 190, 0)
                if f2 then
                    bala("rayo", cxJefe(b) - 14, b.y + b.h - 4, -40, 180, 0)
                    bala("rayo", cxJefe(b) + 10, b.y + b.h - 4, 40, 180, 0)
                end
                sonar(SFX.boom); G.flash = 0.08
            end
        end
        b.timer = b.timer - dt
        if b.timer <= 0 then b.est = "baja"; b.timer2 = 3.6; b.aviso = 0 end
    end
    b.x = max(T, min(W - T - b.w, b.x))
end

local function enemigosVivos()
    local n = 0
    for _, e in ipairs(enemigos) do if not e.muerto then n = n + 1 end end
    return n
end

function E.danarJefe(n)
    local b = jefe
    if not b or b.muriendo then return end
    b.hp = b.hp - n
    b.inv = 0.45
    G.temblor = 0.2
    sonar(SFX.jefeGolpe)
    explosion(cxJefe(b), b.y + b.h / 2, 16, C.amarillo, 90)
    flotar(numTxt("dj" .. n, n, "-"), cxJefe(b) - 4, b.y - 6, C.rojo)
    puntos(100 * n, nil)
    if b.hp <= 0 then
        b.hp = 0
        b.muriendo = 2.2
        puntos(5000, cxJefe(b) - 10, b.y)
        for _, e in ipairs(enemigos) do if not e.muerto and e.entrando <= 0 then derrotar(e, 1) end end
        poolVaciar(balas)
        save.jefes[N.mundo] = true
        for k = 1, 10 do soltarItem("moneda", 1, cxJefe(b) - 3, b.y + b.h / 2, (rnd() - 0.5) * 160, -120 - rnd() * 80) end
    end
end

function E.actualizarJefe(dt)
    local b = jefe
    b.t = b.t + dt; b.anim = b.anim + dt
    b.inv = max(0, b.inv - dt)
    if b.entrando then
        b.y = b.y + 70 * dt
        if b.y >= b.yEntrada then b.y = b.yEntrada; b.entrando = false; G.temblor = 0.3; sonar(SFX.boom) end
        return
    end
    if b.muriendo then
        b.muriendo = b.muriendo - dt
        if rnd() < 0.4 then explosion(b.x + rnd() * b.w, b.y + rnd() * b.h, 6, (rnd() < 0.5) and C.naranja or C.amarillo, 80) end
        if floor(b.muriendo * 10) % 4 == 0 then G.temblor = 0.1 end
        if b.muriendo <= 0 then
            explosion(cxJefe(b), b.y + b.h / 2, 50, C.blanco, 140)
            sonar(SFX.boom)
            jefe = nil
        end
        return
    end
    local f2 = b.hp <= b.hpMax / 2
    -- NUEVO: el CONGELADOR tambien deja quieto al jefe un ratito
    if b.congelado and b.congelado > 0 then
        b.congelado = b.congelado - dt
        if not b.escondido and toca(b, j) then herir() end
        return
    end
    -- (antes) COMPORTA[b.tipo](b, dt, f2)
    COMPORTA[b.tipo](b, (j.reloj > 0) and dt * 0.6 or dt, f2)   -- (2.0) con el RELOJ el jefe tambien va lento
    -- ayudantes: siempre hay algo que aspirar para tener "balas"
    b.tMin = b.tMin - dt
    local vivos = enemigosVivos()
    if vivos == 0 and j.nt == 0 and bolas.n == 0 then b.tMin = min(b.tMin, 0.6) end
    if b.tMin <= 0 then
        b.tMin = f2 and 3.2 or 4.2
        if vivos < 3 then
            local lista = JEFES[b.tipo].minion
            local x, y = lugarAparicion(rnd(1, 12))
            nuevoEnemigo(lista[rnd(1, #lista)], x, y)
        end
    end
    if not b.escondido and toca(b, j) then herir() end
end

-- =====================================================================
-- FLUJO DE LA ETAPA
-- =====================================================================
local function limpiarEtapa()
    for k = #enemigos, 1, -1 do enemigos[k] = nil end
    poolVaciar(parts); poolVaciar(flotantes); poolVaciar(items); poolVaciar(balas); poolVaciar(bolas)
    poolVaciar(misiles)   -- NUEVO
    jefe = nil
end

local function reiniciarJugador()
    j.cor = maxCorazones()
    j.nt = 0
    j.enCamino = 0
    j.turbo, j.iman, j.bajar, j.anim, j.buffer, j.coyote = 0, 0, 0, 0, 0, 0
    j.tanqueGrande = false
    j.triple, j.veloz, j.estrella = 0, 0, 0   -- NUEVO
    j.reloj, j.alaT, j.dobleUsado = 0, 0, false   -- (2.0)
    j.mega, j.doble = 0, 0   -- (3.0)
    NV.dron.t = 0
    j.escudo = false
    j.aspirando = false
    j.saltoAnt = true       -- hay que soltar A antes del primer salto
    j.bloqueoAsp = true     -- y soltar B antes de aspirar
    j.suelo = true
    reaparecer()
    j.inv = 0
end

local function enemigosEtapa(m, e)
    local n = 3 + floor(e / 2) + floor((m - 1) / 2)
    if save.dif == 1 then n = n - 1 elseif save.dif == 3 then n = n + 1 end
    return max(2, min(8, n))
end

local function nombreEtapa(m, e)
    return numTxt("nom" .. m .. "-" .. e, m .. "-" .. e .. "  " .. MUNDOS[m].nombre)
end

function E.iniciar(m, e, sinFin)
    G.estado = "juego"
    G.sinFin = sinFin or false
    N.mundo, N.etapa = m, e
    local pat, esp, ip
    if G.sinFin then
        ip = rnd(1, #PATRONES); pat = PATRONES[ip]; esp = rnd() < 0.5
    else
        pat, esp, ip = patronDe(m, e)
    end
    N.patron, N.espejo = ip, esp
    construirNivel(pat, esp)
    Arte.pintarNivel(N.canvas, m, N.grid)
    limpiarEtapa()
    reiniciarJugador()
    if save.escudos > 0 and not G.sinFin then save.escudos = save.escudos - 1; j.escudo = true end
    G.puntos, G.monedasEtapa, G.vencidos, G.capturas, G.mejorCombo, G.poderes = 0, 0, 0, 0, 0, 0
    G.sinDanio = true
    G.tEtapa = 0
    G.etiquetaHud = m .. "-" .. e
    G.fase, G.tFase = "intro", 0
    G.tPoder = 14
    G.aviso = nil
    if G.sinFin then
        G.ola = G.ola or 1
        E.olaEnemigos()
        G.titulo = numTxt("ola", G.ola, "OLA ")
        tocarMusica(MUNDOS[m].musica)
    elseif e == ETAPAS then
        jefe = E.nuevoJefe(m)
        G.nInicial = 0
        G.titulo = "JEFE: " .. JEFES[m].nombre
        tocarMusica("jefe")
    else
        local n = enemigosEtapa(m, e)
        local tipos = MUNDOS[m].tipos
        for k = 1, n do
            local x, y = lugarAparicion(k)
            -- (antes) nuevoEnemigo(tipos[(k + e) % #tipos + 1], x, y)
            local tipo = tipos[(k + e) % #tipos + 1]
            -- NUEVO: desde la etapa 4 de los mundos viejos el ultimo es un enemigo nuevo
            if k == n and e >= 4 and MUNDOS[m].nuevo then tipo = MUNDOS[m].nuevo end
            nuevoEnemigo(tipo, x, y)
        end
        G.nInicial = n
        G.titulo = nombreEtapa(m, e)
        tocarMusica(MUNDOS[m].musica)
    end
end

function E.olaEnemigos()
    local m = N.mundo
    local n = min(9, 3 + floor(G.ola / 2))
    local tipos = MUNDOS[m].tipos
    for k = 1, n do
        local x, y = lugarAparicion(k + G.ola)
        nuevoEnemigo(tipos[rnd(1, #tipos)], x, y)
    end
    G.nInicial = n
end

function E.empezarSinFin()
    G.ola = 1
    G.vidasSF = 3
    G.puntosSF = 0
    E.iniciar(1, 1, true)
end

local function siguienteOla()
    G.puntosSF = G.puntosSF + G.puntos
    G.ola = G.ola + 1
    local m = floor((G.ola - 1) / 4) % #MUNDOS + 1
    if (G.ola - 1) % 4 == 0 then
        -- otro mundo y otra pantalla
        local cor, nt, tq, esc = j.cor, j.nt, j.tq, j.escudo
        E.iniciar(m, 1, true)
        j.cor, j.escudo = cor, esc
        G.fase = "intro"
    else
        G.fase, G.tFase = "intro", 0.6
        G.titulo = numTxt("ola", G.ola, "OLA ")
        E.olaEnemigos()
        G.puntos = 0
    end
    if G.ola % 3 == 0 then soltarItem("poder", rnd(1, #PODERES), rnd(30, 160), OY + 4, 0, 10) end
end

function E.terminarSinFin()
    G.puntosSF = (G.puntosSF or 0) + G.puntos
    local r = {sinFin = true, puntos = G.puntosSF, ola = G.ola, monedas = G.monedasEtapa}
    r.record = G.puntosSF > save.recordSinFin
    save.recordSinFin = max(save.recordSinFin, G.puntosSF)
    save.olaSinFin = max(save.olaSinFin, G.ola)
    save.puntos = save.puntos + G.puntosSF
    guardar()
    G.res = r
    G.estado = "resultado"; G.menu = 1; G.tFin = 0; G.aviso = nil
    aireSonando(false)
    tocarMusica("titulo")
end

function E.terminar()
    local m, e = N.mundo, N.etapa
    local idx = etapaIdx(m, e)
    local par = (e == ETAPAS) and 110 or (22 + 7 * G.nInicial)
    local est = 1 + (G.sinDanio and 1 or 0) + ((G.tEtapa <= par) and 1 or 0)
    local r = {mundo = m, etapa = e, estrellas = est, puntos = G.puntos, tiempo = G.tEtapa, par = par,
        sinDanio = G.sinDanio, combo = G.mejorCombo, antes = save.estrellas[idx]}
    local bono = 5 + 5 * est + ((e == ETAPAS) and 40 or 0)
    save.monedas = save.monedas + bono
    r.monedas = G.monedasEtapa + bono
    r.nueva = est > (save.estrellas[idx] or 0)
    save.estrellas[idx] = max(save.estrellas[idx] or 0, est)
    save.puntos = save.puntos + G.puntos
    if e == ETAPAS then
        save.jefes[m] = true
        r.jefe = true
        if m == 2 and not save.sinFin then save.sinFin = true; r.desbloqueo = true end
        -- NUEVO: la primera vez que vences a un jefe se abre un arma nueva y te regalan una
        if not G.jefeAntes then
            for _, a in ipairs(ARMAS) do
                if a.jefe == m then save[a.save] = min(9, (save[a.save] or 0) + 1); r.armaNueva = a.nombre end
            end
        end
        if m == #MUNDOS then r.fin = true end
        if m < #MUNDOS then save.mundo = m + 1 end
    end
    guardar()
    G.res = r
    G.estado = "resultado"; G.menu = 1; G.tFin = 0; G.aviso = nil
    aireSonando(false)
    tocarMusica("titulo")
end

-- ------------------------------------------------------------------ (2.0) GELATINA DORADA y RACHA de capturas
function NV.premioDorado(x, y)
    for k = 1, 10 do soltarItem("moneda", 1, x - 3, y - 3, (rnd() - 0.5) * 150, -120 - rnd() * 90) end
    explosion(x, y, 24, C.amarillo, 90)
    avisar("GELATINA DORADA! +MONEDAS", C.amarillo, 2)
    sonar(SFX.dorada)
end

-- se va sola si tardas mucho (pero no mientras la estas aspirando); brilla con chispas
function NV.doradaSeVa(e)
    if rnd() < 0.2 then particula(e.x + rnd(0, 10), e.y + rnd(0, 10), 0, -12, 0.5, C.amarillo, 0, 1) end
    if e.vida > 14 and e.succ < 0.3 then
        e.muerto = true
        explosion(e.x + 5, e.y + 5, 16, C.amarillo, 50)
        flotar("ADIOS!", e.x - 4, e.y - 6, C.amarillo)
        return true
    end
    return false
end

function NV.sumarRacha(e)
    G.racha = (G.racha or 0) + 1
    if G.racha % 5 == 0 then   -- cada 5 capturas sin que te peguen: burbuja de premio
        avisar(numTxt("rachaAv", G.racha, "RACHA DE ") .. "! PREMIO", C.verde, 1.6)
        soltarItem("poder", rnd(1, #PODERES), max(T, min(W - T - 11, j.x - 1)), max(OY + 2, j.y - 24), 0, -30)
        sonar(SFX.letra)
    end
end

function NV.v2Actualizar(dt)
    if G.fase ~= "jugando" then return end
    -- la gelatina dorada aparece a veces, a media etapa
    if (G.tDorada or 0) > 0 then
        G.tDorada = G.tDorada - dt
        if G.tDorada <= 0 and #enemigos > 0 then
            local x, y = lugarAparicion(rnd(1, 12))
            nuevoEnemigo("dorada", x, y)
            avisar("UNA GELATINA DORADA! ATRAPALA", C.amarillo, 2)
            sonar(SFX.dorada)
        end
    end
    -- si ya solo queda ella, se va pronto (asi la etapa no se queda esperando)
    local dorada, otros = nil, false
    for k = 1, #enemigos do
        local e = enemigos[k]
        if not e.muerto then
            if e.tipo == "dorada" then dorada = e else otros = true end
        end
    end
    if dorada and not otros and dorada.vida < 11 then dorada.vida = 11 end
end

NV.iniciarBase = E.iniciar
function E.iniciar(m, e, sinFin)
    G.tDorada = 0
    NV.iniciarBase(m, e, sinFin)
    if not G.sinFin and e >= 2 and e < ETAPAS and rnd() < 0.35 then G.tDorada = 4 + rnd() * 8 end
    if not G.sinFin or G.ola == 1 then G.racha = 0 end
end
NV.olaBase = E.olaEnemigos
function E.olaEnemigos()
    NV.olaBase()
    if G.ola % 3 == 2 then G.tDorada = 3 + rnd() * 5 end
end

local function chorroParticulas()
    local nx, ny = boquilla()
    local L = largoHaz()
    for k = 1, 2 do
        local d = 6 + rnd() * L
        local hh = 5 + d * 0.32
        local p = particula(nx + j.dir * d, ny + (rnd() * 2 - 1) * hh, 0, 0, 0.25, (j.turbo > 0) and C.amarillo or C.cian, 0, 1)
        if p then p.haciaX, p.haciaY = nx, ny end
    end
end

function E.actualizar(dt)
    G.tFase = G.tFase + dt
    if G.fase == "intro" then
        actualizarParticulas(dt)
        if jefe and jefe.entrando then E.actualizarJefe(dt) end
        if G.tFase > 1.7 then G.fase = "jugando"; G.tFase = 0 end
        return
    end
    if G.fase == "jugando" then G.tEtapa = G.tEtapa + dt end
    actualizarJugador(dt)
    if G.estado ~= "juego" then return end
    for k = 1, #enemigos do
        local e = enemigos[k]
        if not e.muerto then actualizarEnemigo(e, dt) end
        if G.estado ~= "juego" then return end
    end
    -- quitar los que ya no estan (sin crear tablas nuevas)
    local n = 0
    for k = 1, #enemigos do
        local e = enemigos[k]
        if not e.muerto then n = n + 1; enemigos[n] = e end
    end
    for k = #enemigos, n + 1, -1 do enemigos[k] = nil end
    if jefe then E.actualizarJefe(dt) end
    actualizarBolas(dt)
    actualizarItems(dt)
    actualizarBalas(dt)
    if G.estado ~= "juego" then return end
    NV.actualizarMisiles(dt)   -- NUEVO
    NV.actualizarDron(dt)
    NV.v2Actualizar(dt)        -- (2.0) gelatina dorada
    actualizarParticulas(dt)
    if j.aspirando then chorroParticulas() end
    if G.fase == "jugando" then
        G.tPoder = G.tPoder - dt
        if G.tPoder <= 0 then
            G.tPoder = 24
            soltarItem("poder", rnd(1, #PODERES), rnd(30, 160), OY + 4, 0, 10)
        end
        -- (antes) if #enemigos == 0 and j.nt == 0 and bolas.n == 0 and jefe == nil then
        if #enemigos == 0 and j.nt == 0 and bolas.n == 0 and jefe == nil and not V3.doom and not V3.pend then   -- (3.0) no se acaba en pleno DOOMSDAY
            G.fase, G.tFase = "limpio", 0
            sonar(SFX.limpio)
            if not G.sinFin then explosion(W / 2, 90, 30, C.amarillo, 100) end
        end
    elseif G.fase == "limpio" then
        if G.sinFin then
            if G.tFase > 1.4 then siguienteOla() end
        elseif G.tFase > 2.6 then
            E.terminar()
        end
    end
end

-- =====================================================================
-- DIBUJO
-- =====================================================================
local Dib = {}
local LETRAS_TXT = {}
for k = 1, #PALABRA do LETRAS_TXT[2 * k - 1] = C.oscuro; LETRAS_TXT[2 * k] = PALABRA[k] end

local function panel(x, y, w, h, borde, a)
    lg.setColor(C.panel[1], C.panel[2], C.panel[3], a or 0.94)
    lg.rectangle("fill", x, y, w, h)
    color(borde or C.gris)
    lg.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1)
end

local COLOR_BOTON = {A = C.verde, B = C.rojo, X = C.azul, Y = C.amarillo}
-- dibuja "[A] JUGAR" como en los otros juegos; regresa el ancho
local function botonTxt(b, txt, x, y)
    local cb = COLOR_BOTON[b] or C.oscuro
    local wb = textoAncho(b) + 4
    color(cb); lg.rectangle("fill", x, y - 1, wb, 7)
    texto(b, x + 2, y, 1, (b == "Y") and C.negro or C.blanco)
    texto(txt, x + wb + 3, y, 1, C.blanco)
    return wb + 3 + textoAncho(txt)
end
-- (2.0) listas de botones hechas una sola vez (antes se creaba una tabla nueva en cada cuadro)
Dib.PIE_ELEGIR = {"A", "ELEGIR"}
Dib.PIE_AJUSTES = {"A", "CAMBIAR", "B", "VOLVER"}
Dib.PIE_LISTO = {"A", "LISTO"}
Dib.PIE_MAPA = {"A", "JUGAR", "X", "TALLER", "B", "MENU"}
Dib.PIE_COMPRAR = {"A", "COMPRAR", "B", "SALIR", "L1/R1", "PESTANA"}
Dib.PIE_PONER = {"A", "PONER", "B", "SALIR", "L1/R1", "PESTANA"}
Dib.PIE_PAUSA = {"A", "ELEGIR", "START", "SEGUIR"}
Dib.PIE_CONTINUAR = {"A", "CONTINUAR"}
Dib.OPS_GAMEOVER = {"REINTENTAR", "MAPA"}
Dib.AVISO_Y = {juego = 30, taller = 125, ajustes = 152}
Dib.OPS_SINFIN = {"OTRA VEZ", "MENU"}
Dib.OPS_FINAL = {"SIGUIENTE", "OTRA VEZ", "MAPA"}
Dib.OPS_NORMAL = {"SIGUIENTE", "OTRA VEZ", "TALLER", "MAPA"}
Dib.vals = {}
Dib.env = {desc = nil, lineas = nil}
local function pieBotones(lista, y)
    -- lista = {"A", "JUGAR", "B", "SALIR"...}: se centra todo
    local total = 0
    for k = 1, #lista, 2 do total = total + textoAncho(lista[k]) + 7 + textoAncho(lista[k + 1]) + ((k > 1) and 8 or 0) end
    local x = floor((W - total) / 2)
    for k = 1, #lista, 2 do
        if k > 1 then x = x + 8 end
        x = x + botonTxt(lista[k], lista[k + 1], x, y)
    end
end

-- ------------------------------------------------------------------ escena de juego
function Dib.jugador()
    if j.inv > 0 and floor(j.inv * 15) % 2 == 0 and G.fase == "jugando" then return end
    local fr = "idle"
    if j.aspirando then fr = "aspira"
    elseif not j.suelo then fr = "salto"
    elseif abs(j.vx) > 8 then fr = (floor(j.anim * 8) % 2 == 0) and "paso1" or "paso2" end
    local s = Arte.robot[save.pintura][fr]
    local bx, by = 0, 0
    if j.aspirando then bx = (floor(tiempo * 30) % 2 == 0) and 1 or 0 end
    -- (antes) sprPie(s, j.x + j.w / 2 + bx, j.y + j.h + by, j.dir < 0)
    if (j.estrella or 0) > 0 then   -- NUEVO: con ESTRELLA brilla de colores
        local c = ARCOIRIS[floor(tiempo * 12) % 6 + 1]
        sprPie(s, j.x + j.w / 2 + bx, j.y + j.h + by, j.dir < 0, 0.5 + c[1] * 0.5, 0.5 + c[2] * 0.5, 0.5 + c[3] * 0.5)
    else
        sprPie(s, j.x + j.w / 2 + bx, j.y + j.h + by, j.dir < 0)
    end
    Arte.ponerGorro(floor(j.x + j.w / 2 + bx - s.w / 2), floor(j.y + j.h + by - s.h + 1), j.dir < 0)   -- (2.0) GORRO
    if j.alaT > 0 then   -- (2.0) ALAS: aletean en el doble salto
        local up = (floor(j.alaT * 20) % 2 == 0) and 0 or 2
        for lado = -1, 1, 2 do   -- un ala a cada lado
            local ax = (lado < 0) and (j.x - 7) or (j.x + j.w + 1)
            pixel(ax, j.y + 1 + up, 6, 2, 1, 1, 1, 0.95)
            pixel(ax + ((lado < 0) and 2 or 0), j.y + 3 + up, 4, 2, 0.75, 0.9, 1, 0.95)
        end
    end
    if (j.veloz or 0) > 0 and abs(j.vx) > 20 and floor(tiempo * 20) % 2 == 0 then   -- NUEVO: rayitas de velocidad
        pixel(j.x + ((j.dir > 0) and -6 or (j.w + 2)), j.y + 3, 4, 1, 1, 0.9, 0.3, 0.8)
        pixel(j.x + ((j.dir > 0) and -8 or (j.w + 4)), j.y + 7, 5, 1, 1, 0.9, 0.3, 0.8)
    end
    if j.escudo then
        local a = 0.6 + sin(tiempo * 8) * 0.25
        sprCentro(Arte.s.burbuja, j.x + j.w / 2, j.y + j.h / 2 - 1, 0.6, 1, 1, a, 1.45)
    end
    -- el tanque se ve lleno en la espalda
    if j.nt > 0 then
        local tx = (j.dir > 0) and (j.x - 3) or (j.x + j.w + 1)
        for k = 1, j.nt do pixel(tx, j.y + j.h - 2 - k * 2, 2, 1, 0.5, 1, 1, 1) end
    end
end

function Dib.enemigos()
    for _, e in ipairs(enemigos) do
        if not e.muerto then
            local d = Arte.ene[e.tipo]
            local fr = (e.tipo == "gelatina") and ((e.suelo and e.vx == 0) and 1 or 2) or (floor(e.t * 4) % 2 + 1)
            -- NUEVO: cuadros del ERIZO (bola) y del SAPO (saltando)
            if e.tipo == "erizo" then fr = (e.rueda > 0) and 2 or 1
            elseif e.tipo == "rana" then fr = e.suelo and 1 or 2 end
            local s = d[fr]
            local cx, pie = e.x + e.w / 2, e.y + e.h
            if e.entrando > 0 then
                sprCentro(s, cx, e.y + e.h / 2, 0.7, 1, 1, 1, max(0.25, e.entrando / 0.14))
            elseif e.aparece > 0 then
                if floor(e.aparece * 20) % 2 == 0 then sprPie(s, cx, pie, e.dir < 0, 1, 1, 1, 0.6) end
            else
                local r, g, b = 1, 1, 1
                if e.enojado then g, b = 0.5, 0.5 end
                if e.congelado > 0 then r, g, b = 0.55, 0.85, 1 end   -- NUEVO: congelado
                if j.reloj > 0 then r, g = r * 0.8, g * 0.75 end   -- (2.0) RELOJ: se ven moraditos
                if e.tipo == "dorada" then local br = 0.9 + sin(tiempo * 10) * 0.1; r, g, b = 1, br, br end   -- (2.0) brilla
                local sx = 0
                if e.succ > 0.05 then
                    sx = (floor(tiempo * 40) % 2 == 0) and floor(e.succ * 2) or -floor(e.succ * 2)
                    r, g, b = r * (1 - e.succ * 0.3), g, b
                end
                -- NUEVO: la ABEJA tiembla antes de lanzarse
                if e.tipo == "abeja" and e.carga <= 0 and e.tCarga < 0.5 and e.aturdido <= 0 then sx = (floor(tiempo * 30) % 2 == 0) and 1 or -1 end
                -- (antes) sprPie(s, cx + sx, pie, e.dir < 0, r, g, b, 1)
                if e.tipo == "erizo" and e.rueda > 0 then
                    sprCentro(s, cx, e.y + e.h / 2, r, g, b, 1, 1, e.t * 14 * e.dir)
                else
                    sprPie(s, cx + sx, pie, e.dir < 0, r, g, b, 1)
                end
                if e.aturdido > 0 or e.succ > 0.25 then
                    for k = 0, 1 do
                        local a = tiempo * 6 + k * pi
                        sprCentro(Arte.s.chispa, cx + cos(a) * 6, e.y - 3 + sin(a) * 2, 1, 0.95, 0.3, 1)
                    end
                end
            end
        end
    end
end

function Dib.jefe()
    local b = jefe
    if not b then return end
    if b.inv > 0 and floor(b.inv * 20) % 2 == 0 then return end
    if b.muriendo and floor(b.muriendo * 12) % 2 == 0 then return end
    local fr = floor(b.anim * 3) % 2 + 1
    if b.tipo == 1 and b.est == "salta" then fr = 2 end
    if b.tipo == 3 and b.tDisp < 0.4 then fr = 1 elseif b.tipo == 3 then fr = 2 end
    local s = Arte.jefe[b.tipo][fr]
    local flip = false
    if b.tipo == 5 then flip = b.flip
    elseif b.tipo ~= 6 then flip = (j.x + j.w / 2 < b.x + b.w / 2) end
    local x = floor(b.x + b.w / 2 - s.w / 2)
    local y = floor(b.y + b.h - s.h + 1)
    local esc = b.escalaY or 1
    local r, g, bb = 1, 1, 1
    if b.hp <= b.hpMax / 2 and floor(tiempo * 4) % 2 == 0 then g, bb = 0.75, 0.75 end
    if b.congelado and b.congelado > 0 then r, g, bb = 0.55, 0.85, 1 end   -- NUEVO
    if b.aviso and b.aviso > 0 and floor(tiempo * 16) % 2 == 0 then r, g, bb = 1, 1, 0.4 end   -- NUEVO: el rayo va a caer
    lote:setColor(r, g, bb, 1)
    local yy = y + floor(s.h * (1 - esc))
    if flip then lote:add(s.q, x + s.w, yy, 0, -1, esc) else lote:add(s.q, x, yy, 0, 1, esc) end
    -- rayo del ovni cuando baja
    if b.tipo == 6 and b.est == "baja" and b.y >= PISO - b.h - 2 then
        pixel(b.x + b.w / 2 - 3, b.y + b.h, 6, PISO - b.y - b.h, 0.5, 1, 0.6, 0.35)
    end
end

function Dib.cosas()
    -- objetos
    for i = 1, items.n do
        local it = items[i]
        local limite = (it.clase == "moneda" or it.clase == "dulce") and 12 or 16
        if not (it.t > limite - 2 and floor(it.t * 10) % 2 == 0) then
            if it.clase == "dulce" then spr(Arte.dulce[it.id], it.x - 1, it.y - 1)
            elseif it.clase == "moneda" then spr((floor(it.t * 6) % 2 == 0) and Arte.s.moneda or Arte.s.moneda2, it.x - 1, it.y - 1)
            -- (antes) elseif it.clase == "cofre" then spr(Arte.s.cofre, it.x, it.y + 2)   -- (3.0) COFRE SORPRESA
            elseif it.clase == "cofre" then G.V4.sprCofre(it, spr, pixel)   -- (4.0) cofres nuevos (horneados en el ATLAS)
            else
                local dy = floor(sin(it.t * 4) * 1.5)
                spr(Arte.s.burbuja, it.x - 1, it.y - 1 + dy)
                if it.clase == "poder" then
                    local s = Arte.s[PODERES[it.id]]
                    spr(s, it.x + 5 - s.w / 2 + 0.5, it.y + 5 - s.h / 2 + 0.5 + dy)
                end
            end
        end
    end
    for i = 1, balas.n do
        local b = balas[i]
        local s = Arte.s[b.tipo]
        sprCentro(s, b.x + b.w / 2, b.y + b.h / 2, 1, 1, 1, 1, 1, b.rueda and (b.t * 8 * ((b.vx > 0) and 1 or -1)) or 0)
    end
    for i = 1, bolas.n do
        local b = bolas[i]
        sprCentro(Arte.bola[b.n], b.x + b.w / 2, b.y + b.h / 2, 1, 1, 1, 1, 1, b.rot)
    end
    -- NUEVO: cohetes, chispas y el dron amigo
    for i = 1, misiles.n do
        local m = misiles[i]
        if m.tipo == "cohete" then spr(Arte.s.cohete, m.x - 1, m.y - 3, m.vx < 0)
        else sprCentro(Arte.s.perdigon, m.x + 1, m.y + 1) end
    end
    local d = NV.dron
    if d.t > 0 and not (d.t < 3 and floor(tiempo * 8) % 2 == 0) then
        spr(Arte.s.dronV, d.x, d.y)
        pixel(d.x + 1 + floor(tiempo * 40) % 9, d.y + 1, 2, 1, 1, 1, 1, 0.9)
    end
end

function Dib.particulas()
    local q = Arte.s.px.q
    for i = 1, parts.n do
        local p = parts[i]
        lote:setColor(p.r, p.g, p.b, min(1, p.vida / p.vmax * 1.5))
        lote:add(q, floor(p.x), floor(p.y), 0, p.tam, p.tam)
    end
end

function Dib.hudIconos()
    local mc = maxCorazones()
    for k = 1, mc do spr((k <= j.cor) and Arte.s.corazonP or Arte.s.corazonPV, 22 + (k - 1) * 7, 1) end
    local cap = capacidad()
    for k = 1, cap do spr((k <= j.nt) and Arte.s.pip or Arte.s.pipV, 3 + (k - 1) * 3, 9) end
    spr(Arte.s.moneda, 150, 1)
    if j.turbo > 0 then spr(Arte.s.turbo, 166, 8, false, 1, 1, 1, (j.turbo < 3 and floor(tiempo * 8) % 2 == 0) and 0.3 or 1) end
    if j.iman > 0 then spr(Arte.s.iman, 178, 8, false, 1, 1, 1, (j.iman < 3 and floor(tiempo * 8) % 2 == 0) and 0.3 or 1) end
    if j.tanqueGrande then spr(Arte.s.tanque, 190, 8) end
    -- NUEVO: poderes nuevos activos
    if (j.triple or 0) > 0 then spr(Arte.s.triple, 142, 8, false, 1, 1, 1, (j.triple < 3 and floor(tiempo * 8) % 2 == 0) and 0.3 or 1) end
    if (j.veloz or 0) > 0 then spr(Arte.s.veloz, 154, 8, false, 1, 1, 1, (j.veloz < 3 and floor(tiempo * 8) % 2 == 0) and 0.3 or 1) end
    if j.reloj > 0 then   -- (2.0) RELOJ: icono y un marco morado
        spr(Arte.s.reloj, 189, 18, false, 1, 1, 1, (j.reloj < 3 and floor(tiempo * 8) % 2 == 0) and 0.3 or 1)
        local a = 0.35 + sin(tiempo * 6) * 0.15
        pixel(T, OY, W - 2 * T, 1, 0.7, 0.45, 1, a); pixel(T, PISO - 1, W - 2 * T, 1, 0.7, 0.45, 1, a)
        pixel(T, OY, 1, PISO - OY, 0.7, 0.45, 1, a); pixel(W - T - 1, OY, 1, PISO - OY, 0.7, 0.45, 1, a)
    end
    if (j.mega or 0) > 0 then spr(Arte.s.mega, 177, 18, false, 1, 1, 1, (j.mega < 3 and floor(tiempo * 8) % 2 == 0) and 0.3 or 1) end     -- (3.0)
    if (j.doble or 0) > 0 then spr(Arte.s.doble, 165, 18, false, 1, 1, 1, (j.doble < 3 and floor(tiempo * 8) % 2 == 0) and 0.3 or 1) end   -- (3.0)
    if jefe and not jefe.entrando then
        local w = 100
        pixel(50, 18, w, 4, 0.1, 0.05, 0.1, 0.9)
        pixel(51, 19, floor((w - 2) * jefe.hp / jefe.hpMax), 2, 1, 0.3, 0.3, 1)
    end
end

function Dib.hudTextos()
    if G.sinFin then texto(numTxt("olaHud", G.ola, "OLA "), 2, 2, 1, C.amarillo)
    else texto(G.etiquetaHud or "", 2, 2, 1, C.amarillo) end
    texto(numTxt("pts", (G.sinFin and (G.puntosSF or 0) or 0) + G.puntos), 70, 2, 1, C.blanco)
    texto(numTxt("mon", save.monedas), 160, 2, 1, C.amarillo)
    if (G.racha or 0) >= 2 then texto(numTxt("racha", G.racha, "RACHA "), 106, 2, 1, C.verde) end   -- (2.0) RACHA
    if not G.sinFin then
        for k = 1, #PALABRA do LETRAS_TXT[2 * k - 1] = save.letras[k] and C.amarillo or C.oscuro end
        lg.setColor(1, 1, 1, 1)
        lg.print(LETRAS_TXT, 34, 9)
    else
        texto(numTxt("vsf", G.vidasSF, "VIDAS "), 34, 9, 1, C.rosa)
    end
    -- (antes) texto(numTxt("bom", save.bombas, "BOMBAS "), 64, 9, 1, C.naranja)
    local arma = ARMAS[save.arma or 1] or ARMAS[1]   -- NUEVO: el arma elegida (L1/R1) y cuantas tienes
    texto(numTxt(arma.clave, save[arma.save] or 0, arma.pref), 64, 9, 1, C.naranja)
    if not G.sinFin then texto(numTxt("vid", save.vidas, "VIDAS "), 112, 9, 1, C.rosa) end
    if jefe and not jefe.entrando then textoCentro(JEFES[jefe.tipo].nombre, 24, 1, C.blanco, 0.8) end
end

function Dib.juego()
    local sx, sy = 0, 0
    if G.temblor > 0 then sx, sy = rnd(-2, 2), rnd(-1, 1) end
    lg.push()
    lg.translate(sx, sy)
    lg.setColor(1, 1, 1, 1)
    lg.draw(N.canvas, 0, 0)
    lote:clear()
    Dib.cosas()
    Dib.enemigos()
    Dib.jefe()
    Dib.jugador()
    Dib.particulas()
    Dib.hudIconos()
    lg.setColor(1, 1, 1, 1)
    lg.draw(lote)
    lg.pop()
    -- textos
    for i = 1, items.n do
        local it = items[i]
        if it.clase == "letra" then texto(PALABRA[it.id], it.x + 4, it.y + 3 + floor(sin(it.t * 4) * 1.5), 1, C.amarillo) end
    end
    for i = 1, flotantes.n do
        local f = flotantes[i]
        local x = max(1, min(W - 1 - textoAncho(f.txt), f.x))
        local y = max(OY + 1, f.y)
        texto(f.txt, x + 1, y + 1, 1, C.negro, min(1, f.t * 2))
        texto(f.txt, x, y, 1, f.col, min(1, f.t * 2))
    end
    Dib.hudTextos()
    if G.fase == "intro" then
        local t2 = (#G.titulo > 12) and 1 or 2
        textoCentroSombra(G.titulo, 70, C.blanco, t2)
        if G.tFase > 0.7 then textoCentroSombra("A LIMPIAR!", 90, C.amarillo, 2) end
    elseif G.fase == "limpio" then
        textoArcoiris(G.sinFin and "OLA LISTA!" or "LIMPIO!", 78, 3, true)
    end
    if G.flash > 0 then lg.setColor(1, 1, 1, G.flash * 2); lg.rectangle("fill", 0, 0, W, H) end
end

-- =====================================================================
-- MENUS
-- =====================================================================
local M = {}
local TITULO_OPS = {"JUGAR", "SIN FIN", "TALLER", "AJUSTES", "SALIR"}
local AJUSTES_OPS = {"DIFICULTAD", "MUSICA", "SONIDO", "CONTROLES", "BORRAR PARTIDA", "VOLVER"}
local PAUSA_OPS = {"SEGUIR", "REINICIAR ETAPA", "SALIR AL MAPA"}
-- (antes) local TALLER_TABS = {"MEJORAS", "OBJETOS", "PINTURA"}
local TALLER_TABS = {"MEJORAS", "OBJETOS", "PINTURA", "GORROS"}   -- (2.0) GORROS
local NODOS = {{28, 150}, {60, 132}, {40, 104}, {76, 84}, {116, 96}, {148, 124}, {172, 92}, {150, 52}}

local function ir(estado) G.estado = estado; G.menu = 1 end

function M.titulo()
    ir("titulo")
    tocarMusica("titulo")
    aireSonando(false)
end

function M.abrirMapa(mundo)
    ir("mapa")
    local m = mundo or save.mundo
    if not mundoAbierto(m) then m = 1 end
    G.mapaMundo = m
    G.sel = 1
    for e = 1, ETAPAS do if etapaAbierta(m, e) then G.sel = e end end
    for e = 1, ETAPAS do
        if etapaAbierta(m, e) and save.estrellas[etapaIdx(m, e)] == 0 then G.sel = e; break end
    end
    tocarMusica("titulo")
    aireSonando(false)
end

function M.abrirTaller(desde)
    G.tallerDe = desde
    V3.tallerVer = (V3.tallerVer or 0) + 1   -- (3.0)
    ir("taller")
    G.tab = 1
    tocarMusica("taller")
    aireSonando(false)
end

-- (antes) local function tallerFilas() return (G.tab == 1) and #MEJORAS or ((G.tab == 2) and #OBJETOS or #PINTURAS) end
local function tallerFilas() return (G.tab == 1) and #MEJORAS or ((G.tab == 2) and #OBJETOS or ((G.tab == 3) and #PINTURAS or #Arte.GORROS)) end   -- (2.0)

-- nombre, texto de nivel, precio (nil = no se compra), descripcion
local function tallerInfo(tab, i)
    if tab == 1 then
        local m = MEJORAS[i]
        local nv = save[m.id]
        local precio = (nv < m.max) and m.precios[nv] or nil
        local desc = m.desc .. ((nv < m.max) and (" AHORA NV " .. nv .. ", SIGUIENTE NV " .. (nv + 1) .. ".") or " YA ESTA AL MAXIMO.")
        return m.nombre, "NV " .. nv .. "/" .. m.max, precio, desc
    elseif tab == 2 then
        local o = OBJETOS[i]
        local n = save[o.id]
        -- NUEVO: las armas nuevas se abren al vencer a un jefe
        if o.jefe and not save.jefes[o.jefe] and n <= 0 then
            return o.nombre, "BLOQUEADO", nil, "VENCE AL JEFE DEL MUNDO " .. o.jefe .. " (" .. JEFES[o.jefe].nombre .. ") PARA ABRIR ESTA ARMA."
        end
        return o.nombre, "TIENES " .. n, (n < o.max) and o.precio or nil, o.desc
    elseif tab == 4 then   -- (2.0) GORROS
        local g = Arte.GORROS[i]
        if save.gorros[i] and g.doom then   -- (3.0)
            return g.nombre, (save.gorro == i) and "PUESTO" or "TUYO", nil, "GORRO DOOMSDAY! SOBREVIVISTE " .. (save.doomsday or 0) .. " DOOMSDAY. A PARA PONERLO."
        end
        if save.gorros[i] then
            return g.nombre, (save.gorro == i) and "PUESTO" or "TUYO", nil, (i == 1) and "TU ASPIRABOT SIN GORRO. A PARA QUITARLO." or ("GORRO " .. g.nombre .. ". A PARA PONERLO.")
        end
        if g.forja then return g.nombre, "FORJA", nil, "CASCO DE PLANETA! SE FABRICA EN LA FORJA (BOTON X) CON DOOMSITA Y TUERCAS." end   -- (4.0)
        if g.doom then return g.nombre, "DOOMSDAY", nil, "GORRO EXCLUSIVO! SOLO SE GANA SOBREVIVIENDO AL DOOMSDAY (LA SUPER MUGRE)." end   -- (3.0)
        if g.dsita then return g.nombre, g.dsita .. " DOOMSITA", nil, "CORONA DEL REY DEL FIN! CUESTA " .. g.dsita .. " DOOMSITAS (TIENES " .. (save.doomsita or 0) .. "). GANALAS EN EL DOOMSDAY." end   -- (3.0)
        return g.nombre, "", g.precio, "GORRO " .. g.nombre .. " PARA TU ASPIRABOT. SOLO SE VE BONITO."
    else
        local p = PINTURAS[i]
        if save.pinturas[i] then
            return p.nombre, (save.pintura == i) and "PUESTA" or "TUYA", nil, "PINTURA " .. p.nombre .. ". A PARA PONERLA."
        end
        return p.nombre, "", p.precio, "PINTURA " .. p.nombre .. " PARA TU ASPIRABOT."
    end
end

local function comprar()
    local tab, i = G.tab, G.menu
    local _, _, precio = tallerInfo(tab, i)
    if not precio then
        if tab == 3 and save.pinturas[i] then save.pintura = i; sonar(SFX.compra); guardar(); V3.tallerVer = (V3.tallerVer or 0) + 1   -- (3.0) refresca la lista
        elseif tab == 4 and save.gorros[i] then save.gorro = i; sonar(SFX.compra); guardar(); V3.tallerVer = (V3.tallerVer or 0) + 1   -- (2.0) (3.0) refresca la lista
        elseif tab == 4 and Arte.GORROS[i].forja then avisar("SE FABRICA EN LA FORJA (X)", C.naranja, 1.5); sonar(SFX.no)   -- (4.0)
        elseif tab == 4 and Arte.GORROS[i].doom then avisar("GANALO EN EL DOOMSDAY!", C.rojo, 1.5); sonar(SFX.no)   -- (3.0)
        elseif tab == 4 and Arte.GORROS[i].dsita then   -- (3.0) se paga con DOOMSITA
            local ds = Arte.GORROS[i].dsita
            if (save.doomsita or 0) >= ds then
                save.doomsita = save.doomsita - ds; save.gorros[i] = true; save.gorro = i
                sonar(SFX.compra); avisar("CORONA DEL REY DEL FIN!", C.morado, 1.5); guardar()
                V3.tallerVer = (V3.tallerVer or 0) + 1
            else avisar("TE FALTAN " .. (ds - (save.doomsita or 0)) .. " DOOMSITAS", C.rojo, 1.5); sonar(SFX.no) end
        elseif tab == 2 and OBJETOS[i].jefe and not save.jefes[OBJETOS[i].jefe] and save[OBJETOS[i].id] <= 0 then   -- NUEVO
            avisar("VENCE AL JEFE " .. OBJETOS[i].jefe .. " PRIMERO", C.gris, 1.5); sonar(SFX.no)
        else avisar("YA ESTA AL MAXIMO", C.gris, 1.2); sonar(SFX.no) end
        return
    end
    if save.monedas < precio then
        avisar("TE FALTAN " .. (precio - save.monedas) .. " MONEDAS", C.rojo, 1.5)
        sonar(SFX.no)
        return
    end
    save.monedas = save.monedas - precio
    if tab == 1 then save[MEJORAS[i].id] = save[MEJORAS[i].id] + 1
    elseif tab == 2 then save[OBJETOS[i].id] = save[OBJETOS[i].id] + 1
    elseif tab == 4 then save.gorros[i] = true; save.gorro = i   -- (2.0)
    else save.pinturas[i] = true; save.pintura = i end
    sonar(SFX.compra)
    avisar("COMPRADO!", C.verde, 1)
    guardar()
    V3.tallerVer = (V3.tallerVer or 0) + 1   -- (3.0) la lista del taller se vuelve a armar
end

local function salirTaller()
    guardar()
    if G.tallerDe == "mapa" then M.abrirMapa(G.mapaMundo)
    elseif G.tallerDe == "resultado" then G.estado = "resultado"; G.menu = 1; tocarMusica("titulo")
    else M.titulo() end
end

local function jugarEtapa(m, e)
    if not etapaAbierta(m, e) then avisar("PRIMERO PASA LA ETAPA ANTERIOR", C.gris, 1.5); sonar(SFX.no); return end
    save.mundo = m
    E.iniciar(m, e)
end

local function moverMapa(d)
    local m, e = G.mapaMundo, G.sel + d
    if e < 1 then
        if m > 1 then G.mapaMundo = m - 1; G.sel = ETAPAS end
    elseif e > ETAPAS then
        if m < #MUNDOS and mundoAbierto(m + 1) then G.mapaMundo = m + 1; G.sel = 1 end
    else G.sel = e end
    sonar(SFX.menu)
end

local function cambiarMundo(d)
    local m = G.mapaMundo + d
    if m < 1 or m > #MUNDOS then return end
    if not mundoAbierto(m) then avisar("VENCE AL JEFE DEL MUNDO " .. (m - 1), C.gris, 1.5); sonar(SFX.no); return end
    G.mapaMundo = m; G.sel = 1
    sonar(SFX.menu)
end

local function pausar()
    G.estado = "pausa"; G.menu = 1
    aireSonando(false)
    sonar(SFX.menu)
end

local function accion(a)
    local e = G.estado
    local mover = (a == "arriba" and -1) or (a == "abajo" and 1) or 0
    if e == "titulo" then
        if G.confirmar then G.confirmar = nil end
        if mover ~= 0 then G.menu = (G.menu - 1 + mover) % #TITULO_OPS + 1; sonar(SFX.menu)
        elseif a == "aceptar" or a == "start" then
            local op = TITULO_OPS[G.menu]
            sonar(SFX.menu)
            if op == "JUGAR" then M.abrirMapa()
            elseif op == "SIN FIN" then
                if save.sinFin then E.empezarSinFin()
                else avisar("VENCE AL JEFE DE LA PLAYA", C.gris, 2); sonar(SFX.no) end
            elseif op == "TALLER" then M.abrirTaller("titulo")
            elseif op == "AJUSTES" then ir("ajustes")
            elseif op == "LOGROS" then G.LG.pantalla()   -- (logros) la pantalla de LOGROS
            elseif op == "FORJA" then G.V4.FJ.pantalla()   -- (4.0) LA FORJA
            elseif op == "SALIR" then guardar(); love.event.quit() end
        end
    elseif e == "ajustes" then
        if G.ayuda then if a == "aceptar" or a == "atras" or a == "start" then G.ayuda = false; sonar(SFX.menu) end return end
        local op = AJUSTES_OPS[G.menu]
        if mover ~= 0 then G.menu = (G.menu - 1 + mover) % #AJUSTES_OPS + 1; G.confirmar = nil; sonar(SFX.menu)
        elseif a == "atras" then guardar(); M.titulo(); G.menu = 4
        elseif op == "DIFICULTAD" and (a == "izq" or a == "der" or a == "aceptar") then
            local d = (a == "izq") and -1 or 1
            save.dif = (save.dif - 1 + d) % #DIFS + 1
            sonar(SFX.menu); guardar()
        elseif a == "aceptar" or a == "izq" or a == "der" then
            if op == "MUSICA" then save.musica = not save.musica; tocarMusica(save.musica and "titulo" or nil); if save.musica then tocarMusica("titulo") end
            elseif op == "SONIDO" then save.sonido = not save.sonido
            elseif op == "CONTROLES" and a == "aceptar" then G.ayuda = true
            elseif op == "BORRAR PARTIDA" and a == "aceptar" then
                if G.confirmar then
                    local mus, son = save.musica, save.sonido
                    save = porDefecto(); save.musica, save.sonido = mus, son
                    guardar(); G.confirmar = nil
                    avisar("PARTIDA NUEVA", C.amarillo, 1.5)
                else G.confirmar = true end
            elseif op == "VOLVER" and a == "aceptar" then guardar(); M.titulo(); G.menu = 4 end
            sonar(SFX.menu)
        end
    elseif e == "mapa" then
        if a == "der" or a == "arriba" then moverMapa(1)
        elseif a == "izq" or a == "abajo" then moverMapa(-1)
        elseif a == "l1" then cambiarMundo(-1)
        elseif a == "r1" then cambiarMundo(1)
        elseif a == "aceptar" or a == "start" then jugarEtapa(G.mapaMundo, G.sel)
        elseif a == "x" then M.abrirTaller("mapa")
        elseif a == "atras" then guardar(); M.titulo() end
    elseif e == "taller" then
        local n = tallerFilas()
        if mover ~= 0 then G.menu = (G.menu - 1 + mover) % n + 1; sonar(SFX.menu)
        elseif a == "izq" or a == "l1" then G.tab = (G.tab - 2) % #TALLER_TABS + 1; G.menu = 1; sonar(SFX.menu)
        elseif a == "der" or a == "r1" then G.tab = G.tab % #TALLER_TABS + 1; G.menu = 1; sonar(SFX.menu)
        elseif a == "aceptar" then comprar()
        elseif a == "x" then G.V4.FJ.pantalla()   -- (4.0) X en el TALLER abre la FORJA
        elseif a == "atras" or a == "start" then sonar(SFX.menu); salirTaller() end
    elseif e == "pausa" then
        if mover ~= 0 then G.menu = (G.menu - 1 + mover) % #PAUSA_OPS + 1; sonar(SFX.menu)
        elseif a == "start" or a == "atras" then G.estado = "juego"; sonar(SFX.menu); j.bloqueoAsp = true
        elseif a == "aceptar" then
            local op = PAUSA_OPS[G.menu]
            sonar(SFX.menu)
            if op == "SEGUIR" then G.estado = "juego"; j.bloqueoAsp = true; j.saltoAnt = true
            elseif op == "REINICIAR ETAPA" then
                if G.sinFin then E.empezarSinFin() else E.iniciar(N.mundo, N.etapa) end
            elseif op == "LOGROS" then G.LG.pantalla()   -- (logros) la pantalla de LOGROS
            elseif op == "FORJA" then G.V4.FJ.pantalla()   -- (4.0) LA FORJA
            else
                if G.sinFin then E.terminarSinFin() else guardar(); M.abrirMapa(N.mundo) end
            end
        end
    elseif e == "resultado" then
        local r = G.res
        local ops = M.opsResultado()
        if mover ~= 0 then G.menu = (G.menu - 1 + mover) % #ops + 1; sonar(SFX.menu)
        elseif (a == "aceptar" or a == "start") and G.tFin > 0.6 then
            local op = ops[G.menu]
            sonar(SFX.menu)
            if op == "SIGUIENTE" then
                -- (antes) if r.fin and not save.finVisto then save.finVisto = true; guardar(); ir("fin"); G.tFin = 0
                if r.fin and not save.finVisto2 then save.finVisto = true; save.finVisto2 = true; guardar(); ir("fin"); G.tFin = 0
                elseif r.etapa < ETAPAS then jugarEtapa(r.mundo, r.etapa + 1)
                elseif r.mundo < #MUNDOS then jugarEtapa(r.mundo + 1, 1)
                else M.abrirMapa(r.mundo) end
            elseif op == "OTRA VEZ" then
                if r.sinFin then E.empezarSinFin() else E.iniciar(r.mundo, r.etapa) end
            elseif op == "TALLER" then M.abrirTaller("resultado")
            elseif op == "MAPA" then M.abrirMapa(r.mundo)
            else M.titulo() end
        end
    elseif e == "gameover" then
        if mover ~= 0 then G.menu = 3 - G.menu; sonar(SFX.menu)
        elseif (a == "aceptar" or a == "start") and G.tFin > 0.8 then
            save.vidas = 3
            guardar()
            if G.menu == 1 then E.iniciar(N.mundo, N.etapa) else M.abrirMapa(N.mundo) end
        end
    elseif e == "fin" then
        if (a == "aceptar" or a == "start") and G.tFin > 1 then M.abrirMapa(#MUNDOS) end
    end
end

function M.opsResultado()
    local r = G.res
    -- (antes) if r.sinFin then return {"OTRA VEZ", "MENU"} end
    if r.sinFin then return Dib.OPS_SINFIN end   -- (2.0) sin tablas nuevas en cada cuadro
    -- (antes) if r.mundo == #MUNDOS and r.etapa == ETAPAS then return {"SIGUIENTE", "OTRA VEZ", "MAPA"} end
    if r.mundo == #MUNDOS and r.etapa == ETAPAS then return Dib.OPS_FINAL end   -- (2.0)
    -- (antes) return {"SIGUIENTE", "OTRA VEZ", "TALLER", "MAPA"}
    return Dib.OPS_NORMAL   -- (2.0)
end

-- ------------------------------------------------------------------ dibujo de menus
local function fondoMenu(m, oscuro)
    lg.setColor(1, 1, 1, 1)
    lg.draw(Arte.fondo(m), 0, 0)
    lg.setColor(0, 0, 0, oscuro or 0.45)
    lg.rectangle("fill", 0, 0, W, H)
end

--[[ (antes) una lista sencilla con una franja amarilla en la opcion elegida
local function listaOpciones(ops, y, sel, x0, alto, valores)
    for i, op in ipairs(ops) do
        local yy = y + (i - 1) * (alto or 11)
        local elegido = i == sel
        if elegido then
            lg.setColor(1, 0.9, 0.25, 0.22); lg.rectangle("fill", (x0 or 40) - 6, yy - 3, W - 2 * ((x0 or 40) - 6), 11)
            texto(">", (x0 or 40) - 4, yy, 1, C.amarillo)
        end
        texto(op, (x0 or 40) + 2, yy, 1, elegido and C.amarillo or C.blanco)
        if valores and valores[i] then
            local v = valores[i]
            texto(v, W - (x0 or 40) - textoAncho(v) + 2, yy, 1, elegido and C.cian or C.gris)
        end
    end
end
]]

-- (menu) MENUS COMO LOS DE EXCAVABOT: cada opcion en su propio panel, la elegida brilla y
-- tiene flechas > < que se mueven. Todo va en la tabla MENU3 (el archivo esta cerca del
-- limite de 200 locales). Nada se crea en cada cuadro.
MENU3 = MENU3 or {}
-- un panel de opcion: x, y = esquina; el texto va centrado (o a la izquierda si izq)
function MENU3.opcion(x, y, w, h, txt, elegido, izq)
    local b = floor(tiempo * 4) % 2
    if elegido then
        lg.setColor(1, 0.9, 0.25, 0.18 + 0.1 * sin(tiempo * 6)); lg.rectangle("fill", x - 1, y - 1, w + 2, h + 2)   -- (menu) brillo
        lg.setColor(0.24, 0.2, 0.08, 0.95); lg.rectangle("fill", x, y, w, h)
        color(C.amarillo); lg.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1)
    else
        lg.setColor(C.panel[1], C.panel[2], C.panel[3], 0.9); lg.rectangle("fill", x, y, w, h)
        color(C.oscuro); lg.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1)
    end
    local ty = y + floor((h - 5) / 2)
    if elegido then
        texto(">", x + 3 + b, ty, 1, C.amarillo)
        if not izq then texto("<", x + w - 6 - b, ty, 1, C.amarillo) end
    end
    if izq then texto(txt, x + 10, ty, 1, elegido and C.amarillo or C.blanco)
    else texto(txt, floor(x + (w - textoAncho(txt)) / 2), ty, 1, elegido and C.amarillo or C.blanco) end
end
-- la lista de siempre (pausa, ajustes, resultado, sin vidas), ahora con paneles
function MENU3.lista(ops, y, sel, x0, alto, valores)
    x0 = x0 or 40; alto = alto or 11
    local x, w = x0 - 6, W - 2 * (x0 - 6)
    local h = min(11, alto - 1)
    for i = 1, #ops do
        local yy = y + (i - 1) * alto
        local elegido = i == sel
        MENU3.opcion(x, yy - floor((h - 5) / 2), w, h, ops[i], elegido, valores ~= nil)
        if valores and valores[i] then
            local v = valores[i]
            texto(v, W - x0 - textoAncho(v) + 2, yy, 1, elegido and C.cian or C.gris)
        end
    end
end
local function listaOpciones(ops, y, sel, x0, alto, valores) MENU3.lista(ops, y, sel, x0, alto, valores) end   -- (menu)

--[[ (antes) el titulo con una sola lista dentro de un panel
function Dib.titulo()
    local m = floor(tiempo / 10) % #MUNDOS + 1
    fondoMenu(m, 0.35)
    textoArcoiris("ASPIRABOT", 16, 3, true)
    -- (antes) textoCentro("MAXIMOTO GAMES", 38, 1, C.gris)
    if save.gorro > 1 then texto("MAXIMOTO GAMES", 104, 38, 1, C.gris)   -- (2.0) a un lado para que no lo tape el gorro
    else textoCentro("MAXIMOTO GAMES", 38, 1, C.gris) end
    -- el robot aspira gelatinas en un ciclo
    lote:clear()
    local ciclo = tiempo % 3
    local s = Arte.robot[save.pintura].aspira
    spr(s, 52, 50, false, 1, 1, 1, 1, 3)
    Arte.ponerGorro(52, 50, false, 3)   -- (2.0) GORRO
    local gx = 150 - ciclo * 30
    local esc = 2
    if ciclo > 2.2 then esc = max(0.2, 2 - (ciclo - 2.2) * 2.5) end
    if ciclo < 2.6 then sprCentro(Arte.ene.gelatina[floor(tiempo * 4) % 2 + 1], gx, 74, 1, 1, 1, 1, esc) end
    for k = 0, 9 do
        local f = ((tiempo * 2 + k * 0.1) % 1)
        pixel(97 + (1 - f) * 60, 74 + sin(k * 1.7) * (2 + (1 - f) * 10), 1, 1, 0.5, 1, 1, 1 - f * 0.5)
    end
    lg.setColor(1, 1, 1, 1)
    lg.draw(lote)
    panel(34, 100, 132, 64, C.amarillo)
    listaOpciones(TITULO_OPS, 106, G.menu, 46, 11)
    if not save.sinFin then
        lote:clear(); spr(Arte.s.candado, 128, 115); lg.setColor(1, 1, 1, 1); lg.draw(lote)
    end
    -- (antes) textoCentro(numTxt("estT", totalEstrellas(), "ESTRELLAS ") .. "/" .. (TOTAL_ETAPAS * 3), 170, 1, C.amarillo)
    local te = totalEstrellas()   -- (3.0) el texto se arma solo si cambia
    textoCentro(V3.cad("estT", te, "ESTRELLAS ", te, "/", TOTAL_ETAPAS * 3), 170, 1, C.amarillo)
    textoCentro(numTxt("monT", save.monedas, "MONEDAS "), 178, 1, C.amarillo)
    -- (antes) pieBotones({"A", "ELEGIR"}, 190)
    pieBotones(Dib.PIE_ELEGIR, 190)   -- (2.0) tabla hecha una vez (sin basura)
    -- (antes) texto("V2.0", W - 2 - textoAncho("V2.0"), 193, 1, C.gris)   -- (2.0)
    texto("V3.0", W - 2 - textoAncho("V3.0"), 193, 1, C.gris)   -- (3.0)
    if (save.doomsday or 0) > 0 then texto(numTxt("doomT", save.doomsday, "DOOMSDAY x"), 2, 193, 1, C.rojo) end   -- (3.0) trofeos DOOMSDAY
    if (save.doomsita or 0) > 0 then texto(numTxt("dsitaT", save.doomsita, "DOOMSITA x"), 2, 186, 1, C.morado) end   -- (3.0)
end
]]

-- (menu) TITULO NUEVO, como el de Excavabot: la ciudad del mundo de fondo, burbujas que suben,
-- el robot aspirando gelatinas, logo de arcoiris que baila, subtitulo en una franja,
-- cada opcion en su panel, barra de estrellas y monedas, ayuda de botones y la version arriba
MENU3.SUB = "LA ASPIRADORA DE MAXIMOTO GAMES"
MENU3.COL_BURBUJA = {C.cian, C.rosa, C.verde, C.amarillo}
function Dib.titulo()
    local m = floor(tiempo / 10) % #MUNDOS + 1
    fondoMenu(m, 0.35)
    lote:clear()
    -- (menu) burbujas que suben por toda la pantalla (formula fija: no se guarda nada)
    for k = 1, 18 do
        local vel = 6 + (k % 5) * 3
        local by = H + 4 - ((tiempo * vel + k * 37) % (H + 10))
        local bx = (k * 53) % W + sin(tiempo * 1.5 + k) * 3
        local cb = MENU3.COL_BURBUJA[k % 4 + 1]
        pixel(bx, by, (k % 3 == 0) and 2 or 1, (k % 3 == 0) and 2 or 1, cb[1], cb[2], cb[3], 0.55)
    end
    lg.setColor(1, 1, 1, 1)
    lg.draw(lote)
    -- (menu) logo que baila y franja con el subtitulo
    textoArcoiris("ASPIRABOT", 6, 3, true)
    -- (antes) local sw = textoAncho(MENU3.SUB)
    -- (antes) lg.setColor(0, 0, 0, 0.55); lg.rectangle("fill", floor((W - sw) / 2) - 5, 25, sw + 10, 9)
    -- (antes) textoCentro(MENU3.SUB, 27, 1, C.blanco)
    local sub, subCol = G.V4.subtitulo()   -- (4.0) se turnan: el subtitulo, el EVENTO DOOMSDAY (dias que quedan) y lo NUEVO
    local sw = textoAncho(sub)
    lg.setColor(0, 0, 0, 0.55); lg.rectangle("fill", floor((W - sw) / 2) - 5, 25, sw + 10, 9)
    textoCentro(sub, 27, 1, subCol)
    -- el robot aspira gelatinas en un ciclo
    lg.setColor(0, 0, 0, 0.35); lg.ellipse("fill", 73, 87, 18, 2)   -- (menu) su sombra
    lote:clear()
    local ciclo = tiempo % 3
    local s = Arte.robot[save.pintura].aspira
    local ry = 44 + floor(sin(tiempo * 5) * 1)   -- (menu) da saltitos de gusto
    spr(s, 52, ry, false, 1, 1, 1, 1, 3)
    Arte.ponerGorro(52, ry, false, 3)   -- GORRO
    local gx = 150 - ciclo * 30
    local esc = 2
    if ciclo > 2.2 then esc = max(0.2, 2 - (ciclo - 2.2) * 2.5) end
    if ciclo < 2.6 then sprCentro(Arte.ene.gelatina[floor(tiempo * 4) % 2 + 1], gx, 68, 1, 1, 1, 1, esc) end
    for k = 0, 9 do
        local f = ((tiempo * 2 + k * 0.1) % 1)
        pixel(97 + (1 - f) * 60, 68 + sin(k * 1.7) * (2 + (1 - f) * 10), 1, 1, 0.5, 1, 1, 1 - f * 0.5)
    end
    lg.setColor(1, 1, 1, 1)
    lg.draw(lote)
    -- (menu) cada opcion en su panel
    for i = 1, #TITULO_OPS do
        -- MENU3.opcion(50, 93 + (i - 1) * 13, 100, 11, TITULO_OPS[i], i == G.menu)   (antes: 5 opciones)
        -- (logros) 6 opciones (con LOGROS): un poco mas juntas; LOGROS dice sus PUNTOS MAXIMOT
        local op = TITULO_OPS[i]
        if op == "LOGROS" and G.LG then op = G.LG.textoMenu() end
        if op == "FORJA" then op = G.V4.FJ.textoMenu() end   -- (4.0) "FORJA !" si ya puedes fabricar algo
        -- (antes) MENU3.opcion(50, 92 + (i - 1) * 11, 100, 10, op, i == G.menu)
        MENU3.opcion(50, 90 + (i - 1) * 10, 100, 9, op, i == G.menu)   -- (4.0) 7 opciones (con la FORJA)
    end
    if not save.sinFin then
        -- lote:clear(); spr(Arte.s.candado, 121, 93 + 13 + 2); lg.setColor(1, 1, 1, 1); lg.draw(lote)   (antes)
        -- (antes) lote:clear(); spr(Arte.s.candado, 121, 92 + 11 + 1); lg.setColor(1, 1, 1, 1); lg.draw(lote)   -- (logros)
        lote:clear(); spr(Arte.s.candado, 121, 90 + 10 + 0); lg.setColor(1, 1, 1, 1); lg.draw(lote)   -- (4.0)
    end
    -- (menu) barra de estrellas y monedas
    local te = totalEstrellas()   -- el texto se arma solo si cambia
    local ts = V3.cad("estM", te, te, "/", TOTAL_ETAPAS * 3)
    local tm = numTxt("monM", save.monedas)
    local ancho = 10 + textoAncho(ts) + 14 + 9 + textoAncho(tm)
    local x = floor((W - ancho) / 2)
    lg.setColor(0, 0, 0, 0.65); lg.rectangle("fill", 0, 160, W, 11)
    lote:clear(); spr(Arte.s.estrella, x, 161); spr(Arte.s.moneda, x + 10 + textoAncho(ts) + 14, 162)
    lg.setColor(1, 1, 1, 1); lg.draw(lote)
    texto(ts, x + 10, 163, 1, C.amarillo)
    texto(tm, x + 10 + textoAncho(ts) + 14 + 9, 163, 1, C.amarillo)
    pieBotones(Dib.PIE_ELEGIR, 177)
    -- la version, chiquita arriba a la derecha (el texto es el mismo)
    -- (antes) texto("V3.0", W - 1 - textoAncho("V3.0"), 3, 1, C.negro, 0.7); texto("V3.0", W - 2 - textoAncho("V3.0"), 2, 1, C.gris)
    texto("V4.0", W - 1 - textoAncho("V4.0"), 3, 1, C.negro, 0.7); texto("V4.0", W - 2 - textoAncho("V4.0"), 2, 1, C.naranja)   -- (4.0)
    if (save.doomsday or 0) > 0 then texto(numTxt("doomT", save.doomsday, "DOOMSDAY x"), 2, 193, 1, C.rojo) end   -- trofeos DOOMSDAY
    if (save.doomsita or 0) > 0 then texto(numTxt("dsitaT", save.doomsita, "DOOMSITA x"), 2, 186, 1, C.morado) end
end

function Dib.ajustes()
    fondoMenu(4, 0.55)
    textoCentroSombra("AJUSTES", 12, C.amarillo, 2)
    panel(14, 34, 172, 90, C.gris)
    -- (antes) local vals = {"< " .. DIFS[save.dif].nombre .. " >", save.musica and "SI" or "NO", save.sonido and "SI" or "NO", nil, G.confirmar and "SEGURO? A" or nil, nil}
    local vals = Dib.vals   -- (2.0) la misma tabla siempre
    vals[1], vals[2], vals[3], vals[4], vals[5], vals[6] = "< " .. DIFS[save.dif].nombre .. " >", save.musica and "SI" or "NO", save.sonido and "SI" or "NO", nil, G.confirmar and "SEGURO? A" or nil, nil
    listaOpciones(AJUSTES_OPS, 42, G.menu, 26, 13, vals)
    if G.menu == 1 then
        textoCentro(DIFS[save.dif].desc, 132, 1, C.blanco)
        textoCentro("CORAZONES: " .. maxCorazones(), 142, 1, C.rosa)
    elseif G.menu == 5 then
        textoCentro("BORRA ESTRELLAS, MONEDAS Y MEJORAS", 132, 1, C.rojo)
    end
    -- (antes) pieBotones({"A", "CAMBIAR", "B", "VOLVER"}, 188)
    pieBotones(Dib.PIE_AJUSTES, 188)   -- (2.0)
    if G.ayuda then
        panel(8, 20, 184, 166, C.cian, 0.98)
        textoCentro("CONTROLES", 28, 2, C.amarillo)
        local L = {
            {"CRUCETA", "CAMINAR"}, {"A", "SALTAR"}, {"ABAJO + A", "BAJAR DE LA PLATAFORMA"},
            -- (antes) {"B MANTENER", "ASPIRAR ENEMIGOS"}, {"B SOLTAR", "DISPARAR LA BOLA"}, {"X O Y", "BOMBA"},
            {"B MANTENER", "ASPIRAR ENEMIGOS"}, {"B SOLTAR", "DISPARAR LA BOLA"}, {"X O Y", "USAR EL ARMA"},
            {"L1 / R1", "CAMBIAR DE ARMA"},
            {"START", "PAUSA"}, {"SELECT+START", "SALIR"},
            {"A EN EL AIRE", "DOBLE SALTO (ALAS)"},   -- (2.0)
        }
        for i, l in ipairs(L) do
            -- (antes) texto(l[1], 16, 44 + i * 12, 1, C.cian)
            -- (antes) texto(l[2], 80, 44 + i * 12, 1, C.blanco)
            -- (antes) texto(l[1], 16, 44 + i * 11, 1, C.cian)
            -- (antes) texto(l[2], 80, 44 + i * 11, 1, C.blanco)
            texto(l[1], 16, 44 + i * 10, 1, C.cian)   -- (2.0) una linea mas (DOBLE SALTO)
            texto(l[2], 80, 44 + i * 10, 1, C.blanco)
        end
        textoCentro("JUNTA LAS LETRAS S-U-P-E-R: VIDA EXTRA", 160, 1, C.amarillo)
        -- (antes) pieBotones({"A", "LISTO"}, 174)
        pieBotones(Dib.PIE_LISTO, 174)   -- (2.0)
    end
end

function Dib.mapa()
    local m = G.mapaMundo
    fondoMenu(m, 0.4)
    panel(0, 0, W, 20, C.amarillo)
    -- (antes) textoCentro(numTxt("mapaT", m, "MUNDO ") .. "  " .. MUNDOS[m].nombre, 4, 1, C.amarillo)
    textoCentro(V3.cad("mapaT", m, "MUNDO ", m, "  ", MUNDOS[m].nombre), 4, 1, C.amarillo)   -- (3.0) sin basura
    local est = 0
    for e = 1, ETAPAS do est = est + save.estrellas[etapaIdx(m, e)] end
    -- (antes) textoCentro(numTxt("mapaE", est, "ESTRELLAS ") .. "/24", 12, 1, C.blanco)
    textoCentro(V3.cad("mapaE", est, "ESTRELLAS ", est, "/24"), 12, 1, C.blanco)   -- (3.0)
    if m > 1 then texto("< L1", 4, 8, 1, C.cian) end
    if m < #MUNDOS then texto("R1 >", W - 4 - textoAncho("R1 >"), 8, 1, mundoAbierto(m + 1) and C.cian or C.oscuro) end
    lote:clear()
    -- camino punteado
    for e = 1, ETAPAS - 1 do
        local a, b = NODOS[e], NODOS[e + 1]
        local dx, dy = b[1] - a[1], b[2] - a[2]
        local L = sqrt(dx * dx + dy * dy)
        local abierto = etapaAbierta(m, e + 1)
        for k = 0, L, 4 do
            pixel(a[1] + dx * k / L - 1, a[2] + dy * k / L - 1, 2, 2, abierto and 1 or 0.4, abierto and 0.9 or 0.4, abierto and 0.5 or 0.45, 1)
        end
    end
    for e = 1, ETAPAS do
        local n = NODOS[e]
        local idx = etapaIdx(m, e)
        local abierta = etapaAbierta(m, e)
        local s = (e == ETAPAS) and Arte.s.nodoJefe or Arte.s.nodo
        local r, g, b = 0.45, 0.45, 0.5
        if abierta then
            if save.estrellas[idx] > 0 then r, g, b = 0.4, 0.9, 0.5 else r, g, b = 1, 0.85, 0.3 end
        end
        if e == G.sel then local p = 0.8 + sin(tiempo * 8) * 0.2; r, g, b = r * p, g * p, b * p end
        sprCentro(s, n[1], n[2], r, g, b, 1)
        if not abierta then sprCentro(Arte.s.candado, n[1], n[2], 1, 1, 1, 1)
        elseif e == ETAPAS then sprCentro(Arte.s.corona, n[1], n[2] - 1, 1, 1, 1, 1) end
        for k = 1, 3 do
            sprCentro((k <= save.estrellas[idx]) and Arte.s.estrellaP or Arte.s.estrellaPV, n[1] - 6 + (k - 1) * 6, n[2] + ((e == ETAPAS) and 10 or 8), 1, 1, 1, 1)
        end
    end
    local n = NODOS[G.sel]
    sprPie(Arte.robot[save.pintura].idle, n[1], n[2] - 6 + floor(sin(tiempo * 5) * 1.5), false)
    Arte.ponerGorro(floor(n[1] - 7), floor(n[2] - 6 + floor(sin(tiempo * 5) * 1.5) - 13), false)   -- (2.0) GORRO
    lg.setColor(1, 1, 1, 1)
    lg.draw(lote)
    for e = 1, ETAPAS - 1 do
        if etapaAbierta(m, e) then texto(tostring(e), NODOS[e][1] - 1, NODOS[e][2] - 2, 1, C.negro) end
    end
    panel(4, 160, 192, 38, C.gris)
    local idx = etapaIdx(m, G.sel)
    -- (antes) if G.sel == ETAPAS then texto("JEFE: " .. JEFES[m].nombre, 10, 165, 1, C.rojo)
    -- (antes) else texto("ETAPA " .. m .. "-" .. G.sel, 10, 165, 1, C.amarillo) end
    if G.sel == ETAPAS then texto(V3.cad("mapaJ", m, "JEFE: ", JEFES[m].nombre), 10, 165, 1, C.rojo)   -- (3.0)
    else texto(V3.cad("mapaS", m * 100 + G.sel, "ETAPA ", m, "-", G.sel), 10, 165, 1, C.amarillo) end
    if not etapaAbierta(m, G.sel) then texto("BLOQUEADA", 130, 165, 1, C.gris)
    else
        lote:clear()
        for k = 1, 3 do spr((k <= save.estrellas[idx]) and Arte.s.estrella or Arte.s.estrellaV, 150 + (k - 1) * 12, 163) end
        lg.setColor(1, 1, 1, 1); lg.draw(lote)
    end
    -- (antes) pieBotones({"A", "JUGAR", "X", "TALLER", "B", "MENU"}, 180)
    pieBotones(Dib.PIE_MAPA, 180)   -- (2.0)
    textoCentro("L1/R1 CAMBIA DE MUNDO", 190, 1, C.gris)
end

function Dib.taller()
    lg.setColor(C.fondo); lg.rectangle("fill", 0, 0, W, H)
    fondoMenu(1, 0.75)
    textoCentro("TALLER DE ASPIRABOT", 3, 1, C.amarillo)
    lote:clear(); spr(Arte.s.moneda, 3, 1)
    lg.setColor(1, 1, 1, 1); lg.draw(lote)
    texto(numTxt("monTa", save.monedas), 13, 3, 1, C.amarillo)
    texto(numTxt("vidTa", save.vidas, "VIDAS "), W - 4 - textoAncho(numTxt("vidTa", save.vidas, "VIDAS ")), 3, 1, C.rosa)
    -- pestanas
    local x = 6
    for i, t in ipairs(TALLER_TABS) do
        local w = textoAncho(t) + 8
        if i == G.tab then color(C.amarillo); lg.rectangle("fill", x, 12, w, 9); texto(t, x + 4, 14, 1, C.negro)
        else color(C.panel2); lg.rectangle("fill", x, 12, w, 9); texto(t, x + 4, 14, 1, C.gris) end
        x = x + w + 3
    end
    panel(4, 24, 192, 112, C.gris)
    local n = tallerFilas()
    lote:clear()   -- (2.0) todos los robots/gorros de la lista van en un solo dibujo
    -- (antes) local paso = (n > 8) and 11 or 12
    -- (antes) local paso = (n > 10) and 10 or ((n > 8) and 11 or 12)
    local paso = (n > 11) and 9 or ((n > 10) and 10 or ((n > 8) and 11 or 12))   -- (3.0) caben 12 filas
    for i = 1, n do
        -- (antes) local nombre, nivel, precio = tallerInfo(G.tab, i)
        -- (antes) local y = 28 + (i - 1) * 12
        local nombre, nivel, precio, _, ptxt = V3.info(G.tab, i)   -- (3.0) los textos se arman solo cuando algo cambia
        local y = 28 + (i - 1) * paso
        if i == G.menu then
            -- (antes) lg.setColor(1, 0.9, 0.3, 0.25); lg.rectangle("fill", 6, y - 2, 188, 11)
            lg.setColor(1, 0.9, 0.3, 0.25); lg.rectangle("fill", 6, y - 2, 188, min(11, paso))
            texto(">", 7, y + 1, 1, C.amarillo)
        end
        local xn = 12
        if G.tab == 3 then
            -- (antes) lote:clear(); spr(Arte.robot[i].idle, 12, y - 3)
            -- (antes) lg.setColor(1, 1, 1, 1); lg.draw(lote)
            spr(Arte.robot[i].idle, 12, y - 3)   -- (2.0) se dibujan todos juntos abajo
            xn = 28
        elseif G.tab == 4 then   -- (2.0) GORROS: el dibujo del gorro
            local gs = Arte.GORROS[i].spr and Arte.s[Arte.GORROS[i].spr]
            if gs then spr(gs, 19 - gs.w / 2, y + 3 - gs.h / 2) end
            xn = 28
        end
        texto(nombre, xn, y + 1, 1, C.blanco)
        texto(nivel, 100, y + 1, 1, C.cian)
        -- (antes) local ptxt = precio and ("$" .. precio) or ((G.tab == 3) and "" or "MAX")
        -- (antes) local ptxt = precio and ("$" .. precio) or ((G.tab == 3 or nivel == "BLOQUEADO") and "" or "MAX")
        -- (antes) local ptxt = precio and ("$" .. precio) or ((G.tab >= 3 or nivel == "BLOQUEADO") and "" or "MAX")   -- (2.0)
        local pcol = precio and ((save.monedas >= precio) and C.verde or C.rojo) or C.amarillo
        texto(ptxt, 190 - textoAncho(ptxt), y + 1, 1, pcol)
    end
    lg.setColor(1, 1, 1, 1); lg.draw(lote)   -- (2.0)
    panel(4, 139, 192, 38, C.gris)
    if G.tab == 4 then   -- (2.0) asi se ve tu robot con el gorro
        lote:clear()
        spr(Arte.robot[save.pintura].idle, 172, 158)
        Arte.ponerGorro(172, 158, false, 1, G.menu)
        lg.setColor(1, 1, 1, 1); lg.draw(lote)
    end
    -- (antes) local _, _, _, desc = tallerInfo(G.tab, G.menu)
    local _, _, _, desc = V3.info(G.tab, G.menu)   -- (3.0)
    -- (antes) local lineas = envolver(desc, 180)
    local env = Dib.env   -- (2.0) el texto se acomoda en lineas solo cuando cambia
    if env.desc ~= desc or env.ancho ~= ((G.tab == 4) and 140 or 180) then env.desc = desc; env.ancho = (G.tab == 4) and 140 or 180; env.lineas = envolver(desc, env.ancho) end
    local lineas = env.lineas
    for k = 1, min(4, #lineas) do texto(lineas[k], 10, 143 + (k - 1) * 8, 1, C.blanco) end
    -- (antes) pieBotones({"A", (G.tab == 3) and "PONER" or "COMPRAR", "B", "SALIR", "L1/R1", "PESTANA"}, 186)
    pieBotones((G.tab >= 3) and Dib.PIE_PONER or Dib.PIE_COMPRAR, 186)   -- (2.0) GORROS tambien dice PONER
end

function Dib.pausa()
    lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", 0, 0, W, H)
    panel(30, 46, 140, 110, C.amarillo)
    textoCentro("PAUSA", 54, 2, C.amarillo)
    -- listaOpciones(PAUSA_OPS, 74, G.menu, 46, 12)   (antes: 3 opciones)
    -- (logros) 4 opciones (con LOGROS y sus PM): un poco mas juntas
    -- (antes) listaOpciones(G.LGX and G.LGX.textosPausa() or PAUSA_OPS, 71, G.menu, 46, 11)
    -- (antes) textoCentro("B MANTENER: ASPIRAR", 116, 1, C.cian)
    -- (antes) textoCentro("B SOLTAR: DISPARAR", 125, 1, C.cian)
    -- (antes) textoCentro("X/Y: BOMBA  A: SALTAR", 134, 1, C.cian)
    -- (antes) textoCentro("X/Y: ARMA  L1/R1: CAMBIAR", 134, 1, C.cian)
    -- (4.0) 5 opciones (con la FORJA) y el aviso del EVENTO DOOMSDAY: todo un poco mas junto
    listaOpciones(G.LGX and G.LGX.textosPausa() or PAUSA_OPS, 69, G.menu, 46, 10)
    textoCentro("B: ASPIRAR (SOLTAR: DISPARAR)", 117, 1, C.cian)
    textoCentro("X/Y: ARMA  L1/R1: CAMBIAR", 125, 1, C.cian)
    textoCentro(G.V4.EV.textoAviso(), 135, 1, G.V4.EV.activo() and C.rojo or C.gris)
    -- (antes) pieBotones({"A", "ELEGIR", "START", "SEGUIR"}, 146)
    pieBotones(Dib.PIE_PAUSA, 146)   -- (2.0)
end

function Dib.resultado()
    local r = G.res
    local m = r.mundo or N.mundo
    fondoMenu(m, 0.55)
    panel(14, 14, 172, 172, r.jefe and C.rojo or C.amarillo)
    if r.sinFin then
        textoCentroSombra("SIN FIN", 22, C.amarillo, 2)
        textoCentro(numTxt("rOla", r.ola, "LLEGASTE A LA OLA "), 50, 1, C.blanco)
        textoCentro(numTxt("rPts", r.puntos, "PUNTOS "), 64, 1, C.blanco)
        textoCentro(numTxt("rRec", save.recordSinFin, "RECORD "), 78, 1, C.amarillo)
        textoCentro(numTxt("rOlaR", save.olaSinFin, "MEJOR OLA "), 88, 1, C.amarillo)
        if r.record and floor(G.tFin * 4) % 2 == 0 then textoCentro("NUEVO RECORD!", 104, 1, C.rosa) end
    else
        local titulo = r.jefe and "JEFE VENCIDO!" or "ETAPA LIMPIA!"
        textoCentroSombra(titulo, 22, r.jefe and C.rojo or C.amarillo, 2)
        textoCentro("ETAPA " .. m .. "-" .. r.etapa .. "  " .. MUNDOS[m].nombre, 40, 1, C.gris)
        lote:clear()
        for k = 1, 3 do
            local aparece = G.tFin > 0.3 + k * 0.35
            local s = (k <= r.estrellas and aparece) and Arte.s.estrella or Arte.s.estrellaV
            local esc = 2
            if k <= r.estrellas and aparece then esc = 2 + max(0, 0.6 - (G.tFin - 0.3 - k * 0.35)) * 2 end
            sprCentro(s, 70 + (k - 1) * 30, 60, 1, 1, 1, 1, esc)
        end
        lg.setColor(1, 1, 1, 1); lg.draw(lote)
        texto("PUNTOS", 30, 78, 1, C.blanco); texto(numTxt("rP", r.puntos), 170 - textoAncho(numTxt("rP", r.puntos)), 78, 1, C.blanco)
        texto("MONEDAS", 30, 87, 1, C.blanco); texto(numTxt("rM", r.monedas, "+"), 170 - textoAncho(numTxt("rM", r.monedas, "+")), 87, 1, C.amarillo)
        local seg = floor(r.tiempo)
        local tt = floor(seg / 60) .. ":" .. string.format("%02d", seg % 60)
        texto("TIEMPO", 30, 96, 1, C.blanco); texto(tt, 170 - textoAncho(tt), 96, 1, (r.tiempo <= r.par) and C.verde or C.blanco)
        texto("SIN GOLPES", 30, 105, 1, C.blanco); texto(r.sinDanio and "SI" or "NO", 170 - textoAncho(r.sinDanio and "SI" or "NO"), 105, 1, r.sinDanio and C.verde or C.gris)
        texto("MEJOR COMBO", 30, 114, 1, C.blanco); local ct = (r.combo >= 2) and ("x" .. r.combo) or "-"; texto(ct, 170 - textoAncho(ct), 114, 1, C.amarillo)
        -- (antes) if r.desbloqueo then textoCentro("MODO SIN FIN DESBLOQUEADO!", 124, 1, C.rosa)
        if r.armaNueva and (not r.desbloqueo or floor(G.tFin) % 2 == 0) then   -- NUEVO
            textoCentro("ARMA NUEVA: " .. r.armaNueva .. "! (L1/R1)", 124, 1, C.cian)
        elseif r.desbloqueo then textoCentro("MODO SIN FIN DESBLOQUEADO!", 124, 1, C.rosa)
        elseif r.nueva and r.antes > 0 then textoCentro("MAS ESTRELLAS QUE ANTES!", 124, 1, C.rosa) end
    end
    local ops = M.opsResultado()
    listaOpciones(ops, 134, G.menu, 60, 10)
    -- (antes) pieBotones({"A", "ELEGIR"}, 178)
    pieBotones(Dib.PIE_ELEGIR, 178)   -- (2.0)
end

function Dib.gameover()
    fondoMenu(N.mundo, 0.7)
    textoCentroSombra("SIN VIDAS", 40, C.rojo, 3)
    lote:clear()
    spr(Arte.robot[save.pintura].salto, 86, 66, floor(tiempo * 2) % 2 == 0, 0.7, 0.7, 0.8, 1, 2)
    Arte.ponerGorro(86, 66, floor(tiempo * 2) % 2 == 0, 2)   -- (2.0) GORRO
    lg.setColor(1, 1, 1, 1); lg.draw(lote)
    textoCentro("NO PASA NADA, TE DAMOS 3 VIDAS", 104, 1, C.blanco)
    panel(50, 118, 100, 32, C.gris)
    -- (antes) listaOpciones({"REINTENTAR", "MAPA"}, 124, G.menu, 62, 12)
    listaOpciones(Dib.OPS_GAMEOVER, 124, G.menu, 62, 12)   -- (2.0)
    -- (antes) pieBotones({"A", "ELEGIR"}, 170)
    pieBotones(Dib.PIE_ELEGIR, 170)   -- (2.0)
end

function Dib.fin()
    fondoMenu(6, 0.3)
    textoArcoiris("FELICIDADES!", 26, 2, true)
    -- (antes) textoCentro("ASPIRABOT LIMPIO LOS 6 MUNDOS", 52, 1, C.blanco)
    textoCentro("ASPIRABOT LIMPIO LOS " .. #MUNDOS .. " MUNDOS", 52, 1, C.blanco)
    lote:clear()
    -- (antes) for i = 1, 6 do sprCentro(Arte.jefe[i][floor(tiempo * 2 + i) % 2 + 1], 20 + (i - 1) * 32, 90 + sin(tiempo * 2 + i) * 3, 1, 1, 1, 1, 0.75) end
    for i = 1, #JEFES do sprCentro(Arte.jefe[i][floor(tiempo * 2 + i) % 2 + 1], 19 + (i - 1) * 27, 90 + sin(tiempo * 2 + i) * 3, 1, 1, 1, 1, 0.62) end
    spr(Arte.robot[save.pintura].idle, 86, 116, false, 1, 1, 1, 1, 2)
    Arte.ponerGorro(86, 116, false, 2)   -- (2.0) GORRO
    lg.setColor(1, 1, 1, 1); lg.draw(lote)
    textoCentro(numTxt("finE", totalEstrellas(), "ESTRELLAS ") .. "/" .. (TOTAL_ETAPAS * 3), 150, 1, C.amarillo)
    textoCentro("UN JUEGO ORIGINAL DE MAXIMOTO GAMES", 162, 1, C.cian)
    -- (antes) pieBotones({"A", "CONTINUAR"}, 182)
    pieBotones(Dib.PIE_CONTINUAR, 182)   -- (2.0)
end

local function dibujarAviso()
    local a = G.aviso
    if not a then return end
    local w = textoAncho(a.txt) + 10
    local x = floor((W - w) / 2)
    -- (antes) local y = ({juego = 30, taller = 125, ajustes = 152})[G.estado] or 92
    local y = Dib.AVISO_Y[G.estado] or 92   -- (2.0)
    lg.setColor(0, 0, 0, 0.8); lg.rectangle("fill", x, y, w, 11)
    color(a.col); lg.rectangle("line", x + 0.5, y + 0.5, w - 1, 10)
    texto(a.txt, x + 5, y + 3, 1, a.col)
end

-- =====================================================================
-- (3.0) ACTUALIZACION 3.0: DOOMSDAY "LA SUPER MUGRE", HORA DORADA y textos sin basura
-- (todo va dentro de la tabla V3: el archivo ya casi llega al limite de 200 locales)
-- =====================================================================
do
V3.CUENTA = 50          -- segundos de la cuenta regresiva del DOOMSDAY
V3.banner, V3.gano, V3.premio, V3.tallerVer = 0, false, 0, 0
V3.mt = {x = 0, y = 0, w = 36, h = 26, hp = 1, hpMax = 1, inv = 0, dir = 1, tDisp = 0, tMin = 0, chupa = 0, est = "baja", t = 0}
V3.polvo = {}            -- motas de la tormenta de polvo (se hacen una sola vez, con tope)
for k = 1, 50 do V3.polvo[k] = {x = T + rnd() * (W - 2 * T), y = OY + rnd() * (PISO - OY), v = 40 + rnd() * 60, f = rnd() * 6} end
V3.cache, V3.filas = {}, {}

-- texto armado con varias piezas; solo se vuelve a armar cuando cambia "v" (sin basura cada cuadro)
function V3.cad(clave, v, a, b, c, d, e)
    local k = V3.cache[clave]
    if not k then k = {}; V3.cache[clave] = k end
    if k.v ~= v or not k.s then
        k.v = v
        k.s = tostring(a or "") .. tostring(b or "") .. tostring(c or "") .. tostring(d or "") .. tostring(e or "")
    end
    return k.s
end

-- filas del taller: se arman solo cuando cambia la pestana o se compra algo
function V3.info(tab, i)
    local f = V3.filas[i]
    if not f then f = {}; V3.filas[i] = f end
    if f.ver ~= V3.tallerVer or f.tab ~= tab then
        f.ver, f.tab = V3.tallerVer, tab
        f.nombre, f.nivel, f.precio, f.desc = tallerInfo(tab, i)
        f.ptxt = f.precio and ("$" .. f.precio) or ((tab >= 3 or f.nivel == "BLOQUEADO") and "" or "MAX")
    end
    return f.nombre, f.nivel, f.precio, f.desc, f.ptxt
end

-- ------------------------------------------------------------------ DOOMSDAY
--[[ (antes) DOOMSDAY de la primera version 3.0 (solo la montana)
function V3.empezar()
    V3.pend = nil
    V3.doom = {fase = "aviso", t = 0, cuenta = V3.CUENTA, sirena = 0, beep = 0}
    local mt = V3.mt
    mt.hpMax = max(12, floor((26 + 2 * (N.mundo - 1)) * dif().jefeHp + 0.5))
    mt.hp = mt.hpMax
    mt.w, mt.h = 46, 32   -- montana GIGANTE (el robot mide 12)
    -- cae del lado contrario a donde estas (es justo)
    mt.x = (j.x + j.w / 2 < W / 2) and (W - T - mt.w - 6) or (T + 6)
    mt.y = OY + 2   -- aparece arriba del cuarto (no encima del marcador) y cae
    mt.dir = (mt.x > W / 2) and -1 or 1
    mt.est, mt.t, mt.inv, mt.chupa, mt.tDisp, mt.tMin = "baja", 0, 0, 0, 2.5, 1.5
    G.temblor = 0.6
    sonar(SFX.sirena)
end

function V3.danar(n)
    local d, mt = V3.doom, V3.mt
    if not d or d.fase ~= "pelea" or mt.est == "baja" or n <= 0 then return end
    mt.hp = mt.hp - n
    mt.inv = 0.3
    explosion(mt.x + mt.w / 2, mt.y + mt.h / 2, 6 + n * 2, C.gris, 70)
    flotar(numTxt("dj" .. n, n, "-"), mt.x + mt.w / 2 - 4, mt.y - 6, C.rojo)
    sonar(SFX.jefeGolpe)
    puntos(100 * n, nil)
    if mt.hp <= 0 then V3.ganar() end
end

-- algo (bola, cohete...) toca la montana: le pega y regresa true
function V3.golpe(o, n)
    local d, mt = V3.doom, V3.mt
    if not d or d.fase ~= "pelea" or mt.est == "baja" then return false end
    if not toca(o, mt) then return false end
    if mt.inv <= 0 then V3.danar(n) end
    return true
end

function V3.golpeArea(cx, cy, r, n)
    local d, mt = V3.doom, V3.mt
    if not d or d.fase ~= "pelea" or mt.est == "baja" then return end
    local dx, dy = mt.x + mt.w / 2 - cx, mt.y + mt.h / 2 - cy
    if dx * dx + dy * dy < r * r then V3.danar(n) end
end

function V3.ganar()
    local d, mt = V3.doom, V3.mt
    mt.hp = 0; d.fase = "fin"; mt.est = "muere"; mt.t = 0
    G.temblor = 0.8; G.flash = 0.4
    sonar(SFX.boom); sonar(SFX.premioDoom)
    explosion(mt.x + mt.w / 2, mt.y + mt.h / 2, 50, C.amarillo, 140)
    -- PREMIO GRANDE: muchas monedas, una vida y el gorro DOOMSDAY
    local premio = 200 + 50 * N.mundo
    save.monedas = min(999999, save.monedas + premio)
    G.monedasEtapa = (G.monedasEtapa or 0) + premio
    if G.sinFin then G.vidasSF = (G.vidasSF or 0) + 1 else save.vidas = min(9, save.vidas + 1) end
    save.doomsday = (save.doomsday or 0) + 1
    V3.gorroNuevo = false
    for i, g in ipairs(Arte.GORROS) do
        if g.doom and not save.gorros[i] then save.gorros[i] = true; V3.gorroNuevo = true end
    end
    for k = 1, 14 do soltarItem("moneda", 1, mt.x + mt.w / 2 - 3, mt.y + 4, (rnd() - 0.5) * 170, -120 - rnd() * 90) end
    puntos(10000, mt.x + 2, mt.y)
    V3.banner, V3.gano, V3.premio = 4.5, true, premio
    guardar()
end

function V3.actualizar(dt)
    if V3.banner > 0 then V3.banner = V3.banner - dt end
    if G.fase ~= "jugando" then return end
    -- HORA DORADA: un rato en que cada enemigo suelta monedas de mas
    if V3.hdPend then
        V3.hdPend = V3.hdPend - dt
        if V3.hdPend <= 0 then
            V3.hdPend = nil; V3.hd = 15
            avisar("HORA DORADA! MAS MONEDAS", C.amarillo, 2.2)
            sonar(SFX.dorada)
        end
    end
    if V3.hd > 0 then V3.hd = max(0, V3.hd - dt) end
    if V3.pend then
        V3.pend = V3.pend - dt
        if V3.pend <= 0 then V3.empezar() end
        return
    end
    local d = V3.doom
    if not d then return end
    d.t = d.t + dt
    for k = 1, #V3.polvo do
        local p = V3.polvo[k]
        p.x = p.x + p.v * dt; p.f = p.f + dt
        if p.x > W - T then p.x = T; p.y = OY + rnd() * (PISO - OY) end
    end
    local mt = V3.mt
    if d.fase == "aviso" then
        if floor(d.t * 10) % 3 == 0 then G.temblor = max(G.temblor, 0.05) end
        d.sirena = d.sirena + dt
        if d.sirena > 1.25 then d.sirena = 0; sonar(SFX.sirena) end
        if d.t > 3 then d.fase = "pelea"; d.t = 0; avisar("ASPIRA LA MONTANA DE BASURA!", C.naranja, 2.5) end
        return
    end
    if d.fase == "fin" then   -- salida: explota (ganaste) o se va volando (se acabo el tiempo)
        mt.t = mt.t + dt
        if mt.est == "huye" then mt.y = mt.y - 70 * dt
        elseif rnd() < 0.5 then explosion(mt.x + rnd() * mt.w, mt.y + rnd() * mt.h, 5, (rnd() < 0.5) and C.naranja or C.gris, 70) end
        if mt.t > 1.6 then V3.doom = nil end
        return
    end
    -- pelea con cuenta regresiva
    d.cuenta = d.cuenta - dt
    if d.cuenta <= 10 then
        d.beep = d.beep - dt
        if d.beep <= 0 then d.beep = 1; sonar(SFX.menu) end
    end
    mt.t = mt.t + dt
    mt.inv = max(0, mt.inv - dt)
    if mt.est == "baja" then
        mt.y = mt.y + 90 * dt
        if mt.y >= PISO - mt.h then
            mt.y = PISO - mt.h; mt.est = "camina"
            G.temblor = 0.4; sonar(SFX.boom)
            explosion(mt.x + mt.w / 2, PISO - 1, 16, C.gris, 70)
        end
    else
        local vel = (d.cuenta < 15) and 22 or 14
        if j.reloj > 0 then vel = vel * 0.5 end
        mt.x = mt.x + mt.dir * vel * dt
        if mt.x < T then mt.x = T; mt.dir = 1 end
        if mt.x + mt.w > W - T then mt.x = W - T - mt.w; mt.dir = -1 end
        -- avienta latas que ruedan
        mt.tDisp = mt.tDisp - dt
        if mt.tDisp <= 0 then
            mt.tDisp = (d.cuenta < 15) and 2.4 or 3.4
            local hj = (j.x > mt.x + mt.w / 2) and 1 or -1
            bala("lata", mt.x + mt.w / 2 - 3, PISO - 8, hj * 70, -60, 0, true)
            sonar(SFX.disparo)
        end
        -- suelta PELUSAS (asi siempre tienes que aspirar para hacer bolas)
        mt.tMin = mt.tMin - dt
        if mt.tMin <= 0 then
            mt.tMin = 3.5
            local vivos = 0
            for k = 1, #enemigos do if not enemigos[k].muerto then vivos = vivos + 1 end end
            if vivos < 4 then nuevoEnemigo("pelusa", mt.x + mt.w / 2 - 5, mt.y - 12) end
        end
        -- aspirar la montana tambien la hace chiquita
        if j.aspirando and enHaz(mt.x + mt.w / 2, mt.y + mt.h / 2, mt.h / 2) then
            mt.chupa = mt.chupa + dt * (1 + 0.25 * (save.motor - 1)) * ((j.mega > 0) and 2.2 or 1) * ((j.turbo > 0) and 1.5 or 1)
            if rnd() < 0.5 then
                local p = particula(mt.x + rnd() * mt.w, mt.y + rnd() * mt.h, 0, 0, 0.35, C.gris, 0, 1)
                if p then local nx, ny = boquilla(); p.haciaX, p.haciaY = nx, ny end
            end
            if mt.chupa >= 0.6 then mt.chupa = 0; V3.danar(1) end
        end
        if toca(mt, j) then
            if j.estrella > 0 then if mt.inv <= 0 then V3.danar(1) end else herir() end
        end
    end
    if d.fase == "pelea" and d.cuenta <= 0 then
        d.fase = "fin"; mt.est = "huye"; mt.t = 0
        avisar("LA SUPER MUGRE SE ESCAPO!", C.gris, 2.5)
    end
end

]]
-- (3.0) DOOMSDAY con EL REY DEL FIN:
--  escena de cine (el rey habla) -> 50 s contra la montana de basura -> la basura se
--  transforma en EL REY DEL FIN (jefe final, se le gana aspirandolo) -> escena de cine del final.
V3.INTRO, V3.FINAL, V3.TREY = 4.5, 3.5, 30
V3.cris = {}            -- cristales de DOOMSITA que suben (con tope)
for k = 1, 6 do V3.cris[k] = {on = false, x = 0, y = 0, t = 0} end

function V3.cine() local d = V3.doom; return d ~= nil and (d.fase == "aviso" or d.fase == "final") end

function V3.empezar()
    V3.pend = nil
    V3.doom = {fase = "aviso", t = 0, cuenta = V3.CUENTA, sirena = 0, beep = 0}
    G.aviso = nil
    local mt = V3.mt
    mt.hpMax = max(12, floor((26 + 2 * (N.mundo - 1)) * dif().jefeHp + 0.5))
    mt.hp = mt.hpMax
    mt.w, mt.h = 46, 32   -- montana GIGANTE (el robot mide 12)
    -- cae del lado contrario a donde estas (es justo)
    mt.x = (j.x + j.w / 2 < W / 2) and (W - T - mt.w - 6) or (T + 6)
    mt.y = OY + 2
    mt.dir = (mt.x > W / 2) and -1 or 1
    mt.est, mt.t, mt.inv, mt.chupa, mt.tDisp, mt.tMin = "baja", 0, 0, 0, 2.5, 1.5
    G.temblor = 0.6
    sonar(SFX.sirena)
end

-- DOOMSITA: cristal rojo y morado del evento
function V3.darDoomsita(n, x, y)
    save.doomsita = (save.doomsita or 0) + n
    for _, c in ipairs(V3.cris) do if not c.on then c.on, c.x, c.y, c.t = true, x, y, 1.2; break end end
    if V3.banner <= 0 then flotar(V3.cad("ds" .. n, n, "+", n, " DOOMSITA"), x - 14, y - 8, C.morado) end   -- (3.0) no tapa el letrero grande
    sonar(SFX.moneda or SFX.compra)
end

function V3.danar(n)
    local d, mt = V3.doom, V3.mt
    if not d or (d.fase ~= "pelea" and d.fase ~= "rey") or mt.est == "baja" or n <= 0 then return end
    mt.hp = mt.hp - n
    mt.inv = 0.3
    explosion(mt.x + mt.w / 2, mt.y + mt.h / 2, 6 + n * 2, (d.fase == "rey") and C.azul or C.gris, 70)
    flotar(numTxt("dj" .. n, n, "-"), mt.x + mt.w / 2 - 4, mt.y - 6, C.rojo)
    sonar(SFX.jefeGolpe)
    puntos(100 * n, nil)
    if rnd() < ((d.fase == "rey") and 0.3 or 0.2) then V3.darDoomsita(1, mt.x + mt.w / 2, mt.y) end
    if mt.hp <= 0 then
        if d.fase == "pelea" then V3.transformar() else V3.alFinal("rey") end
    end
end

function V3.pegable()
    local d, mt = V3.doom, V3.mt
    return d and (d.fase == "pelea" or d.fase == "rey") and mt.est ~= "baja"
end
-- algo (bola, cohete...) toca la montana o al rey: le pega y regresa true
function V3.golpe(o, n)
    local mt = V3.mt
    if not V3.pegable() then return false end
    if not toca(o, mt) then return false end
    if mt.inv <= 0 then V3.danar(n) end
    return true
end
function V3.golpeArea(cx, cy, r, n)
    local mt = V3.mt
    if not V3.pegable() then return end
    local dx, dy = mt.x + mt.w / 2 - cx, mt.y + mt.h / 2 - cy
    if dx * dx + dy * dy < r * r then V3.danar(n) end
end

-- la basura se transforma en EL REY DEL FIN
function V3.transformar()
    local d, mt = V3.doom, V3.mt
    d.fase, d.t = "trans", 0
    mt.est, mt.t, mt.inv = "trans", 0, 0
    G.temblor = 0.8
    sonar(SFX.sirena)
    explosion(mt.x + mt.w / 2, mt.y + mt.h / 2, 30, C.gris, 100)
    avisar("LA BASURA SE TRANSFORMA... EN EL REY DEL FIN!", C.morado, 2.5)
end

function V3.alFinal(res)
    local d = V3.doom
    d.fase, d.res, d.t = "final", res, 0
    G.temblor = 1
    G.aviso = nil   -- que ningun letrero tape la escena de cine
    sonar(SFX.boom)
end

function V3.ganar(rey)
    G.temblor = 0.6; G.flash = 0.4
    sonar(SFX.premioDoom)
    -- PREMIO GRANDE: monedas, una vida, DOOMSITA y el gorro DOOMSDAY (si le ganas al rey: el doble)
    local premio = 200 + 50 * N.mundo
    if rey then premio = premio * 2 end
    save.monedas = min(999999, save.monedas + premio)
    G.monedasEtapa = (G.monedasEtapa or 0) + premio
    if G.sinFin then G.vidasSF = (G.vidasSF or 0) + 1 else save.vidas = min(9, save.vidas + 1) end
    save.doomsday = (save.doomsday or 0) + 1
    local ds = rey and 5 or 3
    save.doomsita = (save.doomsita or 0) + ds
    if rey then save.reyes = (save.reyes or 0) + 1 end
    V3.gorroNuevo = false
    for i, g in ipairs(Arte.GORROS) do
        if g.doom and not save.gorros[i] then save.gorros[i] = true; V3.gorroNuevo = true end
    end
    for k = 1, 14 do soltarItem("moneda", 1, W / 2 - 3, OY + 40, (rnd() - 0.5) * 170, -120 - rnd() * 90) end
    puntos(rey and 20000 or 10000, W / 2 - 10, OY + 30)
    V3.banner, V3.gano, V3.premio, V3.dsGanada = 4.5, rey and "rey" or true, premio, ds
    V3.doom = nil
    V3.tallerVer = (V3.tallerVer or 0) + 1
    guardar()
end

function V3.actualizar(dt)
    if V3.banner > 0 then V3.banner = V3.banner - dt end
    for _, c in ipairs(V3.cris) do
        if c.on then c.t = c.t - dt; c.y = c.y - 25 * dt; if c.t <= 0 then c.on = false end end
    end
    if G.fase ~= "jugando" then return end
    -- HORA DORADA: un rato en que cada enemigo suelta monedas de mas
    if V3.hdPend then
        V3.hdPend = V3.hdPend - dt
        if V3.hdPend <= 0 then
            V3.hdPend = nil; V3.hd = 15
            avisar("HORA DORADA! MAS MONEDAS", C.amarillo, 2.2)
            sonar(SFX.dorada)
        end
    end
    if V3.hd > 0 then V3.hd = max(0, V3.hd - dt) end
    if V3.pend then
        V3.pend = V3.pend - dt
        if V3.pend <= 0 then V3.empezar() end
        return
    end
    local d = V3.doom
    if not d then return end
    d.t = d.t + dt
    for k = 1, #V3.polvo do
        local p = V3.polvo[k]
        p.x = p.x + p.v * dt; p.f = p.f + dt
        if p.x > W - T then p.x = T; p.y = OY + rnd() * (PISO - OY) end
    end
    local mt = V3.mt
    if d.fase == "aviso" then   -- escena de cine: el REY DEL FIN anuncia el DOOMSDAY
        G.temblor = max(G.temblor, 0.05)
        d.sirena = d.sirena + dt
        if d.sirena > 1.25 then d.sirena = 0; sonar(SFX.sirena) end
        if d.t > V3.INTRO then d.fase = "pelea"; d.t = 0; avisar("ASPIRA LA MONTANA DE BASURA!", C.naranja, 2.5) end
        return
    end
    if d.fase == "final" then   -- escena de cine del final
        G.temblor = max(G.temblor, 0.05)
        if d.t > V3.FINAL then V3.ganar(d.res == "rey") end
        return
    end
    mt.t = mt.t + dt
    mt.inv = max(0, mt.inv - dt)
    if d.fase == "trans" then
        if rnd() < 0.5 then explosion(mt.x + rnd() * mt.w, mt.y + rnd() * mt.h, 3, (rnd() < 0.5) and C.azul or C.gris, 60) end
        if d.t > 1.8 then
            local cx = mt.x + mt.w / 2
            mt.hpMax = max(10, floor((16 + 2 * (N.mundo - 1)) * dif().jefeHp + 0.5))
            mt.hp = mt.hpMax
            mt.w, mt.h = 30, 40
            mt.x = max(T, min(W - T - mt.w, cx - mt.w / 2))
            mt.y = PISO - mt.h - 8
            mt.est, mt.t, mt.inv, mt.tDisp, mt.tMin, mt.chupa = "flota", 0, 0, 1.5, 2, 0
            d.fase, d.t, d.cuenta = "rey", 0, V3.TREY
            G.temblor = 0.5; sonar(SFX.boom)
            avisar("EL REY DEL FIN! ASPIRALO!", C.azul, 2)
        end
        return
    end
    -- cuenta regresiva (montana o rey)
    d.cuenta = d.cuenta - dt
    if d.cuenta <= 10 then
        d.beep = d.beep - dt
        if d.beep <= 0 then d.beep = 1; sonar(SFX.menu) end
    end
    if mt.est == "baja" then
        mt.y = mt.y + 90 * dt
        if mt.y >= PISO - mt.h then
            mt.y = PISO - mt.h; mt.est = "camina"
            G.temblor = 0.4; sonar(SFX.boom)
            explosion(mt.x + mt.w / 2, PISO - 1, 16, C.gris, 70)
        end
    else
        local rey = d.fase == "rey"
        local vel = rey and 24 or ((d.cuenta < 15) and 22 or 14)
        if j.reloj > 0 then vel = vel * 0.5 end
        mt.x = mt.x + mt.dir * vel * dt
        if mt.x < T then mt.x = T; mt.dir = 1 end
        if mt.x + mt.w > W - T then mt.x = W - T - mt.w; mt.dir = -1 end
        if rey then mt.y = PISO - mt.h - 8 + floor(sin(mt.t * 3) * 4) end   -- el rey flota
        -- avienta latas que ruedan
        mt.tDisp = mt.tDisp - dt
        if mt.tDisp <= 0 then
            mt.tDisp = rey and 2 or ((d.cuenta < 15) and 2.4 or 3.4)
            local hj = (j.x > mt.x + mt.w / 2) and 1 or -1
            bala("lata", mt.x + mt.w / 2 - 3, PISO - 8, hj * (rey and 80 or 70), -60, 0, true)
            sonar(SFX.disparo)
        end
        -- suelta PELUSAS (asi siempre tienes que aspirar para hacer bolas)
        mt.tMin = mt.tMin - dt
        if mt.tMin <= 0 then
            mt.tMin = 3.5
            local vivos = 0
            for k = 1, #enemigos do if not enemigos[k].muerto then vivos = vivos + 1 end end
            if vivos < 4 then nuevoEnemigo("pelusa", mt.x + mt.w / 2 - 5, mt.y - 12) end
        end
        -- aspirarlo le quita vida
        if j.aspirando and enHaz(mt.x + mt.w / 2, mt.y + mt.h / 2, mt.h / 2) then
            mt.chupa = mt.chupa + dt * (1 + 0.25 * (save.motor - 1)) * ((j.mega > 0) and 2.2 or 1) * ((j.turbo > 0) and 1.5 or 1)
            if rnd() < 0.5 then
                local p = particula(mt.x + rnd() * mt.w, mt.y + rnd() * mt.h, 0, 0, 0.35, rey and C.azul or C.gris, 0, 1)
                if p then local nx, ny = boquilla(); p.haciaX, p.haciaY = nx, ny end
            end
            if mt.chupa >= 0.6 then mt.chupa = 0; V3.danar(1) end
        end
        if V3.doom and toca(mt, j) then
            if j.estrella > 0 then if mt.inv <= 0 then V3.danar(1) end else herir() end
        end
    end
    d = V3.doom
    if d and d.fase == "pelea" and d.cuenta <= 0 then V3.transformar()
    elseif d and d.fase == "rey" and d.cuenta <= 0 then V3.alFinal("huye") end
end

-- la MONTANA DE BASURA, hecha con rectangulos (se encoge cuando la aspiras)
V3.CAPAS = {{0.45, 0.36, 0.25}, {0.56, 0.52, 0.46}, {0.4, 0.33, 0.24}, {0.5, 0.45, 0.38}, {0.42, 0.36, 0.3}, {0.52, 0.47, 0.4}}
function V3.dibujarMontana()
    local mt = V3.mt
    local sz = 0.6 + 0.4 * max(0, mt.hp) / mt.hpMax
    local w2, h2 = mt.w * sz, mt.h * sz
    local cx, pie = mt.x + mt.w / 2, mt.y + mt.h
    local br = (mt.inv > 0 and floor(mt.inv * 30) % 2 == 0) and 1.6 or 1
    local bam = floor(sin(tiempo * 5) * 1.2)
    if mt.est == "baja" then pixel(cx - 14, PISO - 2, 28, 2, 0, 0, 0, 0.35) end   -- sombra
    local alto = h2 / 6
    for i = 0, 5 do
        local c = V3.CAPAS[i + 1]
        local ww = w2 * (1 - i * 0.14)
        pixel(cx - ww / 2 + ((i % 2 == 0) and 0 or bam), pie - (i + 1) * alto, ww, alto + 1, min(1, c[1] * br), min(1, c[2] * br), min(1, c[3] * br), 1)
    end
    -- basurita pegada: lata, platano, botella, caja
    pixel(cx - w2 * 0.38, pie - alto * 1.6, 3, 4, 0.95, 0.27, 0.3, 1)
    pixel(cx + w2 * 0.22, pie - alto * 1.3, 5, 2, 1, 0.9, 0.3, 1)
    pixel(cx + w2 * 0.05, pie - alto * 4.6, 2, 5, 0.32, 0.58, 1, 1)
    pixel(cx - w2 * 0.2, pie - alto * 3.2, 4, 3, 0.48, 0.9, 0.35, 1)
    -- cara: ojos que te miran, cejas enojadas y boca
    local ey = pie - alto * 3.6
    local mira = (j.x + j.w / 2 > cx) and 1 or 0
    for lado = -1, 1, 2 do
        local ex = cx + lado * 5 - 2
        pixel(ex, ey, 4, 3, 1, 1, 1, 1)
        pixel(ex + 1 + mira, ey + 1, 2, 2, 0.08, 0.07, 0.12, 1)
        pixel(ex + ((lado < 0) and 0 or 1), ey - 2 + ((lado < 0) and 0 or 0), 3, 1, 0.08, 0.07, 0.12, 1)
    end
    pixel(cx - 4, ey + 5, 8, 2, 0.2, 0.1, 0.1, 1)
    -- moscas dando vueltas
    for k = 0, 2 do
        local a = tiempo * 4 + k * 2.1
        pixel(cx + cos(a) * (w2 * 0.4), pie - h2 - 4 + sin(a * 1.7) * 3, 1, 1, 0.08, 0.07, 0.12, 1)
    end
end

--[[ (antes) dibujo de la primera version 3.0
function V3.dibujar()
    local d = V3.doom
    local hay = V3.hd > 0 or d ~= nil
    if hay then
        lote:clear()
        if V3.hd > 0 then   -- marco dorado de la HORA DORADA
            local a = 0.45 + sin(tiempo * 6) * 0.2
            pixel(T, OY, W - 2 * T, 2, 1, 0.85, 0.2, a); pixel(T, PISO - 2, W - 2 * T, 2, 1, 0.85, 0.2, a)
            pixel(T, OY, 2, PISO - OY, 1, 0.85, 0.2, a); pixel(W - T - 2, OY, 2, PISO - OY, 1, 0.85, 0.2, a)
        end
        if d then
            -- tormenta de polvo: tinte cafe y motas que vuelan
            pixel(T, OY, W - 2 * T, PISO - OY, 0.55, 0.42, 0.25, 0.2)
            for k = 1, #V3.polvo do
                local p = V3.polvo[k]
                pixel(p.x, p.y + sin(p.f * 3) * 2, (k % 3 == 0) and 4 or 3, 1, 0.62, 0.47, 0.3, 0.9)
            end
            if d.fase ~= "aviso" then V3.dibujarMontana() end
            if d.fase ~= "fin" then   -- marco rojo que late
                local a = 0.35 + sin(tiempo * 8) * 0.25
                pixel(T, OY, W - 2 * T, 2, 1, 0.15, 0.15, a); pixel(T, PISO - 2, W - 2 * T, 2, 1, 0.15, 0.15, a)
                pixel(T, OY, 2, PISO - OY, 1, 0.15, 0.15, a); pixel(W - T - 2, OY, 2, PISO - OY, 1, 0.15, 0.15, a)
            end
            if d.fase == "pelea" and V3.mt.est ~= "baja" then   -- barra de vida de la montana
                pixel(50, 18, 100, 4, 0.1, 0.05, 0.1, 0.9)
                pixel(51, 19, floor(98 * max(0, V3.mt.hp) / V3.mt.hpMax), 2, 0.75, 0.55, 0.3, 1)
            end
        end
        lg.setColor(1, 1, 1, 1)
        lg.draw(lote)
    end
    if d then
        if d.fase == "aviso" then
            if floor(d.t * 6) % 2 == 0 then lg.setColor(1, 0, 0, 0.28); lg.rectangle("fill", 0, 0, W, H) end
            textoCentroSombra("!! DOOMSDAY !!", 58, C.rojo, 2)
            textoCentroSombra("LA SUPER MUGRE", 78, C.naranja, 1)
            textoCentroSombra("TORMENTA DE POLVO Y BASURA!", 90, C.blanco, 1)
            textoCentroSombra(V3.cad("doomA", V3.CUENTA, "ASPIRA TODO EN ", V3.CUENTA, " SEGUNDOS"), 100, C.amarillo, 1)
        elseif d.fase == "pelea" then
            textoCentro("LA SUPER MUGRE", 24, 1, C.naranja, 0.9)
            local s = max(0, math.ceil(d.cuenta))
            local col = (d.cuenta <= 10 and floor(tiempo * 4) % 2 == 0) and C.amarillo or C.rojo
            textoSombra(numTxt("doomC", s), T + 2, 20, col, 2)
        end
    end
    if V3.banner > 0 and V3.gano then
        textoArcoiris("SOBREVIVISTE", 52, 2, true)
        textoArcoiris("AL DOOMSDAY!", 68, 2, true)
        textoCentroSombra(V3.cad("premD", V3.premio, "+", V3.premio, " MONEDAS  +1 VIDA"), 88, C.amarillo, 1)
        if V3.gorroNuevo then textoCentroSombra("GORRO DOOMSDAY NUEVO! (TALLER)", 98, C.rojo, 1) end
    end
end

]]
-- (3.0) EL REY DEL FIN: robot rey con TRAJE AZUL (armadura), detalles de metal, corona dorada
-- de picos y ojos rojos. Hecho con rectangulos (va al lote). x = centro, y = punta de la corona.
function V3.dibujarRey(x, y, s, golpe)
    local ar, ag, ab = 0.2, 0.38, 0.85
    if golpe then ar, ag, ab = 1, 1, 1 end
    local f = 2 + floor(abs(sin(tiempo * 20)) * 3)
    pixel(x - 9 * s, y + 35 * s, 4 * s, f * s, 1, 0.6, 0.2, 0.85); pixel(x + 5 * s, y + 35 * s, 4 * s, f * s, 1, 0.6, 0.2, 0.85)
    pixel(x - 8 * s, y + 35 * s, 2 * s, (f - 1) * s, 1, 0.9, 0.3, 1); pixel(x + 6 * s, y + 35 * s, 2 * s, (f - 1) * s, 1, 0.9, 0.3, 1)
    -- cuerpo, brazos y hombreras
    pixel(x - 15 * s, y + 17 * s, 30 * s, 18 * s, ar, ag, ab, 1)
    pixel(x - 20 * s, y + 18 * s, 5 * s, 13 * s, 0.1, 0.17, 0.45, 1); pixel(x + 15 * s, y + 18 * s, 5 * s, 13 * s, 0.1, 0.17, 0.45, 1)
    pixel(x - 21 * s, y + 16 * s, 7 * s, 4 * s, 0.72, 0.76, 0.86, 1); pixel(x + 14 * s, y + 16 * s, 7 * s, 4 * s, 0.72, 0.76, 0.86, 1)
    -- pechera de metal con el escudo del rey
    pixel(x - 11 * s, y + 20 * s, 22 * s, 11 * s, 0.72, 0.76, 0.86, 1)
    pixel(x - 11 * s, y + 25 * s, 22 * s, s, 0.1, 0.17, 0.45, 1)
    pixel(x - 3 * s, y + 22 * s, 6 * s, 6 * s, 1, 0.9, 0.3, 1)
    pixel(x - s, y + 24 * s, 2 * s, 2 * s, 0.95, 0.27, 0.3, 1)
    -- cabeza y visor
    pixel(x - 11 * s, y + 3 * s, 22 * s, 14 * s, ar, ag, ab, 1)
    pixel(x - 9 * s, y + 7 * s, 18 * s, 7 * s, 0.1, 0.17, 0.45, 1)
    -- ojos rojos que brillan
    local b = 0.35 + 0.3 * abs(sin(tiempo * 6))
    pixel(x - 8 * s, y + 8 * s, 6 * s, 5 * s, 1, 0.2, 0.2, b); pixel(x + 2 * s, y + 8 * s, 6 * s, 5 * s, 1, 0.2, 0.2, b)
    pixel(x - 7 * s, y + 9 * s, 4 * s, 3 * s, 0.95, 0.27, 0.3, 1); pixel(x + 3 * s, y + 9 * s, 4 * s, 3 * s, 0.95, 0.27, 0.3, 1)
    pixel(x - 7 * s, y + 9 * s, s, s, 1, 1, 1, 1); pixel(x + 3 * s, y + 9 * s, s, s, 1, 1, 1, 1)
    for k = -3, 3, 2 do pixel(x + k * 2 * s, y + 15 * s, s, s, 0.55, 0.55, 0.65, 1) end
    -- corona dorada de picos
    pixel(x - 11 * s, y, 22 * s, 4 * s, 1, 0.9, 0.3, 1)
    for k = 0, 4 do
        local h = (k % 2 == 0) and 5 or 3
        pixel(x - 11 * s + k * 5 * s, y - h * s, 2 * s, h * s, 1, 0.9, 0.3, 1)
    end
    pixel(x - s, y + s, 2 * s, 2 * s, 0.95, 0.27, 0.3, 1)
    pixel(x - 7 * s, y + s, s, s, 0.5, 0.95, 1, 1); pixel(x + 6 * s, y + s, s, s, 0.5, 0.95, 1, 1)
end

-- DOOMSITA (cristal rojo y morado que brilla)
function V3.cristal(x, y)
    local b = 0.75 + 0.25 * sin(tiempo * 6 + x)
    pixel(x - 1, y - 3, 2, 1, 0.75 * b, 0.55 * b, 1 * b, 1)
    pixel(x - 2, y - 2, 4, 1, 0.75 * b, 0.4 * b, 0.9 * b, 1)
    pixel(x - 3, y - 1, 6, 2, 0.95 * b, 0.27 * b, 0.3 * b, 1)
    pixel(x - 2, y + 1, 4, 1, 0.6 * b, 0.2 * b, 0.5 * b, 1)
    pixel(x - 1, y + 2, 2, 1, 0.45 * b, 0.3 * b, 0.72 * b, 1)
    pixel(x - 1, y - 1, 1, 1, 1, 1, 1, 1)
end

function V3.dibujar()
    local d = V3.doom
    local cris = false
    for _, c in ipairs(V3.cris) do if c.on then cris = true end end
    local hay = V3.hd > 0 or d ~= nil or cris
    local mt = V3.mt
    if hay then
        lote:clear()
        if V3.hd > 0 then   -- marco dorado de la HORA DORADA
            local a = 0.45 + sin(tiempo * 6) * 0.2
            pixel(T, OY, W - 2 * T, 2, 1, 0.85, 0.2, a); pixel(T, PISO - 2, W - 2 * T, 2, 1, 0.85, 0.2, a)
            pixel(T, OY, 2, PISO - OY, 1, 0.85, 0.2, a); pixel(W - T - 2, OY, 2, PISO - OY, 1, 0.85, 0.2, a)
        end
        if d and not V3.cine() then
            -- tormenta de polvo: tinte cafe y motas que vuelan
            pixel(T, OY, W - 2 * T, PISO - OY, 0.55, 0.42, 0.25, 0.2)
            for k = 1, #V3.polvo do
                local p = V3.polvo[k]
                pixel(p.x, p.y + sin(p.f * 3) * 2, (k % 3 == 0) and 4 or 3, 1, 0.62, 0.47, 0.3, 0.9)
            end
            local parpadeo = floor(d.t * 10) % 2 == 0
            if d.fase == "pelea" or (d.fase == "trans" and parpadeo) then V3.dibujarMontana() end
            if d.fase == "rey" then
                V3.dibujarRey(mt.x + mt.w / 2, mt.y + 5, 1, mt.inv > 0 and floor(mt.inv * 30) % 2 == 0)
            elseif d.fase == "trans" and not parpadeo then   -- se ve el rey (blanco) donde estaba la basura
                V3.dibujarRey(mt.x + mt.w / 2, PISO - 43, 1, true)
            end
            -- marco rojo que late
            local a = 0.35 + sin(tiempo * 8) * 0.25
            pixel(T, OY, W - 2 * T, 2, 1, 0.15, 0.15, a); pixel(T, PISO - 2, W - 2 * T, 2, 1, 0.15, 0.15, a)
            pixel(T, OY, 2, PISO - OY, 1, 0.15, 0.15, a); pixel(W - T - 2, OY, 2, PISO - OY, 1, 0.15, 0.15, a)
            if d.fase == "pelea" and mt.est ~= "baja" then   -- barra de vida de la montana
                pixel(50, 18, 100, 4, 0.1, 0.05, 0.1, 0.9)
                pixel(51, 19, floor(98 * max(0, mt.hp) / mt.hpMax), 2, 0.75, 0.55, 0.3, 1)
            elseif d.fase == "rey" then   -- barra de vida del REY DEL FIN
                pixel(40, 18, 120, 5, 0.05, 0.05, 0.15, 0.95)
                pixel(41, 19, 118, 3, 0.16, 0.3, 0.68, 1)
                pixel(41, 19, floor(118 * max(0, mt.hp) / mt.hpMax), 3, 0.95, 0.27, 0.3, 1)
            end
        end
        for _, c in ipairs(V3.cris) do if c.on then V3.cristal(c.x, c.y) end end
        lg.setColor(1, 1, 1, 1)
        lg.draw(lote)
    end
    if d then
        if d.fase == "pelea" then
            textoCentro("LA SUPER MUGRE", 24, 1, C.naranja, 0.9)
            local s = max(0, math.ceil(d.cuenta))
            local col = (d.cuenta <= 10 and floor(tiempo * 4) % 2 == 0) and C.amarillo or C.rojo
            textoSombra(numTxt("doomC", s), T + 2, 20, col, 2)
        elseif d.fase == "rey" then
            textoCentro("REY DEL FIN", 25, 1, C.azul)
            local s = max(0, math.ceil(d.cuenta))
            textoSombra(numTxt("doomR", s), T + 2, 20, (floor(tiempo * 4) % 2 == 0) and C.amarillo or C.rojo, 2)
        end
        V3.dibujarCine()
    end
    if V3.banner > 0 and V3.gano then
        if V3.gano == "rey" then
            textoArcoiris("DERROTASTE", 52, 2, true)
            textoArcoiris("AL REY DEL FIN!", 68, 2, true)
        else
            textoArcoiris("SOBREVIVISTE", 52, 2, true)
            textoArcoiris("AL DOOMSDAY!", 68, 2, true)
        end
        textoCentroSombra(V3.cad("premD", V3.premio, "+", V3.premio, " MONEDAS  +1 VIDA"), 88, C.amarillo, 1)
        textoCentroSombra(V3.cad("premS", V3.dsGanada, "+", V3.dsGanada, " DOOMSITAS"), 98, C.morado, 1)
        if V3.gorroNuevo then textoCentroSombra("GORRO DOOMSDAY NUEVO! (TALLER)", 108, C.rojo, 1) end
    end
end

-- ESCENAS DE CINE: barras negras arriba y abajo, el rey hablando con texto grande y la camara temblando
V3.DIALOGO = {
    aviso = {{"HA LLEGADO", "EL DOOMSDAY!"}, {"MI BASURA", "SERA TU FIN!"}},
    rey = {{"NOOOO!", "VOLVERE..."}},
    huye = {{"ME VOY...", "POR AHORA!"}},
}
function V3.dibujarCine()
    local d = V3.doom
    if not V3.cine() then return end
    local total = (d.fase == "aviso") and V3.INTRO or V3.FINAL
    local pasado = d.t
    local fl = floor(tiempo * 6) % 2 == 0
    lg.setColor(0, 0, 0, 0.85); lg.rectangle("fill", 0, 0, W, H)
    if d.fase == "aviso" then lg.setColor(1, 0, 0, fl and 0.3 or 0.15); lg.rectangle("fill", 0, 0, W, H) end
    local rx, ry, golpe = W / 2, 40, false
    if d.fase == "aviso" then ry = 40 + floor(min(1, pasado * 2) * 6)
    elseif d.res == "rey" then ry = 40 + floor(pasado * 16); golpe = floor(tiempo * 12) % 2 == 0; rx = rx + floor(sin(tiempo * 30) * 2)
    else ry = 40 - floor(pasado * 14) end
    lote:clear()
    if d.res == "rey" and d.fase == "final" then   -- humo detras del rey
        for k = 1, 4 do pixel(rx - 60 + k * 24, ry + 50 - (tiempo * 20 + k * 7) % 36, 8, 8, 0.55, 0.55, 0.65, 0.5) end
    end
    V3.dibujarRey(rx, ry, 2, golpe)
    lg.setColor(1, 1, 1, 1)
    lg.draw(lote)
    -- lo que dice el rey
    local lista = V3.DIALOGO[(d.fase == "aviso") and "aviso" or d.res]
    local n = min(#lista, floor(pasado / (total / #lista)) + 1)
    local l = lista[n]
    lg.setColor(0, 0, 0, 0.75); lg.rectangle("fill", 8, 136, W - 16, 36)
    color(C.azul); lg.rectangle("line", 8.5, 136.5, W - 17, 35)
    textoCentro(l[1], 141, 2, C.blanco)
    textoCentro(l[2], 156, 2, (d.res == "rey") and C.amarillo or C.rojo)
    -- barras de cine
    local bh = floor(min(1, pasado * 3) * 24)
    lg.setColor(0, 0, 0, 1); lg.rectangle("fill", 0, 0, W, bh); lg.rectangle("fill", 0, H - bh, W, bh)
    if bh >= 24 then
        if d.fase == "aviso" then
            textoCentro("!! DOOMSDAY !!", 7, 2, fl and C.rojo or C.amarillo)
            textoCentro(V3.cad("cineA", V3.CUENTA, "EL REY DEL FIN - AGUANTA ", V3.CUENTA, " SEGUNDOS"), H - 15, 1, C.amarillo)
        else
            textoCentro("- EL REY DEL FIN -", 10, 1, C.azul)
            textoCentro((d.res == "rey") and "DERROTASTE AL REY DEL FIN!" or "SOBREVIVISTE AL DOOMSDAY!", H - 15, 1, C.amarillo)
        end
    end
end

-- ------------------------------------------------------------------ enganches con el juego
V3.iniciarBase = E.iniciar
function E.iniciar(m, e, sinFin)
    V3.doom, V3.pend, V3.hd, V3.hdPend, V3.banner, V3.gano = nil, nil, 0, nil, 0, false
    V3.iniciarBase(m, e, sinFin)
    if G.sinFin then return end
    if e >= 6 and e < ETAPAS then   -- una PELUSA de mas en las etapas 6 y 7
        local x, y = lugarAparicion(G.nInicial + 3)
        nuevoEnemigo("pelusa", x, y)
        G.nInicial = G.nInicial + 1
    end
    if e >= 3 and e <= 5 then   -- (3.0) un RATON TRAVIESO en las etapas 3, 4 y 5
        local x, y = lugarAparicion(G.nInicial + 3)
        nuevoEnemigo("raton", x, y)
        G.nInicial = G.nInicial + 1
    end
    if e >= 2 and e < ETAPAS then
        -- DOOMSDAY: raro (10%) y solo despues de vencer al primer jefe; la prueba lo puede forzar
        if V3.forzar or (save.jefes[1] and rnd() < 0.1) then
            V3.forzar = nil
            V3.pend = 4 + rnd() * 4
        elseif rnd() < 0.15 then
            V3.hdPend = 5 + rnd() * 8
        end
    end
end

V3.olaBase = E.olaEnemigos
function E.olaEnemigos()
    V3.olaBase()
    if G.ola and G.ola % 8 == 0 and not V3.doom then V3.pend = 3 end   -- en SIN FIN: DOOMSDAY cada 8 olas
end

V3.actBase = E.actualizar
function E.actualizar(dt)
    -- (antes) V3.actBase(dt)
    -- (antes) if G.estado == "juego" then V3.actualizar(dt) end
    if V3.cine() and G.estado == "juego" then V3.actualizar(dt); return end   -- en la escena de cine el juego espera
    V3.actBase(dt)
    if G.estado == "juego" then V3.actualizar(dt) end
end

V3.terminarBase = E.terminar
function E.terminar()
    V3.terminarBase()
    if G.res and V3.gano then G.res.doom = true end
end
V3.terminarSFBase = E.terminarSinFin
function E.terminarSinFin()
    V3.terminarSFBase()
    if G.res and V3.gano then G.res.doom = true end
end

V3.juegoBase = Dib.juego
function Dib.juego()
    V3.juegoBase()
    V3.dibujar()
end

V3.resultadoBase = Dib.resultado
function Dib.resultado()
    V3.resultadoBase()
    if G.res and G.res.doom then
        -- (antes) textoCentro("SOBREVIVISTE AL DOOMSDAY!", 171, 1, (floor(G.tFin * 4) % 2 == 0) and C.rojo or C.amarillo)
        textoCentro((V3.gano == "rey") and "DERROTASTE AL REY DEL FIN!" or "SOBREVIVISTE AL DOOMSDAY!", 171, 1, (floor(G.tFin * 4) % 2 == 0) and C.rojo or C.amarillo)
    end
end
end -- (3.0)

local DIBUJAR = {titulo = Dib.titulo, ajustes = Dib.ajustes, mapa = Dib.mapa, taller = Dib.taller, juego = Dib.juego,
    resultado = Dib.resultado, gameover = Dib.gameover, fin = Dib.fin}

-- =====================================================================
-- ENTRADA
-- =====================================================================
-- FILTRO DE ECO: en la consola cada boton llega dos veces (como control y como
-- tecla por el .gptk). Si el mismo boton llega por la otra via en menos de
-- 0.12 s, es el eco y se ignora.
local ECO = {t = {}, via = {}}
local TECLA_BOTON = {z = "a", space = "a", j = "a", x = "b", k = "b", backspace = "b", c = "x", v = "x",
    q = "l1", e = "r1", ["return"] = "start", kpenter = "start", escape = "back"}
local PAD_BOTON = {a = "a", b = "b", x = "x", y = "x", leftshoulder = "l1", rightshoulder = "r1", start = "start", back = "back"}
local BOTON_ACCION = {a = "aceptar", b = "atras", x = "x", l1 = "l1", r1 = "r1", start = "start"}

local function esEco(id, via)
    local ahora = love.timer.getTime()
    local t = ECO.t[id]
    if t and ECO.via[id] ~= via and ahora - t < 0.12 then ECO.t[id] = nil; return true end
    ECO.t[id] = ahora; ECO.via[id] = via
    return false
end

G.joys = {}
local function actualizarJoys() G.joys = love.joystick.getJoysticks() end
function love.joystickadded() actualizarJoys() end
function love.joystickremoved() actualizarJoys() end

local function selectAbajo()
    if love.keyboard.isDown("escape") then return true end
    local js = G.joys
    for i = 1, #js do if js[i]:isGamepad() and js[i]:isGamepadDown("back") then return true end end
    return false
end

local function boton(id)
    G.botones = (G.botones or 0) + 1
    if id == "start" and selectAbajo() then guardar(); love.event.quit(); return end
    if id == "back" then return end
    if G.estado == "juego" then
        if id == "start" then if G.fase ~= "intro" then pausar() end
        -- (antes) elseif id == "x" then usarBomba() end
        elseif id == "x" then NV.usarArma()                          -- NUEVO: usa el arma elegida (BOMBA al principio)
        elseif id == "l1" then NV.cambiarArma(-1)                    -- NUEVO: L1/R1 cambian de arma
        elseif id == "r1" then NV.cambiarArma(1) end
        return
    end
    local a = BOTON_ACCION[id]
    if a then accion(a) end
end

function love.keypressed(k)
    if k == "f11" then love.window.setFullscreen(not love.window.getFullscreen()); return end
    local id = TECLA_BOTON[k]
    if not id or esEco(id, "tecla") then return end
    boton(id)
end

function love.gamepadpressed(js, b)
    local id = PAD_BOTON[b]
    if not id or esEco(id, "control") then return end
    boton(id)
end

-- entrada continua: SIEMPRE se leen las dos fuentes (teclado y control)
local function leerEntrada()
    local kb = love.keyboard.isDown
    local e = G.entrada
    e.izq = kb("left", "a"); e.der = kb("right", "d"); e.arriba = kb("up", "w"); e.abajo = kb("down", "s")
    e.salto = kb("z", "space", "j")
    e.aspirar = kb("x", "k", "backspace")
    local js = G.joys
    for i = 1, #js do
        local p = js[i]
        if p:isGamepad() then
            local ax, ay = p:getGamepadAxis("leftx"), p:getGamepadAxis("lefty")
            e.izq = e.izq or p:isGamepadDown("dpleft") or ax < -0.45
            e.der = e.der or p:isGamepadDown("dpright") or ax > 0.45
            e.arriba = e.arriba or p:isGamepadDown("dpup") or ay < -0.5
            e.abajo = e.abajo or p:isGamepadDown("dpdown") or ay > 0.5
            e.salto = e.salto or p:isGamepadDown("a")
            e.aspirar = e.aspirar or p:isGamepadDown("b")
        end
    end
    if G.forzar then for k, v in pairs(G.forzar) do e[k] = v end end
end

-- cruceta y stick en los menus (con repeticion al mantener)
local rep = {dir = nil, t = 0}
local function repetirMenus(dt)
    if G.estado == "juego" then rep.dir = nil; return end
    local d = nil
    local js = G.joys
    for i = 1, #js do
        local p = js[i]
        if p:isGamepad() then
            local ax, ay = p:getGamepadAxis("leftx"), p:getGamepadAxis("lefty")
            if p:isGamepadDown("dpup") or ay < -0.6 then d = "arriba"
            elseif p:isGamepadDown("dpdown") or ay > 0.6 then d = "abajo"
            elseif p:isGamepadDown("dpleft") or ax < -0.6 then d = "izq"
            elseif p:isGamepadDown("dpright") or ax > 0.6 then d = "der" end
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
    if rep.t <= 0 then rep.t = (G.estado == "mapa") and 0.22 or 0.12; accion(d) end
end

-- =====================================================================
-- LOVE
-- =====================================================================
function love.load()
    lg.setDefaultFilter("nearest", "nearest")
    lg.setLineStyle("rough")
    love.mouse.setVisible(false)
    canvas = lg.newCanvas(W, H)
    N.canvas = lg.newCanvas(W, H)
    cargarGuardado()
    Arte.crearFuente()
    Arte.crearAtlas()
    lote = Arte.lote
    cargarSonidos()
    actualizarJoys()
    for m = 1, #MUNDOS do Arte.fondo(m) end
    M.titulo()
    love.resize(lg.getDimensions())
end

function love.resize(w, h)
    escala = min(w / W, h / H)
    offX = floor((w - W * escala) / 2)
    offY = floor((h - H * escala) / 2)
end

function love.update(dt)
    tiempo = tiempo + dt
    G.temblor = max(0, G.temblor - dt)
    G.flash = max(0, G.flash - dt)
    if G.aviso then G.aviso.t = G.aviso.t - dt; if G.aviso.t <= 0 then G.aviso = nil end end
    if G.tFin then G.tFin = G.tFin + dt end
    repetirMenus(dt)
    if G.estado == "juego" then
        leerEntrada()
        E.actualizar(dt)
    end
end

function love.draw()
    lg.setCanvas(canvas)
    lg.clear(C.fondo[1], C.fondo[2], C.fondo[3], 1)
    if G.estado == "pausa" then
        Dib.juego()
        Dib.pausa()
    else
        local f = DIBUJAR[G.estado]
        if f then f() end
    end
    dibujarAviso()
    lg.setCanvas()
    lg.clear(0, 0, 0, 1)
    lg.setColor(1, 1, 1, 1)
    lg.draw(canvas, offX, offY, 0, escala, escala)
end

function love.quit()
    if save then guardar() end
    return false
end

-- paso fijo de 1/60 s (maximo 4 pasos por cuadro), igual en la consola y en la PC
function love.run()
    if love.load then love.load(love.arg.parseGameArguments(arg), arg) end
    if love.timer then love.timer.step() end
    local acum, PASO = 0, 1 / 60
    return function()
        if love.event then
            love.event.pump()
            for name, a, b, c, d, e, f in love.event.poll() do
                if name == "quit" then
                    if not love.quit or not love.quit() then return a or 0 end
                end
                love.handlers[name](a, b, c, d, e, f)
            end
        end
        local dt = love.timer.step()
        acum = min(acum + dt, PASO * 4)
        local hubo = false   -- (2.0)
        while acum >= PASO do
            love.update(PASO)
            acum = acum - PASO
            hubo = true
        end
        -- (antes) if lg.isActive() then
        -- (2.0) solo se dibuja si algo cambio: si la pantalla va mas rapido que 60 (o sin vsync)
        -- ya no se repite el mismo cuadro una y otra vez
        if hubo and lg.isActive() then
            lg.origin()
            lg.clear(0, 0, 0, 1)
            love.draw()
            lg.present()
        end
        love.timer.sleep(0.001)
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
-- ---- lo de este juego (Aspirabot) ----
DMus.TONO, DMus.PULSO = 0, 0.3
DMus.BPM_DOOM, DMus.BPM_JEFE = 150, 172
DMus.ORDEN_DOOM, DMus.ORDEN_JEFE = {1, 2, 3, 4}, {1, 2, 3, 4}
DMus.CAMBIOS_DOOM, DMus.CAMBIOS_JEFE = {}, {}
-- el Doomsday vive en V3.doom; la basura se transforma ("trans") en el REY DEL FIN, pelea en "rey"
-- y "final" (la escena del final) solo llega despues del rey
function DMus.quiere()
    local d = V3 and V3.doom
    if not d then return nil end
    if d.fase == "trans" or d.fase == "rey" or d.fase == "final" then return DMus.jefe end
    return DMus.doom
end
-- la musica de siempre es musicaActual (esta escondida dentro de tocarMusica)
function DMus.normal() return DMus.leerLocal(tocarMusica, "musicaActual") end
-- AJUSTES: MUSICA SI / NO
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
--   Todo se pinta UNA VEZ: los cuadros de plataforma cuando se arma la etapa (ya estaban en un
--   canvas), la sombra de pixeles del fondo cuando se hace su canvas y la luz y sombra de los
--   personajes en el ATLAS al cargar. En cada cuadro no cuesta nada. Vive en Arte.TEX.
-- =====================================================================
Arte.TEX = {}
-- un numero fijo por lugar (no parpadea y no hace diagonales repetidas)
function Arte.TEX.hash(c, r) return (c * 92821 + r * 68917 + (c * r) % 13 * 7919) % 997 end
-- detalle de cada cuadro de plataforma (se llama al final de bloque(), dentro del canvas de la etapa)
function Arte.TEX.bloque(m, x, y, tapa, solido)
    local c, r = floor(x / T), floor(y / T)
    local h = Arte.TEX.hash(c, r)
    local y0 = tapa and 2 or 0
    local alto = T - y0 - 1
    -- bisel: luz a la izquierda y sombra a la derecha
    lg.setColor(1, 1, 1, 0.13); lg.rectangle("fill", x, y + y0, 1, alto)
    lg.setColor(0, 0, 0, 0.16); lg.rectangle("fill", x + T - 1, y + y0, 1, alto)
    if tapa then lg.setColor(0, 0, 0, 0.14); lg.rectangle("fill", x, y + 2, T, 1) end   -- sombrita bajo la orilla
    -- motitas claras y oscuras en un lugar fijo
    local mx, my = 1 + h % 6, y0 + 1 + floor(h / 7) % max(1, alto - 1)
    lg.setColor(1, 1, 1, 0.2); lg.rectangle("fill", x + mx, y + my, 1, 1)
    local dx, dy = 1 + floor(h / 37) % 6, y0 + 1 + floor(h / 11) % max(1, alto - 1)
    lg.setColor(0, 0, 0, 0.22); lg.rectangle("fill", x + dx, y + dy, 1, 1)
    -- grieta (1 de cada 7): raya oscura con su orilla clara abajo
    if h % 7 == 0 and m ~= 7 and alto >= 5 then
        lg.setColor(0, 0, 0, 0.32)
        lg.rectangle("fill", x + 2, y + y0 + 1, 1, 1); lg.rectangle("fill", x + 3, y + y0 + 2, 2, 1); lg.rectangle("fill", x + 5, y + y0 + 3, 1, 1)
        lg.setColor(1, 1, 1, 0.14)
        lg.rectangle("fill", x + 2, y + y0 + 2, 1, 1); lg.rectangle("fill", x + 3, y + y0 + 3, 2, 1)
    end
    -- lo de cada mundo
    if m == 1 then        -- CIUDAD: remaches de metal
        lg.setColor(1, 1, 1, 0.45); lg.rectangle("fill", x + 1, y + y0 + 1, 1, 1)
        lg.setColor(0, 0, 0, 0.35); lg.rectangle("fill", x + 2, y + y0 + 2, 1, 1)
    elseif m == 2 then    -- PLAYA: granitos de arena
        lg.setColor(1, 0.95, 0.75, 0.35); lg.rectangle("fill", x + (h % 5) + 2, y + y0 + 2 + h % 3, 1, 1)
        lg.setColor(0.45, 0.28, 0.12, 0.3); lg.rectangle("fill", x + (h % 4) + 1, y + T - 3, 1, 1)
        if h % 9 == 0 then lg.setColor(1, 0.75, 0.8, 0.8); lg.rectangle("fill", x + 4, y + y0 + 3, 2, 1) end   -- conchita
    elseif m == 3 then    -- SELVA: musgo que cuelga y raices
        if tapa then
            lg.setColor(0.32, 0.72, 0.25, 0.9)
            lg.rectangle("fill", x + h % 6, y + 2, 1, 1 + h % 2); lg.rectangle("fill", x + 1 + floor(h / 5) % 6, y + 2, 1, 1)
        end
        if h % 5 == 1 then lg.setColor(0.2, 0.12, 0.06, 0.55); lg.rectangle("fill", x + 5, y + y0 + 2, 1, 3); lg.rectangle("fill", x + 4, y + y0 + 4, 1, 1) end
    elseif m == 4 then    -- HIELO: brillo en diagonal
        if h % 3 == 0 then
            lg.setColor(1, 1, 1, 0.5); lg.rectangle("fill", x + 4, y + y0 + 1, 1, 1); lg.rectangle("fill", x + 5, y + y0 + 2, 1, 1)
            lg.setColor(1, 1, 1, 0.25); lg.rectangle("fill", x + 6, y + y0 + 3, 1, 1)
        end
        lg.setColor(0.3, 0.55, 0.85, 0.25); lg.rectangle("fill", x + 1, y + T - 3, T - 2, 1)
    elseif m == 5 then    -- VOLCAN: grietas de lava que brillan
        if h % 4 == 0 then
            lg.setColor(1, 0.35, 0.05, 0.85); lg.rectangle("fill", x + 1, y + T - 3, 3, 1); lg.rectangle("fill", x + 3, y + T - 4, 2, 1)
            lg.setColor(1, 0.85, 0.3, 0.9); lg.rectangle("fill", x + 3, y + T - 3, 1, 1)
        end
    elseif m == 6 then    -- ESPACIO: lucecitas de panel
        if h % 4 == 0 then lg.setColor(0.4, 1, 0.6, 0.9); lg.rectangle("fill", x + T - 3, y + y0 + 1, 1, 1) end
        lg.setColor(0, 0, 0, 0.25); lg.rectangle("fill", x + 1, y + T - 3, T - 2, 1)
    else                  -- NUBES: sombrita suave abajo
        lg.setColor(0.68, 0.7, 0.95, 0.4); lg.rectangle("fill", x + 1, y + T - 2, T - 2, 1)
        if h % 3 == 0 then lg.setColor(1, 1, 1, 0.9); lg.rectangle("fill", x + 2, y + y0 + 1, 2, 1) end
    end
    lg.setColor(1, 1, 1, 1)
end
-- sombra en franjas arriba y abajo del fondo (como en los juegos de pixeles): le da profundidad (imagen hecha una vez)
function Arte.TEX.fondo(m)
    if not Arte.TEX.sombra then
        local id = love.image.newImageData(1, H)
        for y = 0, H - 1 do
            local yb = floor(y / 3) * 3   -- franjas de 3 pixeles
            local d = 0
            if yb < 30 then d = (30 - yb) / 30 * 0.32 elseif yb > H - 60 then d = (yb - (H - 60)) / 60 * 0.3 end
            id:setPixel(0, y, 0, 0, 0.05, floor(d * 20) / 20)
        end
        Arte.TEX.sombra = lg.newImage(id)
        Arte.TEX.sombra:setFilter("nearest", "nearest")
    end
    lg.setColor(1, 1, 1, 1)
    lg.draw(Arte.TEX.sombra, 0, 0, 0, W, 1)
end
-- luz arriba y sombra abajo/derecha en el robot, los enemigos y los jefes (en el ATLAS, una vez)
function Arte.TEX.sombrear(id, x0, y0, w, h)
    local R, Gc, B, A = {}, {}, {}, {}
    for y = 0, h - 1 do for x = 0, w - 1 do
        local i = y * w + x
        R[i], Gc[i], B[i], A[i] = id:getPixel(x0 + x, y0 + y)
    end end
    local function solido(x, y)
        if x < 0 or y < 0 or x >= w or y >= h then return false end
        local i = y * w + x
        return A[i] > 0 and not (R[i] < 0.13 and Gc[i] < 0.13 and B[i] < 0.17)
    end
    for y = 0, h - 1 do for x = 0, w - 1 do
        if solido(x, y) then
            local i = y * w + x
            local f = 1
            if not solido(x, y - 1) then f = 1.18
            elseif not solido(x, y + 1) or not solido(x + 1, y) then f = 0.8 end
            if f ~= 1 then id:setPixel(x0 + x, y0 + y, min(1, R[i] * f), min(1, Gc[i] * f), min(1, B[i] * f), A[i]) end
        end
    end end
end
function Arte.TEX.atlas(id)
    for nombre, s in pairs(Arte.s) do
        local base = nombre:gsub("%d+$", "")
        if nombre:find("^robot%d") or nombre:find("^jefe%d") or (Arte.ene and Arte.ene[base]) then
            Arte.TEX.sombrear(id, s.x, s.y, s.w, s.h)
        end
    end
end
-- (texturas) fin

-- =====================================================================
-- (logros) (idea de Maximo) LOGROS: GANA PUNTOS MAXIMOT
--   El modulo comun es logros.lua (el mismo en todos los juegos). Aqui esta la lista de
--   Aspirabot y donde se ganan. Todo vive en G.LG y G.LGX (sin locales nuevos).
-- =====================================================================
G.LGX = {pausaTxt = {}}
G.LGX.LISTA = {
    -- aspirar
    {id = "primer_aspirado", nombre = "PRIMERA ASPIRADA",   txt = "VENCE A TU PRIMER ENEMIGO",       pts = 10,  cuenta = "aspirar", meta = 1},
    {id = "aspirar_100",   nombre = "BOLSA LLENA",          txt = "VENCE A 100 ENEMIGOS",             pts = 25,  cuenta = "aspirar", meta = 100},
    {id = "aspirar_1000",  nombre = "SUPER ASPIRADORA",     txt = "VENCE A 1000 ENEMIGOS",            pts = 50,  cuenta = "aspirar", meta = 1000},
    {id = "aspirar_5000",  nombre = "ASPIRADORA LEYENDA",   txt = "VENCE A 5000 ENEMIGOS",            pts = 100, cuenta = "aspirar", meta = 5000},
    {id = "combo_3",       nombre = "TRIPLE TUMBE",         txt = "HAZ UN COMBO DE 3",                pts = 10},
    {id = "combo_5",       nombre = "CHUZA!",               txt = "HAZ UN COMBO DE 5",                pts = 50},
    {id = "racha_10",      nombre = "SIN UN RASGUNO",       txt = "HAZ UNA RACHA DE 10 CAPTURAS",     pts = 25},
    {id = "dorada",        nombre = "GELATINA DE ORO",      txt = "ATRAPA UNA GELATINA DORADA",       pts = 25},
    {id = "cofre",         nombre = "SORPRESA!",            txt = "ABRE UN COFRE SORPRESA",           pts = 10},
    {id = "super",         nombre = "S-U-P-E-R",            txt = "JUNTA LAS LETRAS SUPER",           pts = 25},
    {id = "arma",          nombre = "ARMADO",               txt = "USA UN ARMA CON X O Y",            pts = 10},
    -- etapas, estrellas y jefes
    {id = "etapa_1",       nombre = "PRIMERA LIMPIEZA",     txt = "GANA TU PRIMERA ETAPA",            pts = 10},
    {id = "estrellas_3",   nombre = "PERFECTO",             txt = "3 ESTRELLAS EN UNA ETAPA",         pts = 25},
    {id = "estrellas_60",  nombre = "CAZA ESTRELLAS",       txt = "JUNTA 60 ESTRELLAS",               pts = 50,  meta = 60},
    {id = "estrellas_todas", nombre = "CIELO LLENO",        txt = "JUNTA TODAS LAS ESTRELLAS",        pts = 100, meta = TOTAL_ETAPAS * 3},
    {id = "jefe_1",        nombre = "ADIOS BASURON",        txt = "VENCE AL PRIMER JEFE",             pts = 25},
    {id = "jefes_4",       nombre = "MATAJEFES",            txt = "VENCE A 4 JEFES",                  pts = 50,  meta = 4},
    {id = "mundo7",        nombre = "REINO DE LAS NUBES",   txt = "LLEGA AL MUNDO 7: NUBES",          pts = 50},
    {id = "rey_trueno",    nombre = "TORMENTA APAGADA",     txt = "VENCE AL REY TRUENO",              pts = 100},
    -- SIN FIN
    {id = "sinfin",        nombre = "SIN FIN",              txt = "ABRE EL MODO SIN FIN",             pts = 10},
    {id = "ola_10",        nombre = "OLA TRAS OLA",         txt = "LLEGA A LA OLA 10 EN SIN FIN",     pts = 50,  meta = 10},
    -- monedas y taller
    {id = "monedas_1000",  nombre = "AHORRADOR",            txt = "GANA 1000 MONEDAS EN TOTAL",       pts = 25,  cuenta = "monedas", meta = 1000},
    {id = "monedas_10000", nombre = "RICO RICO",            txt = "GANA 10000 MONEDAS EN TOTAL",      pts = 50,  cuenta = "monedas", meta = 10000},
    {id = "mejora",        nombre = "MEJORADO",             txt = "COMPRA TU PRIMERA MEJORA",         pts = 10},
    {id = "mejora_max",    nombre = "AL MAXIMO",            txt = "SUBE UNA MEJORA HASTA EL TOPE",    pts = 25},
    {id = "gorros_5",      nombre = "SOMBRERERO",           txt = "TEN 5 GORROS",                     pts = 25,  meta = 5},
    {id = "pinturas_4",    nombre = "PINTOR",               txt = "COMPRA 4 PINTURAS",                pts = 25,  meta = 4},
    -- DOOMSDAY y REY DEL FIN
    {id = "doom_1",        nombre = "SUPER MUGRE LIMPIA",   txt = "SOBREVIVE A UN DOOMSDAY",          pts = 25},
    {id = "doom_5",        nombre = "LIMPIADOR DEL FIN",    txt = "SOBREVIVE A 5 DOOMSDAY",           pts = 50,  meta = 5},
    {id = "rey_1",         nombre = "ADIOS REY DEL FIN",    txt = "VENCE AL REY DEL FIN",             pts = 100},
    {id = "doomsita_20",   nombre = "CRISTALES MORADOS",    txt = "GANA 20 DOOMSITA EN TOTAL",        pts = 25,  cuenta = "doomsita", meta = 20},
    {id = "corona_rey",    nombre = "CORONA DEL FIN",       txt = "COMPRA LA CORONA REY DEL FIN",     pts = 50},
    -- (4.0) CHOQUE DE PLANETAS, FORJA, COFRES y BLOQUES
    {id = "forja_1",       nombre = "PRIMERA FORJA",        txt = "FABRICA ALGO EN LA FORJA",         pts = 10},                              -- (4.0)
    {id = "forja_10",      nombre = "HERRERO",              txt = "FABRICA 10 COSAS EN LA FORJA",     pts = 25,  meta = 10},                  -- (4.0)
    {id = "asp_ds",        nombre = "ASPIRADORA DEL FIN",   txt = "FABRICA LA ASPIRADORA DOOMSITA",   pts = 50},                              -- (4.0)
    {id = "cofre_ds",      nombre = "COFRE DEL FIN",        txt = "ABRE UN COFRE DOOMSITA",           pts = 25},                              -- (4.0)
    {id = "choque",        nombre = "CHOQUE DE PLANETAS",   txt = "VE CHOCAR LOS PLANETAS",           pts = 25},                              -- (4.0)
    {id = "bloques_10",    nombre = "CONSTRUCTOR",          txt = "PON 10 BLOQUES O TORRETAS",        pts = 25,  cuenta = "bloques", meta = 10},  -- (4.0)
    {id = "pedrusco_10",   nombre = "ROMPE PLANETAS",       txt = "VENCE A 10 PEDRUSCOS",             pts = 50,  cuenta = "pedrusco", meta = 10, secreto = true},  -- (4.0)
    -- secretos (salen como ??? hasta que los ganas)
    {id = "adios",         nombre = "ADIOS GELATINA",       txt = "DEJA ESCAPAR UNA GELATINA DORADA", pts = 10,  secreto = true},
    {id = "sin_vidas",     nombre = "OTRA VEZ SERA",        txt = "TE QUEDASTE SIN VIDAS",            pts = 10,  secreto = true},
    {id = "galaxia",       nombre = "ROBOT GALACTICO",      txt = "PINTA TU ROBOT DE GALAXIA",        pts = 25,  secreto = true},
}
-- cada enemigo vencido (lo llaman derrotar y la bola al reventar)
function G.LGX.vencio(tipo, combo)
    local LG = G.LG
    if not LG then return end
    LG.sumar("aspirar", 1)
    if (combo or 0) >= 3 then LG.ganar("combo_3") end
    if (combo or 0) >= 5 then LG.ganar("combo_5") end
    if tipo == "dorada" then LG.ganar("dorada") end
end
-- las armas (X/Y) y la gelatina dorada que se escapa: se envuelven sin tocar lo viejo
G.LGX.usarArmaBase = NV.usarArma
function NV.usarArma()
    local a = ARMAS[(save and save.arma) or 1] or ARMAS[1]
    local antes = save and save[a.save]
    G.LGX.usarArmaBase()
    if G.LG and save and antes and (save[a.save] or 0) < antes then G.LG.ganar("arma") end
end
G.LGX.doradaSeVaBase = NV.doradaSeVa
function NV.doradaSeVa(e)
    local r = G.LGX.doradaSeVaBase(e)
    if r and G.LG then G.LG.ganar("adios") end
    return r
end
-- cada medio segundo: los contadores que el juego ya guarda
function G.LGX.revisar()
    local LG, X = G.LG, G.LGX
    if not save or not save.estrellas or not save.jefes then return end
    local enJuego = G.estado == "juego" or G.estado == "resultado" or G.estado == "pausa"
    -- monedas y DOOMSITA ganadas (aunque luego las gastes en el taller)
    local mon, ds = save.monedas or 0, save.doomsita or 0
    if enJuego and X.mon and mon > X.mon then LG.sumar("monedas", mon - X.mon) end
    if enJuego and X.ds and ds > X.ds then LG.sumar("doomsita", ds - X.ds) end
    X.mon, X.ds = mon, ds
    local te = totalEstrellas()
    if te >= 1 then LG.ganar("etapa_1") end
    LG.progreso("estrellas_60", te)
    LG.progreso("estrellas_todas", te)
    for i = 1, TOTAL_ETAPAS do if (save.estrellas[i] or 0) >= 3 then LG.ganar("estrellas_3"); break end end
    local nj = 0
    for m = 1, #MUNDOS do if save.jefes[m] then nj = nj + 1 end end
    if save.jefes[1] then LG.ganar("jefe_1") end
    LG.progreso("jefes_4", nj)
    if mundoAbierto(#MUNDOS) then LG.ganar("mundo7") end
    if save.jefes[#MUNDOS] then LG.ganar("rey_trueno") end
    if save.sinFin then LG.ganar("sinfin") end
    LG.progreso("ola_10", save.olaSinFin or 0)
    if G.sinFin and enJuego and G.ola then LG.progreso("ola_10", G.ola) end
    local mejoro, tope = false, false
    for _, m in ipairs(MEJORAS) do
        local n = save[m.id] or 1
        if n > 1 then mejoro = true end
        if n >= m.max then tope = true end
    end
    if mejoro then LG.ganar("mejora") end
    if tope then LG.ganar("mejora_max") end
    local ng, np = 0, 0
    for i = 2, #Arte.GORROS do if save.gorros and save.gorros[i] then ng = ng + 1 end end
    for i = 2, #PINTURAS do if save.pinturas and save.pinturas[i] then np = np + 1 end end
    LG.progreso("gorros_5", ng)
    LG.progreso("pinturas_4", np)
    for i, g in ipairs(Arte.GORROS) do if g.dsita and save.gorros and save.gorros[i] then LG.ganar("corona_rey") end end
    if (save.doomsday or 0) >= 1 then LG.ganar("doom_1") end
    LG.progreso("doom_5", save.doomsday or 0)
    if (save.reyes or 0) >= 1 then LG.ganar("rey_1") end
    if enJuego then
        if (G.racha or 0) >= 10 then LG.ganar("racha_10") end
        if (G.cofres or 0) > 0 then LG.ganar("cofre") end
        if (G.mejorCombo or 0) >= 3 then LG.ganar("combo_3") end
        if (G.mejorCombo or 0) >= 5 then LG.ganar("combo_5") end
    end
    if G.estado == "gameover" then LG.ganar("sin_vidas") end
    if PINTURAS[save.pintura] and PINTURAS[save.pintura].nombre == "GALAXIA" then LG.ganar("galaxia") end
    if G.V4 then G.V4.revisarLogros(LG) end   -- (4.0) FORJA
end
-- la opcion LOGROS de la pausa dice sus PM (la tabla se reusa: no hace basura)
function G.LGX.textosPausa()
    local t = G.LGX.pausaTxt
    -- (antes) for i = 1, #PAUSA_OPS do t[i] = (PAUSA_OPS[i] == "LOGROS") and G.LG.textoMenu() or PAUSA_OPS[i] end
    for i = 1, #PAUSA_OPS do t[i] = (PAUSA_OPS[i] == "LOGROS") and G.LG.textoMenu() or ((PAUSA_OPS[i] == "FORJA" and G.V4) and G.V4.FJ.textoMenu() or PAUSA_OPS[i]) end   -- (4.0)
    for i = #PAUSA_OPS + 1, #t do t[i] = nil end
    return t
end
-- el fondo de la pantalla de LOGROS: el mismo del titulo (el mundo que va cambiando)
function G.LGX.fondo()
    fondoMenu(floor(tiempo / 10) % #MUNDOS + 1, 0.35)
end
G.LG = require("logros")
G.LG.iniciar({
    juego = "aspirabot", ancho = W, alto = H,
    lista = G.LGX.LISTA,
    fondo = G.LGX.fondo,
    actualizarFondo = function(dt) tiempo = tiempo + dt end,
    revisar = G.LGX.revisar,
    sonarMenu = function() sonar(SFX.menu) end,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.oscuro, fondo = C.fondo},
})
G.LG.enganchar()
-- la opcion LOGROS en el TITULO (antes de SALIR) y en la PAUSA (antes de SALIR AL MAPA)
table.insert(TITULO_OPS, #TITULO_OPS, "LOGROS")
table.insert(PAUSA_OPS, #PAUSA_OPS, "LOGROS")
-- (logros) fin

-- =====================================================================
-- (4.0) ACTUALIZACION 4.0 "DOOMSDAY: CHOQUE DE PLANETAS"  (ideas de Maximo)
--   * DOOMSDAY 2: la escena de cine ahora es de dos PLANETAS QUE CHOCAN y el REY DEL FIN trae
--     su MASCARA DE METAL y su TRAJE AZUL (evento.lua, el mismo archivo en todos los juegos).
--     Mientras dura, caen pedazos de planeta y bajan PEDRUSCOS (enemigo nuevo de roca y lava).
--   * Evento por TIEMPO LIMITADO: hasta el 28 de febrero de 2027. Despues ya no llega.
--   * LA FORJA (forja.lua): con TUERCAS (las sueltan los enemigos y los cofres), DOOMSITA y
--     MONEDAS se fabrican aspiradoras, armaduras, municion, BLOQUES y objetos.
--     Se abre en el TITULO, en la PAUSA y en el TALLER (boton X).
--   * BLOQUES (como en los juegos de bloques, pero propios): PLATAFORMA que se pone en el nivel
--     y TORRETA que marea a los enemigos. Se eligen con L1/R1 y se ponen con X/Y.
--   * COFRES NUEVOS: de MADERA, HIERRO, ORO y DOOMSITA (horneados en el ATLAS) que se abren
--     con animacion. Pintura DOOMSITA y gorro CASCO DE PLANETA.
--   Todo vive en G.V4 (el archivo ya casi no tiene variables locales libres: 197 de 200).
-- =====================================================================
G.V4 = {anims = {}, torretas = {}, rey = {on = false}, rayo = {t = 0, y = 0}, escT = 0, pedT = 6, txt = {}}
G.V4.EV = require("evento")

-- ---------------------------------------------------------------- dibujos nuevos (se hornean UNA vez en el ATLAS)
G.V4.PAL_COFRE = {   -- o orilla, L tapa clara, S brillo, W madera, G veta, B fleje, R remache, K candado, k cerradura
    {o = {0.16, 0.09, 0.04}, L = {0.82, 0.57, 0.28}, S = {1, 0.95, 0.8}, W = {0.62, 0.38, 0.16}, G = {0.42, 0.24, 0.09},
     B = {0.52, 0.55, 0.6}, R = {0.88, 0.9, 0.95}, K = {1, 0.82, 0.2}, k = {0.35, 0.22, 0.05}},          -- MADERA
    {o = {0.1, 0.08, 0.08}, L = {0.62, 0.47, 0.32}, S = {1, 1, 1}, W = {0.46, 0.33, 0.22}, G = {0.3, 0.2, 0.12},
     B = {0.38, 0.43, 0.53}, R = {0.78, 0.84, 0.95}, K = {0.85, 0.88, 0.95}, k = {0.15, 0.15, 0.2}},      -- HIERRO
    {o = {0.2, 0.1, 0.02}, L = {0.62, 0.25, 0.18}, S = {1, 1, 0.8}, W = {0.45, 0.15, 0.12}, G = {0.3, 0.08, 0.07},
     B = {0.95, 0.72, 0.15}, R = {1, 0.95, 0.55}, K = {1, 0.2, 0.3}, k = {0.5, 0.05, 0.1}},               -- ORO
    {o = {0.04, 0.01, 0.06}, L = {0.32, 0.13, 0.42}, S = {1, 0.85, 1}, W = {0.18, 0.07, 0.25}, G = {0.1, 0.03, 0.14},
     B = {0.7, 0.2, 1}, R = {1, 0.65, 1}, K = {1, 0.15, 0.3}, k = {1, 0.8, 0.85}},                         -- DOOMSITA
}
G.V4.DIB_COFRE = {   -- 12 x 10: la tapa son las 4 filas de arriba, el cuerpo las 6 de abajo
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
G.V4.PAL_PED = {o = {0.1, 0.06, 0.06}, R = {0.42, 0.32, 0.3}, r = {0.3, 0.22, 0.2}, h = {0.6, 0.48, 0.44},
    L = {1, 0.45, 0.1}, Y = {1, 0.88, 0.35}, w = {1, 1, 1}, k = {0.08, 0.05, 0.05}}
G.V4.DIB_PED = {   -- PEDRUSCO: pedazo de planeta con corazon de lava (2 cuadros)
    {"...oooooo...", ".ooRhhRRRoo.", "oRhhRRrRRRRo", "oRhRRRRRrRRo", "oRRwwRRwwRRo", "oRrwkRRwkRRo",
     "oRRRRLLRRRRo", "oRrRLYYLRrRo", "oRRRRLLRRRRo", ".oRRrRRRRRo.", "..ooRo.oRoo.", "...oo...oo.."},
    {"...oooooo...", ".ooRhhRRRoo.", "oRhhRRrRRRRo", "oRhRRRRRrRRo", "oRRwwRRwwRRo", "oRrkwRRkwRRo",
     "oRRRLYYLRRRo", "oRrLYYYYLrRo", "oRRRLYYLRRRo", ".oRRrRRRRRo.", "..oRoo.ooRo.", "..oo....oo.."},
}
G.V4.PAL_GORRO = {o = {0.08, 0.07, 0.12}, p = {0.55, 0.25, 0.85}, P = {0.85, 0.2, 0.35}, y = {1, 0.85, 0.3}, w = {1, 1, 1}}
G.V4.DIB_GORRO = {".ooooooooo.", "o...pPp...o", "o..pwpPp..o", "oyyyyyyyyyo", "o.pPpPpPp.o", "o..ppppp..o", ".ooooooooo."}
function G.V4.pintar(id, x0, y0, filas, pal)
    for y = 1, #filas do
        local f = filas[y]
        assert(#f == #filas[1], "(4.0) dibujo con filas de distinto ancho")
        for x = 1, #f do
            local ch = f:sub(x, x)
            local c = pal[ch]
            if c and not (ch == "o" and pal.sinOrilla) then id:setPixel(x0 + x - 1, y0 + y - 1, c[1], c[2], c[3], 1) end
        end
    end
end
-- busca (de abajo hacia arriba) un pedazo vacio del ATLAS para lo nuevo
function G.V4.lugarLibre(id, w, h)
    local AW, AH = id:getDimensions()
    for y = AH - h, 0, -1 do
        local libre = true
        for yy = y, y + h - 1 do
            for x = 0, w - 1 do
                local _, _, _, a = id:getPixel(x, yy)
                if a > 0 then libre = false; break end
            end
            if not libre then break end
        end
        if libre then return y end
    end
    return nil
end
function G.V4.hornear(id)
    local V4 = G.V4
    local y0 = V4.lugarLibre(id, 92, 13)
    if not y0 then print("(4.0) el ATLAS no tiene lugar para lo nuevo"); return end
    V4.atlasY = y0
    for k = 1, 4 do   -- cofres: completo, tapa y cuerpo (para la animacion)
        local x0 = (k - 1) * 13
        V4.pintar(id, x0, y0, V4.DIB_COFRE, V4.PAL_COFRE[k])
        if k == 4 then id:setPixel(x0 + 2, y0 + 5, 1, 0.6, 1, 1); id:setPixel(x0 + 9, y0 + 6, 1, 0.6, 1, 1) end   -- chispitas moradas
        Arte.s["cofre4_" .. k] = {x = x0, y = y0, w = 12, h = 10}
        Arte.s["cofre4_" .. k .. "t"] = {x = x0, y = y0, w = 12, h = 4}
        Arte.s["cofre4_" .. k .. "c"] = {x = x0, y = y0 + 4, w = 12, h = 6}
    end
    for f = 1, 2 do   -- PEDRUSCO
        local x0 = 52 + (f - 1) * 13
        V4.pintar(id, x0, y0, V4.DIB_PED[f], V4.PAL_PED)
        Arte.s["pedrusco" .. f] = {x = x0, y = y0, w = 12, h = 12}
    end
    Arte.ene.pedrusco = {Arte.s.pedrusco1, Arte.s.pedrusco2}
    V4.pintar(id, 79, y0, V4.DIB_GORRO, V4.PAL_GORRO)   -- gorro CASCO DE PLANETA
    Arte.s.planetaG = {x = 79, y = y0, w = 11, h = 7}
end
G.V4.texAtlasBase = Arte.TEX.atlas
function Arte.TEX.atlas(id)
    G.V4.hornear(id)                -- primero lo nuevo: asi el PEDRUSCO tambien recibe luz y sombra
    return G.V4.texAtlasBase(id)
end

-- ---------------------------------------------------------------- contenido nuevo
ENEMIGOS.pedrusco = {nombre = "PEDRUSCO", vel = 24, peso = 1.4, puntos = 300}   -- (4.0) cae en el DOOMSDAY
PINTURAS[#PINTURAS + 1] = {nombre = "DOOMSITA", precio = 700, c1 = {0.66, 0.3, 0.95}, c2 = {0.75, 0.15, 0.3}}   -- (4.0)
Arte.GORROS[#Arte.GORROS + 1] = {nombre = "PLANETA", forja = true, spr = "planetaG"}   -- (4.0) se fabrica en la FORJA
-- armas nuevas de la FORJA (L1/R1 las elige, X/Y las usa): al final de la lista (las partidas guardadas no se mueven)
ARMAS[#ARMAS + 1] = {save = "v4rayo", nombre = "RAYO DS", icono = "estrellaI", forja = "rayo_ds"}
ARMAS[#ARMAS + 1] = {save = "v4bloque", nombre = "BLOQUE", icono = "candado", forja = "plataforma"}
ARMAS[#ARMAS + 1] = {save = "v4torreta", nombre = "TORRETA", icono = "dron", forja = "torreta"}
for k = #ARMAS - 2, #ARMAS do ARMAS[k].pref = ARMAS[k].nombre .. " "; ARMAS[k].clave = "arma" .. k end

-- ---------------------------------------------------------------- COFRES
G.V4.COFRES = {
    {mon = 25, tu = 1, txt = "COFRE DE MADERA! +25 Y 1 TUERCA", col = C.amarillo},
    {mon = 40, tu = 3, txt = "COFRE DE HIERRO! +40 Y 3 TUERCAS", col = C.cian},
    {mon = 80, tu = 5, txt = "COFRE DE ORO! +80 Y UN PODER", col = C.amarillo},
    {mon = 30, tu = 4, txt = "COFRE DOOMSITA! +DOOMSITA", col = C.morado, ds = true},
}
G.V4.NOM_COFRE = {"cofre4_1", "cofre4_2", "cofre4_3", "cofre4_4"}
function G.V4.tipoCofre()
    local r = rnd()
    if V3.doom then return (r < 0.5) and 4 or 3 end
    if N.etapa == ETAPAS or r < 0.08 then return 3 end
    if r < ((N.mundo >= 3) and 0.4 or 0.2) then return 2 end
    return 1
end
function G.V4.factorCofre() return (G.V4.FJ.tiene("amuleto") and 2 or 1) * (V3.doom and 2 or 1) end
function G.V4.sprCofre(it, sp, px)
    local k = (it.id >= 1 and it.id <= 4) and it.id or 1
    if k == 4 then px(it.x - 2, it.y, 14, 12, 0.8, 0.2, 1, 0.14 + 0.08 * sin(tiempo * 6)) end   -- el DOOMSITA brilla morado
    sp(Arte.s[G.V4.NOM_COFRE[k]], it.x - 1, it.y + 1)
    local b = floor(tiempo * 4 + it.x * 0.37) % 10   -- un brillito que recorre la tapa
    if b < 4 then px(it.x + 1 + b * 2, it.y + 2, 1, 1, 1, 1, 1, 0.9) end
end
function G.V4.abrirCofre(it)
    local V4 = G.V4
    local k = (it.id >= 1 and it.id <= 4) and it.id or 1
    local c = V4.COFRES[k]
    save.monedas = min(999999, save.monedas + c.mon); G.monedasEtapa = (G.monedasEtapa or 0) + c.mon
    V4.FJ.agregar("tuercas", c.tu)
    if k == 3 then soltarItem("poder", rnd(1, #PODERES), it.x, it.y - 6, 0, -120) end
    if c.ds then
        V3.darDoomsita(rnd(3, 5), it.x + 5, it.y)
        if G.LG then G.LG.ganar("cofre_ds") end
    end
    explosion(it.x + 5, it.y + 4, 12 + k * 3, (k == 4) and C.morado or C.amarillo, 70)
    avisar(c.txt, c.col, 1.8)
    sonar((k >= 3) and SFX.premioDoom or SFX.vida)
    -- la animacion: la tapa se levanta, sale luz y brincan monedas (4 a la vez como mucho; se reusan)
    local A, slot = V4.anims, nil
    for n = 1, 4 do
        local a = A[n]
        if not a then a = {t = 9}; A[n] = a end
        if a.t >= 1 then slot = a; break end
    end
    slot = slot or A[1]
    slot.t, slot.x, slot.y, slot.k = 0, floor(it.x - 1), floor(it.y + 1), k
    V4.FJ.guardar()
end
G.V4.COL_ORO = {C.amarillo, C.naranja, C.blanco}
G.V4.COL_DS = {{0.7, 0.2, 1}, {1, 0.15, 0.3}, {1, 0.7, 1}}
function G.V4.dibujarAnims()
    local V4 = G.V4
    local A = V4.anims
    for n = 1, #A do
        local a = A[n]
        if a.t < 1 then
            local p, x, y = a.t, a.x, a.y
            local ds = a.k == 4
            lg.setBlendMode("add")
            if ds then lg.setColor(0.8, 0.25, 1, (1 - p) * 0.35) else lg.setColor(1, 0.85, 0.3, (1 - p) * 0.35) end
            lg.polygon("fill", x + 3, y + 4, x + 9, y + 4, x + 13, y - 12, x - 1, y - 12)
            lg.setBlendMode("alpha")
            local fin = (p > 0.7) and (1 - (p - 0.7) / 0.3) or 1
            lg.setColor(1, 1, 1, fin)
            lg.draw(Arte.atlas, Arte.s[V4.NOM_COFRE[a.k] .. "c"].q, x, y + 4)
            lg.draw(Arte.atlas, Arte.s[V4.NOM_COFRE[a.k] .. "t"].q, x, y + 4, -min(1, p * 3) * 1.9, 1, 1, 0, 4)
            local cols = ds and V4.COL_DS or V4.COL_ORO
            for s = 0, 5 do
                local ang = s * 1.05 + p * 4
                local rr = 3 + p * 16
                local c = cols[s % 3 + 1]
                lg.setColor(c[1], c[2], c[3], 1 - p)
                lg.rectangle("fill", floor(x + 6 + cos(ang) * rr), floor(y + 3 + sin(ang) * rr * 0.7), 1, 1)
            end
            local c = ds and V4.COL_DS[1] or C.amarillo
            for s = -1, 1 do   -- monedas (o cristales) que brincan
                local h = p * 1.6
                lg.setColor(c[1], c[2], c[3], fin)
                lg.rectangle("fill", floor(x + 5 + s * 4 * p * 2), floor(y + 2 - (h - h * h) * 26), 2, 2)
            end
        end
    end
end

-- ---------------------------------------------------------------- TUERCAS: las sueltan los enemigos (y el PEDRUSCO, DOOMSITA)
G.V4.TUERCA_PROB = {robot = 0.3, escudito = 0.3, raton = 0.25, erizo = 0.25, pedrusco = 1}
G.V4.vencioBase = G.LGX.vencio
function G.LGX.vencio(tipo, combo)
    G.V4.vencioBase(tipo, combo)
    G.V4.alVencer(tipo)
end
function G.V4.alVencer(tipo)
    local V4 = G.V4
    if rnd() < (V4.TUERCA_PROB[tipo] or 0.1) then
        local n = (tipo == "pedrusco") and 2 or 1
        V4.FJ.agregar("tuercas", n)
        flotar((n > 1) and "+2 TUERCAS" or "+1 TUERCA", j.x - 12, j.y - 16, C.gris)
    end
    if tipo == "pedrusco" then
        if rnd() < 0.5 then V3.darDoomsita(1, j.x + 4, j.y - 4) end
        if G.LG then G.LG.sumar("pedrusco", 1) end
    end
end

-- ---------------------------------------------------------------- armas de la FORJA: RAYO DOOMSITA, BLOQUE y TORRETA
G.V4.armaAbiertaBase = NV.armaAbierta
function NV.armaAbierta(k)
    local a = ARMAS[k]
    if a and a.forja then return G.V4.FJ.cantidad(a.forja) > 0 end
    return G.V4.armaAbiertaBase(k)
end
G.V4.usarArmaBase = NV.usarArma
function NV.usarArma()
    local a = ARMAS[(save and save.arma) or 1]
    if a and a.forja then return G.V4.usarForja(a) end
    return G.V4.usarArmaBase()
end
G.V4.NO_TIENES = {rayo_ds = "SIN RAYOS: HAZLOS EN LA FORJA", plataforma = "SIN BLOQUES: HAZLOS EN LA FORJA", torreta = "SIN TORRETAS: HAZLAS EN LA FORJA"}
function G.V4.usarForja(a)
    if G.estado ~= "juego" or G.fase ~= "jugando" then return end
    local V4 = G.V4
    local F = V4.FJ
    if F.cantidad(a.forja) <= 0 then avisar(V4.NO_TIENES[a.forja], C.gris, 1.5); sonar(SFX.no); return end
    local ok
    if a.forja == "rayo_ds" then ok = V4.rayoDS()
    elseif a.forja == "plataforma" then ok = V4.ponerBloque()
    else ok = V4.ponerTorreta() end
    if ok then
        F.usar(a.forja, 1)
        if G.LG then
            G.LG.ganar("arma")
            if a.forja ~= "rayo_ds" then G.LG.sumar("bloques", 1) end
        end
    end
end
-- RAYO DOOMSITA: cruza la pantalla a tu altura y tumba a todos los que toca
function G.V4.rayoDS()
    local V4 = G.V4
    local cy = j.y + j.h / 2
    V4.rayo.t, V4.rayo.y = 0.45, floor(cy)
    for _, e in ipairs(enemigos) do
        if not e.muerto and e.entrando <= 0 and e.aparece <= 0 and abs(e.y + e.h / 2 - cy) < 12 then derrotar(e, 2) end
    end
    if jefe and not jefe.muriendo and abs(jefe.y + jefe.h / 2 - cy) < jefe.h / 2 + 10 then E.danarJefe(4) end
    if V3.pegable() then
        local mt = V3.mt
        if abs(mt.y + mt.h / 2 - cy) < mt.h / 2 + 10 then V3.danar(4) end
    end
    G.temblor = max(G.temblor, 0.3); G.flash = 0.12
    explosion(j.x + 4, cy, 20, C.morado, 120)
    sonar(SFX.boom)
    return true
end
-- BLOQUE: en el aire se pone debajo de tus pies; en el piso, un escalon enfrente (como en los juegos de bloques)
function G.V4.ponerBloque()
    local cx = j.x + j.w / 2
    local c, f
    if j.suelo then
        c = floor((cx + j.dir * 9) / T) + 1
        f = floor((j.y + j.h - 1 - OY) / T) + 1 - 2
    else
        c = floor(cx / T) + 1
        f = floor((j.y + j.h + 1 - OY) / T) + 1
    end
    if c < 2 or c > COLS - 1 or f < 3 or f > FILAS - 1 or N.grid[f][c] ~= 0 then
        avisar("AQUI NO SE PUEDE PONER", C.gris, 1); sonar(SFX.no); return false
    end
    N.grid[f][c] = 1
    if not j.suelo and j.vy >= 0 then j.y = OY + (f - 1) * T - j.h; j.vy = 0 end   -- te paras encima
    Arte.pintarNivel(N.canvas, N.mundo, N.grid)   -- (una vez al ponerlo; no cada cuadro)
    G.V4.nBloques = (G.V4.nBloques or 0) + 1
    explosion((c - 0.5) * T, OY + (f - 0.5) * T, 8, C.amarillo, 40)
    sonar(SFX.compra)
    return true
end
-- TORRETA: 20 segundos marea al enemigo mas cercano (y le pega al jefe)
function G.V4.ponerTorreta()
    local V4 = G.V4
    local slot
    for k = 1, 3 do
        local t = V4.torretas[k]
        if not t then t = {t = 0}; V4.torretas[k] = t end
        if t.t <= 0 then slot = t; break end
    end
    if not slot then avisar("YA HAY 3 TORRETAS", C.gris, 1); sonar(SFX.no); return false end
    slot.t, slot.disp, slot.zt, slot.n = 20, 0.5, 0, 0
    slot.x = max(T + 5, min(W - T - 5, floor(j.x + j.w / 2 + j.dir * 8)))
    slot.y = floor(j.y + j.h)
    slot.zx, slot.zy = slot.x, slot.y
    explosion(slot.x, slot.y - 4, 8, C.cian, 40)
    sonar(SFX.compra)
    return true
end
function G.V4.actualizarTorretas(dt)
    local V4 = G.V4
    for k = 1, #V4.torretas do
        local t = V4.torretas[k]
        if t.t > 0 then
            t.t = t.t - dt
            t.zt = max(0, t.zt - dt)
            t.disp = t.disp - dt
            if t.disp <= 0 then
                t.disp = 1.1
                t.n = t.n + 1
                local mejor, md = nil, 70 * 70
                for _, e in ipairs(enemigos) do
                    if not e.muerto and e.entrando <= 0 and e.aparece <= 0 then
                        local dx, dy = e.x + 5 - t.x, e.y + 5 - (t.y - 6)
                        local d = dx * dx + dy * dy
                        if d < md then md, mejor = d, e end
                    end
                end
                if mejor then
                    mejor.aturdido = max(mejor.aturdido, 2.5)
                    t.zx, t.zy, t.zt = mejor.x + 5, mejor.y + 5, 0.2
                    sonar(SFX.bala)
                elseif t.n % 2 == 0 and jefe and not jefe.muriendo and not jefe.escondido then
                    E.danarJefe(1)
                    t.zx, t.zy, t.zt = jefe.x + jefe.w / 2, jefe.y + jefe.h / 2, 0.2
                elseif t.n % 2 == 0 and V3.pegable() then
                    V3.danar(1)
                    t.zx, t.zy, t.zt = V3.mt.x + V3.mt.w / 2, V3.mt.y + V3.mt.h / 2, 0.2
                end
            end
        end
    end
end
function G.V4.dibujarTorretas()
    local V4 = G.V4
    for k = 1, #V4.torretas do
        local t = V4.torretas[k]
        if t.t > 0 and not (t.t < 3 and floor(tiempo * 8) % 2 == 0) then
            local x, y = t.x, t.y
            lg.setColor(0.2, 0.2, 0.26); lg.rectangle("fill", x - 4, y - 3, 8, 3)
            lg.setColor(0.45, 0.48, 0.58); lg.rectangle("fill", x - 3, y - 8, 6, 5)
            lg.setColor(0.7, 0.74, 0.85); lg.rectangle("fill", x - 3, y - 8, 6, 1)
            lg.setColor(0.75, 0.3, 1, 0.6 + 0.4 * sin(tiempo * 9)); lg.rectangle("fill", x - 1, y - 7, 2, 2)
            lg.setColor(1, 0.85, 0.3); lg.rectangle("fill", x, y - 11, 1, 3)
            if t.zt > 0 then
                lg.setColor(0.8, 0.5, 1, t.zt * 5); lg.line(x + 0.5, y - 10, t.zx, t.zy)
                lg.setColor(1, 1, 1, t.zt * 5); lg.rectangle("fill", t.zx - 1, t.zy - 1, 2, 2)
            end
        end
    end
end

-- ---------------------------------------------------------------- golpes a jefes con la ASPIRADORA DOOMSITA
G.V4.danarJefeBase = E.danarJefe
function E.danarJefe(n)
    if n and n > 0 and G.V4.FJ.tiene("asp_ds") then n = n + 1 end
    return G.V4.danarJefeBase(n)
end
G.V4.danarReyBase = V3.danar
function V3.danar(n)
    if n and n > 0 and G.V4.FJ.tiene("asp_ds") then n = n + 1 end
    return G.V4.danarReyBase(n)
end

-- ---------------------------------------------------------------- DOOMSDAY 2: el choque de planetas
G.V4.empezarBase = V3.empezar
function V3.empezar()
    local V4 = G.V4
    if not V4.EV.activo() then V3.pend = nil; return end   -- (4.0) el evento termino el 28 de febrero de 2027
    V4.empezarBase()
    V4.EV.limpiarLluvia()
    V4.pedT = 5
    for k = 1, 2 do soltarItem("cofre", 4, 40 + k * 40 + rnd(0, 30), OY + 20, (rnd() - 0.5) * 60, -60) end   -- 2 COFRES DOOMSITA
end
-- el REY DEL FIN en la pelea: ahora es el de evento.lua (TRAJE AZUL, CAPA y MASCARA DE METAL)
G.V4.reyBase = V3.dibujarRey   -- (antes) el REY de rectangulos con casco azul de la 3.0
function V3.dibujarRey(x, y, s, golpe)
    local R = G.V4.rey
    R.on, R.x, R.y, R.s, R.golpe = true, x, y, s, golpe
end
G.V4.dibujarBase = V3.dibujar
function V3.dibujar()
    local V4 = G.V4
    local R = V4.rey
    R.on = false
    local d = V3.doom
    if d and not V3.cine() then   -- la lluvia de pedazos de planeta (dentro del nivel, sin tapar el marcador)
        lg.push(); lg.translate(T, OY); V4.EV.dibujarLluvia(W - 2 * T, PISO - OY); lg.pop()
    end
    V4.dibujarBase()
    if R.on then
        local modo = (d and d.fase == "rey" and d.cuenta and d.cuenta < 10) and "furia" or "parado"
        V4.EV.dibujarVillano(R.x, R.y - 2, R.s, tiempo, modo, R.golpe)
    end
end
-- la escena de cine: los planetas chocan detras del REY DEL FIN
G.V4.DICE = {
    aviso = {{"LOS PLANETAS", "VAN A CHOCAR!"}, {"Y MI BASURA", "SERA TU FIN!"}},
    rey = {{"NOOOO!", "VOLVERE..."}},
    huye = {{"ME VOY...", "POR AHORA!"}},
}
G.V4.cineBase = V3.dibujarCine   -- (antes) el REY sobre fondo negro
function V3.dibujarCine()
    local d = V3.doom
    if not V3.cine() then return end
    local V4 = G.V4
    local EV = V4.EV
    local ini = d.fase == "aviso"
    local total = ini and V3.INTRO or V3.FINAL
    if ini then
        EV.dibujarChoque(d.t, 0, 0, W + 40, H, 1)   -- (mas ancho: los planetas quedan a la derecha del REY)
        if d.t > 2 then V4.vioChoque = true; if G.LG then G.LG.ganar("choque") end end
    else
        EV.dibujarChoque(d.t + 3, 0, 0, W + 40, H, 0.7)   -- queda el planeta ardiendo
        lg.setColor(0, 0, 0, 0.35); lg.rectangle("fill", 0, 0, W, H)
    end
    local modo, ry, flash = "parado", 34, false
    if ini then ry = 34 - max(0, 1 - d.t * 1.5) * 50; modo = (d.t > 1.6) and "risa" or "parado"
    elseif d.res == "rey" then ry = 34 + d.t * 8; modo = "derrota"; flash = d.t < 1.2 and floor(tiempo * 12) % 2 == 0
    else ry = 34 - d.t * 14; modo = "risa" end
    EV.dibujarVillano(46 + floor(sin(tiempo * 37) + 0.5), ry, 1.6, tiempo, modo, flash)
    -- lo que dice el rey
    local lista = V4.DICE[ini and "aviso" or d.res] or V4.DICE.huye
    local n = min(#lista, floor(d.t / (total / #lista)) + 1)
    local l = lista[n]
    lg.setColor(0, 0, 0, 0.75); lg.rectangle("fill", 8, 136, W - 16, 36)
    color(C.azul); lg.rectangle("line", 8.5, 136.5, W - 17, 35)
    textoCentro(l[1], 141, 2, C.blanco)
    textoCentro(l[2], 156, 2, (d.res == "rey") and C.amarillo or C.rojo)
    -- barras de cine
    local bh = floor(min(1, d.t * 3) * 24)
    lg.setColor(0, 0, 0, 1); lg.rectangle("fill", 0, 0, W, bh); lg.rectangle("fill", 0, H - bh, W, bh)
    color(C.rojo, 0.8); lg.rectangle("fill", 0, bh - 1, W, 1); lg.rectangle("fill", 0, H - bh, W, 1)
    if bh >= 24 then
        local fl = floor(tiempo * 6) % 2 == 0
        if ini then
            textoCentro("!! CHOQUE DE PLANETAS !!", 5, 1, fl and C.rojo or C.amarillo)
            textoCentro("EL REY DEL FIN DICE:", 14, 1, C.azul)
            textoCentro(V3.cad("cineA", V3.CUENTA, "EL DOOMSDAY! AGUANTA ", V3.CUENTA, " SEGUNDOS"), H - 15, 1, C.amarillo)
        else
            textoCentro("- EL REY DEL FIN -", 10, 1, C.azul)
            textoCentro((d.res == "rey") and "DERROTASTE AL REY DEL FIN!" or "SOBREVIVISTE AL DOOMSDAY!", H - 15, 1, C.amarillo)
        end
    end
end

-- ---------------------------------------------------------------- cada etapa y cada cuadro
G.V4.iniciarBase = E.iniciar
function E.iniciar(m, e, sinFin)
    local V4 = G.V4
    G.V4.iniciarBase(m, e, sinFin)
    if not V4.EV.activo() then V3.pend = nil; V3.forzar = nil end   -- (4.0) sin evento ya no llega el DOOMSDAY
    for k = 1, #V4.torretas do V4.torretas[k].t = 0 end
    for k = 1, #V4.anims do V4.anims[k].t = 9 end
    V4.rayo.t, V4.escT, V4.pedT = 0, 0, 6
    local F = V4.FJ
    if F.tiene("casco") then j.escudo = true end            -- CASCO DE TUERCAS: empiezas con ESCUDO
    if F.tiene("tanque") then j.tanqueGrande = true end      -- TANQUE DE TUERCAS: +2 lugares
end
G.V4.olaBase = E.olaEnemigos
function E.olaEnemigos()
    G.V4.olaBase()
    if not G.V4.EV.activo() then V3.pend = nil end
end
G.V4.actBase = E.actualizar
function E.actualizar(dt)
    G.V4.actBase(dt)
    if G.estado == "juego" then G.V4.actualizar(dt) end
end
function G.V4.actualizar(dt)
    local V4 = G.V4
    local F = V4.FJ
    local d = V3.doom
    -- el marcador de las armas de la FORJA (no se guarda en partida.lua: lo guarda la FORJA)
    save.v4rayo, save.v4bloque, save.v4torreta = F.cantidad("rayo_ds"), F.cantidad("plataforma"), F.cantidad("torreta")
    for k = 1, #V4.anims do local a = V4.anims[k]; if a.t < 1 then a.t = a.t + dt end end
    if V4.rayo.t > 0 then V4.rayo.t = V4.rayo.t - dt end
    local llueve = d ~= nil and (d.fase == "pelea" or d.fase == "rey" or d.fase == "trans")
    if llueve then V4.lluT = 3 end
    if V4.lluT and V4.lluT > 0 then V4.lluT = V4.lluT - dt; V4.EV.lluvia(dt, llueve and 25 or 0) end   -- (sin DOOMSDAY no se mueve nada)
    if V3.cine() or G.fase ~= "jugando" then return end
    -- BOQUILLA y ASPIRADORA DOOMSITA: aspiran mas fuerte
    local extra = F.tiene("asp_ds") and 1.1 or (F.tiene("boquilla") and 0.5 or 0)
    if extra > 0 and j.aspirando then
        for _, e in ipairs(enemigos) do
            if e.enHaz and not e.muerto and e.entrando <= 0 then e.succ = min(1, e.succ + extra * dt) end
        end
    end
    -- ARMADURA DOOMSITA: el ESCUDO se recarga solo cada 20 segundos
    if F.tiene("armadura_ds") and not j.escudo then
        V4.escT = V4.escT + dt
        if V4.escT >= 20 then
            V4.escT = 0; j.escudo = true
            flotar("ESCUDO!", j.x - 8, j.y - 10, C.cian); sonar(SFX.poder)
        end
    else V4.escT = 0 end
    -- BOTIQUIN: se usa solo si te queda 1 corazon
    if j.cor == 1 and j.inv > 0 and maxCorazones() > 1 and F.cantidad("botiquin") > 0 then
        F.usar("botiquin", 1)
        j.cor = j.cor + 1
        avisar("BOTIQUIN! +1 CORAZON", C.rosa, 1.5); sonar(SFX.vida)
    end
    V4.actualizarTorretas(dt)
    -- PEDRUSCOS: pedazos de planeta que caen en el DOOMSDAY y caminan
    if d and (d.fase == "pelea" or d.fase == "rey") then
        V4.pedT = V4.pedT - dt
        if V4.pedT <= 0 then
            V4.pedT = 6 + rnd() * 3
            local vivos = 0
            for k = 1, #enemigos do if not enemigos[k].muerto then vivos = vivos + 1 end end
            if vivos < 7 then
                local x = rnd(T + 8, W - T - 20)
                nuevoEnemigo("pedrusco", x, OY + 4)
                explosion(x + 5, OY + 8, 10, C.naranja, 60)
            end
        end
    end
end
-- lo nuevo se dibuja encima del nivel y debajo del DOOMSDAY (V3.dibujar va despues)
G.V4.juegoOrig = V3.juegoBase
V3.juegoBase = function()
    G.V4.juegoOrig()
    G.V4.dibujarJuego()
end
function G.V4.dibujarJuego()
    local V4 = G.V4
    if V3.cine() then return end
    V4.dibujarTorretas()
    V4.dibujarAnims()
    if V4.rayo.t > 0 then
        local a = min(1, V4.rayo.t * 4)
        lg.setColor(0.7, 0.2, 1, 0.55 * a); lg.rectangle("fill", T, V4.rayo.y - 4, W - 2 * T, 8)
        lg.setColor(1, 0.35, 0.5, 0.8 * a); lg.rectangle("fill", T, V4.rayo.y - 2, W - 2 * T, 4)
        lg.setColor(1, 1, 1, a); lg.rectangle("fill", T, V4.rayo.y - 1, W - 2 * T, 2)
    end
    lg.setColor(1, 1, 1, 1)
end

-- ---------------------------------------------------------------- titulo: el EVENTO y lo NUEVO se turnan con el subtitulo
G.V4.NOVEDAD = "NUEVO 4.0: CHOQUE DE PLANETAS!"
G.V4.NOVEDAD2 = "FORJA, COFRES, BLOQUES Y MAS!"
-- (antes) solo MENU3.SUB = "LA ASPIRADORA DE MAXIMOTO GAMES"
function G.V4.subtitulo()
    local fase = floor(tiempo / 3) % 6
    if fase % 2 == 0 then
        local EV = G.V4.EV
        return EV.textoAviso(), EV.activo() and ((floor(tiempo * 3) % 2 == 0) and C.rojo or C.amarillo) or C.gris
    elseif fase == 1 then return G.V4.NOVEDAD, C.naranja
    elseif fase == 3 then return G.V4.NOVEDAD2, C.cian end
    return MENU3.SUB, C.blanco
end
table.insert(TITULO_OPS, #TITULO_OPS, "FORJA")   -- antes de SALIR
table.insert(PAUSA_OPS, #PAUSA_OPS, "FORJA")     -- antes de SALIR AL MAPA
-- (antes) Dib.PIE_COMPRAR = {"A", "COMPRAR", "B", "SALIR", "L1/R1", "PESTANA"}
Dib.PIE_COMPRAR = {"A", "COMPRAR", "B", "SALIR", "X", "FORJA"}   -- (4.0)
Dib.PIE_PONER = {"A", "PONER", "B", "SALIR", "X", "FORJA"}       -- (4.0)

-- ---------------------------------------------------------------- LOGROS de la 4.0 (los revisa G.LGX.revisar)
function G.V4.revisarLogros(LG)
    local F = G.V4.FJ
    if not F then return end
    LG.progreso("forja_1", F.fabricadas or 0, 1)
    LG.progreso("forja_10", F.fabricadas or 0)
    if F.tiene("asp_ds") then LG.ganar("asp_ds") end
end

-- ---------------------------------------------------------------- LA FORJA: iconos y recetas
G.V4.ICONO = {}
do
    local g = love.graphics
    local I = G.V4.ICONO
    local function asp(x, y, c1, c2)
        g.setColor(0.35, 0.37, 0.45); g.rectangle("fill", x + 2, y + 5, 6, 8)
        g.setColor(c1[1], c1[2], c1[3]); g.rectangle("fill", x + 3, y + 6, 4, 6)
        g.setColor(0.6, 0.62, 0.7); g.rectangle("fill", x + 8, y + 8, 4, 2)
        g.setColor(c2[1], c2[2], c2[3]); g.polygon("fill", x + 11, y + 6, x + 15, y + 4, x + 15, y + 14, x + 11, y + 12)
        g.setColor(1, 1, 1, 0.5); g.rectangle("fill", x + 3, y + 6, 1, 3)
    end
    local function peto(x, y, c1, c2)
        g.setColor(c1[1] * 0.6, c1[2] * 0.6, c1[3] * 0.6); g.rectangle("fill", x + 1, y + 2, 4, 4); g.rectangle("fill", x + 11, y + 2, 4, 4)
        g.setColor(c1[1], c1[2], c1[3]); g.polygon("fill", x + 3, y + 2, x + 13, y + 2, x + 13, y + 11, x + 8, y + 15, x + 3, y + 11)
        g.setColor(c2[1], c2[2], c2[3]); g.rectangle("fill", x + 7, y + 4, 2, 8)
        g.setColor(1, 1, 1, 0.45); g.rectangle("fill", x + 4, y + 3, 2, 6)
    end
    local TU, DS, DS2 = {0.75, 0.78, 0.86}, {0.62, 0.2, 0.9}, {1, 0.2, 0.35}
    I.boquilla = function(x, y) asp(x, y, TU, {0.5, 0.95, 1}) end
    I.asp_ds = function(x, y)
        g.setColor(0.8, 0.2, 1, 0.3 + 0.15 * math.sin(tiempo * 5)); g.circle("fill", x + 8, y + 9, 8, 12)
        asp(x, y, DS, DS2)
    end
    I.casco = function(x, y)
        g.setColor(TU[1], TU[2], TU[3]); g.arc("fill", x + 8, y + 10, 7, math.pi, 2 * math.pi, 12); g.rectangle("fill", x + 1, y + 10, 14, 2)
        g.setColor(0.5, 0.95, 1); g.rectangle("fill", x + 4, y + 7, 8, 2)
        g.setColor(1, 1, 1, 0.5); g.rectangle("fill", x + 4, y + 4, 2, 2)
    end
    I.armadura_ds = function(x, y) peto(x, y, DS, DS2) end
    I.rayo_ds = function(x, y)
        g.setColor(DS[1], DS[2], DS[3]); g.polygon("fill", x + 9, y + 1, x + 3, y + 9, x + 8, y + 9, x + 6, y + 15, x + 13, y + 6, x + 8, y + 6)
        g.setColor(1, 0.75, 1); g.polygon("fill", x + 9, y + 3, x + 6, y + 8, x + 8, y + 8)
    end
    I.botiquin = function(x, y)
        g.setColor(1, 1, 1); g.rectangle("fill", x + 2, y + 4, 12, 10)
        g.setColor(0.95, 0.27, 0.3); g.rectangle("fill", x + 7, y + 5, 2, 8); g.rectangle("fill", x + 4, y + 8, 8, 2)
        g.setColor(0.6, 0.6, 0.65); g.rectangle("fill", x + 6, y + 2, 4, 2)
    end
    I.plataforma = function(x, y)
        g.setColor(0.62, 0.42, 0.2); g.rectangle("fill", x + 1, y + 6, 14, 6)
        g.setColor(0.85, 0.62, 0.32); g.rectangle("fill", x + 1, y + 6, 14, 2)
        g.setColor(0.4, 0.25, 0.1); g.rectangle("fill", x + 5, y + 8, 1, 4); g.rectangle("fill", x + 10, y + 8, 1, 4)
        g.setColor(TU[1], TU[2], TU[3]); g.rectangle("fill", x + 2, y + 9, 1, 1); g.rectangle("fill", x + 13, y + 9, 1, 1)
    end
    I.torreta = function(x, y)
        g.setColor(0.2, 0.2, 0.26); g.rectangle("fill", x + 3, y + 12, 10, 3)
        g.setColor(0.45, 0.48, 0.58); g.rectangle("fill", x + 4, y + 5, 8, 7)
        g.setColor(0.75, 0.3, 1); g.rectangle("fill", x + 7, y + 7, 2, 2)
        g.setColor(1, 0.85, 0.3); g.rectangle("fill", x + 8, y + 1, 1, 4)
    end
    I.tanque = function(x, y)
        g.setColor(0.35, 0.37, 0.45); g.rectangle("fill", x + 4, y + 2, 8, 13)
        g.setColor(0.5, 0.95, 1); g.rectangle("fill", x + 5, y + 6, 6, 8)
        g.setColor(TU[1], TU[2], TU[3]); g.rectangle("fill", x + 3, y + 1, 10, 2)
        g.setColor(1, 1, 1, 0.6); g.rectangle("fill", x + 6, y + 7, 1, 5)
    end
    I.amuleto = function(x, y)
        g.setColor(1, 0.85, 0.3); g.line(x + 4, y + 1, x + 8, y + 6, x + 12, y + 1)
        g.setColor(DS[1], DS[2], DS[3]); g.polygon("fill", x + 8, y + 5, x + 13, y + 10, x + 8, y + 15, x + 3, y + 10)
        g.setColor(1, 0.7, 1); g.rectangle("fill", x + 7, y + 8, 2, 2)
    end
    I.gorro_planeta = function(x, y)
        g.setColor(1, 1, 1, 1); g.draw(Arte.atlas, Arte.s.planetaG.q, x + 8, y + 8, 0, 1.4, 1.4, 5.5, 3.5)
    end
    I.vender = function(x, y)
        g.setColor(1, 0.85, 0.25); g.circle("fill", x + 10, y + 10, 5, 12)
        g.setColor(1, 0.95, 0.55); g.rectangle("fill", x + 9, y + 7, 2, 6)
        g.setColor(TU[1], TU[2], TU[3]); g.circle("fill", x + 5, y + 5, 4, 6)
        g.setColor(0.25, 0.25, 0.3); g.circle("fill", x + 5, y + 5, 1.5, 6)
    end
end
G.V4.RECETAS = {
    {id = "boquilla", nombre = "BOQUILLA DE TUERCAS", cat = "ARMAS", txt = "ASPIRAS 35% MAS FUERTE",
     costo = {tuercas = 6, monedas = 120}},
    {id = "asp_ds", nombre = "ASPIRADORA DOOMSITA", cat = "ARMAS", txt = "ASPIRAS DOBLE Y +1 DANO A JEFES",
     costo = {doomsita = 30, tuercas = 12}, requiere = "boquilla"},
    {id = "casco", nombre = "CASCO DE TUERCAS", cat = "ARMADURAS", txt = "EMPIEZAS CADA ETAPA CON ESCUDO",
     costo = {tuercas = 5, monedas = 100}},
    {id = "armadura_ds", nombre = "ARMADURA DOOMSITA", cat = "ARMADURAS", txt = "EL ESCUDO VUELVE CADA 20 SEG",
     costo = {doomsita = 25, tuercas = 10}, requiere = "casco"},
    {id = "rayo_ds", nombre = "RAYO DOOMSITA", cat = "MUNICION", txt = "X/Y: TUMBA A TODOS EN TU FILA",
     costo = {doomsita = 10, tuercas = 2}, cuantos = 3, max = 9},
    {id = "botiquin", nombre = "BOTIQUIN", cat = "MUNICION", txt = "+1 CORAZON SI TE QUEDA 1",
     costo = {tuercas = 3, monedas = 50}, cuantos = 2, max = 4},
    {id = "plataforma", nombre = "BLOQUES", cat = "BLOQUES", txt = "X/Y: PON UNA PLATAFORMA",
     costo = {tuercas = 2, monedas = 20}, cuantos = 4, max = 16},
    {id = "torreta", nombre = "TORRETA", cat = "BLOQUES", txt = "X/Y: MAREA ENEMIGOS 20 SEG",
     costo = {tuercas = 8, monedas = 60}, cuantos = 2, max = 6},
    {id = "tanque", nombre = "TANQUE DE TUERCAS", cat = "OBJETOS", txt = "SIEMPRE TANQUE GRANDE (+2)",
     costo = {tuercas = 8, monedas = 150}},
    {id = "amuleto", nombre = "AMULETO DE COFRES", cat = "OBJETOS", txt = "SALEN EL DOBLE DE COFRES",
     costo = {doomsita = 15, tuercas = 5}},
    {id = "gorro_planeta", nombre = "CASCO DE PLANETA", cat = "OBJETOS", txt = "GORRO NUEVO PARA TU ROBOT",
     costo = {doomsita = 20, tuercas = 6}},
    {id = "vender", nombre = "VENDER 5 TUERCAS", cat = "OBJETOS", txt = "TE PAGAN 40 MONEDAS",
     costo = {tuercas = 5}, repetir = true},
}
for _, r in ipairs(G.V4.RECETAS) do r.icono = G.V4.ICONO[r.id] end
G.V4.ARMA_DE = {rayo_ds = "v4rayo", plataforma = "v4bloque", torreta = "v4torreta"}
function G.V4.alFabricar(id)
    local V4 = G.V4
    if id == "vender" then
        save.monedas = min(999999, save.monedas + 40)
    elseif id == "gorro_planeta" then
        for i, gr in ipairs(Arte.GORROS) do
            if gr.forja then save.gorros[i] = true; save.gorro = i end
        end
        V3.tallerVer = (V3.tallerVer or 0) + 1
    elseif V4.ARMA_DE[id] then   -- la que acabas de hacer queda lista en X/Y
        for k, a in ipairs(ARMAS) do if a.save == V4.ARMA_DE[id] then save.arma = k end end
    end
    guardar()
end
G.V4.FJ = require("forja")
G.V4.FJ.iniciar({
    juego = "aspirabot", ancho = W, alto = H,
    materiales = {
        {id = "doomsita", nombre = "DOOMSITA", corto = "DOOMSITA", col = {0.7, 0.25, 1},
         tener = function() return save and save.doomsita or 0 end,
         gastar = function(n) save.doomsita = max(0, (save.doomsita or 0) - n) end},
        {id = "tuercas", nombre = "TUERCAS", corto = "TUERCAS", col = {0.75, 0.78, 0.86}},   -- las guarda la FORJA
        {id = "monedas", nombre = "MONEDAS", corto = "MONEDAS", col = C.amarillo,
         tener = function() return save and save.monedas or 0 end,
         gastar = function(n) save.monedas = max(0, save.monedas - n) end},
    },
    recetas = G.V4.RECETAS,
    sonarMenu = function() sonar(SFX.menu) end,
    alFabricar = G.V4.alFabricar,
    alCerrar = function() V3.tallerVer = (V3.tallerVer or 0) + 1 end,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.oscuro, fondo = C.fondo},
})
G.V4.FJ.enganchar()
-- (4.0) fin

-- MaximotOS: MENU RAPIDO (SELECT en la consola, F1 en la PC): seguir, guardar, cargar, brillo, volumen, salir, apagar
require("menurapido").poner({nombre = "ASPIRABOT", guardar = function() if save then guardar() end end})
