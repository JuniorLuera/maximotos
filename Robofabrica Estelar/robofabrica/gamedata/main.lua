-- =====================================================================
-- ROBOFABRICA ESTELAR  -  juego original para MaximotOS (LOVE 11.5)
-- (idea de Maximo) un juego TYCOON: una estacion espacial de robots que crece.
-- =====================================================================
-- Empiezas con una sola maquina de tuercas en una estacion vacia.
--   * Cada maquina FABRICA cosas y te da dinero. Al principio la prendes tu (A).
--   * CONTRATA UN ROBOT para cada maquina y trabaja sola, aunque no toques nada.
--   * MEJORA las maquinas (nivel 1 a 200). En los niveles 10, 25, 50, 100, 150 y 200 ganan x2.
--   * Abre 6 ZONAS: Taller de Tuercas, Fabrica de Chips, Invernadero Lunar,
--     Lab de Cristales, Astillero y Nucleo Estelar (4 maquinas cada una).
--   * CAJAS ESPACIALES caen del cielo: atrapalas con B (monedas, turbo o ayudantes).
--   * MEJORAS de la estacion, 18 LOGROS (cada uno +5% de dinero) y la SUPERNOVA:
--     empiezas de nuevo pero con ESTRELLAS que dan +10% de dinero cada una para siempre.
--   * Se guarda solo, y tus robots siguen ganando un rato mientras no juegas.
-- VERSION 2 (mucho contenido nuevo):
--   * 4 ZONAS MAS (10 en total, 40 maquinas): Panaderia Espacial, Fabrica de Juguetes,
--     Fundicion de Meteoritos y Portal Cuantico.
--   * ENCARGOS: 3 misiones a la vez que dan dinero y TORNILLOS DORADOS.
--   * INVENTOS: se compran con tornillos dorados y NO se pierden en la supernova.
--   * EVENTOS: lluvia de meteoritos, hora loca y naves alien de visita.
--   * CAJAS DORADAS, SOMBREROS y COLORES para los robots, y 38 LOGROS.
-- VERSION 3.0 (3.0):
--   * DOOMSDAY: lluvia de METEORITOS GIGANTES sobre la fabrica con cuenta regresiva.
--     A dispara el LASER, X pone un ESCUDO, Y manda un ROBOT REPARADOR. Si aguantas: premio enorme,
--     CASCO DOOMSDAY para los robots y TROFEO DOOMSDAY en la pared.
--     Al final baja EL REY DEL FIN (jefe): si lo derrotas el premio es todavia mas grande.
--   * Evento FIESTA ROBOT (todo gana x3), mejora BONO DE ROBOTS, invento ESCUDO ESTELAR,
--     color LAVA, 3 logros nuevos y textos/iconos que ya no hacen basura en cada cuadro.
--   * COMETA DORADO (atrapalo con B), invento GATO ROBOT, sombrero AUDIFONOS, color MENTA,
--     estrellas fugaces, 2 logros mas, letreros que no se enciman y mucha menos basura
--     por cuadro (colores, textos y listas se guardan en vez de hacerse otra vez).
--
-- Consola: cruceta izq/der elige maquina, arriba/abajo (o L1/R1) cambia de zona,
--          A fabrica/compra, X mejora (dejalo apretado), Y contrata robot,
--          B atrapa la caja, START menu de la estacion, SELECT menu rapido, SELECT+START salir
-- PC:      flechas/WASD, Z o espacio = A, X = B, C = X, V = Y, Q/E = L1/R1, Enter = START,
--          Esc = menu, F1 = menu rapido, F11 pantalla completa
-- =====================================================================
local W, H = 240, 240        -- la pantalla del juego (en la consola 720 = 240 x 3)
local canvas
local escala, offX, offY = 3, 0, 0
local rnd = love.math.random
local tiempo = 0
local floor, min, max, sin, cos, abs, sqrt = math.floor, math.min, math.max, math.sin, math.cos, math.abs, math.sqrt
local lg = love.graphics

-- ------------------------------------------------------------------ colores
local C = {
    fondo    = {0.04, 0.04, 0.09},
    panel    = {0.10, 0.10, 0.19},
    panel2   = {0.15, 0.14, 0.27},
    negro    = {0, 0, 0},
    blanco   = {1, 1, 1},
    gris     = {0.55, 0.55, 0.68},
    oscuro   = {0.25, 0.25, 0.36},
    rojo     = {1, 0.27, 0.32},
    naranja  = {1, 0.6, 0.15},
    amarillo = {1, 0.86, 0.2},
    verde    = {0.27, 0.88, 0.5},
    azul     = {0.27, 0.55, 1},
    morado   = {0.65, 0.4, 1},
    rosa     = {1, 0.45, 0.75},
    cian     = {0.35, 0.92, 1},
}
local ARCOIRIS = {C.rojo, C.naranja, C.amarillo, C.verde, C.azul, C.morado}
local function color(c, a) lg.setColor(c[1], c[2], c[3], a or 1) end
-- (antes) local function mezcla(a, b, t) return {a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t} end
-- (3.0) el color mezclado se guarda: la misma mezcla regresa la misma tabla (sin basura cada cuadro)
local MEZCLA = setmetatable({}, {__mode = "k"})
local function mezcla(a, b, t)
    local ma = MEZCLA[a]
    if not ma then ma = setmetatable({}, {__mode = "k"}); MEZCLA[a] = ma end
    local mb = ma[b]
    if not mb then mb = {}; ma[b] = mb end
    local r = mb[t]
    if not r then r = {a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t}; mb[t] = r end
    return r
end

-- ------------------------------------------------------------------ fuente pixel 3x5 (la misma de los otros juegos Maximot)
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
    ["-"]={"000","000","111","000","000"}, [":"]={"0","1","0","1","0"}, ["x"]={"000","101","010","101","000"},
    ["+"]={"000","010","111","010","000"}, ["/"]={"001","001","010","100","100"}, ["%"]={"101","001","010","100","101"},
    [","]={"00","00","00","01","10"}, ["?"]={"110","001","010","000","010"}, [">"]={"100","010","001","010","100"},
    ["<"]={"001","010","100","010","001"}, [" "]={"00","00","00","00","00"},
    ["$"]={"011","110","010","011","110"}, ["("]={"01","10","10","10","01"}, [")"]={"10","01","01","01","10"},
    ["^"]={"010","101","000","000","000"}, ["="]={"000","111","000","111","000"},
}
local FUENTE = {img = nil, raro = nil}

-- una fuente de imagen hecha con los glifos: 1 llamada por texto (rapido en la consola)
local function crearFuente()
    local orden = {}
    for ch in pairs(GLIFOS) do orden[#orden + 1] = ch end
    table.sort(orden)
    local total = 1
    for _, ch in ipairs(orden) do total = total + #GLIFOS[ch][1] + 1 end
    local d = love.image.newImageData(total, 5)
    local x = 0
    local function separador() for y = 0, 4 do d:setPixel(x, y, 1, 0, 1, 1) end; x = x + 1 end
    separador()
    for _, ch in ipairs(orden) do
        local g = GLIFOS[ch]
        for f = 1, 5 do
            for c = 1, #g[1] do
                if g[f]:sub(c, c) == "1" then d:setPixel(x + c - 1, f - 1, 1, 1, 1, 1) end
            end
        end
        x = x + #g[1]
        separador()
    end
    FUENTE.img = lg.newImageFont(d, table.concat(orden), 1)
    FUENTE.img:setFilter("nearest", "nearest")
    local esc = table.concat(orden):gsub("[%%%^%$%(%)%.%[%]%*%+%-%?]", "%%%0")
    FUENTE.raro = "[^" .. esc .. "]"
end

local function glifo(ch) return GLIFOS[ch] or GLIFOS[" "] end
-- (antes) local function textoAncho(s, t)
-- (antes)     s = tostring(s)
-- (antes)     local w = 0
-- (antes)     for i = 1, #s do w = w + #glifo(s:sub(i, i))[1] + 1 end
-- (antes)     return max(0, w - 1) * (t or 1)
-- (antes) end
local ANCHO_BYTE = {}   -- (3.0) ancho de cada letra por su numero: sin cortar el texto letra por letra
for b = 0, 255 do ANCHO_BYTE[b] = #glifo(string.char(b))[1] + 1 end
local sbyte = string.byte
local function textoAncho(s, t)
    if type(s) ~= "string" then s = tostring(s) end
    local w = 0
    for i = 1, #s do w = w + ANCHO_BYTE[sbyte(s, i)] end
    return max(0, w - 1) * (t or 1)
end
local function texto(s, x, y, t, col, a)
    t = t or 1
    if col then color(col, a) end
    s = tostring(s)
    if s:find(FUENTE.raro) then s = s:gsub(FUENTE.raro, " ") end
    lg.setFont(FUENTE.img)
    lg.print(s, floor(x), floor(y), 0, t, t)
end
local function textoCentro(s, y, t, col, a) texto(s, (W - textoAncho(s, t)) / 2, y, t, col, a) end
local function textoCentroEn(s, cx, y, t, col, a) texto(s, cx - textoAncho(s, t) / 2, y, t, col, a) end
local function textoSombra(s, x, y, t, col)
    texto(s, x + (t or 1), y + (t or 1), t, C.negro, 0.7); texto(s, x, y, t, col)
end
local function textoArcoiris(s, y, t, ondula)
    local x = floor((W - textoAncho(s, t)) / 2)
    for i = 1, #s do
        local dy = ondula and floor(sin(tiempo * 3 + i * 0.6) * 2) or 0
        local ch = s:sub(i, i)
        texto(ch, x + t, y + dy + t, t, C.negro, 0.6)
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

-- numeros grandes: 1.5K = mil quinientos, M = millones, MM = miles de millones, B = billones
-- (antes) local SUFIJOS = {"", "K", "M", "MM", "B", "KB", "T", "KT", "C"}
-- C = cuatrillones, Q = quintillones, S = sextillones, SP = septillones (las zonas nuevas llegan muy alto)
local SUFIJOS = {"", "K", "M", "MM", "B", "KB", "T", "KT", "C", "KC", "Q", "KQ", "S", "KS", "SP", "KSP"}
local function num(n)
    n = n or 0
    if n ~= n or n == math.huge then return "MUCHO" end
    if n < 1000 then
        if n < 10 and n ~= floor(n) then return string.format("%.1f", floor(n * 10) / 10) end
        return tostring(floor(n))
    end
    local k = 1
    while n >= 1000 and k < #SUFIJOS do n = n / 1000; k = k + 1 end
    local s
    if n >= 100 then s = tostring(floor(n))
    -- (antes) elseif n >= 10 then s = string.format("%.1f", floor(n * 10) / 10)
    -- (antes) else s = string.format("%.2f", floor(n * 100) / 100) end
    elseif n >= 10 then s = string.format("%.1f", floor(n * 10 + 1e-6) / 10)        -- (el 1e-6 evita que 4.5 salga 4.49)
    else s = string.format("%.2f", floor(n * 100 + 1e-6) / 100) end
    s = s:gsub("%.?0+$", "")
    return s .. SUFIJOS[k]
end
local function dinero(n) return "$" .. num(n) end

-- ------------------------------------------------------------------ sonidos generados (nada copiado: todo sale de aqui)
local SFX = {}
local MUSICA = {}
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
    SFX.toque  = generar(0.06, function(t) return cuadrada(520 + t * 4000, t) end, 0.12)
    SFX.moneda = generar(0.12, function(t) return cuadrada(t < 0.05 and 988 or 1319, t) end, 0.12)
    SFX.compra = generar(0.25, function(t) return cuadrada(t < 0.08 and 523 or (t < 0.16 and 659 or 784), t) end, 0.18)
    SFX.mejora = generar(0.18, function(t, p) return cuadrada(440 + p * 600, t) end, 0.15)
    SFX.error  = generar(0.18, function(t) return cuadrada(140, t) end, 0.18)
    SFX.menu   = generar(0.05, function(t) return cuadrada(660, t) end, 0.1)
    SFX.robot  = generar(0.35, function(t, p) return cuadrada(300 + sin(t * 60) * 80 + p * 200, t) end, 0.15)
    SFX.caja   = generar(0.4, function(t, p) return cuadrada(600 + p * 900, t) * 0.7 + ruido() * 0.1 end, 0.18)
    SFX.logro  = generar(0.6, function(t) local n = {523, 659, 784, 1047}; return cuadrada(n[min(4, floor(t / 0.12) + 1)], t) end, 0.18)
    SFX.nova   = generar(1.4, function(t, p) return ruido() * (1 - p) * 0.6 + cuadrada(80 + p * 400, t) * 0.4 end, 0.25)
    -- (version 2) encargo listo, nave alien y eventos
    SFX.encargo = generar(0.45, function(t) local n = {784, 988, 1175}; return cuadrada(n[min(3, floor(t / 0.1) + 1)], t) end, 0.16)
    SFX.alien  = generar(0.7, function(t) return cuadrada(500 + sin(t * 30) * 250, t) end, 0.13)
    SFX.evento = generar(0.6, function(t, p) return cuadrada(300 + floor(p * 6) * 120, t) end, 0.15)
    -- (3.0) DOOMSDAY: sirena, choque de meteorito, laser y premio
    SFX.sirena = generar(1.2, function(t, p) return cuadrada(520 + 380 * abs(sin(p * math.pi * 2)), t) end, 0.12)
    SFX.boom   = generar(0.5, function(t, p) return ruido() * (1 - p) + cuadrada(60, t) * 0.4 end, 0.22)
    SFX.laser  = generar(0.12, function(t, p) return cuadrada(1400 - p * 900, t) end, 0.1)
    SFX.premio = generar(1.2, function(t, p) return cuadrada(({523, 659, 784, 1047, 784, 1047, 1319, 1568, 2093, 2093})[min(10, floor(p * 10) + 1)], t) end, 0.15)
end

-- musica: una cancioncita en bucle hecha con notas (original)
local function cargarMusica()
    local sr = 22050
    local bpm = 112
    local paso = 60 / bpm / 2
    local mel = {72, 76, 79, 76, 74, 77, 81, 77, 72, 76, 79, 84, 83, 79, 76, 74,
                 69, 72, 76, 72, 71, 74, 79, 74, 72, 76, 79, 76, 77, 76, 74, 72}
    local baj = {48, 48, 53, 53, 45, 45, 43, 43}
    local n = floor(#mel * paso * sr)
    local sd = love.sound.newSoundData(n, sr, 16, 1)
    local function hz(m) return 440 * 2 ^ ((m - 69) / 12) end
    for i = 0, n - 1 do
        local t = i / sr
        local k = floor(t / paso)
        local tt = t - k * paso
        local f = hz(mel[k % #mel + 1])
        local env = max(0, 1 - tt / paso * 0.9)
        local v = ((sin(2 * math.pi * f * t) >= 0) and 1 or -1) * 0.05 * env
        local fb = hz(baj[floor(k / 4) % #baj + 1])
        v = v + (((t * fb) % 1) * 2 - 1) * 0.05
        if k % 4 == 0 and tt < 0.03 then v = v + ruido() * 0.05 end
        sd:setSample(i, v)
    end
    MUSICA.src = love.audio.newSource(sd, "static")
    MUSICA.src:setLooping(true)
end

local save   -- la partida (se llena en cargarGuardado)
local function sonar(s)
    if not (save and save.sonido) or not s then return end
    s:stop(); s:play()
end
local function ponerMusica()
    if not MUSICA.src then return end
    if save and save.musica then if not MUSICA.src:isPlaying() then MUSICA.src:play() end
    else MUSICA.src:stop() end
end

-- =====================================================================
-- LA ESTACION: 6 zonas con 4 maquinas cada una (24 maquinas)
-- =====================================================================
local ZONAS = {
    {nombre = "TALLER DE TUERCAS", col = {0.95, 0.6, 0.2}, pared = {0.16, 0.13, 0.17}, piso = {0.3, 0.26, 0.28}, planeta = {0.9, 0.5, 0.3},
        maq = {{n = "PRENSA DE TUERCAS", cosa = "TUERCAS", ic = "tuerca", a = {0.75, 0.78, 0.85}},
               {n = "TORNO DE TORNILLOS", cosa = "TORNILLOS", ic = "tornillo", a = {0.7, 0.72, 0.8}, b = {1, 0.86, 0.2}},
               {n = "ENROLLADORA", cosa = "RESORTES", ic = "resorte", a = {0.35, 0.85, 1}},
               {n = "FORJA DE ENGRANES", cosa = "ENGRANES", ic = "engrane", a = {1, 0.65, 0.2}}}},
    {nombre = "FABRICA DE CHIPS", col = {0.3, 0.9, 0.5}, pared = {0.08, 0.16, 0.14}, piso = {0.17, 0.3, 0.27}, planeta = {0.3, 0.8, 0.6},
        maq = {{n = "TEJEDORA DE CABLES", cosa = "CABLES", ic = "cable", a = {1, 0.35, 0.35}, b = {0.35, 0.6, 1}},
               {n = "IMPRESORA DE CHIPS", cosa = "CHIPS", ic = "chip", a = {1, 0.86, 0.2}, b = {0.3, 0.9, 0.5}},
               {n = "HORNO DE PANTALLAS", cosa = "PANTALLAS", ic = "pantalla", a = {0.35, 0.92, 1}},
               {n = "CARGADOR DE PILAS", cosa = "PILAS", ic = "pila", a = {0.3, 0.9, 0.5}, b = {0.15, 0.5, 0.3}}}},
    {nombre = "INVERNADERO LUNAR", col = {0.75, 0.5, 1}, pared = {0.13, 0.09, 0.2}, piso = {0.24, 0.18, 0.12}, planeta = {0.8, 0.8, 0.9},
        maq = {{n = "MACETA DE HONGOS", cosa = "HONGOS LUNARES", ic = "hongo", a = {0.8, 0.4, 1}, b = {0.95, 0.9, 0.8}},
               {n = "JARDIN DE LUZ", cosa = "FLORES DE LUZ", ic = "flor", a = {1, 0.5, 0.8}, b = {1, 0.9, 0.3}},
               {n = "ARBOL ESTELAR", cosa = "FRUTA ESTELAR", ic = "fruta", a = {1, 0.5, 0.2}},
               {n = "VIVERO DE COMETAS", cosa = "SEMILLAS COMETA", ic = "semilla", a = {0.4, 0.8, 1}, b = {0.2, 0.4, 0.9}}}},
    {nombre = "LAB DE CRISTALES", col = {0.35, 0.9, 1}, pared = {0.07, 0.11, 0.2}, piso = {0.16, 0.22, 0.34}, planeta = {0.4, 0.6, 1},
        maq = {{n = "CRECEDOR AZUL", cosa = "CRISTALES", ic = "cristal", a = {0.35, 0.7, 1}, b = {0.2, 0.4, 0.9}},
               {n = "CORTADOR DE PRISMAS", cosa = "PRISMAS", ic = "prisma", a = {0.8, 0.95, 1}, b = {0.5, 0.8, 1}},
               {n = "PULIDORA DE GEMAS", cosa = "GEMAS", ic = "gema", a = {1, 0.3, 0.5}, b = {0.6, 0.1, 0.3}},
               {n = "HORNO ARCOIRIS", cosa = "CRISTAL ARCOIRIS", ic = "arcoiris", a = {1, 1, 1}}}},
    {nombre = "ASTILLERO", col = {1, 0.35, 0.35}, pared = {0.18, 0.08, 0.1}, piso = {0.3, 0.18, 0.2}, planeta = {1, 0.4, 0.3},
        maq = {{n = "TALLER DE ALAS", cosa = "ALAS", ic = "ala", a = {0.85, 0.88, 0.95}, b = {0.35, 0.55, 1}},
               {n = "BANCO DE MOTORES", cosa = "MOTORES", ic = "motor", a = {0.6, 0.62, 0.7}},
               {n = "ARMADORA DE NAVES", cosa = "NAVES MINI", ic = "nave", a = {0.9, 0.92, 1}, b = {1, 0.35, 0.35}},
               {n = "TORRE DE COHETES", cosa = "COHETES", ic = "cohete", a = {0.95, 0.95, 1}, b = {1, 0.3, 0.3}}}},
    {nombre = "NUCLEO ESTELAR", col = {1, 0.86, 0.2}, pared = {0.15, 0.12, 0.05}, piso = {0.3, 0.24, 0.12}, planeta = {1, 0.8, 0.3},
        maq = {{n = "COLADOR DE ESTRELLAS", cosa = "POLVO ESTELAR", ic = "polvo", a = {1, 0.9, 0.5}},
               {n = "BOTELLA DE PLASMA", cosa = "PLASMA", ic = "plasma", a = {1, 0.4, 0.9}},
               {n = "HORNO DE SOLES", cosa = "MINI SOLES", ic = "sol", a = {1, 0.86, 0.2}},
               {n = "CORAZON GALACTICO", cosa = "CORAZONES", ic = "corazon", a = {1, 0.3, 0.45}}}},
    -- (version 2) 4 zonas nuevas
    {nombre = "PANADERIA ESPACIAL", col = {1, 0.6, 0.75}, pared = {0.2, 0.1, 0.14}, piso = {0.32, 0.22, 0.18}, planeta = {1, 0.7, 0.5},
        maq = {{n = "MAQUINA DE GALLETAS", cosa = "GALLETAS LUNARES", ic = "galleta", a = {0.85, 0.62, 0.35}, b = {0.35, 0.2, 0.1}},
               {n = "FREIDORA DE DONAS", cosa = "DONAS", ic = "dona", a = {1, 0.5, 0.75}, b = {0.85, 0.6, 0.3}},
               {n = "HORNO DE PASTELES", cosa = "PASTELES", ic = "pastel", a = {1, 0.75, 0.85}, b = {0.6, 0.35, 0.2}},
               {n = "NEVERA COMETA", cosa = "HELADOS COMETA", ic = "helado", a = {0.5, 0.9, 1}, b = {0.9, 0.65, 0.35}}}},
    {nombre = "FABRICA DE JUGUETES", col = {0.55, 1, 0.3}, pared = {0.1, 0.16, 0.06}, piso = {0.22, 0.3, 0.16}, planeta = {0.6, 1, 0.4},
        maq = {{n = "INFLADOR DE PELOTAS", cosa = "PELOTAS", ic = "pelota", a = {1, 0.3, 0.3}, b = {1, 1, 1}},
               {n = "ARMADOR DE ROBOTITOS", cosa = "ROBOTITOS", ic = "robotito", a = {0.6, 0.65, 0.8}, b = {0.35, 0.55, 1}},
               {n = "GIRADOR DE TROMPOS", cosa = "TROMPOS", ic = "trompo", a = {1, 0.86, 0.2}, b = {0.3, 0.9, 0.5}},
               {n = "TALLER DE CONSOLAS", cosa = "CONSOLAS", ic = "consola", a = {0.3, 0.3, 0.4}, b = {0.35, 0.92, 1}}}},
    {nombre = "FUNDICION DE METEORITOS", col = {1, 0.42, 0.1}, pared = {0.2, 0.08, 0.04}, piso = {0.28, 0.16, 0.12}, planeta = {0.9, 0.3, 0.1},
        maq = {{n = "TRITURADOR DE ROCAS", cosa = "ROCAS", ic = "roca", a = {0.55, 0.5, 0.5}, b = {0.35, 0.3, 0.3}},
               {n = "FUNDIDOR DE LINGOTES", cosa = "LINGOTES", ic = "lingote", a = {1, 0.8, 0.3}, b = {0.75, 0.5, 0.15}},
               {n = "CARGADOR DE IMANES", cosa = "IMANES", ic = "iman", a = {1, 0.25, 0.25}},
               {n = "ATRAPA METEOROS", cosa = "METEOROS", ic = "meteoro", a = {0.6, 0.45, 0.4}, b = {0.4, 0.3, 0.25}}}},
    {nombre = "PORTAL CUANTICO", col = {1, 0.35, 0.85}, pared = {0.12, 0.04, 0.16}, piso = {0.2, 0.1, 0.26}, planeta = {0.6, 0.3, 1},
        maq = {{n = "DIVISOR DE ATOMOS", cosa = "ATOMOS", ic = "atomo", a = {0.35, 0.92, 1}, b = {1, 0.35, 0.85}},
               {n = "FRASCO DE AGUJEROS", cosa = "AGUJEROS NEGROS", ic = "agujero", a = {0.65, 0.4, 1}, b = {0.35, 0.15, 0.6}},
               {n = "ABRIDOR DE PORTALES", cosa = "PORTALES", ic = "portal", a = {0.6, 0.62, 0.7}, b = {0.27, 0.88, 0.5}},
               {n = "CREADOR DE GALAXIAS", cosa = "GALAXIAS", ic = "galaxia", a = {0.65, 0.4, 1}}}},
    -- (4.0) la zona que salio del CHOQUE DE PLANETAS
    {nombre = "PLANETA ROTO", col = {1, 0.55, 0.25}, pared = {0.14, 0.07, 0.12}, piso = {0.26, 0.15, 0.14}, planeta = {0.95, 0.4, 0.2},
        maq = {{n = "BOMBA DE MAGMA", cosa = "MAGMA", ic = "magma", a = {1, 0.45, 0.1}, b = {1, 0.86, 0.3}},
               {n = "PULIDORA ESPACIAL", cosa = "ASTEROIDES", ic = "asteroide", a = {0.6, 0.6, 0.7}, b = {0.95, 0.55, 0.3}},
               {n = "TORNO DE ANILLOS", cosa = "ANILLOS", ic = "anillo", a = {1, 0.8, 0.4}, b = {0.6, 0.45, 0.9}},
               {n = "ARMA PLANETAS", cosa = "MINI PLANETAS", ic = "planeta", a = {0.35, 0.92, 1}, b = {0.27, 0.55, 1}}}},
}
-- (antes) local NMAQ = 24
local NMAQ = #ZONAS * 4   -- 40 maquinas
local TIEMPO_MAQ = {1.2, 2.5, 5, 9}                  -- segundos que tarda cada maquina de la zona
local HITOS = {10, 25, 50, 100, 150, 200}             -- niveles en los que la maquina gana x2
local NIVEL_MAX = 200

-- dibujitos de 7x7 de lo que fabrica cada maquina (a y b son sus colores)
local ICONOS = {
    tuerca   = {"..aaa..", ".aaaaa.", "aa...aa", "aa...aa", "aa...aa", ".aaaaa.", "..aaa.."},
    tornillo = {"bbbbbbb", ".bbbbb.", "..aaa..", "..a.a..", "..aaa..", "..a.a..", "...a..."},
    resorte  = {".aaaaa.", "......a", ".aaaaa.", "a......", ".aaaaa.", "......a", ".aaaaa."},
    engrane  = {"..a.a..", ".aaaaa.", "aaa.aaa", ".a...a.", "aaa.aaa", ".aaaaa.", "..a.a.."},
    cable    = {"..aaa..", ".a...a.", "a..b..a", "a.bwb.a", "a..b..a", ".a...a.", "..aaa.."},
    chip     = {".a.a.a.", "kkkkkkk", "akbbbka", "kkbwbkk", "akbbbka", "kkkkkkk", ".a.a.a."},
    pantalla = {"kkkkkkk", "kaaaaak", "kawaaak", "kaaaaak", "kkkkkkk", "...k...", "..kkk.."},
    pila     = {"..kkk..", ".aaaaa.", ".awaaa.", ".bbbbb.", ".aaaaa.", ".bbbbb.", ".aaaaa."},
    hongo    = {".aaaaa.", "aawaaba", "aaaaaaa", "..bbb..", "..bbb..", "..bbb..", ".bbbbb."},
    flor     = {".a...a.", "aaa.aaa", ".abwba.", "..aba..", "...g...", "..gg...", "...g..."},
    fruta    = {"...g...", "..gg...", ".aaaaa.", "aawaaaa", "aaaaaaa", "aaaaaaa", ".aaaaa."},
    semilla  = {"......w", "....wa.", "..aab..", ".abba..", "aabba..", ".aab...", "..a...."},
    cristal  = {"...a...", "..aaa..", ".aawaa.", ".aaaaa.", ".abaaa.", "..aba..", "...a..."},
    prisma   = {"...w...", "...aa..", "..abaa.", "..abbaa", ".abbbba", "aaaaaaa", "......."},
    gema     = {".aaaaa.", "awaaaba", "aaaaaaa", ".abbba.", "..aba..", "...a...", "......."},
    arcoiris = {"..rrr..", ".roooor", "royyyor", "oyg.gyo", "yg...gy", "g.....g", "z.....z"},
    ala      = {"aaaa...", "aaaaa..", ".bbaaa.", "..bbaaa", "...bbaa", "....bba", "......b"},
    motor    = {".kkkk..", "kaaaak.", "kawaakk", "kaaaakk", "kkkkkk.", ".o.o...", "o.o.o.."},
    nave     = {"...a...", "..awa..", "..aaa..", ".aabaa.", "aaabaaa", "a.b.b.a", "..o.o.."},
    cohete   = {"...b...", "..aaa..", "..awa..", "..aaa..", ".baaab.", "bb.a.bb", "..ooo.."},
    polvo    = {"w.....y", "...y...", ".y...w.", "...a...", "y..y...", ".....y.", "w..y..w"},
    plasma   = {"..kkk..", "..k.k..", ".kaaak.", "kaawaak", "kaaaaak", "kaaaaak", ".kkkkk."},
    sol      = {"o..y..o", ".yyyyy.", ".ywyyy.", "yyyyyyy", ".yyyyy.", ".yyyyy.", "o..y..o"},
    corazon  = {".aa.aa.", "awaaaaa", "aaaaaaa", "aaaaaaa", ".aaaaa.", "..aaa..", "...a..."},
    -- (version 2)
    galleta  = {".aaaaa.", "aabaaba", "aaaaaaa", "abaaaba", "aaabaaa", "aaaaaba", ".aaaaa."},
    dona     = {"..aaa..", ".awaaa.", "aa...aa", "aa...aa", "aa...aa", ".bbbbb.", "..bbb.."},
    pastel   = {"...o...", "...r...", "aaaaaaa", "wawawaw", "bbbbbbb", "aaaaaaa", "bbbbbbb"},
    helado   = {"..aaa..", ".aawaa.", ".aaaaa.", "..bbb..", "..bbb..", "...b...", "...b..."},
    pelota   = {"..aaa..", ".aawaa.", "abbbbba", "aaaaaaa", "abbbbba", ".aaaaa.", "..aaa.."},
    robotito = {"...r...", ".aaaaa.", ".awawa.", ".aaaaa.", "..bbb..", ".b.b.b.", "..b.b.."},
    trompo   = {"...k...", "aaaaaaa", ".bbbbb.", "..aaa..", "...b...", "...k...", "......."},
    consola  = {"aaaaaaa", "abbbbba", "abwbbba", "abbbbba", "aaaaaaa", "awaaara", "aaaaaaa"},
    roca     = {"..aaa..", ".aabaa.", "aaaaaba", "abaaaaa", "aaabaaa", ".aaaab.", "..aaa.."},
    lingote  = {".......", "..www..", ".aaaaa.", "aaaaaaa", "abbbbba", "bbbbbbb", "......."},
    iman     = {"ww...ww", "aa...aa", "aa...aa", "aa...aa", "aaa.aaa", ".aaaaa.", "..aaa.."},
    meteoro  = {"o......", ".o.....", "..oaaa.", "..aaaaa", "..abaaa", "..aaaba", "...aaa."},
    atomo    = {"a..b..a", ".a.b.a.", "..aaa..", "bbawabb", "..aaa..", ".a.b.a.", "a..b..a"},
    agujero  = {"..aaa..", ".abbba.", "abkkkba", "abkkkba", "abkkkba", ".abbba.", "..aaa.."},
    portal   = {".aaaaa.", "ab...ba", "ab.w.ba", "ab...ba", "ab...ba", "ab...ba", "aaaaaaa"},
    galaxia  = {"......a", "..aaaa.", ".a...w.", "a.www.a", ".w...a.", ".aaaa..", "a......"},
    -- (4.0) PLANETA ROTO
    magma    = {"...a...", "..ab...", "..aba..", ".abbba.", ".abwba.", ".abbba.", "..aaa.."},
    asteroide = {"..aaa..", ".aaaaa.", "aabbaaa", "aaabbaa", "aaaabba", ".aaaaa.", "...aa.."},
    anillo   = {"..bbb..", ".bbwbb.", ".bbbbba", "abbbbaa", "aabaab.", ".aabbb.", "..bbb.."},
    planeta  = {"..aaa..", ".abbaa.", "aabbbaa", "awaabba", "aaaabaa", ".abaaa.", "..aaa.."},
}
local PAL_FIJA = {w = C.blanco, k = {0.12, 0.12, 0.18}, g = C.verde, y = C.amarillo, o = C.naranja, r = C.rojo, z = C.azul, m = C.morado}

-- la maquina numero i (1..24) es la maquina m de la zona z
local function zonaDe(i) return floor((i - 1) / 4) + 1, (i - 1) % 4 + 1 end
local function infoMaq(i) local z, m = zonaDe(i); return ZONAS[z].maq[m], z, m end

-- precios (todo crece rapido, como un buen tycoon)
local Eco = {CRECE = 5, PAGA = 0.75, MEJORA = 1.16, ZONA = 10}
function Eco.base(i) return 25 * Eco.CRECE ^ (i - 1) end              -- lo que cuesta comprarla
function Eco.ratio(i) return 0.12 * Eco.PAGA ^ (i - 1) end              -- que parte de su precio gana por segundo (las grandes tardan mas en pagarse)
function Eco.mejora(i, nv) return Eco.base(i) * Eco.MEJORA ^ nv end    -- subir del nivel nv al nv+1
function Eco.robot(i) return (i == 1) and 40 or Eco.base(i) * 6 end    -- contratar su robot (el primero es baratito)
function Eco.zona(z) return (z <= 1) and 0 or Eco.base((z - 1) * 4 + 1) * Eco.ZONA end
function Eco.hito(nv) local x = 1 for _, h in ipairs(HITOS) do if nv >= h then x = x * 2 end end return x end
function Eco.siguienteHito(nv) for _, h in ipairs(HITOS) do if nv < h then return h end end end

-- MEJORAS de la estacion (tienda del menu)
local MEJORAS = {
    {id = "cintas",  n = "CINTAS VELOCES",   max = 10, base = 400,   sube = 6,  txt = function(n) return "TODAS LAS MAQUINAS +10% MAS RAPIDAS POR NIVEL. AHORA +" .. n * 10 .. "%" end},
    {id = "pintura", n = "PINTURA DORADA",   max = 10, base = 1500,  sube = 8,  txt = function(n) return "TODO SE VENDE +50% MAS CARO POR NIVEL. AHORA +" .. n * 50 .. "%" end},
    {id = "toque",   n = "SUPER TOQUE",      max = 5,  base = 200,   sube = 7,  txt = function(n) return "CADA VEZ QUE APRIETAS A LA MAQUINA AVANZA MAS. AHORA " .. (20 + n * 10) .. "%" end},
    {id = "iman",    n = "IMAN DE CAJAS",    max = 5,  base = 1000,  sube = 10, txt = function(n) return "LAS CAJAS ESPACIALES CAEN MAS SEGUIDO. AHORA +" .. n * 25 .. "%" end},
    {id = "bateria", n = "BATERIA DE NOCHE", max = 5,  base = 5000,  sube = 10, txt = function(n) return "MIENTRAS NO JUEGAS TUS ROBOTS GANAN " .. (25 + n * 10) .. "% HASTA " .. (2 + n * 2) .. " HORAS" end},
    -- (3.0) BONO DE ROBOTS: cada robot contratado sube todo el dinero
    {id = "bono",    n = "BONO DE ROBOTS",   max = 5,  base = 20000, sube = 12, txt = function(n) return "CADA ROBOT CONTRATADO DA +1% DE DINERO POR NIVEL. AHORA +" .. n .. "% POR ROBOT" end},
}

-- LOGROS: cada uno da +5% de dinero para siempre
local LOGROS = {
    {id = "uno",     n = "PRIMERA TUERCA",     d = "FABRICA TU PRIMERA COSA"},
    {id = "robot1",  n = "PRIMER ROBOT",       d = "CONTRATA UN ROBOT"},
    {id = "toques",  n = "DEDO VELOZ",         d = "APRIETA A 100 VECES EN LAS MAQUINAS"},
    {id = "mil",     n = "MIL MONEDAS",        d = "GANA $1K EN TOTAL"},
    {id = "millon",  n = "MILLONARIO",         d = "GANA $1M EN TOTAL"},
    {id = "milmill", n = "MIL MILLONES",       d = "GANA $1MM EN TOTAL"},
    {id = "billon",  n = "BILLONARIO ESTELAR", d = "GANA $1B EN TOTAL"},
    {id = "zona2",   n = "ESTACION GRANDE",    d = "ABRE LA FABRICA DE CHIPS"},
    {id = "zona4",   n = "CIENTIFICO",         d = "ABRE EL LAB DE CRISTALES"},
    {id = "zona6",   n = "CORAZON DE LA GALAXIA", d = "ABRE EL NUCLEO ESTELAR"},
    {id = "nv25",    n = "MAQUINA FUERTE",     d = "SUBE UNA MAQUINA A NIVEL 25"},
    {id = "nv100",   n = "MAQUINA LEGENDARIA", d = "SUBE UNA MAQUINA A NIVEL 100"},
    {id = "rob10",   n = "EQUIPO DE ROBOTS",   d = "TEN 10 ROBOTS TRABAJANDO"},
    -- (antes) {id = "rob24",   n = "EJERCITO DE ROBOTS", d = "TEN LOS 24 ROBOTS"},
    {id = "rob24",   n = "EJERCITO DE ROBOTS", d = "TEN 24 ROBOTS"},
    {id = "caja5",   n = "ATRAPACAJAS",        d = "ATRAPA 5 CAJAS ESPACIALES"},
    {id = "caja25",  n = "IMAN HUMANO",        d = "ATRAPA 25 CAJAS ESPACIALES"},
    {id = "mejor5",  n = "ESTACION MEJORADA",  d = "SUBE CADA MEJORA AL MENOS A NIVEL 3"},
    {id = "nova",    n = "SUPERNOVA!",         d = "HAZ TU PRIMERA SUPERNOVA"},
    -- (version 2) los logros nuevos van siempre al final (asi las partidas viejas no se revuelven)
    {id = "zona8",   n = "JUGUETERO",          d = "ABRE LA FABRICA DE JUGUETES"},
    {id = "zona10",  n = "VIAJERO CUANTICO",   d = "ABRE EL PORTAL CUANTICO"},
    {id = "nv200",   n = "MAQUINA MAXIMA",     d = "SUBE UNA MAQUINA A NIVEL 200"},
    {id = "rob40",   n = "TODOS LOS ROBOTS",   d = "TEN LOS 40 ROBOTS"},
    {id = "caja100", n = "LLUVIA DE CAJAS",    d = "ATRAPA 100 CAJAS ESPACIALES"},
    {id = "enc1",    n = "PRIMER ENCARGO",     d = "COMPLETA UN ENCARGO"},
    {id = "enc25",   n = "REPARTIDOR ESTRELLA", d = "COMPLETA 25 ENCARGOS"},
    {id = "enc100",  n = "EMPRESA GALACTICA",  d = "COMPLETA 100 ENCARGOS"},
    {id = "dorada",  n = "CAJA DE ORO",        d = "ATRAPA UNA CAJA DORADA"},
    {id = "alien",   n = "AMIGO ALIEN",        d = "SALUDA A UNA NAVE ALIEN CON B"},
    {id = "evento5", n = "QUE AVENTURA!",      d = "VIVE 5 EVENTOS ESPECIALES"},
    {id = "inv1",    n = "INVENTOR",           d = "COMPRA TU PRIMER INVENTO"},
    {id = "inv20",   n = "GENIO INVENTOR",     d = "SUBE 20 NIVELES DE INVENTOS"},
    {id = "nova5",   n = "CINCO SUPERNOVAS",   d = "HAZ 5 SUPERNOVAS"},
    {id = "estr25",  n = "CIELO ESTRELLADO",   d = "JUNTA 25 ESTRELLAS"},
    {id = "toq1k",   n = "DEDO DE ACERO",      d = "APRIETA A 1000 VECES EN LAS MAQUINAS"},
    {id = "todas",   n = "COLECCIONISTA",      d = "COMPRA LAS 40 MAQUINAS"},
    {id = "hora",    n = "UNA HORA DE ROBOTS", d = "JUEGA 1 HORA EN TOTAL"},
    {id = "trillon", n = "TRILLONARIO",        d = "GANA $1T EN TOTAL"},
    {id = "moda",    n = "ROBOT A LA MODA",    d = "PONLE SOMBRERO A TUS ROBOTS"},
    -- (3.0) siempre al final
    {id = "doom1",   n = "SOBREVIVIENTE",      d = "SOBREVIVE A UN DOOMSDAY"},
    {id = "doom3",   n = "HEROE DEL DOOMSDAY", d = "SOBREVIVE A 3 DOOMSDAY"},
    {id = "fiesta",  n = "FIESTA ROBOT",       d = "VIVE UNA FIESTA ROBOT"},
    {id = "rey",     n = "ADIOS, REY DEL FIN", d = "DERROTA AL REY DEL FIN"},
    {id = "cometa",  n = "CAZACOMETAS",        d = "ATRAPA UN COMETA DORADO CON B"},
    {id = "miau",    n = "MIAU ROBOTICO",      d = "INVENTA EL GATO ROBOT"},
}

-- (version 2) INVENTOS: se compran con TORNILLOS DORADOS y no se pierden en la supernova
local INVENTOS = {
    {id = "cerebro", n = "CEREBRO ROBOT",    max = 10, base = 3, sube = 1.5, txt = function(n) return "TODO GANA +25% DE DINERO POR NIVEL. AHORA +" .. n * 25 .. "%" end},
    {id = "llave",   n = "LLAVE MAGICA",     max = 5,  base = 4, sube = 1.6, txt = function(n) return "MAQUINAS, MEJORAS, ROBOTS Y ZONAS 8% MAS BARATOS POR NIVEL. AHORA -" .. n * 8 .. "%" end},
    {id = "turbo",   n = "TURBO LARGO",      max = 5,  base = 2, sube = 1.6, txt = function(n) return "EL TURBO Y LOS AYUDANTES DE LAS CAJAS DURAN " .. (30 + n * 10) .. " SEGUNDOS" end},
    {id = "radar",   n = "RADAR DORADO",     max = 5,  base = 3, sube = 1.6, txt = function(n) return "SALEN MAS CAJAS DORADAS (TRAEN TORNILLOS). AHORA " .. (8 + n * 4) .. "% DE LAS CAJAS" end},
    {id = "sello",   n = "SELLO DE CALIDAD", max = 5,  base = 2, sube = 1.7, txt = function(n) return "LOS ENCARGOS DAN +50% DE PREMIO POR NIVEL. AHORA +" .. n * 50 .. "%" end},
    {id = "kit",     n = "KIT DE ARRANQUE",  max = 5,  base = 4, sube = 1.8, txt = function(n)
        local t = {"DESPUES DE UNA SUPERNOVA EMPIEZAS CON MAS COSAS DEL TALLER", "DESPUES DE UNA SUPERNOVA EMPIEZAS CON EL ROBOT DE TUERCAS",
            "DESPUES DE UNA SUPERNOVA EMPIEZAS CON 2 MAQUINAS Y 2 ROBOTS", "DESPUES DE UNA SUPERNOVA EMPIEZAS CON 3 MAQUINAS Y 3 ROBOTS",
            "DESPUES DE UNA SUPERNOVA EMPIEZAS CON EL TALLER LLENO DE ROBOTS", "DESPUES DE UNA SUPERNOVA EMPIEZAS CON EL TALLER LLENO Y LA ZONA 2 PAGADA"}
        return t[n + 1] end},
    -- (3.0) ESCUDO ESTELAR: mas escudos en el DOOMSDAY
    -- (3.0) GATO ROBOT: pasea por la fabrica y encuentra regalos
    {id = "gato",    n = "GATO ROBOT",       max = 3,  base = 4, sube = 2, txt = function(n) return (n == 0) and "UN GATITO ROBOT QUE PASEA POR TU FABRICA Y TE TRAE REGALOS" or ("TU GATO TRAE REGALOS CADA " .. (60 - n * 10) .. " SEGUNDOS") end},
    {id = "escudo",  n = "ESCUDO ESTELAR",   max = 5,  base = 3, sube = 1.6, txt = function(n) return "EN EL DOOMSDAY TIENES " .. (3 + n) .. " ESCUDOS Y DURAN " .. (6 + n) .. " SEGUNDOS" end},
}

-- (version 2) SOMBREROS y COLORES para los robots (se ganan con logros)
local SOMBREROS = {
    {n = "NINGUNO", logros = 0}, {n = "GORRA", logros = 3}, {n = "MONO", logros = 6}, {n = "CASCO", logros = 10},
    {n = "SOMBRERO DE MAGO", logros = 15}, {n = "CORONA", logros = 20}, {n = "AUREOLA", logros = 28},
    {n = "CASCO DOOMSDAY", logros = 0, doom = true},   -- (3.0) solo si sobreviviste al DOOMSDAY
    {n = "AUDIFONOS", logros = 33},                     -- (3.0)
}
local COLORES = {
    {n = "DE LA ZONA", logros = 0}, {n = "ROJO", logros = 2, c = C.rojo}, {n = "AZUL", logros = 4, c = C.azul},
    {n = "ROSA", logros = 8, c = C.rosa}, {n = "VERDE", logros = 12, c = C.verde}, {n = "DORADO", logros = 18, c = {1, 0.8, 0.25}},
    {n = "ARCOIRIS", logros = 25},
    {n = "LAVA", logros = 30, c = {1, 0.38, 0.1}},   -- (3.0)
    {n = "MENTA", logros = 35, c = {0.5, 1, 0.8}},    -- (3.0)
}

-- =====================================================================
-- PARTIDA (guardar y cargar)
-- =====================================================================
local function porDefecto()
    local s = {dinero = 0, total = 0, totalRun = 0, estrellas = 0, novas = 0, zonas = 1,
        nv = {}, robot = {}, mej = {}, logro = {}, toques = 0, cajas = 0, sonido = true, musica = true,
        novedad = 0, ultima = os.time(), jugado = 0, zona = 1, sel = 1}
    for i = 1, NMAQ do s.nv[i] = 0; s.robot[i] = false end
    s.nv[1] = 1   -- la primera maquina de tuercas ya es tuya
    for _, m in ipairs(MEJORAS) do s.mej[m.id] = 0 end
    for i = 1, #LOGROS do s.logro[i] = false end
    -- (version 2) tornillos dorados, inventos, encargos, eventos y la moda de los robots
    s.tornillos, s.encHechos, s.doradas, s.aliens, s.eventos = 0, 0, 0, 0, 0
    s.sombrero, s.colorRob = 1, 1
    s.doomsday, s.fiestas, s.reyes = 0, 0, 0   -- (3.0)
    s.doomsita, s.doomCompras = 0, 0           -- (3.0) DOOMSITA y lo que compraste con ella
    s.cometas = 0                              -- (3.0) cometas dorados atrapados
    s.inv = {}
    for _, m in ipairs(INVENTOS) do s.inv[m.id] = 0 end
    s.enc = {}
    return s
end

local function numero(v, a, b, def)
    if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return def end
    return max(a, min(b, v))
end
local function entero(v, a, b, def) local n = numero(v, a, b, def); return n and floor(n) end
local function bits(t, n) local r = {} for i = 1, n do r[i] = t[i] and "1" or "0" end return table.concat(r) end
local function leerBits(s, n) local t = {} for i = 1, n do t[i] = type(s) == "string" and s:sub(i, i) == "1" end return t end

local function guardar()
    if not save then return end
    save.ultima = os.time()
    local p = {"return {"}
    local function poner(k, v)
        if type(v) == "string" then p[#p + 1] = k .. "=" .. string.format("%q", v) .. ","
        elseif type(v) == "number" then p[#p + 1] = k .. "=" .. string.format("%.17g", v) .. ","
        else p[#p + 1] = k .. "=" .. tostring(v) .. "," end
    end
    for _, k in ipairs({"dinero", "total", "totalRun", "estrellas", "novas", "zonas", "toques", "cajas", "sonido", "musica",
        "novedad", "ultima", "jugado", "zona", "sel"}) do poner(k, save[k]) end
    local nv = {}
    for i = 1, NMAQ do nv[i] = tostring(save.nv[i] or 0) end
    poner("nv", table.concat(nv, ","))
    poner("robot", bits(save.robot, NMAQ))
    local mj = {}
    for _, m in ipairs(MEJORAS) do mj[#mj + 1] = m.id .. ":" .. (save.mej[m.id] or 0) end
    poner("mej", table.concat(mj, ";"))
    poner("logro", bits(save.logro, #LOGROS))
    -- (version 2)
    -- (antes) for _, k in ipairs({"tornillos", "encHechos", "doradas", "aliens", "eventos", "sombrero", "colorRob"}) do poner(k, save[k]) end
    for _, k in ipairs({"tornillos", "encHechos", "doradas", "aliens", "eventos", "sombrero", "colorRob", "doomsday", "fiestas", "reyes", "doomsita", "doomCompras", "cometas"}) do poner(k, save[k]) end   -- (3.0)
    local iv = {}
    for _, m in ipairs(INVENTOS) do iv[#iv + 1] = m.id .. ":" .. (save.inv[m.id] or 0) end
    poner("inv", table.concat(iv, ";"))
    local en = {}
    for _, e in ipairs(save.enc) do
        en[#en + 1] = e.tipo .. "," .. (e.i or 0) .. "," .. string.format("%.17g", e.meta) .. "," .. string.format("%.17g", e.prog) .. "," .. e.torn
    end
    poner("enc", table.concat(en, ";"))
    p[#p + 1] = "}"
    love.filesystem.write("partida.lua", table.concat(p))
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
    if not (ok and type(d) == "table") then return false end
    -- (antes) local TOPE = 1e30
    local TOPE = 1e80   -- las zonas nuevas llegan a numeros gigantes
    save.dinero = numero(d.dinero, 0, TOPE, 0)
    save.total = numero(d.total, 0, TOPE, 0)
    save.totalRun = numero(d.totalRun, 0, TOPE, 0)
    save.estrellas = entero(d.estrellas, 0, 1e9, 0)
    save.novas = entero(d.novas, 0, 1e6, 0)
    save.zonas = entero(d.zonas, 1, #ZONAS, 1)
    save.toques = entero(d.toques, 0, 1e12, 0)
    save.cajas = entero(d.cajas, 0, 1e9, 0)
    if type(d.sonido) == "boolean" then save.sonido = d.sonido end
    if type(d.musica) == "boolean" then save.musica = d.musica end
    save.novedad = entero(d.novedad, 0, 999, 0)
    save.ultima = numero(d.ultima, 0, 1e12, os.time())
    save.jugado = numero(d.jugado, 0, 1e12, 0)
    save.zona = entero(d.zona, 1, #ZONAS, 1)
    save.sel = entero(d.sel, 1, 4, 1)
    if type(d.nv) == "string" then
        local i = 0
        for v in d.nv:gmatch("[^,]+") do i = i + 1; if i <= NMAQ then save.nv[i] = entero(tonumber(v), 0, NIVEL_MAX, 0) end end
    end
    save.nv[1] = max(1, save.nv[1])
    save.robot = leerBits(d.robot, NMAQ)
    for i = 1, NMAQ do if save.nv[i] == 0 then save.robot[i] = false end end
    if type(d.mej) == "string" then
        for id, v in d.mej:gmatch("(%a+):(%d+)") do
            for _, m in ipairs(MEJORAS) do if m.id == id then save.mej[id] = entero(tonumber(v), 0, m.max, 0) end end
        end
    end
    save.logro = leerBits(d.logro, #LOGROS)
    if save.zona > save.zonas + 1 then save.zona = 1 end
    -- (version 2) las partidas de la version 1 no tienen esto: se quedan en cero
    save.tornillos = entero(d.tornillos, 0, 1e9, 0)
    save.encHechos = entero(d.encHechos, 0, 1e9, 0)
    save.doradas = entero(d.doradas, 0, 1e9, 0)
    save.aliens = entero(d.aliens, 0, 1e9, 0)
    save.eventos = entero(d.eventos, 0, 1e9, 0)
    save.sombrero = entero(d.sombrero, 1, #SOMBREROS, 1)
    save.colorRob = entero(d.colorRob, 1, #COLORES, 1)
    save.doomsday = entero(d.doomsday, 0, 1e9, 0)   -- (3.0) si no esta: 0
    save.fiestas = entero(d.fiestas, 0, 1e9, 0)
    save.reyes = entero(d.reyes, 0, 1e9, 0)
    save.doomsita = entero(d.doomsita, 0, 1e9, 0)
    save.doomCompras = entero(d.doomCompras, 0, 2, 0)
    save.cometas = entero(d.cometas, 0, 1e9, 0)
    if SOMBREROS[save.sombrero].doom and save.doomsday <= 0 then save.sombrero = 1 end
    if type(d.inv) == "string" then
        for id, v in d.inv:gmatch("(%a+):(%d+)") do
            for _, m in ipairs(INVENTOS) do if m.id == id then save.inv[id] = entero(tonumber(v), 0, m.max, 0) end end
        end
    end
    if type(d.enc) == "string" then
        local TIPOS = {hacer = true, niveles = true, cajas = true, toques = true, ganar = true, robot = true}
        for tipo, i, meta, prog, torn in d.enc:gmatch("(%a+),(%d+),([^,;]+),([^,;]+),(%d+)") do
            i = entero(tonumber(i), 0, NMAQ, 0)
            meta = numero(tonumber(meta), 1, TOPE, nil)
            if TIPOS[tipo] and meta and #save.enc < 3 and not (tipo == "hacer" and i < 1) then
                save.enc[#save.enc + 1] = {tipo = tipo, i = i, meta = meta, prog = numero(tonumber(prog), 0, TOPE, 0), torn = entero(tonumber(torn), 1, 9, 1)}
            end
        end
    end
    return true
end

-- =====================================================================
-- ESTADO DEL JUEGO
-- =====================================================================
local G = {
    estado = "titulo",      -- titulo, juego, menu
    maq = {},               -- por maquina: progreso del ciclo y si esta trabajando
    cinta = {},             -- cosas en la cinta transportadora
    flot = {},              -- numeritos que suben (+$)
    parts = {},             -- chispitas
    aviso = nil,            -- letrero de arriba
    logroCola = {},         -- logros que faltan por anunciar
    caja = nil,             -- caja espacial cayendo
    cajaEn = 40,            -- segundos para la proxima caja
    turbo = nil,            -- {x = 2, t = 30}
    ayuda = 0,              -- segundos con TODAS las maquinas trabajando solas
    menu = {tab = 1, sel = 1, s = 0},
    nuevo = nil,            -- ventana QUE HAY DE NUEVO
    popup = nil,            -- ventanita con mensaje (A para cerrar)
    guardarT = 20,
    revisarT = 0,
    tienePartida = false,
    temblor = 0,
    flash = 0,
    -- (version 2)
    evento = nil,           -- {id = "meteoros"/"horaloca", t = segundos}
    eventoEn = 150,         -- segundos para el proximo evento especial
    cambiarEnc = 0,         -- espera para poder cambiar otro encargo
}
for i = 1, NMAQ do G.maq[i] = {p = 0, on = false, golpe = 0} end

local function avisar(txt, col, t) G.aviso = {txt = txt, col = col or C.amarillo, t = t or 2.2} end

-- multiplicadores
local Calc = {}
function Calc.mult()
    local logros = 0
    for i = 1, #LOGROS do if save.logro[i] then logros = logros + 1 end end
    -- (antes) local m = (1 + 0.5 * save.mej.pintura) * (1 + 0.10 * save.estrellas) * (1 + 0.05 * logros)
    local m = (1 + 0.5 * save.mej.pintura) * (1 + 0.10 * save.estrellas) * (1 + 0.05 * logros) * (1 + 0.25 * save.inv.cerebro)
    if G.turbo then m = m * G.turbo.x end
    return m
end
-- (antes) function Calc.vel() return 1 + 0.10 * save.mej.cintas end
function Calc.vel()
    local v = 1 + 0.10 * save.mej.cintas
    if G.evento and G.evento.id == "horaloca" then v = v * 2 end   -- HORA LOCA: todo va al doble
    return v
end
function Calc.logros() local n = 0 for i = 1, #LOGROS do if save.logro[i] then n = n + 1 end end return n end
function Calc.duraTurbo() return 30 + 10 * save.inv.turbo end
-- cuanto tarda la maquina i y cuanto paga cada vez (si va muy rapido paga mas en vez de ir mas rapido)
function Calc.ciclo(i, mult)
    local nv = save.nv[i]
    if nv <= 0 then return 1, 0 end
    local _, _, m = infoMaq(i)
    local t = TIEMPO_MAQ[m] / Calc.vel()
    local pago = Eco.base(i) * Eco.ratio(i) * TIEMPO_MAQ[m] * nv * Eco.hito(nv) * (mult or Calc.mult())
    if t < 0.3 then pago = pago * 0.3 / t; t = 0.3 end
    return t, pago
end
function Calc.automatica(i) return save.nv[i] > 0 and (save.robot[i] or G.ayuda > 0) end
-- dinero por segundo de las maquinas que trabajan solas
function Calc.porSegundo(sinTurbo)
    local mult = Calc.mult()
    if sinTurbo and G.turbo then mult = mult / G.turbo.x end
    local s = 0
    for i = 1, NMAQ do
        if save.nv[i] > 0 and save.robot[i] then local t, p = Calc.ciclo(i, mult); s = s + p / t end
    end
    return s
end
function Calc.robots() local n = 0 for i = 1, NMAQ do if save.robot[i] then n = n + 1 end end return n end
function Calc.mejoraPrecio(m) return m.base * m.sube ^ (save.mej[m.id] or 0) end
function Calc.estrellasNuevas()
    -- 1 estrella al ganar $100MM en esta vuelta, 2 con $400MM, 3 con $900MM...
    -- (antes) return floor(sqrt(save.totalRun / 1e11))
    -- (version 2) con la raiz las estrellas crecian sin control (millones en hora y media). Ahora:
    -- $100MM = 1 estrella, $10B = 9, $10KB = 36, $1KT = 100, $10C = 225... (cada cero de mas da un poco mas)
    if save.totalRun < 1e11 then return 0 end
    return floor((math.log10(save.totalRun) - 10) ^ 2)
end

-- (version 2) LO QUE CUESTAN LAS COSAS (con el descuento de la LLAVE MAGICA)
local Precio = {}
function Precio.desc() return 1 - 0.08 * save.inv.llave end
function Precio.maq(i) return Eco.base(i) * Precio.desc() end
function Precio.mejora(i, nv) return Eco.mejora(i, nv) * Precio.desc() end
function Precio.robot(i) return Eco.robot(i) * Precio.desc() end
function Precio.zona(z) return Eco.zona(z) * Precio.desc() end

local Enc = {}   -- encargos (se llena mas abajo)
local function ganar(n)
    save.dinero = save.dinero + n
    save.total = save.total + n
    save.totalRun = save.totalRun + n
    if Enc.contar then Enc.contar("ganar", nil, n) end
end

local function pagar(n)
    if save.dinero + 1e-9 < n then return false end
    save.dinero = max(0, save.dinero - n)
    return true
end

-- efectos
local function chispas(x, y, col, n, fuerza)
    for _ = 1, n or 8 do
        if #G.parts > 160 then break end
        local a = rnd() * math.pi * 2
        local v = (fuerza or 40) * (0.4 + rnd())
        G.parts[#G.parts + 1] = {x = x, y = y, vx = cos(a) * v, vy = sin(a) * v - 20, t = 0.5 + rnd() * 0.4, col = col}
    end
end
local function flotar(txt, x, y, col)
    -- (3.0) si ya hay un letrero en ese lugar, el nuevo sale mas arriba (asi no se enciman)
    for _ = 1, 3 do
        local choca = false
        for _, o in ipairs(G.flot) do
            if o.t > 0.6 and abs(o.y - y) < 7 and abs(o.x - x) < 40 then choca = true; y = o.y - 7 end
        end
        if not choca then break end
    end
    if #G.flot > 30 then table.remove(G.flot, 1) end
    G.flot[#G.flot + 1] = {txt = txt, x = x, y = y, t = 1.1, col = col or C.verde}
end

-- dibujar un icono 7x7 (cada combinacion de colores se hace imagen una sola vez: rapido en la consola)
local ICONO_CACHE = {}
local function claveColor(c) return c and string.format("%.2f,%.2f,%.2f", c[1], c[2], c[3]) or "-" end
local ICONO_RAPIDO = {}   -- (3.0) id -> color a -> color b -> imagen (por identidad de tabla: sin armar textos cada cuadro)
local DEBIL = {__mode = "k"}
local function icono(id, x, y, s, a, b, alfa)
    local f = ICONOS[id]
    if not f then return end
    -- (antes) local clave = id .. "|" .. claveColor(a) .. "|" .. claveColor(b)
    -- (antes) local img = ICONO_CACHE[clave]
    local ra = ICONO_RAPIDO[id]
    if not ra then ra = setmetatable({}, DEBIL); ICONO_RAPIDO[id] = ra end
    local rb = ra[a or DEBIL]
    if not rb then rb = setmetatable({}, DEBIL); ra[a or DEBIL] = rb end
    local img = rb[b or DEBIL]
    if not img then
        local clave = id .. "|" .. claveColor(a) .. "|" .. claveColor(b)
        img = ICONO_CACHE[clave]
        rb[b or DEBIL] = img
    end
    if not img then
        local clave = id .. "|" .. claveColor(a) .. "|" .. claveColor(b)
        local d = love.image.newImageData(7, 7)
        local bb = b or mezcla(a, C.negro, 0.35)
        for fy = 1, 7 do
            for fx = 1, 7 do
                local ch = f[fy]:sub(fx, fx)
                local c = (ch == "a" and a) or (ch == "b" and bb) or PAL_FIJA[ch]
                if ch ~= "." and c then d:setPixel(fx - 1, fy - 1, c[1], c[2], c[3], 1) end
            end
        end
        -- (antes) img = lg.newImage(d); img:setFilter("nearest", "nearest")   (una imagen por icono)
        -- (4.0) todos los iconos van en una sola hoja de 64 x 8 casillas: la consola los dibuja juntos
        local A = ICONO_RAPIDO.hoja
        if not A or A.n >= 512 then
            A = {n = 0, img = lg.newImage(love.image.newImageData(512, 64))}
            A.img:setFilter("nearest", "nearest"); ICONO_RAPIDO.hoja = A
        end
        local hx, hy = (A.n % 64) * 8, floor(A.n / 64) * 8
        A.n = A.n + 1
        A.img:replacePixels(d, 1, 1, hx, hy)
        img = {A.img, lg.newQuad(hx, hy, 7, 7, 512, 64)}
        ICONO_CACHE[clave] = img
        rb[b or DEBIL] = img
    end
    lg.setColor(1, 1, 1, alfa or 1)
    -- (antes) lg.draw(img, floor(x), floor(y), 0, s or 1, s or 1)
    lg.draw(img[1], img[2], floor(x), floor(y), 0, s or 1, s or 1)   -- (4.0)
end

-- =====================================================================
-- LOGROS
-- =====================================================================
local Logro = {}
function Logro.dar(id)
    for i, l in ipairs(LOGROS) do
        if l.id == id and not save.logro[i] then
            save.logro[i] = true
            G.logroCola[#G.logroCola + 1] = i
            return true
        end
    end
end
function Logro.revisar()
    if save.toques >= 100 then Logro.dar("toques") end
    if save.total >= 1e3 then Logro.dar("mil") end
    if save.total >= 1e6 then Logro.dar("millon") end
    if save.total >= 1e9 then Logro.dar("milmill") end
    if save.total >= 1e12 then Logro.dar("billon") end
    if save.zonas >= 2 then Logro.dar("zona2") end
    if save.zonas >= 4 then Logro.dar("zona4") end
    if save.zonas >= 6 then Logro.dar("zona6") end
    local maxNv = 0
    for i = 1, NMAQ do maxNv = max(maxNv, save.nv[i]) end
    if maxNv >= 25 then Logro.dar("nv25") end
    if maxNv >= 100 then Logro.dar("nv100") end
    local r = Calc.robots()
    if r >= 1 then Logro.dar("robot1") end
    if r >= 10 then Logro.dar("rob10") end
    -- (antes) if r >= NMAQ then Logro.dar("rob24") end
    if r >= 24 then Logro.dar("rob24") end
    if save.cajas >= 5 then Logro.dar("caja5") end
    if save.cajas >= 25 then Logro.dar("caja25") end
    local todas = true
    for _, m in ipairs(MEJORAS) do if (save.mej[m.id] or 0) < 3 then todas = false end end
    if todas then Logro.dar("mejor5") end
    if save.novas >= 1 then Logro.dar("nova") end
    -- (version 2)
    if save.zonas >= 8 then Logro.dar("zona8") end
    if save.zonas >= 10 then Logro.dar("zona10") end
    if maxNv >= 200 then Logro.dar("nv200") end
    -- (antes) if r >= NMAQ then Logro.dar("rob40") end
    if r >= 40 then Logro.dar("rob40") end   -- (4.0)
    if save.cajas >= 100 then Logro.dar("caja100") end
    if save.encHechos >= 1 then Logro.dar("enc1") end
    if save.encHechos >= 25 then Logro.dar("enc25") end
    if save.encHechos >= 100 then Logro.dar("enc100") end
    if save.doradas >= 1 then Logro.dar("dorada") end
    if save.aliens >= 1 then Logro.dar("alien") end
    if save.eventos >= 5 then Logro.dar("evento5") end
    local inv = 0
    for _, m in ipairs(INVENTOS) do inv = inv + (save.inv[m.id] or 0) end
    if inv >= 1 then Logro.dar("inv1") end
    if inv >= 20 then Logro.dar("inv20") end
    if save.novas >= 5 then Logro.dar("nova5") end
    if save.estrellas >= 25 then Logro.dar("estr25") end
    if save.toques >= 1000 then Logro.dar("toq1k") end
    local compradas = 0
    for i = 1, NMAQ do if save.nv[i] > 0 then compradas = compradas + 1 end end
    -- (antes) if compradas >= NMAQ then Logro.dar("todas") end
    if compradas >= 40 then Logro.dar("todas") end   -- (4.0)
    if save.jugado >= 3600 then Logro.dar("hora") end
    if save.total >= 1e18 then Logro.dar("trillon") end
    if save.sombrero > 1 then Logro.dar("moda") end
end

-- =====================================================================
-- (version 2) ENCARGOS: 3 misiones a la vez. Dan dinero y TORNILLOS DORADOS.
-- =====================================================================
local function redondo(n) if n < 20 then return floor(n) end return floor(n / 5) * 5 end
function Enc.texto(e)
    if e.tipo == "hacer" then return "FABRICA " .. num(e.meta) .. " " .. infoMaq(e.i).cosa
    elseif e.tipo == "niveles" then return "SUBE " .. e.meta .. " NIVELES DE MAQUINAS"
    elseif e.tipo == "cajas" then return "ATRAPA " .. e.meta .. ((e.meta == 1) and " CAJA ESPACIAL" or " CAJAS ESPACIALES")
    elseif e.tipo == "toques" then return "APRIETA A " .. e.meta .. " VECES EN LAS MAQUINAS"
    elseif e.tipo == "ganar" then return "GANA " .. dinero(e.meta)
    elseif e.tipo == "robot" then return "CONTRATA UN ROBOT NUEVO" end
    return "?"
end
function Enc.icono(e)
    if e.tipo == "hacer" then local m = infoMaq(e.i); return m.ic, m.a, m.b
    elseif e.tipo == "niveles" then return "pila", C.verde
    elseif e.tipo == "cajas" then return "tuerca", C.rosa
    elseif e.tipo == "toques" then return "engrane", C.naranja
    elseif e.tipo == "ganar" then return "sol", C.amarillo
    else return "robotito", C.cian, C.azul end
end
-- el premio en dinero se calcula al terminarlo (asi siempre vale la pena)
function Enc.premio() return max(150, Calc.porSegundo(true) * 90, save.dinero * 0.03) * (1 + 0.5 * save.inv.sello) end
function Enc.nuevo()
    local tipos = {"niveles", "cajas", "toques", "ganar"}
    local mias = {}
    local sinRobot = false
    for i = 1, NMAQ do
        if save.nv[i] > 0 and zonaDe(i) <= save.zonas then
            mias[#mias + 1] = i
            if not save.robot[i] then sinRobot = true end
        end
    end
    if #mias > 0 then tipos[#tipos + 1] = "hacer"; tipos[#tipos + 1] = "hacer" end
    if sinRobot then tipos[#tipos + 1] = "robot" end
    -- que no salgan dos encargos iguales a la vez
    local usados = {}
    for _, e in ipairs(save.enc) do usados[e.tipo] = (usados[e.tipo] or 0) + 1 end
    local tipo
    for _ = 1, 20 do
        tipo = tipos[rnd(1, #tipos)]
        if not usados[tipo] or (tipo == "hacer" and usados[tipo] < 2) then break end
    end
    local e = {tipo = tipo, i = 0, prog = 0, torn = (rnd() < 0.35) and 2 or 1}
    if tipo == "hacer" then
        -- casi siempre una de las maquinas mas nuevas
        local k = max(1, #mias - rnd(0, 3))
        e.i = mias[k]
        local t = Calc.ciclo(e.i)
        e.meta = max(5, min(150, redondo(rnd(45, 100) / t)))
    elseif tipo == "niveles" then e.meta = rnd(2, 6) * 5
    elseif tipo == "cajas" then e.meta = rnd(1, 3); e.torn = e.torn + 1
    elseif tipo == "toques" then e.meta = rnd(3, 8) * 10
    elseif tipo == "ganar" then
        local ps = Calc.porSegundo(true)
        local m = max(300, ps * rnd(60, 150), save.dinero * 0.5)
        local p10 = 10 ^ floor(math.log10(m))
        e.meta = math.ceil(m / p10) * p10   -- un numero redondito
    else e.meta = 1 end
    return e
end
function Enc.llenar() while #save.enc < 3 do save.enc[#save.enc + 1] = Enc.nuevo() end end
function Enc.contar(tipo, i, n)
    if not (save and save.enc) then return end
    for k, e in ipairs(save.enc) do
        if e.tipo == tipo and (tipo ~= "hacer" or e.i == i) and e.prog < e.meta then
            e.prog = min(e.meta, e.prog + (n or 1))
            if e.prog >= e.meta then Enc.terminar(k) end
        end
    end
end
function Enc.terminar(k)
    local e = save.enc[k]
    local d = Enc.premio()
    save.enc[k] = Enc.nuevo()        -- primero se cambia (asi el premio no cuenta para el mismo encargo)
    save.dinero = save.dinero + d; save.total = save.total + d; save.totalRun = save.totalRun + d
    save.tornillos = save.tornillos + e.torn
    save.encHechos = save.encHechos + 1
    sonar(SFX.encargo)
    chispas(W / 2, 40, C.amarillo, 25, 60)
    avisar("ENCARGO LISTO! +" .. dinero(d) .. " Y " .. e.torn .. ((e.torn == 1) and " TORNILLO DORADO" or " TORNILLOS DORADOS"), C.amarillo, 3)
end
-- A en el menu de encargos: cambiar uno que no te gusta (cada 30 segundos)
function Enc.cambiar(k)
    if G.cambiarEnc > 0 then
        sonar(SFX.error); avisar("PUEDES CAMBIAR OTRO EN " .. floor(G.cambiarEnc + 1) .. " S", C.rojo, 1.5)
        return
    end
    save.enc[k] = nil
    local nuevo = Enc.nuevo()
    save.enc[k] = nuevo
    G.cambiarEnc = 30
    sonar(SFX.compra); avisar("ENCARGO NUEVO: " .. Enc.texto(nuevo), C.cian, 2)
end

-- =====================================================================
-- LAS MAQUINAS
-- =====================================================================
local Fab = {}
-- donde esta la maquina m en la pantalla
function Fab.x(m) return 8 + (m - 1) * 58 end
Fab.PISO = 122       -- donde se paran las maquinas
Fab.CINTA = 126      -- la cinta transportadora

function Fab.terminar(i)
    local _, pago = Calc.ciclo(i)
    ganar(pago)
    local maqI, z, m = infoMaq(i)
    G.maq[i].golpe = 0.25
    if z == save.zona then
        local x = Fab.x(m) + 20
        flotar("+" .. dinero(pago), x - textoAncho("+" .. dinero(pago)) / 2 + 2, Fab.PISO - 50)
        if #G.cinta < 40 then G.cinta[#G.cinta + 1] = {x = x - 3, ic = maqI.ic, a = maqI.a, b = maqI.b} end
        if not save.robot[i] then sonar(SFX.moneda) end
    end
    Logro.dar("uno")
    Enc.contar("hacer", i, 1)   -- (version 2) cuenta para los encargos
end

function Fab.actualizar(dt)
    for i = 1, NMAQ do
        local q = G.maq[i]
        q.golpe = max(0, q.golpe - dt)
        if save.nv[i] > 0 and save.zonas >= zonaDe(i) then
            local auto = Calc.automatica(i)
            if auto then q.on = true end
            if q.on then
                local t = Calc.ciclo(i)
                q.p = q.p + dt / t
                local vueltas = 0
                while q.p >= 1 and vueltas < 50 do
                    q.p = q.p - 1; vueltas = vueltas + 1
                    Fab.terminar(i)
                    if not Calc.automatica(i) then q.on = false; q.p = 0; break end
                end
            end
        end
    end
    -- la cinta lleva las cosas al tubo de la derecha
    for k = #G.cinta, 1, -1 do
        local c = G.cinta[k]
        c.x = c.x + 34 * dt
        if c.x > W - 14 then
            table.remove(G.cinta, k)
            chispas(W - 10, Fab.CINTA - 2, ZONAS[save.zona].col, 3, 25)
        end
    end
end

-- A en una maquina: comprarla, prenderla o darle un empujon
function Fab.apretar()
    local z = save.zona
    if z > save.zonas then
        -- (antes) local precio = Eco.zona(z)
        local precio = Precio.zona(z)
        if pagar(precio) then
            save.zonas = z
            sonar(SFX.logro); G.flash = 0.4
            avisar("ZONA NUEVA: " .. ZONAS[z].nombre .. "!", ZONAS[z].col, 3)
            chispas(W / 2, 90, ZONAS[z].col, 40, 70)
            guardar()
        else
            sonar(SFX.error); avisar("TE FALTAN " .. dinero(precio - save.dinero), C.rojo, 1.5)
        end
        return
    end
    local i = (z - 1) * 4 + save.sel
    local q = G.maq[i]
    if save.nv[i] == 0 then
        -- (antes) local precio = Eco.base(i)
        local precio = Precio.maq(i)
        if pagar(precio) then
            save.nv[i] = 1
            sonar(SFX.compra)
            chispas(Fab.x(save.sel) + 20, Fab.PISO - 25, ZONAS[z].col, 20, 50)
            avisar("COMPRASTE: " .. infoMaq(i).n .. "!", ZONAS[z].col)
        else
            sonar(SFX.error); avisar("TE FALTAN " .. dinero(precio - save.dinero), C.rojo, 1.5)
        end
        return
    end
    save.toques = save.toques + 1
    Enc.contar("toques", nil, 1)   -- (version 2)
    sonar(SFX.toque)
    chispas(Fab.x(save.sel) + 20, Fab.PISO - 30, C.amarillo, 3, 30)
    q.golpe = 0.15
    if not q.on then q.on = true; q.p = 0
    else q.p = q.p + (0.2 + 0.1 * save.mej.toque) end
end

-- X: mejorar la maquina elegida
function Fab.mejorar(silencioso)
    local z = save.zona
    if z > save.zonas then return false end
    local i = (z - 1) * 4 + save.sel
    local nv = save.nv[i]
    if nv == 0 then if not silencioso then sonar(SFX.error); avisar("PRIMERO COMPRALA CON A", C.rojo, 1.5) end return false end
    if nv >= NIVEL_MAX then if not silencioso then sonar(SFX.error); avisar("YA ESTA AL MAXIMO!", C.amarillo, 1.5) end return false end
    -- (antes) local precio = Eco.mejora(i, nv)
    local precio = Precio.mejora(i, nv)
    if pagar(precio) then
        save.nv[i] = nv + 1
        Enc.contar("niveles", nil, 1)   -- (version 2)
        sonar(SFX.mejora)
        if Eco.hito(nv + 1) > Eco.hito(nv) then
            sonar(SFX.logro); G.flash = 0.25
            avisar("NIVEL " .. (nv + 1) .. ": AHORA GANA x2!", C.amarillo, 2.5)
            chispas(Fab.x(save.sel) + 20, Fab.PISO - 30, C.amarillo, 30, 60)
        else
            chispas(Fab.x(save.sel) + 20, Fab.PISO - 10, C.verde, 6, 30)
        end
        return true
    end
    if not silencioso then sonar(SFX.error); avisar("TE FALTAN " .. dinero(precio - save.dinero), C.rojo, 1.5) end
    return false
end

-- Y: contratar un robot para la maquina
function Fab.robot()
    local z = save.zona
    if z > save.zonas then return end
    local i = (z - 1) * 4 + save.sel
    if save.nv[i] == 0 then sonar(SFX.error); avisar("PRIMERO COMPRA LA MAQUINA", C.rojo, 1.5) return end
    if save.robot[i] then sonar(SFX.menu); avisar("ESTE ROBOT YA TRABAJA AQUI", C.cian, 1.5) return end
    -- (antes) local precio = Eco.robot(i)
    local precio = Precio.robot(i)
    if pagar(precio) then
        save.robot[i] = true
        Enc.contar("robot", nil, 1)   -- (version 2)
        sonar(SFX.robot)
        avisar("ROBOT CONTRATADO! AHORA TRABAJA SOLA", C.cian, 2.5)
        chispas(Fab.x(save.sel) + 36, Fab.PISO - 8, C.cian, 20, 50)
        guardar()
    else
        sonar(SFX.error); avisar("TE FALTAN " .. dinero(precio - save.dinero), C.rojo, 1.5)
    end
end

-- =====================================================================
-- CAJAS ESPACIALES (caen del cielo, se atrapan con B)
-- =====================================================================
local Caja = {}
--[[ (antes) cajas de la version 1
function Caja.siguiente() G.cajaEn = (50 + rnd() * 50) / (1 + 0.25 * save.mej.iman) end
function Caja.actualizar(dt)
    if G.turbo then G.turbo.t = G.turbo.t - dt; if G.turbo.t <= 0 then G.turbo = nil; avisar("SE ACABO EL TURBO", C.gris, 1.5) end end
    if G.ayuda > 0 then G.ayuda = max(0, G.ayuda - dt) end
    if G.caja then
        local c = G.caja
        c.t = c.t - dt
        c.y = min(c.yFin, c.y + 14 * dt)
        if c.t <= 0 then G.caja = nil; Caja.siguiente() end
        return
    end
    if save.zona > save.zonas then return end
    G.cajaEn = G.cajaEn - dt
    if G.cajaEn <= 0 then
        G.caja = {x = 20 + rnd() * (W - 40), y = 30, yFin = 58 + rnd() * 20, t = 12}
        sonar(SFX.menu)
    end
end
function Caja.atrapar()
    if not G.caja then return false end
    local c = G.caja
    G.caja = nil
    Caja.siguiente()
    save.cajas = save.cajas + 1
    sonar(SFX.caja)
    chispas(c.x, c.y, C.amarillo, 30, 70)
    local r = rnd()
    local ps = Calc.porSegundo(true)
    if r < 0.5 or ps <= 0 then
        local premio = max(50 + save.dinero * 0.05, ps * 45)
        ganar(premio)
        avisar("BOLSA DE MONEDAS: +" .. dinero(premio), C.amarillo, 2.5)
        flotar("+" .. dinero(premio), c.x - 10, c.y - 6, C.amarillo)
    elseif r < 0.8 then
        G.turbo = {x = 2, t = 30}
        avisar("TURBO! TODO GANA x2 POR 30 SEGUNDOS", C.naranja, 2.8)
    else
        G.ayuda = 30
        avisar("AYUDANTES! TODAS LAS MAQUINAS SOLAS 30 S", C.cian, 2.8)
    end
    return true
end
]]
-- (version 2) cajas normales, CAJAS DORADAS (traen tornillos), NAVES ALIEN y EVENTOS ESPECIALES
function Caja.siguiente() G.cajaEn = (50 + rnd() * 50) / (1 + 0.25 * save.mej.iman) end
function Caja.soltar(tipo, vida)
    local dorada = (tipo == nil) and rnd() < (0.08 + 0.04 * save.inv.radar)
    G.caja = {x = 20 + rnd() * (W - 40), y = 30, yFin = 58 + rnd() * 20, t = vida or 12,
        tipo = tipo or (dorada and "dorada" or "normal")}
    if G.caja.tipo == "alien" then G.caja.x = -20; G.caja.y = 52; G.caja.yFin = 52; sonar(SFX.alien) else sonar(SFX.menu) end
end
Caja.EVENTOS = {
    {id = "meteoros", t = 25, n = "LLUVIA DE METEORITOS!", d = "CAEN MUCHAS CAJAS: USA B", col = C.naranja},
    {id = "horaloca", t = 30, n = "HORA LOCA!", d = "TODAS LAS MAQUINAS VAN AL DOBLE DE RAPIDO", col = C.rosa},
    {id = "alien", t = 15, n = "UNA NAVE ALIEN!", d = "VINO DE VISITA: APRIETA B PARA SALUDAR", col = C.verde},
}
function Caja.evento(id)
    local ev = Caja.EVENTOS[rnd(1, #Caja.EVENTOS)]
    for _, e in ipairs(Caja.EVENTOS) do if e.id == id then ev = e end end
    G.evento = {id = ev.id, t = ev.t, n = ev.n, col = ev.col}
    save.eventos = save.eventos + 1
    sonar(SFX.evento); G.flash = 0.3
    avisar(ev.n .. " " .. ev.d, ev.col, 3.5)
    if ev.id == "alien" then G.caja = nil; Caja.soltar("alien", ev.t) end
    if ev.id == "meteoros" then G.cajaEn = 1 end
end
function Caja.actualizar(dt)
    -- (antes) if G.turbo then G.turbo.t = G.turbo.t - dt; if G.turbo.t <= 0 then G.turbo = nil; avisar("SE ACABO EL TURBO", C.gris, 1.5) end end
    if G.turbo then G.turbo.t = G.turbo.t - dt; if G.turbo.t <= 0 then G.turbo = nil; if not G.aviso then avisar("SE ACABO EL TURBO", C.gris, 1.5) end end end
    if G.ayuda > 0 then G.ayuda = max(0, G.ayuda - dt) end
    G.cambiarEnc = max(0, G.cambiarEnc - dt)
    -- eventos especiales
    if G.evento then
        G.evento.t = G.evento.t - dt
        if G.evento.t <= 0 then G.evento = nil end
    elseif save.zona <= save.zonas then
        G.eventoEn = G.eventoEn - dt
        if G.eventoEn <= 0 then G.eventoEn = 150 + rnd() * 150; Caja.evento() end
    end
    local lluvia = G.evento and G.evento.id == "meteoros"
    if G.caja then
        local c = G.caja
        c.t = c.t - dt
        if c.tipo == "alien" then
            c.x = min(W / 2, c.x + 60 * dt)          -- la nave llega volando
            if c.t < 2 then c.x = W / 2 + (2 - c.t) * 90 end   -- y se va
        else
            c.y = min(c.yFin, c.y + 14 * dt)
        end
        if c.t <= 0 then G.caja = nil; if lluvia then G.cajaEn = 0.6 else Caja.siguiente() end end
        return
    end
    if save.zona > save.zonas then return end
    G.cajaEn = G.cajaEn - dt
    if G.cajaEn <= 0 then Caja.soltar(nil, lluvia and 5 or 12) end
end
function Caja.atrapar()
    if not G.caja then return false end
    local c = G.caja
    G.caja = nil
    local lluvia = G.evento and G.evento.id == "meteoros"
    if lluvia then G.cajaEn = 1.2 else Caja.siguiente() end
    sonar(SFX.caja)
    local ps = Calc.porSegundo(true)
    if c.tipo == "alien" then
        local t = rnd(3, 5)
        local premio = max(500, ps * 120, save.dinero * 0.1)
        ganar(premio)
        save.tornillos = save.tornillos + t
        save.aliens = save.aliens + 1
        if G.evento and G.evento.id == "alien" then G.evento = nil end
        sonar(SFX.alien)
        chispas(c.x, c.y, C.verde, 40, 80)
        avisar("LOS ALIENS TE REGALAN " .. t .. " TORNILLOS DORADOS Y " .. dinero(premio) .. "!", C.verde, 3.5)
        return true
    end
    save.cajas = save.cajas + 1
    Enc.contar("cajas", nil, 1)
    chispas(c.x, c.y, C.amarillo, 30, 70)
    if c.tipo == "dorada" then
        local t = rnd(2, 3)
        local premio = max(300, ps * 120, save.dinero * 0.08)
        ganar(premio)
        save.tornillos = save.tornillos + t
        save.doradas = save.doradas + 1
        G.flash = 0.3
        avisar("CAJA DORADA! +" .. dinero(premio) .. " Y " .. t .. " TORNILLOS DORADOS", C.amarillo, 3)
        flotar("+" .. t .. " TORNILLOS", c.x - 16, c.y - 6, C.amarillo)
        return true
    end
    local r = rnd()
    if r < 0.5 or ps <= 0 or lluvia then
        local premio = max(50 + save.dinero * 0.05, ps * 45)
        if lluvia then premio = max(30 + save.dinero * 0.02, ps * 15) end
        ganar(premio)
        avisar("BOLSA DE MONEDAS: +" .. dinero(premio), C.amarillo, 2.5)
        flotar("+" .. dinero(premio), c.x - 10, c.y - 6, C.amarillo)
    elseif r < 0.8 then
        -- (antes) G.turbo = {x = 2, t = 30}
        G.turbo = {x = 2, t = Calc.duraTurbo()}
        avisar("TURBO! TODO GANA x2 POR " .. Calc.duraTurbo() .. " SEGUNDOS", C.naranja, 2.8)
    else
        -- (antes) G.ayuda = 30
        G.ayuda = Calc.duraTurbo()
        avisar("AYUDANTES! TODAS LAS MAQUINAS SOLAS " .. Calc.duraTurbo() .. " S", C.cian, 2.8)
    end
    return true
end

-- =====================================================================
-- SUPERNOVA (volver a empezar con estrellas)
-- =====================================================================
--[[ (antes) supernova de la version 1
local function supernova()
    local nuevas = Calc.estrellasNuevas()
    if nuevas < 1 then return end
    local guardo = {estrellas = save.estrellas + nuevas, novas = save.novas + 1, total = save.total, logro = save.logro,
        toques = save.toques, cajas = save.cajas, sonido = save.sonido, musica = save.musica, novedad = save.novedad, jugado = save.jugado}
    save = porDefecto()
    for k, v in pairs(guardo) do save[k] = v end
    for i = 1, NMAQ do G.maq[i].p = 0; G.maq[i].on = false end
    G.cinta, G.caja, G.turbo, G.ayuda = {}, nil, nil, 0
    Caja.siguiente()
    G.estado = "juego"
    G.flash = 1.2; G.temblor = 0.8
    sonar(SFX.nova)
    Logro.revisar()
    avisar("SUPERNOVA! TIENES " .. save.estrellas .. " ESTRELLAS: +" .. save.estrellas * 10 .. "% DINERO", C.amarillo, 4)
    guardar()
end
]]
-- (version 2) la supernova tambien guarda los tornillos, inventos y la moda, y usa el KIT DE ARRANQUE
local function supernova()
    local nuevas = Calc.estrellasNuevas()
    if nuevas < 1 then return end
    local guardo = {estrellas = save.estrellas + nuevas, novas = save.novas + 1, total = save.total, logro = save.logro,
        toques = save.toques, cajas = save.cajas, sonido = save.sonido, musica = save.musica, novedad = save.novedad, jugado = save.jugado,
        tornillos = save.tornillos, encHechos = save.encHechos, doradas = save.doradas, aliens = save.aliens, eventos = save.eventos,
        -- (antes) sombrero = save.sombrero, colorRob = save.colorRob, inv = save.inv}
        sombrero = save.sombrero, colorRob = save.colorRob, inv = save.inv, doomsday = save.doomsday, fiestas = save.fiestas, reyes = save.reyes,
            doomsita = save.doomsita, doomCompras = save.doomCompras, cometas = save.cometas}   -- (3.0)
    save = porDefecto()
    for k, v in pairs(guardo) do save[k] = v end
    local kit = save.inv.kit
    for m = 1, min(4, kit) do save.nv[m] = max(1, save.nv[m]); save.robot[m] = true end
    if kit >= 5 then save.dinero = Precio.zona(2) end
    Enc.llenar()
    for i = 1, NMAQ do G.maq[i].p = 0; G.maq[i].on = false end
    G.cinta, G.caja, G.turbo, G.ayuda, G.evento = {}, nil, nil, 0, nil
    Caja.siguiente()
    G.estado = "juego"
    G.flash = 1.2; G.temblor = 0.8
    sonar(SFX.nova)
    Logro.revisar()
    avisar("SUPERNOVA! TIENES " .. save.estrellas .. " ESTRELLAS: +" .. save.estrellas * 10 .. "% DINERO", C.amarillo, 4)
    guardar()
end

-- =====================================================================
-- GANANCIAS MIENTRAS NO JUGABAS
-- =====================================================================
local function gananciaFuera()
    local ahora = os.time()
    local seg = ahora - (save.ultima or ahora)
    if seg < 60 or seg > 60 * 60 * 24 * 60 then return end   -- (si el reloj de la consola se movio raro, nada)
    local n = save.mej.bateria
    local tope = (2 + 2 * n) * 3600
    local pct = (25 + 10 * n) / 100
    local usados = min(seg, tope)
    local g = Calc.porSegundo(true) * usados * pct
    if g < 1 then return end
    ganar(g)
    local h, mi = floor(usados / 3600), floor((usados % 3600) / 60)
    local cuanto = (h > 0) and (h .. " H " .. mi .. " MIN") or (mi .. " MIN")
    G.popup = {titulo = "BIENVENIDO DE VUELTA!", lineas = {"MIENTRAS NO ESTABAS (" .. cuanto .. ")", "TUS ROBOTS GANARON:"},
        grande = dinero(g), col = C.verde}
end

-- =====================================================================
-- (idea de Maximo) QUE HAY DE NUEVO?
--  * La primera vez que entras despues de una actualizacion sale esta
--    ventana con todo lo nuevo. Tambien esta en el MENU (START), en AJUSTES.
--  * Cada actualizacion: subir NV.VER y poner arriba lo nuevo (v = VER).
-- =====================================================================
-- (antes) local NV = {VER = 1, FILAS = 6}
-- (antes) local NV = {VER = 2, FILAS = 6, TXT = "2.0"}
-- (antes) local NV = {VER = 3, FILAS = 6, TXT = "3.0"}   -- TXT: la version que sale en la pantalla y en el menu de la consola (V2.0)
local NV = {VER = 3, FILAS = 6, TXT = "4.0"}   -- (4.0) TXT: la version que sale en la pantalla
NV.LISTA = {
    -- (version 2) lo nuevo va arriba
    {v = 2, col = C.rosa,     t = "4 ZONAS NUEVAS!",          d = "PANADERIA ESPACIAL, FABRICA DE JUGUETES, FUNDICION DE METEORITOS Y PORTAL CUANTICO", i = function(x, y) icono("dona", x - 3, y - 3, 1, C.rosa, C.naranja) end},
    {v = 2, col = C.amarillo, t = "ENCARGOS",                 d = "3 MISIONES A LA VEZ EN EL MENU. DAN DINERO Y TORNILLOS DORADOS", i = function(x, y) icono("tornillo", x - 3, y - 3, 1, C.amarillo, C.naranja) end},
    {v = 2, col = C.cian,     t = "INVENTOS",                 d = "COMPRALOS CON TORNILLOS DORADOS. NO SE PIERDEN EN LA SUPERNOVA", i = function(x, y) icono("atomo", x - 3, y - 3, 1, C.cian, C.rosa) end},
    {v = 2, col = C.naranja,  t = "EVENTOS ESPECIALES",       d = "LLUVIA DE METEORITOS, HORA LOCA Y NAVES ALIEN QUE TE TRAEN REGALOS", i = function(x, y) icono("meteoro", x - 3, y - 3, 1, C.gris) end},
    {v = 2, col = C.verde,    t = "CAJAS DORADAS",            d = "A VECES CAE UNA CAJA DE ORO CON TORNILLOS DORADOS. ATRAPALA CON B!", i = function(x, y) icono("lingote", x - 3, y - 3, 1, C.amarillo, C.naranja) end},
    {v = 2, col = C.morado,   t = "SOMBREROS Y COLORES",      d = "VISTE A TUS ROBOTS EN AJUSTES. SE GANAN CON LOGROS", i = function(x, y) icono("robotito", x - 3, y - 3, 1, C.morado, C.azul) end},
    {v = 2, col = C.azul,     t = "20 LOGROS NUEVOS",         d = "AHORA HAY 38 LOGROS. CADA UNO DA +5% DE DINERO PARA SIEMPRE", i = function(x, y) icono("galaxia", x - 3, y - 3, 1, C.azul) end},
    -- (version 1)
    {v = 1, col = C.naranja,  t = "ROBOFABRICA ESTELAR!",     d = "UN JUEGO NUEVO: HAZ CRECER TU ESTACION ESPACIAL DE ROBOTS", i = function(x, y) icono("engrane", x - 3, y - 3, 1, C.naranja) end},
    {v = 1, col = C.amarillo, t = "6 ZONAS Y 24 MAQUINAS",    d = "DE TUERCAS Y CHIPS HASTA COHETES Y MINI SOLES", i = function(x, y) icono("sol", x - 3, y - 3, 1, C.amarillo) end},
    {v = 1, col = C.cian,     t = "CONTRATA ROBOTS",          d = "CON Y. CADA ROBOT HACE QUE SU MAQUINA TRABAJE SOLA", i = function(x, y) icono("chip", x - 3, y - 3, 1, C.cian) end},
    {v = 1, col = C.verde,    t = "MEJORA HASTA NIVEL 200",   d = "CON X (DEJALO APRETADO). EN NIVEL 10, 25, 50, 100... GANAN x2", i = function(x, y) icono("pila", x - 3, y - 3, 1, C.verde) end},
    {v = 1, col = C.rosa,     t = "CAJAS ESPACIALES",         d = "CAEN DEL CIELO: ATRAPALAS CON B. MONEDAS, TURBO O AYUDANTES", i = function(x, y) icono("corazon", x - 3, y - 3, 1, C.rosa) end},
    {v = 1, col = C.morado,   t = "LOGROS Y SUPERNOVA",       d = "18 LOGROS (+5% CADA UNO) Y ESTRELLAS QUE DAN +10% PARA SIEMPRE", i = function(x, y) icono("polvo", x - 3, y - 3, 1, C.morado) end},
    {v = 1, col = C.azul,     t = "GANAS AUNQUE NO JUEGUES",  d = "SE GUARDA SOLO Y TUS ROBOTS SIGUEN TRABAJANDO UN RATO", i = function(x, y) icono("cohete", x - 3, y - 3, 1, C.azul) end},
}
function NV.abrir() G.nuevo = {s = 0}; sonar(SFX.menu) end
function NV.cerrar()
    G.nuevo = nil
    if (save.novedad or 0) < NV.VER then save.novedad = NV.VER; guardar() end
    sonar(SFX.menu)
end
function NV.accion(a)
    local maxS = max(0, #NV.LISTA - NV.FILAS)
    if a == "arriba" then G.nuevo.s = max(0, G.nuevo.s - 1); sonar(SFX.menu)
    elseif a == "abajo" then G.nuevo.s = min(maxS, G.nuevo.s + 1); sonar(SFX.menu)
    elseif a == "a" or a == "b" or a == "start" or a == "atras" then NV.cerrar() end
end

-- =====================================================================
-- DIBUJO
-- =====================================================================
local Dib = {}
local ESTRELLAS = {}
local function crearEstrellas()
    love.math.setRandomSeed(77)
    for i = 1, 90 do ESTRELLAS[i] = {x = rnd() * W, y = rnd() * H, c = rnd(1, 3), b = rnd()} end
    love.math.setRandomSeed(os.time())
end

function Dib.panel(x, y, w, h, borde, fondo)
    color(fondo or C.panel, 0.96); lg.rectangle("fill", x, y, w, h)
    color(borde or C.oscuro); lg.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1)
end

-- boton redondito con letra (A, B, X, Y...)
local COL_BOTON = {A = C.verde, B = C.rojo, X = C.azul, Y = C.amarillo, START = C.gris, L1 = C.gris, R1 = C.gris}
function Dib.boton(letra, x, y)
    local w = max(7, textoAncho(letra) + 4)
    color(COL_BOTON[letra] or C.gris); lg.rectangle("fill", x, y, w, 7)
    texto(letra, x + (w - textoAncho(letra)) / 2, y + 1, 1, C.negro)
    return w
end
-- fila de botones centrada: {{"A", "JUGAR"}, ...}
function Dib.botones(lista, y)
    local total = 0
    for _, b in ipairs(lista) do total = total + max(7, textoAncho(b[1]) + 4) + 3 + textoAncho(b[2]) + 8 end
    local x = floor((W - total + 8) / 2)
    for _, b in ipairs(lista) do
        x = x + Dib.boton(b[1], x, y) + 3
        texto(b[2], x, y + 1, 1, C.blanco)
        x = x + textoAncho(b[2]) + 8
    end
end

function Dib.estrellas(dy)
    for _, s in ipairs(ESTRELLAS) do
        local b = 0.4 + 0.6 * abs(sin(tiempo * (0.5 + s.b) + s.b * 10))
        lg.setColor(1, 1, 1, b * 0.8)
        lg.rectangle("fill", floor(s.x), floor((s.y + (dy or 0)) % H), s.c == 3 and 2 or 1, 1)
    end
end

-- un robot trabajador (dibujado con cuadritos, se mueve)
-- (antes) function Dib.robot(x, y, col, fase, trabajando, mira)
function Dib.robot(x, y, col, fase, trabajando, mira, moda)
    local bote = trabajando and floor(abs(sin(tiempo * 8 + fase)) * 2) or floor(sin(tiempo * 2 + fase) + 0.5)
    y = y - bote
    -- (version 2) el color que elegiste en AJUSTES
    if moda and save then
        local cr = COLORES[save.colorRob]
        if cr.c then col = cr.c elseif cr.n == "ARCOIRIS" then col = ARCOIRIS[floor(tiempo * 4 + fase) % 6 + 1] end
    end
    -- antena
    color(C.gris); lg.rectangle("fill", x + 3, y, 1, 2)
    color((floor(tiempo * 3 + fase) % 2 == 0) and C.rojo or C.amarillo); lg.rectangle("fill", x + 3, y - 1, 1, 1)
    -- cabeza
    color(col); lg.rectangle("fill", x, y + 2, 8, 5)
    color(C.negro); lg.rectangle("fill", x + 1, y + 3, 6, 3)
    local parpadeo = (floor(tiempo * 1.3 + fase) % 5 == 0) and (tiempo * 1.3 + fase) % 1 < 0.15
    color(C.cian)
    if parpadeo then lg.rectangle("fill", x + 2, y + 4, 4, 1)
    else
        local o = mira or 0
        lg.rectangle("fill", x + 2 + o, y + 4, 1, 1); lg.rectangle("fill", x + 5 + o, y + 4, 1, 1)
    end
    -- cuerpo
    color(mezcla(col, C.negro, 0.25)); lg.rectangle("fill", x + 1, y + 7, 6, 4)
    color(C.amarillo); lg.rectangle("fill", x + 3, y + 8, 2, 1)
    if V3 and V3.TEX then V3.TEX.robot(x, y) end   -- (texturas) brillo arriba a la izquierda y sombra a la derecha
    -- brazos
    local brazo = trabajando and floor(sin(tiempo * 14 + fase) * 2) or 0
    color(col); lg.rectangle("fill", x - 1, y + 7 + brazo, 1, 3); lg.rectangle("fill", x + 8, y + 7 - brazo, 1, 3)
    -- ruedita
    color(C.oscuro); lg.rectangle("fill", x + 1, y + 11 + bote, 6, 2)
    color(C.gris); lg.rectangle("fill", x + 2 + floor(tiempo * 6) % 4, y + 11 + bote, 1, 1)
    -- (version 2) sombrero
    if moda and save and save.sombrero > 1 then Dib.sombrero(save.sombrero, x, y + 2) end
end
-- los sombreros se dibujan encima de la cabeza (x, y = esquina de la cabeza de 8 de ancho)
function Dib.sombrero(n, x, y)
    if n == 2 then       -- gorra
        color(C.rojo); lg.rectangle("fill", x, y - 3, 8, 3); lg.rectangle("fill", x + 6, y - 1, 4, 1)
        color(C.blanco); lg.rectangle("fill", x + 3, y - 3, 2, 1)
    elseif n == 3 then   -- mono (lazo)
        color(C.rosa); lg.rectangle("fill", x + 1, y - 3, 2, 3); lg.rectangle("fill", x + 5, y - 3, 2, 3)
        color(C.blanco); lg.rectangle("fill", x + 3, y - 2, 2, 1)
    elseif n == 4 then   -- casco de astronauta
        color(C.blanco, 0.9); lg.rectangle("fill", x - 1, y - 3, 10, 2); lg.rectangle("fill", x - 1, y - 1, 1, 5); lg.rectangle("fill", x + 8, y - 1, 1, 5)
        color(C.cian, 0.35); lg.rectangle("fill", x, y - 1, 8, 5)
    elseif n == 5 then   -- sombrero de mago
        color(C.morado); lg.rectangle("fill", x - 1, y - 1, 10, 1); lg.rectangle("fill", x + 1, y - 3, 6, 2)
        lg.rectangle("fill", x + 2, y - 5, 4, 2); lg.rectangle("fill", x + 3, y - 7, 2, 2)
        color(C.amarillo); lg.rectangle("fill", x + 3, y - 3, 1, 1)
    elseif n == 6 then   -- corona
        color(C.amarillo); lg.rectangle("fill", x, y - 2, 8, 2)
        lg.rectangle("fill", x, y - 4, 1, 2); lg.rectangle("fill", x + 3, y - 4, 2, 2); lg.rectangle("fill", x + 7, y - 4, 1, 2)
        color(C.rojo); lg.rectangle("fill", x + 3, y - 2, 2, 1)
    elseif n == 7 then   -- aureola
        color(C.amarillo, 0.6 + 0.4 * sin(tiempo * 5)); lg.ellipse("line", x + 4, y - 4, 5, 1.5)
    end
end

-- una maquina: cada una tiene su forma segun su numero
function Dib.maquina(i, x, y, compra)
    local maqI, z, m = infoMaq(i)
    local zc = ZONAS[z].col
    local q = G.maq[i]
    local cuerpo = mezcla(zc, C.negro, 0.45)
    local claro = mezcla(zc, C.blanco, 0.2)
    local sacude = (q.golpe > 0) and floor(sin(tiempo * 60)) or 0
    x = x + sacude
    local top = y - 40
    -- sombra
    color(C.negro, 0.35); lg.rectangle("fill", x + 2, y - 2, 42, 3)
    -- forma de arriba segun la maquina
    if m == 1 then
        -- piston que sube y baja
        local p = q.on and floor(abs(sin(q.p * math.pi)) * 6) or 0
        color(C.gris); lg.rectangle("fill", x + 18, top - 8 + p, 4, 10)
        color(claro); lg.rectangle("fill", x + 14, top - 10 + p, 12, 3)
    elseif m == 2 then
        -- chimenea con humo
        color(cuerpo); lg.rectangle("fill", x + 30, top - 10, 7, 12)
        color(claro); lg.rectangle("fill", x + 29, top - 11, 9, 2)
        if q.on then
            for k = 0, 2 do
                local t = (tiempo * 0.8 + k / 3) % 1
                color(C.gris, 0.6 * (1 - t)); lg.circle("fill", x + 33 + sin(t * 6 + k) * 3, top - 12 - t * 16, 2 + t * 3)
            end
        end
    elseif m == 3 then
        -- domo de vidrio
        color(C.cian, 0.35); lg.arc("fill", x + 22, top + 1, 13, math.pi, math.pi * 2)
        color(C.blanco, 0.6); lg.rectangle("fill", x + 14, top - 7, 2, 3)
        if q.on then icono(maqI.ic, x + 19, top - 9, 1, maqI.a, maqI.b, 0.4 + 0.4 * abs(sin(tiempo * 4))) end
    else
        -- antena gigante con bolita que brilla
        color(C.gris); lg.rectangle("fill", x + 21, top - 14, 2, 15)
        local b = q.on and (0.5 + 0.5 * abs(sin(tiempo * 6))) or 0.3
        color(zc, b); lg.circle("fill", x + 22, top - 15, 3)
        color(C.blanco, b); lg.rectangle("fill", x + 21, top - 16, 1, 1)
    end
    --[[ (antes) el cuerpo se armaba con 12 dibujos en cada cuadro; ahora es una imagen hecha una vez (V3.V4.cuerpo)
    color(cuerpo); lg.rectangle("fill", x, top, 44, 40)
    color(claro); lg.rectangle("fill", x, top, 44, 3)
    color(mezcla(cuerpo, C.negro, 0.3)); lg.rectangle("fill", x, y - 4, 44, 4)
    if V3 and V3.TEX then V3.TEX.maquina(x, top, m) end   -- (texturas) uniones, brillo, sombra y rejilla del metal
    -- remaches
    color(claro, 0.7)
    -- (antes) for _, r in ipairs({{2, 5}, {40, 5}, {2, 33}, {40, 33}}) do lg.rectangle("fill", x + r[1], top + r[2], 2, 2) end
    lg.rectangle("fill", x + 2, top + 5, 2, 2); lg.rectangle("fill", x + 40, top + 5, 2, 2)     -- (3.0) sin tablas nuevas
    lg.rectangle("fill", x + 2, top + 33, 2, 2); lg.rectangle("fill", x + 40, top + 33, 2, 2)
    -- ventana con lo que fabrica
    color(C.negro); lg.rectangle("fill", x + 12, top + 7, 20, 18)
    ]]
    V3.V4.cuerpo(i, m, zc, x, top)   -- (4.0)
    color(zc, 0.15 + (q.on and 0.15 * abs(sin(tiempo * 5)) or 0)); lg.rectangle("fill", x + 12, top + 7, 20, 18)
    icono(maqI.ic, x + 15, top + 9, 2, maqI.a, maqI.b, compra and 1 or 0.35)
    -- lucecitas de trabajo
    for k = 0, 2 do
        local on = q.on and (floor(tiempo * 6) % 3 == k)
        color(on and C.verde or C.oscuro); lg.rectangle("fill", x + 14 + k * 6, top + 29, 4, 2)
    end
    -- boca que suelta las cosas a la cinta
    -- (antes) color(C.negro); lg.rectangle("fill", x + 16, y - 8, 12, 4)
    -- (4.0) ya viene en la imagen
end

function Dib.maquinaFantasma(x, y, precio, alcanza, z)
    local top = y - 40
    local zc = ZONAS[z].col
    color(zc, 0.08); lg.rectangle("fill", x, top, 44, 40)
    color(zc, 0.4 + 0.2 * sin(tiempo * 3))
    for k = 0, 43, 4 do lg.rectangle("fill", x + k, top, 2, 1); lg.rectangle("fill", x + k, y - 1, 2, 1) end
    for k = 0, 39, 4 do lg.rectangle("fill", x, top + k, 1, 2); lg.rectangle("fill", x + 43, top + k, 1, 2) end
    texto("?", x + 20, top + 10, 2, zc, 0.8)
    -- (antes) local t = dinero(precio)
    local t = V3.memo(V3.FAN[z * 4 + floor(x)] or "fan", precio, dinero)   -- (3.0)
    texto(t, x + 22 - textoAncho(t) / 2, top + 26, 1, alcanza and C.verde or C.gris)
end

function Dib.escena()
    local z = save.zona
    local Z = ZONAS[z]
    local y0, y1 = 34, 148
    -- pared
    color(Z.pared); lg.rectangle("fill", 0, y0, W, y1 - y0)
    if V3 and V3.TEX then V3.TEX.pared(z) end   -- (texturas) la pared con paneles, remaches y rejillas (hecha una vez)
    -- ventanas al espacio
    for k = 0, 2 do
        local wx = 12 + k * 78
        lg.setScissor(wx, 40, 60, 22)
        color(C.negro); lg.rectangle("fill", wx, 40, 60, 22)
        for s = 1, 16 do
            local e = ESTRELLAS[(k * 16 + s) % #ESTRELLAS + 1]
            lg.setColor(1, 1, 1, 0.5 + 0.5 * abs(sin(tiempo + s)))
            lg.rectangle("fill", wx + (e.x + tiempo * 3 * e.c) % 60, 40 + e.y % 22, 1, 1)
        end
        if k == 1 then
            color(Z.planeta); lg.circle("fill", wx + 44, 58, 12)
            color(C.blanco, 0.25); lg.circle("fill", wx + 40, 54, 4)
        end
        lg.setScissor()
        color(mezcla(Z.pared, C.blanco, 0.25)); lg.rectangle("line", wx - 0.5, 39.5, 61, 23)
    end
    -- tubos en la pared
    color(mezcla(Z.pared, C.blanco, 0.12)); lg.rectangle("fill", 0, 66, W, 3)
    color(Z.col, 0.3); lg.rectangle("fill", floor(tiempo * 40) % (W + 20) - 10, 67, 6, 1)
    -- piso
    color(Z.piso); lg.rectangle("fill", 0, Fab.PISO, W, y1 - Fab.PISO)
    color(mezcla(Z.piso, C.blanco, 0.15)); lg.rectangle("fill", 0, Fab.PISO, W, 1)
    if V3 and V3.TEX then V3.TEX.piso(z) end    -- (texturas) el piso de placas con relieve (hecho una vez)

    local bloqueada = z > save.zonas
    -- maquinas
    for m = 1, 4 do
        local i = (z - 1) * 4 + m
        local x = Fab.x(m)
        if save.nv[i] > 0 and not bloqueada then
            Dib.maquina(i, x, Fab.PISO, true)
        elseif not bloqueada then
            -- (antes) Dib.maquinaFantasma(x, Fab.PISO, Eco.base(i), save.dinero >= Eco.base(i), z)
            Dib.maquinaFantasma(x, Fab.PISO, Precio.maq(i), save.dinero >= Precio.maq(i), z)
        end
    end
    -- cinta transportadora
    color(C.oscuro); lg.rectangle("fill", 0, Fab.CINTA, W - 12, 6)
    color(C.negro, 0.5)
    local corre = floor(tiempo * 34) % 6
    for x = -6 + corre, W - 12, 6 do lg.rectangle("fill", x, Fab.CINTA + 1, 2, 4) end
    color(C.gris); lg.rectangle("fill", 0, Fab.CINTA, W - 12, 1)
    -- tubo de salida a la derecha
    color(mezcla(Z.col, C.negro, 0.3)); lg.rectangle("fill", W - 14, Fab.CINTA - 12, 14, 20)
    color(Z.col); lg.rectangle("fill", W - 14, Fab.CINTA - 12, 14, 2)
    color(C.negro); lg.rectangle("fill", W - 13, Fab.CINTA - 6, 8, 10)
    -- cosas en la cinta
    for _, c in ipairs(G.cinta) do icono(c.ic, floor(c.x), Fab.CINTA - 6, 1, c.a, c.b) end
    -- robots y barras de progreso
    if not bloqueada then
        for m = 1, 4 do
            local i = (z - 1) * 4 + m
            local x = Fab.x(m)
            local q = G.maq[i]
            if save.nv[i] > 0 then
                -- (antes) if save.robot[i] then Dib.robot(x + 35, Fab.PISO - 13, mezcla(Z.col, C.blanco, 0.3), i, q.on, -1)
                if save.robot[i] then Dib.robot(x + 35, Fab.PISO - 13, mezcla(Z.col, C.blanco, 0.3), i, q.on, -1, true)
                elseif G.ayuda > 0 then Dib.robot(x + 35, Fab.PISO - 13, C.cian, i, q.on, -1) end
                color(C.negro); lg.rectangle("fill", x, 136, 44, 4)
                color(q.on and C.verde or C.oscuro); lg.rectangle("fill", x + 1, 137, floor(42 * min(1, q.p)), 2)
                -- (antes) local nvTxt = "NV" .. save.nv[i]
                local nvTxt = V3.memo(V3.NVS[m], save.nv[i], V3.fNv)   -- (3.0)
                texto(nvTxt, x + 22 - textoAncho(nvTxt) / 2, 141, 1, (Eco.hito(save.nv[i]) > 1) and C.amarillo or C.gris)
            end
        end
        -- marco de la maquina elegida
        local x = Fab.x(save.sel)
        local b = (floor(tiempo * 4) % 2 == 0) and C.amarillo or C.blanco
        color(b); lg.setLineWidth(1)
        lg.rectangle("line", x - 2.5, 66.5, 49, 81)
        texto("V", x + 20, 60 + floor(sin(tiempo * 6) * 1.5), 1, b)
    else
        -- zona cerrada
        color(C.negro, 0.65); lg.rectangle("fill", 0, y0, W, y1 - y0)
        local cx = W / 2
        color(C.gris); lg.rectangle("fill", cx - 7, 62, 14, 12)
        lg.setLineWidth(2); lg.arc("line", "open", cx, 62, 5, math.pi, math.pi * 2); lg.setLineWidth(1)
        color(C.negro); lg.rectangle("fill", cx - 1, 66, 2, 4)
        textoCentro("ZONA CERRADA", 82, 2, Z.col)
        -- (antes) local precio = Eco.zona(z)
        local precio = Precio.zona(z)
        local alc = save.dinero >= precio
        textoCentro("ABRELA POR " .. dinero(precio), 100, 1, alc and C.verde or C.blanco)
        if z > save.zonas + 1 then textoCentro("PRIMERO ABRE LA ZONA ANTERIOR", 112, 1, C.rojo)
        else textoCentro(alc and "APRIETA A PARA ABRIRLA!" or "SIGUE GANANDO DINERO...", 112, 1, alc and C.amarillo or C.gris) end
    end
    --[[ (antes) caja espacial de la version 1
    if G.caja then
        local c = G.caja
        local cx, cy = floor(c.x), floor(c.y + sin(tiempo * 3) * 2)
        color(C.blanco, 0.9); lg.arc("fill", cx, cy - 8, 8, math.pi, math.pi * 2)
        color(C.rosa); lg.rectangle("fill", cx - 8, cy - 9, 16, 2)
        color(C.gris); lg.line(cx - 7, cy - 8, cx - 3, cy - 2); lg.line(cx + 7, cy - 8, cx + 3, cy - 2)
        color(C.amarillo); lg.rectangle("fill", cx - 4, cy - 3, 9, 8)
        color(C.naranja); lg.rectangle("fill", cx, cy - 3, 1, 8); lg.rectangle("fill", cx - 4, cy, 9, 1)
        color(C.blanco, 0.4 + 0.4 * abs(sin(tiempo * 8))); lg.rectangle("line", cx - 5.5, cy - 4.5, 12, 11)
        if (floor(tiempo * 4) % 2 == 0) or c.t > 4 then
            Dib.boton("B", cx - 13, cy + 8); texto(floor(c.t + 1) .. "S", cx - 4, cy + 9, 1, C.blanco)
        end
    end
    ]]
    -- (version 2) eventos: meteoritos que pasan y borde de colores en la hora loca
    if G.evento and G.evento.id == "meteoros" then
        for k = 1, 6 do
            local t = (tiempo * 0.7 + k * 0.37) % 1
            local mx, my = W + 20 - t * (W + 60) + k * 13, 36 + t * 80 + (k % 3) * 6
            color(C.naranja, 0.8); lg.line(mx, my, mx + 10, my - 6)
            color(C.amarillo); lg.rectangle("fill", floor(mx), floor(my), 2, 2)
        end
    elseif G.evento and G.evento.id == "horaloca" then
        color(ARCOIRIS[floor(tiempo * 10) % 6 + 1]); lg.rectangle("line", 0.5, y0 + 0.5, W - 1, y1 - y0 - 1); lg.rectangle("line", 1.5, y0 + 1.5, W - 3, y1 - y0 - 3)
    end
    -- caja espacial (normal, dorada) o nave alien
    if G.caja then
        local c = G.caja
        local cx, cy = floor(c.x), floor(c.y + sin(tiempo * 3) * 2)
        if c.tipo == "alien" then
            -- platillo volador con un alien saludando
            color(C.cian, 0.5); lg.arc("fill", cx, cy - 4, 7, math.pi, math.pi * 2)
            color(C.verde); lg.rectangle("fill", cx - 2, cy - 9, 4, 4)
            color(C.negro); lg.rectangle("fill", cx - 1, cy - 8, 1, 1); lg.rectangle("fill", cx + 1, cy - 8, 1, 1)
            local mano = (floor(tiempo * 6) % 2 == 0) and -1 or 0
            color(C.verde); lg.rectangle("fill", cx + 3, cy - 10 + mano, 1, 3)
            color(C.gris); lg.ellipse("fill", cx, cy - 2, 14, 4)
            color(C.oscuro); lg.rectangle("fill", cx - 12, cy - 1, 24, 1)
            for k = -2, 2 do color(ARCOIRIS[(k + floor(tiempo * 8)) % 6 + 1]); lg.rectangle("fill", cx + k * 5, cy - 2, 2, 1) end
            color(C.amarillo, 0.15 + 0.1 * sin(tiempo * 9)); lg.polygon("fill", cx - 5, cy + 2, cx + 5, cy + 2, cx + 10, cy + 20, cx - 10, cy + 20)
        else
            local dorada = c.tipo == "dorada"
            color(C.blanco, 0.9); lg.arc("fill", cx, cy - 8, 8, math.pi, math.pi * 2)
            color(dorada and C.amarillo or C.rosa); lg.rectangle("fill", cx - 8, cy - 9, 16, 2)
            color(C.gris); lg.line(cx - 7, cy - 8, cx - 3, cy - 2); lg.line(cx + 7, cy - 8, cx + 3, cy - 2)
            --[[ (antes) la cajita amarilla
            color(dorada and {1, 0.95, 0.5} or C.amarillo); lg.rectangle("fill", cx - 4, cy - 3, 9, 8)
            color(dorada and C.blanco or C.naranja); lg.rectangle("fill", cx, cy - 3, 1, 8); lg.rectangle("fill", cx - 4, cy, 9, 1)
            color(C.blanco, 0.4 + 0.4 * abs(sin(tiempo * 8))); lg.rectangle("line", cx - 5.5, cy - 4.5, 12, 11)
            if dorada then
                for k = 0, 3 do
                    local a = tiempo * 3 + k * math.pi / 2
                    color(C.amarillo, 0.8); lg.rectangle("fill", floor(cx + cos(a) * 11), floor(cy + 1 + sin(a) * 8), 1, 1)
                end
            end
            ]]
            V3.V4.dibCaja(c, cx, cy)   -- (4.0) el COFRE de madera, hierro, oro o doomsita
        end
        if (floor(tiempo * 4) % 2 == 0) or c.t > 4 then
            -- (antes) Dib.boton("B", cx - 13, cy + 8); texto(floor(c.t + 1) .. "S", cx - 4, cy + 9, 1, C.blanco)
            Dib.boton("B", cx - 9, cy + 13); texto(floor(c.t + 1) .. "S", cx, cy + 14, 1, C.blanco)   -- (4.0)
        end
    end
end

function Dib.hud()
    color(C.panel); lg.rectangle("fill", 0, 0, W, 33)
    color(C.oscuro); lg.rectangle("fill", 0, 17, W, 1)
    -- dinero
    -- (antes) local d = dinero(save.dinero)
    local d = V3.memo("din", save.dinero, dinero)   -- (3.0) el texto solo se arma cuando cambia el numero
    textoSombra(d, 4, 4, 2, C.amarillo)
    -- por segundo
    local ps = Calc.porSegundo()
    -- (antes) local t = "+" .. dinero(ps) .. "/S"
    local t = V3.memo("ps", ps, V3.fPs)
    texto(t, W - 4 - textoAncho(t), 3, 1, C.verde)
    --[[ (antes)
    if save.estrellas > 0 then
        local e = save.estrellas .. " ESTRELLAS"
        texto(e, W - 4 - textoAncho(e), 10, 1, C.amarillo)
    elseif G.turbo or G.ayuda > 0 then
        -- nada: abajo sale el turbo
    else
        local r = "ROBOTS " .. Calc.robots() .. "/" .. NMAQ
        texto(r, W - 4 - textoAncho(r), 10, 1, C.cian)
    end
    ]]
    -- (version 2) la segunda linea va cambiando: robots, estrellas y tornillos dorados
    -- (antes) local lineas = {{"ROBOTS " .. Calc.robots() .. "/" .. NMAQ, C.cian}}
    -- (antes) if save.estrellas > 0 then lineas[#lineas + 1] = {save.estrellas .. " ESTRELLAS", C.amarillo} end
    -- (antes) if save.tornillos > 0 then lineas[#lineas + 1] = {save.tornillos .. " TORNILLOS DORADOS", C.naranja} end
    -- (antes) local l = lineas[floor(tiempo / 3) % #lineas + 1]
    -- (antes) texto(l[1], W - 4 - textoAncho(l[1]), 10, 1, l[2])
    -- (3.0) lo mismo, pero sin armar tablas ni textos nuevos en cada cuadro
    local nL = 1 + ((save.estrellas > 0) and 1 or 0) + ((save.tornillos > 0) and 1 or 0)
    local kL = floor(tiempo / 3) % nL + 1
    local lt, lc
    if kL == 2 and save.estrellas > 0 then lt, lc = V3.memo("est", save.estrellas, V3.fEst), C.amarillo
    elseif kL >= 2 then lt, lc = V3.memo("tor", save.tornillos, V3.fTor), C.naranja
    else lt, lc = V3.memo("rob", Calc.robots(), V3.fRob), C.cian end
    texto(lt, W - 4 - textoAncho(lt), 10, 1, lc)
    -- barra de la zona
    local z = save.zona
    local Z = ZONAS[z]
    color(Z.col, 0.18); lg.rectangle("fill", 0, 18, W, 15)
    -- (antes) local nombre = "ZONA " .. z .. ": " .. Z.nombre
    local nombre = V3.memo("zona", z, V3.fZona)
    textoCentro(nombre, 23, 1, Z.col)
    if z > 1 then Dib.boton("L1", 3, 22); texto("^", 18, 23, 1, C.gris) end
    if z < #ZONAS and z <= save.zonas then local w = textoAncho("R1") + 4; Dib.boton("R1", W - 3 - w, 22); texto("V", W - 9 - w, 23, 1, C.gris) end
    -- puntitos de las zonas
    for k = 1, #ZONAS do
        color(k <= save.zonas and ZONAS[k].col or C.oscuro, (k == z) and 1 or 0.6)
        -- (antes) lg.rectangle("fill", W / 2 - 18 + (k - 1) * 6, 30, (k == z) and 4 or 3, 2)
        lg.rectangle("fill", W / 2 - #ZONAS * 3 + (k - 1) * 6, 30, (k == z) and 4 or 3, 2)
    end
end

function Dib.info()
    local y = 150
    color(C.panel); lg.rectangle("fill", 0, y, W, H - y)
    color(C.oscuro); lg.rectangle("fill", 0, y, W, 1)
    local z = save.zona
    if z > save.zonas then
        textoCentro("CAMBIA DE ZONA CON L1/R1 O ARRIBA/ABAJO", y + 8, 1, C.gris)
        -- (antes) Dib.botones({{"A", "ABRIR ZONA " .. dinero(Eco.zona(z))}}, y + 22)
        Dib.botones({{"A", "ABRIR ZONA " .. dinero(Precio.zona(z))}}, y + 22)
        Dib.pie()
        return
    end
    local i = (z - 1) * 4 + save.sel
    local maqI = infoMaq(i)
    local nv = save.nv[i]
    local Z = ZONAS[z]
    -- nombre
    color(C.negro); lg.rectangle("fill", 4, y + 4, 17, 17)
    icono(maqI.ic, 6, y + 6, 2, maqI.a, maqI.b, nv > 0 and 1 or 0.4)
    texto(maqI.n, 25, y + 5, 1, Z.col)
    if nv > 0 then
        local t, pago = Calc.ciclo(i)
        -- (antes) local nt = "NIVEL " .. nv
        local nt = V3.memo("nivel", nv, V3.fNivel)   -- (3.0)
        texto(nt, W - 4 - textoAncho(nt), y + 5, 1, C.blanco)
        -- (antes) texto("HACE " .. maqI.cosa .. ": " .. dinero(pago) .. " CADA " .. string.format("%.1f", t) .. " S", 25, y + 13, 1, C.blanco, 0.85)
        texto(V3.hace(i, pago, t), 25, y + 13, 1, C.blanco, 0.85)   -- (3.0) se arma solo cuando cambia
        local hs = Eco.siguienteHito(nv)
        -- (antes) if hs then texto("EN NIVEL " .. hs .. " GANA x2 (" .. (hs - nv) .. " MAS)", 25, y + 20, 1, C.amarillo, 0.8)
        if hs then texto(V3.memo("hito", nv, V3.fHito), 25, y + 20, 1, C.amarillo, 0.8)
        else texto("NIVEL MAXIMO! ES UNA MAQUINA LEGENDARIA", 25, y + 20, 1, C.amarillo) end
    else
        texto("FABRICA " .. maqI.cosa, 25, y + 13, 1, C.blanco, 0.85)
        texto("TODAVIA NO ES TUYA", 25, y + 20, 1, C.gris)
    end
    -- tres botones grandes
    local by = y + 30
    --[[ (antes) se hacia una funcion nueva en cada cuadro
    local function caja(x, letra, titulo, sub, puede, col)
        Dib.panel(x, by, 74, 30, puede and col or C.oscuro, C.panel2)
        Dib.boton(letra, x + 3, by + 3)
        texto(titulo, x + 13, by + 4, 1, puede and C.blanco or C.gris)
        if sub then texto(sub, x + 37 - textoAncho(sub) / 2, by + 17, 1, puede and col or C.gris) end
    end
    ]]
    V3.by = by; local caja = V3.cajaInfo   -- (3.0) la misma funcion de siempre
    if nv == 0 then
        -- (antes) local pr = Eco.base(i)
        local pr = Precio.maq(i)
        caja(4, "A", "COMPRAR", V3.memo("prA", pr, dinero), save.dinero >= pr, C.verde)   -- (3.0)
        caja(83, "X", "MEJORAR", "-", false, C.azul)
        caja(162, "Y", "ROBOT", "-", false, C.amarillo)
    else
        local q = G.maq[i]
        local auto = save.robot[i]
        -- (antes) caja(4, "A", auto and "EMPUJAR" or "FABRICAR", auto and "+" .. (20 + 10 * save.mej.toque) .. "%" or (q.on and "TRABAJANDO" or "APRIETA!"), true, C.verde)
        caja(4, "A", auto and "EMPUJAR" or "FABRICAR", auto and V3.memo("toque", save.mej.toque, V3.fToque) or (q.on and "TRABAJANDO" or "APRIETA!"), true, C.verde)
        if nv < NIVEL_MAX then
            -- (antes) local pr = Eco.mejora(i, nv)
            local pr = Precio.mejora(i, nv)
            caja(83, "X", "MEJORAR", V3.memo("prX", pr, dinero), save.dinero >= pr, C.azul)   -- (3.0)
        else caja(83, "X", "MEJORAR", "MAXIMO", false, C.azul) end
        if auto then caja(162, "Y", "ROBOT", "TRABAJANDO", true, C.cian)
        -- (antes) else local pr = Eco.robot(i); caja(162, "Y", "ROBOT", dinero(pr), save.dinero >= pr, C.amarillo) end
        else local pr = Precio.robot(i); caja(162, "Y", "ROBOT", V3.memo("prY", pr, dinero), save.dinero >= pr, C.amarillo) end   -- (3.0)
    end
    Dib.pie()
end

function Dib.pie()
    local y = H - 12
    color(C.negro, 0.4); lg.rectangle("fill", 0, y - 2, W, 14)
    if G.turbo then
        textoCentro("TURBO x" .. G.turbo.x .. "  " .. floor(G.turbo.t + 1) .. " S", y + 1, 1, (floor(tiempo * 4) % 2 == 0) and C.naranja or C.amarillo)
    elseif G.ayuda > 0 then
        textoCentro("AYUDANTES TRABAJANDO  " .. floor(G.ayuda + 1) .. " S", y + 1, 1, C.cian)
    -- (antes) elseif G.caja then
    -- (antes)     textoCentro("UNA CAJA ESPACIAL! APRIETA B", y + 1, 1, (floor(tiempo * 4) % 2 == 0) and C.rosa or C.amarillo)
    -- (antes) else
    -- (antes)     Dib.botones({{"START", "MENU"}, {"B", "CAJAS"}, {"< >", "MAQUINA"}}, y)
    elseif G.caja then
        local t = (G.caja.tipo == "alien") and "UNA NAVE ALIEN! APRIETA B PARA SALUDAR"
            or ((G.caja.tipo == "dorada") and "UNA CAJA DORADA! APRIETA B" or "UNA CAJA ESPACIAL! APRIETA B")
        textoCentro(t, y + 1, 1, (floor(tiempo * 4) % 2 == 0) and C.rosa or C.amarillo)
    elseif G.evento then
        textoCentro(G.evento.n .. "  " .. floor(G.evento.t + 1) .. " S", y + 1, 1, G.evento.col)
    elseif floor(tiempo / 4) % 2 == 1 and save.enc[1] then
        -- (version 2) el primer encargo, para que no se te olvide
        local e = save.enc[1]
        local t = "ENCARGO: " .. Enc.texto(e)
        local pr = (e.tipo == "ganar") and "" or ("  " .. floor(e.prog) .. "/" .. num(e.meta))
        if textoAncho(t .. pr) > W - 6 then t = Enc.texto(e) end
        textoCentro(t .. pr, y + 1, 1, C.amarillo)
    else
        -- (antes) Dib.botones({{"START", "MENU"}, {"B", "CAJAS"}, {"< >", "MAQUINA"}}, y)
        Dib.botones(V3.PIE, y)   -- (3.0) la lista se hace una sola vez
    end
end

function Dib.efectos()
    for _, p in ipairs(G.parts) do color(p.col, min(1, p.t * 2)); lg.rectangle("fill", floor(p.x), floor(p.y), 1, 1) end
    for _, f in ipairs(G.flot) do texto(f.txt, f.x, f.y, 1, f.col, min(1, f.t * 2)) end
end

function Dib.aviso()
    if G.aviso then
        local a = G.aviso
        -- (antes) local l = envolver(a.txt, W - 24)
        local l = a.lineas or envolver(a.txt, W - 24)   -- (3.0) se acomoda en lineas una sola vez
        a.lineas = l
        local h = #l * 7 + 6
        local y = (G.estado == "menu") and (H - 32 - h) or 36   -- en el menu, abajo (no tapa las pestanas)
        color(C.negro, 0.85); lg.rectangle("fill", 6, y, W - 12, h)
        color(a.col); lg.rectangle("line", 6.5, y + 0.5, W - 13, h - 1)
        for k, s in ipairs(l) do textoCentro(s, y + 4 + (k - 1) * 7, 1, a.col) end
    end
    -- logro nuevo
    if G.logroVer then
        local L = LOGROS[G.logroVer.i]
        local t = G.logroVer.t
        local y = floor(H - 70 + max(0, (t - 2.7)) * 60)
        if G.estado == "menu" then y = 4 end   -- en el menu, arriba
        Dib.panel(20, y, W - 40, 24, C.amarillo, C.panel2)
        textoCentro("LOGRO! " .. L.n, y + 5, 1, ARCOIRIS[floor(tiempo * 8) % 6 + 1])
        textoCentro(L.d .. "  (+5% DINERO)", y + 14, 1, C.blanco)
    end
end

function Dib.popup()
    local p = G.popup
    color(C.negro, 0.7); lg.rectangle("fill", 0, 0, W, H)
    Dib.panel(16, 60, W - 32, 110, p.col or C.amarillo, C.panel)
    textoCentro(p.titulo, 70, 1, p.col or C.amarillo)
    for k, l in ipairs(p.lineas) do textoCentro(l, 86 + (k - 1) * 9, 1, C.blanco) end
    if p.grande then textoArcoiris(p.grande, 112, 3, true) end
    Dib.botones({{"A", "GENIAL!"}}, 156)
end

-- ------------------------------------------------------------------ titulo
--[[ (antes) el titulo sencillo: logo, cinta y "APRIETA A"
function Dib.titulo()
    Dib.estrellas(tiempo * 4)
    -- planeta y estacion
    color({0.35, 0.2, 0.6}); lg.circle("fill", 206, 112, 24)
    color({0.5, 0.3, 0.8}); lg.circle("fill", 201, 107, 17)
    color(C.blanco, 0.2); lg.circle("fill", 195, 101, 5)
    color({0.75, 0.6, 1}, 0.5); lg.ellipse("line", 206, 112, 36, 7)
    color(C.cian); lg.circle("fill", 34, 108, 8)
    color(C.azul); lg.circle("fill", 37, 111, 5)
    -- titulo
    textoArcoiris("ROBOFABRICA", 30, 3, true)
    textoCentro("ESTELAR", 54, 2, C.amarillo)
    textoCentro("TYCOON DE ROBOTS ESPACIALES", 70, 1, C.cian)
    -- cinta con robots y cosas
    local y = 150
    color(C.oscuro); lg.rectangle("fill", 0, y, W, 6)
    color(C.negro, 0.5)
    for x = -6 + floor(tiempo * 30) % 6, W, 6 do lg.rectangle("fill", x, y + 1, 2, 4) end
    -- (antes) local ics = {"tuerca", "chip", "hongo", "cristal", "cohete", "sol", "engrane", "gema"}
    local ics = V3.ICS   -- (3.0) la lista se hace una sola vez
    for k = 1, 8 do
        local x = (k * 34 + tiempo * 30) % (W + 20) - 10
        local zz = (k - 1) % 6 + 1
        icono(ics[k], floor(x), y - 7, 1, ZONAS[zz].maq[(k - 1) % 4 + 1].a, ZONAS[zz].maq[(k - 1) % 4 + 1].b)
    end
    for k = 0, 3 do Dib.robot(30 + k * 55, y - 13, ZONAS[k + 1].col, k * 1.7, true, (k % 2 == 0) and 1 or -1) end
    -- maquinita grande en medio
    if save then
        icono("engrane", 104, 90, 4, C.naranja)
        color(C.blanco, 0.15 + 0.1 * sin(tiempo * 3)); lg.circle("fill", 118, 104, 20)
    end
    if floor(tiempo * 2) % 2 == 0 then
        textoCentro(G.tienePartida and "APRIETA A PARA CONTINUAR" or "APRIETA A PARA EMPEZAR", 172, 1, C.blanco)
    end
    if G.tienePartida then
        textoCentro("DINERO " .. dinero(save.dinero) .. "   ZONAS " .. save.zonas .. "/" .. #ZONAS, 184, 1, C.gris)
    end
    Dib.botones({{"A", "JUGAR"}, {"START", "MENU"}}, 198)
    textoCentro("IDEA DE MAXIMO - MAXIMOTO GAMES", 222, 1, C.gris, 0.8)
    -- (antes) textoCentro("VERSION " .. NV.VER, 230, 1, C.oscuro)
    textoCentro("VERSION " .. NV.TXT, 230, 1, C.oscuro)
    -- (3.0) cuantos DOOMSDAY sobreviviste
    if save and save.doomsday > 0 then textoCentro(V3.memo("tdoom", save.doomsday, V3.fTDoom), 210, 1, C.rojo) end
end
]]

-- (menu) TITULO NUEVO, como el de Excavabot: estrellas, un cohete que despega, planetas,
-- la maquina grande con chispas que giran, logo que baila con sombra, subtitulo en una franja,
-- la opcion en su panel con flechas, la cinta con robots, barra de dinero y zonas y la version
-- arriba. Lo nuevo vive en la tabla MENU3 (asi no se pasa el limite de locales de Lua).
-- Las opciones no cambian: A o START entran a tu estacion, como antes.
MENU3 = MENU3 or {}
MENU3.ESTELAR = {"E", "S", "T", "E", "L", "A", "R"}
MENU3.SUB = "TYCOON DE ROBOTS ESPACIALES"
MENU3.BOT = {{"A", "JUGAR"}, {"START", "MENU"}}
MENU3.VER = "VERSION " .. NV.TXT
MENU3.fDin = function(v) return "DINERO " .. dinero(v) end
MENU3.fZon = function(v) return "ZONAS " .. v .. "/" .. #ZONAS end
MENU3.COL_CHISPA = {C.amarillo, C.naranja, C.cian, C.blanco}
MENU3.COHETE_A, MENU3.COHETE_B = {0.95, 0.95, 1}, {1, 0.3, 0.3}   -- los colores de la TORRE DE COHETES
-- un panel de opcion con flechas > < que se mueven (el elegido brilla)
function MENU3.opcion(x, y, w, h, txt, elegido)
    local b = floor(tiempo * 4) % 2
    local ty = y + floor((h - 5) / 2)
    if elegido then
        color(C.amarillo, 0.18 + 0.1 * sin(tiempo * 6)); lg.rectangle("fill", x - 2, y - 2, w + 4, h + 4)
        color(C.panel2, 0.97); lg.rectangle("fill", x, y, w, h)
        color(C.amarillo); lg.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1)
        texto(">", x + 4 + b, ty, 1, C.amarillo); texto("<", x + w - 7 - b, ty, 1, C.amarillo)
    else
        color(C.panel, 0.92); lg.rectangle("fill", x, y, w, h)
        color(C.oscuro); lg.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1)
    end
    texto(txt, floor(x + (w - textoAncho(txt)) / 2), ty, 1, elegido and C.amarillo or C.blanco)
end
function Dib.titulo()
    Dib.estrellas(tiempo * 4)
    -- (menu) un cohete que despega de vez en cuando (formula fija: no se guarda nada)
    local ct = tiempo % 7
    local cx = 18 + (floor(tiempo / 7) * 67) % 200
    local cy = 250 - ct * 45
    for k = 1, 5 do
        color((k % 2 == 0) and C.amarillo or C.naranja, 0.8 - k * 0.14)
        lg.rectangle("fill", cx + 5 + (k % 3) - 1, cy + 13 + k * 3 + floor(sin(tiempo * 30 + k) * 1), 2, 2)
    end
    icono("cohete", cx, cy, 2, MENU3.COHETE_A, MENU3.COHETE_B)
    -- planeta y estacion
    color({0.35, 0.2, 0.6}); lg.circle("fill", 206, 92, 24)
    color({0.5, 0.3, 0.8}); lg.circle("fill", 201, 87, 17)
    color(C.blanco, 0.2); lg.circle("fill", 195, 81, 5)
    color({0.75, 0.6, 1}, 0.5); lg.ellipse("line", 206, 92, 36, 7)
    color(C.cian); lg.circle("fill", 34, 88, 8)
    color(C.azul); lg.circle("fill", 37, 91, 5)
    color(C.blanco, 0.5); lg.circle("fill", 34 + cos(tiempo) * 13, 88 + sin(tiempo) * 4, 1.5)   -- (menu) su lunita
    -- (menu) logo que baila, ESTELAR con sombra y la franja con el subtitulo
    textoArcoiris("ROBOFABRICA", 12, 3, true)
    local x = floor((W - textoAncho("ESTELAR", 2)) / 2)
    for i = 1, #MENU3.ESTELAR do
        local ch = MENU3.ESTELAR[i]
        local dy = floor(sin(tiempo * 3 + i * 0.6 + 2) * 1.5)
        texto(ch, x + 2, 33 + dy + 2, 2, C.negro, 0.6)
        texto(ch, x, 33 + dy, 2, C.amarillo)
        x = x + (#glifo(ch)[1] + 1) * 2
    end
    local sw = textoAncho(MENU3.SUB)
    color(C.negro, 0.6); lg.rectangle("fill", floor((W - sw) / 2) - 5, 49, sw + 10, 9)
    textoCentro(MENU3.SUB, 51, 1, C.cian)
    -- (menu) la maquina grande con chispas que giran
    if save then
        color(C.blanco, 0.12 + 0.08 * sin(tiempo * 3)); lg.circle("fill", 118, 82, 21)
        icono("engrane", 104, 68, 4, C.naranja)
        for k = 1, 8 do
            local an = tiempo * 1.6 + k * 0.785
            local cc = MENU3.COL_CHISPA[k % 4 + 1]
            color(cc, 0.5 + 0.4 * sin(tiempo * 5 + k))
            lg.rectangle("fill", floor(118 + cos(an) * 25), floor(82 + sin(an) * 25), 1, 1)
        end
    end
    -- (menu) la opcion en su panel (A o START entran, como antes)
    -- (antes) MENU3.opcion(60, 113, 120, 15, G.tienePartida and "CONTINUAR" or "EMPEZAR", true)
    -- (antes) MENU3.opcion(60, 105, 120, 12, G.tienePartida and "CONTINUAR" or "EMPEZAR", MENU3.selT ~= 2)   -- (logros) 2 opciones, un poco mas juntas
    -- (antes) MENU3.opcion(60, 120, 120, 12, V3.LG and V3.LG.textoMenu() or "LOGROS", MENU3.selT == 2)       -- (logros) "LOGROS  120 PM"
    MENU3.opcion(60, 103, 120, 9, G.tienePartida and "CONTINUAR" or "EMPEZAR", (MENU3.selT or 1) == 1)   -- (4.0) 3 opciones
    MENU3.opcion(60, 114, 120, 9, V3.LG and V3.LG.textoMenu() or "LOGROS", MENU3.selT == 2)
    MENU3.opcion(60, 125, 120, 9, V3.V4.FJ.textoMenu(), MENU3.selT == 3)   -- "FORJA !" si se puede fabricar algo
    -- cinta con robots y cosas
    local y = 150
    color(C.oscuro); lg.rectangle("fill", 0, y, W, 6)
    color(C.negro, 0.5)
    for x2 = -6 + floor(tiempo * 30) % 6, W, 6 do lg.rectangle("fill", x2, y + 1, 2, 4) end
    local ics = V3.ICS
    for k = 1, 8 do
        local x2 = (k * 34 + tiempo * 30) % (W + 20) - 10
        local zz = (k - 1) % 6 + 1
        icono(ics[k], floor(x2), y - 7, 1, ZONAS[zz].maq[(k - 1) % 4 + 1].a, ZONAS[zz].maq[(k - 1) % 4 + 1].b)
    end
    for k = 0, 3 do Dib.robot(30 + k * 55, y - 13, ZONAS[k + 1].col, k * 1.7, true, (k % 2 == 0) and 1 or -1) end
    -- (menu) barra de dinero y zonas (los textos se arman solo cuando cambian)
    color(C.negro, 0.7); lg.rectangle("fill", 0, 162, W, 11)
    if G.tienePartida then
        local td, tz = V3.memo("mDin", save.dinero, MENU3.fDin), V3.memo("mZon", save.zonas, MENU3.fZon)
        local wd, wz = textoAncho(td), textoAncho(tz)
        local x0 = floor((W - (wd + 14 + wz)) / 2)
        texto(td, x0, 165, 1, C.amarillo)
        texto(tz, x0 + wd + 14, 165, 1, C.cian)
    else
        textoCentro("ARMA TU ESTACION ESPACIAL", 165, 1, C.gris)
    end
    -- cuantos DOOMSDAY sobreviviste
    if save and save.doomsday > 0 then textoCentro(V3.memo("tdoom", save.doomsday, V3.fTDoom), 179, 1, C.rojo) end
    Dib.botones(MENU3.BOT, 194)
    textoCentro("IDEA DE MAXIMO - MAXIMOTO GAMES", 222, 1, C.gris, 0.8)
    -- la version, chiquita arriba a la derecha (el mismo texto de siempre)
    texto(MENU3.VER, W - 2 - textoAncho(MENU3.VER), 2, 1, C.gris, 0.8)
end

-- ------------------------------------------------------------------ menu de la estacion (START)
--[[ (antes) menu de la version 1 (4 pestanas)
local Menu = {TABS = {"MEJORAS", "LOGROS", "SUPERNOVA", "AJUSTES"}}
function Menu.ajustes()
    return {
        {n = "SONIDO: " .. (save.sonido and "SI" or "NO"), f = function() save.sonido = not save.sonido end},
        {n = "MUSICA: " .. (save.musica and "SI" or "NO"), f = function() save.musica = not save.musica; ponerMusica() end},
        {n = "QUE HAY DE NUEVO?", f = function() NV.abrir() end},
        {n = "GUARDAR AHORA", f = function() guardar(); avisar("PARTIDA GUARDADA!", C.verde, 1.5) end},
        {n = "IR A LA PANTALLA DE TITULO", f = function() guardar(); G.estado = "titulo" end},
    }
end
function Menu.filas()
    local t = G.menu.tab
    if t == 1 then return #MEJORAS elseif t == 2 then return #LOGROS elseif t == 3 then return 1 else return #Menu.ajustes() end
end
function Menu.accion(a)
    local M = G.menu
    if G.confirma then
        if a == "a" then G.confirma = nil; supernova()
        elseif a == "b" or a == "atras" then G.confirma = nil; sonar(SFX.menu) end
        return
    end
    if a == "l1" or a == "izq" then M.tab = (M.tab - 2) % #Menu.TABS + 1; M.sel = 1; M.s = 0; sonar(SFX.menu)
    elseif a == "r1" or a == "der" then M.tab = M.tab % #Menu.TABS + 1; M.sel = 1; M.s = 0; sonar(SFX.menu)
    elseif a == "arriba" then M.sel = max(1, M.sel - 1); sonar(SFX.menu)
    elseif a == "abajo" then M.sel = min(Menu.filas(), M.sel + 1); sonar(SFX.menu)
    elseif a == "b" or a == "start" or a == "atras" then G.estado = "juego"; sonar(SFX.menu)
    elseif a == "a" then
        if M.tab == 1 then
            local m = MEJORAS[M.sel]
            local nv = save.mej[m.id]
            if nv >= m.max then sonar(SFX.error); avisar("YA ESTA AL MAXIMO!", C.amarillo, 1.5)
            elseif pagar(Calc.mejoraPrecio(m)) then
                save.mej[m.id] = nv + 1
                sonar(SFX.compra); G.flash = 0.2
                avisar(m.n .. " NIVEL " .. (nv + 1) .. "!", C.verde, 2)
                guardar()
            else sonar(SFX.error); avisar("TE FALTAN " .. dinero(Calc.mejoraPrecio(m) - save.dinero), C.rojo, 1.5) end
        elseif M.tab == 3 then
            if Calc.estrellasNuevas() >= 1 then G.confirma = true; sonar(SFX.menu)
            else sonar(SFX.error); avisar("NECESITAS GANAR $100MM EN ESTA VUELTA", C.rojo, 2) end
        elseif M.tab == 4 then
            local op = Menu.ajustes()[M.sel]
            if op then sonar(SFX.menu); op.f() end
        end
    end
    -- que la fila elegida se vea
    local vis = (M.tab == 2) and 9 or 6
    if M.sel > M.s + vis then M.s = M.sel - vis end
    if M.sel <= M.s then M.s = M.sel - 1 end
end

function Dib.menu()
    color(C.negro, 0.75); lg.rectangle("fill", 0, 0, W, H)
    Dib.panel(4, 4, W - 8, H - 8, C.amarillo, C.panel)
    textoCentro("MENU DE LA ESTACION", 9, 1, C.amarillo)
    -- pestanas
    local x = 8
    for k, t in ipairs(Menu.TABS) do
        local w = textoAncho(t) + 8
        local on = k == G.menu.tab
        color(on and C.amarillo or C.panel2); lg.rectangle("fill", x, 18, w, 10)
        texto(t, x + 4, 20, 1, on and C.negro or C.gris)
        x = x + w + 3
    end
    texto("L1", 8, 31, 1, C.oscuro); texto("R1", W - 16, 31, 1, C.oscuro)
    local y0 = 38
    local M = G.menu
    if M.tab == 1 then
        textoCentro("TU DINERO: " .. dinero(save.dinero), y0, 1, C.amarillo)
        for k = 1, 6 do
            local m = MEJORAS[M.s + k]
            if m then
                local y = y0 + 10 + (k - 1) * 28
                local sel = (M.s + k) == M.sel
                local nv = save.mej[m.id]
                color(sel and C.panel2 or C.panel); lg.rectangle("fill", 10, y, W - 20, 26)
                if sel then color(C.amarillo); lg.rectangle("line", 10.5, y + 0.5, W - 21, 25) end
                texto(m.n, 14, y + 3, 1, sel and C.amarillo or C.blanco)
                -- cuadritos de nivel
                for q = 1, m.max do
                    color(q <= nv and C.verde or C.oscuro); lg.rectangle("fill", 100 + (q - 1) * 5, y + 3, 4, 5)
                end
                local l = envolver(m.txt(nv), W - 32)
                for q = 1, min(2, #l) do texto(l[q], 14, y + 10 + (q - 1) * 6, 1, C.blanco, 0.7) end
                local pr = (nv >= m.max) and "MAXIMO" or dinero(Calc.mejoraPrecio(m))
                texto(pr, W - 14 - textoAncho(pr), y + 3, 1, (nv >= m.max) and C.amarillo or (save.dinero >= Calc.mejoraPrecio(m) and C.verde or C.gris))
            end
        end
        Dib.botones({{"A", "COMPRAR"}, {"B", "VOLVER"}}, H - 16)
    elseif M.tab == 2 then
        local n = 0
        for i = 1, #LOGROS do if save.logro[i] then n = n + 1 end end
        textoCentro(n .. " DE " .. #LOGROS .. " LOGROS  (+" .. n * 5 .. "% DINERO)", y0, 1, C.amarillo)
        for k = 1, 9 do
            local i = M.s + k
            local L = LOGROS[i]
            if L then
                local y = y0 + 10 + (k - 1) * 19
                local sel = i == M.sel
                local ok = save.logro[i]
                color(sel and C.panel2 or C.panel); lg.rectangle("fill", 10, y, W - 20, 17)
                if sel then color(C.amarillo); lg.rectangle("line", 10.5, y + 0.5, W - 21, 16) end
                -- medalla
                color(ok and C.amarillo or C.oscuro); lg.circle("fill", 19, y + 8, 5)
                color(ok and C.naranja or C.panel); lg.circle("fill", 19, y + 8, 3)
                texto(L.n, 28, y + 3, 1, ok and C.amarillo or C.gris)
                texto(L.d, 28, y + 10, 1, C.blanco, ok and 0.8 or 0.45)
                if ok then texto("LISTO!", W - 14 - textoAncho("LISTO!"), y + 3, 1, C.verde) end
            end
        end
        Dib.botones({{"^ V", "VER MAS"}, {"B", "VOLVER"}}, H - 16)
    elseif M.tab == 3 then
        -- supernova
        local cx, cy = W / 2, 80
        for r = 30, 6, -6 do color(ARCOIRIS[(r / 6 + floor(tiempo * 6)) % 6 + 1], 0.25); lg.circle("fill", cx, cy, r + sin(tiempo * 3) * 2) end
        color(C.blanco); lg.circle("fill", cx, cy, 5)
        textoCentro("SUPERNOVA", 118, 2, C.amarillo)
        local nuevas = Calc.estrellasNuevas()
        local l = {"TU ESTACION EXPLOTA Y EMPIEZAS DE NUEVO,", "PERO GANAS ESTRELLAS: CADA UNA DA", "+10% DE DINERO PARA SIEMPRE.",
            "TE QUEDAS CON TUS LOGROS Y ESTRELLAS."}
        for k, s in ipairs(l) do textoCentro(s, 136 + (k - 1) * 8, 1, C.blanco, 0.85) end
        textoCentro("TIENES " .. save.estrellas .. " ESTRELLAS (+" .. save.estrellas * 10 .. "%)", 174, 1, C.amarillo)
        if nuevas >= 1 then
            textoCentro("SI LA HACES AHORA GANAS " .. nuevas .. " ESTRELLAS!", 186, 1, C.verde)
            Dib.botones({{"A", "HACER SUPERNOVA"}, {"B", "VOLVER"}}, H - 16)
        else
            local falta = 1e11 - save.totalRun
            textoCentro("GANA $100MM EN ESTA VUELTA", 186, 1, C.gris)
            textoCentro("(TE FALTAN " .. dinero(max(0, falta)) .. ")", 195, 1, C.gris)
            Dib.botones({{"B", "VOLVER"}}, H - 16)
        end
    else
        local ops = Menu.ajustes()
        for k, op in ipairs(ops) do
            local y = y0 + 4 + (k - 1) * 18
            local sel = k == M.sel
            color(sel and C.panel2 or C.panel); lg.rectangle("fill", 30, y, W - 60, 15)
            if sel then color(C.amarillo); lg.rectangle("line", 30.5, y + 0.5, W - 61, 14) end
            textoCentro(op.n, y + 5, 1, sel and C.amarillo or C.blanco)
        end
        local mins = floor(save.jugado / 60)
        textoCentro("HAS JUGADO " .. floor(mins / 60) .. " H " .. (mins % 60) .. " MIN", 150, 1, C.gris)
        textoCentro("GANASTE " .. dinero(save.total) .. " EN TOTAL", 160, 1, C.gris)
        textoCentro("CAJAS ATRAPADAS: " .. save.cajas .. "   SUPERNOVAS: " .. save.novas, 170, 1, C.gris)
        textoCentro("SELECT (F1 EN LA PC): MENU RAPIDO", 188, 1, C.oscuro)
        Dib.botones({{"A", "ELEGIR"}, {"B", "VOLVER"}}, H - 16)
    end
    if G.confirma then
        color(C.negro, 0.7); lg.rectangle("fill", 0, 0, W, H)
        Dib.panel(20, 80, W - 40, 70, C.rosa, C.panel)
        textoCentro("SEGURO? TU ESTACION VA A EXPLOTAR!", 90, 1, C.rosa)
        textoCentro("EMPIEZAS DE NUEVO CON " .. (save.estrellas + Calc.estrellasNuevas()) .. " ESTRELLAS", 104, 1, C.blanco)
        textoCentro("(" .. "+" .. (save.estrellas + Calc.estrellasNuevas()) * 10 .. "% DE DINERO PARA SIEMPRE)", 114, 1, C.amarillo)
        Dib.botones({{"A", "SI, SUPERNOVA!"}, {"B", "NO"}}, 134)
    end
end
]]
-- (version 2) MENU DE LA ESTACION con 6 pestanas: MEJORAS, INVENTOS, ENCARGOS, LOGROS, NOVA (supernova) y AJUSTES
local Menu = {TABS = {"MEJORAS", "INVENTOS", "ENCARGOS", "LOGROS", "NOVA", "AJUSTES"}, MEJ = 1, INV = 2, ENC = 3, LOG = 4, NOVA = 5, AJU = 6}
-- el siguiente sombrero o color que ya ganaste con logros
function Menu.siguiente(lista, actual)
    local n = Calc.logros()
    for k = 1, #lista do
        local j = (actual + k - 1) % #lista + 1
        if lista[j].logros <= n then return j end
    end
    return actual
end
function Menu.faltaPara(lista)
    local n = Calc.logros()
    for _, o in ipairs(lista) do if o.logros > n then return o end end
end
-- cambiar sombrero o color: si el que sigue todavia no se gana, te dice cuantos logros faltan
function Menu.cambiarModa(lista, actual, que)
    local sig = lista[actual % #lista + 1]
    if sig.logros > Calc.logros() then avisar("GANA " .. sig.logros .. " LOGROS PARA " .. que .. " " .. sig.n, C.rosa, 2) end
    return Menu.siguiente(lista, actual)
end
function Menu.ajustes()
    return {
        {n = "SONIDO: " .. (save.sonido and "SI" or "NO"), f = function() save.sonido = not save.sonido end},
        {n = "MUSICA: " .. (save.musica and "SI" or "NO"), f = function() save.musica = not save.musica; ponerMusica() end},
        {n = "SOMBRERO: " .. SOMBREROS[save.sombrero].n, f = function() save.sombrero = Menu.cambiarModa(SOMBREROS, save.sombrero, "EL SOMBRERO") end},
        {n = "COLOR ROBOTS: " .. COLORES[save.colorRob].n, f = function() save.colorRob = Menu.cambiarModa(COLORES, save.colorRob, "EL COLOR") end},
        {n = "QUE HAY DE NUEVO?", f = function() NV.abrir() end},
        {n = "GUARDAR AHORA", f = function() guardar(); avisar("PARTIDA GUARDADA!", C.verde, 1.5) end},
        {n = "IR A LA PANTALLA DE TITULO", f = function() guardar(); G.estado = "titulo" end},
    }
end
function Menu.filas()
    local t = G.menu.tab
    if t == Menu.MEJ then return #MEJORAS elseif t == Menu.INV then return #INVENTOS elseif t == Menu.ENC then return max(1, #save.enc)
    elseif t == Menu.LOG then return #LOGROS elseif t == Menu.NOVA then return 1 else return #Menu.ajustes() end
end
function Calc.inventoPrecio(m) return math.ceil(m.base * m.sube ^ (save.inv[m.id] or 0)) end
function Menu.accion(a)
    local M = G.menu
    if G.confirma then
        if a == "a" then G.confirma = nil; supernova()
        elseif a == "b" or a == "atras" then G.confirma = nil; sonar(SFX.menu) end
        return
    end
    if a == "l1" or a == "izq" then M.tab = (M.tab - 2) % #Menu.TABS + 1; M.sel = 1; M.s = 0; sonar(SFX.menu)
    elseif a == "r1" or a == "der" then M.tab = M.tab % #Menu.TABS + 1; M.sel = 1; M.s = 0; sonar(SFX.menu)
    elseif a == "arriba" then M.sel = max(1, M.sel - 1); sonar(SFX.menu)
    elseif a == "abajo" then M.sel = min(Menu.filas(), M.sel + 1); sonar(SFX.menu)
    elseif a == "b" or a == "start" or a == "atras" then G.estado = "juego"; sonar(SFX.menu)
    elseif a == "a" then
        if M.tab == Menu.MEJ then
            local m = MEJORAS[M.sel]
            local nv = save.mej[m.id]
            if nv >= m.max then sonar(SFX.error); avisar("YA ESTA AL MAXIMO!", C.amarillo, 1.5)
            elseif pagar(Calc.mejoraPrecio(m)) then
                save.mej[m.id] = nv + 1
                sonar(SFX.compra); G.flash = 0.2
                avisar(m.n .. " NIVEL " .. (nv + 1) .. "!", C.verde, 2)
                guardar()
            else sonar(SFX.error); avisar("TE FALTAN " .. dinero(Calc.mejoraPrecio(m) - save.dinero), C.rojo, 1.5) end
        elseif M.tab == Menu.INV then
            local m = INVENTOS[M.sel]
            local nv = save.inv[m.id]
            local pr = Calc.inventoPrecio(m)
            if nv >= m.max then sonar(SFX.error); avisar("YA ESTA AL MAXIMO!", C.amarillo, 1.5)
            elseif save.tornillos >= pr then
                save.tornillos = save.tornillos - pr
                save.inv[m.id] = nv + 1
                sonar(SFX.logro); G.flash = 0.3
                chispas(W / 2, 60, C.cian, 30, 60)
                avisar("INVENTO: " .. m.n .. " NIVEL " .. (nv + 1) .. "!", C.cian, 2.5)
                guardar()
            else sonar(SFX.error); avisar("TE FALTAN " .. (pr - save.tornillos) .. " TORNILLOS DORADOS. HAZ ENCARGOS!", C.rojo, 2) end
        elseif M.tab == Menu.ENC then
            if save.enc[M.sel] then Enc.cambiar(M.sel) end
        elseif M.tab == Menu.NOVA then
            if Calc.estrellasNuevas() >= 1 then G.confirma = true; sonar(SFX.menu)
            else sonar(SFX.error); avisar("NECESITAS GANAR $100MM EN ESTA VUELTA", C.rojo, 2) end
        elseif M.tab == Menu.AJU then
            local op = Menu.ajustes()[M.sel]
            if op then sonar(SFX.menu); op.f() end
        end
    end
    -- que la fila elegida se vea
    local vis = (M.tab == Menu.LOG) and 9 or 6
    if M.sel > M.s + vis then M.s = M.sel - vis end
    if M.sel <= M.s then M.s = M.sel - 1 end
end

-- una lista de cosas que se compran (MEJORAS con dinero, INVENTOS con tornillos)
function Dib.tienda(lista, y0, nivelDe, precioDe, alcanza, textoPrecio, colSel)
    local M = G.menu
    for k = 1, 6 do
        local m = lista[M.s + k]
        if m then
            local y = y0 + 10 + (k - 1) * 28
            local sel = (M.s + k) == M.sel
            local nv = nivelDe(m)
            color(sel and C.panel2 or C.panel); lg.rectangle("fill", 10, y, W - 20, 26)
            if sel then color(colSel); lg.rectangle("line", 10.5, y + 0.5, W - 21, 25) end
            texto(m.n, 14, y + 3, 1, sel and colSel or C.blanco)
            for q = 1, m.max do
                color(q <= nv and C.verde or C.oscuro); lg.rectangle("fill", 100 + (q - 1) * 5, y + 3, 4, 5)
            end
            -- (antes) local l = envolver(m.txt(nv), W - 32)
            local l = V3.lineas(m, nv)   -- (3.0) el texto se acomoda solo cuando cambia el nivel
            for q = 1, min(2, #l) do texto(l[q], 14, y + 10 + (q - 1) * 6, 1, C.blanco, 0.7) end
            -- (antes) local pr = (nv >= m.max) and "MAXIMO" or textoPrecio(precioDe(m))
            local pr = (nv >= m.max) and "MAXIMO" or V3.precioTxt(m, precioDe(m), textoPrecio)
            texto(pr, W - 14 - textoAncho(pr), y + 3, 1, (nv >= m.max) and C.amarillo or (alcanza(precioDe(m)) and C.verde or C.gris))
        end
    end
end

function Dib.menu()
    color(C.negro, 0.75); lg.rectangle("fill", 0, 0, W, H)
    Dib.panel(4, 4, W - 8, H - 8, C.amarillo, C.panel)
    textoCentro("MENU DE LA ESTACION", 9, 1, C.amarillo)
    -- pestanas
    local anchoT = 0
    for _, t in ipairs(Menu.TABS) do anchoT = anchoT + textoAncho(t) + 4 end
    local hueco = floor((W - 16 - anchoT) / (#Menu.TABS - 1))
    local x = 8
    for k, t in ipairs(Menu.TABS) do
        local w = textoAncho(t) + 4
        local on = k == G.menu.tab
        color(on and C.amarillo or C.panel2); lg.rectangle("fill", x, 18, w, 10)
        texto(t, x + 2, 20, 1, on and C.negro or C.gris)
        x = x + w + hueco
    end
    texto("L1", 8, 31, 1, C.oscuro); texto("R1", W - 16, 31, 1, C.oscuro)
    local y0 = 38
    local M = G.menu
    if M.tab == Menu.MEJ then
        textoCentro("TU DINERO: " .. dinero(save.dinero), y0, 1, C.amarillo)
        -- (antes) Dib.tienda(MEJORAS, y0, function(m) return save.mej[m.id] end, Calc.mejoraPrecio,
        -- (antes)     function(p) return save.dinero >= p end, dinero, C.amarillo)
        -- (antes) Dib.botones({{"A", "COMPRAR"}, {"B", "VOLVER"}}, H - 16)
        Dib.tienda(MEJORAS, y0, V3.M.nvMej, Calc.mejoraPrecio, V3.M.alcDin, dinero, C.amarillo)   -- (3.0) funciones y listas hechas una vez
        Dib.botones(V3.M.bComprar, H - 16)
    elseif M.tab == Menu.INV then
        local t = "TORNILLOS DORADOS: " .. save.tornillos
        local tx = (W - textoAncho(t) - 10) / 2
        icono("tornillo", tx, y0 - 1, 1, C.amarillo, C.naranja)
        texto(t, tx + 10, y0, 1, C.amarillo)
        -- (antes) Dib.tienda(INVENTOS, y0, function(m) return save.inv[m.id] end, Calc.inventoPrecio,
        -- (antes)     function(p) return save.tornillos >= p end, function(p) return p .. " TORN." end, C.cian)
        -- (antes) Dib.botones({{"A", "INVENTAR"}, {"B", "VOLVER"}}, H - 16)
        Dib.tienda(INVENTOS, y0, V3.M.nvInv, Calc.inventoPrecio, V3.M.alcTor, V3.M.txtTor, C.cian)   -- (3.0)
        Dib.botones(V3.M.bInventar, H - 16)
    elseif M.tab == Menu.ENC then
        textoCentro("ENCARGOS HECHOS: " .. save.encHechos .. "   TORNILLOS: " .. save.tornillos, y0, 1, C.amarillo)
        local premio = Enc.premio()
        for k, e in ipairs(save.enc) do
            local y = y0 + 10 + (k - 1) * 44
            local sel = k == M.sel
            color(sel and C.panel2 or C.panel); lg.rectangle("fill", 10, y, W - 20, 41)
            if sel then color(C.amarillo); lg.rectangle("line", 10.5, y + 0.5, W - 21, 40) end
            color(C.negro); lg.rectangle("fill", 14, y + 4, 17, 17)
            local ic, a, b = Enc.icono(e)
            icono(ic, 16, y + 6, 2, a, b)
            -- (antes) local l = envolver(Enc.texto(e), W - 50)
            local l = V3.encLineas(e)   -- (3.0)
            for q = 1, min(2, #l) do texto(l[q], 35, y + 4 + (q - 1) * 7, 1, sel and C.amarillo or C.blanco) end
            -- barra de avance
            local p = min(1, e.prog / e.meta)
            color(C.negro); lg.rectangle("fill", 35, y + 20, W - 80, 5)
            color(C.verde); lg.rectangle("fill", 36, y + 21, floor((W - 82) * p), 3)
            local av = (e.tipo == "ganar") and (floor(p * 100) .. "%") or (num(e.prog) .. "/" .. num(e.meta))
            texto(av, W - 42, y + 20, 1, C.blanco)
            local pt = "PREMIO: " .. dinero(premio) .. " + " .. e.torn .. ((e.torn == 1) and " TORNILLO" or " TORNILLOS")
            icono("tornillo", 14, y + 29, 1, C.amarillo, C.naranja)
            texto(pt, 24, y + 31, 1, C.amarillo, 0.85)
        end
        local ct = (G.cambiarEnc > 0) and ("PUEDES CAMBIAR OTRO EN " .. floor(G.cambiarEnc + 1) .. " S") or "NO TE GUSTA UNO? CAMBIALO CON A"
        textoCentro(ct, y0 + 146, 1, C.gris)
        textoCentro("LOS TORNILLOS SIRVEN PARA LOS INVENTOS", y0 + 156, 1, C.gris)
        Dib.botones(V3.M.bCambiar, H - 16)   -- (3.0) (antes) {{"A", "CAMBIAR"}, {"B", "VOLVER"}}
    elseif M.tab == Menu.LOG then
        local n = Calc.logros()
        -- (antes) textoCentro(n .. " DE " .. #LOGROS .. " LOGROS  (+" .. n * 5 .. "% DINERO)", y0, 1, C.amarillo)
        textoCentro(V3.LGX.cabecera(n), y0, 1, C.amarillo)   -- (logros) los PUNTOS MAXIMOT y el bono de dinero
        for k = 1, 9 do
            local i = M.s + k
            local L = LOGROS[i]
            if L then
                local y = y0 + 10 + (k - 1) * 19
                local sel = i == M.sel
                local ok = save.logro[i]
                color(sel and C.panel2 or C.panel); lg.rectangle("fill", 10, y, W - 20, 17)
                if sel then color(C.amarillo); lg.rectangle("line", 10.5, y + 0.5, W - 21, 16) end
                color(ok and C.amarillo or C.oscuro); lg.circle("fill", 19, y + 8, 5)
                color(ok and C.naranja or C.panel); lg.circle("fill", 19, y + 8, 3)
                texto(L.n, 28, y + 3, 1, ok and C.amarillo or C.gris)
                texto(L.d, 28, y + 10, 1, C.blanco, ok and 0.8 or 0.45)
                if ok then texto("LISTO!", W - 14 - textoAncho("LISTO!"), y + 3, 1, C.verde) end
            end
        end
        Dib.botones(V3.M.bVerMas, H - 16)   -- (3.0) (antes) {{"^ V", "VER MAS"}, {"B", "VOLVER"}}
    elseif M.tab == Menu.NOVA then
        local cx, cy = W / 2, 76
        for r = 30, 6, -6 do color(ARCOIRIS[(r / 6 + floor(tiempo * 6)) % 6 + 1], 0.25); lg.circle("fill", cx, cy, r + sin(tiempo * 3) * 2) end
        color(C.blanco); lg.circle("fill", cx, cy, 5)
        textoCentro("SUPERNOVA", 112, 2, C.amarillo)
        local nuevas = Calc.estrellasNuevas()
        -- (antes) local l = {"TU ESTACION EXPLOTA Y EMPIEZAS DE NUEVO,", ... }
        local l = V3.M.nova   -- (3.0) la lista se hace una vez
        for k, s in ipairs(l) do textoCentro(s, 128 + (k - 1) * 8, 1, C.blanco, 0.85) end
        textoCentro("TIENES " .. save.estrellas .. " ESTRELLAS (+" .. save.estrellas * 10 .. "%)", 174, 1, C.amarillo)
        if nuevas >= 1 then
            textoCentro("SI LA HACES AHORA GANAS " .. nuevas .. " ESTRELLAS!", 186, 1, C.verde)
            Dib.botones({{"A", "HACER SUPERNOVA"}, {"B", "VOLVER"}}, H - 16)
        else
            local falta = 1e11 - save.totalRun
            textoCentro("GANA $100MM EN ESTA VUELTA", 186, 1, C.gris)
            textoCentro("(TE FALTAN " .. dinero(max(0, falta)) .. ")", 195, 1, C.gris)
            Dib.botones({{"B", "VOLVER"}}, H - 16)
        end
    else
        local ops = Menu.ajustes()
        for k, op in ipairs(ops) do
            -- (antes) local y = y0 + 2 + (k - 1) * 14
            -- (antes) local paso = (#ops > 7) and 12 or 14   -- (3.0) con la TIENDA DOOMSITA son 8 filas
            -- (antes) local paso = (#ops > 8) and 11 or ((#ops > 7) and 12 or 14)   -- (logros) con LOGROS son 9 filas: un poco mas juntas
            local paso = (#ops > 9) and 10 or ((#ops > 8) and 11 or ((#ops > 7) and 12 or 14))   -- (4.0) con la FORJA son 10 filas
            local y = y0 + 2 + (k - 1) * paso
            local sel = k == M.sel
            -- (antes) color(sel and C.panel2 or C.panel); lg.rectangle("fill", 30, y, W - 60, 12)
            -- (antes) if sel then color(C.amarillo); lg.rectangle("line", 30.5, y + 0.5, W - 61, 11) end
            -- (antes) textoCentro(op.n, y + 4, 1, sel and C.amarillo or C.blanco)
            color(sel and C.panel2 or C.panel); lg.rectangle("fill", 30, y, W - 60, paso - 2)
            if sel then color(C.amarillo); lg.rectangle("line", 30.5, y + 0.5, W - 61, paso - 3) end
            textoCentro(op.n, y + paso / 2 - 3, 1, sel and C.amarillo or (op.col or C.blanco))
            if sel then   -- (menu) flechas que se mueven, como en Excavabot
                local b = floor(tiempo * 4) % 2
                texto(">", 34 + b, y + paso / 2 - 3, 1, C.amarillo); texto("<", W - 37 - b, y + paso / 2 - 3, 1, C.amarillo)
            end
        end
        -- tu robot con su sombrero y su color
        local zc = ZONAS[save.zona].col
        Dib.robot(14, y0 + 34, mezcla(zc, C.blanco, 0.3), 0, true, 0, true)
        Dib.robot(W - 22, y0 + 34, mezcla(zc, C.blanco, 0.3), 2, true, 0, true)
        local mins = floor(save.jugado / 60)
        textoCentro("HAS JUGADO " .. floor(mins / 60) .. " H " .. (mins % 60) .. " MIN", 142, 1, C.gris)
        textoCentro("GANASTE " .. dinero(save.total) .. " EN TOTAL", 151, 1, C.gris)
        textoCentro("CAJAS ATRAPADAS: " .. save.cajas .. "   SUPERNOVAS: " .. save.novas, 160, 1, C.gris)
        textoCentro("ENCARGOS: " .. save.encHechos .. "   CAJAS DORADAS: " .. save.doradas .. "   ALIENS: " .. save.aliens, 169, 1, C.gris)
        textoCentro("EVENTOS: " .. save.eventos .. "   TORNILLOS DORADOS: " .. save.tornillos, 178, 1, C.gris)
        textoCentro("SELECT (F1 EN LA PC): MENU RAPIDO", 194, 1, C.oscuro)
        Dib.botones({{"A", "ELEGIR"}, {"B", "VOLVER"}}, H - 16)
    end
    if G.confirma then
        color(C.negro, 0.7); lg.rectangle("fill", 0, 0, W, H)
        Dib.panel(20, 80, W - 40, 70, C.rosa, C.panel)
        textoCentro("SEGURO? TU ESTACION VA A EXPLOTAR!", 90, 1, C.rosa)
        textoCentro("EMPIEZAS DE NUEVO CON " .. (save.estrellas + Calc.estrellasNuevas()) .. " ESTRELLAS", 104, 1, C.blanco)
        textoCentro("(" .. "+" .. (save.estrellas + Calc.estrellasNuevas()) * 10 .. "% DE DINERO PARA SIEMPRE)", 114, 1, C.amarillo)
        Dib.botones({{"A", "SI, SUPERNOVA!"}, {"B", "NO"}}, 134)
    end
end


function Dib.nuevo()
    color(C.negro, 0.8); lg.rectangle("fill", 0, 0, W, H)
    Dib.panel(6, 8, W - 12, H - 16, C.amarillo, C.panel)
    local tt = "QUE HAY DE NUEVO?"
    local x0 = (W - textoAncho(tt, 2)) / 2
    for k = 1, #tt do
        local ch = tt:sub(k, k)
        texto(ch, x0 + textoAncho(tt:sub(1, k - 1), 2) + ((k > 1) and 2 or 0), 14 + floor(sin(tiempo * 5 + k * 0.5) * 1.5), 2, ARCOIRIS[(k + floor(tiempo * 4)) % 6 + 1])
    end
    -- (antes) textoCentro("ROBOFABRICA ESTELAR  VERSION " .. NV.VER, 30, 1, C.gris)
    textoCentro("ROBOFABRICA ESTELAR  VERSION " .. NV.TXT, 30, 1, C.gris)
    local s = G.nuevo.s
    for k = 1, NV.FILAS do
        local it = NV.LISTA[s + k]
        if it then
            local y = 40 + (k - 1) * 28
            color(it.col, 0.1); lg.rectangle("fill", 12, y - 2, W - 24, 25)
            color(it.col, 0.5); lg.rectangle("fill", 12, y - 2, 2, 25)
            color(C.fondo); lg.rectangle("fill", 17, y, 15, 15)
            it.i(24, y + 7)
            texto(it.t, 37, y, 1, it.col)
            if it.v == NV.VER then
                local n = "NUEVO!"
                texto(n, W - 16 - textoAncho(n), y, 1, (floor(tiempo * 4) % 2 == 0) and C.amarillo or C.blanco)
            end
            local l = envolver(it.d, W - 56)
            for q = 1, min(2, #l) do texto(l[q], 37, y + 8 + (q - 1) * 7, 1, C.blanco, 0.75) end
        end
    end
    if s > 0 then textoCentro("^", 35, 1, C.amarillo) end
    if s < #NV.LISTA - NV.FILAS then textoCentro("V MAS ABAJO", 208, 1, C.amarillo) end
    Dib.botones({{"A", "GENIAL!"}}, 218)
end

-- =====================================================================
-- (3.0) DOOMSDAY: LLUVIA DE METEORITOS GIGANTES Y EL REY DEL FIN
--  * Sale muy de vez en cuando (despues de varios minutos jugando).
--  * Aviso: pantalla roja, sirena y EL REY DEL FIN: "HA LLEGADO EL DOOMSDAY".
--  * 45 segundos de meteoritos: A = LASER, X = ESCUDO, Y = ROBOT REPARADOR.
--  * Al final baja EL REY DEL FIN: flota sobre la fabrica tirando meteoritos.
--    Se le gana con el laser y con los escudos (le devuelven sus meteoritos).
--  * Si aguantas: premio enorme, CASCO DOOMSDAY y TROFEO. Si le ganas al rey: mas premio.
--  * Si todas las maquinas se rompen: los robots arreglan todo (sin castigo).
-- Todo vive en la tabla V3 (asi no se pasa el limite de variables locales de Lua).
-- =====================================================================
V3 = V3 or {}
V3.CUENTA = 45          -- segundos de meteoritos
V3.JEFE = 30            -- segundos que dura la pelea con el REY DEL FIN
V3.REY_VIDA = 14
V3.INTRO = 4.5          -- (escena de cine del principio)
V3.FINAL = 3.5          -- (escena de cine del final)
V3.cris = {}            -- cristales de DOOMSITA que salen volando
for k = 1, 8 do V3.cris[k] = {on = false, x = 0, y = 0, t = 0} end
-- TIENDA DOOMSITA: cosas exclusivas del evento (se compran en orden)
V3.TIENDA = {
    {n = "TORRETA DOOMSDAY", p = 5,  d = "UNA TORRETA EN TU FABRICA QUE DISPARA SOLA EN EL DOOMSDAY"},
    {n = "ESTATUA DEL REY",  p = 12, d = "UNA ESTATUA DEL REY DEL FIN EN LA PARED. +10% DE DINERO"},
}
V3.TOP = Fab.PISO - 40  -- donde empieza la maquina (ahi pegan los meteoritos)
V3.doomEn = 480 + rnd() * 360   -- segundos de juego para la primera oportunidad
V3.d = nil
V3.met = {}
for k = 1, 14 do V3.met[k] = {on = false, x = 0, y = 0, vx = 0, vy = 0, m = 1, rebote = false} end
V3.dano, V3.escudo, V3.rep = {0, 0, 0, 0}, {0, 0, 0, 0}, {0, 0, 0, 0}
V3.laser = {t = 0, x = 0, y = 0, x2 = 0}
V3.ICS = {"tuerca", "chip", "hongo", "cristal", "cohete", "sol", "engrane", "gema"}

-- textos que solo se arman cuando cambia su numero (no hacen basura en cada cuadro)
V3.MV, V3.MS = {}, {}
function V3.memo(slot, v, f)
    if V3.MV[slot] ~= v or V3.MS[slot] == nil then V3.MV[slot] = v; V3.MS[slot] = f(v) end
    return V3.MS[slot]
end
V3.fPs = function(v) return "+" .. dinero(v) .. "/S" end
V3.NVS = {"nv1", "nv2", "nv3", "nv4"}
V3.M = {
    nvMej = function(m) return save.mej[m.id] end, alcDin = function(p) return save.dinero >= p end,
    nvInv = function(m) return save.inv[m.id] end, alcTor = function(p) return save.tornillos >= p end,
    txtTor = function(p) return p .. " TORN." end,
    bComprar = {{"A", "COMPRAR"}, {"B", "VOLVER"}}, bInventar = {{"A", "INVENTAR"}, {"B", "VOLVER"}},
    bCambiar = {{"A", "CAMBIAR"}, {"B", "VOLVER"}}, bVerMas = {{"^ V", "VER MAS"}, {"B", "VOLVER"}},
    nova = {"TU ESTACION EXPLOTA Y EMPIEZAS DE NUEVO,", "PERO GANAS ESTRELLAS: CADA UNA DA", "+10% DE DINERO PARA SIEMPRE.",
        "TE QUEDAS CON LOGROS, ESTRELLAS,", "TORNILLOS DORADOS E INVENTOS."},
}
V3.ENC = setmetatable({}, {__mode = "k"})
function V3.encLineas(e)   -- cada encargo acomoda su texto una sola vez
    local l = V3.ENC[e]
    if not l then l = envolver(Enc.texto(e), W - 50); V3.ENC[e] = l end
    return l
end
function V3.cajaInfo(x, letra, titulo, sub, puede, col)
    local by = V3.by
    Dib.panel(x, by, 74, 30, puede and col or C.oscuro, C.panel2)
    Dib.boton(letra, x + 3, by + 3)
    texto(titulo, x + 13, by + 4, 1, puede and C.blanco or C.gris)
    if sub then texto(sub, x + 37 - textoAncho(sub) / 2, by + 17, 1, puede and col or C.gris) end
end
V3.FAN = {}
for z = 1, 12 do for m = 1, 4 do V3.FAN[z * 4 + 8 + (m - 1) * 58] = "fan" .. z .. "_" .. m end end
V3.fNv = function(v) return "NV" .. v end
V3.fNivel = function(v) return "NIVEL " .. v end
V3.fHito = function(nv) local hs = Eco.siguienteHito(nv); return hs and ("EN NIVEL " .. hs .. " GANA x2 (" .. (hs - nv) .. " MAS)") or "" end
V3.fToque = function(v) return "+" .. (20 + 10 * v) .. "%" end
V3.PIE = {{"START", "MENU"}, {"B", "CAJAS"}, {"< >", "MAQUINA"}}
V3.H = {i = 0, pago = -1, t = -1, s = ""}
function V3.hace(i, pago, t)
    local h = V3.H
    if h.i ~= i or h.pago ~= pago or h.t ~= t then
        h.i, h.pago, h.t = i, pago, t
        h.s = "HACE " .. infoMaq(i).cosa .. ": " .. dinero(pago) .. " CADA " .. string.format("%.1f", t) .. " S"
    end
    return h.s
end
V3.LIN = setmetatable({}, {__mode = "k"})
function V3.lineas(m, nv)
    local c = V3.LIN[m]
    if not c then c = {}; V3.LIN[m] = c end
    if c.nv ~= nv or not c.l then c.nv = nv; c.l = envolver(m.txt(nv), W - 32) end
    return c.l
end
function V3.precioTxt(m, p, f)
    local c = V3.LIN[m]
    if not c then c = {}; V3.LIN[m] = c end
    if c.p ~= p or not c.ps then c.p = p; c.ps = f(p) end
    return c.ps
end
V3.fEst = function(v) return v .. " ESTRELLAS" end
V3.fTor = function(v) return v .. " TORNILLOS DORADOS" end
V3.fRob = function(v) return "ROBOTS " .. v .. "/" .. NMAQ end
V3.fZona = function(v) return "ZONA " .. v .. ": " .. ZONAS[v].nombre end
V3.fTDoom = function(v) return "DOOMSDAY SOBREVIVIDOS: " .. v end
V3.fCuenta = function(v) return "DOOMSDAY " .. v end
V3.fCuentaRey = function(v) return "REY DEL FIN  " .. v .. " S" end
V3.fEscudos = function(v) return "ESCUDOS " .. v end
V3.fDsita = function(v) return "DOOMSITA: " .. v end
V3.fStats = function(v) return "DOOMSDAY: " .. save.doomsday .. "   REY DEL FIN: " .. save.reyes .. "   DOOMSITA: " .. save.doomsita end

function V3.maqDe(m) return (V3.d and V3.d.zona or save.zona) * 4 - 4 + m end
function V3.tiene(m) return save.nv[V3.maqDe(m)] > 0 end
function V3.viva(m) return V3.tiene(m) and V3.dano[m] < 3 end
function V3.vivas() local n = 0 for m = 1, 4 do if V3.viva(m) then n = n + 1 end end return n end
function V3.cx(m) return Fab.x(m) + 22 end

function V3.puede()
    if G.estado ~= "juego" or G.popup or G.nuevo or G.evento or save.zona > save.zonas then return false end
    for m = 1, 4 do if save.nv[(save.zona - 1) * 4 + m] > 0 then return true end end
    return false
end

function V3.empezar()
    V3.d = {fase = "aviso", t = V3.INTRO, cuenta = V3.CUENTA, metEn = 1.2, escudos = 3 + save.inv.escudo,
        zona = save.zona, cd = 0, repCd = 0, beep = 6, rey = nil}
    for m = 1, 4 do V3.dano[m] = 0; V3.escudo[m] = 0; V3.rep[m] = 0 end
    for _, q in ipairs(V3.met) do q.on = false end
    G.evento, G.caja, G.aviso = nil, nil, nil
    sonar(SFX.sirena)
    G.temblor = 0.6; G.flash = 0.3
end

-- tirar un meteorito a una maquina (desde el cielo o desde el REY DEL FIN)
function V3.tirar(sx, sy, vel)
    local q
    for _, o in ipairs(V3.met) do if not o.on then q = o; break end end
    if not q then return end
    -- elige una maquina que todavia funcione (si no hay, cualquiera tuya)
    local m, n = nil, 0
    for k = 1, 4 do if V3.viva(k) then n = n + 1; if rnd() * n < 1 then m = k end end end
    if not m then for k = 1, 4 do if V3.tiene(k) then m = k end end end
    if not m then return end
    local tx = V3.cx(m) + rnd(-8, 8)
    sx = sx or (tx + rnd(-30, 30)); sy = sy or 30
    vel = vel or 18
    local tiempoCae = max(0.8, (V3.TOP - sy) / vel)
    q.on, q.rebote, q.m = true, false, m
    q.x, q.y = sx, sy
    q.vx, q.vy = (tx - sx) / tiempoCae, vel
end

-- DOOMSITA: cristal rojo y morado que brilla
function V3.cristal(x, y, s)
    s = s or 1
    local b = 0.75 + 0.25 * sin(tiempo * 6 + x)
    color(C.morado, b); lg.polygon("fill", x, y - 4 * s, x + 3 * s, y, x, y + 4 * s, x - 3 * s, y)
    color(C.rojo, b); lg.polygon("fill", x, y - 4 * s, x + 3 * s, y, x, y)
    color(C.blanco, 0.9); lg.rectangle("fill", floor(x - s), floor(y - 2 * s), max(1, floor(s)), max(1, floor(s)))
end
function V3.darDoomsita(n, x, y)
    save.doomsita = save.doomsita + n
    for _, c in ipairs(V3.cris) do if not c.on then c.on, c.x, c.y, c.t = true, x, y, 1.2; break end end
    flotar("+" .. n .. " DOOMSITA", x - 18, y - 8, C.rosa)
end
function V3.tienda()
    local it = V3.TIENDA[save.doomCompras + 1]
    if not it then return {n = "TIENDA DOOMSITA: TODO COMPRADO!", col = C.rosa, f = function() sonar(SFX.menu) end} end
    return {n = "DOOMSITA " .. save.doomsita .. ": " .. it.n .. " (" .. it.p .. ")", col = C.rosa, f = function()
        if save.doomsita >= it.p then
            save.doomsita = save.doomsita - it.p
            save.doomCompras = save.doomCompras + 1
            sonar(SFX.logro); G.flash = 0.3
            avisar("COMPRASTE: " .. it.n .. "! " .. it.d, C.rosa, 3)
            guardar()
        else
            sonar(SFX.error)
            avisar("TE FALTAN " .. (it.p - save.doomsita) .. " DOOMSITAS. GANALAS EN EL DOOMSDAY! (" .. it.d .. ")", C.rosa, 3)
        end
    end}
end

function V3.romperMet(q, col)
    q.on = false
    chispas(q.x, q.y, col or C.naranja, 10, 45)
end

-- A: el LASER dispara al meteorito mas bajo arriba de tu maquina (o al REY DEL FIN)
function V3.disparar()
    local d = V3.d
    if d.fase == "aviso" then return end
    if d.cd > 0 then return end
    d.cd = 0.18
    local cx = V3.cx(save.sel)
    local mejor
    for _, q in ipairs(V3.met) do
        if q.on and not q.rebote and abs(q.x - cx) <= V3.V4.alcance() and (not mejor or q.y > mejor.y) then mejor = q end
    end
    local L = V3.laser
    L.t, L.x, L.desde = 0.12, cx, nil
    sonar(SFX.laser)
    if mejor then
        L.x2, L.y = mejor.x, mejor.y
        V3.romperMet(mejor, C.amarillo)
        if rnd() < 0.2 then V3.darDoomsita(1, mejor.x, mejor.y) end
        return
    end
    local r = d.rey
    if r and r.y > 30 and abs(r.x - cx) <= V3.V4.alcance() then   -- (4.0) (antes) 24
        L.x2, L.y = r.x, r.y + 16
        V3.danarRey(1)
        if rnd() < 0.25 then V3.darDoomsita(1, r.x, r.y + 20) end
        return
    end
    L.x2, L.y = cx, 36
end

function V3.danarRey(n)
    local r = V3.d.rey
    if not r or r.hp <= 0 then return end
    r.hp = max(0, r.hp - n); r.golpe = 0.2
    chispas(r.x, r.y + 16, C.morado, 12, 50)
    sonar(SFX.boom)
end

-- X: ESCUDO en la maquina elegida
function V3.ponerEscudo()
    local d = V3.d
    local m = save.sel
    if d.fase == "aviso" then return end
    if not V3.tiene(m) then sonar(SFX.error); avisar("AHI NO HAY MAQUINA", C.gris, 1) return end
    if d.escudos <= 0 then sonar(SFX.error); avisar("YA NO TIENES ESCUDOS! USA EL LASER (A)", C.rojo, 1.5) return end
    d.escudos = d.escudos - 1
    V3.escudo[m] = 6 + save.inv.escudo
    sonar(SFX.mejora)
    chispas(V3.cx(m), V3.TOP + 10, C.cian, 14, 40)
end

-- Y: ROBOT REPARADOR
function V3.reparar()
    local d = V3.d
    local m = save.sel
    if d.fase == "aviso" then return end
    if not V3.tiene(m) then sonar(SFX.error) return end
    if V3.dano[m] <= 0 then sonar(SFX.menu); avisar("ESTA MAQUINA ESTA BIEN", C.verde, 1) return end
    if d.repCd > 0 then sonar(SFX.error); avisar("EL ROBOT REPARADOR VUELVE EN " .. floor(d.repCd + 1) .. " S", C.cian, 1) return end
    V3.dano[m] = max(0, V3.dano[m] - 2)
    V3.rep[m] = 1.2
    d.repCd = 4
    sonar(SFX.robot)
    chispas(V3.cx(m), V3.TOP + 14, C.amarillo, 16, 40)
end

-- un meteorito llega a la maquina
function V3.pegar(q)
    local m = q.m
    if V3.escudo[m] > 0 then
        sonar(SFX.toque)
        local r = V3.d.rey
        if r and r.hp > 0 then
            -- el escudo lo devuelve hacia el REY DEL FIN
            q.rebote = true
            local t = max(0.4, (q.y - r.y - 16) / 110)
            q.vx, q.vy = (r.x - q.x) / t, -110
            chispas(q.x, q.y, C.cian, 8, 40)
            return
        end
        V3.romperMet(q, C.cian)
        return
    end
    V3.romperMet(q, C.naranja)
    sonar(SFX.boom)
    G.temblor = max(G.temblor, 0.25)
    if V3.tiene(m) and V3.dano[m] < 3 then
        V3.dano[m] = V3.dano[m] + 1
        local g = G.maq[V3.maqDe(m)]
        g.on = false; g.p = 0; g.golpe = 0.3
        if V3.dano[m] >= 3 then avisar("SE ROMPIO UNA MAQUINA! REPARALA CON Y", C.rojo, 1.5) end
    end
end

function V3.terminar()
    V3.d = nil
    for m = 1, 4 do V3.dano[m] = 0; V3.escudo[m] = 0; V3.rep[m] = 0 end
    for _, q in ipairs(V3.met) do q.on = false end
    V3.doomEn = 600 + rnd() * 600
    G.eventoEn = max(G.eventoEn, 60)
    Caja.siguiente()
end

function V3.ganar(rey)
    local premio = max(5000, Calc.porSegundo(true) * 600, save.dinero * 0.5)
    local torn = 5
    if rey then premio = premio * 2; torn = 10; save.reyes = save.reyes + 1 end
    ganar(premio)
    save.tornillos = save.tornillos + torn
    save.doomsday = save.doomsday + 1
    local ds = rey and 5 or 3
    save.doomsita = save.doomsita + ds
    local primero = save.doomsday == 1
    V3.terminar()
    sonar(SFX.premio); G.flash = 0.8; G.temblor = 0.4
    chispas(W / 2, 80, C.amarillo, 60, 90)
    G.popup = {titulo = rey and "DERROTASTE AL REY DEL FIN!" or "SOBREVIVISTE AL DOOMSDAY!",
        lineas = {rey and "Y SOBREVIVISTE AL DOOMSDAY!" or "EL REY DEL FIN SE ESCAPO...",
            "+" .. torn .. " TORNILLOS DORADOS  +" .. ds .. " DOOMSITAS",
            primero and "NUEVO: CASCO DOOMSDAY Y TROFEO!" or ("DOOMSDAY SOBREVIVIDOS: " .. save.doomsday)},
        grande = dinero(premio), col = rey and C.morado or C.rojo}
    Logro.revisar()
    guardar()
end

function V3.perder()
    V3.terminar()
    sonar(SFX.error)
    avisar("LOS METEORITOS GANARON ESTA VEZ... TUS ROBOTS YA ARREGLARON TODO", C.naranja, 3.5)
end

-- escena de cine del final (el rey cae, se escapa o se rie)
function V3.alFinal(res)
    local d = V3.d
    d.fase, d.res, d.t = "final", res, V3.FINAL
    for _, q in ipairs(V3.met) do q.on = false end
    if not d.rey then d.rey = {x = W / 2, y = 36, hp = 0, max = V3.REY_VIDA, dir = 1, tiroEn = 9, golpe = 0} end
    G.aviso = nil
    sonar((res == "pierde") and SFX.sirena or SFX.boom)
    G.temblor = 1
end

function V3.actualizarCris(dt)
    for _, c in ipairs(V3.cris) do
        if c.on then c.t = c.t - dt; c.y = c.y - 30 * dt; if c.t <= 0 then c.on = false end end
    end
end

function V3.actualizar(dt)
    V3.actualizarCris(dt)
    local d = V3.d
    if not d then
        V3.doomEn = V3.doomEn - dt
        if V3.doomEn <= 0 then
            V3.doomEn = 240 + rnd() * 240
            if save.jugado > 300 and V3.puede() and rnd() < 0.5 then V3.empezar() end
        end
        return
    end
    if save.zona ~= d.zona then save.zona = d.zona; G.cinta = {}; avisar("NO TE VAYAS! PROTEGE ESTA ZONA!", C.rojo, 1.5) end
    d.cd = max(0, d.cd - dt); d.repCd = max(0, d.repCd - dt)
    for m = 1, 4 do V3.escudo[m] = max(0, V3.escudo[m] - dt); V3.rep[m] = max(0, V3.rep[m] - dt) end
    V3.laser.t = max(0, V3.laser.t - dt)
    if d.fase == "final" then
        d.t = d.t - dt
        G.temblor = max(G.temblor, 0.1)
        if d.t <= 0 then
            if d.res == "pierde" then V3.perder() else V3.ganar(d.res == "rey") end
        end
        return
    end
    if d.fase == "aviso" then
        d.t = d.t - dt
        G.temblor = max(G.temblor, 0.1)   -- la camara tiembla
        if d.t <= 0 then
            d.fase = "meteoros"
            avisar("A: LASER   X: ESCUDO   Y: ROBOT REPARADOR", C.amarillo, 3)
        end
        return
    end
    -- meteoritos
    for _, q in ipairs(V3.met) do
        if q.on then
            q.x = q.x + q.vx * dt; q.y = q.y + q.vy * dt
            if q.rebote then
                local r = d.rey
                if not r or r.hp <= 0 or q.y < 20 then q.on = false
                elseif q.y <= r.y + 20 and abs(q.x - r.x) < 18 then q.on = false; V3.danarRey(3); V3.darDoomsita(1, q.x, q.y) end
            elseif q.y >= V3.TOP then V3.pegar(q) end
        end
    end
    if save.doomCompras >= 1 then
        d.torreta = (d.torreta or 2.5) - dt
        if d.torreta <= 0 then
            d.torreta = 2.5
            local mejor
            for _, q in ipairs(V3.met) do if q.on and not q.rebote and (not mejor or q.y > mejor.y) then mejor = q end end
            if mejor then
                V3.laser.t, V3.laser.x, V3.laser.x2, V3.laser.y, V3.laser.desde = 0.12, W - 7, mejor.x, mejor.y, Fab.CINTA - 18
                V3.romperMet(mejor, C.rosa); sonar(SFX.laser)
            end
        end
    end
    if d.fase == "meteoros" then
        local antes = d.cuenta
        d.cuenta = d.cuenta - dt
        if d.cuenta <= 5 and floor(antes) ~= floor(d.cuenta) then sonar(SFX.toque) end
        d.metEn = d.metEn - dt
        if d.metEn <= 0 then
            V3.tirar(nil, nil, 18 + 10 * (1 - d.cuenta / V3.CUENTA))
            d.metEn = 1.4 - 0.65 * (1 - d.cuenta / V3.CUENTA)
        end
        if d.cuenta <= 0 then
            d.fase = "jefe"; d.cuenta = V3.JEFE
            d.rey = {x = W / 2, y = -40, hp = V3.REY_VIDA, max = V3.REY_VIDA, dir = 1, tiroEn = 2.5, golpe = 0}
            d.escudos = d.escudos + 2
            sonar(SFX.sirena); G.temblor = 0.5
            avisar("EL REY DEL FIN! LASER (A) Y ESCUDOS (X) LE PEGAN", C.azul, 2.5)
        end
    elseif d.fase == "jefe" then
        local r = d.rey
        r.golpe = max(0, r.golpe - dt)
        r.y = min(36, r.y + 30 * dt)
        r.x = r.x + r.dir * 26 * dt
        if r.x > W - 26 then r.dir = -1 elseif r.x < 26 then r.dir = 1 end
        r.tiroEn = r.tiroEn - dt
        if r.tiroEn <= 0 and r.y >= 36 then
            r.tiroEn = 1.5
            V3.tirar(r.x, r.y + 22, 20)
        end
        d.cuenta = d.cuenta - dt
        -- (antes) if r.hp <= 0 then return V3.ganar(true) end
        -- (antes) if d.cuenta <= 0 then return V3.ganar(false) end
        if r.hp <= 0 then return V3.alFinal("rey") end
        if d.cuenta <= 0 then return V3.alFinal("huye") end
    end
    -- (antes) if V3.vivas() == 0 then V3.perder() end
    if V3.vivas() == 0 then V3.alFinal("pierde") end
end

-- ---------------------------------------------------------------- dibujos
-- EL REY DEL FIN: robot rey de metal oscuro, corona dorada de picos y ojos rojos
-- (x = centro, y = punta de la corona, s = tamano)
function V3.dibujarRey(x, y, s, golpe)
    -- (antes) local metal = golpe and C.blanco or {0.2, 0.15, 0.3}
    -- (antes) local oscuro = {0.12, 0.08, 0.18}
    local metal = golpe and C.blanco or V3.AZUL       -- traje (armadura) azul
    local oscuro = V3.AZUL2
    -- fuego de los propulsores (flota)
    local f = 2 + floor(abs(sin(tiempo * 20)) * 3)
    color(C.naranja, 0.85); lg.rectangle("fill", x - 9 * s, y + 35 * s, 4 * s, f * s); lg.rectangle("fill", x + 5 * s, y + 35 * s, 4 * s, f * s)
    color(C.amarillo); lg.rectangle("fill", x - 8 * s, y + 35 * s, 2 * s, (f - 1) * s); lg.rectangle("fill", x + 6 * s, y + 35 * s, 2 * s, (f - 1) * s)
    -- cuerpo y brazos
    color(metal); lg.rectangle("fill", x - 15 * s, y + 17 * s, 30 * s, 18 * s)
    color(oscuro); lg.rectangle("fill", x - 20 * s, y + 18 * s, 5 * s, 13 * s); lg.rectangle("fill", x + 15 * s, y + 18 * s, 5 * s, 13 * s)
    -- (antes) color(C.morado); lg.rectangle("fill", x - 11 * s, y + 20 * s, 22 * s, 11 * s)
    color(V3.PLATA); lg.rectangle("fill", x - 11 * s, y + 20 * s, 22 * s, 11 * s)        -- pechera de metal
    lg.rectangle("fill", x - 21 * s, y + 16 * s, 7 * s, 4 * s); lg.rectangle("fill", x + 14 * s, y + 16 * s, 7 * s, 4 * s)   -- hombreras
    color(V3.AZUL2); lg.rectangle("fill", x - 11 * s, y + 25 * s, 22 * s, s)
    color(C.amarillo); lg.rectangle("fill", x - 3 * s, y + 22 * s, 6 * s, 6 * s)
    color(C.rojo); lg.rectangle("fill", x - 1 * s, y + 24 * s, 2 * s, 2 * s)
    -- cabeza
    color(metal); lg.rectangle("fill", x - 11 * s, y + 3 * s, 22 * s, 14 * s)
    color(oscuro); lg.rectangle("fill", x - 9 * s, y + 7 * s, 18 * s, 7 * s)
    -- ojos rojos que brillan
    local b = 0.35 + 0.25 * abs(sin(tiempo * 6))
    color(C.rojo, b); lg.circle("fill", x - 5 * s, y + 10 * s, 3.5 * s); lg.circle("fill", x + 5 * s, y + 10 * s, 3.5 * s)
    color(C.rojo); lg.circle("fill", x - 5 * s, y + 10 * s, 2 * s); lg.circle("fill", x + 5 * s, y + 10 * s, 2 * s)
    color(C.blanco); lg.rectangle("fill", x - 6 * s, y + 9 * s, s, s); lg.rectangle("fill", x + 4 * s, y + 9 * s, s, s)
    -- rejilla de la boca
    color(C.gris); for k = -3, 3, 2 do lg.rectangle("fill", x + k * 2 * s, y + 15 * s, s, s) end
    -- corona dorada de picos
    color(C.amarillo); lg.rectangle("fill", x - 11 * s, y, 22 * s, 4 * s)
    for k = 0, 4 do lg.rectangle("fill", x - 11 * s + k * 5 * s, y - ((k % 2 == 0) and 5 or 3) * s, 2 * s, ((k % 2 == 0) and 5 or 3) * s) end
    color(C.rojo); lg.rectangle("fill", x - 1 * s, y + 1 * s, 2 * s, 2 * s)
    color(C.cian); lg.rectangle("fill", x - 7 * s, y + 1 * s, s, s); lg.rectangle("fill", x + 6 * s, y + 1 * s, s, s)
end

V3.AZUL = {0.2, 0.38, 0.85}
V3.AZUL2 = {0.1, 0.17, 0.45}
V3.PLATA = {0.72, 0.76, 0.86}

-- dentro de la fabrica: trofeo, fiesta y todo lo del DOOMSDAY
function V3.dibujarEscena()
    -- TROFEO DOOMSDAY en la pared (entre las ventanas)
    if save.doomsday > 0 then
        local tx = 75
        color(C.amarillo); lg.rectangle("fill", tx, 43, 11, 6); lg.rectangle("fill", tx + 2, 49, 7, 3); lg.rectangle("fill", tx + 4, 52, 3, 3)
        lg.rectangle("fill", tx + 2, 55, 7, 2)
        lg.rectangle("fill", tx - 2, 44, 2, 4); lg.rectangle("fill", tx + 11, 44, 2, 4)
        color(C.rojo); lg.rectangle("fill", tx + 4, 45, 3, 2)
        color(C.blanco, 0.5 + 0.5 * sin(tiempo * 3)); lg.rectangle("fill", tx + 1, 44, 1, 2)
        if save.reyes > 0 then   -- la corona del rey arriba del trofeo
            color(C.morado); lg.rectangle("fill", tx + 1, 40, 9, 2)
            for k = 0, 2 do lg.rectangle("fill", tx + 1 + k * 4, 38, 1, 2) end
        end
    end
    -- ESTATUA DEL REY (comprada con DOOMSITA)
    if save.doomCompras >= 2 then
        color(C.gris); lg.rectangle("fill", 152, 60, 14, 3)
        V3.dibujarRey(159, 44, 0.35, false)
    end
    -- TORRETA DOOMSDAY arriba del tubo de salida
    if save.doomCompras >= 1 then
        color(C.oscuro); lg.rectangle("fill", W - 12, Fab.CINTA - 16, 10, 4)
        color(C.rosa); lg.rectangle("fill", W - 9, Fab.CINTA - 20, 4, 4)
        color(C.blanco); lg.rectangle("fill", W - 8, Fab.CINTA - 24, 2, 4)
        V3.cristal(W - 7, Fab.CINTA - 14, 0.5)
    end
    -- FIESTA ROBOT: papelitos de colores
    if G.evento and G.evento.id == "fiesta" then
        for k = 1, 24 do
            local px = (k * 37 + floor(tiempo * 20 * (1 + k % 3))) % W
            local py = 36 + (k * 23 + floor(tiempo * 30 * (1 + k % 2))) % 110
            color(ARCOIRIS[k % 6 + 1]); lg.rectangle("fill", px, py, 2, 1)
        end
        color(ARCOIRIS[floor(tiempo * 8) % 6 + 1], 0.6); lg.rectangle("line", 0.5, 34.5, W - 1, 113)
    end
    local d = V3.d
    if not d then return end
    -- tinte rojo de alarma
    color(C.rojo, 0.08 + 0.06 * abs(sin(tiempo * 4))); lg.rectangle("fill", 0, 34, W, 114)
    -- danos, escudos y robots reparadores
    for m = 1, 4 do
        if V3.tiene(m) then
            local x, cx = Fab.x(m), V3.cx(m)
            local dn = V3.dano[m]
            if dn > 0 then
                for k = 0, dn - 1 do
                    local t = (tiempo * 0.9 + k * 0.33) % 1
                    color(C.gris, 0.7 * (1 - t)); lg.circle("fill", x + 10 + k * 12 + sin(t * 6) * 2, V3.TOP + 6 - t * 18, 2 + t * 3)
                end
                color(C.negro); lg.line(x + 8, V3.TOP + 6, x + 14, V3.TOP + 14, x + 11, V3.TOP + 20)
                if dn >= 2 then lg.line(x + 34, V3.TOP + 4, x + 30, V3.TOP + 12, x + 36, V3.TOP + 18) end
                if dn >= 3 then
                    color(C.negro, 0.55); lg.rectangle("fill", x, V3.TOP, 44, 40)
                    textoCentroEn("ROTA", cx, V3.TOP + 16, 1, (floor(tiempo * 4) % 2 == 0) and C.rojo or C.blanco)
                end
            end
            -- vida de la maquina (3 cuadritos)
            for k = 1, 3 do
                color((k <= 3 - dn) and C.verde or C.rojo); lg.rectangle("fill", cx - 8 + (k - 1) * 6, V3.TOP - 4, 4, 2)
            end
            if V3.escudo[m] > 0 then
                local a = (V3.escudo[m] < 1.5 and floor(tiempo * 8) % 2 == 0) and 0.25 or 0.8
                color(C.cian, 0.12); lg.rectangle("fill", x - 3, V3.TOP - 8, 50, 48)
                color(C.cian, a); lg.rectangle("line", x - 2.5, V3.TOP - 7.5, 49, 47)
                color(C.blanco, a * 0.6); lg.rectangle("fill", x - 2, V3.TOP - 8, 49, 1)
            end
            if V3.rep[m] > 0 then
                Dib.robot(cx - 4, V3.TOP - 18 + floor(sin(tiempo * 10) * 2), C.cian, m, true, 0)
                color(C.amarillo); lg.rectangle("fill", cx + 6, V3.TOP - 8, 3, 1); lg.rectangle("fill", cx + 7, V3.TOP - 9, 1, 3)
            end
        end
    end
    -- EL REY DEL FIN flotando sobre la fabrica
    local r = d.rey
    if r then V3.dibujarRey(floor(r.x), floor(r.y), 1, r.golpe > 0 and floor(tiempo * 30) % 2 == 0) end
    -- meteoritos
    for _, q in ipairs(V3.met) do
        if q.on then
            local cola = q.rebote and C.cian or C.naranja
            local nx, ny = -q.vx * 0.06, -q.vy * 0.06
            color(cola, 0.35); lg.circle("fill", q.x + nx * 2, q.y + ny * 2, 2)
            color(cola, 0.6); lg.circle("fill", q.x + nx, q.y + ny, 3)
            -- (antes) color(q.rebote and C.cian or {0.5, 0.35, 0.25}); lg.circle("fill", q.x, q.y, 4)
            -- (antes) color(C.amarillo, 0.8); lg.rectangle("fill", floor(q.x) - 1, floor(q.y) - 2, 2, 1)
            V3.V4.dibRoca(q)   -- (4.0) PEDAZO DE PLANETA
        end
    end
    for _, c in ipairs(V3.cris) do if c.on then V3.cristal(c.x, c.y, 1) end end
    -- rayo laser
    local L = V3.laser
    if L.t > 0 then
        local ly = L.desde or (Fab.PISO - 4)
        color(L.desde and C.rosa or C.rojo); lg.setLineWidth(2); lg.line(L.x, ly, L.x2, L.y); lg.setLineWidth(1)
        color(C.blanco); lg.line(L.x, ly, L.x2, L.y)
    end
    -- canon laser debajo de la maquina elegida
    local cx = V3.cx(save.sel)
    color(C.rojo); lg.rectangle("fill", cx - 3, Fab.PISO - 5, 6, 4)
    color(C.amarillo); lg.rectangle("fill", cx - 1, Fab.PISO - 8, 2, 3)
    -- marco rojo que parpadea
    color(C.rojo, 0.5 + 0.5 * abs(sin(tiempo * 6)))
    lg.rectangle("line", 0.5, 34.5, W - 1, 113); lg.rectangle("line", 1.5, 35.5, W - 3, 111)
    -- cuenta regresiva o vida del rey
    if d.fase == "meteoros" then
        local n = max(0, math.ceil(d.cuenta))
        local col = (n <= 10 and floor(tiempo * 4) % 2 == 0) and C.blanco or C.rojo
        local s = V3.memo("cuenta", n, V3.fCuenta)
        color(C.negro, 0.6); lg.rectangle("fill", W / 2 - textoAncho(s, 2) / 2 - 3, 36, textoAncho(s, 2) + 6, 14)
        textoCentro(s, 38, 2, col)
    end
end

-- la parte de abajo durante el DOOMSDAY: los 3 botones de defensa
function V3.info()
    local d = V3.d
    local y = 150
    color(C.panel); lg.rectangle("fill", 0, y, W, H - y)
    color(C.rojo); lg.rectangle("fill", 0, y, W, 1)
    textoCentro("!! DOOMSDAY !!  PROTEGE TUS MAQUINAS", y + 5, 1, (floor(tiempo * 4) % 2 == 0) and C.rojo or C.amarillo)
    local r = d.rey
    if d.fase == "jefe" and r then
        -- barra de vida del REY DEL FIN
        color(C.negro); lg.rectangle("fill", 10, y + 13, W - 20, 11)
        color(C.morado, 0.5); lg.rectangle("fill", 11, y + 14, W - 22, 9)
        color(C.rojo); lg.rectangle("fill", 11, y + 14, floor((W - 22) * r.hp / r.max), 9)
        textoCentro(V3.memo("cuentaRey", max(0, math.ceil(d.cuenta)), V3.fCuentaRey), y + 16, 1, C.blanco)
    else
        textoCentro("ELIGE LA MAQUINA CON < >  Y DEFIENDELA", y + 15, 1, C.blanco, 0.85)
    end
    local by = y + 30
    --[[ (antes) se hacia una funcion nueva en cada cuadro
    local function caja(x, letra, titulo, sub, puede, col)
        Dib.panel(x, by, 74, 30, puede and col or C.oscuro, C.panel2)
        Dib.boton(letra, x + 3, by + 3)
        texto(titulo, x + 13, by + 4, 1, puede and C.blanco or C.gris)
        if sub then texto(sub, x + 37 - textoAncho(sub) / 2, by + 17, 1, puede and col or C.gris) end
    end
    ]]
    V3.by = by; local caja = V3.cajaInfo   -- (3.0) la misma funcion de siempre
    caja(4, "A", "LASER", "DISPARA!", true, C.rojo)
    caja(83, "X", "ESCUDO", V3.memo("esc", d.escudos, V3.fEscudos), d.escudos > 0, C.cian)
    caja(162, "Y", "REPARAR", (d.repCd > 0) and "ESPERA..." or "LISTO", d.repCd <= 0, C.verde)
    local yp = H - 12
    color(C.negro, 0.4); lg.rectangle("fill", 0, yp - 2, W, 14)
    -- (antes) textoCentro("SI AGUANTAS: PREMIO GIGANTE!", yp + 1, 1, C.amarillo)
    V3.cristal(60, yp + 3, 1)
    texto(V3.memo("dsita", save.doomsita, V3.fDsita), 68, yp + 1, 1, C.rosa)
    texto("SI AGUANTAS: PREMIO!", W - 4 - textoAncho("SI AGUANTAS: PREMIO!"), yp + 1, 1, C.amarillo)
end

-- encima de todo: la llegada del REY DEL FIN
--[[ (antes) primera version del aviso (sin escena de cine)
function V3.encimaAntes()
    local d = V3.d
    if not d or d.fase ~= "aviso" then return end
    local fl = floor(tiempo * 6) % 2 == 0
    color(C.negro, 0.75); lg.rectangle("fill", 0, 0, W, H)
    color(C.rojo, fl and 0.35 or 0.18); lg.rectangle("fill", 0, 0, W, H)
    textoCentro("!! DOOMSDAY !!", 10, 3, fl and C.rojo or C.amarillo)
    -- el rey baja un poquito mientras habla
    local baja = floor(min(1, (3 - d.t) * 2) * 10)
    V3.dibujarRey(W / 2, 40 + baja, 3, false)
    textoCentro("HA LLEGADO EL DOOMSDAY", 172, 2, C.blanco)
    textoCentro("- EL REY DEL FIN -", 190, 1, C.morado)
    textoCentro("LLUVIA DE METEORITOS GIGANTES SOBRE TU FABRICA!", 204, 1, C.amarillo)
    textoCentro("AGUANTA " .. V3.CUENTA .. " SEGUNDOS", 214, 1, C.amarillo)
end
]]
-- (3.0) ESCENAS DE CINE: barras negras arriba y abajo, el rey hablando y la camara temblando
V3.DIALOGO = {
    aviso = {{"HA LLEGADO", "EL DOOMSDAY!"}, {"TU FABRICA", "SERA MIA!"}},
    rey = {{"NOOOO!", "VOLVERE..."}},
    huye = {{"ME VOY...", "POR AHORA!"}},
    pierde = {{"JA JA JA!", "HOY GANE YO!"}},
}
function V3.encima()
    local d = V3.d
    if not d or (d.fase ~= "aviso" and d.fase ~= "final") then return end
    local total = (d.fase == "aviso") and V3.INTRO or V3.FINAL
    local pasado = total - d.t
    local fl = floor(tiempo * 6) % 2 == 0
    color(C.negro, 0.85); lg.rectangle("fill", 0, 0, W, H)
    if d.fase == "aviso" then color(C.rojo, fl and 0.3 or 0.15); lg.rectangle("fill", 0, 0, W, H) end
    -- el rey
    local rx, ry, golpe = W / 2, 44, false
    if d.fase == "aviso" then ry = 44 + floor(min(1, pasado * 2) * 8)
    elseif d.res == "rey" then ry = 44 + floor(pasado * 20); golpe = floor(tiempo * 12) % 2 == 0; rx = rx + floor(sin(tiempo * 30) * 3)
    elseif d.res == "huye" then ry = 44 - floor(pasado * 18) end
    if d.res == "rey" then   -- humo detras del rey
        for k = 1, 4 do color(C.gris, 0.5); lg.circle("fill", rx - 75 + k * 30, ry + 60 - (tiempo * 20 + k * 7) % 40, 7) end
    end
    V3.dibujarRey(rx, ry, 3, golpe)
    -- lo que dice (texto grande)
    local lista = V3.DIALOGO[(d.fase == "aviso") and "aviso" or d.res]
    local n = min(#lista, floor(pasado / (total / #lista)) + 1)
    local l = lista[n]
    color(C.negro, 0.75); lg.rectangle("fill", 10, 150, W - 20, 44)
    color(C.azul); lg.rectangle("line", 10.5, 150.5, W - 21, 43)
    textoCentro(l[1], 156, 2, C.blanco)
    textoCentro(l[2], 174, 2, (d.res == "rey") and C.amarillo or C.rojo)
    -- barras de cine (entran desde afuera)
    local bh = floor(min(1, pasado * 3) * 30)
    color(C.negro); lg.rectangle("fill", 0, 0, W, bh); lg.rectangle("fill", 0, H - bh, W, bh)
    if bh >= 30 then
        if d.fase == "aviso" then
            textoCentro("!! DOOMSDAY !!", 8, 2, fl and C.rojo or C.amarillo)
            textoCentro("- EL REY DEL FIN -   AGUANTA " .. V3.CUENTA .. " SEGUNDOS", H - 19, 1, C.amarillo)
        else
            textoCentro("- EL REY DEL FIN -", 11, 1, C.azul)
            local fin = (d.res == "rey") and "DERROTASTE AL REY DEL FIN!" or ((d.res == "huye") and "SOBREVIVISTE AL DOOMSDAY!" or "LA FABRICA AGUANTO LO QUE PUDO...")
            textoCentro(fin, H - 19, 1, (d.res == "pierde") and C.gris or C.amarillo)
        end
    end
end

-- ---------------------------------------------------------------- se enchufa al juego
V3.escenaBase = Dib.escena
function Dib.escena() V3.escenaBase(); V3.dibujarEscena() end
V3.infoBase = Dib.info
function Dib.info() if V3.d then return V3.info() end return V3.infoBase() end
-- en las escenas de cine no salen letreros encima
V3.avisoBase = Dib.aviso
function Dib.aviso()
    if V3.d and (V3.d.fase == "aviso" or V3.d.fase == "final") then return end
    return V3.avisoBase()
end
V3.efectosBase = Dib.efectos
function Dib.efectos() V3.efectosBase(); V3.encima() end
V3.sombreroBase = Dib.sombrero
function Dib.sombrero(n, x, y)
    if n == 8 then   -- CASCO DOOMSDAY: casco morado con picos dorados como la corona del rey
        color({0.25, 0.15, 0.35}); lg.rectangle("fill", x - 1, y - 2, 10, 3)
        color(C.amarillo); lg.rectangle("fill", x, y - 4, 1, 2); lg.rectangle("fill", x + 3, y - 5, 2, 3); lg.rectangle("fill", x + 7, y - 4, 1, 2)
        color((floor(tiempo * 3) % 2 == 0) and C.rojo or C.naranja); lg.rectangle("fill", x + 3, y - 1, 2, 1)
        return
    end
    return V3.sombreroBase(n, x, y)
end
V3.ajustesBase = Menu.ajustes
--[[ (antes) la lista se armaba otra vez en cada cuadro
function Menu.ajustes()
    local ops = V3.ajustesBase()
    table.insert(ops, 5, V3.tienda())   -- despues de COLOR ROBOTS
    return ops
end
]]
-- (3.0) la lista de AJUSTES se arma una vez y solo se vuelve a armar cuando aprietas algo o sales del menu
function Menu.ajustes()
    if not V3.ajLista then
        local ops = V3.ajustesBase()
        table.insert(ops, 5, V3.tienda())   -- despues de COLOR ROBOTS
        V3.ajLista = ops
    end
    return V3.ajLista
end
V3.accionMenuBase = Menu.accion
function Menu.accion(a) V3.ajLista = nil; V3.accionMenuBase(a); V3.ajLista = nil end
V3.menuBase = Dib.menu
function Dib.menu()
    V3.menuBase()
    if G.menu.tab == Menu.AJU and not G.confirma then
        textoCentro(V3.memo("stats", save.doomsday * 1e6 + save.reyes * 1e3 + save.doomsita, V3.fStats), 186, 1, C.rojo)
    end
end

-- A, X, Y y B durante el DOOMSDAY
V3.apretarBase = Fab.apretar
function Fab.apretar() if V3.d then return V3.disparar() end return V3.apretarBase() end
V3.mejorarBase = Fab.mejorar
function Fab.mejorar(silencioso)
    if V3.d then if not silencioso then V3.ponerEscudo() end return false end
    return V3.mejorarBase(silencioso)
end
V3.robotBase = Fab.robot
function Fab.robot() if V3.d then return V3.reparar() end return V3.robotBase() end
V3.atraparBase = Caja.atrapar
function Caja.atrapar() if V3.d then return true end return V3.atraparBase() end
-- durante el DOOMSDAY no caen cajas ni hay otros eventos
V3.cajaActBase = Caja.actualizar
function Caja.actualizar(dt) if V3.d then return end return V3.cajaActBase(dt) end
-- una maquina rota no trabaja sola
V3.autoBase = Calc.automatica
function Calc.automatica(i)
    if V3.d and zonaDe(i) == V3.d.zona and V3.dano[(i - 1) % 4 + 1] > 0 then return false end
    return V3.autoBase(i)
end

-- (3.0) FIESTA ROBOT (evento nuevo) y BONO DE ROBOTS (mejora nueva)
Caja.EVENTOS[#Caja.EVENTOS + 1] = {id = "fiesta", t = 20, n = "FIESTA ROBOT!", d = "TODO GANA x3 MIENTRAS LOS ROBOTS BAILAN", col = C.morado}
V3.eventoBase = Caja.evento
function Caja.evento(id)
    V3.eventoBase(id)
    if G.evento and G.evento.id == "fiesta" then save.fiestas = save.fiestas + 1 end
end
V3.multBase = Calc.mult
function Calc.mult()
    local m = V3.multBase()
    if (save.mej.bono or 0) > 0 then m = m * (1 + 0.01 * save.mej.bono * Calc.robots()) end
    if G.evento and G.evento.id == "fiesta" then m = m * 3 end
    if save.doomCompras >= 2 then m = m * 1.1 end   -- ESTATUA DEL REY
    return m
end

-- logros nuevos
V3.logroBase = Logro.revisar
function Logro.revisar()
    V3.logroBase()
    if save.doomsday >= 1 then Logro.dar("doom1") end
    if save.doomsday >= 3 then Logro.dar("doom3") end
    if save.fiestas >= 1 then Logro.dar("fiesta") end
    if save.reyes >= 1 then Logro.dar("rey") end
end

-- el CASCO DOOMSDAY solo se puede elegir si sobreviviste a un DOOMSDAY
function Menu.siguiente(lista, actual)
    local n = Calc.logros()
    for k = 1, #lista do
        local j = (actual + k - 1) % #lista + 1
        if lista[j].logros <= n and not (lista[j].doom and save.doomsday <= 0) then return j end
    end
    return actual
end
V3.modaBase = Menu.cambiarModa
function Menu.cambiarModa(lista, actual, que)
    local sig = lista[actual % #lista + 1]
    if sig.doom and save.doomsday <= 0 then avisar("SOBREVIVE A UN DOOMSDAY PARA EL " .. sig.n, C.rojo, 2) end
    return V3.modaBase(lista, actual, que)
end

-- QUE HAY DE NUEVO? (lo de la version 3 va arriba)
V3.NUEVO = {
    {v = 3, col = C.rojo,     t = "!! DOOMSDAY !!",           d = "A VECES CAE UNA LLUVIA DE METEORITOS GIGANTES. A LASER, X ESCUDO, Y REPARAR", i = function(x, y) icono("meteoro", x - 3, y - 3, 1, C.naranja) end},
    {v = 3, col = C.azul,     t = "EL REY DEL FIN",           d = "EL JEFE DEL DOOMSDAY, CON TRAJE AZUL. DERROTALO CON LASER Y ESCUDOS: PREMIO DOBLE!", i = function(x, y) V3.dibujarRey(x, y - 5, 0.4, false) end},
    {v = 3, col = C.rosa,     t = "DOOMSITA",                 d = "CRISTAL DEL DOOMSDAY. COMPRA LA TORRETA DOOMSDAY Y LA ESTATUA DEL REY EN AJUSTES", i = function(x, y) V3.cristal(x, y, 1.4) end},
    {v = 3, col = C.amarillo, t = "CASCO Y TROFEO DOOMSDAY",  d = "SOBREVIVE AL DOOMSDAY Y GANA UN CASCO PARA TUS ROBOTS Y UN TROFEO", i = function(x, y) icono("sol", x - 3, y - 3, 1, C.amarillo) end},
    {v = 3, col = C.rosa,     t = "FIESTA ROBOT",             d = "UN EVENTO NUEVO: TODO GANA x3 Y CAEN PAPELITOS DE COLORES", i = function(x, y) icono("corazon", x - 3, y - 3, 1, C.rosa) end},
    {v = 3, col = C.verde,    t = "BONO DE ROBOTS",           d = "MEJORA NUEVA: CADA ROBOT CONTRATADO TE DA MAS DINERO", i = function(x, y) icono("robotito", x - 3, y - 3, 1, C.verde, C.azul) end},
    {v = 3, col = C.cian,     t = "ESCUDO ESTELAR",           d = "INVENTO NUEVO: MAS ESCUDOS Y QUE DURAN MAS EN EL DOOMSDAY", i = function(x, y) icono("atomo", x - 3, y - 3, 1, C.cian, C.rosa) end},
    {v = 3, col = C.naranja,  t = "COLOR LAVA Y 4 LOGROS",    d = "UN COLOR NUEVO PARA LOS ROBOTS Y 4 LOGROS NUEVOS (AHORA HAY " .. #LOGROS .. ")", i = function(x, y) icono("galaxia", x - 3, y - 3, 1, C.naranja) end},
}
for k = #V3.NUEVO, 1, -1 do table.insert(NV.LISTA, 1, V3.NUEVO[k]) end

-- =====================================================================
-- (3.0) MAS COSAS: COMETA DORADO, GATO ROBOT, ESTRELLAS FUGACES, AUDIFONOS, color MENTA
-- y calculos que se guardan por cuadro (mas rapido en la consola)
-- =====================================================================
-- el multiplicador y el dinero por segundo se calculan una vez por cuadro (antes: muchas veces)
V3.multCacheBase = Calc.mult
V3.mc = {t = -1, v = 1}
function Calc.mult()
    local c = V3.mc
    if c.t ~= tiempo then c.t = tiempo; c.v = V3.multCacheBase() end
    return c.v
end
V3.psBase = Calc.porSegundo
V3.pc = {t = -1, v = 0, t2 = -1, v2 = 0}
function Calc.porSegundo(sinTurbo)
    local c = V3.pc
    if sinTurbo then
        if c.t2 ~= tiempo then c.t2 = tiempo; c.v2 = V3.psBase(true) end
        return c.v2
    end
    if c.t ~= tiempo then c.t = tiempo; c.v = V3.psBase() end
    return c.v
end

-- COMETA DORADO: cruza el cielo de vez en cuando. Si lo atrapas con B: tornillos y dinero
V3.cometa = nil
V3.cometaEn = 120 + rnd() * 120
function V3.soltarCometa()
    V3.cometa = {x = W + 10, y = 44, t = 9}
    sonar(SFX.evento)
    avisar("UN COMETA DORADO! ATRAPALO CON B!", C.amarillo, 2.5)
end
function V3.actualizarCometa(dt)
    local c = V3.cometa
    if not c then
        if V3.d or G.caja then return end
        V3.cometaEn = V3.cometaEn - dt
        if V3.cometaEn <= 0 then V3.cometaEn = 180 + rnd() * 180; V3.soltarCometa() end
        return
    end
    c.t = c.t - dt
    c.x = c.x - (W + 30) / 9 * dt
    c.y = 50 + sin(c.t * 2) * 5
    if c.t <= 0 then V3.cometa = nil end
end
V3.atraparCometaBase = Caja.atrapar
function Caja.atrapar()
    local c = V3.cometa
    if c and not V3.d then
        V3.cometa = nil
        local premio = max(500, Calc.porSegundo(true) * 90)
        ganar(premio)
        save.tornillos = save.tornillos + 2
        save.cometas = save.cometas + 1
        sonar(SFX.logro); G.flash = 0.3
        chispas(c.x, c.y, C.amarillo, 30, 70)
        avisar("ATRAPASTE EL COMETA! +2 TORNILLOS DORADOS Y " .. dinero(premio), C.amarillo, 3)
        return true
    end
    return V3.atraparCometaBase()
end

-- GATO ROBOT (invento): camina por la fabrica y cada rato encuentra un regalo
V3.gato = {x = 30, dir = 1, regalo = 50, salta = 0}
function V3.actualizarGato(dt)
    local n = save.inv.gato or 0
    if n <= 0 then return end
    local g = V3.gato
    g.x = g.x + g.dir * 14 * dt
    if g.x > W - 26 then g.dir = -1 elseif g.x < 6 then g.dir = 1 end
    g.salta = max(0, g.salta - dt)
    g.regalo = g.regalo - dt
    if g.regalo <= 0 and not V3.d then
        g.regalo = 60 - n * 10
        g.salta = 0.6
        local premio = max(100, Calc.porSegundo(true) * (10 + 10 * n))
        ganar(premio)
        flotar("+" .. dinero(premio), g.x - 10, Fab.PISO - 6, C.rosa)
        chispas(g.x + 4, Fab.PISO + 2, C.rosa, 10, 30)
        sonar(SFX.moneda)
    end
end
function V3.dibujarGato()
    if (save.inv.gato or 0) <= 0 then return end
    local g = V3.gato
    local x, y = floor(g.x), Fab.CINTA - 4 - floor(g.salta > 0 and sin(g.salta * 10) * 3 or 0)
    local f = (floor(tiempo * 8) % 2 == 0)
    color(C.gris); lg.rectangle("fill", x, y, 8, 4)                      -- cuerpo
    local cx = (g.dir > 0) and x + 6 or x - 2
    lg.rectangle("fill", cx, y - 3, 4, 4)                                 -- cabeza
    lg.rectangle("fill", cx, y - 4, 1, 1); lg.rectangle("fill", cx + 3, y - 4, 1, 1)   -- orejas
    color(C.cian); lg.rectangle("fill", cx + 1, y - 2, 1, 1); lg.rectangle("fill", cx + 2, y - 2, 1, 1)   -- ojitos
    color(C.oscuro)
    lg.rectangle("fill", x + (f and 1 or 2), y + 4, 1, 1); lg.rectangle("fill", x + (f and 6 or 5), y + 4, 1, 1)  -- patitas
    local cola = (g.dir > 0) and x - 2 or x + 8
    color(C.gris); lg.rectangle("fill", cola, y - 2 + (f and 0 or 1), 2, 1)
    color(C.rosa); lg.rectangle("fill", cola + ((g.dir > 0) and 0 or 1), y - 3 + (f and 0 or 1), 1, 1)
end

-- ESTRELLAS FUGACES en las ventanas (sin tablas nuevas)
function V3.dibujarFugaces()
    for k = 0, 2 do
        local t = (tiempo * 0.35 + k * 0.41) % 3
        if t < 0.6 then
            local wx = 12 + k * 78
            local px = wx + 55 - t * 80
            local py = 42 + t * 25 + k * 2
            if px > wx and px < wx + 60 then
                lg.setColor(1, 1, 1, 1 - t); lg.rectangle("fill", floor(px), floor(py), 1, 1)
                lg.setColor(1, 1, 0.7, 0.5 * (1 - t)); lg.rectangle("fill", floor(px) + 1, floor(py) - 1, 3, 1)
            end
        end
    end
end

V3.escena2Base = Dib.escena
function Dib.escena()
    V3.escena2Base()
    V3.dibujarFugaces()
    V3.dibujarGato()
    local c = V3.cometa
    if c then
        local cx, cy = floor(c.x), floor(c.y)
        for k = 1, 4 do color(C.amarillo, 0.5 - k * 0.1); lg.rectangle("fill", cx + k * 4, cy - 1, 4, 3) end
        color(C.naranja); lg.circle("fill", cx, cy, 4)
        color(C.amarillo); lg.circle("fill", cx, cy, 3)
        color(C.blanco); lg.rectangle("fill", cx - 1, cy - 2, 1, 1)
        if floor(tiempo * 4) % 2 == 0 then Dib.boton("B", cx - 4, cy + 7) end
    end
end
V3.pie2Base = Dib.pie
function Dib.pie()
    if V3.cometa and not G.caja then
        local y = H - 12
        color(C.negro, 0.4); lg.rectangle("fill", 0, y - 2, W, 14)
        textoCentro("UN COMETA DORADO! APRIETA B", y + 1, 1, (floor(tiempo * 4) % 2 == 0) and C.amarillo or C.blanco)
        return
    end
    return V3.pie2Base()
end
V3.sombrero2Base = Dib.sombrero
function Dib.sombrero(n, x, y)
    if n == 9 then   -- AUDIFONOS
        color(C.gris); lg.rectangle("fill", x, y - 2, 8, 1); lg.rectangle("fill", x - 1, y - 1, 1, 1); lg.rectangle("fill", x + 8, y - 1, 1, 1)
        color(C.rosa); lg.rectangle("fill", x - 2, y, 2, 3); lg.rectangle("fill", x + 8, y, 2, 3)
        return
    end
    return V3.sombrero2Base(n, x, y)
end
V3.logro2Base = Logro.revisar
function Logro.revisar()
    V3.logro2Base()
    if save.cometas >= 1 then Logro.dar("cometa") end
    if (save.inv.gato or 0) >= 1 then Logro.dar("miau") end
end
-- el cometa y el gato van en el update del juego
V3.act2Base = V3.actualizar
function V3.actualizar(dt)
    V3.act2Base(dt)
    V3.actualizarCometa(dt)
    V3.actualizarGato(dt)
end
-- novedades (van arriba)
V3.NUEVO2 = {
    {v = 3, col = C.amarillo, t = "COMETA DORADO",            d = "A VECES CRUZA EL CIELO. ATRAPALO CON B: TORNILLOS DORADOS Y DINERO", i = function(x, y) color(C.amarillo); lg.circle("fill", x, y, 3) end},
    {v = 3, col = C.rosa,     t = "GATO ROBOT",               d = "INVENTO NUEVO: UN GATITO QUE PASEA POR LA FABRICA Y TE TRAE REGALOS", i = function(x, y) color(C.gris); lg.rectangle("fill", x - 4, y - 1, 8, 4); lg.rectangle("fill", x + 1, y - 4, 4, 4) end},
    {v = 3, col = C.cian,     t = "AUDIFONOS, MENTA Y MAS",   d = "SOMBRERO AUDIFONOS, COLOR MENTA, ESTRELLAS FUGACES Y 2 LOGROS NUEVOS", i = function(x, y) color(C.rosa); lg.rectangle("fill", x - 4, y - 1, 2, 3); lg.rectangle("fill", x + 2, y - 1, 2, 3) end},
}
for k = #V3.NUEVO2, 1, -1 do table.insert(NV.LISTA, 3, V3.NUEVO2[k]) end
-- el texto de logros de la lista de novedades
for _, it in ipairs(NV.LISTA) do
    if it.t == "COLOR LAVA Y 4 LOGROS" then it.d = "UN COLOR NUEVO PARA LOS ROBOTS Y LOGROS NUEVOS (AHORA HAY " .. #LOGROS .. ")" end
end

-- para probar: V3.forzar() empieza el DOOMSDAY ya mismo
function V3.forzar() V3.empezar() end

-- =====================================================================
-- ENTRADA (cruceta, botones y teclado)
-- =====================================================================
local function entrarAlJuego()
    G.estado = "juego"
    G.tienePartida = true
    sonar(SFX.compra)
    gananciaFuera()
end

local function accion(a)
    if G.nuevo then return NV.accion(a) end
    if G.popup then
        if a == "a" or a == "b" or a == "start" or a == "atras" then G.popup = nil; sonar(SFX.menu) end
        return
    end
    if G.estado == "titulo" then
        -- (antes) if a == "a" or a == "start" then entrarAlJuego() end
        if a == "arriba" or a == "abajo" then MENU3.selT = (MENU3.selT == 2) and 1 or 2; sonar(SFX.menu)   -- (logros) 2 opciones
        elseif a == "a" and MENU3.selT == 2 and V3.LG then V3.LG.pantalla()                              -- (logros) la pantalla de LOGROS
        elseif a == "a" or a == "start" then entrarAlJuego() end
        return
    end
    if G.estado == "menu" then return Menu.accion(a) end
    -- en la estacion
    if a == "izq" then save.sel = (save.sel - 2) % 4 + 1; sonar(SFX.menu)
    elseif a == "der" then save.sel = save.sel % 4 + 1; sonar(SFX.menu)
    elseif a == "arriba" or a == "l1" then
        if save.zona > 1 then save.zona = save.zona - 1; G.cinta = {}; sonar(SFX.menu) end
    elseif a == "abajo" or a == "r1" then
        if save.zona < #ZONAS and save.zona <= save.zonas then save.zona = save.zona + 1; G.cinta = {}; sonar(SFX.menu) end
    elseif a == "a" then Fab.apretar()
    elseif a == "x" then Fab.mejorar()
    elseif a == "y" then Fab.robot()
    elseif a == "b" then
        if not Caja.atrapar() then sonar(SFX.menu); avisar("NO HAY CAJAS. CUANDO CAIGA UNA, APRIETA B!", C.gris, 1.5) end
    elseif a == "start" or a == "atras" then G.estado = "menu"; G.menu.sel = 1; G.menu.s = 0; sonar(SFX.menu)
    end
end

-- FILTRO DE ECO: en la consola cada boton llega dos veces (como control y como tecla por el .gptk).
-- Si el mismo boton llega por la otra via en menos de 0.12 s, es el eco y se ignora.
local ECO = {t = {}, via = {}}
local TECLA = {z = "a", space = "a", x = "b", backspace = "b", c = "x", v = "y", q = "l1", e = "r1",
    ["return"] = "start", kpenter = "start", escape = "atras",
    up = "arriba", w = "arriba", down = "abajo", s = "abajo", left = "izq", a = "izq", right = "der", d = "der"}
local BOTON = {a = "a", b = "b", x = "x", y = "y", leftshoulder = "l1", rightshoulder = "r1", start = "start",
    dpup = "arriba", dpdown = "abajo", dpleft = "izq", dpright = "der"}
local function esEco(id, via)
    local ahora = love.timer.getTime()
    local t = ECO.t[id]
    if t and ECO.via[id] ~= via and ahora - t < 0.12 then ECO.t[id] = nil; return true end
    ECO.t[id] = ahora; ECO.via[id] = via
    return false
end
local function selectApretado()
    for _, js in ipairs(love.joystick.getJoysticks()) do
        if js:isGamepad() and js:isGamepadDown("back") then return true end
    end
    return false
end

-- mantener apretado: direcciones en menus y X (mejorar) repiten solas
local REP = {id = nil, t = 0, n = 0}
local function apretado(id)
    local kb = love.keyboard.isDown
    if id == "arriba" and kb("up", "w") then return true end
    if id == "abajo" and kb("down", "s") then return true end
    if id == "x" and kb("c") then return true end
    for _, js in ipairs(love.joystick.getJoysticks()) do
        if js:isGamepad() then
            if id == "arriba" and (js:isGamepadDown("dpup") or js:getGamepadAxis("lefty") < -0.6) then return true end
            if id == "abajo" and (js:isGamepadDown("dpdown") or js:getGamepadAxis("lefty") > 0.6) then return true end
            if id == "x" and js:isGamepadDown("x") then return true end
        end
    end
    return false
end
local function repetir(dt)
    if not REP.id then return end
    if not apretado(REP.id) then REP.id = nil; return end
    REP.t = REP.t - dt
    if REP.t <= 0 then
        REP.n = REP.n + 1
        REP.t = (REP.n > 12) and 0.04 or 0.09
        if REP.id == "x" then
            if G.estado == "juego" and not G.nuevo and not G.popup then
                if not Fab.mejorar(true) then REP.id = nil end
            end
        elseif G.estado == "menu" or G.nuevo then
            accion(REP.id)
        end
    end
end
local function empezarRepetir(id)
    if id == "x" or id == "arriba" or id == "abajo" then REP.id = id; REP.t = 0.4; REP.n = 0 end
end

function love.keypressed(k)
    if k == "f11" then love.window.setFullscreen(not love.window.getFullscreen()); return end
    local id = TECLA[k]
    if not id then return end
    if k == "escape" and selectApretado() then return end   -- la ESC que manda SELECT es para el menu rapido
    if esEco(id, "tecla") then return end
    accion(id)
    empezarRepetir(id)
end

function love.gamepadpressed(js, b)
    if b == "start" and js:isGamepadDown("back") then guardar(); love.event.quit(); return end
    local id = BOTON[b]
    if not id then return end
    if esEco(id, "control") then return end
    accion(id)
    empezarRepetir(id)
end

-- el stick tambien sirve como cruceta
local STICK = {x = 0, y = 0}
function love.gamepadaxis(js, eje, v)
    if eje == "leftx" then
        local d = (v < -0.6) and -1 or ((v > 0.6) and 1 or 0)
        if d ~= STICK.x then STICK.x = d; if d ~= 0 then local id = d < 0 and "izq" or "der"; if not esEco(id, "control") then accion(id) end end end
    elseif eje == "lefty" then
        local d = (v < -0.6) and -1 or ((v > 0.6) and 1 or 0)
        if d ~= STICK.y then STICK.y = d; if d ~= 0 then local id = d < 0 and "arriba" or "abajo"; if not esEco(id, "control") then accion(id); empezarRepetir(id) end end end
    end
end

-- =====================================================================
-- LOVE
-- =====================================================================
function love.load()
    lg.setDefaultFilter("nearest", "nearest")
    lg.setLineStyle("rough")
    love.mouse.setVisible(false)
    canvas = lg.newCanvas(W, H)
    crearFuente()
    crearEstrellas()
    cargarSonidos()
    cargarMusica()
    G.tienePartida = cargarGuardado()
    Caja.siguiente()
    G.cajaEn = 25   -- la primera caja llega pronto
    ponerMusica()
    love.resize(lg.getDimensions())
end

function love.resize(w, h)
    escala = min(w / W, h / H)
    if escala >= 1 then escala = max(1, floor(escala)) end   -- numeros enteros: pixeles parejos (720 = 3 x 240)
    offX = floor((w - W * escala) / 2)
    offY = floor((h - H * escala) / 2)
end

function love.update(dt)
    dt = min(dt, 1 / 15)
    tiempo = tiempo + dt
    repetir(dt)
    if G.estado ~= "titulo" then save.jugado = save.jugado + dt end
    -- la estacion trabaja aunque estes en el menu
    if G.estado == "juego" or G.estado == "menu" then
        Fab.actualizar(dt)
        if G.estado == "juego" and not G.popup then Caja.actualizar(dt) end
    end
    for k = #G.parts, 1, -1 do
        local p = G.parts[k]
        p.t = p.t - dt
        if p.t <= 0 then table.remove(G.parts, k)
        else p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt; p.vy = p.vy + 80 * dt end
    end
    for k = #G.flot, 1, -1 do
        local f = G.flot[k]
        f.t = f.t - dt; f.y = f.y - 14 * dt
        if f.t <= 0 then table.remove(G.flot, k) end
    end
    if G.aviso then G.aviso.t = G.aviso.t - dt; if G.aviso.t <= 0 then G.aviso = nil end end
    G.flash = max(0, G.flash - dt)
    G.temblor = max(0, G.temblor - dt)
    -- logros
    G.revisarT = G.revisarT - dt
    -- (antes) if G.revisarT <= 0 and G.estado ~= "titulo" then G.revisarT = 0.5; Logro.revisar() end
    if G.revisarT <= 0 and G.estado ~= "titulo" then
        G.revisarT = 0.5; Logro.revisar()
        if #save.enc < 3 then Enc.llenar() end   -- (version 2) siempre 3 encargos
    end
    if G.logroVer then
        G.logroVer.t = G.logroVer.t - dt
        if G.logroVer.t <= 0 then G.logroVer = nil end
    elseif #G.logroCola > 0 then
        G.logroVer = {i = table.remove(G.logroCola, 1), t = 3}
        sonar(SFX.logro)
        chispas(W / 2, H - 60, C.amarillo, 25, 60)
    end
    -- guardado automatico
    if G.estado ~= "titulo" then
        G.guardarT = G.guardarT - dt
        if G.guardarT <= 0 then G.guardarT = 20; guardar() end
    end
    -- QUE HAY DE NUEVO sale solo en el titulo la primera vez
    if G.estado == "titulo" and not NV.revisado then
        NV.revisado = true
        if (save.novedad or 0) < NV.VER then NV.abrir() end
    end
end

function love.draw()
    lg.setCanvas(canvas)
    lg.clear(C.fondo[1], C.fondo[2], C.fondo[3], 1)
    lg.push()
    if G.temblor > 0 then lg.translate(floor(sin(tiempo * 70) * 2), floor(cos(tiempo * 60) * 2)) end
    if G.estado == "titulo" then
        Dib.titulo()
    else
        Dib.escena()
        Dib.hud()
        Dib.info()
        Dib.efectos()
        if G.estado == "menu" then Dib.menu() end
    end
    lg.pop()
    if G.flash > 0 then lg.setColor(1, 1, 1, min(0.7, G.flash)); lg.rectangle("fill", 0, 0, W, H) end
    if G.estado ~= "titulo" then Dib.aviso() end
    if G.popup then Dib.popup() end
    if G.nuevo then Dib.nuevo() end
    lg.setCanvas()
    lg.clear(0, 0, 0, 1)
    lg.setColor(1, 1, 1, 1)
    lg.draw(canvas, offX, offY, 0, escala, escala)
end

function love.quit()
    if save then guardar() end
end

-- (3.0) el DOOMSDAY avanza solo mientras juegas (en el menu o con una ventana abierta se pausa)
V3.updateBase = love.update
function love.update(dt)
    V3.updateBase(dt)
    if G.estado == "juego" and not G.popup and not G.nuevo then V3.actualizar(min(dt, 1 / 15)) else V3.actualizarCris(dt) end
    if G.estado ~= "menu" then V3.ajLista = nil end   -- (3.0) al volver al menu se arma la lista otra vez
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
-- ---- lo de este juego (Robofabrica Estelar) ----
DMus.TONO, DMus.PULSO = -2, 0.45
DMus.BPM_DOOM, DMus.BPM_JEFE = 154, 176
DMus.ORDEN_DOOM, DMus.ORDEN_JEFE = {1, 3, 4, 2}, {1, 2, 4, 3}
DMus.CAMBIOS_DOOM, DMus.CAMBIOS_JEFE = {}, {}
-- el Doomsday vive en V3.d: fases "aviso" y "meteoros"; EL REY DEL FIN pelea en la fase "jefe".
-- La escena "final" sigue con la del jefe solo si ese Doomsday ya tuvo al rey
-- (si se rompen todas las maquinas antes, el final es sin rey).
function DMus.quiere()
    local d = V3 and V3.d
    if not d then return nil end
    if d.fase == "jefe" then DMus.conRey = d; return DMus.jefe end
    if d.fase == "final" and DMus.conRey == d then return DMus.jefe end
    return DMus.doom
end
-- la musica de siempre es MUSICA.src (una sola cancion)
function DMus.normal() return MUSICA.src end
-- AJUSTES: MUSICA SI / NO
function DMus.ajuste() return (save and save.musica) and 1 or 0 end
-- en el menu de la partida (START) el Doomsday se congela; en la pantalla de titulo se sale
function DMus.pausado()
    if G.estado == "menu" or (G.estado == "juego" and (G.popup or G.nuevo)) then return "pausa" end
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
--   La pared (paneles de metal, uniones, remaches, rejillas y franja de peligro), el piso
--   (placas con relieve) se hornean UNA vez por zona en una ImageData (la primera vez que
--   se ve esa zona) y luego es un solo dibujo por cuadro. Las maquinas llevan una calcomania
--   de metal (blanco y negro con transparencia, hecha al cargar) y los robots brillo y sombra.
--   Todo vive en V3.TEX (asi no se pasa el limite de locales de Lua).
-- =====================================================================
V3.TEX = {zonas = {}}
-- un numero fijo por lugar (no parpadea ni hace diagonales repetidas)
function V3.TEX.hash(c, r) return (c * 92821 + r * 68917 + (c * r) % 13 * 7919) % 997 end
V3.TEX.Y0, V3.TEX.Y1 = 34, 148
V3.TEX.SEAMS = {[3] = true, [81] = true, [159] = true, [237] = true}   -- uniones entre las ventanas
V3.TEX.MEDIAS = {[42] = true, [120] = true, [198] = true}              -- uniones de abajo (entre las maquinas)
function V3.TEX.pixelPared(x, y)
    local T = V3.TEX
    local f = 0.86 + 0.2 * (y - 34) / 88          -- arriba mas oscuro (la sombra del techo)
    local h = T.hash(x, y)
    if h % 23 == 0 then f = f * 1.1 elseif h % 29 == 0 then f = f * 0.88 end   -- motitas
    local seam = T.SEAMS[x] or (T.MEDIAS[x] and y >= 70)
    local seam1 = T.SEAMS[x - 1] or (T.MEDIAS[x - 1] and y >= 70)
    if seam then f = f * 0.55 elseif seam1 then f = f * 1.2 end
    if y == 94 then f = f * 0.6 elseif y == 95 then f = f * 1.18 end            -- union de en medio
    -- remaches junto a las uniones
    local rv = (y - 37) % 12
    for s, _ in pairs(T.SEAMS) do
        if x == s - 3 or x == s + 3 then
            if rv == 0 then f = f * 1.4 elseif rv == 1 then f = f * 0.72 end
        end
    end
    -- manchas que escurren de los remaches
    if y > 70 and y < 114 and T.hash(x, 7) % 41 == 0 then f = f * (0.9 + 0.04 * ((y % 5) / 4)) end
    -- rejillas de ventilacion (en algunos paneles, con semilla fija)
    for k = 0, 2 do
        local px = 3 + k * 78 + 46
        if x >= px and x <= px + 22 and y >= 100 and y <= 109 then
            if x == px or x == px + 22 or y == 100 or y == 109 then f = f * 0.7
            elseif y % 2 == 0 then f = f * 0.5 else f = f * 1.15 end
        end
    end
    return f
end
function V3.TEX.pintar(z)
    local T = V3.TEX
    local Z = ZONAS[z]
    local pa, pi, zc = Z.pared, Z.piso, Z.col
    local id = love.image.newImageData(W, T.Y1 - T.Y0)
    for y = T.Y0, T.Y1 - 1 do
        for x = 0, W - 1 do
            local r, g, b
            if y < Fab.PISO then
                if y >= 115 and y <= 120 then   -- franja de peligro al pie de la pared
                    if y == 115 then r, g, b = pa[1] * 1.3, pa[2] * 1.3, pa[3] * 1.3
                    elseif floor((x + y) / 3) % 2 == 0 then r, g, b = pa[1] + (zc[1] - pa[1]) * 0.35, pa[2] + (zc[2] - pa[2]) * 0.35, pa[3] + (zc[3] - pa[3]) * 0.35
                    else r, g, b = pa[1] * 0.6, pa[2] * 0.6, pa[3] * 0.6 end
                    if y == 120 then r, g, b = r * 0.7, g * 0.7, b * 0.7 end
                else
                    local f = T.pixelPared(x, y)
                    r, g, b = pa[1] * f, pa[2] * f, pa[3] * f
                end
            else
                local f = 1.05 - 0.15 * (y - Fab.PISO) / 26   -- el frente del piso mas oscuro
                if y == Fab.PISO then f = 1.3 end
                local sx = (x + 6) % 24
                if sx == 0 then f = f * 0.6 elseif sx == 1 then f = f * 1.15 end      -- placas
                if y == 139 then f = f * 0.6 elseif y == 140 then f = f * 1.12 end
                -- relieve de diamantitos: luz arriba a la izquierda y sombra a la derecha
                local mx, my = x % 4, y % 4
                if (mx == 1 and my == 1) or (mx == 3 and my == 3) then f = f * 1.2
                elseif (mx == 2 and my == 1) or (mx == 0 and my == 3) then f = f * 0.8 end
                if T.hash(x, y) % 19 == 0 then f = f * 0.88 end                       -- rayones
                r, g, b = pi[1] * f, pi[2] * f, pi[3] * f
            end
            id:setPixel(x, y - T.Y0, min(1, r), min(1, g), min(1, b), 1)
        end
    end
    local img = lg.newImage(id)
    img:setFilter("nearest", "nearest")
    T.zonas[z] = img
    return img
end
function V3.TEX.pared(z)
    local T = V3.TEX
    local img = T.zonas[z] or T.pintar(z)
    lg.setColor(1, 1, 1, 1)
    lg.draw(img, T.qPared, 0, T.Y0)
end
function V3.TEX.piso(z)
    local T = V3.TEX
    local img = T.zonas[z] or T.pintar(z)
    lg.setColor(1, 1, 1, 1)
    lg.draw(img, T.qPiso, 0, Fab.PISO)
end
V3.TEX.qPared = lg.newQuad(0, 0, W, Fab.PISO - V3.TEX.Y0, W, V3.TEX.Y1 - V3.TEX.Y0)
V3.TEX.qPiso = lg.newQuad(0, Fab.PISO - V3.TEX.Y0, W, V3.TEX.Y1 - Fab.PISO, W, V3.TEX.Y1 - V3.TEX.Y0)
-- la calcomania de metal de las maquinas (4 formas, una por maquina de la zona)
V3.TEX.maq = {}
for m = 1, 4 do
    local id = love.image.newImageData(44, 40)
    for py = 0, 39 do
        for px = 0, 43 do
            local v, a = 1, 0           -- v: 1 blanco (luz) o 0 negro (sombra); a: cuanto se nota
            local h = V3.TEX.hash(px + m * 50, py)
            if px <= 1 then v, a = 1, 0.14                 -- luz del lado izquierdo
            elseif px >= 42 then v, a = 0, 0.28            -- sombra del lado derecho
            elseif py == 3 then v, a = 0, 0.18             -- bisel bajo la orilla de arriba
            elseif py == 27 then v, a = 0, 0.3             -- union de en medio
            elseif py == 28 then v, a = 1, 0.1
            elseif (px == 6 or px == 37) and py >= 4 and py <= 26 then v, a = 0, 0.22   -- uniones de los lados
            elseif (px == 7 or px == 38) and py >= 4 and py <= 26 then v, a = 1, 0.08
            elseif py >= 32 and py <= 35 then v, a = 0, 0.05 * (py - 31)               -- se oscurece abajo
            elseif h % 17 == 0 then v, a = 1, 0.08
            elseif h % 13 == 0 then v, a = 0, 0.1 end
            -- rejilla de un lado (izquierda o derecha segun la maquina)
            local rx = (m % 2 == 0) and 2 or 39
            if px >= rx and px <= rx + 2 and py >= 10 and py <= 22 and py % 2 == 0 then v, a = 0, 0.32 end
            -- un rayon diagonal con semilla fija
            local sx, sy = 8 + (m * 7) % 20, 29 + m % 3
            if py == sy and px >= sx and px <= sx + 3 then v, a = 1, 0.16 end
            id:setPixel(px, py, v, v, v, a)
        end
    end
    V3.TEX.maq[m] = lg.newImage(id)
    V3.TEX.maq[m]:setFilter("nearest", "nearest")
end
function V3.TEX.maquina(x, top, m)
    lg.setColor(1, 1, 1, 1)
    lg.draw(V3.TEX.maq[m] or V3.TEX.maq[1], x, top)
end
-- el robot: brillo arriba a la izquierda, sombra a la derecha y un remache (4 cuadritos)
function V3.TEX.robot(x, y)
    lg.setColor(1, 1, 1, 0.35); lg.rectangle("fill", x, y + 2, 4, 1); lg.rectangle("fill", x, y + 3, 1, 2)
    lg.setColor(0, 0, 0, 0.3); lg.rectangle("fill", x + 7, y + 3, 1, 4); lg.rectangle("fill", x + 6, y + 7, 1, 4)
end
-- (texturas) fin

-- =====================================================================
-- (logros) (idea de Maximo) LOGROS: GANA PUNTOS MAXIMOT
--   El modulo comun es logros.lua (el mismo en todos los juegos). Los 44 LOGROS viejos
--   siguen igual (cada uno +5% de dinero, sombreros y colores) y los importantes ahora tambien
--   dan su logro nuevo con su cartel (sin el aviso viejo, para que no salgan dos).
--   Todo vive en V3.LG y V3.LGX (asi no se pasa el limite de locales de Lua).
-- =====================================================================
V3.LGX = {}
V3.LGX.LISTA = {
    -- fabricar y apretar
    {id = "primera_tuerca", nombre = "PRIMERA TUERCA",     txt = "FABRICA TU PRIMERA COSA",         pts = 10,  viejo = "uno"},
    {id = "dedo_veloz",     nombre = "DEDO VELOZ",         txt = "APRIETA A 100 VECES",             pts = 10,  viejo = "toques"},
    {id = "dedo_acero",     nombre = "DEDO DE ACERO",      txt = "APRIETA A 1000 VECES",            pts = 25,  viejo = "toq1k"},
    -- robots
    {id = "primer_robot",   nombre = "PRIMER ROBOT",       txt = "CONTRATA UN ROBOT",               pts = 10,  viejo = "robot1"},
    {id = "robots_10",      nombre = "EQUIPO DE ROBOTS",   txt = "TEN 10 ROBOTS TRABAJANDO",        pts = 25,  viejo = "rob10", meta = 10},
    {id = "robots_40",      nombre = "TODOS LOS ROBOTS",   txt = "TEN LOS 40 ROBOTS",               pts = 100, viejo = "rob40", meta = 40},
    {id = "moda",           nombre = "ROBOT A LA MODA",    txt = "PONLE SOMBRERO A TUS ROBOTS",     pts = 10,  viejo = "moda"},
    -- dinero
    {id = "mil",            nombre = "MIL MONEDAS",        txt = "GANA $1K EN TOTAL",               pts = 10,  viejo = "mil"},
    {id = "millon",         nombre = "MILLONARIO",         txt = "GANA $1M EN TOTAL",               pts = 25,  viejo = "millon"},
    {id = "billon",         nombre = "BILLONARIO ESTELAR", txt = "GANA $1B EN TOTAL",               pts = 50,  viejo = "billon"},
    {id = "trillon",        nombre = "TRILLONARIO",        txt = "GANA $1T EN TOTAL",               pts = 100, viejo = "trillon"},
    -- zonas y maquinas
    {id = "zona_chips",     nombre = "ESTACION GRANDE",    txt = "ABRE LA FABRICA DE CHIPS",        pts = 10,  viejo = "zona2"},
    {id = "zona_nucleo",    nombre = "CORAZON GALACTICO",  txt = "ABRE EL NUCLEO ESTELAR",          pts = 25,  viejo = "zona6"},
    {id = "zona_portal",    nombre = "VIAJERO CUANTICO",   txt = "ABRE EL PORTAL CUANTICO",         pts = 100, viejo = "zona10"},
    {id = "nivel_25",       nombre = "MAQUINA FUERTE",     txt = "SUBE UNA MAQUINA A NIVEL 25",     pts = 25,  viejo = "nv25"},
    {id = "nivel_200",      nombre = "MAQUINA MAXIMA",     txt = "SUBE UNA MAQUINA A NIVEL 200",    pts = 100, viejo = "nv200"},
    {id = "coleccion",      nombre = "COLECCIONISTA",      txt = "COMPRA LAS 40 MAQUINAS",          pts = 100, viejo = "todas", meta = 40},
    -- cajas, encargos e inventos
    {id = "cajas_5",        nombre = "ATRAPACAJAS",        txt = "ATRAPA 5 CAJAS ESPACIALES",       pts = 10,  viejo = "caja5", meta = 5},
    {id = "cajas_100",      nombre = "LLUVIA DE CAJAS",    txt = "ATRAPA 100 CAJAS ESPACIALES",     pts = 50,  viejo = "caja100", meta = 100},
    {id = "caja_oro",       nombre = "CAJA DE ORO",        txt = "ATRAPA UNA CAJA DORADA",          pts = 25,  viejo = "dorada"},
    {id = "encargo_1",      nombre = "PRIMER ENCARGO",     txt = "COMPLETA UN ENCARGO",             pts = 10,  viejo = "enc1"},
    {id = "encargo_100",    nombre = "EMPRESA GALACTICA",  txt = "COMPLETA 100 ENCARGOS",           pts = 50,  viejo = "enc100", meta = 100},
    {id = "inventor",       nombre = "INVENTOR",           txt = "COMPRA TU PRIMER INVENTO",        pts = 10,  viejo = "inv1"},
    {id = "miau",           nombre = "MIAU ROBOTICO",      txt = "INVENTA EL GATO ROBOT",           pts = 25,  viejo = "miau"},
    {id = "cometa",         nombre = "CAZACOMETAS",        txt = "ATRAPA UN COMETA DORADO CON B",   pts = 25,  viejo = "cometa"},
    -- supernova
    {id = "supernova",      nombre = "SUPERNOVA!",         txt = "HAZ TU PRIMERA SUPERNOVA",        pts = 50,  viejo = "nova"},
    {id = "estrellas_25",   nombre = "CIELO ESTRELLADO",   txt = "JUNTA 25 ESTRELLAS",              pts = 100, viejo = "estr25", meta = 25},
    -- DOOMSDAY y EL REY DEL FIN
    {id = "doom_1",         nombre = "SOBREVIVIENTE",      txt = "SOBREVIVE A UN DOOMSDAY",         pts = 25,  viejo = "doom1"},
    {id = "doom_3",         nombre = "HEROE DEL DOOMSDAY", txt = "SOBREVIVE A 3 DOOMSDAY",          pts = 100, viejo = "doom3", meta = 3},
    {id = "rey",            nombre = "ADIOS, REY DEL FIN", txt = "DERROTA AL REY DEL FIN",          pts = 100, viejo = "rey"},
    {id = "laser_100",      nombre = "LASER CERTERO",      txt = "ROMPE 100 METEORITOS CON LASER",  pts = 50,  cuenta = "laser", meta = 100},
    {id = "torreta",        nombre = "TORRETA DOOMSDAY",   txt = "COMPRA LA TORRETA CON DOOMSITA",  pts = 25},
    -- secretos (salen como ??? hasta que los ganas)
    {id = "alien",          nombre = "AMIGO ALIEN",        txt = "SALUDA A UNA NAVE ALIEN CON B",   pts = 25,  viejo = "alien", secreto = true},
    {id = "fiesta",         nombre = "FIESTA ROBOT",       txt = "VIVE UNA FIESTA ROBOT",           pts = 25,  viejo = "fiesta", secreto = true},
    {id = "estatua",        nombre = "EL REY EN LA PARED", txt = "COMPRA LA ESTATUA DEL REY",       pts = 50,  secreto = true},
    -- (4.0) CHOQUE DE PLANETAS, FORJA, COBRE y COFRES
    {id = "choque",         nombre = "CHOQUE DE PLANETAS", txt = "VE CHOCAR LOS PLANETAS",          pts = 25},
    {id = "forja_1",        nombre = "PRIMERA FORJA",      txt = "FABRICA ALGO EN LA FORJA",        pts = 10},
    {id = "forja_10",       nombre = "HERRERO ESTELAR",    txt = "FABRICA 10 COSAS EN LA FORJA",    pts = 50,  meta = 10},
    {id = "laser_ds",       nombre = "LASER DEL FIN",      txt = "FORJA EL LASER DOOMSITA",         pts = 100},
    {id = "meteoros",       nombre = "CAZAMETEOROS",       txt = "JUNTA 25 PEDAZOS DE PLANETA",     pts = 25,  meta = 25},
    {id = "cobre_30",       nombre = "MINERO DE COBRE",    txt = "JUNTA 30 COBRES ESTELARES",       pts = 50,  meta = 30},
    {id = "cofre_ds",       nombre = "COFRE DEL FIN",      txt = "ABRE UN COFRE DOOMSITA",          pts = 50,  secreto = true},
}
-- de cada LOGRO viejo (su id) al logro nuevo, y el numero del viejo en la lista LOGROS
V3.LGX.DE_VIEJO, V3.LGX.PARES = {}, {}
for _, l in ipairs(V3.LGX.LISTA) do
    if l.viejo then
        V3.LGX.DE_VIEJO[l.viejo] = l.id
        for i, o in ipairs(LOGROS) do if o.id == l.viejo then V3.LGX.PARES[#V3.LGX.PARES + 1] = {i, l.id} end end
    end
end
-- cuando se gana un LOGRO viejo que tiene logro nuevo: sale solo el cartel nuevo (sin el aviso viejo)
V3.LGX.darBase = Logro.dar
function Logro.dar(id)
    local r = V3.LGX.darBase(id)
    local nuevo = V3.LGX.DE_VIEJO[id]
    if r and nuevo and V3.LG then
        G.logroCola[#G.logroCola] = nil   -- (el aviso viejo "LOGRO! ..." ya no sale: el bono +5% si se queda)
        V3.LG.ganar(nuevo)
    end
    return r
end
-- cada medio segundo: los LOGROS viejos ya ganados y los contadores que el juego ya guarda
function V3.LGX.revisar()
    local LG = V3.LG
    if not save or not save.logro then return end
    for _, p in ipairs(V3.LGX.PARES) do
        if save.logro[p[1]] then LG.ganar(p[2]) end
    end
    -- barras de avance de los que se cuentan
    LG.progreso("robots_10", Calc.robots())
    LG.progreso("robots_40", Calc.robots())
    local compradas = 0
    for i = 1, NMAQ do if save.nv[i] > 0 then compradas = compradas + 1 end end
    LG.progreso("coleccion", compradas)
    LG.progreso("cajas_5", save.cajas)
    LG.progreso("cajas_100", save.cajas)
    LG.progreso("encargo_100", save.encHechos)
    LG.progreso("estrellas_25", save.estrellas)
    LG.progreso("doom_3", save.doomsday)
    if save.doomCompras >= 1 then LG.ganar("torreta") end
    if save.doomCompras >= 2 then LG.ganar("estatua") end
    if V3.V4 then V3.V4.revisarLogros(LG) end   -- (4.0) FORJA, PEDAZOS DE PLANETA y COBRE
end
-- cada meteorito que rompe el LASER (el amarillo; los del escudo, la torreta o los que pegan no cuentan)
V3.LGX.romperBase = V3.romperMet
function V3.romperMet(q, col)
    if col == C.amarillo and V3.LG then V3.LG.sumar("laser", 1) end
    return V3.LGX.romperBase(q, col)
end
-- el letrero de la pestana LOGROS del menu: los PUNTOS MAXIMOT y el bono de los logros viejos
V3.LGX.cab = {k = -1, s = ""}
function V3.LGX.cabecera(n)
    local pm = V3.LG and V3.LG.puntos() or 0
    local k = pm * 1000 + n
    if V3.LGX.cab.k ~= k then V3.LGX.cab.k = k; V3.LGX.cab.s = "LOGROS " .. pm .. " PM  (+" .. n * 5 .. "% DINERO)" end
    return V3.LGX.cab.s
end
-- el fondo de la pantalla de LOGROS: el espacio del titulo con la cinta de robots
function V3.LGX.fondo()
    lg.clear(C.fondo[1], C.fondo[2], C.fondo[3], 1)
    Dib.estrellas(tiempo * 4)
    color({0.35, 0.2, 0.6}); lg.circle("fill", 206, 40, 24)
    color({0.5, 0.3, 0.8}); lg.circle("fill", 201, 35, 17)
    color({0.75, 0.6, 1}, 0.5); lg.ellipse("line", 206, 40, 36, 7)
    local y = 226
    color(C.oscuro); lg.rectangle("fill", 0, y, W, 6)
    color(C.negro, 0.5)
    for x2 = -6 + floor(tiempo * 30) % 6, W, 6 do lg.rectangle("fill", x2, y + 1, 2, 4) end
    for k = 0, 3 do Dib.robot(30 + k * 55, y - 13, ZONAS[k + 1].col, k * 1.7, true, (k % 2 == 0) and 1 or -1) end
end
V3.LG = require("logros")
V3.LG.iniciar({
    juego = "robofabrica", ancho = W, alto = H,
    lista = V3.LGX.LISTA,
    fondo = V3.LGX.fondo,
    actualizarFondo = function(dt) tiempo = tiempo + dt end,   -- las estrellas y los robots del fondo se mueven
    revisar = V3.LGX.revisar,
    sonarMenu = function() sonar(SFX.menu) end,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.oscuro, fondo = C.fondo},
})
V3.LG.enganchar()
-- con la pantalla de LOGROS abierta el stick no mueve el juego de atras
V3.LGX.ejeBase = love.gamepadaxis
function love.gamepadaxis(...)
    if V3.LG.estaAbierta() then return end
    if V3.LGX.ejeBase then return V3.LGX.ejeBase(...) end
end
-- LOGROS en el menu de la estacion (START): en AJUSTES antes de IR A LA PANTALLA DE TITULO
V3.LGX.ajustesBase = Menu.ajustes
function Menu.ajustes()
    local ops = V3.LGX.ajustesBase()
    if not ops.lgPuesto then
        ops.lgPuesto = true
        table.insert(ops, #ops, {n = "LOGROS", col = C.amarillo, f = function() V3.LG.pantalla() end})
    end
    ops[#ops - 1].n = V3.LG.textoMenu()   -- "LOGROS  120 PM"
    return ops
end
-- y en la pestana LOGROS: A abre la pantalla de LOGROS
V3.LGX.accionBase = Menu.accion
function Menu.accion(a)
    if a == "a" and not G.confirma and G.menu.tab == Menu.LOG then V3.LG.pantalla(); return end
    return V3.LGX.accionBase(a)
end
V3.M.bVerMas = {{"A", "PUNTOS MAXIMOT"}, {"^ V", "VER MAS"}, {"B", "VOLVER"}}   -- (antes) {{"^ V", "VER MAS"}, {"B", "VOLVER"}}
-- novedades: LOGROS y TEXTURAS NUEVAS (arriba de todo; salen otra vez una sola vez)
NV.VER = 4   -- (antes) 3 (lo de la 3.0 sigue en la lista)
table.insert(NV.LISTA, 1, {v = 4, col = C.verde, t = "TEXTURAS NUEVAS", d = "PAREDES DE METAL, PISO CON RELIEVE, MAQUINAS Y ROBOTS CON MAS DETALLE", i = function(x, y) icono("engrane", x - 3, y - 3, 1, C.verde) end})
table.insert(NV.LISTA, 1, {v = 4, col = C.amarillo, t = "LOGROS", d = #V3.LGX.LISTA .. " LOGROS CON PUNTOS MAXIMOT (PM). VELOS EN EL TITULO O EN AJUSTES", i = function(x, y) icono("sol", x - 3, y - 3, 1, C.amarillo) end})
-- (logros) fin

-- =====================================================================
-- (4.0) ACTUALIZACION 4.0 "DOOMSDAY: CHOQUE DE PLANETAS"  (ideas de Maximo)
--   * DOOMSDAY 2: empieza con la escena de DOS PLANETAS QUE CHOCAN y el REY DEL FIN con su MASCARA
--     DE METAL y TRAJE AZUL (evento.lua, el mismo en todos los juegos). Caen PEDAZOS DE PLANETA.
--   * Evento por TIEMPO LIMITADO: hasta el 28 de febrero de 2027. Despues ya no llega el DOOMSDAY.
--   * LA FORJA (forja.lua): con DOOMSITA, PEDAZOS DE PLANETA, COBRE ESTELAR y TORNILLOS DORADOS se
--     fabrican LASERES, TALADROS, BLINDAJES, MUNICION, BLOQUES y OBJETOS. No se pierde en la SUPERNOVA.
--     Se abre en el TITULO, en el MENU (X) y en AJUSTES.
--   * ASTEROIDE DE COBRE: pasa volando y se mina con B (COBRE ESTELAR, el cobre especial).
--   * COFRES con textura nueva (MADERA, HIERRO, ORO y DOOMSITA) en vez de las cajitas amarillas.
--   * ZONA 11: PLANETA ROTO (4 maquinas mas).
--   Todo vive en V3.V4 (no gasta locales de arriba).
-- =====================================================================
V3.V4 = {
    blq = {0, 0, 0, 0}, blind = {0, 0, 0, 0},   -- bloques y blindaje de cada maquina en el DOOMSDAY
    ast = nil, astEn = 45, ab = nil, laser = false, torT = 2, bombaT = 0, pilaT = 0,
    img = {cofre = {}, abierto = {}, tapa = {}}, cuerpos = {},
    ROSA = {1, 0.35, 0.6}, METEORO = {1, 0.5, 0.2}, COBRE = {0.95, 0.55, 0.3},
    NOVEDAD = {"NUEVO 4.0: CHOQUE DE PLANETAS!", "NUEVO 4.0: FORJA, COBRE Y COFRES!", "NUEVO 4.0: ZONA 11 PLANETA ROTO!"},
    nCuadro = 0, ult = {},
}
V3.V4.EV = require("evento")

-- ---------------------------------------------------------------- dibujos nuevos (imagenes hechas una sola vez)
V3.V4.PAL = {
    k = {0.08, 0.06, 0.1}, w = {1, 1, 1}, g = {0.62, 0.66, 0.76}, G = {0.36, 0.38, 0.48}, c = {0.4, 0.9, 1},
    r = {0.42, 0.26, 0.2}, R = {0.62, 0.42, 0.34}, o = {0.25, 0.14, 0.12}, l = {1, 0.5, 0.12}, L = {1, 0.86, 0.32},
    b = {0.95, 0.55, 0.3}, B = {1, 0.78, 0.52}, d = {0.62, 0.3, 0.14}, p = {0.5, 0.5, 0.58}, P = {0.34, 0.34, 0.42}, q = {0.68, 0.68, 0.76},
}
V3.V4.PAL_COFRE = {
    madera   = {W = {0.62, 0.38, 0.18}, L = {0.8, 0.54, 0.28}, D = {0.4, 0.22, 0.1}, M = {0.5, 0.52, 0.6}, H = {0.88, 0.9, 0.95}, K = {0.98, 0.8, 0.22}, Y = {1, 1, 0.75}},
    hierro   = {W = {0.46, 0.5, 0.58}, L = {0.66, 0.7, 0.8}, D = {0.3, 0.32, 0.4}, M = {0.22, 0.24, 0.3}, H = {0.92, 0.94, 1}, K = {0.45, 0.85, 1}, Y = {1, 1, 1}},
    oro      = {W = {0.96, 0.72, 0.16}, L = {1, 0.9, 0.42}, D = {0.7, 0.46, 0.06}, M = {0.78, 0.18, 0.2}, H = {1, 1, 0.8}, K = {0.85, 0.12, 0.2}, Y = {1, 0.65, 0.65}},
    doomsita = {W = {0.46, 0.14, 0.62}, L = {0.68, 0.32, 0.9}, D = {0.26, 0.05, 0.38}, M = {0.92, 0.14, 0.3}, H = {1, 0.62, 0.82}, K = {1, 0.3, 0.5}, Y = {1, 1, 1}},
}
-- un lienzo chiquito para pintar pixel por pixel (con orilla negra alrededor)
function V3.V4.lienzo(w, h, pal)
    local g = {}
    local PA = V3.V4.PAL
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
    function g.lleno(x, y) return x >= 0 and y >= 0 and x < w and y < h and g[y * w + x] end
    function g.imagen(alto)
        local hh = alto or h
        local d = love.image.newImageData(w + 2, hh + 2)
        for y = -1, hh do for x = -1, w do
            local k = y < hh and g.lleno(x, y)
            if k then
                local c = (pal and pal[k]) or PA[k] or C.blanco
                d:setPixel(x + 1, y + 1, c[1], c[2], c[3], 1)
            elseif g.lleno(x - 1, y) or g.lleno(x + 1, y) or g.lleno(x, y - 1) or g.lleno(x, y + 1) then d:setPixel(x + 1, y + 1, 0.04, 0.03, 0.06, 1) end
        end end
        local im = lg.newImage(d)
        im:setFilter("nearest", "nearest")
        return im
    end
    return g
end
-- un cofre de 14x12: tapa con brillo, vetas, flejes con remaches, candado y cerradura
function V3.V4.hacerCofre(tipo, abierto)
    local g = V3.V4.lienzo(14, 12, V3.V4.PAL_COFRE[tipo])
    if abierto then
        g.r(1, 0, 12, 1, "D"); g.r(0, 1, 14, 2, "W"); g.r(2, 1, 3, 1, "D"); g.r(8, 2, 4, 1, "D")
        g.r(0, 3, 14, 2, "k")
        for k = 0, 4 do g.p(2 + k * 2 + (k % 2), 3 + (k % 2), (k % 2 == 0) and "K" or "Y") end   -- el tesoro que brilla
        g.p(6, 3, "w")
    else
        g.r(1, 0, 12, 1, "L"); g.r(0, 1, 14, 3, "W")
        g.r(1, 1, 1, 3, "L"); g.r(3, 2, 3, 1, "D"); g.r(8, 1, 3, 1, "D"); g.r(9, 3, 3, 1, "D")
        g.r(0, 4, 14, 1, "D")
    end
    g.r(0, 5, 14, 6, "W")
    g.r(1, 6, 3, 1, "D"); g.r(8, 7, 4, 1, "D"); g.r(3, 9, 3, 1, "D"); g.r(9, 10, 2, 1, "D")
    g.r(0, 11, 14, 1, "D")
    for _, x in ipairs({2, 11}) do   -- flejes de metal con remaches
        g.r(x, 0, 1, 12, "M")
        g.p(x, 1, "H"); g.p(x, 6, "H"); g.p(x, 10, "H")
    end
    if abierto then g.r(5, 5, 4, 3, "K"); g.p(5, 5, "Y")
    else g.r(5, 3, 4, 4, "K"); g.p(5, 3, "Y"); g.p(6, 5, "k"); g.p(7, 5, "k"); g.p(6, 6, "k") end
    return g
end
function V3.V4.hacerDibujos()
    local I = V3.V4.img
    for tipo in pairs(V3.V4.PAL_COFRE) do
        local c = V3.V4.hacerCofre(tipo, false)
        I.cofre[tipo], I.tapa[tipo], I.abierto[tipo] = c.imagen(), c.imagen(5), V3.V4.hacerCofre(tipo, true).imagen()
    end
    local g = V3.V4.lienzo(9, 9)   -- PEDAZO DE PLANETA que cae
    g.e(4, 4, 4.3, 4, "r"); g.e(5, 5, 2.8, 2.6, "o"); g.e(3, 3, 1.6, 1.4, "R"); g.l(0, 4, 3, 6, "l"); g.l(3, 6, 5, 3, "l"); g.l(5, 3, 8, 4, "l"); g.p(3, 6, "L"); g.p(5, 3, "L")
    I.roca = g.imagen()
    g = V3.V4.lienzo(7, 7)         -- PEDAZO DE PLANETA (material)
    g.e(3, 3, 3.3, 3, "r"); g.e(4, 4, 2, 1.8, "o"); g.l(0, 3, 3, 4, "l"); g.l(3, 4, 5, 1, "l"); g.p(3, 4, "L"); g.p(2, 1, "R")
    I.meteoro = g.imagen()
    g = V3.V4.lienzo(7, 7)         -- COBRE ESTELAR (material)
    g.e(3, 3.5, 3.3, 2.8, "b"); g.l(1, 5, 5, 6, "d"); g.l(5, 4, 6, 4, "d"); g.r(1, 2, 3, 1, "B"); g.p(2, 1, "w"); g.p(4, 3, "B")
    I.cobre = g.imagen()
    g = V3.V4.lienzo(10, 7)        -- BLOQUE DE PLANETA
    g.r(0, 0, 10, 7, "r"); g.r(0, 0, 10, 2, "R"); g.r(0, 6, 10, 1, "o"); g.r(9, 2, 1, 5, "o"); g.l(1, 2, 4, 5, "l"); g.l(4, 5, 8, 2, "l"); g.p(4, 5, "L")
    I.bloque = g.imagen()
    g = V3.V4.lienzo(10, 11)       -- TORRETA DE COBRE
    g.r(1, 8, 8, 3, "G"); g.r(1, 8, 8, 1, "g"); g.r(3, 6, 4, 2, "d"); g.e(4, 4, 3.6, 2.8, "b"); g.r(2, 2, 3, 1, "B"); g.r(6, 0, 2, 4, "c"); g.p(6, 0, "w")
    I.torreta = g.imagen()
    g = V3.V4.lienzo(28, 20)       -- ASTEROIDE DE COBRE: roca con crateres y vetas que brillan
    g.e(13.5, 9.5, 13.6, 9.4, "p"); g.e(17, 12, 9, 6.4, "P"); g.e(11, 8, 9, 6, "p"); g.e(7, 5, 3.4, 2, "q"); g.e(20, 5, 2.4, 1.7, "P"); g.e(5, 12, 2, 1.5, "P")
    g.l(3, 9, 9, 12, "b"); g.l(9, 12, 13, 7, "b"); g.l(13, 7, 20, 10, "b"); g.l(20, 10, 24, 8, "b"); g.l(3, 8, 9, 11, "d"); g.l(13, 8, 20, 11, "d")
    g.e(9, 12, 1.8, 1.5, "b"); g.e(18, 14, 2.4, 1.7, "b"); g.e(13, 6, 1.6, 1.4, "b"); g.p(8, 11, "B"); g.p(17, 13, "B"); g.p(18, 13, "w"); g.p(12, 5, "B"); g.p(20, 9, "B")
    I.asteroide = g.imagen()
    g = V3.V4.lienzo(12, 12)       -- TALADRO (icono)
    g.r(1, 1, 5, 5, "g"); g.r(1, 1, 5, 1, "w"); g.l(6, 3, 8, 5, "G"); g.l(3, 6, 5, 8, "G"); g.l(6, 6, 11, 11, "b"); g.l(7, 6, 11, 10, "B"); g.l(6, 7, 10, 11, "d"); g.l(6, 5, 5, 6, "G")
    I.taladro = g.imagen()
    g = V3.V4.lienzo(11, 12)       -- BLINDAJE (icono)
    g.r(0, 0, 11, 6, "b"); g.e(5, 5.5, 5.4, 6.2, "b"); g.r(0, 0, 11, 1, "B"); g.r(1, 1, 2, 5, "B"); g.l(5, 2, 5, 9, "d"); g.l(2, 4, 8, 4, "d")
    I.blindaje = g.imagen()
end
V3.V4.hacerDibujos()
-- el cuerpo de cada maquina (caja de metal, remaches, ventana y boca) se hornea una vez: antes eran 12 dibujos por cuadro
function V3.V4.cuerpo(i, m, zc, x, top)
    local im = V3.V4.cuerpos[i]
    if not im then
        im = lg.newCanvas(44, 40)
        im:setFilter("nearest", "nearest")
        local cu, cl = mezcla(zc, C.negro, 0.45), mezcla(zc, C.blanco, 0.2)
        lg.push("all"); lg.reset(); lg.setCanvas(im); lg.clear(0, 0, 0, 0)
        color(cu); lg.rectangle("fill", 0, 0, 44, 40)
        color(cl); lg.rectangle("fill", 0, 0, 44, 3)
        color(mezcla(cu, C.negro, 0.3)); lg.rectangle("fill", 0, 36, 44, 4)
        V3.TEX.maquina(0, 0, m)
        color(cl, 0.7)
        for k = 0, 3 do lg.rectangle("fill", (k % 2 == 0) and 2 or 40, (k < 2) and 5 or 33, 2, 2) end
        color(C.negro); lg.rectangle("fill", 12, 7, 20, 18); lg.rectangle("fill", 16, 32, 12, 4)
        lg.pop()
        V3.V4.cuerpos[i] = im
    end
    lg.setColor(1, 1, 1, 1); lg.draw(im, x, top)
end

-- ---------------------------------------------------------------- DOOMSDAY 2: choque de planetas, MASCARA DE METAL y tiempo limitado
V3.DIALOGO.aviso = {{"HARE CHOCAR", "LOS PLANETAS!"}, {"HA LLEGADO", "EL DOOMSDAY!"}}
V3.doomEn = 300 + rnd() * 240   -- (antes) 480 + rnd() * 360: la primera oportunidad llega un poco antes
-- el REY DEL FIN con su MASCARA (antes: el robot azul con corona, que se queda arriba)
V3.V4.reyBase = V3.dibujarRey
function V3.dibujarRey(x, y, s, golpe)
    local r = V3.d and V3.d.rey
    V3.V4.EV.dibujarVillano(x, y, s * 0.95, tiempo, (r and r.hp < r.max * 0.5) and "furia" or "parado", golpe)
    lg.setColor(1, 1, 1, 1)
end
V3.V4.MODO = {rey = "derrota", huye = "furia", pierde = "risa"}
-- ESCENAS DE CINE nuevas (antes: V3.encima, solo el rey)
V3.V4.encimaBase = V3.encima
function V3.encima()
    local d, V4 = V3.d, V3.V4
    if not d or (d.fase ~= "aviso" and d.fase ~= "final") then return end
    local ini = d.fase == "aviso"
    local total = ini and V3.INTRO or V3.FINAL
    local t = total - d.t
    local fl = floor(tiempo * 6) % 2 == 0
    color(C.negro); lg.rectangle("fill", -4, -4, W + 8, H + 8)
    if ini then
        V4.EV.dibujarChoque(t, 0, 28, W, 120, 1)
        if t > 2 and V3.LG then V3.LG.ganar("choque") end   -- (logros)
        if t > 1.5 then V4.EV.dibujarVillano(50, 62 - floor((1 - min(1, (t - 1.5) * 2.2)) * 120), 1.8, t, "risa", false) end
    else
        V4.EV.dibujarChoque(3.4, 0, 28, W, 120, 0.3)
        color(C.negro, 0.45); lg.rectangle("fill", 0, 28, W, 120)
        local y = 48
        if d.res == "rey" then y = y + floor(max(0, t - 1) * 22) elseif d.res == "huye" then y = y - floor(max(0, t - 1) * 50) end
        V4.EV.dibujarVillano(W / 2, y, 2.2, t, V4.MODO[d.res], d.res == "rey" and floor(tiempo * 12) % 2 == 0 and t < 1.6)
    end
    local lista = V3.DIALOGO[ini and "aviso" or d.res]
    local l = lista[min(#lista, floor(t / (total / #lista)) + 1)]
    color(C.negro); lg.rectangle("fill", -4, -4, W + 8, 34); lg.rectangle("fill", -4, 148, W + 8, 96)
    color(C.azul); lg.rectangle("line", 10.5, 152.5, W - 21, 43)
    textoCentro(l[1], 158, 2, C.blanco)
    textoCentro(l[2], 176, 2, (d.res == "rey") and C.amarillo or C.rojo)
    if ini then
        textoCentro((t > 1.6) and "LOS PLANETAS CHOCARON!" or "!! DOOMSDAY !!", 11, 2, fl and C.rojo or C.amarillo)
        textoCentro("- EL REY DEL FIN -   AGUANTA " .. V3.CUENTA .. " SEGUNDOS", 208, 1, C.amarillo)
        textoCentro("^ PONE BLOQUES   V TIRA BOMBAS", 220, 1, C.gris)
    else
        textoCentro("- EL REY DEL FIN -", 11, 1, C.azul)
        textoCentro((d.res == "rey") and "DERROTASTE AL REY DEL FIN!" or ((d.res == "huye") and "SOBREVIVISTE AL DOOMSDAY!" or "LA FABRICA AGUANTO LO QUE PUDO..."),
            210, 1, (d.res == "pierde") and C.gris or C.amarillo)
    end
end
V3.V4.empezarBase = V3.empezar
function V3.empezar()
    local V4 = V3.V4
    if not V4.EV.activo() then return end   -- el evento ya termino
    V4.EV.limpiarLluvia()
    V4.ast, V4.ab = nil, nil
    local n = V4.FJ.tiene("blindaje_ds") and 3 or (V4.FJ.tiene("blindaje_cobre") and 1 or 0)
    for m = 1, 4 do V4.blq[m] = 0; V4.blind[m] = n end
    V4.empezarBase()
end
V3.V4.terminarBase = V3.terminar
function V3.terminar()
    V3.V4.terminarBase()
    V3.V4.EV.limpiarLluvia()
end
V3.V4.ganarBase = V3.ganar
function V3.ganar(rey)
    V3.V4.ganarBase(rey)
    Caja.soltar("doomsita", 40)   -- el COFRE DOOMSITA baja en paracaidas
end
-- un pedazo de planeta que cae (antes: un circulo cafe)
function V3.V4.dibRoca(q)
    if not q.rebote and floor(tiempo * 8) % 2 == 0 then   -- la marca roja de donde va a caer
        color(C.rojo, 0.55); lg.rectangle("fill", V3.cx(q.m) - 8, V3.TOP - 1, 16, 1)
    end
    lg.setColor(q.rebote and 0.5 or 1, 1, 1, 1)
    lg.draw(V3.V4.img.roca, q.x, q.y, tiempo * 3 + q.m, 1, 1, 5.5, 5.5)
end

-- ---------------------------------------------------------------- PEDAZOS DE PLANETA y COBRE ESTELAR (los guarda la FORJA)
function V3.V4.dar(mat, n, x, y)
    local F = V3.V4.FJ
    F.agregar(mat, n); F.agregar((mat == "cobre") and "cobretotal" or "meteototal", n)
    flotar("+" .. n .. ((mat == "cobre") and " COBRE" or " PLANETA"), x - 14, y, (mat == "cobre") and V3.V4.COBRE or V3.V4.METEORO)
end
-- los que rompe el LASER o una TORRETA a veces sueltan su pedazo
V3.V4.romperBase = V3.romperMet
function V3.romperMet(q, col)
    if (col == C.amarillo or col == C.rosa) and rnd() < 0.3 then V3.V4.dar("meteoro", 1, q.x, q.y - 4) end
    return V3.V4.romperBase(q, col)
end

-- ---------------------------------------------------------------- LA FORJA: lo que hace cada cosa en el DOOMSDAY
function V3.V4.alcance() local F = V3.V4.FJ; return (F.tiene("laser_planeta") or F.tiene("laser_ds")) and 34 or 24 end
V3.V4.danarBase = V3.danarRey
function V3.danarRey(n)
    local V4 = V3.V4
    if V4.laser then n = n * (V4.FJ.tiene("laser_ds") and 3 or (V4.FJ.tiene("laser_planeta") and 2 or 1)) end
    return V4.danarBase(n)
end
V3.V4.dispararBase = V3.disparar
function V3.disparar()
    local d, V4 = V3.d, V3.V4
    if d.fase == "aviso" or d.fase == "final" or d.cd > 0 then return end
    V4.laser = true; V4.dispararBase(); V4.laser = false
    if V4.FJ.tiene("laser_ds") then   -- LASER DOOMSITA: dispara el doble de rapido y rompe otro pedazo mas
        d.cd = 0.09
        local cx = V3.cx(save.sel)
        for _, q in ipairs(V3.met) do
            if q.on and not q.rebote and abs(q.x - cx) <= 34 then V3.romperMet(q, C.amarillo); break end
        end
    end
end
-- un pedazo llega a la maquina: primero lo paran el BLOQUE y el BLINDAJE
V3.V4.pegarBase = V3.pegar
function V3.pegar(q)
    local V4, m = V3.V4, q.m
    if V3.escudo[m] <= 0 and V4.blq[m] > 0 then
        V4.blq[m] = V4.blq[m] - 1
        V3.romperMet(q, C.naranja); sonar(SFX.boom)
        flotar("BLOQUE!", V3.cx(m) - 12, V3.TOP - 16, V4.METEORO)
        return
    elseif V3.escudo[m] <= 0 and V4.blind[m] > 0 then
        V4.blind[m] = V4.blind[m] - 1
        V3.romperMet(q, C.cian); sonar(SFX.toque)
        flotar("BLINDAJE!", V3.cx(m) - 16, V3.TOP - 12, V4.COBRE)
        return
    end
    return V4.pegarBase(q)
end
function V3.V4.enPelea() return V3.d and (V3.d.fase == "meteoros" or V3.d.fase == "jefe") end
function V3.V4.ponerBloque()   -- ARRIBA en el DOOMSDAY
    local V4, m = V3.V4, save.sel
    if not V3.tiene(m) then sonar(SFX.error); avisar("AHI NO HAY MAQUINA", C.gris, 1); return end
    if V4.blq[m] >= 3 then sonar(SFX.error); avisar("ESTA MAQUINA YA TIENE 3 BLOQUES", C.naranja, 1); return end
    if not V4.FJ.usar("bloque") then sonar(SFX.error); avisar("FABRICA BLOQUES DE PLANETA EN LA FORJA", C.gris, 1.5); return end
    V4.blq[m] = V4.blq[m] + 1
    sonar(SFX.mejora)
    chispas(V3.cx(m), V3.TOP - 10, V4.METEORO, 8, 30)
end
function V3.V4.bomba()   -- ABAJO en el DOOMSDAY: rompe todo lo que cae y le pega fuerte al rey
    local V4 = V3.V4
    if not V4.FJ.usar("bomba_ds") then sonar(SFX.error); avisar("FABRICA BOMBAS DOOMSITA EN LA FORJA", C.gris, 1.5); return end
    for _, q in ipairs(V3.met) do if q.on and not q.rebote then V3.romperMet(q, C.rosa) end end
    V3.danarRey(6)
    V4.bombaT = 0.5; G.flash = 0.35; G.temblor = 0.5
    sonar(SFX.nova)
end
function V3.V4.torreta(dt)   -- TORRETA DE COBRE: dispara sola
    local V4, d = V3.V4, V3.d
    V4.torT = V4.torT - dt
    if V4.torT > 0 then return end
    local mejor
    for _, q in ipairs(V3.met) do if q.on and not q.rebote and (not mejor or q.y > mejor.y) then mejor = q end end
    local r = d.rey
    if not mejor and not (r and r.y > 30 and r.hp > 0) then return end
    V4.torT = 2
    local L = V3.laser
    L.t, L.x, L.desde = 0.12, 7, Fab.CINTA - 12
    if mejor then L.x2, L.y = mejor.x, mejor.y; V3.romperMet(mejor, C.rosa)
    else L.x2, L.y = r.x, r.y + 16; V3.danarRey(1) end
    sonar(SFX.laser)
end

-- ---------------------------------------------------------------- ASTEROIDE DE COBRE: se mina con B
function V3.V4.soltarAsteroide()
    V3.V4.ast = {x = W + 20, y = 52, t = 15, hp = 6, golpe = 0, robot = 1}
    sonar(SFX.evento)
    avisar("UN ASTEROIDE DE COBRE! MINALO CON B!", V3.V4.COBRE, 2.5)
end
function V3.V4.minar()
    local V4 = V3.V4
    local a = V4.ast
    if not a or a.x > W - 10 then return end
    a.hp = a.hp - 1; a.golpe = 0.15
    sonar(SFX.toque)
    chispas(a.x + rnd(-8, 8), a.y + rnd(-5, 5), V4.COBRE, 8, 45)
    V4.dar("cobre", V4.FJ.tiene("taladro_ds") and 2 or 1, a.x, a.y - 12)
    if a.hp <= 0 then
        local premio = max(200, Calc.porSegundo(true) * 30)
        ganar(premio)
        V4.dar("meteoro", 1, a.x, a.y - 22)
        V4.ast = nil; V4.astEn = 90 + rnd() * 80
        sonar(SFX.boom); G.flash = 0.2
        chispas(a.x, a.y, V4.COBRE, 40, 80)
        avisar("ASTEROIDE MINADO! COBRE ESTELAR Y " .. dinero(premio), V4.COBRE, 2.5)
    end
end
function V3.V4.actualizarAsteroide(dt)
    local V4 = V3.V4
    local a = V4.ast
    if not a then
        if V3.d or V3.cometa or G.caja or save.zona > save.zonas then return end
        V4.astEn = V4.astEn - dt
        if V4.astEn <= 0 then V4.soltarAsteroide() end
        return
    end
    a.t = a.t - dt; a.golpe = max(0, a.golpe - dt)
    if a.t < 2 then a.x = a.x - 130 * dt else a.x = max(W * 0.62, a.x - 60 * dt) end
    if a.t <= 0 then V4.ast = nil; V4.astEn = 90 + rnd() * 80; return end
    if V4.FJ.tiene("robot_minero") then   -- el ROBOT MINERO lo mina solo
        a.robot = a.robot - dt
        if a.robot <= 0 then a.robot = 1.2; V4.minar() end
    end
end

-- ---------------------------------------------------------------- COFRES (antes: cajitas amarillas)
V3.V4.NOMBRE = {madera = "COFRE DE MADERA", hierro = "COFRE DE HIERRO", oro = "COFRE DE ORO", doomsita = "COFRE DOOMSITA"}
V3.V4.soltarBase = Caja.soltar
function Caja.soltar(tipo, vida)
    V3.V4.soltarBase(tipo, vida)
    local c = G.caja
    if c.tipo == "normal" then c.cofre = (rnd() < 0.65) and "madera" or "hierro"
    elseif c.tipo == "dorada" then c.cofre = "oro" else c.cofre = "doomsita" end
end
function V3.V4.dibCaja(c, cx, cy)
    local tipo = c.cofre or "madera"
    lg.setColor(1, 1, 1, 1); lg.draw(V3.V4.img.cofre[tipo], cx - 8, cy - 4)
    if tipo == "oro" or tipo == "doomsita" then   -- brillitos que giran
        for k = 0, 3 do
            local a = tiempo * 3 + k * math.pi / 2
            color((tipo == "oro") and C.amarillo or C.rosa, 0.9); lg.rectangle("fill", floor(cx + cos(a) * 13), floor(cy + 3 + sin(a) * 10), 1, 1)
        end
    end
end
function V3.V4.animCofre(c) V3.V4.ab = {tipo = c.cofre or "madera", x = c.x, y = c.y, t = 0} end
function V3.V4.cofreDoom(c)
    G.caja = nil
    Caja.siguiente()
    V3.V4.animCofre(c)
    local ds, torn = rnd(3, 5), 3
    local premio = max(2000, Calc.porSegundo(true) * 240)
    ganar(premio)
    save.tornillos = save.tornillos + torn
    save.cajas = save.cajas + 1
    V3.darDoomsita(ds, c.x, c.y)
    V3.V4.dar("meteoro", 5, c.x, c.y - 14); V3.V4.dar("cobre", 3, c.x, c.y - 24)
    sonar(SFX.premio); G.flash = 0.4
    chispas(c.x, c.y, C.rosa, 40, 80)
    avisar("COFRE DOOMSITA! " .. ds .. " DOOMSITAS, " .. torn .. " TORNILLOS Y " .. dinero(premio), C.rosa, 3.5)
    if V3.LG then V3.LG.ganar("cofre_ds") end
    guardar()
    return true
end
function V3.V4.botin(c)   -- lo que trae ademas del dinero, el turbo o los ayudantes
    local V4, t = V3.V4, c.cofre
    V4.animCofre(c)
    if t == "oro" then V4.dar("meteoro", 2, c.x, c.y - 14); V4.dar("cobre", 2, c.x, c.y - 24)
    elseif t == "hierro" then V4.dar("meteoro", 1, c.x, c.y - 14); V4.dar("cobre", 1, c.x, c.y - 24)
    elseif rnd() < 0.6 then V4.dar((rnd() < 0.5) and "meteoro" or "cobre", 1, c.x, c.y - 14) end
end
function V3.V4.pila()   -- PILA TURBO: con B (dos veces) cuando no hay nada que atrapar
    local V4 = V3.V4
    if V4.FJ.cantidad("pila_turbo") <= 0 or G.turbo or save.zona > save.zonas then return false end
    if V4.pilaT <= 0 then V4.pilaT = 2; sonar(SFX.menu); avisar("B OTRA VEZ: USAR UNA PILA TURBO", C.naranja, 2); return true end
    V4.pilaT = 0
    V4.FJ.usar("pila_turbo")
    G.turbo = {x = 3, t = 45}
    sonar(SFX.caja); G.flash = 0.2
    avisar("PILA TURBO! TODO GANA x3 POR 45 SEGUNDOS", C.naranja, 2.8)
    return true
end
V3.V4.atraparBase = Caja.atrapar
function Caja.atrapar()
    local V4, c = V3.V4, G.caja
    if V3.d then return V4.atraparBase() end
    if not V3.cometa then
        if c and c.tipo == "doomsita" then return V4.cofreDoom(c) end
        if not c and V4.ast then V4.minar(); return true end
    end
    local r = V4.atraparBase()
    if c and G.caja ~= c and c.tipo ~= "alien" then V4.botin(c) end
    if not r then return V4.pila() end
    return r
end

-- ---------------------------------------------------------------- mejoras de la FORJA para la fabrica
V3.V4.velBase = Calc.vel
function Calc.vel() local v = V3.V4.velBase(); return V3.V4.FJ.tiene("engranes") and v * 1.15 or v end
V3.V4.multBase = Calc.mult
function Calc.mult() local m = V3.V4.multBase(); return V3.V4.FJ.tiene("nucleo") and m * 1.5 or m end

-- ---------------------------------------------------------------- cada paso
V3.V4.actBase = V3.actualizar
function V3.actualizar(dt)
    local V4 = V3.V4
    V4.actBase(dt)
    V4.bombaT = max(0, V4.bombaT - dt); V4.pilaT = max(0, V4.pilaT - dt)
    if V4.ab then V4.ab.t = V4.ab.t + dt; if V4.ab.t > 1.1 then V4.ab = nil end end
    V4.actualizarAsteroide(dt)
    local c = G.caja
    if c and c.tipo == "doomsita" and c.t < 0.5 and not V3.d then V4.cofreDoom(c) end   -- si no lo agarras, se abre solo
    if V4.enPelea() then
        V4.EV.lluvia(dt, 10)
        local r = V3.d.rey
        if r and not r.v4 then   -- con mejor LASER el REY aguanta un poco mas
            r.v4 = true
            r.max = r.max + (V4.FJ.tiene("laser_ds") and 16 or (V4.FJ.tiene("laser_planeta") and 6 or 0)); r.hp = r.max
        end
        if V4.FJ.tiene("torreta_cobre") then V4.torreta(dt) end
    end
end

-- ---------------------------------------------------------------- dibujo
-- (4.0) OPTIMIZACION: con el menu o la escena de cine encima, la fabrica de atras no se ve: ya no se dibuja
function V3.V4.tapado() return G.estado == "menu" or (V3.d and (V3.d.fase == "aviso" or V3.d.fase == "final")) end
V3.V4.escenaBase = Dib.escena
function Dib.escena()
    local V4 = V3.V4
    if V4.tapado() then return end
    V4.escenaBase()
    local I, F = V4.img, V4.FJ
    lg.setColor(1, 1, 1, 1)
    if F.tiene("torreta_cobre") then lg.draw(I.torreta, 1, Fab.CINTA - 12) end
    local a = V4.ast
    if a then
        local ax, ay = floor(a.x + ((a.golpe > 0) and sin(tiempo * 60) * 2 or 0)), floor(a.y + sin(tiempo * 2) * 2)
        lg.setColor(1, 1, 1, 1); lg.draw(I.asteroide, ax - 15, ay - 11)
        if floor(tiempo * 4) % 3 == 0 then color(C.blanco); lg.rectangle("fill", ax - 5, ay + 1, 1, 1); lg.rectangle("fill", ax + 4, ay + 3, 1, 1) end
        for k = 1, 6 do color((k <= a.hp) and V4.COBRE or C.oscuro); lg.rectangle("fill", ax - 13 + k * 4, ay + 12, 3, 2) end
        if F.tiene("robot_minero") then Dib.robot(ax + 12, ay - 18, V4.COBRE, 3, true, -1) end
        if floor(tiempo * 4) % 2 == 0 then Dib.boton("B", ax - 3, ay + 16) end
    end
    local o = V4.ab
    if o then   -- el cofre se abre: la tapa vuela y sale luz
        local ox, oy, col = floor(o.x), floor(o.y), V4.PAL_COFRE[o.tipo].K
        local f = min(1, o.t / 0.7)
        color(col, 0.45 * (1 - f)); lg.polygon("fill", ox - 5, oy, ox + 5, oy, ox + 12, oy - 18, ox - 12, oy - 18)
        lg.setColor(1, 1, 1, min(1, (1.1 - o.t) * 4)); lg.draw(I.abierto[o.tipo], ox - 8, oy - 4)
        if f < 1 then lg.setColor(1, 1, 1, 1); lg.draw(I.tapa[o.tipo], ox - f * 16, oy - 2 - sin(f * math.pi) * 14, -f * 5, 1, 1, 8, 3.5) end
    end
    if V4.enPelea() then
        for m = 1, 4 do
            local cx = V3.cx(m)
            if V4.blq[m] > 0 then
                lg.setColor(1, 1, 1, 1)
                for k = 1, V4.blq[m] do lg.draw(I.bloque, cx - 6 + (k - (V4.blq[m] + 1) / 2) * 12, V3.TOP - 15) end
            end
            if V4.blind[m] > 0 and V3.tiene(m) then
                color((V4.FJ.tiene("blindaje_ds")) and C.morado or V4.COBRE, 0.9)
                lg.rectangle("line", Fab.x(m) - 0.5, V3.TOP - 0.5, 45, 40)
                for k = 1, V4.blind[m] do lg.rectangle("fill", Fab.x(m) + 1 + (k - 1) * 3, V3.TOP - 4, 2, 2) end
            end
        end
        lg.setScissor(0, 34, W, 114)
        V4.EV.dibujarLluvia(W, 148)
        if V4.bombaT > 0 then color(C.rosa, V4.bombaT); lg.circle("fill", W / 2, 90, (0.5 - V4.bombaT) * 300) end
        lg.setScissor()
        lg.setColor(1, 1, 1, 1)
    end
end
V3.V4.hudBase, V3.V4.infoBase = Dib.hud, Dib.info
function Dib.hud() if V3.V4.tapado() then return end return V3.V4.hudBase() end
function Dib.info() if V3.V4.tapado() then return end return V3.V4.infoBase() end
V3.V4.fBlq = function(v) return "^ BLOQUE: " .. v end
V3.V4.fBom = function(v) return "V BOMBA: " .. v end
V3.V4.info2Base = V3.info
function V3.info()
    V3.V4.info2Base()
    local nb, nd = V3.V4.FJ.cantidad("bloque"), V3.V4.FJ.cantidad("bomba_ds")
    texto(V3.memo("v4blq", nb, V3.V4.fBlq), 44, 216, 1, (nb > 0) and V3.V4.METEORO or C.oscuro)
    texto(V3.memo("v4bom", nd, V3.V4.fBom), 138, 216, 1, (nd > 0) and C.rosa or C.oscuro)
end
V3.V4.pieBase = Dib.pie
function Dib.pie()
    local V4 = V3.V4
    local s
    if V4.ast and not G.caja and not V3.cometa then s = "ASTEROIDE DE COBRE! MINALO CON B"
    elseif G.caja and G.caja.cofre and G.caja.tipo ~= "alien" and not G.turbo and G.ayuda <= 0 then s = V4.AVISOS[G.caja.cofre] end
    if not s then return V4.pieBase() end
    color(C.negro, 0.4); lg.rectangle("fill", 0, H - 14, W, 14)
    textoCentro(s, H - 11, 1, (floor(tiempo * 4) % 2 == 0) and C.amarillo or V4.COBRE)
end
V3.V4.AVISOS = {}
for k, n in pairs(V3.V4.NOMBRE) do V3.V4.AVISOS[k] = n .. "! APRIETA B" end
-- TITULO: lo del evento y las novedades (en la franja libre de abajo)
V3.V4.tituloBase = Dib.titulo
function Dib.titulo()
    local V4 = V3.V4
    V4.tituloBase()
    local k = floor(tiempo / 3) % 4
    if k == 0 then textoCentro(V4.EV.textoAviso(), 208, 1, V4.EV.activo() and ((floor(tiempo * 3) % 2 == 0) and C.rojo or C.amarillo) or C.gris)
    else textoCentro(V4.NOVEDAD[k], 208, 1, (k == 1) and C.naranja or ((k == 2) and V4.COBRE or C.cian)) end
end
V3.V4.menuBase = Dib.menu
function Dib.menu()
    V3.V4.menuBase()
    if G.menu.tab == Menu.AJU and not G.confirma then
        textoCentro(V3.V4.EV.textoAviso(), 204, 1, V3.V4.EV.activo() and C.naranja or C.gris)
    end
end
-- el titulo y el menu se dibujan un cuadro si y uno no (30 por segundo): no se nota y es la mitad del trabajo
function V3.V4.igual()
    local u, M = V3.V4.ult, G.menu
    local ns = G.nuevo and G.nuevo.s or -1
    local ok = u.e == G.estado and u.t == M.tab and u.s == M.sel and u.q == M.s and u.n == ns and u.l == MENU3.selT and u.a == G.aviso
        and u.p == G.popup and u.c == G.confirma and u.v == G.logroVer
    u.e, u.t, u.s, u.q, u.n, u.l, u.a, u.p, u.c, u.v = G.estado, M.tab, M.sel, M.s, ns, MENU3.selT, G.aviso, G.popup, G.confirma, G.logroVer
    return ok
end
V3.V4.dibujoBase = love.draw
function love.draw()
    local V4 = V3.V4
    local ok = V4.igual()
    V4.nCuadro = V4.nCuadro + 1
    if ok and G.estado ~= "juego" and V4.nCuadro % 2 == 0 and not V3.LG.cartel and not V3.LG.estaAbierta() then
        lg.clear(0, 0, 0, 1)
        lg.setColor(1, 1, 1, 1)
        lg.draw(canvas, offX, offY, 0, escala, escala)
        return
    end
    V4.dibujoBase()
end

-- ---------------------------------------------------------------- botones
V3.V4.accionBase = accion
accion = function(a)
    local V4 = V3.V4
    if not G.nuevo and not G.popup then
        if G.estado == "titulo" then
            if a == "arriba" or a == "abajo" then   -- ahora son 3 opciones: CONTINUAR, LOGROS y FORJA
                MENU3.selT = ((MENU3.selT or 1) - 1 + ((a == "abajo") and 1 or -1)) % 3 + 1
                sonar(SFX.menu); return
            elseif a == "a" and MENU3.selT == 3 then sonar(SFX.menu); V4.FJ.pantalla(); return end
        elseif G.estado == "menu" and a == "x" and not G.confirma then sonar(SFX.menu); V4.FJ.pantalla(); return
        elseif G.estado == "juego" and V4.enPelea() then
            if a == "arriba" then V4.ponerBloque(); return elseif a == "abajo" then V4.bomba(); return end
        end
    end
    return V4.accionBase(a)
end
V3.V4.ejeBase = love.gamepadaxis
function love.gamepadaxis(...) if V3.V4.FJ.estaAbierta() then return end return V3.V4.ejeBase(...) end
-- FORJA en AJUSTES (antes de LOGROS)
V3.V4.ajustesBase = Menu.ajustes
function Menu.ajustes()
    local ops = V3.V4.ajustesBase()
    if not ops.fjPuesto then
        ops.fjPuesto = true
        table.insert(ops, #ops - 1, {n = "FORJA", col = C.naranja, f = function() V3.V4.FJ.pantalla() end})
    end
    ops[#ops - 2].n = V3.V4.FJ.textoMenu()   -- "FORJA !" si se puede fabricar algo
    return ops
end
for _, l in ipairs({V3.M.bComprar, V3.M.bInventar, V3.M.bCambiar}) do table.insert(l, 2, {"X", "FORJA"}) end

-- ---------------------------------------------------------------- LOGROS de la 4.0

function V3.V4.revisarLogros(LG)   -- (lo llama V3.LGX.revisar)
    local F = V3.V4.FJ
    if not F then return end
    LG.progreso("forja_1", F.fabricadas or 0)
    LG.progreso("forja_10", F.fabricadas or 0)
    if F.tiene("laser_ds") then LG.ganar("laser_ds") end
    LG.progreso("meteoros", F.material("meteototal"))
    LG.progreso("cobre_30", F.material("cobretotal"))
end

-- ---------------------------------------------------------------- LA FORJA: iconos y recetas
function V3.V4.ic(id, x, y, e, r, g, b)
    local im = V3.V4.img[id]
    e = e or 1
    lg.setColor(r or 1, g or 1, b or 1, 1)
    lg.draw(im, floor(x + 8 - im:getWidth() * e / 2), floor(y + 8 - im:getHeight() * e / 2), 0, e, e)
    lg.setColor(1, 1, 1, 1)
end
function V3.V4.icLaser(x, y, col)
    color(C.oscuro); lg.rectangle("fill", x + 4, y + 10, 8, 5); color(col); lg.rectangle("fill", x + 6, y + 6, 4, 5)
    color(col, 0.5); lg.rectangle("fill", x + 6, y, 4, 6); color(C.blanco); lg.rectangle("fill", x + 7, y, 2, 7)
end
V3.V4.ICONO = {
    laser_planeta = function(x, y) V3.V4.icLaser(x, y, C.naranja) end,
    laser_ds = function(x, y) V3.V4.icLaser(x, y, C.rosa) end,
    taladro_ds = function(x, y) V3.V4.ic("taladro", x, y, 1, 1, 0.6, 1) end,
    robot_minero = function(x, y) Dib.robot(x + 4, y + 2, V3.V4.COBRE, 1, true, 0) end,
    blindaje_cobre = function(x, y) V3.V4.ic("blindaje", x, y, 1) end,
    blindaje_ds = function(x, y) V3.V4.ic("blindaje", x, y, 1, 0.85, 0.55, 1) end,
    bomba_ds = function(x, y) color(C.morado); lg.circle("fill", x + 8, y + 9, 6); color(C.rosa); lg.circle("fill", x + 7, y + 8, 3); color(C.naranja); lg.rectangle("fill", x + 11, y + 1, 2, 3) end,
    pila_turbo = function(x, y) icono("pila", x + 1, y + 1, 2, C.naranja, C.rojo) end,
    bloque = function(x, y) V3.V4.ic("bloque", x, y, 1) end,
    torreta_cobre = function(x, y) V3.V4.ic("torreta", x, y, 1) end,
    engranes = function(x, y) icono("engrane", x + 1, y + 1, 2, V3.V4.COBRE) end,
    nucleo = function(x, y) color(C.rosa, 0.3); lg.circle("fill", x + 8, y + 8, 8); V3.cristal(x + 8, y + 8, 1.7) end,
    vender_meteoro = function(x, y) V3.V4.ic("meteoro", x - 3, y - 2); icono("sol", x + 7, y + 7, 1, C.amarillo) end,
    tornillo = function(x, y) V3.V4.ic("cobre", x - 3, y - 2); icono("tornillo", x + 8, y + 7, 1, C.amarillo, C.naranja) end,
}
V3.V4.RECETAS = {
    {id = "laser_planeta", nombre = "LASER DE PLANETA", cat = "ARMAS", txt = "LASER MAS ANCHO: 2 DE DANO AL REY", costo = {meteoro = 6, tornillos = 2}},
    {id = "laser_ds", nombre = "LASER DOOMSITA", cat = "ARMAS", txt = "DOBLE DE RAPIDO Y 3 DE DANO", costo = {doomsita = 30, meteoro = 12}, requiere = "laser_planeta"},
    {id = "taladro_ds", nombre = "TALADRO DOOMSITA", cat = "TALADROS", txt = "SACAS EL DOBLE DE COBRE ESTELAR", costo = {doomsita = 15, cobre = 6}},
    {id = "robot_minero", nombre = "ROBOT MINERO", cat = "TALADROS", txt = "MINA LOS ASTEROIDES EL SOLITO", costo = {cobre = 10, tornillos = 3}},
    {id = "blindaje_cobre", nombre = "BLINDAJE DE COBRE", cat = "ARMADURAS", txt = "CADA MAQUINA AGUANTA 1 GOLPE MAS", costo = {cobre = 8, meteoro = 4}},
    {id = "blindaje_ds", nombre = "BLINDAJE DOOMSITA", cat = "ARMADURAS", txt = "CADA MAQUINA AGUANTA 3 MAS", costo = {doomsita = 25, meteoro = 10}, requiere = "blindaje_cobre"},
    {id = "bomba_ds", nombre = "BOMBA DOOMSITA", cat = "MUNICION", txt = "DOOMSDAY: ABAJO ROMPE TODO", costo = {doomsita = 10, meteoro = 2}, cuantos = 2, max = 6},
    {id = "pila_turbo", nombre = "PILA TURBO", cat = "MUNICION", txt = "B DOS VECES: TODO x3 45 SEGUNDOS", costo = {cobre = 2, meteoro = 1}, cuantos = 1, max = 5},
    {id = "bloque", nombre = "BLOQUE DE PLANETA", cat = "BLOQUES", txt = "DOOMSDAY: ARRIBA TAPA LA MAQUINA", costo = {meteoro = 1, cobre = 1}, cuantos = 4, max = 12},
    {id = "torreta_cobre", nombre = "TORRETA DE COBRE", cat = "BLOQUES", txt = "DISPARA SOLA EN EL DOOMSDAY", costo = {cobre = 10, meteoro = 5}},
    {id = "engranes", nombre = "ENGRANES DE COBRE", cat = "OBJETOS", txt = "TUS MAQUINAS VAN 15% MAS RAPIDO", costo = {cobre = 12, tornillos = 3}},
    {id = "nucleo", nombre = "NUCLEO DOOMSITA", cat = "OBJETOS", txt = "TODO GANA 50% MAS PARA SIEMPRE", costo = {doomsita = 20, cobre = 8, meteoro = 8}},
    {id = "vender_meteoro", nombre = "VENDER PEDAZO", cat = "OBJETOS", txt = "EL DINERO DE 1 MINUTO DE FABRICA", costo = {meteoro = 1}, repetir = true},
    {id = "tornillo", nombre = "TORNILLO DORADO", cat = "OBJETOS", txt = "3 COBRES: 1 TORNILLO DORADO", costo = {cobre = 3}, repetir = true},
}
for _, r in ipairs(V3.V4.RECETAS) do r.icono = V3.V4.ICONO[r.id] end
function V3.V4.alFabricar(id)
    if not save then return end
    if id == "vender_meteoro" then ganar(max(200, Calc.porSegundo(true) * 60))
    elseif id == "tornillo" then save.tornillos = save.tornillos + 1 end
    guardar()
end
V3.V4.FJ = require("forja")
V3.V4.FJ.iniciar({
    juego = "robofabrica", ancho = W, alto = H,
    materiales = {
        {id = "doomsita", nombre = "DOOMSITA", corto = "DOOMSITA", col = {1, 0.35, 0.6},
         tener = function() return save and save.doomsita or 0 end,
         gastar = function(n) if save then save.doomsita = max(0, save.doomsita - n) end end},
        {id = "meteoro", nombre = "PEDAZO DE PLANETA", corto = "PLANETA", col = V3.V4.METEORO},   -- los guarda la FORJA
        {id = "cobre", nombre = "COBRE ESTELAR", corto = "COBRE", col = {0.9, 0.72, 0.5}},
        {id = "tornillos", nombre = "TORNILLOS DORADOS", corto = "TORN.", col = C.amarillo,
         tener = function() return save and save.tornillos or 0 end,
         gastar = function(n) if save then save.tornillos = max(0, save.tornillos - n) end end},
    },
    recetas = V3.V4.RECETAS,
    sonarMenu = function() sonar(SFX.menu) end,
    alFabricar = V3.V4.alFabricar,
    fondo = V3.LGX.fondo,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.oscuro, fondo = C.fondo},
})
V3.V4.FJ.enganchar()

-- ---------------------------------------------------------------- QUE HAY DE NUEVO? (lo de la 4.0 va arriba y sale una sola vez)
NV.VER = 5   -- (antes) 4
V3.V4.NUEVO = {
    {v = 5, col = C.rojo,        t = "CHOQUE DE PLANETAS!",  d = "EL DOOMSDAY NUEVO: CHOCAN DOS PLANETAS Y LLEGA EL REY CON MASCARA. HASTA EL 28 DE FEBRERO", i = function(x, y) V3.dibujarRey(x, y - 7, 0.4, false) end},
    {v = 5, col = C.naranja,     t = "LA FORJA",             d = "FABRICA LASERES, TALADROS, BLINDAJES, BOMBAS Y BLOQUES. EN EL TITULO O CON X EN EL MENU", i = function(x, y) V3.V4.ic("taladro", x - 8, y - 8) end},
    {v = 5, col = V3.V4.COBRE,   t = "COBRE ESTELAR",        d = "PASAN ASTEROIDES DE COBRE: MINALOS CON B ANTES DE QUE SE VAYAN", i = function(x, y) V3.V4.ic("cobre", x - 8, y - 8) end},
    {v = 5, col = C.amarillo,    t = "COFRES NUEVOS",        d = "DE MADERA, HIERRO, ORO Y DOOMSITA. CAEN EN PARACAIDAS CON MATERIALES", i = function(x, y) lg.setColor(1, 1, 1, 1); lg.draw(V3.V4.img.cofre.oro, x - 8, y - 7) end},
    {v = 5, col = C.cian,        t = "ZONA 11: PLANETA ROTO", d = "4 MAQUINAS NUEVAS: MAGMA, ASTEROIDES, ANILLOS Y MINI PLANETAS", i = function(x, y) icono("planeta", x - 3, y - 3, 1, C.cian, C.azul) end},
    {v = 5, col = C.verde,       t = "7 LOGROS NUEVOS",      d = "Y EL JUEGO VA MAS LIGERO EN LA CONSOLA", i = function(x, y) icono("sol", x - 3, y - 3, 1, C.verde) end},
}
for k = #V3.V4.NUEVO, 1, -1 do table.insert(NV.LISTA, 1, V3.V4.NUEVO[k]) end
-- (4.0) fin

-- MaximotOS: MENU RAPIDO (SELECT en la consola, F1 en la PC): seguir, guardar, cargar, brillo, volumen, salir, apagar
require("menurapido").poner({nombre = "ROBOFABRICA ESTELAR", guardar = function() guardar() end})
