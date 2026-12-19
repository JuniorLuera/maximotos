-- =====================================================================
-- RAIZ PROFUNDA  -  juego original para MaximotOS (LOVE 11.5)
-- (idea de Maximo) "un mundo con un arbol gigante con cuevas, enemigos y recursos"
-- =====================================================================
-- Eres RAMI, un nino explorador que vive dentro del ARBOL GIGANTE.
-- (idea de Maximo) el tronco es hueco: el arbol te deja construir adentro de el.
--   * EXCAVA la tierra, la piedra y las raices (B). Junta madera, piedra,
--     cobre, hierro, ambar, luzita, hongos de luz y bayas.
--   * CONSTRUYE: elige un bloque con L1/R1 y ponlo con B donde no haya nada.
--   * FABRICA (X): tablas, escaleras, faroles, picos, espadas, botas resorte,
--     corazones de hoja y jugo de bayas.
--   * EXPLORA las cuevas debajo del arbol: babosas de lodo, polillas sombra
--     y escarabajos de roca. Abajo de todo duerme la LARVA REINA, que cuida
--     el CORAZON DE SAVIA del arbol.
--   * MISIONES arriba de la pantalla te dicen que hacer despues.
-- Consola: cruceta mueve y apunta (arriba/abajo = picar arriba/abajo),
--          A salta, B pica / pega / pone bloque, X fabricar, Y tomar jugo,
--          L1/R1 cambia el bloque, START pausa, SELECT menu rapido, SELECT+START salir
-- PC:      flechas/WASD, Z o espacio = A, X = B, C = X, V = Y, Q/E = L1/R1,
--          Enter = START, F1 = menu rapido, F11 pantalla completa
-- Todo (dibujos, mundo, musica y sonidos) sale de este codigo: nada copiado.
-- =====================================================================
-- local W, H = 320, 240   (antes: pantalla fija de 640x480)
-- (pedido de Maximo) la pantalla del juego se ajusta a la consola: en la de 800x800 son 400x400 x 2,
-- en una de 720x720 son 360x360 x 2 y en una tele 1080p son 480x270 x 4. Siempre llena la pantalla.
local W, H
do
    local sw, sh = love.graphics.getDimensions()
    local e = math.max(1, math.floor(math.min(sw / 320, sh / 240)))
    W, H = math.floor(sw / e), math.floor(sh / e)
end
-- los menus se dibujan en una cajita de 320x240 en medio de la pantalla
local function caja(f, ...)
    local w, h = W, H
    love.graphics.push()
    love.graphics.translate(math.floor((w - 320) / 2), math.floor((h - 240) / 2))
    W, H = 320, 240
    f(...)
    W, H = w, h
    love.graphics.pop()
end
local canvas
local escala, offX, offY = 2, 0, 0
local tiempo = 0
local floor, min, max, sin, cos, abs, sqrt = math.floor, math.min, math.max, math.sin, math.cos, math.abs, math.sqrt
local lg = love.graphics
local rnd = love.math.random

local C = {
    negro = {0, 0, 0}, blanco = {1, 1, 1}, gris = {0.6, 0.6, 0.66}, oscuro = {0.14, 0.12, 0.1},
    rojo = {1, 0.3, 0.3}, naranja = {1, 0.62, 0.2}, amarillo = {1, 0.88, 0.3}, verde = {0.4, 0.9, 0.4},
    verdeO = {0.15, 0.45, 0.2}, azul = {0.35, 0.6, 1}, cian = {0.45, 0.95, 1}, morado = {0.7, 0.45, 1},
    cafe = {0.55, 0.36, 0.2}, crema = {1, 0.95, 0.82}, panel = {0.09, 0.07, 0.05}, panel2 = {0.2, 0.15, 0.1},
}
local ARCOIRIS = {{0.5, 0.95, 0.35}, {0.35, 0.8, 0.3}, {0.95, 0.75, 0.3}, {0.8, 0.5, 0.25}, {0.45, 0.95, 0.75}, {1, 0.85, 0.35}}
local function color(c, a) lg.setColor(c[1], c[2], c[3], a or 1) end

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


