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
local function mezcla(a, b, t) return {a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t} end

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
local function textoAncho(s, t)
    s = tostring(s)
    local w = 0
    for i = 1, #s do w = w + #glifo(s:sub(i, i))[1] + 1 end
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
}

-- (version 2) SOMBREROS y COLORES para los robots (se ganan con logros)
local SOMBREROS = {
    {n = "NINGUNO", logros = 0}, {n = "GORRA", logros = 3}, {n = "MONO", logros = 6}, {n = "CASCO", logros = 10},
    {n = "SOMBRERO DE MAGO", logros = 15}, {n = "CORONA", logros = 20}, {n = "AUREOLA", logros = 28},
}
local COLORES = {
    {n = "DE LA ZONA", logros = 0}, {n = "ROJO", logros = 2, c = C.rojo}, {n = "AZUL", logros = 4, c = C.azul},
    {n = "ROSA", logros = 8, c = C.rosa}, {n = "VERDE", logros = 12, c = C.verde}, {n = "DORADO", logros = 18, c = {1, 0.8, 0.25}},
    {n = "ARCOIRIS", logros = 25},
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
    for _, k in ipairs({"tornillos", "encHechos", "doradas", "aliens", "eventos", "sombrero", "colorRob"}) do poner(k, save[k]) end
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
    if #G.flot > 30 then table.remove(G.flot, 1) end
    G.flot[#G.flot + 1] = {txt = txt, x = x, y = y, t = 1.1, col = col or C.verde}
end

-- dibujar un icono 7x7 (cada combinacion de colores se hace imagen una sola vez: rapido en la consola)
local ICONO_CACHE = {}
local function claveColor(c) return c and string.format("%.2f,%.2f,%.2f", c[1], c[2], c[3]) or "-" end
local function icono(id, x, y, s, a, b, alfa)
    local f = ICONOS[id]
    if not f then return end
    local clave = id .. "|" .. claveColor(a) .. "|" .. claveColor(b)
    local img = ICONO_CACHE[clave]
    if not img then
        local d = love.image.newImageData(7, 7)
        local bb = b or mezcla(a, C.negro, 0.35)
        for fy = 1, 7 do
            for fx = 1, 7 do
                local ch = f[fy]:sub(fx, fx)
                local c = (ch == "a" and a) or (ch == "b" and bb) or PAL_FIJA[ch]
                if ch ~= "." and c then d:setPixel(fx - 1, fy - 1, c[1], c[2], c[3], 1) end
            end
        end
        img = lg.newImage(d)
        img:setFilter("nearest", "nearest")
        ICONO_CACHE[clave] = img
    end
    lg.setColor(1, 1, 1, alfa or 1)
    lg.draw(img, floor(x), floor(y), 0, s or 1, s or 1)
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
    if r >= NMAQ then Logro.dar("rob40") end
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
    if compradas >= NMAQ then Logro.dar("todas") end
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
        sombrero = save.sombrero, colorRob = save.colorRob, inv = save.inv}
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
local NV = {VER = 2, FILAS = 6, TXT = "2.0"}   -- TXT: la version que sale en la pantalla y en el menu de la consola (V2.0)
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
    -- cuerpo
    color(cuerpo); lg.rectangle("fill", x, top, 44, 40)
    color(claro); lg.rectangle("fill", x, top, 44, 3)
    color(mezcla(cuerpo, C.negro, 0.3)); lg.rectangle("fill", x, y - 4, 44, 4)
    -- remaches
    color(claro, 0.7)
    for _, r in ipairs({{2, 5}, {40, 5}, {2, 33}, {40, 33}}) do lg.rectangle("fill", x + r[1], top + r[2], 2, 2) end
    -- ventana con lo que fabrica
    color(C.negro); lg.rectangle("fill", x + 12, top + 7, 20, 18)
    color(zc, 0.15 + (q.on and 0.15 * abs(sin(tiempo * 5)) or 0)); lg.rectangle("fill", x + 12, top + 7, 20, 18)
    icono(maqI.ic, x + 15, top + 9, 2, maqI.a, maqI.b, compra and 1 or 0.35)
    -- lucecitas de trabajo
    for k = 0, 2 do
        local on = q.on and (floor(tiempo * 6) % 3 == k)
        color(on and C.verde or C.oscuro); lg.rectangle("fill", x + 14 + k * 6, top + 29, 4, 2)
    end
    -- boca que suelta las cosas a la cinta
    color(C.negro); lg.rectangle("fill", x + 16, y - 8, 12, 4)
end

function Dib.maquinaFantasma(x, y, precio, alcanza, z)
    local top = y - 40
    local zc = ZONAS[z].col
    color(zc, 0.08); lg.rectangle("fill", x, top, 44, 40)
    color(zc, 0.4 + 0.2 * sin(tiempo * 3))
    for k = 0, 43, 4 do lg.rectangle("fill", x + k, top, 2, 1); lg.rectangle("fill", x + k, y - 1, 2, 1) end
    for k = 0, 39, 4 do lg.rectangle("fill", x, top + k, 1, 2); lg.rectangle("fill", x + 43, top + k, 1, 2) end
    texto("?", x + 20, top + 10, 2, zc, 0.8)
    local t = dinero(precio)
    texto(t, x + 22 - textoAncho(t) / 2, top + 26, 1, alcanza and C.verde or C.gris)
end

function Dib.escena()
    local z = save.zona
    local Z = ZONAS[z]
    local y0, y1 = 34, 148
    -- pared
    color(Z.pared); lg.rectangle("fill", 0, y0, W, y1 - y0)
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
                local nvTxt = "NV" .. save.nv[i]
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
            color(dorada and {1, 0.95, 0.5} or C.amarillo); lg.rectangle("fill", cx - 4, cy - 3, 9, 8)
            color(dorada and C.blanco or C.naranja); lg.rectangle("fill", cx, cy - 3, 1, 8); lg.rectangle("fill", cx - 4, cy, 9, 1)
            color(C.blanco, 0.4 + 0.4 * abs(sin(tiempo * 8))); lg.rectangle("line", cx - 5.5, cy - 4.5, 12, 11)
            if dorada then
                for k = 0, 3 do
                    local a = tiempo * 3 + k * math.pi / 2
                    color(C.amarillo, 0.8); lg.rectangle("fill", floor(cx + cos(a) * 11), floor(cy + 1 + sin(a) * 8), 1, 1)
                end
            end
        end
        if (floor(tiempo * 4) % 2 == 0) or c.t > 4 then
            Dib.boton("B", cx - 13, cy + 8); texto(floor(c.t + 1) .. "S", cx - 4, cy + 9, 1, C.blanco)
        end
    end
end

function Dib.hud()
    color(C.panel); lg.rectangle("fill", 0, 0, W, 33)
    color(C.oscuro); lg.rectangle("fill", 0, 17, W, 1)
    -- dinero
    local d = dinero(save.dinero)
    textoSombra(d, 4, 4, 2, C.amarillo)
    -- por segundo
    local ps = Calc.porSegundo()
    local t = "+" .. dinero(ps) .. "/S"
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
    local lineas = {{"ROBOTS " .. Calc.robots() .. "/" .. NMAQ, C.cian}}
    if save.estrellas > 0 then lineas[#lineas + 1] = {save.estrellas .. " ESTRELLAS", C.amarillo} end
    if save.tornillos > 0 then lineas[#lineas + 1] = {save.tornillos .. " TORNILLOS DORADOS", C.naranja} end
    local l = lineas[floor(tiempo / 3) % #lineas + 1]
    texto(l[1], W - 4 - textoAncho(l[1]), 10, 1, l[2])
    -- barra de la zona
    local z = save.zona
    local Z = ZONAS[z]
    color(Z.col, 0.18); lg.rectangle("fill", 0, 18, W, 15)
    local nombre = "ZONA " .. z .. ": " .. Z.nombre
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
        local nt = "NIVEL " .. nv
        texto(nt, W - 4 - textoAncho(nt), y + 5, 1, C.blanco)
        texto("HACE " .. maqI.cosa .. ": " .. dinero(pago) .. " CADA " .. string.format("%.1f", t) .. " S", 25, y + 13, 1, C.blanco, 0.85)
        local hs = Eco.siguienteHito(nv)
        if hs then texto("EN NIVEL " .. hs .. " GANA x2 (" .. (hs - nv) .. " MAS)", 25, y + 20, 1, C.amarillo, 0.8)
        else texto("NIVEL MAXIMO! ES UNA MAQUINA LEGENDARIA", 25, y + 20, 1, C.amarillo) end
    else
        texto("FABRICA " .. maqI.cosa, 25, y + 13, 1, C.blanco, 0.85)
        texto("TODAVIA NO ES TUYA", 25, y + 20, 1, C.gris)
    end
    -- tres botones grandes
    local by = y + 30
    local function caja(x, letra, titulo, sub, puede, col)
        Dib.panel(x, by, 74, 30, puede and col or C.oscuro, C.panel2)
        Dib.boton(letra, x + 3, by + 3)
        texto(titulo, x + 13, by + 4, 1, puede and C.blanco or C.gris)
        if sub then texto(sub, x + 37 - textoAncho(sub) / 2, by + 17, 1, puede and col or C.gris) end
    end
    if nv == 0 then
        -- (antes) local pr = Eco.base(i)
        local pr = Precio.maq(i)
        caja(4, "A", "COMPRAR", dinero(pr), save.dinero >= pr, C.verde)
        caja(83, "X", "MEJORAR", "-", false, C.azul)
        caja(162, "Y", "ROBOT", "-", false, C.amarillo)
    else
        local q = G.maq[i]
        local auto = save.robot[i]
        caja(4, "A", auto and "EMPUJAR" or "FABRICAR", auto and "+" .. (20 + 10 * save.mej.toque) .. "%" or (q.on and "TRABAJANDO" or "APRIETA!"), true, C.verde)
        if nv < NIVEL_MAX then
            -- (antes) local pr = Eco.mejora(i, nv)
            local pr = Precio.mejora(i, nv)
            caja(83, "X", "MEJORAR", dinero(pr), save.dinero >= pr, C.azul)
        else caja(83, "X", "MEJORAR", "MAXIMO", false, C.azul) end
        if auto then caja(162, "Y", "ROBOT", "TRABAJANDO", true, C.cian)
        -- (antes) else local pr = Eco.robot(i); caja(162, "Y", "ROBOT", dinero(pr), save.dinero >= pr, C.amarillo) end
        else local pr = Precio.robot(i); caja(162, "Y", "ROBOT", dinero(pr), save.dinero >= pr, C.amarillo) end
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
        Dib.botones({{"START", "MENU"}, {"B", "CAJAS"}, {"< >", "MAQUINA"}}, y)
    end
end

function Dib.efectos()
    for _, p in ipairs(G.parts) do color(p.col, min(1, p.t * 2)); lg.rectangle("fill", floor(p.x), floor(p.y), 1, 1) end
    for _, f in ipairs(G.flot) do texto(f.txt, f.x, f.y, 1, f.col, min(1, f.t * 2)) end
end

function Dib.aviso()
    if G.aviso then
        local a = G.aviso
        local l = envolver(a.txt, W - 24)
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
    local ics = {"tuerca", "chip", "hongo", "cristal", "cohete", "sol", "engrane", "gema"}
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
            local l = envolver(m.txt(nv), W - 32)
            for q = 1, min(2, #l) do texto(l[q], 14, y + 10 + (q - 1) * 6, 1, C.blanco, 0.7) end
            local pr = (nv >= m.max) and "MAXIMO" or textoPrecio(precioDe(m))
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
        Dib.tienda(MEJORAS, y0, function(m) return save.mej[m.id] end, Calc.mejoraPrecio,
            function(p) return save.dinero >= p end, dinero, C.amarillo)
        Dib.botones({{"A", "COMPRAR"}, {"B", "VOLVER"}}, H - 16)
    elseif M.tab == Menu.INV then
        local t = "TORNILLOS DORADOS: " .. save.tornillos
        local tx = (W - textoAncho(t) - 10) / 2
        icono("tornillo", tx, y0 - 1, 1, C.amarillo, C.naranja)
        texto(t, tx + 10, y0, 1, C.amarillo)
        Dib.tienda(INVENTOS, y0, function(m) return save.inv[m.id] end, Calc.inventoPrecio,
            function(p) return save.tornillos >= p end, function(p) return p .. " TORN." end, C.cian)
        Dib.botones({{"A", "INVENTAR"}, {"B", "VOLVER"}}, H - 16)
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
            local l = envolver(Enc.texto(e), W - 50)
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
        Dib.botones({{"A", "CAMBIAR"}, {"B", "VOLVER"}}, H - 16)
    elseif M.tab == Menu.LOG then
        local n = Calc.logros()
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
                color(ok and C.amarillo or C.oscuro); lg.circle("fill", 19, y + 8, 5)
                color(ok and C.naranja or C.panel); lg.circle("fill", 19, y + 8, 3)
                texto(L.n, 28, y + 3, 1, ok and C.amarillo or C.gris)
                texto(L.d, 28, y + 10, 1, C.blanco, ok and 0.8 or 0.45)
                if ok then texto("LISTO!", W - 14 - textoAncho("LISTO!"), y + 3, 1, C.verde) end
            end
        end
        Dib.botones({{"^ V", "VER MAS"}, {"B", "VOLVER"}}, H - 16)
    elseif M.tab == Menu.NOVA then
        local cx, cy = W / 2, 76
        for r = 30, 6, -6 do color(ARCOIRIS[(r / 6 + floor(tiempo * 6)) % 6 + 1], 0.25); lg.circle("fill", cx, cy, r + sin(tiempo * 3) * 2) end
        color(C.blanco); lg.circle("fill", cx, cy, 5)
        textoCentro("SUPERNOVA", 112, 2, C.amarillo)
        local nuevas = Calc.estrellasNuevas()
        local l = {"TU ESTACION EXPLOTA Y EMPIEZAS DE NUEVO,", "PERO GANAS ESTRELLAS: CADA UNA DA", "+10% DE DINERO PARA SIEMPRE.",
            "TE QUEDAS CON LOGROS, ESTRELLAS,", "TORNILLOS DORADOS E INVENTOS."}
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
            local y = y0 + 2 + (k - 1) * 14
            local sel = k == M.sel
            color(sel and C.panel2 or C.panel); lg.rectangle("fill", 30, y, W - 60, 12)
            if sel then color(C.amarillo); lg.rectangle("line", 30.5, y + 0.5, W - 61, 11) end
            textoCentro(op.n, y + 4, 1, sel and C.amarillo or C.blanco)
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
        if a == "a" or a == "start" then entrarAlJuego() end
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

-- MaximotOS: MENU RAPIDO (SELECT en la consola, F1 en la PC): seguir, guardar, cargar, brillo, volumen, salir, apagar
require("menurapido").poner({nombre = "ROBOFABRICA ESTELAR", guardar = function() guardar() end})