-- =====================================================================
-- SONIDOS Y MUSICA (generados aqui mismo)
-- =====================================================================
local Son = {sfx = {}, musica = nil}
local S      -- el estado de la partida (se llena en Partida.nueva / Partida.cargar)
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
local function ruido() return rnd() * 2 - 1 end
function Son.cargar()
    local s = Son.sfx
    s.pica   = generar(0.05, function(t) return ruido() * 0.7 + cuadrada(180, t) * 0.3 end, 0.16)
    s.rompe  = generar(0.14, function(t, p) return ruido() * (1 - p) + cuadrada(120 - p * 60, t) * 0.4 end, 0.2)
    s.pone   = generar(0.07, function(t) return cuadrada(330, t) * 0.6 + ruido() * 0.2 end, 0.14)
    s.salto  = generar(0.12, function(t, p) return cuadrada(300 + p * 500, t) end, 0.09)
    s.golpe  = generar(0.1, function(t, p) return cuadrada(500 - p * 300, t) * 0.5 + ruido() * 0.4 end, 0.18)
    s.dano   = generar(0.25, function(t, p) return cuadrada(220 - p * 120, t) end, 0.2)
    s.toma   = generar(0.08, function(t) return cuadrada(t < 0.04 and 880 or 1175, t) end, 0.08)
    s.fabrica = generar(0.35, function(t) local n = {523, 659, 784, 1047}; return cuadrada(n[min(4, floor(t / 0.08) + 1)], t) end, 0.14)
    s.error  = generar(0.15, function(t) return cuadrada(130, t) end, 0.15)
    s.mision = generar(0.7, function(t) local n = {587, 740, 880, 1175, 880, 1175}; return cuadrada(n[min(6, floor(t / 0.1) + 1)], t) end, 0.15)
    s.muere  = generar(0.3, function(t, p) return ruido() * (1 - p) * 0.6 + cuadrada(400 - p * 300, t) * 0.4 end, 0.16)
    s.menu   = generar(0.04, function(t) return cuadrada(700, t) end, 0.08)
    s.jefe   = generar(1.0, function(t, p) return cuadrada(90 + sin(t * 20) * 30, t) * 0.7 + ruido() * 0.3 end, 0.22)
    s.gana   = generar(1.4, function(t) local n = {523, 659, 784, 1047, 784, 1047, 1319}; return cuadrada(n[min(7, floor(t / 0.18) + 1)], t) end, 0.16)
    -- musica: cancion tranquila del bosque (original), onda triangular + bajo suave
    local sr, bpm = 22050, 96
    local paso = 60 / bpm / 2
    local mel = {69, 72, 76, 74, 72, 69, 67, 69, 72, 74, 76, 79, 76, 74, 72, 74,
                 69, 72, 76, 81, 79, 76, 74, 72, 74, 72, 69, 67, 69, 0, 69, 0}
    local baj = {45, 45, 41, 41, 43, 43, 40, 40}
    local n = floor(#mel * paso * sr)
    local sd = love.sound.newSoundData(n, sr, 16, 1)
    local function hz(m) return 440 * 2 ^ ((m - 69) / 12) end
    for i = 0, n - 1 do
        local t = i / sr
        local k = floor(t / paso)
        local tt = t - k * paso
        local v = 0
        local m = mel[k % #mel + 1]
        if m > 0 then
            local f = hz(m)
            local ph = (t * f) % 1
            v = (abs(ph * 4 - 2) - 1) * 0.07 * max(0, 1 - tt / paso * 0.8)
        end
        local fb = hz(baj[floor(k / 4) % #baj + 1])
        v = v + sin(2 * math.pi * fb * t) * 0.06
        if k % 2 == 1 and tt < 0.02 then v = v + ruido() * 0.025 end
        sd:setSample(i, v)
    end
    Son.musica = love.audio.newSource(sd, "static")
    Son.musica:setLooping(true)
    Son.musica:setVolume(0.8)
end
local function sonar(nombre)
    local s = Son.sfx[nombre]
    if not s then return end
    s:stop(); s:play()
end

-- =====================================================================
-- BLOQUES Y OBJETOS
-- =====================================================================
local TS = 10                 -- tamano de un bloque en pixeles
local MW, MH = 200, 170       -- el mundo: 200 x 170 bloques
local SUP = 45                -- la altura del suelo junto al arbol
local ARBOL = 100             -- la columna del centro del arbol gigante
local T = {
    [0] = {n = "AIRE"},
    {n = "PASTO", solido = true, dur = 0.45, poder = 0, da = "tierra", col = {0.35, 0.75, 0.3}},
    {n = "TIERRA", solido = true, dur = 0.45, poder = 0, da = "tierra", col = {0.5, 0.33, 0.2}},
    {n = "PIEDRA", solido = true, dur = 1.1, poder = 1, da = "piedra", col = {0.5, 0.5, 0.55}},
    {n = "MADERA", solido = true, dur = 0.8, poder = 0, da = "madera", col = {0.55, 0.36, 0.2}},
    {n = "HOJAS", dur = 0.15, poder = 0, da = "hoja", col = {0.25, 0.6, 0.25}},
    {n = "RAIZ", solido = true, dur = 0.9, poder = 0, da = "madera", col = {0.62, 0.5, 0.32}},
    {n = "COBRE", solido = true, dur = 1.5, poder = 1, da = "cobre", col = {0.9, 0.5, 0.25}},
    {n = "HIERRO", solido = true, dur = 2.0, poder = 2, da = "hierro", col = {0.8, 0.78, 0.72}},
    {n = "AMBAR", solido = true, dur = 2.2, poder = 2, da = "ambar", col = {1, 0.7, 0.15}, luz = 0.4},
    {n = "LUZITA", solido = true, dur = 2.6, poder = 3, da = "luzita", col = {0.4, 0.95, 1}, luz = 0.8},
    {n = "ROCA NEGRA", solido = true, dur = 3.0, poder = 4, da = "piedra", col = {0.25, 0.18, 0.3}},
    {n = "HONGO LUZ", dur = 0.1, poder = 0, da = "hongo", col = {0.4, 1, 0.8}, luz = 0.7},
    {n = "TABLAS", solido = true, dur = 0.6, poder = 0, da = "tablas", col = {0.75, 0.55, 0.3}},
    {n = "LADRILLO", solido = true, dur = 1.3, poder = 1, da = "ladrillo", col = {0.7, 0.35, 0.3}},
    {n = "ESCALERA", esc = true, dur = 0.25, poder = 0, da = "escalera", col = {0.7, 0.5, 0.3}},
    {n = "FAROL", dur = 0.2, poder = 0, da = "farol", col = {1, 0.9, 0.4}, luz = 1},
    {n = "CORAZON DE SAVIA", dur = 999, poder = 99, col = {0.6, 1, 0.4}, luz = 1},
    {n = "ARBUSTO", dur = 0.15, poder = 0, da = "baya", cant = 2, col = {0.85, 0.2, 0.3}},
    {n = "LECHO", solido = true, dur = 999, poder = 99, col = {0.05, 0.05, 0.1}},
    {n = "CORTEZA", solido = true, dur = 1.0, poder = 0, da = "madera", col = {0.4, 0.26, 0.15}},
    [24] = {n = "FLORES", dur = 0.05, poder = 0, col = {1, 0.5, 0.6}},
    -- (idea de Maximo) cofres del tesoro escondidos en las cuevas: se abren picandolos (B)
    [26] = {n = "COFRE DEL TESORO", dur = 0.35, poder = 0, col = {1, 0.75, 0.25}, luz = 0.3, tesoro = true},
    -- (idea de Maximo) MESA DE TRABAJO y HORNO: para fabricar las cosas buenas tienes que estar cerca
    [27] = {n = "MESA DE TRABAJO", dur = 0.4, poder = 0, da = "mesa", col = {0.7, 0.5, 0.28}},
    [28] = {n = "HORNO", dur = 0.8, poder = 0, da = "horno", col = {0.5, 0.48, 0.5}, luz = 0.55},
    -- (ideas de Maximo, version 2) baul, minerales nuevos, muros y vigas para minas, semillas de corazon
    [29] = {n = "BAUL", dur = 0.5, poder = 0, col = {0.5, 0.34, 0.2}, baul = true},
    [30] = {n = "CARBON", solido = true, dur = 1.2, poder = 1, da = "carbon", col = {0.16, 0.16, 0.18}},
    [31] = {n = "PLATA", solido = true, dur = 2.0, poder = 2, da = "plata", col = {0.8, 0.87, 0.97}},
    [32] = {n = "RUBI", solido = true, dur = 2.6, poder = 3, da = "rubi", col = {0.95, 0.15, 0.3}, luz = 0.35},
    [33] = {n = "ESMERALDA", solido = true, dur = 2.6, poder = 3, da = "esmeralda", col = {0.2, 0.9, 0.45}, luz = 0.35},
    [34] = {n = "MURO DE MADERA", dur = 0.3, poder = 0, da = "muro", col = {0.33, 0.21, 0.12}},
    [35] = {n = "VIGA", dur = 0.4, poder = 0, da = "viga", col = {0.6, 0.4, 0.2}},
    [36] = {n = "SEMILLA DE CORAZON", dur = 0.5, poder = 0, col = {1, 0.25, 0.35}, luz = 0.6, vidaMas = true},
    -- (ideas de Maximo, version 3) LUGARES NUEVOS: la nieve, el desierto, la piramide y el castillo de hielo
    [37] = {n = "NIEVE", solido = true, dur = 0.4, poder = 0, da = "nieve", col = {0.93, 0.96, 1}},
    [38] = {n = "HIELO", solido = true, dur = 0.7, poder = 1, da = "hielo", col = {0.6, 0.85, 1}},
    [39] = {n = "ARENA", solido = true, dur = 0.35, poder = 0, da = "arena", col = {0.93, 0.82, 0.5}},
    [40] = {n = "ARENISCA", solido = true, dur = 1.0, poder = 1, da = "arenisca", col = {0.85, 0.68, 0.4}},
    [41] = {n = "CACTUS", dur = 0.3, poder = 0, da = "cactus", col = {0.3, 0.65, 0.3}},
    [42] = {n = "HOJAS NEVADAS", dur = 0.15, poder = 0, da = "hoja", col = {0.8, 0.9, 0.95}},
    [43] = {n = "ORO", solido = true, dur = 2.0, poder = 2, da = "oro", col = {1, 0.82, 0.2}, luz = 0.3},
    [44] = {n = "CRISTAL DE HIELO", solido = true, dur = 2.2, poder = 2, da = "cristal", col = {0.55, 0.95, 1}, luz = 0.5},
    [45] = {n = "ARENISCA TALLADA", solido = true, dur = 1.4, poder = 1, da = "arenisca", col = {0.8, 0.62, 0.35}},
    [46] = {n = "MURO DE ARENISCA", dur = 0.4, poder = 0, da = "arenisca", col = {0.55, 0.42, 0.25}},
}
local BLOQ_N = 47
local MURO_TIERRA, MURO_PIEDRA, MURO_MADERA, HIERBA = 21, 22, 23, 25
local PICOS = {"PICO DE MADERA", "PICO DE COBRE", "PICO DE HIERRO", "PICO DE LUZITA"}
local ESPADAS = {"RAMA", "ESPADA DE COBRE", "ESPADA DE HIERRO", "ESPADA DE LUZITA", "ESPADA DE ESCARCHA"}
local GOLPE = {1, 2, 3, 5, 7}
local COL_HERR = {{0.6, 0.4, 0.22}, {0.95, 0.55, 0.25}, {0.85, 0.85, 0.9}, {0.45, 0.95, 1}, {0.75, 0.97, 1}}
local BLOQUEA = {0.25, 0.34, 0.5, 0.62}   -- cuantos golpes no te duelen con cada armadura
local COL_ARM = {{0.95, 0.55, 0.25}, {0.85, 0.85, 0.9}, {0.45, 0.95, 1}, {0.95, 0.75, 0.3}}
local BASTONES = {"BASTON DE CHISPAS", "BASTON DE FUEGO", "BASTON ESMERALDA"}
-- 4 flecha, 5 bumeran, 6 pluma del buhito, 7 bola de nieve del pinguinito
local COL_MAGIA = {{1, 0.9, 0.4}, {1, 0.45, 0.15}, {0.3, 1, 0.5}, {0.85, 0.7, 0.45}, {1, 0.8, 0.25}, {0.9, 0.85, 0.75}, {0.95, 0.98, 1}}
-- (version 3) las armas que disparan: van en la barra como el baston
local ARMAS = {baston = true, arco = true, bumeran = true}
local VIDA_MAX = 15

local ITEM = {
    madera = {n = "MADERA", tile = 4}, tablas = {n = "TABLAS", tile = 13}, tierra = {n = "TIERRA", tile = 2},
    piedra = {n = "PIEDRA", tile = 3}, ladrillo = {n = "LADRILLO", tile = 14}, escalera = {n = "ESCALERA", tile = 15},
    farol = {n = "FAROL", tile = 16}, hongo = {n = "HONGO LUZ", tile = 12}, hoja = {n = "HOJAS", tile = 5},
    cobre = {n = "COBRE", icono = 7}, hierro = {n = "HIERRO", icono = 8}, ambar = {n = "AMBAR", icono = 9},
    luzita = {n = "LUZITA", icono = 10}, baya = {n = "BAYAS", icono = 18}, gel = {n = "GEL"}, jugo = {n = "JUGO DE BAYAS"},
    mesa = {n = "MESA DE TRABAJO", tile = 27}, horno = {n = "HORNO", tile = 28},
    baul = {n = "BAUL", tile = 29}, muro = {n = "MURO DE MADERA", tile = 34}, viga = {n = "VIGA", tile = 35},
    carbon = {n = "CARBON", icono = 30}, plata = {n = "PLATA", icono = 31}, rubi = {n = "RUBI", icono = 32},
    esmeralda = {n = "ESMERALDA", icono = 33}, polvo = {n = "POLVO MAGICO"},
    -- (version 3)
    nieve = {n = "NIEVE", tile = 37}, hielo = {n = "HIELO", tile = 38}, arena = {n = "ARENA", tile = 39},
    arenisca = {n = "ARENISCA", tile = 40}, cactus = {n = "CACTUS", tile = 41},
    oro = {n = "ORO", icono = 43}, cristal = {n = "CRISTAL DE HIELO", icono = 44},
    flecha = {n = "FLECHAS"}, escama = {n = "ESCAMA DE GUSANO"}, escarcha = {n = "CORAZON DE ESCARCHA"},
}
-- (version 3) las mascotas que te acompanan
MASCOTAS = {perrito = {n = "PERRITO"}, buho = {n = "BUHITO"}, slime = {n = "SLIME AMIGO"}, pinguino = {n = "PINGUINITO"}}
Mas = {x = 0, y = 0, vx = 0, vy = 0, w = 7, h = 6, t = 0, cd = 0, dir = 1}
local ORDEN = {"madera", "tablas", "tierra", "piedra", "ladrillo", "escalera", "farol", "mesa", "horno", "hongo", "hoja",
    "baul", "muro", "viga", "cobre", "hierro", "ambar", "luzita", "carbon", "plata", "rubi", "esmeralda",
    "baya", "gel", "jugo", "polvo", "nieve", "hielo", "arena", "arenisca", "cactus", "oro", "cristal", "flecha", "escama", "escarcha"}

-- (idea de Maximo) en = "mesa" o "horno": solo se fabrica cerca de una MESA DE TRABAJO o de un HORNO
local RECETAS = {
    {n = "TABLAS X4", d = "PARA CONSTRUIR TU CASA", da = "tablas", cant = 4, pide = {{"madera", 1}}},
    {n = "MESA DE TRABAJO", d = "CERCA DE ELLA HACES PICOS Y ESPADAS", da = "mesa", cant = 1, pide = {{"tablas", 8}}},
    {n = "ESCALERA X4", d = "PARA SUBIR Y BAJAR", da = "escalera", cant = 4, pide = {{"tablas", 2}}},
    {n = "FAROL X2", d = "ALUMBRA LAS CUEVAS", da = "farol", cant = 2, pide = {{"tablas", 1}, {"hongo", 1}}},
    {n = "JUGO DE BAYAS", d = "CON Y TE CURA 3 CORAZONES", da = "jugo", cant = 1, pide = {{"baya", 3}}},
    {n = "HORNO", d = "CERCA DE EL HACES HIERRO Y LUZITA", da = "horno", cant = 1, en = "mesa", pide = {{"piedra", 12}, {"madera", 3}}},
    {n = "LADRILLO X2", d = "BLOQUE BONITO Y FUERTE", da = "ladrillo", cant = 2, en = "horno", pide = {{"piedra", 2}}},
    {n = "PICO DE COBRE", d = "PICA MAS RAPIDO Y ROMPE HIERRO", pico = 2, en = "mesa", pide = {{"cobre", 6}, {"tablas", 4}}},
    {n = "ESPADA DE COBRE", d = "PEGA 2 DE DANO", espada = 2, en = "mesa", pide = {{"cobre", 5}, {"tablas", 2}}},
    {n = "PICO DE HIERRO", d = "MUY RAPIDO. ROMPE LUZITA", pico = 3, en = "horno", pide = {{"hierro", 8}, {"tablas", 4}}},
    {n = "ESPADA DE HIERRO", d = "PEGA 3 DE DANO", espada = 3, en = "horno", pide = {{"hierro", 7}, {"tablas", 2}}},
    {n = "BOTAS RESORTE", d = "SALTAS MUCHO MAS ALTO", botas = true, en = "horno", pide = {{"hierro", 4}, {"gel", 5}}},
    {n = "CORAZON DE HOJA", d = "UN CORAZON MAS DE VIDA", vida = true, en = "mesa", pide = {{"ambar", 3}, {"hoja", 10}}},
    {n = "PICO DE LUZITA", d = "EL MAS RAPIDO. ROMPE ROCA NEGRA", pico = 4, en = "horno", pide = {{"luzita", 8}, {"ambar", 4}}},
    {n = "ESPADA DE LUZITA", d = "PEGA 5 DE DANO", espada = 4, en = "horno", pide = {{"luzita", 7}, {"ambar", 3}}},
    -- (ideas de Maximo, version 2)
    {n = "BAUL", d = "GUARDA TUS COSAS. PICALO PARA ABRIRLO", da = "baul", cant = 1, en = "mesa", pide = {{"tablas", 8}, {"cobre", 2}}},
    {n = "MURO DE MADERA X4", d = "PARED DE ATRAS PARA TUS MINAS Y CASAS", da = "muro", cant = 4, en = "mesa", pide = {{"tablas", 1}}},
    {n = "VIGA X2", d = "POSTE DE MADERA PARA TUS MINAS", da = "viga", cant = 2, en = "mesa", pide = {{"madera", 1}}},
    {n = "FAROL X4", d = "CON CARBON SALEN MAS FAROLES", da = "farol", cant = 4, pide = {{"tablas", 1}, {"carbon", 1}}},
    {n = "ARMADURA DE COBRE", d = "1 DE CADA 4 GOLPES NO TE DUELE", armadura = 1, en = "mesa", pide = {{"cobre", 10}}},
    {n = "ARMADURA DE HIERRO", d = "1 DE CADA 3 GOLPES NO TE DUELE", armadura = 2, en = "horno", pide = {{"hierro", 12}, {"carbon", 2}}},
    {n = "ARMADURA DE LUZITA", d = "LA MITAD DE LOS GOLPES NO TE DUELEN", armadura = 3, en = "horno", pide = {{"luzita", 10}, {"ambar", 2}}},
    {n = "BASTON DE CHISPAS", d = "MAGIA: DISPARA CHISPAS (2 DE DANO)", baston = 1, en = "mesa", pide = {{"tablas", 3}, {"ambar", 2}, {"polvo", 2}}},
    {n = "BASTON DE FUEGO", d = "MAGIA: BOLAS DE FUEGO (4 DE DANO)", baston = 2, en = "horno", pide = {{"plata", 4}, {"rubi", 4}, {"polvo", 4}}},
    {n = "BASTON ESMERALDA", d = "MAGIA: 3 HOJAS A LA VEZ (3 DE DANO)", baston = 3, en = "horno", pide = {{"esmeralda", 5}, {"luzita", 3}, {"polvo", 5}}},
    -- (ideas de Maximo, version 3) armas, armadura y MASCOTAS
    {n = "FLECHAS X10", d = "PARA EL ARCO", da = "flecha", cant = 10, en = "mesa", pide = {{"tablas", 1}, {"piedra", 2}}},
    {n = "ARCO", d = "DISPARA FLECHAS LEJOS (3 DE DANO)", arma = "arco", en = "mesa", pide = {{"tablas", 4}, {"hoja", 6}}},
    {n = "BUMERAN", d = "LO LANZAS Y REGRESA SOLITO (3 DE DANO)", arma = "bumeran", en = "mesa", pide = {{"tablas", 3}, {"oro", 3}}},
    {n = "ESPADA DE ESCARCHA", d = "LA MAS FUERTE: 7 DE DANO", espada = 5, en = "horno", pide = {{"escarcha", 1}, {"cristal", 6}}},
    {n = "ARMADURA DE ESCAMAS", d = "CASI 2 DE CADA 3 GOLPES NO TE DUELEN", armadura = 4, en = "horno", pide = {{"escama", 6}, {"oro", 4}}},
    {n = "FAROL X6", d = "CON CRISTAL DE HIELO SALEN 6", da = "farol", cant = 6, pide = {{"tablas", 1}, {"cristal", 1}}},
    {n = "PERRITO", d = "MASCOTA: TE SIGUE Y MUERDE A LOS BICHOS", mascota = "perrito", en = "mesa", pide = {{"baya", 6}, {"madera", 2}}},
    {n = "BUHITO", d = "MASCOTA: VUELA Y LES TIRA PLUMAS", mascota = "buho", en = "mesa", pide = {{"hoja", 8}, {"polvo", 3}}},
    {n = "SLIME AMIGO", d = "MASCOTA: TE CURA UN CORAZON SEGUIDO", mascota = "slime", en = "mesa", pide = {{"gel", 10}, {"jugo", 1}}},
    {n = "PINGUINITO", d = "MASCOTA: LANZA BOLAS DE NIEVE", mascota = "pinguino", en = "mesa", pide = {{"nieve", 10}, {"cristal", 2}}},
}
local ESTACION = {mesa = 27, horno = 28}

local MISIONES = {
    {t = "JUNTA 10 MADERA (PICA LOS ARBOLITOS)", ok = function() return (S.stats.madera or 0) >= 10 end},
    {t = "FABRICA TABLAS Y UNA ESCALERA (X)", ok = function() return (S.stats.escalera or 0) >= 1 end},
    {t = "BAJA Y JUNTA 6 COBRE", ok = function() return (S.stats.cobre or 0) >= 6 end},
    {t = "FABRICA UN PICO DE COBRE (CERCA DE LA MESA)", ok = function() return S.pico >= 2 end},
    {t = "BAJA A 50 METROS DE PROFUNDIDAD", ok = function() return S.maxProf >= 50 end},
    {t = "FABRICA UN PICO DE HIERRO", ok = function() return S.pico >= 3 end},
    {t = "ENCUENTRA LUZITA (BRILLA AZUL, MUY ABAJO)", ok = function() return (S.stats.luzita or 0) >= 1 end},
    {t = "FABRICA UN PICO DE LUZITA", ok = function() return S.pico >= 4 end},
    {t = "ROMPE LA ROCA NEGRA Y VENCE A LA LARVA REINA", ok = function() return S.jefe end},
    {t = "TOCA EL CORAZON DE SAVIA", ok = function() return S.gano end},
    {t = "MUNDO LIBRE: CONSTRUYE LO QUE QUIERAS!", ok = function() return false end},
}

-- =====================================================================
-- EL MAPA
-- =====================================================================
local Mapa = {t = {}, cielo = {}, sup = {}}
local function tile(x, y)
    if x < 0 or x >= MW or y >= MH then return 19 end
    if y < 0 then return 0 end
    return Mapa.t[y * MW + x + 1]
end
local function ponerT(x, y, id)
    if x < 0 or x >= MW or y < 0 or y >= MH then return end
    Mapa.t[y * MW + x + 1] = id
    Mapa.ver = (Mapa.ver or 0) + 1
end
local function solido(x, y) return T[tile(x, y)].solido end
function Mapa.calcCielo(x)
    local y = 0
    while y < MH do
        local d = T[Mapa.t[y * MW + x + 1]]
        if d.solido then break end
        y = y + 1
    end
    Mapa.cielo[x] = y
end
local function fondoMadera(x, y)
    return x >= ARBOL - 7 and x <= ARBOL + 6 and y >= SUP - 30 and y < SUP
end

-- (pedido de Maximo) ESCALERAS EN LAS CUEVAS: escaleras largas desde el pasto hasta abajo,
-- en 6 lugares del mundo, para que siempre puedas subir. Tambien se ponen en mundos viejos.
Mapa.ESC_X = {ARBOL - 75, ARBOL - 50, ARBOL - 25, ARBOL + 25, ARBOL + 50, ARBOL + 74}
function Mapa.escalerasCueva()
    Mapa.escX = {}
    local function libre(x)   -- arriba de la escalera no hay arbol ni nada que tape la salida
        local s = Mapa.sup[x] or SUP
        for y = s - 4, s - 1 do local id = tile(x, y); if id ~= 0 and id ~= 24 and id ~= 25 then return false end end
        return true
    end
    for _, x0 in ipairs(Mapa.ESC_X) do
        local x = x0
        for d = 0, 8 do
            if libre(x0 + d) then x = x0 + d; break end
            if libre(x0 - d) then x = x0 - d; break end
        end
        Mapa.escX[#Mapa.escX + 1] = x
        if x >= 2 and x < MW - 2 then
            for y = Mapa.sup[x] or SUP, SUP + 95 do
                local id = tile(x, y)
                if id ~= 17 and id ~= 19 and id ~= 26 and id ~= 27 and id ~= 28 and id ~= 15 then ponerT(x, y, 15) end
            end
        end
    end
end
-- (ideas de Maximo, version 2) minerales nuevos, MINAS ABANDONADAS y SEMILLAS DE CORAZON.
-- Se usa al crear un mundo y tambien una vez en los mundos viejos.
function Mapa.extras(rng)
    local function r(a, b) return rng:random(a, b) end
    local t = Mapa.t
    local function vetas(id, n, d1, d2, rmax)
        for _ = 1, n do
            local cx, cy = r(2, MW - 3), SUP + r(d1, d2)
            local rad = 0.6 + rng:random() * rmax
            for y = floor(cy - rad), floor(cy + rad) do for x = floor(cx - rad), floor(cx + rad) do
                if x >= 0 and x < MW and y >= 0 and y < MH - 1 and (x - cx) ^ 2 + (y - cy) ^ 2 <= rad * rad then
                    local k = y * MW + x + 1
                    if t[k] == 3 or t[k] == 2 then t[k] = id end
                end
            end end
        end
    end
    vetas(30, 110, 5, 70, 1.4)
    vetas(31, 70, 30, 95, 1.2)
    vetas(32, 38, 70, 118, 1.0)
    vetas(33, 38, 60, 115, 1.0)
    -- minas abandonadas: un tunel con piso y techo de tablas, muros y vigas de madera, faroles y un cofre
    Mapa.minasPos = {}
    local NO = {[15] = true, [17] = true, [19] = true, [26] = true, [11] = true, [27] = true, [28] = true}
    for i = 1, 5 do
        local largo = r(22, 34)
        local x0 = (i % 2 == 0) and r(ARBOL + 18, MW - largo - 4) or r(4, ARBOL - 18 - largo)
        local y = SUP + r(14, 84)
        if x0 >= 3 then
            Mapa.minasPos[#Mapa.minasPos + 1] = {x0, y, largo}
            for x = x0, x0 + largo - 1 do
                local col = (x - x0) % 6 == 0
                if not NO[tile(x, y - 3)] then ponerT(x, y - 3, 13) end
                if not NO[tile(x, y + 1)] then ponerT(x, y + 1, 13) end
                for yy = y - 2, y do
                    if not NO[tile(x, yy)] then ponerT(x, yy, col and 35 or 34) end
                end
                if col and (x - x0) % 12 == 6 and not NO[tile(x, y - 2)] then ponerT(x, y - 2, 16) end
            end
            -- el tesoro al fondo de la mina
            if not NO[tile(x0 + largo - 2, y)] then ponerT(x0 + largo - 2, y, 26) end
            -- la entrada: una escalera desde el pasto (si no hay un arbol encima)
            local s = Mapa.sup[x0 + 2] or SUP
            local libre = true
            for yy = s - 4, s - 1 do local o = tile(x0 + 2, yy); if o ~= 0 and o ~= 24 and o ~= 25 then libre = false end end
            if libre then for yy = s, y do if not NO[tile(x0 + 2, yy)] then ponerT(x0 + 2, yy, 15) end end end
        end
    end
    -- semillas de corazon en las cuevas: cada una te da un corazon mas
    local puestas, intentos = 0, 0
    while puestas < 16 and intentos < 6000 do
        intentos = intentos + 1
        local x, y = r(3, MW - 4), SUP + r(12, 112)
        if tile(x, y) == 0 and T[tile(x, y + 1)].solido and abs(x - ARBOL) > 8 then ponerT(x, y, 36); puestas = puestas + 1 end
    end
end
function Mapa.generar(semilla)
    local rng = love.math.newRandomGenerator(semilla)
    local function r(a, b) return rng:random(a, b) end
    local nz = love.math.noise
    local ox, oy = rng:random() * 1000, rng:random() * 1000
    local t = Mapa.t
    -- 1. el suelo
    for x = 0, MW - 1 do
        local h = SUP + floor(nz(x * 0.045 + ox, oy) * 9 - 4.5 + nz(x * 0.15 + ox, oy + 7) * 3)
        local cerca = abs(x - ARBOL)
        if cerca < 18 then h = SUP elseif cerca < 28 then h = floor(SUP + (h - SUP) * (cerca - 18) / 10 + 0.5) end
        Mapa.sup[x] = h
        local capa = h + 4 + floor(nz(x * 0.2 + ox, oy + 3) * 4)
        for y = 0, MH - 1 do
            local id = 0
            if y == MH - 1 then id = 19
            elseif y > h then id = (y <= capa) and 2 or 3
            elseif y == h then id = 1 end
            t[y * MW + x + 1] = id
        end
    end
    -- 2. cuevas (gusanos de ruido)
    for y = 0, MH - 2 do
        for x = 0, MW - 1 do
            local s = Mapa.sup[x]
            if y > s + 7 then
                local n1 = nz(x * 0.07 + ox, y * 0.11 + oy)
                local n2 = nz(x * 0.035 + ox + 50, y * 0.05 + oy + 50)
                local hondo = (y - s) / 120
                if n1 > 0.72 - hondo * 0.08 or (n2 > 0.78 and n1 > 0.45) then t[y * MW + x + 1] = 0 end
            end
        end
    end
    local function circulo(cx, cy, rad, id, soloSi)
        for y = floor(cy - rad), floor(cy + rad) do
            for x = floor(cx - rad), floor(cx + rad) do
                if x >= 0 and x < MW and y >= 0 and y < MH - 1 and (x - cx) ^ 2 + (y - cy) ^ 2 <= rad * rad then
                    local k = y * MW + x + 1
                    if not soloSi or soloSi[t[k]] then t[k] = id end
                end
            end
        end
    end
    -- 3. minerales: manchitas por profundidad
    local PIEDRAS = {[3] = true, [2] = true}
    local function vetas(id, n, d1, d2, rmax)
        for _ = 1, n do
            local x = r(2, MW - 3)
            local y = SUP + r(d1, d2)
            circulo(x, y, 0.6 + rng:random() * rmax, id, PIEDRAS)
        end
    end
    vetas(7, 120, 6, 60, 1.4)
    vetas(8, 95, 38, 100, 1.3)
    vetas(9, 70, 55, 112, 1.1)
    vetas(10, 55, 75, 118, 1.0)
    -- 4. el arbol gigante: raices que bajan haciendo tuneles
    local function raiz(x, y, dx, largo, grosor)
        for _ = 1, largo do
            circulo(x, y, grosor + 1.2, 6, {[2] = true, [3] = true, [1] = true, [7] = true, [8] = true})
            circulo(x, y, grosor, 0)
            x = x + dx + (rng:random() - 0.5) * 1.4
            y = y + 0.7 + rng:random() * 0.6
            dx = max(-1.2, min(1.2, dx + (rng:random() - 0.5) * 0.5))
            if x < 4 or x > MW - 5 or y > MH - 30 then break end
        end
    end
    for i = 1, 7 do
        local lado = (i % 2 == 0) and 1 or -1
        raiz(ARBOL + lado * r(2, 5), SUP + 2, lado * (0.4 + rng:random() * 0.8), r(30, 80), 0.9 + rng:random() * 0.6)
    end
    -- la raiz principal baja casi derecho hasta la camara de la Larva
    do
        local x, y = ARBOL - 6, SUP + 3
        while y < SUP + 98 do
            circulo(x, y, 2.4, 6, {[2] = true, [3] = true, [1] = true, [7] = true, [8] = true, [9] = true, [10] = true})
            circulo(x, y, 1.3, 0)
            y = y + 0.8
            x = x + sin(y * 0.15) * 0.6
        end
    end
    -- 5. la camara de la LARVA REINA con su cascara de roca negra y el CORAZON DE SAVIA
    local JX, JY = ARBOL, SUP + 108
    Mapa.camara = {x1 = JX - 17, x2 = JX + 17, y1 = JY - 7, y2 = JY + 5}
    for y = JY - 10, JY + 9 do
        for x = JX - 21, JX + 21 do
            local e = ((x - JX) / 21) ^ 2 + ((y - JY) / 10) ^ 2
            if e <= 1 then ponerT(x, y, 11) end
        end
    end
    for y = JY - 7, JY + 4 do
        for x = JX - 17, JX + 17 do
            local e = ((x - JX) / 17.5) ^ 2 + ((y - JY) / 7.5) ^ 2
            if e <= 1 then ponerT(x, y, 0) end
        end
    end
    for x = JX - 17, JX + 17 do ponerT(x, JY + 4, 11); ponerT(x, JY + 5, 11) end
    for y = JY + 2, JY + 3 do for x = JX - 1, JX do ponerT(x, y, 17) end end
    Mapa.corazon = {x = JX - 1, y = JY + 2}
    -- 6. el tronco: (idea de Maximo) por dentro es HUECO, un salon grandote de madera
    --    donde el arbol te deja construir: pisos, cuartos, escaleras, lo que quieras
    for y = SUP - 32, SUP - 1 do
        for x = ARBOL - 8, ARBOL + 7 do
            ponerT(x, y, (x == ARBOL - 8 or x == ARBOL + 7) and 20 or 4)
        end
    end
    for y = SUP - 30, SUP - 1 do for x = ARBOL - 7, ARBOL + 6 do ponerT(x, y, 0) end end
    -- puertas a los dos lados
    for y = SUP - 3, SUP - 1 do ponerT(ARBOL - 8, y, 0); ponerT(ARBOL + 7, y, 0) end
    -- piso de tablas
    for x = ARBOL - 7, ARBOL + 6 do ponerT(x, SUP, 13) end
    -- faroles en las paredes
    for y = SUP - 26, SUP - 4, 7 do ponerT(ARBOL - 7, y, 16); ponerT(ARBOL + 6, y, 16) end
    -- una escalera hasta el techo y la copa
    for y = SUP - 33, SUP - 1 do ponerT(ARBOL, y, 15) end
    -- (idea de Maximo) la MESA DE TRABAJO y el HORNO de tu casa
    ponerT(ARBOL - 5, SUP - 1, 27); ponerT(ARBOL + 4, SUP - 1, 28)
    -- un balconcito para empezar a construir
    for x = ARBOL - 7, ARBOL - 3 do ponerT(x, SUP - 8, 13) end
    local function hojas(cx, cy, rad, redonda)
        local ap = redonda and 1.05 or 1.3
        for y = floor(cy - rad), floor(cy + rad) do
            for x = floor(cx - rad), floor(cx + rad) do
                if x >= 0 and x < MW and y >= 0 and ((x - cx) ^ 2 + ((y - cy) * ap) ^ 2 <= rad * rad) and (redonda or rng:random() > 0.06) then
                    if tile(x, y) == 0 then ponerT(x, y, 5) end
                end
            end
        end
    end
    -- ramas (se puede caminar en ellas)
    for _, rm in ipairs({{-1, SUP - 26, 11}, {1, SUP - 22, 12}, {-1, SUP - 16, 8}, {1, SUP - 30, 9}}) do
        local lado, y, largo = rm[1], rm[2], rm[3]
        for i = 1, largo do ponerT(ARBOL + (lado < 0 and -8 or 7) + lado * i, y - floor(i / 5), 4) end
        hojas(ARBOL + lado * (largo + 7), y - floor(largo / 5) - 2, 5)
    end
    hojas(ARBOL, SUP - 38, 12)
    hojas(ARBOL - 11, SUP - 34, 7)
    hojas(ARBOL + 11, SUP - 34, 7)
    -- arriba del tronco: una plataforma de tablas
    for x = ARBOL - 3, ARBOL + 3 do ponerT(x, SUP - 34, 13) end
    ponerT(ARBOL, SUP - 34, 15)
    -- 7. arbolitos y arbustos de bayas en la superficie
    local x = 3
    while x < MW - 4 do
        if abs(x - ARBOL) > 17 then
            local s = Mapa.sup[x]
            if rng:random() < 0.5 then
                -- arboles altos con ramitas y una copa redonda
                local alto = r(10, 16)
                for y = s - alto, s - 1 do ponerT(x, y, 4) end
                for y = s - alto + 4, s - 4, 3 do
                    if rng:random() < 0.5 then
                        local lado = rng:random() < 0.5 and -1 or 1
                        ponerT(x + lado, y, 4)
                        if tile(x + lado * 2, y - 1) == 0 then ponerT(x + lado * 2, y - 1, 5) end
                        if tile(x + lado, y - 1) == 0 then ponerT(x + lado, y - 1, 5) end
                    end
                end
                hojas(x + 0.5 * (rng:random() - 0.5), s - alto - 2, 3.4 + rng:random() * 0.9, true)
                x = x + r(5, 8)
            elseif rng:random() < 0.35 then
                ponerT(x, s - 1, 18); x = x + r(3, 6)
            else
                if rng:random() < 0.5 then ponerT(x, s - 1, 24) end
                x = x + r(1, 3)
            end
        else x = x + 1 end
    end
    -- 8. hongos de luz en los pisos de las cuevas
    for y = 1, MH - 3 do
        for xx = 0, MW - 1 do
            if t[y * MW + xx + 1] == 0 and y > Mapa.sup[xx] + 8 and T[t[(y + 1) * MW + xx + 1]].solido and rng:random() < 0.07 then
                t[y * MW + xx + 1] = 12
            end
        end
    end
    Mapa.extras(rng)
    Mapa.biomas(rng)
    Mapa.escalerasCueva()
    -- 9. cofres del tesoro en las cuevas (mas abajo = mejores tesoros)
    local cofres, intentos = 0, 0
    local cam = Mapa.camara
    while cofres < 34 and intentos < 20000 do
        intentos = intentos + 1
        local x, y = r(3, MW - 4), SUP + r(10, 104)
        local k = y * MW + x + 1
        if (t[k] == 0 or t[k] == 12) and T[t[k + MW]].solido and t[k + MW] ~= 17 and t[k - MW] == 0
            and not (x >= cam.x1 - 4 and x <= cam.x2 + 4 and y >= cam.y1 - 4) then
            local cerca = false
            for yy = y - 6, y + 6 do for xx = x - 6, x + 6 do if tile(xx, yy) == 26 then cerca = true end end end
            if not cerca then t[k] = 26; cofres = cofres + 1 end
        end
    end
    for xx = 0, MW - 1 do Mapa.calcCielo(xx) end
end

-- =====================================================================
-- DIBUJOS DE LOS BLOQUES (una imagen chiquita hecha a mano con codigo)
-- =====================================================================
local Arte = {quads = {}}
function Arte.crear()
    local cols = 8
    local nT = BLOQ_N
    local filas = math.ceil(nT * 2 / cols)
    local d = love.image.newImageData(cols * TS, (filas + 2) * TS)
    local rng = love.math.newRandomGenerator(7)
    local function hash(x, y, v) return ((x * 73 + y * 151 + v * 37) * 2654435761 % 1000) / 1000 end
    local function px(ox, oy, x, y, c, a) d:setPixel(ox + x, oy + y, min(1, c[1]), min(1, c[2]), min(1, c[3]), a or 1) end
    local function base(ox, oy, c, v, var)
        for y = 0, TS - 1 do for x = 0, TS - 1 do
            local h = hash(x, y, v)
            local k = 1 + (h - 0.5) * (var or 0.18)
            px(ox, oy, x, y, {c[1] * k, c[2] * k, c[3] * k})
        end end
    end
    local function gemas(ox, oy, c, v, brillo)
        local pos = v == 0 and {{2, 2}, {6, 3}, {3, 6}, {7, 7}} or {{1, 4}, {5, 1}, {6, 6}, {2, 8}}
        for _, p in ipairs(pos) do
            px(ox, oy, p[1], p[2], c); px(ox, oy, p[1] + 1, p[2], c); px(ox, oy, p[1], p[2] + 1, {c[1] * 0.7, c[2] * 0.7, c[3] * 0.7})
            px(ox, oy, p[1] + 1, p[2] + 1, c)
            if brillo then px(ox, oy, p[1], p[2], {1, 1, 1}) end
        end
    end
    for id = 1, nT - 1 do
        for v = 0, 1 do
            local i = (id - 1) * 2 + v
            local ox, oy = (i % cols) * TS, floor(i / cols) * TS
            local c = T[id] and T[id].col or {0.5, 0.5, 0.5}
            if id == 1 then
                base(ox, oy, T[2].col, v)
                for x = 0, TS - 1 do
                    local alto = 2 + floor(hash(x, 0, v) * 3)
                    for y = 0, alto - 1 do px(ox, oy, x, y, {0.3 + hash(x, y, v) * 0.15, 0.7 + hash(y, x, v) * 0.2, 0.25}) end
                end
            elseif id == 2 then
                base(ox, oy, c, v, 0.25)
                px(ox, oy, 2 + v * 3, 3, {0.35, 0.22, 0.13}); px(ox, oy, 7, 7 - v * 2, {0.35, 0.22, 0.13}); px(ox, oy, 4, 8, {0.65, 0.48, 0.32})
            elseif id == 3 or (id >= 7 and id <= 10) or (id >= 30 and id <= 33) or id == 43 or id == 44 then
                base(ox, oy, T[3].col, v, 0.2)
                for k = 0, 3 do px(ox, oy, (3 + k + v * 2) % TS, (1 + k * 2) % TS, {0.38, 0.38, 0.43}) end
                px(ox, oy, 8 - v * 5, 5, {0.65, 0.65, 0.7})
                if id ~= 3 then gemas(ox, oy, c, v, id == 9 or id == 10 or id == 32 or id == 33 or id == 31 or id == 43 or id == 44) end
            elseif id == 29 then   -- baul: madera oscura con orillas de hierro
                for y = 0, TS - 1 do for x = 0, TS - 1 do px(ox, oy, x, y, {0, 0, 0}, 0) end end
                for y = 2, 9 do for x = 0, 9 do
                    local c2 = {0.45, 0.3, 0.17}
                    if (x + y) % 3 == 0 then c2 = {0.4, 0.26, 0.15} end
                    if y == 2 or y == 9 or x == 0 or x == 9 or y == 4 then c2 = {0.62, 0.62, 0.68} end
                    px(ox, oy, x, y, c2)
                end end
                px(ox, oy, 4, 5, {0.85, 0.85, 0.9}); px(ox, oy, 5, 5, {0.85, 0.85, 0.9}); px(ox, oy, 4, 6, {0.3, 0.3, 0.35}); px(ox, oy, 5, 6, {0.3, 0.3, 0.35})
            elseif id == 34 then
                base(ox, oy, {0.36, 0.23, 0.13}, v, 0.1)
                for x = 0, TS - 1 do px(ox, oy, x, 4 + v, {0.24, 0.14, 0.07}) end
                for y = 0, TS - 1 do px(ox, oy, 0, y, {0.22, 0.13, 0.07}) end
            elseif id == 35 then   -- viga: un poste de madera con su travesano
                for y = 0, TS - 1 do for x = 0, TS - 1 do px(ox, oy, x, y, {0, 0, 0}, 0) end end
                for y = 0, TS - 1 do for x = 3, 6 do px(ox, oy, x, y, (x == 3 or x == 6) and {0.42, 0.27, 0.13} or {0.62, 0.42, 0.22}) end end
                if v == 0 then for x = 0, 9 do px(ox, oy, x, 0, {0.5, 0.33, 0.17}); px(ox, oy, x, 1, {0.42, 0.27, 0.13}) end end
            elseif id == 36 then   -- semilla de corazon: un corazoncito rojo que brilla
                for y = 0, TS - 1 do for x = 0, TS - 1 do px(ox, oy, x, y, {0, 0, 0}, 0) end end
                for y = 7, 9 do px(ox, oy, 5, y, {0.3, 0.65, 0.25}) end
                px(ox, oy, 6, 8, {0.35, 0.75, 0.3}); px(ox, oy, 7, 8, {0.35, 0.75, 0.3})
                local cor = {".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."}
                for fy, fila in ipairs(cor) do for fx = 1, 7 do
                    if fila:sub(fx, fx) == "#" then px(ox, oy, fx + 1, fy - 1 + v, (fy == 2 and fx == 2) and {1, 0.85, 0.85} or {0.95 - fy * 0.05, 0.15, 0.25}) end
                end end
            elseif id == 4 or id == 20 then
                base(ox, oy, c, v, 0.12)
                for y = 0, TS - 1 do
                    px(ox, oy, (2 + v) % TS, y, {c[1] * 0.7, c[2] * 0.7, c[3] * 0.7})
                    px(ox, oy, (6 + v) % TS, y, {c[1] * 0.75, c[2] * 0.75, c[3] * 0.75})
                end
                if id == 20 then for y = 0, TS - 1, 3 do px(ox, oy, 4, (y + v) % TS, {0.25, 0.15, 0.08}) end end
            elseif id == 5 then
                for y = 0, TS - 1 do for x = 0, TS - 1 do
                    local h = hash(x, y, v)
                    if h > 0.12 then px(ox, oy, x, y, {0.15 + h * 0.2, 0.45 + h * 0.3, 0.18 + h * 0.1}) else px(ox, oy, x, y, {0, 0, 0}, 0) end
                end end
            elseif id == 6 then
                base(ox, oy, c, v, 0.15)
                for k = 0, TS - 1 do px(ox, oy, (k + v * 3) % TS, k, {0.45, 0.34, 0.2}); px(ox, oy, (k + 5) % TS, (TS - 1 - k), {0.75, 0.62, 0.42}) end
            elseif id == 11 then
                base(ox, oy, c, v, 0.3)
                px(ox, oy, 2 + v * 4, 3, {0.7, 0.5, 1}); px(ox, oy, 7 - v * 3, 7, {0.6, 0.4, 0.9})
            elseif id == 12 then
                for y = 0, TS - 1 do for x = 0, TS - 1 do px(ox, oy, x, y, {0, 0, 0}, 0) end end
                local cx = 4 + v
                for x = cx - 3, cx + 3 do for y = 3, 5 do if abs(x - cx) + (5 - y) <= 4 then px(ox, oy, x, y, {0.35, 1, 0.8}) end end end
                px(ox, oy, cx - 1, 4, {0.9, 1, 1}); px(ox, oy, cx + 2, 4, {0.9, 1, 1})
                for y = 6, 9 do px(ox, oy, cx, y, {0.85, 0.95, 0.85}) end
            elseif id == 13 then
                base(ox, oy, c, v, 0.1)
                for x = 0, TS - 1 do px(ox, oy, x, 4, {0.45, 0.3, 0.15}); px(ox, oy, x, 9, {0.45, 0.3, 0.15}) end
                px(ox, oy, 1, 1, {0.3, 0.3, 0.3}); px(ox, oy, 8, 6, {0.3, 0.3, 0.3})
            elseif id == 14 then
                for y = 0, TS - 1 do for x = 0, TS - 1 do
                    local fila = floor(y / 5)
                    local junta = (y % 5 == 4) or ((x + fila * 5 + v) % 10 == 0)
                    px(ox, oy, x, y, junta and {0.75, 0.7, 0.62} or {0.62 + hash(x, y, v) * 0.1, 0.3, 0.25})
                end end
            elseif id == 15 then
                for y = 0, TS - 1 do for x = 0, TS - 1 do px(ox, oy, x, y, {0, 0, 0}, 0) end end
                for y = 0, TS - 1 do px(ox, oy, 1, y, c); px(ox, oy, 8, y, c) end
                for y = 1, TS - 1, 3 do for x = 2, 7 do px(ox, oy, x, y, {0.85, 0.65, 0.4}) end end
            elseif id == 16 then
                for y = 0, TS - 1 do for x = 0, TS - 1 do px(ox, oy, x, y, {0, 0, 0}, 0) end end
                for x = 3, 6 do px(ox, oy, x, 1, {0.3, 0.2, 0.1}); px(ox, oy, x, 8, {0.3, 0.2, 0.1}) end
                for y = 2, 7 do px(ox, oy, 2, y, {0.3, 0.2, 0.1}); px(ox, oy, 7, y, {0.3, 0.2, 0.1}) end
                for y = 2, 7 do for x = 3, 6 do px(ox, oy, x, y, {1, 0.85, 0.35}, 0.85) end end
                px(ox, oy, 4 + v, 4, {1, 1, 0.8}); px(ox, oy, 5 - v, 6, {1, 1, 0.8})
            elseif id == 17 then
                for y = 0, TS - 1 do for x = 0, TS - 1 do
                    local h = hash(x, y, v)
                    px(ox, oy, x, y, {0.35 + h * 0.3, 0.85 + h * 0.15, 0.3 + h * 0.2})
                end end
                for k = 2, 7 do px(ox, oy, k, k, {1, 1, 0.7}); px(ox, oy, TS - 1 - k, k, {0.9, 1, 0.6}) end
            elseif id == 18 then
                for y = 0, TS - 1 do for x = 0, TS - 1 do
                    local e = ((x - 4.5) / 4.8) ^ 2 + ((y - 6) / 4) ^ 2
                    if e <= 1 then px(ox, oy, x, y, {0.2, 0.5 + hash(x, y, v) * 0.2, 0.2}) else px(ox, oy, x, y, {0, 0, 0}, 0) end
                end end
                for _, p in ipairs({{2, 5}, {6, 4}, {4, 7}, {7, 7}}) do px(ox, oy, p[1] + v, p[2], {0.9, 0.15, 0.25}); px(ox, oy, p[1] + v, p[2] - 1, {1, 0.6, 0.6}) end
            elseif id == 19 then
                base(ox, oy, c, v, 0.5)
            elseif id == MURO_TIERRA then
                base(ox, oy, {0.25, 0.16, 0.1}, v, 0.25)
            elseif id == MURO_PIEDRA then
                base(ox, oy, {0.2, 0.2, 0.24}, v, 0.25)
                px(ox, oy, 3 + v * 3, 4, {0.14, 0.14, 0.17})
            elseif id == 24 then
                for y = 0, TS - 1 do for x = 0, TS - 1 do px(ox, oy, x, y, {0, 0, 0}, 0) end end
                local pet = v == 0 and {1, 0.4, 0.45} or {1, 0.85, 0.3}
                for _, f in ipairs({{2, 4}, {7, 6}}) do
                    for y = f[2] + 1, TS - 1 do px(ox, oy, f[1], y, {0.3, 0.65, 0.25}) end
                    px(ox, oy, f[1] - 1, f[2], pet); px(ox, oy, f[1] + 1, f[2], pet); px(ox, oy, f[1], f[2] - 1, pet); px(ox, oy, f[1], f[2] + 1, pet)
                    px(ox, oy, f[1], f[2], {1, 1, 0.7})
                end
                px(ox, oy, 4, 8, {0.35, 0.75, 0.3}); px(ox, oy, 5, 7, {0.35, 0.75, 0.3})
            elseif id == 27 then   -- mesa de trabajo: tabla con patas y un martillo encima
                for y = 0, TS - 1 do for x = 0, TS - 1 do px(ox, oy, x, y, {0, 0, 0}, 0) end end
                for x = 0, 9 do px(ox, oy, x, 3, {0.78, 0.56, 0.3}); px(ox, oy, x, 4, {0.55, 0.36, 0.18}) end
                for y = 5, 9 do px(ox, oy, 1, y, {0.5, 0.32, 0.16}); px(ox, oy, 8, y, {0.5, 0.32, 0.16}) end
                for x = 2, 7 do px(ox, oy, x, 7, {0.45, 0.28, 0.14}) end
                px(ox, oy, 2, 1, {0.7, 0.7, 0.75}); px(ox, oy, 3, 1, {0.7, 0.7, 0.75}); px(ox, oy, 4, 1, {0.7, 0.7, 0.75}); px(ox, oy, 3, 2, {0.6, 0.4, 0.2})
                px(ox, oy, 6, 2, {0.9, 0.85, 0.6}); px(ox, oy, 7, 2, {0.9, 0.85, 0.6})
            elseif id == 28 then   -- horno de piedra con fuego
                for y = 0, TS - 1 do for x = 0, TS - 1 do
                    local c = ((x + (y % 2) * 2) % 4 == 0 or y % 3 == 0) and {0.36, 0.34, 0.37} or {0.55, 0.53, 0.56}
                    px(ox, oy, x, y, c)
                end end
                for y = 4, 8 do for x = 2, 7 do px(ox, oy, x, y, {0.12, 0.06, 0.04}) end end
                for x = 3, 6 do px(ox, oy, x, 8, {1, 0.55, 0.15}); px(ox, oy, x, 7, (x + v) % 2 == 0 and {1, 0.85, 0.3} or {1, 0.4, 0.1}) end
                px(ox, oy, 4, 6, {1, 0.7, 0.2}); px(ox, oy, 5, 5 + v % 2, {1, 0.9, 0.4})
            elseif id == 26 then
                for y = 0, TS - 1 do for x = 0, TS - 1 do px(ox, oy, x, y, {0, 0, 0}, 0) end end
                for y = 3, 9 do for x = 0, 9 do
                    local c = {0.55, 0.32, 0.15}
                    if y == 3 or y == 9 or x == 0 or x == 9 then c = {0.3, 0.17, 0.08} end
                    if y == 5 then c = {0.3, 0.17, 0.08} end
                    if x == 2 or x == 7 then c = {1, 0.8, 0.25} end
                    px(ox, oy, x, y, c)
                end end
                for x = 1, 8 do px(ox, oy, x, 2, {0.62, 0.38, 0.18}) end
                px(ox, oy, 4, 5, {1, 0.9, 0.4}); px(ox, oy, 5, 5, {1, 0.9, 0.4}); px(ox, oy, 4, 6, {0.9, 0.7, 0.2}); px(ox, oy, 5, 6, {0.9, 0.7, 0.2})
                if v == 1 then px(ox, oy, 8, 1, {1, 1, 0.8}) end
            elseif id == HIERBA then
                for y = 0, TS - 1 do for x = 0, TS - 1 do px(ox, oy, x, y, {0, 0, 0}, 0) end end
                for x = 0, TS - 1 do
                    local alto = floor(hash(x, 3, v) * 4)
                    for y = TS - alto, TS - 1 do px(ox, oy, x, y, {0.3 + hash(x, y, v) * 0.15, 0.68 + hash(y, x, v) * 0.2, 0.25}) end
                end
            elseif id == 37 then   -- nieve
                base(ox, oy, c, v, 0.08)
                px(ox, oy, 2 + v * 4, 6, {0.78, 0.85, 0.95}); px(ox, oy, 7 - v * 2, 2, {0.8, 0.88, 0.97}); px(ox, oy, 4, 8, {1, 1, 1})
            elseif id == 38 then   -- hielo: azul con rayitas blancas
                base(ox, oy, c, v, 0.1)
                for k = 0, 3 do px(ox, oy, (2 + k + v * 3) % TS, (6 - k) % TS, {0.9, 0.97, 1}) end
                px(ox, oy, 7, 7 - v, {0.45, 0.72, 0.92})
            elseif id == 39 then   -- arena
                base(ox, oy, c, v, 0.22)
                px(ox, oy, 3 + v * 3, 2, {0.8, 0.68, 0.38}); px(ox, oy, 8 - v * 5, 7, {1, 0.92, 0.65})
            elseif id == 40 or id == 46 then   -- arenisca (y su muro de atras, mas oscuro)
                base(ox, oy, c, v, 0.12)
                local o = {c[1] * 0.78, c[2] * 0.78, c[3] * 0.78}
                for x = 0, TS - 1 do px(ox, oy, x, 3, o); px(ox, oy, x, 7 + v, o) end
            elseif id == 45 then   -- arenisca tallada con un dibujo de ojo
                base(ox, oy, c, v, 0.08)
                local o = {0.55, 0.4, 0.2}
                for x = 0, TS - 1 do px(ox, oy, x, 0, o); px(ox, oy, x, TS - 1, o) end
                for y = 0, TS - 1 do px(ox, oy, 0, y, o); px(ox, oy, TS - 1, y, o) end
                for x = 3, 6 do px(ox, oy, x, 3, o); px(ox, oy, x, 6, o) end
                px(ox, oy, 2, 4, o); px(ox, oy, 2, 5, o); px(ox, oy, 7, 4, o); px(ox, oy, 7, 5, o)
                px(ox, oy, 4, 4, {0.2, 0.6, 0.8}); px(ox, oy, 5, 5, {0.2, 0.6, 0.8})
            elseif id == 41 then   -- cactus con brazos y espinitas
                for y = 0, TS - 1 do for x = 0, TS - 1 do px(ox, oy, x, y, {0, 0, 0}, 0) end end
                for y = 0, TS - 1 do for x = 3, 6 do px(ox, oy, x, y, x == 3 and {0.22, 0.5, 0.22} or {0.32, 0.68, 0.32}) end end
                if v == 0 then for y = 3, 5 do px(ox, oy, 1, y, {0.3, 0.65, 0.3}) end; px(ox, oy, 2, 5, {0.3, 0.65, 0.3})
                else for y = 2, 5 do px(ox, oy, 8, y, {0.3, 0.65, 0.3}) end; px(ox, oy, 7, 5, {0.3, 0.65, 0.3}) end
                for y = 1, TS - 1, 3 do px(ox, oy, 6, y, {0.95, 0.95, 0.75}); px(ox, oy, 4, y + 1, {0.95, 0.95, 0.75}) end
            elseif id == 42 then   -- hojas de pino con nieve arriba
                for y = 0, TS - 1 do for x = 0, TS - 1 do
                    local h = hash(x, y, v)
                    if h < 0.1 then px(ox, oy, x, y, {0, 0, 0}, 0)
                    elseif y < 3 + floor(hash(x, 9, v) * 2) then px(ox, oy, x, y, {0.9 + h * 0.1, 0.95, 1})
                    else px(ox, oy, x, y, {0.12 + h * 0.15, 0.38 + h * 0.2, 0.25 + h * 0.1}) end
                end end
            elseif id == MURO_MADERA then
                base(ox, oy, {0.33, 0.21, 0.12}, v, 0.1)
                for y = 0, TS - 1 do px(ox, oy, 0, y, {0.22, 0.13, 0.07}) end
            end
        end
    end
    -- (idea de Maximo) hojas con orillas redondas: 16 formas segun donde hay aire alrededor
    for m = 0, 15 do
        local ox, oy = (m % cols) * TS, (filas + floor(m / cols)) * TS
        local arriba, der, abajo, izq = m % 2 == 1, floor(m / 2) % 2 == 1, floor(m / 4) % 2 == 1, floor(m / 8) % 2 == 1
        for y = 0, TS - 1 do
            for x = 0, TS - 1 do
                local h = hash(x, y, m)
                local k = 0.85 + h * 0.3
                -- mas claro arriba a la izquierda, mas oscuro abajo
                k = k + (arriba and (TS - y) / TS * 0.15 or 0) - (abajo and y / TS * 0.15 or 0)
                local c = {0.22 * k, 0.6 * k, 0.24 * k}
                if (x * 3 + y * 5 + m) % 7 == 0 then c = {0.4, 0.8, 0.35} end
                if (x + y * 3 + m) % 9 == 0 then c = {0.14, 0.4, 0.16} end
                local a = 1
                local function esquina(cx, cy) return (x + 0.5 - cx) ^ 2 + (y + 0.5 - cy) ^ 2 > 16 end
                if arriba and izq and x < 4 and y < 4 and esquina(4, 4) then a = 0 end
                if arriba and der and x > 5 and y < 4 and esquina(6, 4) then a = 0 end
                if abajo and izq and x < 4 and y > 5 and esquina(4, 6) then a = 0 end
                if abajo and der and x > 5 and y > 5 and esquina(6, 6) then a = 0 end
                -- orilla con bultitos
                local orilla = (arriba and y == 0) or (abajo and y == TS - 1) or (izq and x == 0) or (der and x == TS - 1)
                if orilla and h < 0.45 then a = 0 end
                local cerca = (arriba and y <= 1) or (abajo and y >= TS - 2) or (izq and x <= 1) or (der and x >= TS - 2)
                if cerca and a > 0 then c = {c[1] * 0.7, c[2] * 0.7, c[3] * 0.7} end
                px(ox, oy, x, y, c, a)
            end
        end
    end
    Arte.img = lg.newImage(d)
    Arte.data = d
    Arte.img:setFilter("nearest", "nearest")
    Arte.hojas = {}
    for m = 0, 15 do
        Arte.hojas[m] = lg.newQuad((m % cols) * TS, (filas + floor(m / cols)) * TS, TS, TS, Arte.img:getDimensions())
    end
    for id = 1, nT - 1 do
        Arte.quads[id] = {}
        for v = 0, 1 do
            local i = (id - 1) * 2 + v
            Arte.quads[id][v] = lg.newQuad((i % cols) * TS, floor(i / cols) * TS, TS, TS, Arte.img:getDimensions())
        end
    end
    Arte.batch = lg.newSpriteBatch(Arte.img, 8000, "dynamic")
end

-- dibuja el icono de un objeto en x, y (10x10)
local function icono(id, x, y)
    local it = ITEM[id]
    lg.setColor(1, 1, 1, 1)
    if it and (it.tile or it.icono) then
        lg.draw(Arte.img, Arte.quads[it.tile or it.icono][0], x, y)
    elseif id == "gel" then
        lg.setColor(0.65, 0.4, 0.85); lg.circle("fill", x + 5, y + 6, 4)
        lg.setColor(0.9, 0.75, 1); lg.rectangle("fill", x + 3, y + 3, 2, 2)
    elseif id == "polvo" then
        lg.setColor(0.75, 0.55, 1); lg.rectangle("fill", x + 2, y + 6, 6, 3); lg.rectangle("fill", x + 3, y + 5, 4, 1)
        lg.setColor(1, 1, 0.6); lg.rectangle("fill", x + 4, y + 1, 1, 1); lg.rectangle("fill", x + 1, y + 3, 1, 1); lg.rectangle("fill", x + 7, y + 2, 1, 1)
        lg.setColor(1, 1, 1); lg.rectangle("fill", x + 4, y + 6, 1, 1)
    elseif id == "baston" then
        lg.setColor(0.55, 0.36, 0.2); for i = 0, 6 do lg.rectangle("fill", x + 1 + i, y + 8 - i, 2, 2) end
        color(COL_MAGIA[max(1, S.baston or 1)]); lg.rectangle("fill", x + 6, y, 4, 4)
        lg.setColor(1, 1, 1); lg.rectangle("fill", x + 7, y + 1, 1, 1)
    elseif id == "arco" then
        lg.setColor(0.6, 0.4, 0.2)
        for i = 0, 8 do local xx = x + 2 + floor(sin(i / 8 * math.pi) * 4); lg.rectangle("fill", xx, y + i, 2, 1) end
        lg.setColor(0.95, 0.95, 0.85); lg.rectangle("fill", x + 2, y, 1, 9)
    elseif id == "bumeran" then
        lg.setColor(1, 0.8, 0.25); lg.rectangle("fill", x + 1, y + 1, 8, 3); lg.rectangle("fill", x + 1, y + 1, 3, 8)
        lg.setColor(0.75, 0.5, 0.1); lg.rectangle("fill", x + 1, y + 3, 7, 1); lg.rectangle("fill", x + 3, y + 3, 1, 6)
    elseif id == "flecha" then
        lg.setColor(0.6, 0.4, 0.2); for i = 0, 6 do lg.rectangle("fill", x + 1 + i, y + 8 - i, 1, 1) end
        lg.setColor(0.75, 0.75, 0.8); lg.rectangle("fill", x + 7, y, 3, 3)
        lg.setColor(1, 1, 1); lg.rectangle("fill", x, y + 8, 2, 2)
    elseif id == "escama" then
        lg.setColor(0.85, 0.65, 0.3); lg.circle("fill", x + 5, y + 5, 4)
        lg.setColor(1, 0.85, 0.5); lg.rectangle("fill", x + 3, y + 3, 3, 1); lg.rectangle("fill", x + 3, y + 5, 4, 1)
    elseif id == "escarcha" then
        lg.setColor(0.6, 0.9, 1); lg.rectangle("fill", x + 2, y + 2, 6, 5); lg.rectangle("fill", x + 3, y + 7, 4, 2); lg.rectangle("fill", x + 4, y + 9, 2, 1)
        lg.setColor(1, 1, 1); lg.rectangle("fill", x + 3, y + 3, 2, 1); lg.rectangle("fill", x + 1, y + 2, 1, 2); lg.rectangle("fill", x + 8, y + 2, 1, 2)
    elseif id == "jugo" then
        lg.setColor(0.85, 0.9, 1); lg.rectangle("fill", x + 3, y + 1, 4, 2)
        lg.setColor(0.9, 0.2, 0.35); lg.rectangle("fill", x + 2, y + 3, 6, 7)
        lg.setColor(1, 0.6, 0.65); lg.rectangle("fill", x + 3, y + 4, 1, 4)
    end
end

-- =====================================================================
-- CONTROLES (se leen en cada cuadro: el control y el teclado juntos)
-- =====================================================================
local IN = {act = {}, ant = {}, pres = {}, t = {}, ultimo = 0}
local TECLAS = {izq = {"left", "a"}, der = {"right", "d"}, arriba = {"up", "w"}, abajo = {"down", "s"},
    a = {"z", "space"}, b = {"x"}, x = {"c"}, y = {"v"}, l1 = {"q"}, r1 = {"e"}, start = {"return", "kpenter"},
    l2 = {"f"}, r2 = {"r"}}   -- (idea de Maximo) gatillos: R2 rompe, L2 pone
local BOTONES = {izq = "dpleft", der = "dpright", arriba = "dpup", abajo = "dpdown", a = "a", b = "b", x = "x", y = "y",
    l1 = "leftshoulder", r1 = "rightshoulder", start = "start"}
function IN.leer(dt)
    local ahora = love.timer.getTime()
    local salto = ahora - IN.ultimo > 0.2      -- el juego estuvo en pausa (menu rapido): no cuenta lo que estaba apretado
    IN.ultimo = ahora
    local js = love.joystick.getJoysticks()
    local ax, ay = 0, 0
    local rx, ry = 0, 0
    for _, j in ipairs(js) do
        if j:isGamepad() then
            if j:isGamepadDown("back") and j:isGamepadDown("start") then IN.salir = true end
            local a1, a2 = j:getGamepadAxis("leftx"), j:getGamepadAxis("lefty")
            if abs(a1) > abs(ax) then ax = a1 end
            if abs(a2) > abs(ay) then ay = a2 end
            -- (idea de Maximo) el JOYSTICK DERECHO apunta la herramienta, asi apuntar no te mueve
            local b1, b2 = j:getGamepadAxis("rightx"), j:getGamepadAxis("righty")
            if abs(b1) > abs(rx) then rx = b1 end
            if abs(b2) > abs(ry) then ry = b2 end
        end
    end
    -- en la PC: I J K L hacen de joystick derecho
    if love.keyboard.isDown("j") then rx = -1 elseif love.keyboard.isDown("l") then rx = 1 end
    if love.keyboard.isDown("i") then ry = -1 elseif love.keyboard.isDown("k") then ry = 1 end
    IN.apunta = (rx * rx + ry * ry) > 0.5 * 0.5 and not salto
    IN.sx = (rx > 0.38) and 1 or ((rx < -0.38) and -1 or 0)
    IN.sy = (ry > 0.38) and 1 or ((ry < -0.38) and -1 or 0)
    if IN.apunta and IN.sx == 0 and IN.sy == 0 then IN.apunta = false end
    for id, ks in pairs(TECLAS) do
        local d = love.keyboard.isDown(unpack(ks))
        if not d then
            for _, j in ipairs(js) do
                if j:isGamepad() and BOTONES[id] and j:isGamepadDown(BOTONES[id]) then d = true; break end
                if j:isGamepad() and (id == "l2" or id == "r2") and j:getGamepadAxis(id == "l2" and "triggerleft" or "triggerright") > 0.5 then d = true; break end
            end
        end
        if not d then
            if id == "izq" then d = ax < -0.5 elseif id == "der" then d = ax > 0.5
            elseif id == "arriba" then d = ay < -0.5 elseif id == "abajo" then d = ay > 0.5 end
        end
        IN.ant[id] = IN.act[id]
        IN.act[id] = d
        IN.pres[id] = d and not IN.ant[id] and not salto
        if salto and d then IN.act[id] = d end
        IN.t[id] = d and ((IN.t[id] or 0) + dt) or 0
    end
end
-- para los menus: se repite si lo dejas apretado
function IN.rep(id)
    if IN.pres[id] then return true end
    local t = IN.t[id] or 0
    return t > 0.35 and floor((t - 0.35) / 0.09) ~= floor((t - 0.35 - love.timer.getDelta()) / 0.09)
end

-- =====================================================================
-- EFECTOS: particulas, letreros que flotan y avisos
-- =====================================================================
local Fx = {parts = {}, textos = {}, aviso = nil, temblor = 0}
function Fx.chispas(x, y, c, n, vel)
    for _ = 1, n do
        local a = rnd() * math.pi * 2
        local v = (vel or 50) * (0.4 + rnd())
        Fx.parts[#Fx.parts + 1] = {x = x, y = y, vx = cos(a) * v, vy = sin(a) * v - 30, t = 0.4 + rnd() * 0.4, c = c}
    end
    if #Fx.parts > 160 then table.remove(Fx.parts, 1) end
end
function Fx.texto(s, x, y, c)
    Fx.textos[#Fx.textos + 1] = {s = s, x = x, y = y, t = 1.2, c = c or C.blanco}
    if #Fx.textos > 12 then table.remove(Fx.textos, 1) end
end
function Fx.avisar(s, t, c) Fx.aviso = {s = s, t = t or 2.5, c = c or C.amarillo} end
function Fx.update(dt)
    for k = #Fx.parts, 1, -1 do
        local p = Fx.parts[k]
        p.t = p.t - dt
        if p.t <= 0 then table.remove(Fx.parts, k)
        else p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt; p.vy = p.vy + 260 * dt end
    end
    for k = #Fx.textos, 1, -1 do
        local f = Fx.textos[k]
        f.t = f.t - dt; f.y = f.y - 16 * dt
        if f.t <= 0 then table.remove(Fx.textos, k) end
    end
    if Fx.aviso then Fx.aviso.t = Fx.aviso.t - dt; if Fx.aviso.t <= 0 then Fx.aviso = nil end end
    Fx.temblor = max(0, Fx.temblor - dt)
end

-- =====================================================================
-- LA PARTIDA (guardar y cargar)
-- =====================================================================
local Partida = {}
local Cam = {x = 0, y = 0}
local J = {w = 7, h = 17}     -- Rami, el explorador
local Ene = {lista = {}, balas = {}, t = 2}
local Luz = {sucio = true, t = 0, k = 1}
-- (idea de Maximo) DIA Y NOCHE: un dia completo dura 7 minutos (casi 5 de dia y 2 de noche)
local DIA_SEG = 420
function Luz.claridad(h)
    if h < 0.62 then return 1
    elseif h < 0.7 then return 1 - (h - 0.62) / 0.08 * 0.72
    elseif h < 0.93 then return 0.28
    else return 0.28 + (h - 0.93) / 0.07 * 0.72 end
end

function Partida.nueva()
    S = {inv = {}, pico = 1, espada = 1, botas = false, vidaMax = 5, vida = 5, mision = 1, stats = {},
        jefe = false, gano = false, maxProf = 0, sel = "mano", jugado = 0, escCuevas = true,
        armadura = 0, baston = 0, magia = 10, hora = 0.08, jefe2 = false, baules = {}, version2 = true,
        version3 = true, arco = false, bumeran = false, mascota = "", mascotas = "", jefe3 = false, jefe4 = false,
        version4 = true, encargos = {}, martillo = false, fila = true}
    S.inv.escalera = 10   -- (pedido de Maximo) empiezas con escaleras
    Mapa.generar(floor(love.timer.getTime() * 1000) % 1000000 + rnd(1, 99999))
    Obra.lista = {}
    Mapa.aldea()
    S.casaX, S.casaY = (ARBOL - 2) * TS + 1, SUP * TS - J.h - 0.01
    J.x, J.y = S.casaX, S.casaY
    J.vx, J.vy = 0, 0
    Ene.lista, Ene.balas = {}, {}
    Luz.sucio = true
end

local CH = {}
for i = 0, 60 do CH[i] = string.char(65 + i) end
function Partida.guardar()
    if not S then return end
    local filas = {}
    local t = Mapa.t
    for y = 0, MH - 1 do
        local f = {}
        for x = 1, MW do f[x] = CH[t[y * MW + x]] end
        filas[#filas + 1] = table.concat(f)
    end
    local mapa = table.concat(filas)
    local ok, comp = pcall(love.data.compress, "string", "zlib", mapa)
    love.filesystem.write("mundo.dat", ok and comp or mapa)
    local p = {"return {"}
    local function poner(k, v)
        if type(v) == "string" then p[#p + 1] = k .. "=" .. string.format("%q", v) .. ","
        else p[#p + 1] = k .. "=" .. tostring(v) .. "," end
    end
    for _, k in ipairs({"pico", "espada", "botas", "vidaMax", "vida", "mision", "jefe", "gano", "maxProf", "sel", "jugado", "casaX", "casaY", "escCuevas",
        "armadura", "baston", "hora", "jefe2", "version2", "version3", "arco", "bumeran", "mascota", "mascotas", "jefe3", "jefe4", "version4", "martillo", "fila", "aldea"}) do poner(k, S[k]) end
    poner("obras", Obra.texto()); poner("encargos", Aldea.texto())
    local bs = {}
    for k, b in pairs(S.baules or {}) do
        local c = {}
        for id, n in pairs(b) do if n > 0 then c[#c + 1] = id .. ":" .. n end end
        bs[#bs + 1] = k .. "=" .. table.concat(c, ",")
    end
    poner("baules", table.concat(bs, ";"))
    poner("x", floor(J.x * 10) / 10); poner("y", floor(J.y * 10) / 10)
    poner("comp", ok)
    local inv, st = {}, {}
    for k, v in pairs(S.inv) do inv[#inv + 1] = k .. ":" .. v end
    for k, v in pairs(S.stats) do st[#st + 1] = k .. ":" .. v end
    poner("inv", table.concat(inv, ";")); poner("stats", table.concat(st, ";"))
    poner("sup", table.concat(Mapa.sup, ",", 0, MW - 1))
    p[#p + 1] = "}"
    love.filesystem.write("partida.lua", table.concat(p, "\n"))
end

function Partida.hay() return love.filesystem.getInfo("partida.lua") and love.filesystem.getInfo("mundo.dat") end

function Partida.cargar()
    local ok, d = pcall(function()
        local f = love.filesystem.load("partida.lua")
        setfenv(f, {})
        return f()
    end)
    if not (ok and type(d) == "table") then return false end
    local datos = love.filesystem.read("mundo.dat")
    if not datos then return false end
    if d.comp then
        local ok2, m = pcall(love.data.decompress, "string", "zlib", datos)
        if not ok2 then return false end
        datos = m
    end
    if #datos ~= MW * MH then return false end
    local t = Mapa.t
    for i = 1, MW * MH do
        local v = datos:byte(i) - 65
        if not T[v] then v = 0 end
        t[i] = v
    end
    local function n(v, a, b, def) v = tonumber(v); if not v or v ~= v then return def end; return max(a, min(b, v)) end
    S = {inv = {}, stats = {}}
    S.pico = floor(n(d.pico, 1, 4, 1)); S.espada = floor(n(d.espada, 1, #GOLPE, 1))
    S.botas = d.botas == true; S.jefe = d.jefe == true; S.gano = d.gano == true
    S.vidaMax = floor(n(d.vidaMax, 5, VIDA_MAX, 5)); S.vida = floor(n(d.vida, 1, S.vidaMax, S.vidaMax))
    S.mision = floor(n(d.mision, 1, #MISIONES, 1)); S.maxProf = n(d.maxProf, 0, 999, 0)
    S.sel = type(d.sel) == "string" and d.sel or "mano"; S.jugado = n(d.jugado, 0, 1e9, 0)
    S.casaX = n(d.casaX, 0, MW * TS, (ARBOL - 1) * TS + 1); S.casaY = n(d.casaY, 0, MH * TS, (SUP - 2) * TS)
    for k, v in tostring(d.inv or ""):gmatch("(%a+):(%d+)") do if ITEM[k] then S.inv[k] = floor(n(v, 0, 99999, 0)) end end
    for k, v in tostring(d.stats or ""):gmatch("(%a+):(%d+)") do S.stats[k] = floor(n(v, 0, 1e9, 0)) end
    local i = 0
    for v in tostring(d.sup or ""):gmatch("(%-?%d+)") do Mapa.sup[i] = tonumber(v); i = i + 1 end
    for x = 0, MW - 1 do Mapa.sup[x] = Mapa.sup[x] or SUP end
    -- busca otra vez la camara y el corazon
    local JX, JY = ARBOL, SUP + 108
    Mapa.camara = {x1 = JX - 17, x2 = JX + 17, y1 = JY - 7, y2 = JY + 5}
    Mapa.corazon = {x = JX - 1, y = JY + 2}
    -- (pedido de Maximo) un mundo de antes: le pone las escaleras en las cuevas y te regala 10
    S.armadura = floor(n(d.armadura, 0, #BLOQUEA, 0)); S.baston = floor(n(d.baston, 0, 3, 0)); S.magia = 10
    -- (version 3)
    S.arco = d.arco == true; S.bumeran = d.bumeran == true; S.jefe3 = d.jefe3 == true; S.jefe4 = d.jefe4 == true
    S.mascotas = tostring(d.mascotas or ""):gsub("[^%a,]", "")
    S.mascota = (type(d.mascota) == "string" and MASCOTAS[d.mascota]) and d.mascota or ""
    Mapa.zonas()
    S.hora = n(d.hora, 0, 1, 0.08); S.jefe2 = d.jefe2 == true
    S.baules = {}
    for k, c in tostring(d.baules or ""):gmatch("(%-?%d+,%-?%d+)=([^;]*)") do
        local b = {}
        for id, v in c:gmatch("(%a+):(%d+)") do if ITEM[id] then b[id] = floor(n(v, 0, 99999, 0)) end end
        S.baules[k] = b
    end
    -- (version 2) un mundo de antes recibe los minerales nuevos, las minas y las semillas de corazon
    S.version2 = d.version2 == true
    if not S.version2 then
        Mapa.extras(love.math.newRandomGenerator(floor(love.timer.getTime() * 1000) % 1000000 + 7))
        S.version2 = true
        Partida.aviso = "NUEVO: MINAS ABANDONADAS, MINERALES, MAGIA Y MAS!"
    end
    -- (version 3) un mundo de antes recibe la nieve, el desierto, la piramide y el castillo de hielo
    S.version3 = d.version3 == true
    if not S.version3 then
        Mapa.biomas(love.math.newRandomGenerator(floor(love.timer.getTime() * 1000) % 1000000 + 11))
        S.version3 = true
        Partida.aviso = "NUEVO: NIEVE, DESIERTO, PIRAMIDE, JEFES, MASCOTAS Y ARMAS!"
    end
    -- (version 4) la aldea, los encargos, el martillo y las obras que no se acabaron
    S.martillo = d.martillo == true; S.fila = d.fila ~= false
    S.aldea = tonumber(d.aldea)
    Aldea.leer(d.encargos)
    S.version4 = d.version4 == true
    if not S.version4 or not S.aldea then
        Mapa.aldea()
        S.version4 = true
        Partida.aviso = "NUEVO: UNA ALDEA CON AMIGOS, CASAS CON ALBANILES Y MAS!"
    else
        Aldea.crear()
    end
    Obra.leer(d.obras)
    S.escCuevas = d.escCuevas == true
    if not S.escCuevas then
        Mapa.escalerasCueva()
        S.inv.escalera = (S.inv.escalera or 0) + 10
        S.escCuevas = true
        Partida.aviso = "NUEVO: ESCALERAS EN LAS CUEVAS Y 10 ESCALERAS DE REGALO!"
    end
    for x = 0, MW - 1 do Mapa.calcCielo(x) end
    J.x, J.y = n(d.x, 0, MW * TS - 10, S.casaX), n(d.y, 0, MH * TS - 30, S.casaY)
    J.vx, J.vy = 0, 0
    Ene.lista, Ene.balas = {}, {}
    Luz.sucio = true
    return true
end

-- =====================================================================
-- INVENTARIO Y BARRA DE BLOQUES
-- =====================================================================
local Inv = {}
function Inv.dar(id, n)
    S.inv[id] = (S.inv[id] or 0) + n
    S.stats[id] = (S.stats[id] or 0) + n
end
function Inv.hay(id) return S.inv[id] or 0 end
function Inv.quitar(id, n) S.inv[id] = max(0, (S.inv[id] or 0) - n) end
-- la barra: la herramienta y los bloques que tienes
function Inv.barra()
    local b = {"mano"}
    if (S.baston or 0) > 0 then b[#b + 1] = "baston" end
    if S.arco then b[#b + 1] = "arco" end
    if S.bumeran then b[#b + 1] = "bumeran" end
    for _, id in ipairs(ORDEN) do
        if ITEM[id].tile and (S.inv[id] or 0) > 0 then b[#b + 1] = id end
    end
    return b
end
function Inv.cambiar(d)
    local b = Inv.barra()
    local k = 1
    for i, id in ipairs(b) do if id == S.sel then k = i end end
    k = (k - 1 + d) % #b + 1
    S.sel = b[k]
    sonar("menu")
end
function Inv.actual()
    if ARMAS[S.sel] then
        if (S.sel == "baston" and (S.baston or 0) > 0) or (S.sel ~= "baston" and S[S.sel]) then return S.sel end
        S.sel = "mano"
    end
    if S.sel ~= "mano" and (S.inv[S.sel] or 0) <= 0 then S.sel = "mano" end
    return S.sel
end

-- =====================================================================
-- FISICA (cajas contra bloques)
-- =====================================================================
local function choca(x, y, w, h)
    for ty = floor(y / TS), floor((y + h - 0.01) / TS) do
        for tx = floor(x / TS), floor((x + w - 0.01) / TS) do
            if T[tile(tx, ty)].solido then return true end
        end
    end
    return false
end
local function mover(o, dt, subir)
    local pasos = max(1, math.ceil(max(abs(o.vx), abs(o.vy)) * dt / 6))
    local d = dt / pasos
    o.suelo = false
    o.pared = false
    for _ = 1, pasos do
        local nx = o.x + o.vx * d
        if choca(nx, o.y, o.w, o.h) then
            if subir and o.sueloAntes and not choca(nx, o.y - TS, o.w, o.h) and not choca(o.x, o.y - TS, o.w, o.h) then
                o.y = o.y - TS; o.x = nx; o.subio = 0.08
            else
                if o.vx > 0 then o.x = floor((nx + o.w) / TS) * TS - o.w - 0.01
                elseif o.vx < 0 then o.x = (floor(nx / TS) + 1) * TS + 0.01 end
                o.pared = true
                o.vx = 0
            end
        else o.x = nx end
        local ny = o.y + o.vy * d
        if choca(o.x, ny, o.w, o.h) then
            if o.vy > 0 then o.y = floor((ny + o.h) / TS) * TS - o.h - 0.01; o.suelo = true
            elseif o.vy < 0 then o.y = (floor(ny / TS) + 1) * TS + 0.01 end
            o.vy = 0
        else o.y = ny end
    end
    o.sueloAntes = o.suelo
end
local function tocan(a, b) return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h end

-- =====================================================================
-- RAMI (el jugador: un nino explorador con linterna en la cabeza)
-- =====================================================================
J.dir, J.vx, J.vy, J.inv, J.golpeT, J.swing, J.anim, J.poneT = 1, 0, 0, 0, 0, 0, 0, 0
J.x, J.y = 0, 0
function J.celdas()
    local cx = floor((J.x + J.w / 2) / TS)
    local cab = floor((J.y + 1) / TS)
    local pie = floor((J.y + J.h - 1) / TS)
    return cx, cab, pie
end
function J.prof()
    local _, _, pie = J.celdas()
    return max(0, pie - SUP)
end
-- el bloque al que apunta Rami
function J.objetivo(poner)
    local cx, cab, pie = J.celdas()
    -- con el joystick derecho: hacia donde lo empujas (8 direcciones)
    if IN.apunta then
        if IN.sy < 0 then return cx + IN.sx, cab - 1 end
        if IN.sy > 0 then return cx + IN.sx, pie + 1 end
        local ax = cx + IN.sx
        if poner then
            if tile(ax, pie) == 0 then return ax, pie end
            if tile(ax, cab) == 0 then return ax, cab end
            return ax, pie
        end
        if tile(ax, pie) ~= 0 then return ax, pie end
        if tile(ax, cab) ~= 0 then return ax, cab end
        if pie ~= cab + 1 and tile(ax, cab + 1) ~= 0 then return ax, cab + 1 end
        return ax, pie
    end
    local lr = (IN.act.der and 1 or 0) - (IN.act.izq and 1 or 0)
    if IN.act.arriba and lr == 0 then return cx, cab - 1 end
    if IN.act.abajo and lr == 0 then return cx, pie + 1 end
    if IN.act.arriba then return cx + lr, cab - 1 end
    if IN.act.abajo then return cx + lr, pie + 1 end
    local ax = cx + J.dir
    if poner then
        if tile(ax, pie) == 0 then return ax, pie end
        if tile(ax, cab) == 0 then return ax, cab end
        return ax, pie
    end
    if tile(ax, pie) ~= 0 then return ax, pie end
    if tile(ax, cab) ~= 0 then return ax, cab end
    if pie ~= cab + 1 and tile(ax, cab + 1) ~= 0 then return ax, cab + 1 end
    return ax, pie
end
function J.tocaEscalera()
    local cx, cab, pie = J.celdas()
    for y = cab, (IN.act.abajo and pie + 1 or pie) do if T[tile(cx, y)].esc then return true end end
    return false
end
function J.danar(n, desdeX)
    if J.inv > 0 or S.estado ~= "juego" then return end
    -- (version 2) la armadura a veces para el golpe
    if (S.armadura or 0) > 0 and rnd() < BLOQUEA[S.armadura] then
        J.inv = 0.6
        Fx.texto("BLOQUEADO!", J.x - 10, J.y - 8, C.blanco)
        Fx.chispas(J.x + J.w / 2, J.y + 8, C.blanco, 6, 40)
        sonar("golpe")
        return
    end
    S.vida = S.vida - n
    J.inv = 1.1
    J.vy = -150
    J.vx = (J.x + J.w / 2 < (desdeX or J.x)) and -110 or 110
    J.empuje = 0.2
    Fx.temblor = 0.25
    Fx.chispas(J.x + J.w / 2, J.y + 8, C.rojo, 8, 50)
    sonar("dano")
    if S.vida <= 0 then
        S.vida = 0
        S.estado = "muerto"; S.muertoT = 2.5
        sonar("muere")
    end
end
function J.romper(tx, ty)
    local id = tile(tx, ty)
    local d = T[id]
    ponerT(tx, ty, 0)
    Mapa.calcCielo(tx)
    Luz.sucio = true
    local px, py = tx * TS + 5, ty * TS + 5
    Fx.chispas(px, py, d.col or C.gris, 7, 45)
    sonar("rompe")
    if d.da then
        local n = d.cant or 1
        Inv.dar(d.da, n)
        Fx.texto("+" .. n .. " " .. ITEM[d.da].n, px - 12, py - 8, C.crema)
        if id == 5 and rnd() < 0.22 then Inv.dar("baya", 1); Fx.texto("+1 BAYAS", px - 12, py - 16, C.rojo) end
    end
    if d.tesoro then J.tesoro(ty - SUP, px, py) end
    if d.vidaMas then
        if S.vidaMax < VIDA_MAX then
            S.vidaMax = S.vidaMax + 1; S.vida = S.vidaMax
            Fx.avisar("UN CORAZON MAS! AHORA TIENES " .. S.vidaMax, 3, C.verde); sonar("mision")
            Fx.chispas(px, py, C.rojo, 18, 60)
        else Inv.dar("jugo", 1); Fx.avisar("VIDA AL MAXIMO: TE DA UN JUGO", 2) end
    end
    -- lo que estaba encima sin piso se cae (hongos, arbustos y faroles)
    local arriba = tile(tx, ty - 1)
    if arriba == 12 or arriba == 18 or arriba == 24 or arriba == 26 or arriba == 27 or arriba == 28 or arriba == 36 then J.romper(tx, ty - 1) end
    S.minar = nil
end
-- abre un cofre del tesoro: 3 premios segun lo hondo que este
local TESOROS = {
    {{"cobre", 3, 6}, {"farol", 2, 3}, {"jugo", 1, 1}, {"gel", 2, 4}, {"baya", 3, 5}, {"tablas", 4, 8}},
    {{"hierro", 3, 6}, {"cobre", 4, 8}, {"farol", 3, 4}, {"jugo", 1, 2}, {"ambar", 1, 2}, {"gel", 3, 5}},
    {{"luzita", 2, 4}, {"ambar", 2, 4}, {"hierro", 4, 6}, {"jugo", 2, 2}, {"farol", 4, 5}},
}
-- (version 2) los cofres tambien traen cosas nuevas
table.insert(TESOROS[1], {"carbon", 2, 4}); table.insert(TESOROS[1], {"polvo", 1, 2})
table.insert(TESOROS[2], {"plata", 2, 4}); table.insert(TESOROS[2], {"polvo", 2, 3})
table.insert(TESOROS[3], {"rubi", 1, 3}); table.insert(TESOROS[3], {"esmeralda", 1, 3}); table.insert(TESOROS[3], {"polvo", 2, 4})
-- (version 3)
table.insert(TESOROS[1], {"flecha", 5, 10}); table.insert(TESOROS[2], {"oro", 1, 3}); table.insert(TESOROS[3], {"cristal", 1, 3})
table.insert(TESOROS[3], {"oro", 2, 4})
function J.tesoro(prof, px, py)
    local lista = TESOROS[prof < 35 and 1 or (prof < 70 and 2 or 3)]
    local usados, txt = {}, {}
    for _ = 1, 3 do
        local k
        repeat k = rnd(1, #lista) until not usados[k]
        usados[k] = true
        local it = lista[k]
        local n = rnd(it[2], it[3])
        Inv.dar(it[1], n)
        txt[#txt + 1] = n .. " " .. ITEM[it[1]].n
    end
    S.stats.tesoros = (S.stats.tesoros or 0) + 1
    Fx.avisar("TESORO! " .. table.concat(txt, ", "), 3.5, C.amarillo)
    Fx.chispas(px, py, C.amarillo, 22, 70)
    sonar("mision")
end
function J.update(dt)
    local mx = (IN.act.der and 1 or 0) - (IN.act.izq and 1 or 0)
    if mx ~= 0 then J.dir = mx end
    if IN.apunta and IN.sx ~= 0 then J.dir = IN.sx end   -- mira hacia donde apuntas
    J.inv = max(0, J.inv - dt)
    J.empuje = max(0, (J.empuje or 0) - dt)
    if J.empuje <= 0 then J.vx = mx * 70 end
    -- escaleras
    local enEsc = J.tocaEscalera()
    if enEsc and (IN.act.arriba or IN.act.abajo) and not IN.act.b then J.escalando = true end
    if not enEsc then J.escalando = false end
    if J.escalando then
        J.vy = 0
        if not IN.act.b then J.vy = (IN.act.arriba and -85 or 0) + (IN.act.abajo and 85 or 0) end   -- (antes 55: Maximo queria subir mas facil)
        J.vx = J.vx * 0.6
    else
        J.vy = min(J.vy + 640 * dt, 380)
    end
    if IN.pres.a and (J.suelo or J.escalando or (J.coyote or 0) > 0) then
        J.vy = S.botas and -268 or -208
        J.escalando = false; J.coyote = 0
        sonar("salto")
    end
    if not IN.act.a and J.vy < -70 and not J.escalando then J.vy = -70 end
    J.suelo = false
    mover(J, dt, true)
    if J.suelo then J.coyote = 0.1 else J.coyote = max(0, (J.coyote or 0) - dt) end
    if mx ~= 0 and J.suelo then J.anim = J.anim + dt * 10 end
    -- picar, pegar y poner
    J.golpeT = max(0, J.golpeT - dt)
    J.poneT = max(0, J.poneT - dt)
    -- (idea de Maximo) B, el JOYSTICK DERECHO o los GATILLOS (R2 rompe, L2 pone): picar, pegar y poner.
    -- Lo que empiezas a hacer se queda hasta que sueltas: si estas rompiendo, solo rompe (no vuelve a poner).
    if IN.act.b or IN.act.r2 or IN.act.l2 then
        J.swing = (J.swing + dt * 7) % 1
        local sel = Inv.actual()
        if ARMAS[sel] and not IN.act.l2 then J.modo = "magia"
        elseif IN.act.r2 then J.modo = "romper"
        elseif IN.act.l2 then J.modo = "poner"
        elseif not J.modo then
            -- (arreglo pedido por Maximo) con B: si traes un bloque en la mano SOLO pones (nunca pica);
            -- con la mano (pico) rompes. R2 siempre rompe y L2 siempre pone.
            J.modo = (sel ~= "mano") and "poner" or "romper"
        end
        local pego = false
        if J.modo == "magia" then J.disparar(); pego = true; J.mira = nil end
        if J.modo ~= "magia" and J.golpeT <= 0 and (J.modo == "romper" or (IN.act.b and not IN.act.l2)) then
            pego = Ene.atacar()
            if pego then J.golpeT = 0.32 end
        end
        if not pego and J.golpeT < 0.2 then
            local tx, ty = J.objetivo(J.modo == "poner")
            J.mira = {tx, ty}
            local id = tile(tx, ty)
            if J.modo == "poner" then
                if sel == "mano" or not (ITEM[sel] and ITEM[sel].tile) then
                    if IN.pres.l2 then Fx.avisar("ELIGE UN BLOQUE CON L1/R1 PARA PONERLO", 1.5) end
                elseif id == 0 and J.poneT <= 0 then J.poner(sel, tx, ty) end
                S.minar = nil
            elseif id ~= 0 then
                J.picar(tx, ty, dt)
            else
                S.minar = nil
            end
        end
    else
        J.swing = 0
        S.minar = nil
        J.mira = nil
        J.modo = nil
        -- con el joystick derecho solo apuntas: el cuadrito te dice donde va a romper o poner
        if IN.apunta then
            local sel = Inv.actual()
            J.mira = {J.objetivo(sel ~= "mano")}
        end
    end
    -- la magia se llena sola poquito a poquito
    S.magia = min(10, (S.magia or 10) + dt * 1.2)
    J.magT = max(0, (J.magT or 0) - dt)
    -- tomar jugo
    if IN.pres.y then
        if Inv.hay("jugo") > 0 and S.vida < S.vidaMax then
            Inv.quitar("jugo", 1)
            S.vida = min(S.vidaMax, S.vida + 3)
            Fx.texto("+3 VIDA", J.x - 6, J.y - 6, C.verde); sonar("toma")
        elseif Inv.hay("jugo") <= 0 then Fx.avisar("NO TIENES JUGO: JUNTA 3 BAYAS Y FABRICALO", 2.5)
        else Fx.avisar("TU VIDA YA ESTA LLENA", 1.5) end
    end
    -- profundidad y corazon de savia
    local p = J.prof()
    if p > S.maxProf then S.maxProf = p end
    local c = Mapa.corazon
    local caja = {x = c.x * TS - 2, y = c.y * TS - 2, w = 2 * TS + 4, h = 2 * TS + 4}
    if tocan(J, caja) then
        if S.jefe and not S.gano then
            S.gano = true; S.estado = "gano"; S.ganoT = 0
            sonar("gana")
            for _ = 1, 4 do Fx.chispas(c.x * TS + 10, c.y * TS + 10, ARCOIRIS[rnd(1, 6)], 15, 90) end
        elseif not S.jefe and (S.avisoCor or 0) <= 0 then
            Fx.avisar("LA LARVA REINA CUIDA EL CORAZON!", 2); S.avisoCor = 3
        end
    end
    S.avisoCor = max(0, (S.avisoCor or 0) - dt)
    if J.y > MH * TS then J.x, J.y = S.casaX, S.casaY end
end
-- (idea de Maximo) MAGIA: el baston dispara hacia donde apuntas
function J.disparar()
    if (J.magT or 0) > 0 then return end
    if S.sel == "arco" or S.sel == "bumeran" then return J.dispararArma(S.sel) end
    if S.magia < 1 then
        if (S.avisoPico or 0) <= 0 then Fx.avisar("SIN MAGIA: ESPERA UN POQUITO", 1.2); S.avisoPico = 1.2 end
        return
    end
    local dx, dy
    if IN.apunta then dx, dy = IN.sx, IN.sy
    else
        dx = (IN.act.der and 1 or 0) - (IN.act.izq and 1 or 0)
        dy = (IN.act.abajo and 1 or 0) - (IN.act.arriba and 1 or 0)
        if dx == 0 and dy == 0 then dx = J.dir end
    end
    local l = sqrt(dx * dx + dy * dy); dx, dy = dx / l, dy / l
    if dx ~= 0 then J.dir = dx > 0 and 1 or -1 end
    local nv = S.baston
    local x, y = J.x + J.w / 2, J.y + 7
    local function bala(ang, vel, dano, rad)
        local c, s = cos(ang), sin(ang)
        local vx, vy = (dx * c - dy * s) * vel, (dx * s + dy * c) * vel
        Ene.magia[#Ene.magia + 1] = {x = x, y = y, vx = vx, vy = vy, t = 1.1, dano = dano, r = rad, nv = nv}
    end
    if nv == 1 then bala(0, 230, 2, 2); J.magT = 0.28
    elseif nv == 2 then bala(0, 170, 4, 4); J.magT = 0.45
    else bala(-0.22, 210, 3, 3); bala(0, 210, 3, 3); bala(0.22, 210, 3, 3); J.magT = 0.4 end
    S.magia = S.magia - 1
    sonar("toma")
end
function J.picar(tx, ty, dt)
    local id = tile(tx, ty)
    local d = T[id]
    if d.baul then   -- el baul no se rompe: se abre
        if IN.pres.b or IN.pres.r2 then Baul.abrir(tx, ty) end
        S.minar = nil
        return
    end
    if d.poder > S.pico then
        if (S.avisoPico or 0) <= 0 then
            local falta = PICOS[min(4, d.poder)] or "UN PICO MAS FUERTE"
            if d.poder >= 99 then Fx.avisar("ESTE BLOQUE NO SE PUEDE ROMPER", 1.5)
            else Fx.avisar(d.n .. ": NECESITAS " .. falta, 2) end
            sonar("error")
            S.avisoPico = 1.5
        end
        S.minar = nil
        return
    end
    if not S.minar or S.minar.x ~= tx or S.minar.y ~= ty then S.minar = {x = tx, y = ty, p = 0, s = 0} end
    S.minar.p = S.minar.p + dt * (0.75 + 0.5 * S.pico) / d.dur
    S.minar.s = S.minar.s - dt
    if S.minar.s <= 0 then S.minar.s = 0.22; sonar("pica"); Fx.chispas(tx * TS + 5, ty * TS + 5, d.col or C.gris, 2, 25) end
    if S.minar.p >= 1 then J.romper(tx, ty) end
end
function J.poner(sel, tx, ty)
    -- (arreglo: con el arco, bumeran o baston en la mano y L2 el juego se cerraba)
    local it = ITEM[sel]
    local id = it and it.tile
    if not id then return end
    if T[id].solido then
        local caja = {x = tx * TS, y = ty * TS, w = TS, h = TS}
        if tocan(J, caja) then return end
        for _, e in ipairs(Ene.lista) do if tocan(e, caja) then return end end
    end
    if ty < 0 or ty >= MH - 1 then return end
    ponerT(tx, ty, id)
    Inv.quitar(sel, 1)
    Mapa.calcCielo(tx)
    Luz.sucio = true
    J.poneT = 0.16
    sonar("pone")
end

-- =====================================================================
-- ENEMIGOS: babosas de lodo, polillas sombra, escarabajos de roca y la LARVA REINA
-- =====================================================================
local TIPOS = {
    babosa = {w = 10, h = 7, vida = 3, dano = 1, vel = 22, cae = true, da = {"gel", 1, 2}, col = {0.6, 0.4, 0.85}},
    polilla = {w = 9, h = 7, vida = 2, dano = 1, vel = 34, vuela = true, da = {"hongo", 1, 1}, col = {0.35, 0.3, 0.45}},
    escarabajo = {w = 11, h = 8, vida = 7, dano = 2, vel = 38, cae = true, da = {"ambar", 1, 1}, col = {0.7, 0.2, 0.2}},
    larva = {w = 40, h = 22, vida = 60, dano = 2, vel = 30, cae = true, jefe = true, col = {0.95, 0.85, 0.55}, nombre = "LARVA REINA"},
    -- (version 2) bichos nuevos y el jefe del bosque
    luciernaga = {w = 7, h = 6, vida = 2, dano = 1, vel = 40, vuela = true, da = {"polvo", 1, 2}, col = {1, 0.95, 0.4}},
    topo = {w = 11, h = 8, vida = 5, dano = 1, vel = 30, cae = true, da = {"plata", 1, 2}, col = {0.5, 0.4, 0.55}},
    corteza = {w = 34, h = 20, vida = 45, dano = 2, vel = 40, cae = true, jefe = true, jefe2 = true, col = {0.5, 0.33, 0.18}, nombre = "ESCARABAJO GIGANTE DE CORTEZA"},
    -- (ideas de Maximo, version 3) bichos de los lugares nuevos, animalitos y 2 jefes
    murcielago = {w = 8, h = 6, vida = 2, dano = 1, vel = 50, vuela = true, da = {"polvo", 1, 1}, col = {0.35, 0.25, 0.4}},
    escorpion = {w = 12, h = 7, vida = 5, dano = 2, vel = 36, cae = true, da = {"oro", 1, 2}, col = {0.75, 0.5, 0.2}},
    muneco = {w = 9, h = 13, vida = 5, dano = 1, vel = 16, cae = true, tira = true, da = {"nieve", 2, 4}, col = {0.95, 0.97, 1}},
    momia = {w = 7, h = 16, vida = 8, dano = 2, vel = 20, cae = true, da = {"oro", 1, 3}, col = {0.85, 0.8, 0.65}},
    conejo = {w = 7, h = 6, vida = 1, dano = 0, vel = 45, cae = true, amigo = true, col = {0.9, 0.85, 0.8}},
    pinguino = {w = 7, h = 9, vida = 1, dano = 0, vel = 20, cae = true, amigo = true, col = {0.15, 0.15, 0.2}},
    lagartija = {w = 9, h = 4, vida = 1, dano = 0, vel = 55, cae = true, amigo = true, col = {0.4, 0.7, 0.3}},
    gusano = {w = 46, h = 14, vida = 70, dano = 2, vel = 45, cae = true, jefe = true, col = {0.85, 0.65, 0.35}, nombre = "GUSANO DE ARENA"},
    gigante = {w = 22, h = 30, vida = 85, dano = 3, vel = 26, cae = true, jefe = true, col = {0.7, 0.88, 1}, nombre = "GIGANTE DE ESCARCHA"},
}
Ene.magia = {}
Ene.j2T = 20
function Ene.nuevo(tipo, x, y)
    local tp = TIPOS[tipo]
    local e = {tipo = tipo, tp = tp, x = x, y = y, w = tp.w, h = tp.h, vx = 0, vy = 0, vida = tp.vida, t = rnd() * 3, flash = 0, empuje = 0}
    Ene.lista[#Ene.lista + 1] = e
    return e
end
function Ene.aparecer()
    local n = 0
    for _, e in ipairs(Ene.lista) do if not e.tp.jefe then n = n + 1 end end
    if n >= (S.noche and 7 or 5) then return end
    local cx, _, pie = J.celdas()
    for _ = 1, 12 do
        local lado = rnd() < 0.5 and -1 or 1
        local x = cx + lado * rnd(18, 28)
        local y = pie + rnd(-8, 8)
        if x > 2 and x < MW - 3 and y > 2 and y < MH - 3 and abs(x - ARBOL) > 12
            and (tile(x, y) == 0 or tile(x, y) == 46) and (tile(x, y - 1) == 0 or tile(x, y - 1) == 46) and T[tile(x, y + 1)].solido then
            local d = y - SUP
            local tipo
            local q = rnd()
            local zona = Mapa.zona(x)
            if Mapa.enPiramide(x, y) then tipo = "momia"
            elseif d < 8 and not S.noche and q < 0.35 then tipo = (zona == "nieve" and "pinguino") or (zona == "desierto" and "lagartija") or "conejo"
            elseif d < 8 and zona == "nieve" then tipo = q < 0.75 and "muneco" or "babosa"
            elseif d < 8 and zona == "desierto" then tipo = q < 0.75 and "escorpion" or "babosa"
            elseif d < 8 then tipo = (S.noche and q < 0.6) and "luciernaga" or "babosa"
            elseif q < 0.18 then tipo = "murcielago"
            elseif d < 30 then tipo = q < 0.55 and "polilla" or "babosa"
            elseif d < 60 then tipo = q < 0.45 and "polilla" or (q < 0.72 and "topo" or "babosa")
            else tipo = q < 0.45 and "escarabajo" or (q < 0.75 and "topo" or "polilla") end
            local cam = Mapa.camara
            if not (x >= cam.x1 - 3 and x <= cam.x2 + 3 and y >= cam.y1 - 3 and y <= cam.y2 + 3) then
                Ene.nuevo(tipo, x * TS, (y + 1) * TS - TIPOS[tipo].h - 0.5)
            end
            return
        end
    end
end
function Ene.atacar()
    local caja = {x = J.dir > 0 and (J.x + J.w - 2) or (J.x - 15), y = J.y - 3, w = 17, h = J.h + 6}
    local pego = false
    for _, e in ipairs(Ene.lista) do
        if e.flash <= 0 and not e.tp.amigo and tocan(caja, e) then
            pego = true
            e.vida = e.vida - GOLPE[S.espada]
            e.flash = e.tp.jefe and 0.3 or 0.2
            if not e.tp.jefe then e.vx = J.dir * 120; e.vy = -110; e.empuje = 0.25 end
            Fx.chispas(e.x + e.w / 2, e.y + e.h / 2, C.blanco, 5, 40)
            Fx.texto("-" .. GOLPE[S.espada], e.x, e.y - 6, C.amarillo)
            sonar("golpe")
        end
    end
    return pego
end
function Ene.update(dt)
    Ene.t = Ene.t - dt
    if Ene.t <= 0 then Ene.t = 2 + rnd() * 2.5; Ene.aparecer() end
    -- la Larva Reina despierta cuando entras a su camara
    local cam = Mapa.camara
    local cx, cab = J.celdas()
    if not S.jefe and cx >= cam.x1 and cx <= cam.x2 and cab >= cam.y1 - 1 and cab <= cam.y2 then
        local hay = false
        for _, e in ipairs(Ene.lista) do if e.tipo == "larva" then hay = true end end
        if not hay then
            local b = Ene.nuevo("larva", (ARBOL + 8) * TS, (cam.y2 - 1) * TS - 22.5)
            b.fase = 0; b.tiro = 2.5
            sonar("jefe"); Fx.temblor = 0.6
            Fx.avisar("LA LARVA REINA DESPERTO!", 3, C.rojo)
        end
    end
    -- (version 2) de noche, en el bosque lejos del arbol, sale el ESCARABAJO GIGANTE DE CORTEZA
    Ene.j2T = Ene.j2T - dt
    if S.noche and not S.jefe2 and Ene.j2T <= 0 and J.prof() <= 4 and abs(cx - ARBOL) > 25 then
        local hay = false
        for _, e in ipairs(Ene.lista) do if e.tipo == "corteza" then hay = true end end
        local lado = (cx > ARBOL) and 1 or -1
        local bx = cx + lado * 16
        if not hay and bx > 3 and bx < MW - 5 then
            local b = Ene.nuevo("corteza", bx * TS, (Mapa.sup[bx] - 2) * TS - 1)
            b.tiro = 2
            sonar("jefe"); Fx.temblor = 0.5
            Fx.avisar("EL ESCARABAJO GIGANTE DE CORTEZA SALIO DEL BOSQUE!", 3.5, C.rojo)
        end
        Ene.j2T = 45
    end
    Ene.salas(cx, cab)
    local jx, jy = J.x + J.w / 2, J.y + J.h / 2
    for k = #Ene.lista, 1, -1 do
        local e = Ene.lista[k]
        local tp = e.tp
        e.t = e.t + dt
        e.flash = max(0, e.flash - dt)
        e.empuje = max(0, e.empuje - dt)
        local ex, ey = e.x + e.w / 2, e.y + e.h / 2
        local dx, dy = jx - ex, jy - ey
        local dist = sqrt(dx * dx + dy * dy)
        local lado = dx > 0 and 1 or -1
        if tp.vuela then
            if e.empuje <= 0 then
                local v = dist < 130 and tp.vel or 8
                local tx, ty = dx / max(1, dist), dy / max(1, dist)
                e.vx = e.vx + (tx * v - e.vx) * min(1, dt * 2)
                e.vy = e.vy + (ty * v + sin(e.t * 5) * 22 - e.vy) * min(1, dt * 2)
            else e.vy = e.vy + 200 * dt end
            mover(e, dt)
        elseif tp.jefe then
            local rapido = e.vida < tp.vida / 2 and 1.6 or 1
            if e.empuje <= 0 then e.vx = lado * tp.vel * rapido end
            e.vy = min(e.vy + 600 * dt, 380)
            mover(e, dt)
            e.tiro = e.tiro - dt * rapido
            if e.tipo == "corteza" or e.tipo == "gusano" then
                -- el escarabajo gigante (y el gusano de arena) salta hacia ti
                if e.tiro <= 0 and e.suelo then e.tiro = (e.tipo == "gusano") and 1.7 or 2.2; e.vy = -250; e.vx = lado * 120; e.empuje = 0.7; sonar("golpe") end
                if e.pared and e.suelo then e.vy = -200 end
            elseif e.tiro <= 0 then
                e.tiro = 2.4
                local hielo = (e.tipo == "gigante") and {0.75, 0.92, 1} or nil
                for i = -1, 1 do
                    Ene.balas[#Ene.balas + 1] = {x = ex, y = e.y + 4, vx = lado * (60 + i * 35) + dx * 0.3, vy = -150 - abs(i) * 20, t = 4, col = hielo}
                end
                sonar("golpe")
            end
        elseif tp.amigo then
            Ene.animalito(e, dt, dist, lado)
        else
            if e.empuje <= 0 then
                if dist < 140 then e.vx = lado * tp.vel else e.vx = sin(e.t * 0.7) * tp.vel * 0.5 end
            end
            -- el muneco de nieve te avienta bolas de nieve
            if tp.tira and dist < 150 then
                e.tiro = (e.tiro or 2) - dt
                if e.tiro <= 0 then e.tiro = 2.3; Ene.balas[#Ene.balas + 1] = {x = ex, y = e.y + 3, vx = lado * 110, vy = -120, t = 3, col = {1, 1, 1}} end
            end
            e.vy = min(e.vy + 600 * dt, 380)
            local ant = e.x
            mover(e, dt)
            if e.suelo then
                if e.tipo == "babosa" then
                    e.salta = (e.salta or 1.5) - dt
                    if e.salta <= 0 then e.vy = -150; e.salta = 1.4 + rnd() * 1.3 end
                elseif e.pared then e.vy = -190 end
            end
        end
        if tp.dano > 0 and e.flash <= 0.05 and tocan(e, J) then J.danar(tp.dano, ex) end
        -- se va si queda muy lejos
        if e.tipo == "corteza" and (dist > 520 or not S.noche) and e.vida > 0 then
            table.remove(Ene.lista, k)
            Fx.avisar("EL ESCARABAJO GIGANTE SE FUE AL BOSQUE", 2.5)
        elseif not tp.jefe and dist > 420 then table.remove(Ene.lista, k)
        elseif e.vida <= 0 then
            table.remove(Ene.lista, k)
            sonar("muere")
            Fx.chispas(ex, ey, tp.col, tp.jefe and 50 or 12, tp.jefe and 120 or 60)
            S.stats["mata" .. e.tipo] = (S.stats["mata" .. e.tipo] or 0) + 1
            if Ene.premioJefe(e) then
            elseif tp.jefe2 then
                S.jefe2 = true
                Inv.dar("polvo", 8); Inv.dar("esmeralda", 4); Inv.dar("rubi", 3)
                if S.vidaMax < VIDA_MAX then S.vidaMax = S.vidaMax + 1 end
                S.vida = S.vidaMax
                Fx.avisar("VENCISTE AL ESCARABAJO GIGANTE! +1 CORAZON Y TESOROS", 4, C.verde)
                Fx.temblor = 0.6; sonar("mision")
            elseif tp.jefe then
                S.jefe = true
                Ene.balas = {}
                Inv.dar("ambar", 10); Inv.dar("luzita", 6)
                Fx.avisar("VENCISTE A LA LARVA REINA! TOCA EL CORAZON", 4, C.verde)
                Fx.temblor = 0.8
                sonar("mision")
            elseif tp.da and rnd() < 0.8 then
                local n = rnd(tp.da[2], tp.da[3])
                Inv.dar(tp.da[1], n)
                Fx.texto("+" .. n .. " " .. ITEM[tp.da[1]].n, ex - 10, ey - 10, C.crema)
            end
        end
    end
    -- la magia de Rami
    for k = #Ene.magia, 1, -1 do
        local m = Ene.magia[k]
        m.t = m.t - dt
        if m.grav then m.vy = m.vy + m.grav * dt end
        if m.bum then J.bumVuelo(m, dt) end
        m.x = m.x + m.vx * dt; m.y = m.y + m.vy * dt
        local quita = m.t <= 0 or (not m.bum and solido(floor(m.x / TS), floor(m.y / TS)))
        if not quita then
            for _, e in ipairs(Ene.lista) do
                if e.vida > 0 and not e.tp.amigo and (not m.bum or e.flash <= 0) and tocan({x = m.x - m.r, y = m.y - m.r, w = m.r * 2, h = m.r * 2}, e) then
                    e.vida = e.vida - m.dano
                    e.flash = 0.15
                    if not e.tp.jefe then e.vx = (m.vx > 0 and 1 or -1) * 90; e.vy = -90; e.empuje = 0.2 end
                    Fx.texto("-" .. m.dano, e.x, e.y - 6, COL_MAGIA[m.nv])
                    sonar("golpe")
                    quita = not m.bum
                    break
                end
            end
        end
        if quita then
            if m.bum then J.bumOut = false end
            table.remove(Ene.magia, k)
            Fx.chispas(m.x, m.y, COL_MAGIA[m.nv], m.nv == 2 and 10 or 5, 40)
        end
    end
    for k = #Ene.balas, 1, -1 do
        local b = Ene.balas[k]
        b.t = b.t - dt
        b.vy = b.vy + 260 * dt
        b.x = b.x + b.vx * dt; b.y = b.y + b.vy * dt
        if b.t <= 0 or solido(floor(b.x / TS), floor(b.y / TS)) then
            table.remove(Ene.balas, k)
            Fx.chispas(b.x, b.y, b.col or TIPOS.babosa.col, 4, 30)
        elseif tocan({x = b.x - 3, y = b.y - 3, w = 6, h = 6}, J) then
            table.remove(Ene.balas, k)
            J.danar(1, b.x)
        end
    end
end

-- =====================================================================
-- LUZ: el cielo ilumina hacia abajo, los faroles, hongos y la luzita brillan
-- =====================================================================
Luz.M = 8
Luz.vw, Luz.vh = floor(W / TS) + 2, floor(H / TS) + 2
Luz.l, Luz.s = {}, {}
Luz.iw, Luz.ih = Luz.vw + 4, Luz.vh + 4
local okFfi, ffi = pcall(require, "ffi")
function Luz.crear()
    Luz.data = love.image.newImageData(Luz.iw, Luz.ih)
    -- el color de la oscuridad es siempre el mismo: solo cambia lo transparente
    for j = 0, Luz.ih - 1 do for i = 0, Luz.iw - 1 do Luz.data:setPixel(i, j, 0.02, 0.01, 0.04, 1) end end
    Luz.ptr = nil
    if okFfi and Luz.data.getFFIPointer then
        local ok, p = pcall(function() return ffi.cast("uint8_t*", Luz.data:getFFIPointer()) end)
        if ok and p then Luz.ptr = p end
    end
    Luz.img = lg.newImage(Luz.data)
    Luz.img:setFilter("linear", "linear")
end
function Luz.calcular(tx0, ty0)
    local M = Luz.M
    local w, h = Luz.iw + 2 * M, Luz.ih + 2 * M
    local bx, by = tx0 - M, ty0 - M
    local l, s = Luz.l, Luz.s
    local t = Mapa.t
    for j = 0, h - 1 do
        local y = by + j
        for i = 0, w - 1 do
            local x = bx + i
            local k = j * w + i
            local v, sol = 0, false
            if x < 0 or x >= MW then v = 0; sol = true
            elseif y < 0 then v = 1
            elseif y >= MH then v = 0; sol = true
            else
                local id = t[y * MW + x + 1]
                local d = T[id]
                sol = d.solido
                if y < Mapa.cielo[x] then v = Luz.k
                elseif y < Mapa.sup[x] and not sol and not fondoMadera(x, y) then v = 0.9 * Luz.k   -- afuera, debajo de ramas
                elseif d.luz then v = d.luz end
            end
            l[k] = v; s[k] = sol
        end
    end
    -- Rami tiene una linterna en la cabeza
    local pi_, pj = floor((J.x + J.w / 2) / TS) - bx, floor((J.y + 4) / TS) - by
    if pi_ >= 0 and pi_ < w and pj >= 0 and pj < h then l[pj * w + pi_] = max(l[pj * w + pi_], 0.78) end
    for _, e in ipairs(Ene.lista) do
        if e.tp.jefe then
            local ei, ej = floor((e.x + e.w / 2) / TS) - bx, floor((e.y + e.h / 2) / TS) - by
            if ei >= 0 and ei < w and ej >= 0 and ej < h then l[ej * w + ei] = max(l[ej * w + ei], 0.6) end
        end
    end
    for _ = 1, 2 do
        for j = 0, h - 1 do
            for i = 0, w - 1 do
                local k = j * w + i
                local dec = s[k] and 0.24 or 0.065
                local m = l[k]
                if i > 0 and l[k - 1] - dec > m then m = l[k - 1] - dec end
                if j > 0 and l[k - w] - dec > m then m = l[k - w] - dec end
                l[k] = m
            end
        end
        for j = h - 1, 0, -1 do
            for i = w - 1, 0, -1 do
                local k = j * w + i
                local dec = s[k] and 0.24 or 0.065
                local m = l[k]
                if i < w - 1 and l[k + 1] - dec > m then m = l[k + 1] - dec end
                if j < h - 1 and l[k + w] - dec > m then m = l[k + w] - dec end
                l[k] = m
            end
        end
    end
    local d = Luz.data
    local p = Luz.ptr
    for j = 0, Luz.ih - 1 do
        for i = 0, Luz.iw - 1 do
            local v = min(1, l[(j + M) * w + i + M])
            local a = (1 - v)
            a = a * a * 0.96
            if p then p[(j * Luz.iw + i) * 4 + 3] = floor(a * 255 + 0.5)
            else d:setPixel(i, j, 0.02, 0.01, 0.04, a) end
        end
    end
    Luz.img:replacePixels(d)
    Luz.x0, Luz.y0 = tx0, ty0
end

-- =====================================================================
-- MISIONES
-- =====================================================================
local Mis = {t = 0}
function Mis.revisar(dt)
    Mis.t = Mis.t - dt
    if Mis.t > 0 then return end
    Mis.t = 0.4
    local m = MISIONES[S.mision]
    if m and S.mision < #MISIONES and m.ok() then
        S.mision = S.mision + 1
        Inv.dar("jugo", 1)
        Fx.avisar("MISION CUMPLIDA! +1 JUGO DE BAYAS", 3, C.verde)
        sonar("mision")
        Fx.chispas(J.x + J.w / 2, J.y, C.amarillo, 20, 70)
    end
end

-- =====================================================================
-- FABRICAR
-- =====================================================================
-- (idea de Maximo) BAUL: guarda tus cosas. A pasa todo de un lado al otro, Y recoge el baul.
Baul = {lado = 1, sel = 1}
function Baul.abrir(tx, ty)
    S.baules = S.baules or {}
    Baul.k = tx .. "," .. ty
    Baul.x, Baul.y = tx, ty
    S.baules[Baul.k] = S.baules[Baul.k] or {}
    Baul.lado, Baul.sel = 1, 1
    S.estado = "baul"; sonar("menu")
end
function Baul.lista(lado)
    local de = (lado == 1) and S.inv or S.baules[Baul.k]
    local l = {}
    for _, id in ipairs(ORDEN) do if (de[id] or 0) > 0 then l[#l + 1] = id end end
    return l, de
end
function Baul.update()
    local l, de = Baul.lista(Baul.lado)
    if IN.pres.izq or IN.pres.der then Baul.lado = 3 - Baul.lado; Baul.sel = 1; sonar("menu"); l, de = Baul.lista(Baul.lado) end
    if #l > 0 then
        if IN.rep("arriba") then Baul.sel = (Baul.sel - 2) % #l + 1; sonar("menu") end
        if IN.rep("abajo") then Baul.sel = Baul.sel % #l + 1; sonar("menu") end
        Baul.sel = max(1, min(#l, Baul.sel))
        if IN.pres.a then
            local id = l[Baul.sel]
            local a = (Baul.lado == 1) and S.baules[Baul.k] or S.inv
            a[id] = (a[id] or 0) + de[id]; de[id] = nil
            sonar("pone")
        end
    end
    if IN.pres.y then
        for id, v in pairs(S.baules[Baul.k]) do S.inv[id] = (S.inv[id] or 0) + v end
        S.baules[Baul.k] = nil
        ponerT(Baul.x, Baul.y, 0); Inv.dar("baul", 1); Luz.sucio = true
        Fx.avisar("RECOGISTE EL BAUL CON TODO", 2, C.verde)
        S.estado = "juego"; sonar("rompe")
    elseif IN.pres.b or IN.pres.x or IN.pres.start then S.estado = "juego"; sonar("menu") end
end
local Fab = {sel = 1, scroll = 0}
-- hay una MESA o un HORNO cerca de Rami?
function Fab.cerca(en)
    if not en then return true end
    local id = ESTACION[en]
    local cx, cab, pie = J.celdas()
    for y = cab - 4, pie + 2 do for x = cx - 5, cx + 5 do if tile(x, y) == id then return true end end end
    return false
end
function Fab.puede(r)
    if r.mascota and Mas.tiene(r.mascota) then
        if S.mascota == r.mascota then return false, "YA ESTA CONTIGO" end
        return true
    end
    if r.arma and S[r.arma] then return false, "YA LO TIENES" end
    if not Fab.cerca(r.en) then return false, (r.en == "horno") and "PONTE CERCA DE UN HORNO" or "PONTE CERCA DE UNA MESA DE TRABAJO" end
    for _, p in ipairs(r.pide) do if Inv.hay(p[1]) < p[2] then return false end end
    if r.pico and S.pico >= r.pico then return false, "YA LO TIENES" end
    if r.espada and S.espada >= r.espada then return false, "YA LO TIENES" end
    if r.botas and S.botas then return false, "YA LAS TIENES" end
    if r.vida and S.vidaMax >= VIDA_MAX then return false, "VIDA AL MAXIMO" end
    if r.armadura and (S.armadura or 0) >= r.armadura then return false, "YA LA TIENES" end
    if r.baston and (S.baston or 0) >= r.baston then return false, "YA LO TIENES" end
    return true
end
function Fab.hacer(r)
    local ok, porque = Fab.puede(r)
    if not ok then sonar("error"); Fx.avisar(porque or "TE FALTAN MATERIALES", 1.5, C.rojo); return end
    if not (r.mascota and Mas.tiene(r.mascota)) then
        for _, p in ipairs(r.pide) do Inv.quitar(p[1], p[2]) end
    end
    if r.mascota then Mas.elegir(r.mascota); sonar("fabrica"); return end
    if r.arma then S[r.arma] = true; S.sel = r.arma end
    if r.da then Inv.dar(r.da, r.cant)
    elseif r.pico then S.pico = r.pico
    elseif r.espada then S.espada = r.espada
    elseif r.botas then S.botas = true
    elseif r.armadura then S.armadura = r.armadura
    elseif r.baston then S.baston = r.baston; S.sel = "baston"
    elseif r.vida then S.vidaMax = S.vidaMax + 1; S.vida = S.vidaMax end
    sonar("fabrica")
    Fx.avisar("FABRICASTE: " .. r.n, 2, C.verde)
end
function Fab.update()
    if IN.rep("arriba") then Fab.sel = (Fab.sel - 2) % #RECETAS + 1; sonar("menu") end
    if IN.rep("abajo") then Fab.sel = Fab.sel % #RECETAS + 1; sonar("menu") end
    if IN.pres.a or IN.pres.b then Fab.hacer(RECETAS[Fab.sel]) end
    if IN.pres.x or IN.pres.start or IN.pres.y then S.estado = "juego"; sonar("menu") end
    if Fab.sel <= Fab.scroll then Fab.scroll = Fab.sel - 1 end
    if Fab.sel > Fab.scroll + 10 then Fab.scroll = Fab.sel - 10 end
end

-- =====================================================================
-- DIBUJAR
-- =====================================================================
local Dib = {}
function Dib.cielo()
    local prof = (Cam.y + H / 2) / TS - SUP
    local k = max(0, min(1, prof / 20))
    local dk = (Luz.k - 0.28) / 0.72   -- 1 de dia, 0 de noche
    local cr, cg, cb = 0.45 * dk + 0.04 * (1 - dk), 0.75 * dk + 0.06 * (1 - dk), 0.95 * dk + 0.2 * (1 - dk)
    if S.hora and S.hora > 0.6 and S.hora < 0.7 then cr = cr + 0.35 * dk * (1 - dk) * 4; cg = cg + 0.1 * dk * (1 - dk) * 4 end   -- atardecer naranja
    lg.setColor(cr * (1 - k) + 0.04 * k, cg * (1 - k) + 0.03 * k, cb * (1 - k) + 0.06 * k)
    lg.rectangle("fill", 0, 0, W, H)
    if k < 1 then
        -- nubes y colinas lejanas (se mueven mas lento: parallax)
        local a = 1 - k
        local alto = (Cam.y - (SUP - 12) * TS) * 0.1
        local h = S.hora or 0.08
        -- estrellas de noche
        if dk < 1 then
            for i = 0, 40 do
                lg.setColor(1, 1, 0.9, (1 - dk) * a * (0.5 + 0.5 * sin(tiempo * 2 + i)))
                lg.rectangle("fill", (i * 137) % W, (i * 71) % floor(H * 0.45) - alto * 0.5, 1, 1)
            end
        end
        -- el sol cruza el cielo de dia; la luna de noche
        if h < 0.68 then
            local f = h / 0.68
            local sx, sy = W * (0.08 + 0.84 * f), 30 + (1 - sin(f * math.pi)) * 50 - alto
            for i = 3, 1, -1 do lg.setColor(1, 0.95, 0.6, 0.12 * a); lg.circle("fill", sx, sy, 10 + i * 6) end
            lg.setColor(1, 0.97, 0.75, a); lg.circle("fill", sx, sy, 11)
        else
            local f = (h - 0.68) / 0.32
            local sx, sy = W * (0.08 + 0.84 * f), 30 + (1 - sin(f * math.pi)) * 50 - alto
            lg.setColor(0.8, 0.85, 1, 0.12 * a); lg.circle("fill", sx, sy, 16)
            lg.setColor(0.92, 0.94, 1, a); lg.circle("fill", sx, sy, 9)
            lg.setColor(0.75, 0.78, 0.88, a); lg.circle("fill", sx - 3, sy - 2, 2); lg.circle("fill", sx + 3, sy + 3, 1.5)
        end
        local oscuro = 0.35 + 0.65 * dk
        -- montanas lejanas (azuladas) con mesetas
        lg.setColor(0.55 * oscuro, 0.65 * oscuro, 0.82 * oscuro, a)
        local lejos = (SUP * TS - Cam.y) * 0.45 + H * 0.25
        for x = 0, W, 4 do
            local wx = x + Cam.x * 0.12
            local m = sin(wx * 0.011) * 26 + sin(wx * 0.027 + 1) * 14
            if m > 18 then m = 18 + (m - 18) * 0.2 end
            lg.rectangle("fill", x, lejos - 40 - m, 4, H)
        end
        lg.setColor(oscuro, oscuro, oscuro, 0.8 * a)
        for i = 0, 6 do
            local x = ((i * 97 - Cam.x * 0.15 + tiempo * 4) % (W + 80)) - 40
            local y = 20 + (i * 37) % 50 - (Cam.y - (SUP - 12) * TS) * 0.1
            lg.rectangle("fill", x, y, 34, 7); lg.rectangle("fill", x + 7, y - 4, 18, 5)
        end
        lg.setColor(0.36 * oscuro, 0.6 * oscuro, 0.5 * oscuro, a)
        local base = (SUP * TS - Cam.y) * 0.6 + H * 0.2
        for x = 0, W, 4 do
            local wx = x + Cam.x * 0.3
            local hy = base - 18 - sin(wx * 0.02) * 10 - sin(wx * 0.053) * 6
            lg.rectangle("fill", x, hy, 4, H)
        end
    end
end
-- (optimizado) una hoja se dibuja distinta si tiene aire al lado
local function hojaAbierta(xx, yy) local o = tile(xx, yy); return o ~= 5 and not T[o].solido end
-- arma el SpriteBatch del pedazo de mundo que se ve (con 2 cuadritos de sobra en cada lado)
function Dib.armarMundo(bx, by)
    local b = Arte.batch
    b:clear()
    local q = Arte.quads
    local t = Mapa.t
    for ty = by, by + Luz.vh + 3 do
        if ty >= 0 and ty < MH then
            local sy = (ty - by) * TS
            for tx = bx, bx + Luz.vw + 3 do
                if tx >= 0 and tx < MW then
                    local id = t[ty * MW + tx + 1]
                    local v = (tx * 7 + ty * 13) % 2
                    local sx = (tx - bx) * TS
                    if not T[id].solido then
                        if fondoMadera(tx, ty) then b:add(q[MURO_MADERA][v], sx, sy)
                        elseif ty > Mapa.sup[tx] then b:add(q[(ty > Mapa.sup[tx] + 6) and MURO_PIEDRA or MURO_TIERRA][v], sx, sy) end
                    end
                    if id == 5 then
                        local m = (hojaAbierta(tx, ty - 1) and 1 or 0) + (hojaAbierta(tx + 1, ty) and 2 or 0) + (hojaAbierta(tx, ty + 1) and 4 or 0) + (hojaAbierta(tx - 1, ty) and 8 or 0)
                        b:add(Arte.hojas[m], sx, sy)
                    elseif id ~= 0 then b:add(q[id][v], sx, sy) end
                    -- pastito que sale arriba del pasto
                    if id == 1 and ty > 0 and t[(ty - 1) * MW + tx + 1] == 0 then b:add(q[HIERBA][v], sx, sy - TS) end
                end
            end
        end
    end
    b:flush()
    Dib.mb = {x = bx, y = by, ver = Mapa.ver, t = Mapa.t}
end
function Dib.mundo()
    local cx, cy = floor(Cam.x), floor(Cam.y)
    local tx0, ty0 = floor(cx / TS), floor(cy / TS)
    local mb = Dib.mb
    -- solo se vuelve a armar si cambio un bloque o la camara se salio del pedazo armado
    if not mb or mb.ver ~= Mapa.ver or mb.t ~= Mapa.t or tx0 < mb.x or ty0 < mb.y or tx0 > mb.x + 3 or ty0 > mb.y + 3 then
        Dib.armarMundo(tx0 - 2, ty0 - 2)
        mb = Dib.mb
    end
    lg.setColor(1, 1, 1, 1)
    lg.draw(Arte.batch, mb.x * TS - cx, mb.y * TS - cy)
    -- el corazon de savia late
    local c = Mapa.corazon
    local lat = 0.5 + sin(tiempo * 3) * 0.5
    lg.setColor(0.7, 1, 0.5, 0.25 + lat * 0.25)
    lg.circle("fill", (c.x + 1) * TS - cx, (c.y + 1) * TS - cy, 14 + lat * 4)
    -- grietas del bloque que estas picando
    if S.minar then
        local m = S.minar
        local x, y = m.x * TS - cx, m.y * TS - cy
        lg.setColor(0, 0, 0, 0.6)
        local n = floor(m.p * 5)
        for i = 1, n do
            lg.rectangle("fill", x + (i * 3) % 9, y + (i * 7) % 9, 2, 1)
            lg.rectangle("fill", x + (i * 5 + 2) % 9, y + (i * 3 + 4) % 9, 1, 2)
        end
    end
    return tx0, ty0
end
-- =====================================================================
-- (ideas de Maximo, VERSION 3) LUGARES NUEVOS, JEFES, ANIMALITOS, ARMAS Y MASCOTAS
-- =====================================================================
local PIR_X, CAS_X = 180, 22   -- donde estan la piramide y el castillo de hielo
function Mapa.zona(x)
    if x < 44 then return "nieve" elseif x > 148 then return "desierto" end
    return "bosque"
end
function Mapa.enPiramide(x, y)
    local p = Mapa.pir
    return p and x >= PIR_X - 16 and x <= PIR_X + 16 and y >= p.b - 14 and y <= p.b + 13
end
function Mapa.zonas()
    local b = Mapa.sup[PIR_X] or SUP
    Mapa.pir = {b = b, x1 = PIR_X - 14, x2 = PIR_X + 14, y1 = b + 6, y2 = b + 12}
    local c = Mapa.sup[CAS_X] or SUP
    Mapa.cas = {b = c, x1 = CAS_X - 9, x2 = CAS_X + 9, y1 = c - 13, y2 = c - 1}
end
-- aplana el piso en un pedazo para construir encima
local function aplanar(x1, x2, b, id)
    for x = x1, x2 do
        local s0 = Mapa.sup[x] or b
        for y = 0, b - 1 do ponerT(x, y, 0) end
        for y = b, b + 3 do ponerT(x, y, id) end
        -- solo rellena el hoyito de la superficie (no las cuevas ni las minas de abajo)
        for y = b + 4, min(s0 + 2, b + 14) do if tile(x, y) == 0 then ponerT(x, y, 3) end end
        Mapa.sup[x] = b
    end
end
function Mapa.piramide()
    local X, b = PIR_X, Mapa.sup[PIR_X]
    aplanar(X - 18, X + 18, b, 39)
    -- la piramide de arenisca
    for k = 0, 13 do
        local y, hw = b - 1 - k, 15 - k
        for x = X - hw, X + hw do ponerT(x, y, (x == X - hw or x == X + hw) and 45 or 40) end
    end
    -- el pasillo de la entrada (por la izquierda)
    for k = 0, 2 do for x = X - (15 - k), X + 9 do ponerT(x, b - 1 - k, 46) end end
    -- el cuarto de arriba con dos cofres
    for y = b - 9, b - 6 do for x = X - 5, X + 5 do ponerT(x, y, 46) end end
    for y = b - 9, b - 1 do ponerT(X, y, 15) end
    ponerT(X - 4, b - 6, 26); ponerT(X + 4, b - 6, 26)
    ponerT(X - 2, b - 9, 16); ponerT(X + 2, b - 9, 16)
    -- la sala del GUSANO DE ARENA, abajo de la piramide
    for y = b + 5, b + 13 do for x = X - 15, X + 15 do ponerT(x, y, 45) end end
    for y = b + 6, b + 12 do for x = X - 14, X + 14 do ponerT(x, y, 46) end end
    for y = b - 3, b + 12 do ponerT(X + 8, y, 15) end
    ponerT(X - 13, b + 12, 26); ponerT(X - 11, b + 12, 26)
    for _, xx in ipairs({X - 8, X - 2, X + 4}) do ponerT(xx, b + 6, 16) end
end
function Mapa.castilloHielo()
    local X, c = CAS_X, Mapa.sup[CAS_X]
    aplanar(X - 13, X + 13, c, 37)
    for y = c - 14, c - 1 do
        for x = X - 10, X + 10 do
            ponerT(x, y, (x == X - 10 or x == X + 10 or y == c - 14) and 38 or 0)
        end
    end
    for x = X - 10, X + 10, 2 do ponerT(x, c - 15, 38) end
    for y = c - 3, c - 1 do ponerT(X + 10, y, 0) end   -- la puerta
    ponerT(X - 10, c - 8, 44); ponerT(X + 10, c - 9, 44); ponerT(X, c - 14, 44)
    for x = X - 9, X - 4 do ponerT(x, c - 7, 13) end
    for y = c - 7, c - 1 do ponerT(X - 3, y, 15) end
    ponerT(X - 8, c - 8, 26); ponerT(X - 6, c - 1, 26)
    ponerT(X - 5, c - 13, 16); ponerT(X + 5, c - 13, 16)
end
function Mapa.biomas(rng)
    local function r(a, b) return rng:random(a, b) end
    local o = rng:random() * 100
    for x = 0, MW - 1 do
        local borde = love.math.noise(x * 0.1 + o, 3) * 6
        local s = Mapa.sup[x]
        if x < 38 + borde then
            -- NIEVE: pasto y tierra de arriba se vuelven nieve, las hojas se nevan
            for y = 0, s + 3 do
                local id = tile(x, y)
                if id == 1 or id == 2 then ponerT(x, y, 37)
                elseif id == 5 then ponerT(x, y, 42)
                elseif id == 18 or id == 24 or id == 25 then ponerT(x, y, 0) end
            end
        elseif x > 145 + borde then
            -- DESIERTO: sin arboles (tampoco pedazos de arbol en la orilla); arena y abajo arenisca
            for y = 0, s - 1 do
                local id = tile(x, y)
                if id == 4 or id == 5 or id == 18 or id == 24 or id == 25 then ponerT(x, y, 0) end
            end
          if x > 150 + borde then
            local y = s
            while y < MH - 2 and (tile(x, y) == 1 or tile(x, y) == 2) do ponerT(x, y, 39); y = y + 1 end
            for k = 0, 5 do if tile(x, y + k) == 3 then ponerT(x, y + k, 40) end end
          end
        end
    end
    -- cactus
    local x = 149
    while x < MW - 4 do
        local s = Mapa.sup[x]
        if tile(x, s) == 39 and tile(x, s - 1) == 0 and abs(x - PIR_X) > 16 and x < MW - 2 then
            for k = 1, r(2, 4) do ponerT(x, s - k, 41) end
            x = x + r(3, 6)
        else x = x + 1 end
    end
    -- hielo y cristales en la nieve, oro en el desierto
    local function mancha(cx, cy, rad, id, de)
        for y = floor(cy - rad), floor(cy + rad) do for xx = floor(cx - rad), floor(cx + rad) do
            if (xx - cx) ^ 2 + (y - cy) ^ 2 <= rad * rad and de[tile(xx, y)] and y < MH - 1 then ponerT(xx, y, id) end
        end end
    end
    local PIEDRA = {[3] = true, [2] = true}
    for _ = 1, 30 do mancha(r(3, 44), SUP + r(4, 40), 1 + rng:random() * 1.5, 38, PIEDRA) end
    for _ = 1, 26 do mancha(r(3, 48), SUP + r(10, 80), 0.7 + rng:random() * 1.1, 44, PIEDRA) end
    for _ = 1, 28 do mancha(r(146, MW - 4), SUP + r(6, 70), 0.7 + rng:random() * 1.1, 43, {[3] = true, [40] = true, [2] = true}) end
    Mapa.piramide()
    Mapa.castilloHielo()
    Mapa.zonas()
    for xx = 0, MW - 1 do Mapa.calcCielo(xx) end
    Luz.sucio = true
end

-- los jefes nuevos salen cuando entras a su sala
function Ene.salas(cx, cab)
    local function sala(z, tipo, hecho, msg)
        if hecho or not z then return end
        if cx >= z.x1 and cx <= z.x2 and cab >= z.y1 - 1 and cab <= z.y2 then
            for _, e in ipairs(Ene.lista) do if e.tipo == tipo then return end end
            local tp = TIPOS[tipo]
            local bx = (cx < (z.x1 + z.x2) / 2) and (z.x2 - 6) or (z.x1 + 1)
            local b = Ene.nuevo(tipo, bx * TS, (z.y2 + 1) * TS - tp.h - 0.5)
            b.tiro = 2
            sonar("jefe"); Fx.temblor = 0.6
            Fx.avisar(msg, 3, C.rojo)
        end
    end
    sala(Mapa.pir, "gusano", S.jefe3, "EL GUSANO DE ARENA SALIO DE LA ARENA!")
    sala(Mapa.cas, "gigante", S.jefe4, "EL GIGANTE DE ESCARCHA DESPERTO!")
end
function Ene.premioJefe(e)
    local function corazon() if S.vidaMax < VIDA_MAX then S.vidaMax = S.vidaMax + 1 end; S.vida = S.vidaMax end
    if e.tipo == "gusano" then
        S.jefe3 = true; Inv.dar("escama", 6); Inv.dar("oro", 8); corazon()
        Fx.avisar("VENCISTE AL GUSANO DE ARENA! +1 CORAZON, ESCAMAS Y ORO", 4, C.verde)
    elseif e.tipo == "gigante" then
        S.jefe4 = true; Inv.dar("escarcha", 1); Inv.dar("cristal", 8); corazon()
        Fx.avisar("VENCISTE AL GIGANTE DE ESCARCHA! +1 CORAZON Y SU CORAZON DE ESCARCHA", 4, C.verde)
    else return false end
    Fx.temblor = 0.6; sonar("mision")
    return true
end
-- los animalitos: brincan por ahi y se asustan si te acercas
function Ene.animalito(e, dt, dist, lado)
    e.vy = min(e.vy + 600 * dt, 380)
    e.salta = (e.salta or rnd() * 2) - dt
    if dist < 50 then e.vx = -lado * e.tp.vel
    elseif e.salta <= 0 then
        e.salta = 1 + rnd() * 2
        e.vx = (rnd() < 0.5 and -1 or 1) * e.tp.vel * 0.6
        if e.tipo ~= "lagartija" and e.suelo then e.vy = -130 end
    elseif e.suelo and e.salta < 0.6 then e.vx = e.vx * 0.9 end
    mover(e, dt)
    if e.suelo and e.pared then e.vy = -160 end
end

-- ARCO y BUMERAN
local function haciaDonde()
    local dx, dy
    if IN.apunta then dx, dy = IN.sx, IN.sy
    else
        dx = (IN.act.der and 1 or 0) - (IN.act.izq and 1 or 0)
        dy = (IN.act.abajo and 1 or 0) - (IN.act.arriba and 1 or 0)
        if dx == 0 and dy == 0 then dx = J.dir end
    end
    local l = sqrt(dx * dx + dy * dy)
    dx, dy = dx / l, dy / l
    if dx ~= 0 then J.dir = dx > 0 and 1 or -1 end
    return dx, dy
end
function J.dispararArma(sel)
    local x, y = J.x + J.w / 2, J.y + 7
    if sel == "arco" then
        if (S.inv.flecha or 0) <= 0 then
            if (S.avisoPico or 0) <= 0 then Fx.avisar("NO TIENES FLECHAS: FABRICALAS CON X", 1.5); S.avisoPico = 1.5 end
            return
        end
        local dx, dy = haciaDonde()
        Inv.quitar("flecha", 1)
        Ene.magia[#Ene.magia + 1] = {x = x, y = y, vx = dx * 270, vy = dy * 270 - 25, t = 1.6, dano = 3, r = 2, nv = 4, grav = 260, flecha = true}
        J.magT = 0.42; sonar("pone")
    else
        if J.bumOut then return end
        local dx, dy = haciaDonde()
        Ene.magia[#Ene.magia + 1] = {x = x, y = y, vx = dx * 210, vy = dy * 210, t = 2.5, dano = 3, r = 4, nv = 5, bum = true, ida = 0.42}
        J.bumOut = true; J.magT = 0.3; sonar("salto")
    end
end
function J.bumVuelo(m, dt)
    m.ida = m.ida - dt
    if m.ida <= 0 or (not m.vuelta and solido(floor(m.x / TS), floor(m.y / TS))) then m.vuelta = true end
    if m.vuelta then
        local dx, dy = J.x + J.w / 2 - m.x, J.y + 8 - m.y
        local d = sqrt(dx * dx + dy * dy)
        if d < 12 then m.t = 0 else m.vx, m.vy = dx / d * 230, dy / d * 230 end
    end
end

-- MASCOTAS
function Mas.tiene(id) return (S.mascotas or ""):find(id .. ",", 1, true) ~= nil end
function Mas.elegir(id)
    if not Mas.tiene(id) then S.mascotas = (S.mascotas or "") .. id .. "," end
    S.mascota = id
    Mas.x, Mas.y, Mas.vx, Mas.vy = J.x - J.dir * 12, J.y + J.h - Mas.h, 0, 0
    Fx.avisar(MASCOTAS[id].n .. " ES TU AMIGO!", 2.5, C.verde)
end
function Mas.update(dt)
    local id = S.mascota
    if not id or not MASCOTAS[id] then return end
    Mas.t = Mas.t + dt
    Mas.cd = max(0, Mas.cd - dt)
    if Mas.x == 0 or abs(J.x - Mas.x) + abs(J.y - Mas.y) > 220 then
        Mas.x, Mas.y, Mas.vx, Mas.vy = J.x - J.dir * 10, J.y + J.h - Mas.h - 0.5, 0, 0
    end
    -- el bicho mas cercano
    local obj, od = nil, 1e9
    for _, e in ipairs(Ene.lista) do
        if not e.tp.amigo and e.vida > 0 then
            local d = abs(e.x + e.w / 2 - Mas.x) + abs(e.y + e.h / 2 - Mas.y)
            if d < od then obj, od = e, d end
        end
    end
    local function tirar(nv, vel, dano, grav)
        local dx, dy = obj.x + obj.w / 2 - (Mas.x + 3), obj.y + obj.h / 2 - (Mas.y + 3)
        local d = max(1, sqrt(dx * dx + dy * dy))
        Ene.magia[#Ene.magia + 1] = {x = Mas.x + 3, y = Mas.y + 3, vx = dx / d * vel, vy = dy / d * vel - (grav and 40 or 0), t = 1.2, dano = dano, r = 2, nv = nv, grav = grav}
    end
    if id == "buho" then
        local hx, hy = J.x + J.w / 2 - J.dir * 10 - 3, J.y - 9 + sin(Mas.t * 3) * 2
        Mas.x = Mas.x + (hx - Mas.x) * min(1, dt * 5)
        Mas.y = Mas.y + (hy - Mas.y) * min(1, dt * 5)
        Mas.dir = J.dir
        if obj and od < 130 and Mas.cd <= 0 then tirar(6, 210, 2); Mas.cd = 1.1; sonar("toma") end
        return
    end
    local meta = J.x + J.w / 2 - J.dir * 12
    if id == "perrito" and obj and od < 80 then meta = obj.x + obj.w / 2 end
    local dx = meta - (Mas.x + Mas.w / 2)
    Mas.vx = abs(dx) > 4 and (dx > 0 and 1 or -1) * min(100, abs(dx) * 3) or 0
    Mas.vy = min(Mas.vy + 640 * dt, 380)
    if Mas.suelo and (Mas.pared or J.y + J.h < Mas.y + Mas.h - 14) then Mas.vy = -235 end
    mover(Mas, dt, true)
    if Mas.vx ~= 0 then Mas.dir = Mas.vx > 0 and 1 or -1 end
    if id == "perrito" then
        if obj and Mas.cd <= 0 and tocan({x = Mas.x - 3, y = Mas.y - 4, w = Mas.w + 6, h = Mas.h + 8}, obj) then
            obj.vida = obj.vida - 2; obj.flash = 0.15
            Fx.texto("-2", obj.x, obj.y - 6, C.amarillo); sonar("golpe")
            Mas.cd = 0.7
        end
    elseif id == "pinguino" then
        if obj and od < 110 and Mas.cd <= 0 then tirar(7, 170, 2, 200); Mas.cd = 1.3; sonar("toma") end
    elseif id == "slime" then
        Mas.cura = (Mas.cura or 20) - dt
        if Mas.cura <= 0 then
            Mas.cura = 20
            if S.vida < S.vidaMax then
                S.vida = S.vida + 1
                Fx.texto("+1 VIDA", J.x - 6, J.y - 6, C.verde); sonar("toma")
            end
        end
    end
end
function Mas.dibujarTipo(id, x, y, s, d)
    local function R(rx, ry, w, h)
        local xx = (d > 0) and rx or (7 - rx - w)
        lg.rectangle("fill", x + xx * s, y + ry * s, w * s, h * s)
    end
    if id == "perrito" then
        lg.setColor(0.65, 0.42, 0.22); R(0, 2, 6, 3); R(4, 0, 3, 3); R(-1, 1, 1, 2)
        lg.setColor(0.45, 0.28, 0.14); R(4, -1, 1, 2); R(0, 5, 1, 1); R(4, 5, 1, 1)
        lg.setColor(0.1, 0.08, 0.08); R(6, 1, 1, 1); R(5, 0, 1, 1)
        lg.setColor(1, 0.4, 0.45); R(5, 3, 1, 1)
    elseif id == "buho" then
        lg.setColor(0.55, 0.42, 0.3); R(1, 0, 5, 6); R(1, -1, 1, 1); R(5, -1, 1, 1)
        lg.setColor(0.45, 0.34, 0.24); R(0, 2 + floor(sin(tiempo * 14) * 1), 1, 3); R(6, 2 + floor(sin(tiempo * 14) * 1), 1, 3)
        lg.setColor(0.88, 0.78, 0.6); R(2, 3, 3, 3)
        lg.setColor(1, 0.9, 0.3); R(1, 1, 2, 2); R(4, 1, 2, 2)
        lg.setColor(0.1, 0.1, 0.1); R(2, 2, 1, 1); R(4, 2, 1, 1)
        lg.setColor(1, 0.6, 0.2); R(3, 3, 1, 1)
    elseif id == "slime" then
        lg.setColor(0.4, 0.9, 0.5, 0.85); R(0, 2, 7, 4); R(1, 1, 5, 1)
        lg.setColor(1, 1, 1, 0.9); R(1, 2, 1, 1)
        lg.setColor(0.1, 0.25, 0.1); R(3, 3, 1, 1); R(5, 3, 1, 1)
    elseif id == "pinguino" then
        lg.setColor(0.13, 0.13, 0.18); R(1, -2, 5, 8)
        lg.setColor(0.95, 0.95, 1); R(2, 0, 3, 5); R(4, -1, 1, 1)
        lg.setColor(1, 0.6, 0.15); R(6, 0, 1, 1); R(1, 6, 2, 1); R(4, 6, 2, 1)
    end
end
function Mas.dibujar()
    if not S.mascota or not MASCOTAS[S.mascota] then return end
    Mas.dibujarTipo(S.mascota, floor(Mas.x - Cam.x), floor(Mas.y - Cam.y), 1, Mas.dir or 1)
end

-- los dibujos de los bichos nuevos
function Dib.bichoNuevo(e, x, y, col)
    local d = (e.vx >= 0) and 1 or -1
    local t = e.tipo
    if t == "murcielago" then
        local ala = floor(sin(e.t * 20) * 2)
        col(0.3, 0.22, 0.35); lg.rectangle("fill", x - 3, y + 1 - ala, 4, 3); lg.rectangle("fill", x + e.w - 1, y + 1 - ala, 4, 3)
        col(0.4, 0.3, 0.45); lg.rectangle("fill", x + 1, y, 6, 5); lg.rectangle("fill", x + 1, y - 1, 1, 1); lg.rectangle("fill", x + 6, y - 1, 1, 1)
        lg.setColor(1, 0.25, 0.25); lg.rectangle("fill", x + 2, y + 1, 1, 1); lg.rectangle("fill", x + 5, y + 1, 1, 1)
    elseif t == "escorpion" then
        col(0.7, 0.45, 0.18); lg.rectangle("fill", x, y + 3, e.w, 3)
        local bx = d > 0 and x or (x + e.w - 2)
        col(0.6, 0.38, 0.15); lg.rectangle("fill", bx, y, 2, 4); lg.rectangle("fill", bx + d * 2, y - 2, 2, 2)
        lg.setColor(0.9, 0.2, 0.2); lg.rectangle("fill", bx + d * 3, y - 1, 1, 2)
        local fx = d > 0 and (x + e.w - 1) or (x - 2)
        col(0.8, 0.5, 0.2); lg.rectangle("fill", fx, y + 2, 3, 2)
        lg.setColor(0.35, 0.2, 0.08)
        local p = floor(e.t * 10) % 2
        for i = 0, 2 do lg.rectangle("fill", x + 2 + i * 3 + p, y + 6, 1, 1) end
        lg.setColor(0.1, 0.1, 0.1); lg.rectangle("fill", fx + (d > 0 and 0 or 2), y + 3, 1, 1)
    elseif t == "muneco" then
        col(0.95, 0.97, 1); lg.circle("fill", x + 4.5, y + 9, 4); lg.circle("fill", x + 4.5, y + 4.5, 3); lg.circle("fill", x + 4.5, y + 1, 2.5)
        lg.setColor(0.1, 0.1, 0.12); lg.rectangle("fill", x + 3, y, 1, 1); lg.rectangle("fill", x + 5, y, 1, 1)
        lg.rectangle("fill", x + 4, y + 4, 1, 1); lg.rectangle("fill", x + 4, y + 6, 1, 1)
        lg.setColor(1, 0.5, 0.1); lg.rectangle("fill", x + (d > 0 and 5 or 2), y + 1, 2, 1)
        lg.setColor(0.45, 0.3, 0.15); lg.rectangle("fill", x - 2, y + 4, 3, 1); lg.rectangle("fill", x + 8, y + 3, 3, 1)
    elseif t == "momia" then
        col(0.85, 0.8, 0.65); lg.rectangle("fill", x, y, e.w, e.h)
        lg.setColor(0.65, 0.6, 0.48)
        for yy = 2, e.h - 1, 3 do lg.rectangle("fill", x, y + yy, e.w, 1) end
        lg.setColor(0.3, 1, 0.4); lg.rectangle("fill", x + (d > 0 and 4 or 1), y + 2, 2, 1)
        col(0.85, 0.8, 0.65); lg.rectangle("fill", x + (d > 0 and e.w or -4), y + 6, 4, 2)
    elseif t == "conejo" then
        col(0.92, 0.88, 0.82); lg.rectangle("fill", x, y + 2, 6, 4); lg.rectangle("fill", x + (d > 0 and 4 or -1), y + 1, 3, 3)
        lg.rectangle("fill", x + (d > 0 and 4 or 1), y - 2, 1, 3); lg.rectangle("fill", x + (d > 0 and 5 or 0), y - 2, 1, 3)
        lg.setColor(1, 1, 1); lg.rectangle("fill", x + (d > 0 and -1 or 6), y + 2, 1, 2)
        lg.setColor(0.1, 0.1, 0.1); lg.rectangle("fill", x + (d > 0 and 5 or 0), y + 2, 1, 1)
    elseif t == "pinguino" then
        Mas.dibujarTipo("pinguino", x, y + 2, 1, d)
    elseif t == "lagartija" then
        col(0.4, 0.7, 0.3); lg.rectangle("fill", x + 1, y + 1, 6, 2)
        lg.rectangle("fill", x + (d > 0 and 7 or -1), y, 3, 3)
        lg.rectangle("fill", x + (d > 0 and -2 or 7), y + 2, 4, 1)
        local p = floor(e.t * 12) % 2
        lg.setColor(0.3, 0.55, 0.2); lg.rectangle("fill", x + 2 + p, y + 3, 1, 1); lg.rectangle("fill", x + 5 - p, y + 3, 1, 1)
        lg.setColor(0.1, 0.1, 0.1); lg.rectangle("fill", x + (d > 0 and 8 or 0), y, 1, 1)
    elseif t == "gusano" then
        for i = 0, 5 do
            local ox = x + i * 7
            local oy = y + floor(sin(e.t * 6 + i) * 2)
            col(0.85 - i * 0.03, 0.65 - i * 0.02, 0.35); lg.rectangle("fill", ox, oy + 2, 9, e.h - 3)
            col(0.7, 0.5, 0.25); lg.rectangle("fill", ox, oy + e.h - 4, 9, 2)
        end
        local hx = d > 0 and (x + e.w - 8) or x
        col(0.75, 0.55, 0.3); lg.rectangle("fill", hx, y, 9, e.h)
        lg.setColor(0.95, 0.9, 0.75); lg.rectangle("fill", hx + (d > 0 and 8 or -3), y + 2, 4, 2); lg.rectangle("fill", hx + (d > 0 and 8 or -3), y + e.h - 4, 4, 2)
        lg.setColor(1, 0.3, 0.2); lg.rectangle("fill", hx + 2, y + 3, 2, 2); lg.rectangle("fill", hx + 5, y + 3, 2, 2)
    elseif t == "gigante" then
        col(0.7, 0.88, 1); lg.rectangle("fill", x + 3, y + 8, e.w - 6, e.h - 14)
        col(0.8, 0.94, 1); lg.rectangle("fill", x + 5, y, e.w - 10, 9)
        col(0.6, 0.8, 0.95); lg.rectangle("fill", x, y + 10, 4, 12); lg.rectangle("fill", x + e.w - 4, y + 10, 4, 12)
        lg.rectangle("fill", x + 5, y + e.h - 6, 5, 6); lg.rectangle("fill", x + e.w - 10, y + e.h - 6, 5, 6)
        lg.setColor(1, 1, 1); lg.rectangle("fill", x + 7, y + 6, e.w - 14, 4)
        for i = 0, 3 do lg.rectangle("fill", x + 5 + i * 4, y - 3 + (i % 2), 2, 3) end
        lg.setColor(0.15, 0.3, 0.7); lg.rectangle("fill", x + 8, y + 3, 2, 2); lg.rectangle("fill", x + e.w - 10, y + 3, 2, 2)
    else
        return false
    end
    return true
end

function Dib.jugador()
    Aldea.dibujar()
    Obra.dibujar()
    Mas.dibujar()
    local x, y = floor(J.x - Cam.x), floor(J.y - Cam.y)
    if J.inv > 0 and floor(J.inv * 12) % 2 == 0 then return end
    local d = J.dir
    -- piernas
    local paso = J.suelo and (floor(J.anim) % 2) or 0
    lg.setColor(0.25, 0.22, 0.2)
    lg.rectangle("fill", x + 1, y + 13 + (paso == 1 and -1 or 0), 2, 4 - (paso == 1 and -1 or 0))
    lg.rectangle("fill", x + 4, y + 13 + (paso == 0 and -1 or 0), 2, 4 - (paso == 0 and -1 or 0))
    -- (idea de Maximo) eres humano: playera verde, pantalon azul, pelo cafe y linterna
    lg.setColor(0.25, 0.4, 0.75); lg.rectangle("fill", x, y + 11, 7, 3)
    lg.setColor(0.3, 0.7, 0.35); lg.rectangle("fill", x, y + 6, 7, 6)
    lg.setColor(0.2, 0.5, 0.25); lg.rectangle("fill", x, y + 10, 7, 1)
    -- (version 2) la armadura
    local arm = S.armadura or 0
    local cArm = arm > 0 and COL_ARM[arm]
    -- brazo
    lg.setColor(0.95, 0.75, 0.6); lg.rectangle("fill", x + (d > 0 and 5 or 1), y + 8, 1, 3)
    -- cabeza
    lg.setColor(0.95, 0.75, 0.6); lg.rectangle("fill", x, y + 1, 7, 5)
    lg.setColor(0.35, 0.2, 0.1); lg.rectangle("fill", x - 1, y, 8, 2); lg.rectangle("fill", x + (d > 0 and -1 or 6), y + 1, 2, 3)
    lg.setColor(0.1, 0.1, 0.15); lg.rectangle("fill", x + (d > 0 and 4 or 2), y + 3, 1, 1)
    -- la linterna en la frente
    lg.setColor(0.3, 0.3, 0.35); lg.rectangle("fill", x, y + 1, 7, 1)
    lg.setColor(1, 0.95, 0.5); lg.rectangle("fill", x + (d > 0 and 5 or 1), y, 2, 2)
    if cArm then
        color(cArm); lg.rectangle("fill", x, y + 6, 7, 4); lg.rectangle("fill", x - 1, y - 1, 8, 2); lg.rectangle("fill", x + (d > 0 and -1 or 6), y + 1, 2, 2)
        lg.setColor(1, 1, 1, 0.5); lg.rectangle("fill", x + 1, y + 7, 1, 2); lg.rectangle("fill", x, y - 1, 2, 1)
        lg.setColor(1, 0.95, 0.5); lg.rectangle("fill", x + (d > 0 and 5 or 1), y, 2, 2)
    end
    if S.sel == "baston" and (S.baston or 0) > 0 then
        lg.setColor(0.55, 0.36, 0.2); lg.rectangle("fill", x + 3 + d * 4, y + 3, 1, 10)
        color(COL_MAGIA[S.baston]); lg.rectangle("fill", x + 2 + d * 4, y + 1, 3, 3)
    end
    if S.sel == "arco" and S.arco then
        lg.setColor(0.6, 0.4, 0.2)
        for i = 0, 8 do lg.rectangle("fill", x + 3 + d * (4 + floor(sin(i / 8 * math.pi) * 3)), y + 4 + i, 1, 1) end
        lg.setColor(0.95, 0.95, 0.85); lg.rectangle("fill", x + 3 + d * 4, y + 4, 1, 9)
    elseif S.sel == "bumeran" and S.bumeran and not J.bumOut then
        lg.setColor(1, 0.8, 0.25); lg.rectangle("fill", x + 3 + d * 4, y + 6, 4 * d, 2); lg.rectangle("fill", x + 3 + d * 4, y + 6, 2, 4)
    end
    -- la herramienta
    if IN.act.b and S.estado == "juego" and not ARMAS[S.sel] then
        local ang = -1.2 + sin(J.swing * math.pi * 2) * 1.1
        local hx, hy = x + 3.5 + d * 3, y + 9
        local ex, ey = hx + d * cos(ang) * 8, hy + sin(ang) * 8
        lg.setColor(0.55, 0.36, 0.2); lg.setLineWidth(1); lg.line(hx, hy, ex, ey)
        color(COL_HERR[S.pico]); lg.rectangle("fill", ex - 2, ey - 2, 4, 3)
    end
end
function Dib.enemigos()
    local cx, cy = Cam.x, Cam.y
    for _, e in ipairs(Ene.lista) do
        local x, y = floor(e.x - cx), floor(e.y - cy)
        if x > -60 and x < W + 60 and y > -40 and y < H + 40 then
            local blanco = e.flash > 0
            local function col(r, g, b) if blanco then lg.setColor(1, 1, 1) else lg.setColor(r, g, b) end end
            if e.tipo == "babosa" then
                local estira = floor(sin(e.t * 6) * 1.5)
                col(0.55, 0.35, 0.8); lg.rectangle("fill", x - estira, y + 2, e.w + estira * 2, e.h - 2)
                col(0.7, 0.5, 0.95); lg.rectangle("fill", x + 2, y, e.w - 4, 3)
                lg.setColor(1, 1, 1); lg.rectangle("fill", x + 2, y + 2, 2, 2); lg.rectangle("fill", x + 6, y + 2, 2, 2)
                lg.setColor(0, 0, 0); lg.rectangle("fill", x + 3, y + 3, 1, 1); lg.rectangle("fill", x + 7, y + 3, 1, 1)
            elseif e.tipo == "polilla" then
                local ala = floor(sin(e.t * 18) * 2)
                col(0.3, 0.26, 0.4)
                lg.rectangle("fill", x - 2, y + 1 - ala, 5, 4); lg.rectangle("fill", x + e.w - 3, y + 1 - ala, 5, 4)
                col(0.45, 0.38, 0.55); lg.rectangle("fill", x + 3, y + 1, 3, 6)
                lg.setColor(1, 0.9, 0.3); lg.rectangle("fill", x + 3, y + 2, 1, 1); lg.rectangle("fill", x + 5, y + 2, 1, 1)
            elseif e.tipo == "escarabajo" then
                col(0.6, 0.15, 0.15); lg.rectangle("fill", x, y + 1, e.w, e.h - 3)
                col(0.85, 0.3, 0.25); lg.rectangle("fill", x + 1, y + 1, e.w - 2, 2)
                lg.setColor(0.15, 0.1, 0.1); lg.rectangle("fill", x + floor(e.w / 2), y + 1, 1, e.h - 3)
                local p = floor(e.t * 10) % 2
                lg.rectangle("fill", x + 1 + p, y + e.h - 2, 1, 2); lg.rectangle("fill", x + 5 - p, y + e.h - 2, 1, 2); lg.rectangle("fill", x + 9 + p, y + e.h - 2, 1, 2)
                lg.setColor(1, 0.8, 0.4); lg.rectangle("fill", (e.vx >= 0) and (x + e.w - 2) or (x + 1), y + 3, 1, 1)
            elseif e.tipo == "luciernaga" then
                local ala = floor(sin(e.t * 20) * 2)
                lg.setColor(0.85, 0.9, 1, 0.7); lg.rectangle("fill", x - 1, y - ala, 3, 2); lg.rectangle("fill", x + 5, y - ala, 3, 2)
                col(0.25, 0.2, 0.15); lg.rectangle("fill", x + 1, y + 1, 5, 3)
                local br = 0.6 + 0.4 * sin(e.t * 6)
                lg.setColor(1, 0.95, 0.4, 0.35 * br); lg.circle("fill", x + 3, y + 5, 5)
                col(1, 0.95 * br + 0.05, 0.4); lg.rectangle("fill", x + 1, y + 4, 5, 2)
                lg.setColor(1, 0.3, 0.2); lg.rectangle("fill", (e.vx >= 0) and (x + 5) or (x + 1), y + 1, 1, 1)
            elseif e.tipo == "topo" then
                col(0.45, 0.36, 0.5); lg.rectangle("fill", x, y + 2, e.w, e.h - 3)
                col(0.6, 0.5, 0.65); lg.rectangle("fill", x + 1, y + 2, e.w - 2, 2)
                -- cristales rosas en la espalda
                lg.setColor(1, 0.55, 0.8)
                lg.rectangle("fill", x + 2, y, 2, 3); lg.rectangle("fill", x + 5, y - 1, 2, 4); lg.rectangle("fill", x + 8, y, 2, 3)
                local nar = (e.vx >= 0) and (x + e.w - 1) or (x - 1)
                lg.setColor(1, 0.6, 0.65); lg.rectangle("fill", nar, y + 4, 2, 2)
                local p = floor(e.t * 10) % 2
                lg.setColor(0.25, 0.2, 0.25); lg.rectangle("fill", x + 1 + p, y + e.h - 1, 3, 1); lg.rectangle("fill", x + 7 - p, y + e.h - 1, 3, 1)
            elseif e.tipo == "corteza" then
                local d = (e.vx >= 0) and 1 or -1
                col(0.42, 0.27, 0.14); lg.rectangle("fill", x + 2, y + 4, e.w - 4, e.h - 7)
                col(0.55, 0.36, 0.2); lg.rectangle("fill", x + 4, y + 2, e.w - 8, 4)
                lg.setColor(0.3, 0.18, 0.09)
                for i = 0, 3 do lg.rectangle("fill", x + 6 + i * 6, y + 3, 1, e.h - 7) end
                lg.rectangle("fill", x + floor(e.w / 2), y + 2, 1, e.h - 6)
                -- musgo en la espalda
                lg.setColor(0.35, 0.7, 0.3); lg.rectangle("fill", x + 8, y + 1, 6, 2); lg.rectangle("fill", x + 20, y + 2, 5, 2)
                -- cabeza y cuerno
                local hx = d > 0 and (x + e.w - 4) or (x - 4)
                col(0.35, 0.22, 0.12); lg.rectangle("fill", hx, y + 6, 8, 8)
                lg.setColor(0.85, 0.8, 0.6); lg.rectangle("fill", hx + (d > 0 and 6 or -3), y + 3, 5, 2); lg.rectangle("fill", hx + (d > 0 and 9 or -4), y + 1, 2, 3)
                lg.setColor(1, 0.4, 0.2); lg.rectangle("fill", hx + (d > 0 and 5 or 1), y + 8, 2, 2)
                local p = floor(e.t * 8) % 2
                lg.setColor(0.25, 0.15, 0.08)
                for i = 0, 3 do lg.rectangle("fill", x + 4 + i * 8 + ((i + p) % 2), y + e.h - 3, 2, 3) end
            elseif Dib.bichoNuevo(e, x, y, col) then
            elseif e.tipo == "larva" then
                for i = 0, 4 do
                    local ox = x + i * 8
                    local oy = y + 4 + floor(sin(e.t * 5 + i) * 2)
                    col(0.95 - i * 0.04, 0.85 - i * 0.04, 0.55)
                    lg.rectangle("fill", ox, oy, 9, e.h - 4)
                    col(0.8, 0.68, 0.4); lg.rectangle("fill", ox, oy + e.h - 8, 9, 2)
                end
                local cabeza = (e.vx >= 0) and (x + e.w - 9) or x
                lg.setColor(0.2, 0.08, 0.1); lg.rectangle("fill", cabeza + 2, y + 9, 2, 3); lg.rectangle("fill", cabeza + 6, y + 9, 2, 3)
                -- su corona de hojas
                lg.setColor(0.35, 0.85, 0.3)
                for i = 0, 2 do lg.rectangle("fill", cabeza + 1 + i * 3, y + 1 - (i % 2) * 2, 2, 4) end
            end
        end
    end
    for _, b in ipairs(Ene.balas) do
        if b.col then lg.setColor(b.col) else lg.setColor(0.7, 0.45, 0.9) end
        lg.circle("fill", b.x - cx, b.y - cy, 3)
    end
    for _, m in ipairs(Ene.magia) do
      if m.flecha then
        local l = sqrt(m.vx * m.vx + m.vy * m.vy)
        local ux, uy = m.vx / l, m.vy / l
        lg.setColor(0.6, 0.4, 0.2); lg.setLineWidth(1); lg.line(m.x - cx - ux * 7, m.y - cy - uy * 7, m.x - cx, m.y - cy)
        lg.setColor(0.8, 0.8, 0.85); lg.rectangle("fill", m.x - cx - 1, m.y - cy - 1, 2, 2)
        lg.setColor(1, 1, 1); lg.rectangle("fill", m.x - cx - ux * 7 - 1, m.y - cy - uy * 7 - 1, 2, 2)
      elseif m.bum then
        lg.push(); lg.translate(m.x - cx, m.y - cy); lg.rotate(tiempo * 18)
        lg.setColor(1, 0.8, 0.25); lg.rectangle("fill", -5, -1.5, 10, 3); lg.rectangle("fill", -1.5, -5, 3, 10)
        lg.pop()
      else
        local c = COL_MAGIA[m.nv]
        lg.setColor(c[1], c[2], c[3], 0.35); lg.circle("fill", m.x - cx, m.y - cy, m.r + 3)
        lg.setColor(c); lg.circle("fill", m.x - cx, m.y - cy, m.r)
        lg.setColor(1, 1, 1); lg.rectangle("fill", m.x - cx - 0.5, m.y - cy - 0.5, 1, 1)
      end
    end
end
function Dib.efectos()
    for _, p in ipairs(Fx.parts) do
        color(p.c, min(1, p.t * 3))
        lg.rectangle("fill", floor(p.x - Cam.x), floor(p.y - Cam.y), 2, 2)
    end
end
function Dib.panel(x, y, w, h, borde)
    lg.setColor(0.07, 0.05, 0.03, 0.98); lg.rectangle("fill", x, y, w, h)
    color(borde or {0.55, 0.36, 0.2}); lg.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1)
end
local CORAZON = {".##...##.", "#rr#.#rr#", "#rwrrrrr#", "#rrrrrrr#", ".#rrrrr#.", "..#rrr#..", "...#r#...", "....#...."}
function Dib.corazon(x, y, lleno)
    for f, fila in ipairs(CORAZON) do
        for c = 1, 9 do
            local ch = fila:sub(c, c)
            if ch ~= "." then
                if ch == "#" then lg.setColor(0.25, 0.05, 0.08)
                elseif ch == "w" then if lleno then lg.setColor(1, 0.85, 0.85) else lg.setColor(0.35, 0.3, 0.32) end
                elseif lleno then lg.setColor(0.92 - f * 0.04, 0.15, 0.2)
                else lg.setColor(0.3, 0.25, 0.27) end
                lg.rectangle("fill", x + c - 1, y + f - 1, 1, 1)
            end
        end
    end
end
function Dib.hud()
    -- vida (corazones de hoja)
    for i = 1, S.vidaMax do Dib.corazon(4 + ((i - 1) % 10) * 10, 4 + floor((i - 1) / 10) * 9, i <= S.vida) end
    local yb = S.vidaMax > 10 and 23 or 14
    -- (version 2) la barra de magia
    if (S.baston or 0) > 0 then
        lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", 4, yb, 52, 5)
        lg.setColor(0.4, 0.6, 1); lg.rectangle("fill", 5, yb + 1, 50 * S.magia / 10, 3)
        lg.setColor(0.8, 0.9, 1); lg.rectangle("fill", 5, yb + 1, 50 * S.magia / 10, 1)
        yb = yb + 7
    end
    Dib.yJugo = yb
    -- profundidad
    local p = J.prof()
    local s = p > 0 and ("PROFUNDIDAD " .. p .. "M") or "SUPERFICIE"
    texto(s, W - textoAncho(s) - 4, 4, 1, C.negro, 0.6)
    texto(s, W - textoAncho(s) - 5, 3, 1, C.crema)
    local dn = S.noche and "NOCHE" or "DIA"
    texto(dn, W - textoAncho(dn) - 5, 11, 1, S.noche and {0.7, 0.75, 1} or C.amarillo)
    -- mision
    local m = MISIONES[S.mision]
    if m then
        local txt = (S.mision < #MISIONES and ("MISION " .. S.mision .. ": ") or "") .. m.t
        local w = textoAncho(txt) + 8
        lg.setColor(0, 0, 0, 0.5); lg.rectangle("fill", (W - w) / 2, 13, w, 9)
        textoCentro(txt, 15, 1, C.amarillo)
    end
    -- barra de bloques
    local b = Inv.barra()
    local sel = Inv.actual()
    local n = min(#b, 12)
    local k0 = 1
    for i, id in ipairs(b) do if id == sel and i > 12 then k0 = i - 11 end end
    local ancho = n * 16
    local x0 = floor((W - ancho) / 2)
    local y0 = H - 18
    for i = 0, n - 1 do
        local id = b[k0 + i]
        local x = x0 + i * 16
        lg.setColor(0, 0, 0, 0.55); lg.rectangle("fill", x, y0, 15, 15)
        if id == sel then lg.setColor(1, 0.85, 0.3); lg.rectangle("line", x + 0.5, y0 + 0.5, 14, 14) end
        if id == "mano" then
            color(COL_HERR[S.pico]); lg.rectangle("fill", x + 3, y0 + 3, 9, 3)
            lg.setColor(0.55, 0.36, 0.2); lg.rectangle("fill", x + 7, y0 + 5, 2, 8)
        elseif ARMAS[id] then
            icono(id, x + 2, y0 + 2)
            if id == "arco" then local c = tostring(S.inv.flecha or 0); texto(c, x + 15 - textoAncho(c), y0 + 10, 1, C.blanco) end
        else
            icono(id, x + 2, y0 + 2)
            local c = tostring(S.inv[id] or 0)
            texto(c, x + 15 - textoAncho(c), y0 + 10, 1, C.blanco)
        end
    end
    local nombre = sel == "mano" and (PICOS[S.pico] .. " + " .. ESPADAS[S.espada])
        or (sel == "baston" and (BASTONES[S.baston] .. " (B: MAGIA)"))
        or (sel == "arco" and ("ARCO (B: DISPARAR)  FLECHAS: " .. (S.inv.flecha or 0)))
        or (sel == "bumeran" and "BUMERAN (B: LANZAR)") or ITEM[sel].n
    texto(nombre, x0, y0 - 8, 1, C.negro, 0.6)
    texto(nombre, x0 - 1, y0 - 9, 1, C.crema)
    texto("L1/R1", x0 + ancho + 3, y0 + 5, 1, C.gris)
    -- jugo
    if Inv.hay("jugo") > 0 then
        icono("jugo", 4, Dib.yJugo)
        texto("X" .. Inv.hay("jugo") .. " (Y)", 15, Dib.yJugo + 3, 1, C.crema)
    end
    -- ayuda al principio
    if S.jugado < 40 then
        textoCentro("R2: ROMPER   L2: PONER   JOYSTICK DERECHO: APUNTAR   A: SALTAR   X: FABRICAR", H - 34, 1, C.blanco, 0.75)
    end
    -- aviso
    if Fx.aviso then
        local a = Fx.aviso
        local w = textoAncho(a.s, 1) + 12
        lg.setColor(0, 0, 0, 0.7); lg.rectangle("fill", (W - w) / 2, 52, w, 13)
        textoCentro(a.s, 56, 1, a.c)
    end
end
function Dib.flotantes()
    for _, f in ipairs(Fx.textos) do
        texto(f.s, floor(f.x - Cam.x) + 1, floor(f.y - Cam.y) + 1, 1, C.negro, min(1, f.t))
        texto(f.s, floor(f.x - Cam.x), floor(f.y - Cam.y), 1, f.c, min(1, f.t))
    end
end
function Dib.fabricar() lg.setColor(0, 0, 0, 0.5); lg.rectangle("fill", 0, 0, W, H); caja(Dib.fabricarCaja) end
function Dib.fabricarCaja()
    Dib.panel(8, 8, W - 16, H - 16)
    textoArcoiris("FABRICAR", 13, 2)
    -- recetas
    for i = 1, 10 do
        local k = Fab.scroll + i
        local r = RECETAS[k]
        if not r then break end
        local y = 30 + (i - 1) * 17
        local ok = Fab.puede(r)
        if k == Fab.sel then lg.setColor(0.55, 0.36, 0.2, 0.6); lg.rectangle("fill", 13, y - 2, 192, 16) end
        texto(r.n, 16, y, 1, ok and C.verde or C.gris)
        if r.en then
            local s = (r.en == "horno") and "HORNO" or "MESA"
            texto(s, 202 - textoAncho(s), y, 1, Fab.cerca(r.en) and C.amarillo or C.rojo)
        end
        local x = 16
        for _, p in ipairs(r.pide) do
            local tengo = Inv.hay(p[1])
            icono(p[1], x, y + 5)
            local s = tengo .. "/" .. p[2]
            texto(s, x + 11, y + 7, 1, tengo >= p[2] and C.crema or C.rojo)
            x = x + 14 + textoAncho(s) + 6
        end
    end
    if Fab.scroll > 0 then textoCentroEn("^", 108, 24, 1, C.amarillo) end
    if Fab.scroll + 10 < #RECETAS then textoCentroEn("MAS ABAJO", 108, 201, 1, C.amarillo) end
    lg.setColor(1, 1, 1, 0.15); lg.rectangle("fill", 210, 28, 1, 180)
    -- (idea de Maximo) vista previa de lo que vas a fabricar
    local r = RECETAS[Fab.sel]
    lg.setColor(0, 0, 0, 0.35); lg.rectangle("fill", 214, 27, 92, 76)
    local brillo = 0.5 + 0.5 * sin(tiempo * 3)
    lg.setColor(1, 0.85, 0.4, 0.08 + 0.08 * brillo); lg.circle("fill", 260, 50, 19)
    Dib.vista(r, 260, 50 + floor(sin(tiempo * 2) * 1.5), 3)
    for i, l in ipairs(envolver(r.d or "", 86)) do
        if i > 3 then break end
        textoCentroEn(l, 260, 75 + (i - 1) * 8, 1, C.crema)
    end
    -- mochila
    texto("MOCHILA", 218, 107, 1, C.amarillo)
    local y = 117
    local cuantos = 0
    for _, id in ipairs(ORDEN) do
        if (S.inv[id] or 0) > 0 then
            icono(id, 216 + (cuantos % 2) * 45, y)
            local s = tostring(S.inv[id])
            texto(s, 228 + (cuantos % 2) * 45, y + 3, 1, C.crema)
            cuantos = cuantos + 1
            if cuantos % 2 == 0 then y = y + 12 end
            if y > 186 then break end
        end
    end
    texto(PICOS[S.pico], 218, 200, 1, COL_HERR[S.pico])
    texto(ESPADAS[S.espada] .. (S.botas and " + BOTAS" or ""), 218, 207, 1, COL_HERR[S.espada])
    textoCentro("A: FABRICAR     X: CERRAR", H - 17, 1, C.blanco)
end
-- (idea de Maximo) VISTA PREVIA: el dibujo en grande de lo que vas a fabricar
local VISTA_PICO = {"..HHHHHH..", ".HHHHHHHH.", "HHH.mm.HHH", "HH..mm..HH", "H...mm...H", "....mm....", "....mm....", "....mm....", "....mm....", "....mm...."}
local VISTA_ESPADA = {"........hH", ".......hHh", "......hHh.", ".....hHh..", "....hHh...", "g..hHh....", ".ghHh.....", "..mg......", ".m..g.....", "m........."}
local VISTA_BOTAS = {"..........", ".bb....bb.", ".bb....bb.", ".bb....bb.", ".bbb...bbb", "bbbb..bbbb", "kkkk..kkkk", ".v.v...v.v", "v.v...v.v.", ".v.v...v.v"}
local VISTA_ARMADURA = {"..HHHHHH..", ".HhHHHHhH.", "HHhHHHHhHH", "HH.HHHH.HH", "...HHHH...", "...HhHH...", "...HHHH...", "..HH..HH..", "..HH..HH..", "..HH..HH.."}
local VISTA_BASTON = {"......GGG.", ".....GgGG.", ".....GGGG.", "....m.GG..", "...m......", "...m......", "..m.......", "..m.......", ".m........", ".m........"}
local function dibMapa(m, x, y, s, pal)
    for f, fila in ipairs(m) do
        for c = 1, #fila do
            local col = pal[fila:sub(c, c)]
            if col then lg.setColor(col); lg.rectangle("fill", x + (c - 1) * s, y + (f - 1) * s, s, s) end
        end
    end
end
function Dib.vista(r, cx, cy, s)
    local x, y = cx - 5 * s, cy - 5 * s
    local hc = r.pico and COL_HERR[r.pico] or (r.espada and COL_HERR[r.espada])
    if r.pico then
        dibMapa(VISTA_PICO, x, y, s, {H = hc, m = {0.55, 0.36, 0.2}})
    elseif r.espada then
        dibMapa(VISTA_ESPADA, x, y, s, {H = hc, h = {min(1, hc[1] + 0.3), min(1, hc[2] + 0.3), min(1, hc[3] + 0.3)}, g = {0.85, 0.7, 0.25}, m = {0.5, 0.3, 0.15}})
    elseif r.botas then
        dibMapa(VISTA_BOTAS, x, y, s, {b = {0.75, 0.75, 0.82}, k = {0.4, 0.4, 0.48}, v = {0.65, 0.4, 0.85}})
    elseif r.armadura then
        local c = COL_ARM[r.armadura]
        dibMapa(VISTA_ARMADURA, x, y, s, {H = c, h = {1, 1, 1}})
    elseif r.baston then
        dibMapa(VISTA_BASTON, x, y, s, {G = COL_MAGIA[r.baston], g = {1, 1, 1}, m = {0.55, 0.36, 0.2}})
    elseif r.arma then
        lg.push(); lg.translate(x, y); lg.scale(s, s); icono(r.arma, 0, 0); lg.pop()
    elseif r.mascota then
        Mas.dibujarTipo(r.mascota, cx - 4 * s, cy - 3 * s, s, 1)
    elseif r.vida then
        lg.push(); lg.translate(cx - 4.5 * s, cy - 4 * s); lg.scale(s, s); Dib.corazon(0, 0, true); lg.pop()
    elseif r.da then
        lg.push(); lg.translate(x, y); lg.scale(s, s); icono(r.da, 0, 0); lg.pop()
    end
end
-- (idea de Maximo) la ventana del BAUL: tu mochila a la izquierda, el baul a la derecha
function Dib.baul() lg.setColor(0, 0, 0, 0.5); lg.rectangle("fill", 0, 0, W, H); caja(Dib.baulCaja) end
function Dib.baulCaja()
    Dib.panel(8, 8, W - 16, H - 16)
    textoArcoiris("BAUL", 13, 2)
    for lado = 1, 2 do
        local x0 = lado == 1 and 16 or 166
        local l, de = Baul.lista(lado)
        local activo = Baul.lado == lado
        texto(lado == 1 and "MOCHILA" or "EN EL BAUL", x0, 32, 1, activo and C.amarillo or C.gris)
        if #l == 0 then texto("(VACIO)", x0, 46, 1, C.gris) end
        local ini = (activo and Baul.sel > 12) and (Baul.sel - 12) or 0
        for i = 1, min(12, #l) do
            local id = l[i + ini]
            local y = 42 + (i - 1) * 13
            if activo and i + ini == Baul.sel then lg.setColor(1, 0.85, 0.3, 0.3); lg.rectangle("fill", x0 - 3, y - 1, 140, 12) end
            icono(id, x0, y)
            texto(ITEM[id].n, x0 + 13, y + 2, 1, C.crema)
            local c = tostring(de[id])
            texto(c, x0 + 134 - textoAncho(c), y + 2, 1, C.blanco)
        end
    end
    lg.setColor(1, 1, 1, 0.15); lg.rectangle("fill", 159, 30, 1, 172)
    textoCentro("A: PASAR  IZQ/DER: LADO  Y: RECOGER  B: CERRAR", H - 17, 1, C.amarillo)
end
-- =====================================================================
-- (ideas de Maximo, VERSION 4) PLANOS DE CASAS CON ALBANILES, FILAS RAPIDAS Y LA ALDEA CON MISIONES
-- =====================================================================
-- los planos: T tablas, L ladrillo, E escalera, F farol, M muro de madera (atras), V viga,
-- W mesa de trabajo, P piedra, "." se quita (aire), " " se deja como esta
Obra = {lista = {}, PCH = {T = 13, L = 14, E = 15, F = 16, M = 34, V = 35, W = 27, P = 3, ["."] = 0}}
PLANOS = {
    casita = {n = "CASITA", filas = {
        "   LLLLL   ",
        "  LLLLLLL  ",
        " LLLLLLLLL ",
        "  TMMMMMT  ",
        "  TMFMMMT  ",
        "  .MMMMMT  ",
        "  .MMWMMT  ",
        "TTTTTTTTTTT"}},
    torre = {n = "TORRE", filas = {
        "L.L.L",
        "LLELL",
        "TMEFT",
        "TMEMT",
        "TMEMT",
        "TMEMT",
        "TFEMT",
        "TMEMT",
        "TMEMT",
        "TMEMT",
        ".MEM.",
        ".MEM.",
        "TTETT"}},
    puente = {n = "PUENTE", puente = true, filas = {
        "F...............F",
        "V...............V",
        "TTTTTTTTTTTTTTTTT"}},
    casona = {n = "CASA GRANDE", filas = {
        "    LLLLL    ",
        "  LLLLLLLLL  ",
        "LLLLLLLLLLLLL",
        " TMMMMFMMMMT ",
        " TMMMMMMMMET ",
        " TMMWMMMMMET ",
        " TTTTTTTTTET ",
        " TMMMMFMMMET ",
        " TMMMMMMMMET ",
        " .MMMMMMMMET ",
        " .MMMMMMMMET ",
        "TTTTTTTTTTTTT"}},
}
-- recetas nuevas: los planos (pagas los materiales y la comida de los albaniles) y el martillo
RECETAS[#RECETAS + 1] = {n = "PLANO: CASITA", d = "LOS ALBANILES TE HACEN UNA CASITA", plano = "casita", en = "mesa", pide = {{"tablas", 30}, {"ladrillo", 10}, {"baya", 4}}}
RECETAS[#RECETAS + 1] = {n = "PLANO: TORRE", d = "UNA TORRE ALTA CON ESCALERA", plano = "torre", en = "mesa", pide = {{"tablas", 30}, {"ladrillo", 6}, {"baya", 4}}}
RECETAS[#RECETAS + 1] = {n = "PLANO: PUENTE", d = "UN PUENTE LARGO PARA CRUZAR HOYOS", plano = "puente", en = "mesa", pide = {{"tablas", 20}, {"madera", 4}, {"baya", 3}}}
RECETAS[#RECETAS + 1] = {n = "PLANO: CASA GRANDE", d = "CASA DE 2 PISOS CON ESCALERA", plano = "casona", en = "mesa", pide = {{"tablas", 60}, {"ladrillo", 20}, {"baya", 8}}}
RECETAS[#RECETAS + 1] = {n = "MARTILLO DE CONSTRUCTOR", d = "PONES 3 BLOQUES EN FILA (Y EN LA PAUSA)", martillo = true, en = "mesa", pide = {{"hierro", 4}, {"tablas", 6}}}

-- la lista de lo que hacen los albaniles: primero quitan, luego ponen de abajo hacia arriba
function Obra.tareas(o)
    local pl = PLANOS[o.plano]
    local f = pl.filas
    local h = #f
    local quitar, poner = {}, {}
    for r = h, 1, -1 do
        local y = o.yb - (h - r)
        for c = 1, #f[r] do
            local ch = f[r]:sub(c, c)
            local id = Obra.PCH[ch]
            local x = o.x0 + c - 1
            if id and x > 0 and x < MW - 1 and y > 0 and y < MH - 1 then
                local ya = tile(x, y)
                if T[ya] and T[ya].dur and T[ya].dur >= 999 then
                    -- el lecho y el corazon no se tocan
                elseif ya ~= id then
                    if ya ~= 0 then quitar[#quitar + 1] = {x = x, y = y, id = 0} end
                    if id ~= 0 then poner[#poner + 1] = {x = x, y = y, id = id} end
                end
            end
        end
    end
    -- el puente lleva vigas que bajan hasta el piso
    if pl.puente then
        for _, c in ipairs({0, 8, 16}) do
            local x = o.x0 + c
            for y = o.yb + 1, min(MH - 2, o.yb + 14) do
                if T[tile(x, y)].solido then break end
                poner[#poner + 1] = {x = x, y = y, id = 35}
            end
        end
    end
    for _, t in ipairs(poner) do quitar[#quitar + 1] = t end
    o.lista, o.i = quitar, 1
end
-- empieza una obra enfrente de Rami
function Obra.empezar(plano)
    local pl = PLANOS[plano]
    local w = #pl.filas[1]
    local cx, cab, pie = J.celdas()
    local x0 = (J.dir > 0) and (cx + 2) or (cx - 1 - w)
    x0 = max(2, min(MW - w - 2, x0))
    local o = {plano = plano, x0 = x0, yb = pie + 1, t = 0}
    if o.yb - #pl.filas < 2 then o.yb = #pl.filas + 2 end
    Obra.tareas(o)
    o.obreros = {}
    for k = 1, 2 do
        o.obreros[k] = {x = J.x + (k == 1 and -14 or 14), y = J.y, t = k * 0.35, anim = 0, dir = 1}
    end
    Obra.lista[#Obra.lista + 1] = o
    Fx.avisar("LLEGARON LOS ALBANILES! VAN A CONSTRUIR: " .. pl.n, 3, C.verde)
    sonar("mision")
    return o
end
-- hace la obra ahorita mismo (las casas de la aldea)
function Obra.instantanea(plano, x0, yb)
    local o = {plano = plano, x0 = x0, yb = yb}
    Obra.tareas(o)
    for _, t in ipairs(o.lista) do ponerT(t.x, t.y, t.id) end
    for x = x0, x0 + #PLANOS[plano].filas[1] - 1 do Mapa.calcCielo(x) end
end
local function libreDeGente(x, y)
    local caja = {x = x * TS, y = y * TS, w = TS, h = TS}
    if tocan(J, caja) then return false end
    for _, e in ipairs(Ene.lista) do if tocan(e, caja) then return false end end
    return true
end
function Obra.update(dt)
    for k = #Obra.lista, 1, -1 do
        local o = Obra.lista[k]
        for _, w in ipairs(o.obreros) do
            local t = o.lista[o.i]
            if t then
                -- el albanil va volando con su mochila de herramientas hacia el bloque que sigue
                local tx, ty = t.x * TS + 1, t.y * TS - 6
                local dx, dy = tx - w.x, ty - w.y
                local d = sqrt(dx * dx + dy * dy)
                if d > 1 then
                    local v = min(d, 70 * dt)
                    w.x, w.y = w.x + dx / d * v, w.y + dy / d * v
                    if abs(dx) > 0.5 then w.dir = dx > 0 and 1 or -1 end
                end
                w.anim = w.anim + dt * 8
                w.t = w.t - dt
                if w.t <= 0 and d < 14 then
                    w.t = 0.7
                    if t.id ~= 0 and T[t.id].solido and not libreDeGente(t.x, t.y) then
                        -- hay alguien ahi: lo deja para despues (unas cuantas veces)
                        t.espera = (t.espera or 0) + 1
                        if t.espera < 6 then table.remove(o.lista, o.i); o.lista[#o.lista + 1] = t else o.i = o.i + 1 end
                    else
                        local ya = tile(t.x, t.y)
                        if t.id == 0 and ya ~= 0 and T[ya].da and ITEM[T[ya].da] then Inv.dar(T[ya].da, 1) end
                        ponerT(t.x, t.y, t.id)
                        Mapa.calcCielo(t.x)
                        Luz.sucio = true
                        Fx.chispas(t.x * TS + 5, t.y * TS + 5, (t.id ~= 0 and T[t.id].col) or C.gris, 4, 30)
                        sonar(t.id == 0 and "pica" or "pone")
                        o.i = o.i + 1
                    end
                end
            end
        end
        if o.i > #o.lista then
            table.remove(Obra.lista, k)
            S.stats.obras = (S.stats.obras or 0) + 1
            Fx.avisar("LOS ALBANILES TERMINARON: " .. PLANOS[o.plano].n .. "!", 4, C.verde)
            sonar("mision")
            Fx.chispas((o.x0 + 4) * TS, o.yb * TS - 20, C.amarillo, 30, 80)
        end
    end
end
-- dibuja un albanil (o una persona de la aldea): ropa, pelo, casco
function Obra.persona(x, y, d, ropa, pantalon, pelo, casco, anim)
    x, y = floor(x), floor(y)
    local paso = floor(anim or 0) % 2
    lg.setColor(0.25, 0.22, 0.2)
    lg.rectangle("fill", x + 1, y + 13 + (paso == 1 and -1 or 0), 2, 4 - (paso == 1 and -1 or 0))
    lg.rectangle("fill", x + 4, y + 13 + (paso == 0 and -1 or 0), 2, 4 - (paso == 0 and -1 or 0))
    color(pantalon); lg.rectangle("fill", x, y + 11, 7, 3)
    color(ropa); lg.rectangle("fill", x, y + 6, 7, 6)
    lg.setColor(0.95, 0.75, 0.6); lg.rectangle("fill", x + (d > 0 and 5 or 1), y + 8, 1, 3)
    lg.setColor(0.95, 0.75, 0.6); lg.rectangle("fill", x, y + 1, 7, 5)
    color(pelo); lg.rectangle("fill", x - 1, y, 8, 2); lg.rectangle("fill", x + (d > 0 and -1 or 6), y + 1, 2, 3)
    lg.setColor(0.1, 0.1, 0.15); lg.rectangle("fill", x + (d > 0 and 4 or 2), y + 3, 1, 1)
    if casco then color(casco); lg.rectangle("fill", x - 1, y - 2, 9, 3); lg.rectangle("fill", x + (d > 0 and 5 or -2), y, 4, 1) end
end
local ROPA_ALB, PANT_ALB, PELO_ALB, CASCO = {1, 0.55, 0.15}, {0.3, 0.35, 0.55}, {0.3, 0.2, 0.1}, {1, 0.85, 0.15}
function Obra.dibujar()
    local cx, cy = floor(Cam.x), floor(Cam.y)
    for _, o in ipairs(Obra.lista) do
        -- lo que falta se ve como fantasmita (asi sabes como va a quedar)
        for i = o.i, min(#o.lista, o.i + 260) do
            local t = o.lista[i]
            if t.id ~= 0 then
                lg.setColor(1, 1, 1, 0.28)
                lg.draw(Arte.img, Arte.quads[t.id][0], t.x * TS - cx, t.y * TS - cy)
            end
        end
        -- una barrita de cuanto falta
        local w = #PLANOS[o.plano].filas[1] * TS
        local bx, by = o.x0 * TS - cx, (o.yb - #PLANOS[o.plano].filas) * TS - cy - 12
        lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", bx, by, w, 5)
        lg.setColor(0.4, 0.95, 0.4); lg.rectangle("fill", bx + 1, by + 1, (w - 2) * (o.i - 1) / max(1, #o.lista), 3)
        for _, a in ipairs(o.obreros) do
            local ax, ay = a.x - cx, a.y - cy
            Obra.persona(ax, ay, a.dir, ROPA_ALB, PANT_ALB, PELO_ALB, CASCO, a.anim)
            -- el martillo sube y baja
            local s = sin(a.anim * 1.5)
            lg.setColor(0.55, 0.36, 0.2); lg.rectangle("fill", floor(ax + 3 + a.dir * 4), floor(ay + 5 + s * 2), 1, 5)
            lg.setColor(0.6, 0.6, 0.65); lg.rectangle("fill", floor(ax + 2 + a.dir * 4), floor(ay + 4 + s * 2), 3, 2)
        end
    end
end
-- guardar las obras que no se terminaron
function Obra.texto()
    local l = {}
    for _, o in ipairs(Obra.lista) do l[#l + 1] = o.plano .. "," .. o.x0 .. "," .. o.yb end
    return table.concat(l, ";")
end
function Obra.leer(s)
    Obra.lista = {}
    for p, x, y in tostring(s or ""):gmatch("(%a+),(%d+),(%d+)") do
        if PLANOS[p] then
            local o = {plano = p, x0 = tonumber(x), yb = tonumber(y), t = 0}
            Obra.tareas(o)
            o.obreros = {}
            for k = 1, 2 do o.obreros[k] = {x = o.x0 * TS, y = (o.yb - 3) * TS, t = k * 0.35, anim = 0, dir = 1} end
            Obra.lista[#Obra.lista + 1] = o
        end
    end
end
-- los planos y el martillo en FABRICAR
local puedeViejo, hacerViejo = Fab.puede, Fab.hacer
function Fab.puede(r)
    if r.plano and #Obra.lista >= 3 then return false, "YA HAY 3 OBRAS: ESPERA A QUE TERMINEN" end
    if r.martillo and S.martillo then return false, "YA LO TIENES" end
    return puedeViejo(r)
end
function Fab.hacer(r)
    if not (r.plano or r.martillo) then return hacerViejo(r) end
    local ok, porque = Fab.puede(r)
    if not ok then sonar("error"); Fx.avisar(porque or "TE FALTAN MATERIALES", 1.5, C.rojo); return end
    for _, p in ipairs(r.pide) do Inv.quitar(p[1], p[2]) end
    if r.martillo then
        S.martillo, S.fila = true, true
        sonar("fabrica"); Fx.avisar("MARTILLO: AHORA PONES 3 BLOQUES EN FILA (QUITALO EN LA PAUSA)", 3, C.verde)
        return
    end
    S.estado = "juego"
    Obra.empezar(r.plano)
end

-- (idea de Maximo) CONSTRUIR MAS RAPIDO: con el martillo pones 3 bloques en fila
local ponerUno = J.poner
function J.poner(sel, tx, ty)
    local antes = tile(tx, ty)
    ponerUno(sel, tx, ty)
    if not (S.martillo and S.fila) or tile(tx, ty) == antes then return end
    local cx, cab, pie = J.celdas()
    local dx, dy = 0, 0
    if tx ~= cx then dx = (tx > cx) and 1 or -1 else dy = (ty < cab) and -1 or 1 end
    for k = 1, 2 do
        local x, y = tx + dx * k, ty + dy * k
        if (S.inv[sel] or 0) <= 0 or tile(x, y) ~= 0 then break end
        local antes2 = tile(x, y)
        ponerUno(sel, x, y)
        if tile(x, y) == antes2 then break end
    end
end

-- =====================================================================
-- LA ALDEA: casitas con personas que te piden encargos y te dan premios
-- =====================================================================
Aldea = {gente = {}, sel = 1}
-- los encargos de cada quien (en orden). trae = te lo pide; ok = algo que tienes que hacer
local ENCARGOS = {
    rosa = {nombre = "DONA ROSA", oficio = "JEFA DE ALBANILES", ropa = {1, 0.55, 0.15}, pantalon = {0.3, 0.35, 0.55}, pelo = {0.45, 0.25, 0.12}, casco = {1, 0.85, 0.15}, lista = {
        {t = "MIS ALBANILES NECESITAN TABLAS. TRAEME 20 TABLAS!", trae = {"tablas", 20}, premio = "UN MARTILLO DE CONSTRUCTOR", da = function() S.martillo, S.fila = true, true end},
        {t = "AHORA TRAEME 10 LADRILLOS (SE HACEN EN EL HORNO)", trae = {"ladrillo", 10}, premio = "10 FAROLES", da = function() Inv.dar("farol", 10) end},
        {t = "HAZ UN PLANO EN LA MESA Y QUE MIS ALBANILES TE CONSTRUYAN ALGO", ok = function() return (S.stats.obras or 0) >= 1 end, premio = "1 CORAZON MAS", da = function() if S.vidaMax < VIDA_MAX then S.vidaMax = S.vidaMax + 1 end; S.vida = S.vidaMax end},
    }},
    tomas = {nombre = "DON TOMAS", oficio = "GRANJERO", ropa = {0.35, 0.6, 0.3}, pantalon = {0.45, 0.32, 0.2}, pelo = {0.85, 0.85, 0.8}, lista = {
        {t = "TENGO HAMBRE. TRAEME 8 BAYAS DE LOS ARBUSTOS", trae = {"baya", 8}, premio = "3 JUGOS DE BAYAS", da = function() Inv.dar("jugo", 3) end},
        {t = "TRAEME 5 HONGOS LUZ DE LAS CUEVAS", trae = {"hongo", 5}, premio = "20 TABLAS", da = function() Inv.dar("tablas", 20) end},
        {t = "QUIERO PLANTAR CACTUS. TRAEME 3 CACTUS DEL DESIERTO", trae = {"cactus", 3}, premio = "5 OROS", da = function() Inv.dar("oro", 5) end},
    }},
    pepe = {nombre = "PEPE", oficio = "NINO VALIENTE", ropa = {0.85, 0.25, 0.3}, pantalon = {0.25, 0.3, 0.6}, pelo = {0.15, 0.1, 0.08}, chico = true, lista = {
        {t = "LAS BABOSAS ME DAN MIEDO. VENCE A 5 BABOSAS!", ok = function() return (S.stats.matababosa or 0) >= 5 end, cuenta = function() return (S.stats.matababosa or 0), 5 end, premio = "20 FLECHAS Y UN ARCO", da = function() Inv.dar("flecha", 20); S.arco = true end},
        {t = "VENCE A 3 MURCIELAGOS DE LAS CUEVAS", ok = function() return (S.stats.matamurcielago or 0) >= 3 end, cuenta = function() return (S.stats.matamurcielago or 0), 3 end, premio = "5 CRISTALES DE HIELO", da = function() Inv.dar("cristal", 5) end},
        {t = "ENCUENTRA UN RUBI EN LO MAS PROFUNDO Y TRAEMELO", trae = {"rubi", 1}, premio = "3 ESMERALDAS Y 5 POLVOS MAGICOS", da = function() Inv.dar("esmeralda", 3); Inv.dar("polvo", 5) end},
    }},
    sabio = {nombre = "ABUELO SABIO", oficio = "EXPLORADOR", ropa = {0.45, 0.35, 0.7}, pantalon = {0.3, 0.25, 0.45}, pelo = {0.95, 0.95, 0.95}, lista = {
        {t = "DE JOVEN BAJE MUY HONDO. BAJA A 80 METROS!", ok = function() return (S.maxProf or 0) >= 80 end, premio = "10 ESCALERAS Y 5 CARBONES", da = function() Inv.dar("escalera", 10); Inv.dar("carbon", 5) end},
        {t = "EN LA PIRAMIDE DEL DESIERTO VIVE EL GUSANO DE ARENA. VENCELO!", ok = function() return S.jefe3 end, premio = "1 CORAZON MAS", da = function() if S.vidaMax < VIDA_MAX then S.vidaMax = S.vidaMax + 1 end; S.vida = S.vidaMax end},
        {t = "EN EL CASTILLO DE HIELO VIVE EL GIGANTE DE ESCARCHA. VENCELO!", ok = function() return S.jefe4 end, premio = "10 OROS Y 10 CRISTALES", da = function() Inv.dar("oro", 10); Inv.dar("cristal", 10) end},
    }},
}
Aldea.ENCARGOS = ENCARGOS
local ORDEN_GENTE = {"rosa", "tomas", "pepe", "sabio"}
-- busca un lugar plano en el bosque sin cosas tuyas (un mundo de antes no pierde lo que construiste)
function Aldea.lugar()
    local mejor, mejorC
    -- (las escaleras de las cuevas no cuentan: esas las pone el mundo)
    local tuyo = {[13] = true, [14] = true, [16] = true, [27] = true, [28] = true, [29] = true, [34] = true}
    local cand = {}
    for s = 46, ARBOL - 14 - 34 do cand[#cand + 1] = s end
    for s = ARBOL + 14, 146 - 34 do cand[#cand + 1] = s end
    cand[#cand + 1] = ARBOL + 14
    for _, s in ipairs(cand) do
        do
            local lo, hi, malo = 999, -999, false
            for x = s, s + 34 do
                local su = Mapa.sup[x] or SUP
                lo, hi = min(lo, su), max(hi, su)
                for y = su - 16, su + 3 do if tuyo[tile(x, y)] then malo = true end end
            end
            if not malo then
                local c = hi - lo
                if not mejorC or c < mejorC then mejor, mejorC = s, c end
            end
        end
    end
    return mejor
end
function Mapa.aldea()
    local s = Aldea.lugar()
    if not s then return end
    -- el piso de la aldea: pasto parejito
    local b = Mapa.sup[s + 17] or SUP
    aplanar(s, s + 34, b, 2)
    for x = s, s + 34 do ponerT(x, b, 1) end
    -- 3 casitas
    Obra.instantanea("casita", s, b)
    Obra.instantanea("casita", s + 12, b)
    Obra.instantanea("casita", s + 24, b)
    -- faroles en postes
    for _, x in ipairs({s + 11, s + 23}) do ponerT(x, b - 1, 35); ponerT(x, b - 2, 35); ponerT(x, b - 3, 16) end
    for x = s, s + 34 do Mapa.calcCielo(x) end
    S.aldea = s
    Aldea.crear()
end
function Aldea.crear()
    Aldea.gente = {}
    local s = S.aldea
    if not s then return end
    for i, k in ipairs(ORDEN_GENTE) do
        local e = ENCARGOS[k]
        local x = (s + 4 + (i - 1) * 10) * TS
        Aldea.gente[i] = {id = k, x = x, y = ((Mapa.sup[s + 4 + (i - 1) * 10] or SUP) - 3) * TS, w = 7, h = e.chico and 14 or 17,
            vx = 0, vy = 0, casa = x, dir = 1, anim = 0, t = i}
    end
end
function Aldea.paso(id) return (S.encargos or {})[id] or 1 end
function Aldea.encargo(id) return ENCARGOS[id].lista[Aldea.paso(id)] end
function Aldea.listo(m)
    if not m then return false end
    if m.trae then return Inv.hay(m.trae[1]) >= m.trae[2] end
    return m.ok() == true
end
function Aldea.cerca()
    for i, p in ipairs(Aldea.gente) do
        if abs((p.x + 3) - (J.x + J.w / 2)) < 16 and abs((p.y + p.h) - (J.y + J.h)) < 14 then return i, p end
    end
end
function Aldea.update(dt)
    for _, p in ipairs(Aldea.gente) do
        p.t = p.t - dt
        if p.t <= 0 then p.t = 2 + rnd() * 3; p.vx = ({-14, 0, 0, 14})[rnd(1, 4)] end
        -- no se van lejos de su casa
        if p.x < p.casa - 30 then p.vx = 14 elseif p.x > p.casa + 30 then p.vx = -14 end
        if p.vx ~= 0 then p.dir = p.vx > 0 and 1 or -1; p.anim = p.anim + dt * 6 end
        -- se queda quieto y te mira cuando estas cerca
        if abs(p.x - J.x) < 22 and abs(p.y - J.y) < 20 then p.vx = 0; p.dir = (J.x > p.x) and 1 or -1 end
        p.vy = min(p.vy + 600 * dt, 380)
        mover(p, dt)
        if p.pared and p.suelo then p.vx = -p.vx end
    end
    if S.estado == "juego" and IN.pres.arriba and not J.tocaEscalera() then
        local i = Aldea.cerca()
        if i then Aldea.sel = i; S.estado = "hablar"; sonar("menu") end
    end
end
function Aldea.hablarUpdate()
    local p = Aldea.gente[Aldea.sel]
    if not p then S.estado = "juego"; return end
    local m = Aldea.encargo(p.id)
    if IN.pres.a and m and Aldea.listo(m) then
        if m.trae then Inv.quitar(m.trae[1], m.trae[2]) end
        m.da()
        S.encargos = S.encargos or {}
        S.encargos[p.id] = Aldea.paso(p.id) + 1
        S.stats.encargos = (S.stats.encargos or 0) + 1
        Fx.avisar("GRACIAS! TE DOY: " .. m.premio, 4, C.verde)
        Fx.chispas(p.x + 3, p.y, C.amarillo, 24, 70)
        sonar("mision")
        S.estado = "juego"
    elseif IN.pres.a or IN.pres.b or IN.pres.start or IN.pres.x then S.estado = "juego"; sonar("menu") end
end
function Aldea.dibujar()
    local cx, cy = floor(Cam.x), floor(Cam.y)
    for _, p in ipairs(Aldea.gente) do
        local e = ENCARGOS[p.id]
        local x, y = p.x - cx, p.y - cy
        if x > -20 and x < W + 20 and y > -30 and y < H + 20 then
            local yy = e.chico and y - 3 or y
            Obra.persona(x, yy, p.dir, e.ropa, e.pantalon, e.pelo, e.casco, p.anim)
            -- tiene un encargo para ti? sale un signo arriba
            local m = Aldea.encargo(p.id)
            if m then
                local sy = floor(yy - 10 + sin(tiempo * 4) * 2)
                if Aldea.listo(m) then texto("!", floor(x + 3), sy, 1, C.verde) else texto("?", floor(x + 2), sy, 1, C.amarillo) end
            end
        end
    end
    local i, p = Aldea.cerca()
    if i and S.estado == "juego" then
        local s = "ARRIBA: HABLAR CON " .. ENCARGOS[p.id].nombre
        local x = floor(p.x - cx + 3 - textoAncho(s) / 2)
        lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", x - 2, floor(p.y - cy) - 22, textoAncho(s) + 4, 8)
        texto(s, x, floor(p.y - cy) - 21, 1, C.crema)
    end
end
function Aldea.hablarDibujar()
    local p = Aldea.gente[Aldea.sel]
    if not p then return end
    local e = ENCARGOS[p.id]
    local m = Aldea.encargo(p.id)
    local bw, bh = min(W - 20, 300), 86
    local bx, by = floor((W - bw) / 2), H - bh - 18
    lg.setColor(0, 0, 0, 0.35); lg.rectangle("fill", 0, 0, W, H)
    Dib.panel(bx, by, bw, bh, C.amarillo)
    -- la carita de quien habla, grandota
    lg.push(); lg.translate(bx + 10, by + 12); lg.scale(3, 3)
    Obra.persona(0, 0, 1, e.ropa, e.pantalon, e.pelo, e.casco, 0)
    lg.pop()
    texto(e.nombre, bx + 42, by + 8, 1, C.amarillo)
    texto(e.oficio, bx + 42 + textoAncho(e.nombre) + 6, by + 8, 1, C.gris)
    local y = by + 22
    if not m then
        texto("GRACIAS, AMIGO! YA ME AYUDASTE CON TODO.", bx + 42, y, 1, C.crema)
        texto("ERES EL HEROE DE LA ALDEA!", bx + 42, y + 10, 1, C.verde)
    else
        for k, l in ipairs(envolver(m.t, bw - 52)) do texto(l, bx + 42, y + (k - 1) * 9, 1, C.crema) end
        local yy = by + bh - 32
        if m.trae then
            texto("TIENES " .. min(Inv.hay(m.trae[1]), m.trae[2]) .. "/" .. m.trae[2] .. " " .. ITEM[m.trae[1]].n, bx + 42, yy, 1, Aldea.listo(m) and C.verde or C.rojo)
        elseif m.cuenta then
            local a, b = m.cuenta()
            texto("LLEVAS " .. min(a, b) .. "/" .. b, bx + 42, yy, 1, Aldea.listo(m) and C.verde or C.rojo)
        end
        texto("PREMIO: " .. m.premio, bx + 42, yy + 10, 1, C.amarillo)
    end
    local s = (m and Aldea.listo(m)) and (m.trae and "A: ENTREGAR    B: ADIOS" or "A: LISTO!    B: ADIOS") or "A O B: ADIOS"
    texto(s, bx + bw - textoAncho(s) - 8, by + bh - 11, 1, (m and Aldea.listo(m)) and C.verde or C.crema)
end
-- guardar los encargos ("rosa:2,pepe:1")
function Aldea.texto()
    local l = {}
    for k, v in pairs(S.encargos or {}) do l[#l + 1] = k .. ":" .. v end
    return table.concat(l, ",")
end
function Aldea.leer(s)
    S.encargos = {}
    for k, v in tostring(s or ""):gmatch("(%a+):(%d+)") do if ENCARGOS[k] then S.encargos[k] = tonumber(v) end end
end

-- =====================================================================
-- (nuevo) EL MAPA DEL MUNDO: en la pausa, X. Asi no te pierdes buscando la piramide o el castillo
-- =====================================================================
local MapaVer = {}
function MapaVer.color(id)
    MapaVer.cols = MapaVer.cols or {}
    local c = MapaVer.cols[id]
    if c then return c end
    local r, g, b = 0, 0, 0
    local q = Arte.quads[id] and Arte.quads[id][0]
    if q and Arte.data then
        local qx, qy = q:getViewport()
        local n = 0
        for yy = 2, TS - 3, 2 do for xx = 2, TS - 3, 2 do
            local pr, pg, pb, pa = Arte.data:getPixel(qx + xx, qy + yy)
            if pa > 0.5 then r, g, b, n = r + pr, g + pg, b + pb, n + 1 end
        end end
        if n > 0 then r, g, b = r / n, g / n, b / n end
    end
    c = {r, g, b}
    MapaVer.cols[id] = c
    return c
end
function MapaVer.armar()
    local d = MapaVer.data or love.image.newImageData(MW, MH)
    MapaVer.data = d
    local t = Mapa.t
    for y = 0, MH - 1 do
        for x = 0, MW - 1 do
            local id = t[y * MW + x + 1]
            if id == 0 or not T[id].solido and id ~= 5 then
                if fondoMadera(x, y) then local c = MapaVer.color(MURO_MADERA); d:setPixel(x, y, c[1] * 0.8, c[2] * 0.8, c[3] * 0.8, 1)
                elseif y <= Mapa.sup[x] then d:setPixel(x, y, 0.45, 0.72, 0.95, 1)
                else d:setPixel(x, y, 0.12, 0.1, 0.13, 1) end
                if id ~= 0 then local c = MapaVer.color(id); d:setPixel(x, y, c[1], c[2], c[3], 1) end
            else
                local c = MapaVer.color(id)
                d:setPixel(x, y, c[1], c[2], c[3], 1)
            end
        end
    end
    if MapaVer.img then MapaVer.img:replacePixels(d) else MapaVer.img = lg.newImage(d); MapaVer.img:setFilter("nearest", "nearest") end
end
function MapaVer.dibujar()
    lg.setColor(0, 0, 0, 0.75); lg.rectangle("fill", 0, 0, W, H)
    local e = min((W - 16) / MW, (H - 36) / MH)
    local mw, mh = floor(MW * e), floor(MH * e)
    local ox, oy = floor((W - mw) / 2), 18
    textoCentro("MAPA DEL MUNDO", 6, 1, C.amarillo)
    lg.setColor(1, 1, 1, 1)
    if MapaVer.img then lg.draw(MapaVer.img, ox, oy, 0, e, e) end
    lg.setColor(1, 1, 1, 0.6); lg.rectangle("line", ox - 0.5, oy - 0.5, mw + 1, mh + 1)
    local function marca(tx, ty, txt, col)
        local x, y = ox + tx * e, oy + ty * e
        lg.setColor(0, 0, 0, 0.7); lg.rectangle("fill", floor(x - textoAncho(txt) / 2) - 2, floor(y) - 10, textoAncho(txt) + 4, 7)
        texto(txt, floor(x - textoAncho(txt) / 2), floor(y) - 9, 1, col)
    end
    if Mapa.pir then marca(Mapa.pir.x1 and (Mapa.pir.x1 + Mapa.pir.x2) / 2 or 180, Mapa.pir.b - 14, "PIRAMIDE", C.amarillo) end
    if Mapa.cas then marca(Mapa.cas.x1 and (Mapa.cas.x1 + Mapa.cas.x2) / 2 or 22, (Mapa.cas.y1 or Mapa.sup[22]) - 4, "CASTILLO", C.crema) end
    marca(ARBOL, SUP - 30, "ARBOL", C.verde)
    if S.aldea then marca(S.aldea + 17, (Mapa.sup[S.aldea + 17] or SUP) - 10, "ALDEA", C.amarillo) end
    if S.casaX then marca(S.casaX / TS, S.casaY / TS + 1, "CASA", C.crema) end
    -- Rami parpadea
    local px, py = ox + (J.x + J.w / 2) / TS * e, oy + (J.y + J.h / 2) / TS * e
    if floor(tiempo * 4) % 2 == 0 then lg.setColor(1, 0.2, 0.2) else lg.setColor(1, 1, 1) end
    lg.rectangle("fill", floor(px) - 2, floor(py) - 2, 4, 4)
    textoCentro("TU ERES EL CUADRITO QUE PARPADEA.  A, B O START: REGRESAR", H - 12, 1, C.crema)
end

function Dib.pausa() lg.setColor(0, 0, 0, 0.5); lg.rectangle("fill", 0, 0, W, H); caja(Dib.pausaCaja) end
function Dib.pausaCaja()
    if MENU3 and MENU3.pausaCaja then MENU3.pausaCaja(); return end   -- (menu) la pausa nueva, con paneles (al final)
    Dib.panel(30, 30, W - 60, H - 60)
    textoArcoiris("PAUSA", 40, 3)
    local l = {
        "CRUCETA O JOYSTICK IZQUIERDO: CAMINAR",
        "JOYSTICK DERECHO: APUNTAR   R2: ROMPER   L2: PONER",
        "A: SALTAR    B: PICAR AL FRENTE (+ARRIBA/ABAJO)",
        "L1/R1: ELEGIR BLOQUE    X: FABRICAR",
        "Y: TOMAR JUGO DE BAYAS (+3 VIDA)",
        "SELECT: MENU RAPIDO (GUARDAR, SALIR)",
        "",
        "SE GUARDA SOLO CADA 30 SEGUNDOS",
    }
    for i, s in ipairs(l) do textoCentro(s, 68 + (i - 1) * 11, 1, C.crema) end
    textoCentro("START O A: SEGUIR JUGANDO", 170, 1, C.amarillo)
    textoCentro("X: VER EL MAPA DEL MUNDO", 182, 1, C.verde)
    if S.martillo then textoCentro("Y: MARTILLO 3 EN FILA: " .. (S.fila and "SI" or "NO"), 193, 1, C.amarillo) end
end

-- =====================================================================
-- PANTALLA DE TITULO
-- =====================================================================
local Titulo = {confirmar = 0}
function Titulo.dibujar()
    -- el cielo y la tierra llenan toda la pantalla; el dibujo va en medio
    lg.setColor(0.42, 0.72, 0.95); lg.rectangle("fill", 0, 0, W, H)
    local oy, ox = floor((H - 240) / 2), floor((W - 320) / 2)
    lg.setColor(0.3, 0.55, 0.45)
    for x = 0, W, 4 do lg.rectangle("fill", x, oy + 150 - sin((x - ox) * 0.03) * 8 - sin((x - ox) * 0.07) * 4, 4, 30) end
    -- tierra con raices y cuevas
    lg.setColor(0.4, 0.26, 0.15); lg.rectangle("fill", 0, oy + 170, W, H)
    lg.setColor(0.35, 0.7, 0.3); lg.rectangle("fill", 0, oy + 168, W, 4)
    caja(Titulo.dibujarCaja)
end
-- (antes) este es el titulo de antes; el nuevo esta al final (busca MENU3)
function Titulo.dibujarCaja()
    lg.setColor(0.62, 0.5, 0.32)
    for i = 0, 5 do
        local x = 160 + (i - 2.5) * 6
        for k = 0, 30 do lg.rectangle("fill", x + sin(k * 0.3 + i) * (k * 0.8) * ((i % 2) * 2 - 1), 172 + k * 2, 4, 3) end
    end
    lg.setColor(0.2, 0.9, 0.75, 0.7 + sin(tiempo * 3) * 0.3)
    for _, p in ipairs({{40, 200}, {270, 215}, {90, 225}, {230, 195}}) do lg.rectangle("fill", p[1], p[2], 3, 2) end
    -- el arbol gigante
    lg.setColor(0.4, 0.26, 0.15); lg.rectangle("fill", 144, 80, 32, 90)
    lg.setColor(0.55, 0.36, 0.2); lg.rectangle("fill", 150, 80, 20, 90)
    lg.setColor(0.2, 0.12, 0.06); lg.rectangle("fill", 154, 148, 12, 20)
    lg.setColor(1, 0.85, 0.35, 0.8 + sin(tiempo * 5) * 0.2); lg.rectangle("fill", 157, 152, 6, 5)
    for _, h in ipairs({{160, 70, 52}, {118, 88, 30}, {202, 86, 32}, {140, 50, 30}, {182, 52, 30}}) do
        lg.setColor(0.18, 0.5, 0.22); lg.circle("fill", h[1], h[2], h[3])
        lg.setColor(0.28, 0.65, 0.28); lg.circle("fill", h[1] - 6, h[2] - 6, h[3] * 0.7)
    end
    lg.setColor(0.08, 0.05, 0.02, 0.8); lg.rectangle("fill", 40, 12, W - 80, 66)
    lg.setColor(0.55, 0.36, 0.2); lg.rectangle("line", 40.5, 12.5, W - 81, 65)
    textoArcoiris("RAIZ", 18, 5, true)
    textoArcoiris("PROFUNDA", 48, 4, true)
    if floor(tiempo * 2) % 2 == 0 then
        textoCentro(Titulo.hay and "A: CONTINUAR" or "A: EMPEZAR", 182, 2, C.blanco)
    end
    if Titulo.hay then
        if Titulo.confirmar > 0 then textoCentro("Y OTRA VEZ = BORRAR Y EMPEZAR UN MUNDO NUEVO", 204, 1, C.rojo)
        else textoCentro("Y: MUNDO NUEVO", 204, 1, C.crema) end
    end
    textoCentro("UN JUEGO DE MAXIMOTO100", H - 12, 1, C.crema)
end
function Titulo.update(dt)
    Titulo.confirmar = max(0, Titulo.confirmar - dt)
    if IN.pres.a or IN.pres.start then
        if Titulo.hay and Partida.cargar() then
            Fx.avisar(Partida.aviso or "BIENVENIDO DE VUELTA, RAMI!", Partida.aviso and 5 or 2.5, C.verde)
            Partida.aviso = nil
        else
            Partida.nueva()
            Fx.avisar("HOLA RAMI! EL ARBOL GIGANTE ES TU CASA: CONSTRUYE ADENTRO!", 4, C.verde)
        end
        S.estado = "juego"
        Cam.x, Cam.y = J.x - W / 2, J.y - H / 2
        sonar("mision")
    elseif IN.pres.y and Titulo.hay then
        if Titulo.confirmar > 0 then
            Partida.nueva()
            S.estado = "juego"
            Cam.x, Cam.y = J.x - W / 2, J.y - H / 2
            Partida.guardar()
            Fx.avisar("MUNDO NUEVO! EL ARBOL GIGANTE ES TU CASA", 4, C.verde)
            sonar("mision")
        else Titulo.confirmar = 3; sonar("menu") end
    end
end

-- =====================================================================
-- LOVE
-- =====================================================================
local Juego = {guardarT = 30}
function love.load()
    lg.setDefaultFilter("nearest", "nearest")
    lg.setLineStyle("rough")
    love.mouse.setVisible(false)
    canvas = lg.newCanvas(W, H)
    crearFuente()
    Son.cargar()
    Arte.crear()
    Luz.crear()
    Titulo.hay = Partida.hay() and true or false
    Son.musica:play()
    love.resize(lg.getDimensions())
end

function love.resize(w, h)
    escala = min(w / W, h / H)
    if escala >= 1 then escala = max(1, floor(escala)) end
    offX = floor((w - W * escala) / 2)
    offY = floor((h - H * escala) / 2)
end

function love.keypressed(k)
    if k == "f11" then love.window.setFullscreen(not love.window.getFullscreen()) end
end

function Juego.camara(dt, brusco)
    local tx = J.x + J.w / 2 - W / 2
    local ty = J.y + J.h / 2 - H / 2 + 10
    local k = brusco and 1 or min(1, dt * 8)
    Cam.x = Cam.x + (tx - Cam.x) * k
    Cam.y = Cam.y + (ty - Cam.y) * k
    Cam.x = max(0, min(MW * TS - W, Cam.x))
    Cam.y = max(-60, min(MH * TS - H, Cam.y))
end

function love.update(dt)
    dt = min(dt, 1 / 20)
    tiempo = tiempo + dt
    IN.leer(dt)
    if IN.salir then
        if S and S.estado ~= nil then Partida.guardar() end
        love.event.quit(); return
    end
    Fx.update(dt)
    if not S or S.estado == nil then
        Titulo.update(dt)
        return
    end
    S.jugado = S.jugado + dt
    if S.estado == "juego" then
        S.hora = ((S.hora or 0.08) + dt / DIA_SEG) % 1
    end
    Luz.k = Luz.claridad(S.hora or 0.08)
    local eraNoche = S.noche
    S.noche = Luz.k < 0.5
    if S.noche and not eraNoche and S.jugado > 1 then Fx.avisar("SE HIZO DE NOCHE: SALEN MAS BICHOS!", 3, C.amarillo)
    elseif eraNoche and not S.noche then Fx.avisar("YA AMANECIO!", 2.5, C.amarillo) end
    if S.estado == "baul" then Baul.update() end
    if S.estado == "juego" then
        if IN.pres.l1 then Inv.cambiar(-1) end
        if IN.pres.r1 then Inv.cambiar(1) end
        if IN.pres.x then S.estado = "fabricar"; sonar("menu")
        elseif IN.pres.start then S.estado = "pausa"; sonar("menu") end
        S.avisoPico = max(0, (S.avisoPico or 0) - dt)
        J.update(dt)
        Ene.update(dt)
        Mas.update(dt)
        Obra.update(dt)
        Aldea.update(dt)
        Mis.revisar(dt)
    elseif S.estado == "fabricar" then
        Fab.update()
    elseif S.estado == "pausa" then
        if IN.pres.start or IN.pres.a then S.estado = "juego"
        elseif IN.pres.x then MapaVer.armar(); S.estado = "mapa"; sonar("menu")
        elseif IN.pres.y and S.martillo then S.fila = not S.fila; sonar("menu") end
    elseif S.estado == "hablar" then
        Aldea.hablarUpdate()
    elseif S.estado == "mapa" then
        if IN.pres.start or IN.pres.a or IN.pres.b or IN.pres.x then S.estado = "pausa"; sonar("menu") end
    elseif S.estado == "muerto" then
        S.muertoT = S.muertoT - dt
        if S.muertoT <= 0 then
            S.estado = "juego"
            S.vida = S.vidaMax
            J.x, J.y, J.vx, J.vy = S.casaX, S.casaY, 0, 0
            -- los enemigos se van y si la larva estaba despierta vuelve a dormir con toda su vida
            Ene.lista, Ene.balas = {}, {}
            Juego.camara(dt, true)
            Fx.avisar("RAMI VOLVIO A CASA. NO PERDISTE NADA!", 3, C.verde)
        end
    elseif S.estado == "gano" then
        S.ganoT = S.ganoT + dt
        if S.ganoT > 0.3 and rnd() < 0.3 then Fx.chispas(rnd(0, W) + Cam.x, Cam.y + rnd(0, H / 2), ARCOIRIS[rnd(1, 6)], 6, 70) end
        if S.ganoT > 2 and (IN.pres.a or IN.pres.start) then
            S.estado = "juego"
            Fx.avisar("AHORA EL MUNDO ES TUYO: CONSTRUYE LO QUE QUIERAS!", 4, C.verde)
        end
    end
    Juego.camara(dt)
    Juego.guardarT = Juego.guardarT - dt
    if Juego.guardarT <= 0 then Juego.guardarT = 30; Partida.guardar() end
    Luz.t = (Luz.t or 0) - dt
end

function love.draw()
    lg.setCanvas(canvas)
    lg.clear(0, 0, 0, 1)
    if not S or S.estado == nil then
        Titulo.dibujar()
        if Fx.aviso then textoCentro(Fx.aviso.s, 120, 1, Fx.aviso.c) end
    else
        lg.push()
        if Fx.temblor > 0 then lg.translate(floor(sin(tiempo * 70) * 2), floor(cos(tiempo * 60) * 2)) end
        Dib.cielo()
        local tx0, ty0 = Dib.mundo()
        Dib.enemigos()
        Dib.jugador()
        Dib.efectos()
        -- la oscuridad de las cuevas
        -- (optimizado) la luz se recalcula si cambio un bloque, si la camara se movio 2 cuadritos o cada 0.2 s
        if Luz.sucio or not Luz.x0 or abs(Luz.x0 + 2 - tx0) > 1 or abs(Luz.y0 + 2 - ty0) > 1 or Luz.t <= 0 then
            Luz.calcular(tx0 - 2, ty0 - 2); Luz.sucio = false; Luz.t = 0.2
        end
        lg.setColor(1, 1, 1, 1)
        lg.draw(Luz.img, Luz.x0 * TS - floor(Cam.x), Luz.y0 * TS - floor(Cam.y), 0, TS, TS)
        -- el cuadrito donde vas a picar o poner
        if J.mira and S.estado == "juego" then
            lg.setColor(1, 1, 0.6, 0.55 + sin(tiempo * 10) * 0.3)
            lg.rectangle("line", J.mira[1] * TS - floor(Cam.x) + 0.5, J.mira[2] * TS - floor(Cam.y) + 0.5, TS - 1, TS - 1)
        end
        Dib.flotantes()
        lg.pop()
        -- barra de vida de la Larva
        for _, e in ipairs(Ene.lista) do
            if e.tp.jefe then
                Dib.panel(60, 26, W - 120, 14, C.rojo)
                lg.setColor(0.9, 0.3, 0.3); lg.rectangle("fill", 63, 34, (W - 126) * max(0, e.vida) / e.tp.vida, 3)
                textoCentro(e.tp.nombre or "JEFE", 28, 1, C.crema)
            end
        end
        Dib.hud()
        if S.estado == "fabricar" then Dib.fabricar()
        elseif S.estado == "baul" then Dib.baul()
        elseif S.estado == "pausa" then Dib.pausa()
        elseif S.estado == "mapa" then MapaVer.dibujar()
        elseif S.estado == "hablar" then Aldea.hablarDibujar()
        elseif S.estado == "muerto" then
            lg.setColor(0, 0, 0, 0.5); lg.rectangle("fill", 0, 0, W, H)
            textoCentro("AY! RAMI SE CANSO", 100, 2, C.rojo)
            textoCentro("VUELVE A SU CASA EN EL ARBOL...", 124, 1, C.crema)
        elseif S.estado == "gano" then
            lg.setColor(0, 0, 0, 0.45); lg.rectangle("fill", 0, 60, W, 100)
            textoArcoiris("SALVASTE EL", 72, 3, true)
            textoArcoiris("ARBOL GIGANTE!", 96, 3, true)
            textoCentro("EL CORAZON DE SAVIA BRILLA OTRA VEZ", 128, 1, C.crema)
            if S.ganoT > 2 then textoCentro("A: SEGUIR JUGANDO", 144, 1, C.amarillo) end
        end
    end
    lg.setCanvas()
    lg.clear(0, 0, 0, 1)
    lg.setColor(1, 1, 1, 1)
    lg.draw(canvas, offX, offY, 0, escala, escala)
end

function love.quit()
    if S and S.estado then Partida.guardar() end
end

-- solo para las pruebas en la PC (en la consola no existe MAXIMOT_PRUEBA y no hace nada)
if rawget(_G, "MAXIMOT_PRUEBA") then
    MAXIMOT_PRUEBA.juego = {S = function() return S end, J = J, Mapa = Mapa, Inv = Inv, Ene = Ene, Partida = Partida,
        Cam = Cam, tile = tile, ponerT = ponerT, T = T, Fab = Fab, RECETAS = RECETAS, Luz = Luz, SUP = SUP, ARBOL = ARBOL, TS = TS,
        Mas = Mas, MASCOTAS = MASCOTAS}
end

-- MaximotOS: MENU RAPIDO (SELECT en la consola, F1 en la PC): seguir, guardar, cargar, brillo, volumen, salir, apagar
require("menurapido").poner({nombre = "RAIZ PROFUNDA", guardar = function() if S and S.estado then Partida.guardar() end end})

-- =====================================================================
-- (idea de Maximo) EL DOOMSDAY: un evento raro y epico
-- cielo rojo, alarma, cuenta regresiva y LLUVIA DE METEORITOS.
-- si aguantas: premio grande y la DOOMSITA (el mineral del evento)
-- =====================================================================
Doom = {estado = nil, t = 0, lista = {}, sale = 0, bichos = 0, espera = 900, finT = 0}
Doom.DURA = 50
-- (idea de Maximo) EL REY DEL FIN: un rey robot gigante de metal oscuro, corona dorada de picos y ojos rojos
TIPOS.rey = {w = 33, h = 45, vida = 90, dano = 2, vel = 32, cae = true, jefe = true, col = {0.3, 0.5, 0.95}, nombre = "REY DEL FIN"}
Doom.reyFin = 0
Doom.CINE = 7.5   -- la pelicula del principio dura 7.5 segundos
Doom.bajaT = 0
ITEM.doomsita = {n = "DOOMSITA"}   -- el mineral nuevo que cae con los meteoritos
ORDEN[#ORDEN + 1] = "doomsita"
-- (cosas exclusivas del DOOMSDAY) espada y armadura de doomsita, y la CORONA DEL REY (solo si lo vences)
ESPADAS[6] = "ESPADA DOOMSITA"; GOLPE[6] = 10; COL_HERR[6] = {0.35, 0.65, 1}
BLOQUEA[5] = 0.75
RECETAS[#RECETAS + 1] = {n = "ESPADA DOOMSITA", d = "DOOMSDAY: LA MAS FUERTE, 10 DE DANO", espada = 6, en = "horno", pide = {{"doomsita", 5}, {"luzita", 4}}}
RECETAS[#RECETAS + 1] = {n = "ARMADURA DOOMSITA", d = "DOOMSDAY: 3 DE CADA 4 GOLPES NO TE DUELEN", armadura = 5, en = "horno", pide = {{"doomsita", 6}, {"hierro", 6}}}
-- (Maximo) el REY DEL FIN es el JEFE FINAL de Raiz Profunda: la ultima mision
table.insert(MISIONES, #MISIONES, {t = "SOBREVIVE EL DOOMSDAY Y VENCE AL REY DEL FIN", ok = function() return (S.reyes or 0) >= 1 end})
RECETAS[#RECETAS + 1] = {n = "CORAZON DE DOOMSITA", d = "DOOMSDAY: UN CORAZON MAS DE VIDA", vida = true, pide = {{"doomsita", 1}}}
RECETAS[#RECETAS + 1] = {n = "FAROL X12", d = "DOOMSDAY: 12 FAROLES CON UNA DOOMSITA", da = "farol", cant = 12, pide = {{"doomsita", 1}, {"tablas", 1}}}

do
    local cargarSon = Son.cargar
    function Son.cargar()
        cargarSon()
        Son.sfx.alarma = generar(0.9, function(t) return cuadrada((floor(t / 0.15) % 2 == 0) and 660 or 440, t) end, 0.12)
        Son.sfx.boom = generar(0.35, function(t, p) return ruido() * (1 - p) * 0.8 + cuadrada(70 - p * 30, t) * 0.3 end, 0.2)
    end
end

function Doom.empezar()
    if Doom.estado then return end
    Doom.estado = "aviso"; Doom.t = Doom.CINE; Doom.lista = {}; Doom.sale = 1; Doom.bichos = 8
    sonar("alarma")
    Fx.avisar("EL REY DEL FIN MANDA METEORITOS: ESCONDETE BAJO UN TECHO!", 4, C.rojo)
end

function Doom.terminar(gano, rey)
    Doom.estado = nil; Doom.lista = {}
    Doom.quitarRey = true   -- (se quita despues: aqui podemos estar a media vuelta de la lista de bichos)
    Doom.espera = rnd(900, 1500)
    if gano then
        S.dooms = (S.dooms or 0) + 1
        Inv.dar("doomsita", 1); Inv.dar("oro", 8); Inv.dar("rubi", 4); Inv.dar("luzita", 4); Inv.dar("polvo", 6)
        S.vida = S.vidaMax
        Doom.finT = 5
        sonar("gana")
        Fx.avisar("PREMIO: DOOMSITA (MINERAL DEL DOOMSDAY) + ORO, RUBIS Y LUZITA!", 5, C.amarillo)
        if rey then
            -- premio GRANDE por vencer al Rey del Fin
            S.reyes = (S.reyes or 0) + 1
            S.corona = true
            Inv.dar("doomsita", 2); Inv.dar("oro", 10); Inv.dar("esmeralda", 6); Inv.dar("rubi", 6)
            if S.vidaMax < VIDA_MAX then S.vidaMax = S.vidaMax + 1 end
            S.vida = S.vidaMax
            Doom.finT = 0; Doom.reyFin = 6
            Fx.temblor = 0.8
            Fx.avisar("PREMIO GIGANTE: 3 DOOMSITAS, +1 CORAZON, ORO Y JOYAS!", 6, C.amarillo)
        end
        for _ = 1, 6 do Fx.chispas(J.x + rnd(-40, 40), J.y - rnd(0, 30), ARCOIRIS[rnd(1, 6)], 8, 70) end
    else
        Fx.avisar("EL DOOMSDAY SE CALMO. LA PROXIMA LO LOGRAS!", 4, C.crema)
    end
end

local function solido(px, py)
    local id = tile(floor(px / TS), floor(py / TS))
    return T[id] and T[id].solido
end

function Doom.explota(m)
    Fx.chispas(m.x, m.y, C.naranja, 12, 90)
    Fx.chispas(m.x, m.y, C.rojo, 6, 60)
    Fx.chispas(m.x, m.y, C.amarillo, 5, 40)
    Fx.temblor = max(Fx.temblor, 0.12)
    sonar("boom")
    local dx, dy = (J.x + J.w / 2) - m.x, (J.y + J.h / 2) - m.y
    local r = m.g and 30 or 20
    if m.g then Fx.chispas(m.x, m.y, C.naranja, 14, 130); Fx.temblor = max(Fx.temblor, 0.25) end
    if dx * dx + dy * dy < r * r then J.danar(m.g and 2 or 1, m.x)
    elseif dx * dx + dy * dy < 90 * 90 and rnd() < 0.35 then
        Inv.dar("doomsita", 1)
        Fx.texto("+1 DOOMSITA", m.x - 20, m.y - 12, C.cian)
    end
end

function Doom.update(dt)
    if Doom.quitarRey then
        Doom.quitarRey = false
        for k = #Ene.lista, 1, -1 do if Ene.lista[k].tipo == "rey" then table.remove(Ene.lista, k) end end
    end
    if not Doom.estado then
        if S.jugado < 120 then return end
        local m = MISIONES[S.mision]
        if S.gano and S.mision == #MISIONES - 1 and (S.reyes or 0) == 0 and Doom.espera > 90 then Doom.espera = 90 end
        for _, e in ipairs(Ene.lista) do if e.tp.jefe then return end end
        Doom.espera = Doom.espera - dt
        if Doom.espera <= 0 then Doom.empezar() end
        return
    end
    Doom.t = Doom.t - dt
    if Doom.estado == "jefe" then
        local hay = false
        for _, e in ipairs(Ene.lista) do if e.tipo == "rey" then hay = true end end
        if not hay then Doom.terminar(true)
        elseif Doom.t <= 0 then Fx.avisar("EL REY DEL FIN SE CANSO Y SE FUE...", 3); Doom.terminar(true) end
        return
    end
    if Doom.bajaT > 0 then Doom.bajaT = Doom.bajaT - dt end
    if Doom.estado == "aviso" then
        J.inv = max(J.inv, 0.3)
        if Doom.t <= 0 then Doom.estado = "activo"; Doom.t = Doom.DURA end
        return
    end
    -- llueven meteoritos cerca de Rami (cada vez mas seguido)
    Doom.sale = Doom.sale - dt
    if Doom.sale <= 0 then
        local fuerza = 1 - Doom.t / Doom.DURA
        Doom.sale = 0.55 - fuerza * 0.3 + rnd() * 0.25
        for _ = 1, rnd() < fuerza and 2 or 1 do
            Doom.lista[#Doom.lista + 1] = {x = J.x + rnd(-170, 170), y = Cam.y - 20, vx = rnd(-35, 35), vy = 120 + rnd(0, 60), g = rnd() < 0.25}
        end
    end
    for i = #Doom.lista, 1, -1 do
        local m = Doom.lista[i]
        m.vy = m.vy + 60 * dt
        m.x = m.x + m.vx * dt; m.y = m.y + m.vy * dt
        if m.y > Cam.y - 10 and (solido(m.x, m.y) or m.y > MH * TS) then
            Doom.explota(m); table.remove(Doom.lista, i)
        elseif m.y > Cam.y - 10 then
            local dx, dy = (J.x + J.w / 2) - m.x, (J.y + J.h / 2) - m.y
            if dx * dx + dy * dy < 7 * 7 then Doom.explota(m); table.remove(Doom.lista, i) end
        end
    end
    -- unos bichos de mas
    Doom.bichos = Doom.bichos - dt
    if Doom.bichos <= 0 then Doom.bichos = 8; Ene.aparecer() end
    -- sacudida suave
    if rnd() < dt * 2 then Fx.temblor = max(Fx.temblor, 0.08) end
    if Doom.t <= 0 then Doom.llamarRey() end
end
-- se acaba la cuenta: baja el REY DEL FIN como jefe final
function Doom.llamarRey()
    Doom.lista = {}
    local cx, _, pie = J.celdas()
    for _, d in ipairs({8, -8, 11, -11, 5, -6, 14, -14}) do
        local x = cx + d
        for y = pie - 12, pie + 2 do
            local libre = x > 2 and x < MW - 5 and y > 4
            for yy = y - 4, y do for xx = x, x + 3 do
                local id = tile(xx, yy)
                if libre and T[id] and T[id].solido then libre = false end
            end end
            if libre then
                local e = Ene.nuevo("rey", x * TS + 1, (y - 4) * TS + 4)
                e.tiro = 2.5
                Doom.estado = "jefe"; Doom.t = 120; Doom.bajaT = 2.5
                sonar("jefe"); Fx.temblor = 0.7
                Fx.chispas(e.x + 13, e.y + 18, C.azul, 20, 90)
                Fx.avisar("EL REY DEL FIN BAJO! VENCELO!", 3.5, C.rojo)
                return
            end
        end
    end
    Doom.terminar(true)   -- no cupo: ganaste igual
end

-- engancharse al juego sin tocar lo de antes
do
    local aldeaUpdate = Aldea.update
    function Aldea.update(dt)
        aldeaUpdate(dt)
        Doom.update(dt)
    end
    local danar = J.danar
    function J.danar(n, desdeX)
        danar(n, desdeX)
        if Doom.estado and S.estado == "muerto" then Doom.terminar(false) end
    end
    local efectos = Dib.efectos
    function Dib.efectos()
        for _, m in ipairs(Doom.lista) do
            local x, y = floor(m.x - Cam.x), floor(m.y - Cam.y)
            local nx, ny = -m.vx * 0.03, -m.vy * 0.03
            local q = m.g and 2 or 1
            for k = 6, 1, -1 do
                lg.setColor(1, 0.3 + k * 0.08, 0.1, 0.7 - k * 0.1)
                local z = (7 - k) * q
                lg.rectangle("fill", floor(x + nx * k * q) - z / 2, floor(y + ny * k * q) - z / 2, z, z)
            end
            lg.setColor(1, 0.55, 0.1); lg.rectangle("fill", x - 5 * q, y - 5 * q, 10 * q, 10 * q)
            lg.setColor(0.35, 0.18, 0.12); lg.rectangle("fill", x - 4 * q, y - 4 * q, 8 * q, 8 * q)
            lg.setColor(0.55, 0.3, 0.2); lg.rectangle("fill", x - 3 * q, y - 3 * q, 3 * q, 3 * q)
            lg.setColor(1, 0.9, 0.4); lg.rectangle("fill", x - 2 * q, y - 4 * q, 3 * q, q)
        end
        efectos()
    end
    local hud = Dib.hud
    function Dib.hud()
        if Doom.estado then
            lg.setColor(0.95, 0.08, 0.02, 0.22 + 0.1 * sin(tiempo * 6)); lg.rectangle("fill", 0, 0, W, H)
        end
        hud()
        if Doom.estado then
            if Doom.estado == "aviso" then Doom.pelicula(Doom.CINE - Doom.t) end
            if Doom.bajaT > 0 then Doom.barras(min(1, Doom.bajaT * 2)); textoCentro("EL REY DEL FIN BAJA DEL CIELO...", H - 24, 1, C.rojo) end
            if Doom.estado == "activo" and floor(tiempo * 3) % 2 == 0 then
                local s = "!! DOOMSDAY !!"
                local w = textoAncho(s, 2) + 10
                lg.setColor(0.2, 0, 0, 0.75); lg.rectangle("fill", (W - w) / 2, 25, w, 16)
                textoCentro(s, 27, 2, C.rojo)
            end
            local s = Doom.estado == "aviso" and ""  or (Doom.estado == "jefe" and "VENCE AL REY DEL FIN! (PEGALE CON LA ESPADA O MAGIA)" or ("AGUANTA: " .. max(0, math.ceil(Doom.t)) .. "   ESCONDETE BAJO UN TECHO"))
            if s ~= "" then
                local w = textoAncho(s) + 8
                lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", (W - w) / 2, 43, w, 9)
                textoCentro(s, 45, 1, C.amarillo)
            end
        elseif Doom.reyFin > 0 then
            Doom.barras(min(1, Doom.reyFin))
            lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", 0, 26, W, 44)
            textoArcoiris("DERROTASTE AL", 30, 2, true)
            textoArcoiris("REY DEL FIN!", 46, 2, true)
            textoCentro("REYES VENCIDOS: " .. (S.reyes or 0) .. "   DOOMSDAY: " .. (S.dooms or 0), 62, 1, C.crema)
            textoCentro("GANASTE LA CORONA DEL REY! (RAMI YA LA TRAE PUESTA)", H - 24, 1, C.amarillo)
        elseif Doom.finT > 0 then
            lg.setColor(0, 0, 0, 0.55); lg.rectangle("fill", 0, 26, W, 30)
            textoArcoiris("SOBREVIVISTE AL DOOMSDAY", 30, 2, true)
            textoCentro("DOOMSDAY SOBREVIVIDOS: " .. (S.dooms or 0), 46, 1, C.crema)
        end
    end
    local fxUpdate = Fx.update
    function Fx.update(dt)
        fxUpdate(dt)
        if Doom.finT > 0 then Doom.finT = Doom.finT - dt end
        if Doom.reyFin > 0 then Doom.reyFin = Doom.reyFin - dt end
    end
    -- se guarda aparte: cuantos Doomsday sobreviviste y cuanto falta para el siguiente
    local guardar = Partida.guardar
    function Partida.guardar()
        guardar()
        if S then love.filesystem.write("doomsday.txt", (S.dooms or 0) .. ";" .. floor(Doom.espera) .. ";" .. (S.reyes or 0) .. ";" .. (S.corona and 1 or 0)) end
    end
    local function leer()
        Doom.estado = nil; Doom.lista = {}; Doom.finT = 0; Doom.reyFin = 0; Doom.bajaT = 0
        local d = love.filesystem.read("doomsday.txt") or ""
        local a, b, c, co = d:match("^(%d+);(%-?%d+);?(%d*);?(%d*)")
        S.corona = co == "1"
        S.dooms = min(9999, tonumber(a) or 0)
        S.reyes = min(9999, tonumber(c) or 0)
        Doom.espera = max(60, min(3000, tonumber(b) or rnd(900, 1500)))
    end
    local cargar = Partida.cargar
    function Partida.cargar()
        local r = cargar()
        if r and S then leer() end
        return r
    end
    local nueva = Partida.nueva
    function Partida.nueva()
        nueva()
        S.dooms = 0; S.reyes = 0; Doom.reyFin = 0; Doom.estado = nil; Doom.lista = {}; Doom.finT = 0
        Doom.espera = rnd(900, 1500)
    end
end
-- el dibujo del Rey del Fin (x, y = arriba a la izquierda; s = tamano del pixel)
function Doom.reyDibujo(x, y, s, blanco, t)
    local function r(c, a, b, w, h) if blanco then lg.setColor(1, 1, 1) else lg.setColor(c[1], c[2], c[3]) end; lg.rectangle("fill", x + a * s, y + b * s, w * s, h * s) end
    local met, met2, mor, oro, ojo = {0.08, 0.11, 0.26}, {0.16, 0.24, 0.48}, {0.3, 0.52, 0.95}, {1, 0.8, 0.2}, {1, 0.15, 0.1}
    local p = floor((t or tiempo) * 6) % 2
    -- piernas
    r(met, 5, 26, 6, 9 + p); r(met, 15, 26, 6, 10 - p); r(met2, 4, 34 + p, 8, 2); r(met2, 14, 35 - p, 8, 2)
    -- brazos con punos
    r(met2, -3, 13, 5, 11); r(met2, 24, 13, 5, 11); r(mor, -4, 23, 7, 5); r(mor, 23, 23, 7, 5)
    -- cuerpo de metal con placas moradas y el nucleo rojo
    r(met, 2, 12, 22, 15); r(mor, 3, 13, 20, 2); r(mor, 3, 24, 20, 2); r(met2, 4, 16, 4, 6); r(met2, 18, 16, 4, 6)
    local br = 0.6 + 0.4 * sin(tiempo * 5)
    if not blanco then lg.setColor(1, 0.2, 0.1, 0.35 * br); lg.rectangle("fill", x + 9 * s, y + 15 * s, 8 * s, 8 * s) end
    r({1, 0.25 * br, 0.1}, 11, 17, 4, 4)
    -- la cabeza
    r(met2, 6, 3, 14, 10); r(met, 7, 11, 12, 2); r(met, 8, 9, 10, 1)
    -- ojos rojos que brillan
    if not blanco then lg.setColor(1, 0.1, 0.05, 0.4 * br); lg.rectangle("fill", x + 7 * s, y + 5 * s, 12 * s, 5 * s) end
    r(ojo, 8, 6, 3, 2); r(ojo, 15, 6, 3, 2)
    -- la corona dorada de picos
    r(oro, 5, 1, 16, 3)
    for i = 0, 4 do r(oro, 5 + i * 3.5, -2 - (i % 2) * 2, 2, 3 + (i % 2) * 2) end
    r({0.9, 0.1, 0.2}, 12, 1.5, 2, 2)
end
do
    local enemigos = Dib.enemigos
    function Dib.enemigos()
        enemigos()
        for _, e in ipairs(Ene.lista) do
            if e.tipo == "rey" then Doom.reyDibujo(floor(e.x - Cam.x) + 4, floor(e.y - Cam.y) + 3, 1.25, e.flash > 0, e.t) end
        end
    end
    local premio = Ene.premioJefe
    function Ene.premioJefe(e)
        if e.tipo == "rey" then
            sonar("gana")
            Doom.terminar(true, true)
            return true
        end
        return premio(e)
    end
end
-- las barras negras de cine
function Doom.barras(k)
    local h = floor(22 * k)
    lg.setColor(0, 0, 0, 1); lg.rectangle("fill", 0, 0, W, h); lg.rectangle("fill", 0, H - h, W, h)
end
-- (Maximo) la PELICULA del Doomsday: historia original en 3 escenas
Doom._ESTRELLAS = {}
for i = 1, 70 do Doom._ESTRELLAS[i] = {rnd(), rnd(), rnd()} end
function Doom.pelicula(t)
    lg.setColor(0, 0, 0.04, min(1, t * 3)); lg.rectangle("fill", 0, 0, W, H)
    for _, e in ipairs(Doom._ESTRELLAS) do
        lg.setColor(1, 1, 1, 0.3 + e[3] * 0.6); lg.rectangle("fill", floor(e[1] * W - t * 8 * e[3]) % W, floor(e[2] * H), 1, 1)
    end
    local cx, cy = floor(W / 2), floor(H / 2)
    if t < 2.5 then
        -- escena 1: el planeta de doomsita
        local r = 30 + t * 6
        lg.setColor(0.12, 0.2, 0.5); lg.circle("fill", cx, cy - 10, r)
        lg.setColor(0.3, 0.6, 1, 0.7)
        for i = 0, 5 do lg.rectangle("fill", floor(cx - r * 0.6 + i * r * 0.22), floor(cy - 10 - r * 0.3 + (i % 3) * r * 0.25), 4, 3) end
        lg.setColor(0.4, 0.7, 1, 0.25); lg.circle("line", cx, cy - 10, r + 3)
        textoCentro("MUY LEJOS, EN EL PLANETA DE DOOMSITA...", cy + r + 4, 1, C.cian, min(1, t * 2))
    elseif t < 5 then
        -- escena 2: despierta el Rey del Fin (se ven sus ojos rojos)
        local k = t - 2.5
        local y = floor(cy + 40 - k * 18)
        Doom.reyDibujo(cx - 39, y - 54, 3, false)
        lg.setColor(0, 0, 0.04, max(0, 0.85 - k * 0.35)); lg.rectangle("fill", cx - 60, y - 70, 120, 130)
        lg.setColor(1, 0.1, 0.05, min(1, k)); lg.rectangle("fill", cx - 39 + 24, y - 54 + 18, 9, 6); lg.rectangle("fill", cx - 39 + 45, y - 54 + 18, 9, 6)
        textoCentro("...DESPERTO EL REY DEL FIN", H - 40, 1, C.rojo, min(1, k * 2))
    else
        -- escena 3: HA LLEGADO EL DOOMSDAY
        local k = t - 5
        if k < 0.15 then lg.setColor(1, 0.3, 0.2, 0.8); lg.rectangle("fill", 0, 0, W, H) end
        lg.setColor(0.8, 0.08, 0.03, 0.35 + 0.15 * sin(tiempo * 8)); lg.rectangle("fill", 0, 0, W, H)
        Doom.reyDibujo(cx - 39, cy - 80 + floor(sin(tiempo * 3) * 2), 3, false)
        textoCentro("HA LLEGADO EL", cy + 36, 2, C.crema)
        textoCentro("DOOMSDAY", cy + 54, 3, C.rojo)
    end
    Doom.barras(1)
end
do
    -- la CORONA DEL REY en la cabeza de Rami
    local jugador = Dib.jugador
    function Dib.jugador()
        jugador()
        if S.corona and not (J.inv > 0 and floor(J.inv * 12) % 2 == 0) then
            local x, y = floor(J.x - Cam.x), floor(J.y - Cam.y)
            lg.setColor(1, 0.8, 0.2); lg.rectangle("fill", x, y - 2, 7, 2)
            lg.rectangle("fill", x, y - 4, 1, 2); lg.rectangle("fill", x + 3, y - 5, 1, 3); lg.rectangle("fill", x + 6, y - 4, 1, 2)
            lg.setColor(0.3, 0.6, 1); lg.rectangle("fill", x + 3, y - 2, 1, 1)
        end
    end
end
-- el titulo: VERSION 5 DOOMSDAY
do
    local caja = Titulo.dibujarCaja
    function Titulo.dibujarCaja()
        caja()
        local s = "VERSION 5: DOOMSDAY!"
        local w = textoAncho(s) + 12
        local y = 81 + floor(sin(tiempo * 3) * 2)
        lg.setColor(0.75, 0.1, 0.06); lg.rectangle("fill", floor(W / 2 - w / 2), y, w, 12)
        lg.setColor(0.3, 0.55, 1); lg.rectangle("line", floor(W / 2 - w / 2) + 0.5, y + 0.5, w - 1, 11)
        textoCentro(s, y + 3, 1, C.amarillo)
        textoCentro("EL REY DEL FIN, METEORITOS Y DOOMSITA", 170, 1, C.cian)
    end
end
if rawget(_G, "MAXIMOT_PRUEBA") and MAXIMOT_PRUEBA.juego then MAXIMOT_PRUEBA.juego.Doom = Doom end

-- =====================================================================
-- (menu) (pedido de Maximo) EL TITULO NUEVO, como el de Excavabot:
--   sol que late, nube que pasa, el arbol gigante con hojas que caen, Rami caminando,
--   una babosa y una polilla, luzitas en las raices; logo que sube y baja,
--   opciones en paneles con flechas, barra de progreso y ayuda de botones.
--   Nada se crea en cada cuadro: los textos se arman una vez y las tablas son fijas.
-- =====================================================================
MENU3 = MENU3 or {}
MENU3.tituloViejo = Titulo.dibujarCaja   -- (antes) el titulo de antes (ya no se usa)
MENU3.TXT_SUB = "RAMI Y EL ARBOL GIGANTE"
MENU3.TXT_ACT = "VERSION 5: DOOMSDAY!"
MENU3.TXT_DOOM = "EL REY DEL FIN, METEORITOS Y DOOMSITA"
MENU3.AY_HAY = {{"A", "CONTINUAR"}, {"Y", "MUNDO NUEVO"}}
MENU3.AY_NUEVO = {{"A", "EMPEZAR"}}
MENU3.AY_BORRAR = {{"Y", "BORRAR Y EMPEZAR"}, {"A", "CONTINUAR"}}
MENU3.HOJAS = {{0.18, 0.5, 0.22, 160, 70, 52}, {0.18, 0.5, 0.22, 118, 88, 30}, {0.18, 0.5, 0.22, 202, 86, 32}, {0.18, 0.5, 0.22, 140, 50, 30}, {0.18, 0.5, 0.22, 182, 52, 30}}
MENU3.LUZ = {{40, 200}, {270, 215}, {90, 225}, {230, 195}, {20, 182}, {300, 190}, {122, 205}, {204, 228}}
MENU3.SEL = {0.32, 0.22, 0.1}
MENU3.OSC = {0.09, 0.07, 0.05}
MENU3.CAFE = {0.55, 0.36, 0.2}
MENU3.AYUDA_PAUSA = {
    "CRUCETA O JOYSTICK IZQUIERDO: CAMINAR",
    "JOYSTICK DERECHO: APUNTAR   R2: ROMPER   L2: PONER",
    "A: SALTAR    B: PICAR AL FRENTE (+ARRIBA/ABAJO)",
    "L1/R1: ELEGIR BLOQUE    X: FABRICAR",
    "Y: TOMAR JUGO DE BAYAS (+3 VIDA)",
    "SELECT: MENU RAPIDO (GUARDAR, SALIR)",
    "SE GUARDA SOLO CADA 30 SEGUNDOS",
}
MENU3.FILA = {[true] = "MARTILLO 3 EN FILA: SI", [false] = "MARTILLO 3 EN FILA: NO"}

-- lo de la barra de abajo: se lee de la partida guardada UNA vez (o cuando cambia)   (menu)
function MENU3.leer()
    MENU3.leido = Titulo.hay
    MENU3.corona = false
    if not Titulo.hay then MENU3.barra = "EL ARBOL GIGANTE TE ESPERA, RAMI"; return end
    local ok, d = pcall(function()
        local f = love.filesystem.load("partida.lua")
        setfenv(f, {})
        return f()
    end)
    if not (ok and type(d) == "table") then d = {} end
    local dm = love.filesystem.read("doomsday.txt") or ""
    local a, _, c, co = dm:match("^(%d+);(%-?%d+);?(%d*);?(%d*)")
    MENU3.corona = co == "1"
    MENU3.barra = "MISION " .. floor(tonumber(d.mision) or 1) .. " DE " .. #MISIONES .. "   HONDO " .. floor(tonumber(d.maxProf) or 0) .. " M   DOOMSDAY " .. (tonumber(a) or 0) .. "   REYES " .. (tonumber(c) or 0)
end
-- un panel con borde (menu)
function MENU3.panel(x, y, w, h, fondo, borde, a)
    lg.setColor(fondo[1], fondo[2], fondo[3], a or 0.95); lg.rectangle("fill", x, y, w, h)
    color(borde); lg.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1)
end
-- un botoncito con su letra (menu)
function MENU3.chip(letra, x, y)
    local w = textoAncho(letra) + 4
    color(C.amarillo); lg.rectangle("fill", x, y, w, 9)
    texto(letra, x + 2, y + 2, 1, C.negro)
    return w
end
-- la ayuda de botones, centrada (menu)
function MENU3.ayuda(lista, y)
    local tot = 0
    for i = 1, #lista do tot = tot + textoAncho(lista[i][1]) + 4 + 3 + textoAncho(lista[i][2]) + (i < #lista and 10 or 0) end
    local x = floor((W - tot) / 2)
    lg.setColor(0, 0, 0, 0.45); lg.rectangle("fill", x - 4, y - 2, tot + 8, 13)
    for i = 1, #lista do
        x = x + MENU3.chip(lista[i][1], x, y) + 3
        texto(lista[i][2], x, y + 2, 1, C.blanco)
        x = x + textoAncho(lista[i][2]) + 10
    end
end
-- una opcion en su panel (menu)
function MENU3.opcion(t, letra, y, sel, rojo, w)
    w = w or 156
    local x = floor((W - w) / 2)
    MENU3.panel(x, y, w, 14, sel and MENU3.SEL or MENU3.OSC, sel and (rojo and C.rojo or C.amarillo) or MENU3.CAFE, 0.95)
    MENU3.chip(letra, x + 4, y + 3)
    textoCentroEn(t, x + w / 2 + 4, y + 5, 1, sel and (rojo and C.rojo or C.amarillo) or C.crema)
    if sel then
        local b = floor(tiempo * 4) % 2
        texto(">", x - 8 + b, y + 5, 1, C.amarillo); texto("<", x + w + 5 - b, y + 5, 1, C.amarillo)
    end
end
-- Rami (el mismo explorador del juego): x, y = esquina de arriba; d = 1 derecha, -1 izquierda   (menu)
function MENU3.rami(x, y, d, paso)
    lg.setColor(0.25, 0.22, 0.2)
    lg.rectangle("fill", x + 1, y + 13 + (paso == 1 and -1 or 0), 2, 4 - (paso == 1 and -1 or 0))
    lg.rectangle("fill", x + 4, y + 13 + (paso == 0 and -1 or 0), 2, 4 - (paso == 0 and -1 or 0))
    lg.setColor(0.25, 0.4, 0.75); lg.rectangle("fill", x, y + 11, 7, 3)
    lg.setColor(0.3, 0.7, 0.35); lg.rectangle("fill", x, y + 6, 7, 6)
    lg.setColor(0.2, 0.5, 0.25); lg.rectangle("fill", x, y + 10, 7, 1)
    lg.setColor(0.95, 0.75, 0.6); lg.rectangle("fill", x + (d > 0 and 5 or 1), y + 8, 1, 3)
    lg.rectangle("fill", x, y + 1, 7, 5)
    lg.setColor(0.35, 0.2, 0.1); lg.rectangle("fill", x - 1, y, 8, 2); lg.rectangle("fill", x + (d > 0 and -1 or 6), y + 1, 2, 3)
    lg.setColor(0.1, 0.1, 0.15); lg.rectangle("fill", x + (d > 0 and 4 or 2), y + 3, 1, 1)
    lg.setColor(0.3, 0.3, 0.35); lg.rectangle("fill", x, y + 1, 7, 1)
    lg.setColor(1, 0.95, 0.5); lg.rectangle("fill", x + (d > 0 and 5 or 1), y, 2, 2)
    if MENU3.corona then
        lg.setColor(1, 0.8, 0.2); lg.rectangle("fill", x, y - 2, 7, 2)
        lg.rectangle("fill", x, y - 4, 1, 2); lg.rectangle("fill", x + 3, y - 5, 1, 3); lg.rectangle("fill", x + 6, y - 4, 1, 2)
    end
    -- el pico al hombro
    lg.setColor(0.55, 0.36, 0.2); lg.rectangle("fill", x + 3 - d * 3, y + 3, 1, 8)
    lg.setColor(0.75, 0.75, 0.8); lg.rectangle("fill", x + 1 - d * 3, y + 2, 5, 2)
end

-- el titulo nuevo (menu)
-- function Titulo.dibujarCaja() ... (antes: el de arriba y el cartel de la VERSION 5)
function Titulo.dibujarCaja()
    if MENU3.leido ~= Titulo.hay then MENU3.leer() end
    -- el sol que late y una nube que pasa
    lg.setColor(1, 0.9, 0.35, 0.25); lg.circle("fill", 284, 98, 13 + sin(tiempo * 2) * 1.5)
    lg.setColor(1, 0.88, 0.3); lg.circle("fill", 284, 98, 9)
    local nx = (tiempo * 6) % 380 - 40
    lg.setColor(1, 1, 1, 0.9); lg.rectangle("fill", nx, 112, 26, 6); lg.rectangle("fill", nx + 6, 108, 14, 5)
    -- las raices y las luzitas que brillan
    lg.setColor(0.62, 0.5, 0.32)
    for i = 0, 5 do
        local x = 160 + (i - 2.5) * 6
        for k = 0, 30 do lg.rectangle("fill", x + sin(k * 0.3 + i) * (k * 0.8) * ((i % 2) * 2 - 1), 172 + k * 2, 4, 3) end
    end
    for i = 1, #MENU3.LUZ do
        local p = MENU3.LUZ[i]
        lg.setColor(0.2, 0.9, 0.75, 0.55 + sin(tiempo * 3 + i) * 0.45); lg.rectangle("fill", p[1], p[2], 3, 2)
    end
    -- el arbol gigante (un poco mas abajo para que quepa el logo)
    lg.setColor(0.4, 0.26, 0.15); lg.rectangle("fill", 144, 94, 32, 76)
    lg.setColor(0.55, 0.36, 0.2); lg.rectangle("fill", 150, 94, 20, 76)
    lg.setColor(0.2, 0.12, 0.06); lg.rectangle("fill", 154, 148, 12, 20)
    lg.setColor(1, 0.85, 0.35, 0.8 + sin(tiempo * 5) * 0.2); lg.rectangle("fill", 157, 152, 6, 5)
    local mece = floor(sin(tiempo * 1.3) * 1.5)
    for i = 1, #MENU3.HOJAS do
        local h = MENU3.HOJAS[i]
        lg.setColor(h[1], h[2], h[3]); lg.circle("fill", h[4] + mece, h[5] + 18, h[6])
        lg.setColor(0.28, 0.65, 0.28); lg.circle("fill", h[4] - 6 + mece, h[5] + 12, h[6] * 0.7)
    end
    -- hojitas que caen (8 fijas)
    for i = 1, 8 do
        local y = 96 + (tiempo * 12 + i * 23) % 72
        lg.setColor(0.35 + (i % 3) * 0.1, 0.75, 0.3, 0.9)
        lg.rectangle("fill", floor(108 + i * 14 + sin(tiempo * 2 + i) * 5), floor(y), 2, 2)
    end
    -- Rami camina de un lado a otro
    local p = (tiempo * 16) % 140
    local d = p < 70 and 1 or -1
    local rx = p < 70 and (40 + p) or (180 - p)
    MENU3.rami(floor(rx), 151, d, floor(tiempo * 6) % 2)
    -- una babosa de lodo y una polilla sombra
    local bx = floor(236 + sin(tiempo * 0.6) * 16)
    local es = floor(sin(tiempo * 6) * 1.5)
    lg.setColor(0.55, 0.35, 0.8); lg.rectangle("fill", bx - es, 162, 12 + es * 2, 6)
    lg.setColor(0.7, 0.5, 0.95); lg.rectangle("fill", bx + 2, 160, 8, 3)
    lg.setColor(1, 1, 1); lg.rectangle("fill", bx + 2, 162, 2, 2); lg.rectangle("fill", bx + 7, 162, 2, 2)
    lg.setColor(0, 0, 0); lg.rectangle("fill", bx + 3, 163, 1, 1); lg.rectangle("fill", bx + 8, 163, 1, 1)
    local mx, my = floor(160 + cos(tiempo * 0.9) * 96), floor(124 + sin(tiempo * 1.8) * 12)
    local ala = floor(sin(tiempo * 18) * 2)
    lg.setColor(0.3, 0.26, 0.4); lg.rectangle("fill", mx - 4, my + 1 - ala, 5, 4); lg.rectangle("fill", mx + 4, my + 1 - ala, 5, 4)
    lg.setColor(0.45, 0.38, 0.55); lg.rectangle("fill", mx + 1, my + 1, 3, 6)
    lg.setColor(1, 0.9, 0.3); lg.rectangle("fill", mx + 1, my + 2, 1, 1); lg.rectangle("fill", mx + 3, my + 2, 1, 1)
    -- el logo (letras que suben y bajan, con sombra)
    MENU3.panel(44, 4, W - 88, 31, MENU3.OSC, MENU3.CAFE, 0.82)
    textoArcoiris("RAIZ PROFUNDA", 9, 4, true)
    lg.setColor(0, 0, 0, 0.55); lg.rectangle("fill", floor((W - textoAncho(MENU3.TXT_SUB)) / 2) - 5, 37, textoAncho(MENU3.TXT_SUB) + 10, 10)
    textoCentro(MENU3.TXT_SUB, 39, 1, C.crema)
    -- VERSION 5 (el cartelito rojo) y lo que trae
    local wa = textoAncho(MENU3.TXT_ACT) + 12
    local ya = 50 + floor(sin(tiempo * 3) * 1.5)
    MENU3.panel(floor(W / 2 - wa / 2), ya, wa, 11, {0.75, 0.1, 0.06}, {0.3, 0.55, 1}, 1)
    textoCentro(MENU3.TXT_ACT, ya + 3, 1, C.amarillo)
    lg.setColor(0, 0, 0, 0.5); lg.rectangle("fill", floor((W - textoAncho(MENU3.TXT_DOOM)) / 2) - 5, 64, textoAncho(MENU3.TXT_DOOM) + 10, 10)
    textoCentro(MENU3.TXT_DOOM, 66, 1, C.cian)
    -- las opciones (A y Y, como siempre)
    if Titulo.hay then
        MENU3.opcion("CONTINUAR", "A", 174, Titulo.confirmar <= 0)
        MENU3.opcion(Titulo.confirmar > 0 and "SEGURO? Y OTRA VEZ" or "MUNDO NUEVO", "Y", 190, Titulo.confirmar > 0, true)
    else
        MENU3.opcion("EMPEZAR", "A", 182, true)
    end
    -- la barra de progreso y la ayuda
    lg.setColor(0, 0, 0, 0.65); lg.rectangle("fill", 0, 207, W, 11)
    textoCentro(MENU3.barra, 210, 1, C.amarillo)
    MENU3.ayuda(Titulo.confirmar > 0 and MENU3.AY_BORRAR or (Titulo.hay and MENU3.AY_HAY or MENU3.AY_NUEVO), 221)
    textoCentro("UN JUEGO DE MAXIMOTO100", 234, 1, C.crema)
end

-- la pausa con paneles (menu); antes: tres renglones de texto
function MENU3.pausaCaja()
    Dib.panel(30, 24, W - 60, H - 48)
    textoArcoiris("PAUSA", 32, 3, true)
    local l = MENU3.AYUDA_PAUSA
    for i = 1, #l do textoCentro(l[i], 56 + (i - 1) * 11 + (i == #l and 4 or 0), 1, i == #l and C.gris or C.crema) end
    MENU3.opcion("SEGUIR JUGANDO", "A", 140, true, false, 190)
    MENU3.opcion("VER EL MAPA DEL MUNDO", "X", 158, false, false, 190)
    if S.martillo then MENU3.opcion(MENU3.FILA[S.fila and true or false], "Y", 176, false, false, 190) end
    textoCentro("START TAMBIEN SIGUE JUGANDO", 199, 1, C.gris)
end

-- =====================================================================
-- (idea de Maximo) MUSICA NUEVA DEL DOOMSDAY
--   Cuando llega el Doomsday la musica de siempre se apaga despacito y entra
--   una cancion epica (rapida, con tambores). Si baja el REY DEL FIN suena
--   otra mas fuerte, la del jefe. Al terminar regresa la musica de siempre.
--   Las dos canciones son originales y se arman aqui mismo con ondas:
--   se van armando poquito a poco en cada cuadro para no trabar el juego.
-- =====================================================================
DMus = {listas = false, base = nil, vol = 0, pistas = {}, SR = 22050, VOL = 0.8, POR_CUADRO = 2000}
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

function DMus.hz(m) return 440 * 2 ^ ((m - 69) / 12) end
function DMus.nueva(nombre, bpm, mel, bajos, fuerte)
    local paso = 60 / bpm / 2
    local n = floor(#mel * paso * DMus.SR)
    -- se calcula una vez cual nota suena en cada paso y desde cuando
    local nota, ini = {}, {}
    local ult, desde = 0, 0
    for k = 1, #mel do
        local m = mel[k]
        if m ~= -1 then ult = m; desde = k - 1 end
        nota[k] = ult; ini[k] = desde
    end
    local p = {nombre = nombre, paso = paso, n = n, i = 0, sd = love.sound.newSoundData(n, DMus.SR, 16, 1),
        nota = nota, ini = ini, bajos = bajos, fuerte = fuerte, largo = #mel}
    DMus.pistas[#DMus.pistas + 1] = p
    return p
end
function DMus.muestra(p, t)
    local paso = p.paso
    local k = floor(t / paso)
    if k >= p.largo then k = p.largo - 1 end
    local tt = t - k * paso
    local v = 0
    -- la melodia: onda de pulso + una voz mas grave para que suene gorda
    local m = p.nota[k + 1]
    if m > 0 then
        local f = DMus.hz(m)
        local dt = t - p.ini[k + 1] * paso
        local env = max(0.35, 1 - dt / (paso * 3))
        if dt < 0.01 then env = env * dt / 0.01 end
        local ph = (t * f) % 1
        v = v + ((ph < 0.3) and 1 or -1) * 0.055 * env
        local ph2 = (t * f * 0.5) % 1
        v = v + (abs(ph2 * 4 - 2) - 1) * 0.035 * env
    end
    -- el bajo: diente de sierra que salta de octava
    local r = p.bajos[floor(k / 8) % #p.bajos + 1]
    if k % 4 == 2 then r = r + 12 end
    local tb = p.fuerte and (tt % (paso / 2)) or tt
    local fb = DMus.hz(r)
    v = v + (((t * fb) % 1) * 2 - 1) * 0.05 * max(0, 1 - tb / paso * 0.9)
    -- tambores: bombo en cada tiempo, tarola en el 2 y el 4, platillito siempre
    if k % 2 == 0 and tt < 0.13 then
        v = v + sin(2 * math.pi * (150 * tt - 380 * tt * tt)) * (1 - tt / 0.13) * 0.13
    end
    if p.fuerte and k % 8 == 7 and tt < 0.1 then
        v = v + sin(2 * math.pi * (140 * tt - 350 * tt * tt)) * (1 - tt / 0.1) * 0.1
    end
    if k % 4 == 2 and tt < 0.11 then v = v + ruido() * (1 - tt / 0.11) * 0.065 end
    if tt < 0.025 then v = v + ruido() * (1 - tt / 0.025) * 0.022 end
    -- al empezar la cancion: un golpe de aviso
    if k == 0 and tt < 0.3 then v = v + ruido() * (1 - tt / 0.3) * 0.04 end
    return max(-1, min(1, v))
end
-- arma un pedacito de las canciones (las que falten)
function DMus.armar(cuantos)
    for _, p in ipairs(DMus.pistas) do
        if not p.src then
            local hasta = min(p.n - 1, p.i + cuantos - 1)
            local sd, sr = p.sd, DMus.SR
            for i = p.i, hasta do sd:setSample(i, DMus.muestra(p, i / sr)) end
            p.i = hasta + 1
            if p.i >= p.n then
                p.src = love.audio.newSource(p.sd, "static")
                p.src:setLooping(true); p.src:setVolume(0); p.vol = 0
            end
            return
        end
    end
    DMus.listas = true
end
DMus.doom = DMus.nueva("doom", 150, DMus.MEL_DOOM, DMus.BAJO_DOOM, false)
DMus.jefe = DMus.nueva("jefe", 172, DMus.MEL_JEFE, DMus.BAJO_JEFE, true)

-- cual cancion toca ahora
function DMus.quiere()
    if not Doom or not Doom.estado then return nil end
    if Doom.estado == "jefe" then return DMus.jefe end
    return DMus.doom
end
function DMus.update(dt)
    if not DMus.listas then
        -- si ya empezo el Doomsday, se arma mas rapido (sin congelar); mientras, sigue la musica normal
        DMus.armar(DMus.quiere() and 12000 or DMus.POR_CUADRO)
    end
    local q = DMus.quiere()
    if q and not q.src then q = nil end
    local m = Son.musica
    if m and not DMus.base then DMus.base = m:getVolume() end
    -- la musica de siempre baja cuando hay Doomsday y sube al terminar
    if m and DMus.base then
        local obj = q and 0 or DMus.base
        local vm = m:getVolume()
        if vm ~= obj then
            local d = dt * (q and 1.5 or 0.5)
            vm = (vm < obj) and min(obj, vm + d) or max(obj, vm - d)
            m:setVolume(vm)
        end
    end
    for _, p in ipairs(DMus.pistas) do
        if p.src then
            local obj = (p == q) and DMus.VOL or 0
            if p.vol ~= obj then
                local d = dt * ((p == q) and 1.2 or 0.8)
                p.vol = (p.vol < obj) and min(obj, p.vol + d) or max(obj, p.vol - d)
                p.src:setVolume(p.vol)
            end
            if p.vol > 0 and not p.src:isPlaying() then p.src:play() end
            if p.vol <= 0 and p.src:isPlaying() then p.src:stop() end
        end
    end
end
DMus._update = love.update
function love.update(dt)
    DMus._update(dt)
    DMus.update(min(dt, 0.1))
end
