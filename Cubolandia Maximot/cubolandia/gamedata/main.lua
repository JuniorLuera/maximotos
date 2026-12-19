-- =====================================================================
-- CUBOLANDIA MAXIMOT  -  juego original para MaximotOS (LOVE 11.5)
-- (idea de Maximo) islitas de cubos flotando entre nubes, en 3D visto en diagonal
-- =====================================================================
--   * QUITA bloques (B) y juntalos: tronco, piedra, tierra, hojas, arena,
--     cristal, oro y nube.
--   * PON bloques (A) para construir casas, torres, castillos y PUENTES.
--   * Abajo de tu isla no hay nada: solo cielo y nubes (no te puedes caer).
--   * El COFRE MAGICO (START) pide cosas: si se las das, aparece una ISLA NUEVA
--     (Isla del Bosque, Isla de Cristal, Isla Dorada) y al final la CORONA.
--   * El TALLER (START) hace tablas, ladrillos, vidrio y faroles.
-- Consola: cruceta camina (tocala rapido para solo voltear), A pone bloque,
--          B quita bloque, Y cava abajo de tus pies, X cambia de bloque,
--          L1/R1 gira la camara, START cofre/taller, SELECT menu rapido, SELECT+START salir
--          (pedido de Maximo) L2/R2 cambia la camara: 3RA PERSONA, 1RA PERSONA o DE ARRIBA;
--          el joystick derecho mueve la camara (en la PC: F cambia, I/J/K/L mueven)
-- PC:      flechas/WASD, Z = A, X = B, C = X, V = Y, Q/E = L1/R1, Enter = START,
--          F1 = menu rapido, F11 pantalla completa
-- RENDIMIENTO (la consola es lenta): todos los cubos van en UN SpriteBatch que solo
-- se vuelve a armar cuando cambia un bloque o giras la camara; los cubos tapados no
-- se dibujan; nada de shaders.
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
    negro = {0, 0, 0}, blanco = {1, 1, 1}, gris = {0.62, 0.66, 0.75}, oscuro = {0.12, 0.14, 0.22},
    rojo = {1, 0.35, 0.35}, naranja = {1, 0.62, 0.2}, amarillo = {1, 0.88, 0.3}, verde = {0.45, 0.95, 0.45},
    azul = {0.35, 0.6, 1}, cian = {0.45, 0.95, 1}, morado = {0.7, 0.45, 1}, crema = {1, 0.97, 0.88},
}
local ARCOIRIS = {{1, 0.4, 0.4}, {1, 0.7, 0.25}, {1, 0.9, 0.3}, {0.45, 0.95, 0.45}, {0.4, 0.75, 1}, {0.75, 0.5, 1}}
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
    s.quita  = generar(0.1, function(t, p) return ruido() * (1 - p) * 0.7 + cuadrada(260 - p * 120, t) * 0.3 end, 0.18)
    s.pica   = generar(0.04, function(t) return ruido() * 0.6 + cuadrada(320, t) * 0.4 end, 0.1)
    s.pone   = generar(0.08, function(t, p) return cuadrada(440 + p * 200, t) * 0.7 + ruido() * 0.15 end, 0.13)
    s.paso   = generar(0.03, function(t) return ruido() end, 0.04)
    s.menu   = generar(0.04, function(t) return cuadrada(760, t) end, 0.08)
    s.error  = generar(0.15, function(t) return cuadrada(140, t) end, 0.14)
    s.fabrica = generar(0.3, function(t) local n = {659, 784, 988}; return cuadrada(n[min(3, floor(t / 0.1) + 1)], t) end, 0.13)
    s.isla   = generar(1.2, function(t, p) local n = {523, 659, 784, 1047, 1319}; return cuadrada(n[min(5, floor(t / 0.16) + 1)], t) * 0.8 + sin(t * 900) * 0.2 end, 0.15)
    s.gira   = generar(0.12, function(t, p) return cuadrada(300 + p * 300, t) end, 0.07)
    s.corona = generar(2.0, function(t) local n = {523, 659, 784, 1047, 784, 1047, 1319, 1568}; return cuadrada(n[min(8, floor(t / 0.2) + 1)], t) end, 0.15)
    -- musica alegre de las nubes (original): onda cuadrada suave + bajo + campanitas
    local sr, bpm = 22050, 120
    local paso = 60 / bpm / 2
    local mel = {72, 0, 76, 79, 77, 76, 74, 0, 72, 74, 76, 72, 69, 0, 71, 72,
                 74, 0, 77, 81, 79, 77, 76, 0, 74, 76, 77, 74, 72, 0, 0, 0}
    local baj = {48, 48, 45, 45, 41, 41, 43, 43}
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
            v = (((t * f) % 1) < 0.25 and 1 or -1) * 0.035 * max(0, 1 - tt / paso * 0.7)
            v = v + sin(2 * math.pi * f * 2 * t) * 0.02 * max(0, 1 - tt / paso * 2)
        end
        local fb = hz(baj[floor(k / 4) % #baj + 1])
        v = v + (abs(((t * fb) % 1) * 4 - 2) - 1) * 0.07
        sd:setSample(i, v)
    end
    Son.musica = love.audio.newSource(sd, "static")
    Son.musica:setLooping(true)
    Son.musica:setVolume(0.75)
end
local function sonar(nombre)
    local s = Son.sfx[nombre]
    if not s then return end
    s:stop(); s:play()
end

-- =====================================================================
-- LOS BLOQUES
-- =====================================================================
local N, NZ = 80, 20            -- el mundo: 80 x 80 columnas, 20 de alto (ACTUALIZACION 4: antes 64, caben 25 islas)
local B = {
    {n = "PASTO", dur = 0.3, da = 2, top = {0.4, 0.82, 0.35}, lado = {0.55, 0.38, 0.22}, franja = {0.35, 0.72, 0.3}},
    {n = "TIERRA", dur = 0.3, top = {0.58, 0.4, 0.24}},
    {n = "PIEDRA", dur = 0.55, top = {0.6, 0.62, 0.68}},
    {n = "TRONCO", dur = 0.45, top = {0.8, 0.64, 0.4}, lado = {0.5, 0.33, 0.18}, aros = true},
    {n = "HOJAS", dur = 0.12, top = {0.3, 0.7, 0.32}, trans = true},
    {n = "ARENA", dur = 0.25, top = {0.95, 0.86, 0.58}},
    {n = "CRISTAL", dur = 0.65, top = {0.45, 0.95, 1}, brilla = true},
    {n = "ORO", dur = 0.7, top = {1, 0.82, 0.25}, brilla = true},
    {n = "TABLAS", dur = 0.4, top = {0.82, 0.6, 0.35}, tablas = true},
    {n = "LADRILLO", dur = 0.55, top = {0.78, 0.38, 0.3}, ladrillo = true},
    {n = "VIDRIO", dur = 0.15, top = {0.75, 0.92, 1}, trans = true, vidrio = true},
    {n = "FAROL", dur = 0.2, top = {1, 0.9, 0.45}, farol = true},
    {n = "COFRE MAGICO", dur = 999, top = {0.75, 0.45, 0.95}, cofre = true},
    {n = "NUBE", dur = 0.12, top = {0.97, 0.98, 1}},
    {n = "FLOR", dur = 0.05, top = {1, 0.45, 0.6}, trans = true, flor = true},
    -- (pedido de Maximo) mas contenido: bloques de las islas nuevas
    {n = "NIEVE", dur = 0.2, top = {0.95, 0.97, 1}, lado = {0.82, 0.88, 0.96}},
    {n = "HIELO", dur = 0.3, top = {0.65, 0.88, 1}, trans = true, vidrio = true},
    {n = "HONGO", dur = 0.2, top = {0.9, 0.2, 0.25}, puntos = true},
    {n = "TALLO", dur = 0.25, top = {0.95, 0.9, 0.78}, lado = {0.92, 0.85, 0.7}},
    {n = "BASALTO", dur = 0.6, top = {0.3, 0.29, 0.33}},
    {n = "MAGMA", dur = 0.5, top = {1, 0.45, 0.12}, brilla = true},
    {n = "ARCOIRIS", dur = 0.3, top = {1, 1, 1}, arcoiris = true},
    {n = "TESORO", dur = 0.5, top = {1, 0.78, 0.2}, lado = {0.6, 0.35, 0.15}, tesoro = true},
    -- (ACTUALIZACION 2) la cama: duermes en la noche y ahi apareces
    {n = "CAMA", dur = 0.3, top = {0.92, 0.3, 0.38}, lado = {0.95, 0.93, 0.86}, franja = {0.92, 0.3, 0.38}},
}
local ORDEN = {9, 2, 3, 4, 5, 6, 10, 11, 12, 24, 7, 8, 14, 15, 16, 17, 18, 19, 20, 21, 22}
local RECETAS = {
    {da = 9, cant = 4, pide = {{4, 1}}},
    {da = 10, cant = 2, pide = {{3, 2}}},
    {da = 11, cant = 2, pide = {{6, 2}}},
    {da = 12, cant = 2, pide = {{9, 1}, {7, 1}}},
    {da = 14, cant = 3, pide = {{8, 1}}},
    -- (pedido de Maximo) recetas nuevas
    {da = 17, cant = 2, pide = {{16, 4}}},
    {da = 12, cant = 4, pide = {{21, 1}, {11, 1}}},
    {da = 22, cant = 4, pide = {{15, 2}, {14, 2}}},
    {da = 10, cant = 4, pide = {{20, 2}}},
    -- (ACTUALIZACION 2) la cama
    {da = 24, cant = 1, pide = {{9, 4}, {15, 2}}},
}
local ISLAS = {
    {n = "ISLA PRADERA", cx = 24, cy = 24, r = 7.5, tipo = "pradera"},
    {n = "ISLA DEL BOSQUE", cx = 24, cy = 8, r = 5.6, tipo = "bosque"},
    {n = "ISLA DE CRISTAL", cx = 40, cy = 24, r = 5.6, tipo = "cristal"},
    {n = "ISLA DORADA", cx = 8, cy = 24, r = 5.6, tipo = "dorada"},
    -- (pedido de Maximo) MAS ISLAS
    {n = "ISLA NEVADA", cx = 24, cy = 40, r = 5.6, tipo = "nevada"},
    {n = "ISLA DE HONGOS", cx = 8, cy = 8, r = 5.6, tipo = "hongos"},
    {n = "ISLA VOLCAN", cx = 40, cy = 40, r = 5.8, tipo = "volcan"},
    {n = "ISLA ARCOIRIS", cx = 40, cy = 8, r = 5.4, tipo = "arcoiris"},
    {n = "ISLA DEL CASTILLO", cx = 8, cy = 40, r = 5.6, tipo = "castillo"},
    -- (ACTUALIZACION 2) 7 ISLAS NUEVAS
    {n = "ISLA DEL DESIERTO", cx = 56, cy = 24, r = 5.6, tipo = "desierto"},
    {n = "ISLA DE LA SELVA", cx = 40, cy = 56, r = 5.8, tipo = "selva"},
    {n = "ISLA DE NUBES", cx = 24, cy = 56, r = 5.4, tipo = "nubes"},
    {n = "ISLA DE HIELO", cx = 8, cy = 56, r = 5.6, tipo = "hielo"},
    {n = "ISLA DEL TESORO", cx = 56, cy = 8, r = 5.4, tipo = "tesoro"},
    {n = "ISLA DE LAS CUEVAS", cx = 56, cy = 40, r = 5.8, tipo = "cuevas"},
    {n = "ISLA GIGANTE", cx = 55, cy = 55, r = 6.6, tipo = "gigante"},
}
local COFRE = {
    {isla = 2, pide = {{4, 8}, {3, 10}}},
    {isla = 3, pide = {{9, 16}, {5, 10}}},
    {isla = 4, pide = {{7, 8}, {11, 6}}},
    {isla = 5, pide = {{3, 15}, {14, 6}}},
    {isla = 6, pide = {{16, 10}, {17, 4}}},
    {isla = 7, pide = {{18, 8}, {9, 20}}},
    {isla = 8, pide = {{20, 12}, {21, 4}}},
    {isla = 9, pide = {{22, 10}, {11, 6}}},
    {corona = true, pide = {{8, 10}, {10, 8}}},
    -- (ACTUALIZACION 2) despues de la corona salen mas islas
    {isla = 10, pide = {{6, 12}, {9, 20}}},
    {isla = 11, pide = {{4, 16}, {5, 12}}},
    {isla = 12, pide = {{14, 10}, {22, 6}}},
    {isla = 13, pide = {{16, 14}, {17, 8}}},
    {isla = 14, pide = {{6, 20}, {8, 8}}},
    {isla = 15, pide = {{3, 30}, {12, 6}}},
    {isla = 16, pide = {{7, 10}, {10, 20}}},
}

-- =====================================================================
-- EL MUNDO (voxeles)
-- =====================================================================
local Mundo = {v = {}, sucio = true, rot = 0}
local V = Mundo.v
local function vox(x, y, z)
    if x < 0 or y < 0 or z < 0 or x >= N or y >= N or z >= NZ then return 0 end
    return V[(z * N + y) * N + x + 1]
end
local function opaco(x, y, z)
    local id = vox(x, y, z)
    return id ~= 0 and not B[id].trans
end
function Mundo.poner(x, y, z, id)
    if x < 0 or y < 0 or z < 0 or x >= N or y >= N or z >= NZ then return end
    V[(z * N + y) * N + x + 1] = id
    Mundo.sucio = true
end
function Mundo.vaciar()
    for i = 1, N * N * NZ do V[i] = 0 end
end
-- de mundo (x, y) a la vista girada (u, v)
local function vista(x, y)
    local r = Mundo.rot
    if r == 0 then return x, y
    elseif r == 1 then return N - 1 - y, x
    elseif r == 2 then return N - 1 - x, N - 1 - y
    else return y, N - 1 - x end
end
-- una direccion de la vista (du, dv) a direccion del mundo (dx, dy)
local function dirMundo(du, dv)
    local r = Mundo.rot
    if r == 0 then return du, dv
    elseif r == 1 then return dv, -du
    elseif r == 2 then return -du, -dv
    else return -dv, du end
end
-- pantalla: cubo de 16x16, cada piso sube 8
local function proy(u, v, z) return (u - v) * 8, (u + v) * 4 - z * 8 end

-- genera una isla y regresa sus voxeles {x, y, z, id}
function Mundo.isla(i, semilla)
    local is = ISLAS[i]
    local rng = love.math.newRandomGenerator(semilla + i * 977)
    local nz = love.math.noise
    local o = rng:random() * 100
    local L = {}
    local top = {}
    local function pon(x, y, z, id) L[#L + 1] = {x, y, z, id} end
    local base = 6
    for y = floor(is.cy - is.r - 2), floor(is.cy + is.r + 2) do
        for x = floor(is.cx - is.r - 2), floor(is.cx + is.r + 2) do
            local dx, dy = x - is.cx, y - is.cy
            local d = sqrt(dx * dx + dy * dy) / (is.r * (0.85 + nz(x * 0.3 + o, y * 0.3) * 0.3))
            if d <= 1 and x >= 1 and y >= 1 and x < N - 1 and y < N - 1 then
                local alto = base + floor((1 - d * d) * 2.5 + nz(x * 0.2 + o, y * 0.2 + o) * 1.5)
                if is.tipo == "volcan" then alto = alto + floor((1 - d) * 5) end
                local fondo = base - floor((1 - d) * 6 + rng:random() * 1.5)
                top[y * N + x] = alto
                for z = fondo, alto do
                    local id
                    local prof = alto - z
                    if is.tipo == "cristal" then
                        id = prof <= 1 and 6 or 3
                        if prof >= 2 and rng:random() < 0.12 then id = 7 end
                    elseif is.tipo == "dorada" then
                        id = prof == 0 and 14 or (prof <= 1 and 2 or 3)
                        if prof >= 1 and rng:random() < 0.16 then id = 8 end
                    elseif is.tipo == "nevada" then
                        id = prof == 0 and 16 or (prof <= 1 and 2 or 3)
                        if prof >= 2 and rng:random() < 0.1 then id = 17 end
                    elseif is.tipo == "volcan" then
                        id = 20
                        if prof >= 2 and rng:random() < 0.1 then id = 21 end
                    elseif is.tipo == "arcoiris" then
                        id = prof == 0 and 22 or 14
                    elseif is.tipo == "hongos" then
                        id = prof == 0 and 1 or (prof <= 2 and 2 or 3)
                    elseif is.tipo == "desierto" or is.tipo == "tesoro" then
                        id = prof <= 2 and 6 or 3
                        if is.tipo == "tesoro" and prof >= 3 and rng:random() < 0.06 then id = 8 end
                    elseif is.tipo == "nubes" then
                        id = 14
                    elseif is.tipo == "hielo" then
                        id = prof == 0 and 17 or (prof <= 1 and 16 or 3)
                    elseif is.tipo == "cuevas" then
                        id = prof == 0 and 1 or (prof <= 1 and 2 or (rng:random() < 0.4 and 20 or 3))
                        if prof >= 2 and rng:random() < 0.06 then id = 7 end
                    else
                        id = prof == 0 and 1 or (prof <= 2 and 2 or 3)
                    end
                    pon(x, y, z, id)
                end
            end
        end
    end
    local function alto(x, y) return top[y * N + x] end
    local function arbol(x, y)
        local h = alto(x, y)
        if not h then return end
        local t = 4 + rng:random(0, 1)
        for z = h + 1, h + t do pon(x, y, z, 4) end
        -- copa chiquita para que se vea el tronco: rombo, cuadrito y cruz
        for yy = y - 2, y + 2 do
            for xx = x - 2, x + 2 do
                local d = abs(xx - x) + abs(yy - y)
                if d > 0 and d <= 2 then pon(xx, yy, h + t - 1, 5) end
                if d > 0 and abs(xx - x) <= 1 and abs(yy - y) <= 1 then pon(xx, yy, h + t, 5) end
                if d <= 1 then pon(xx, yy, h + t + 1, 5) end
            end
        end
    end
    local cand = {}
    for k in pairs(top) do cand[#cand + 1] = k end
    table.sort(cand)
    local function alAzar()
        local k = cand[rng:random(1, #cand)]
        return k % N, floor(k / N)
    end
    local usado = {}
    local function libre(x, y, r)
        for yy = y - r, y + r do for xx = x - r, x + r do if usado[yy * N + xx] then return false end end end
        return alto(x, y) and abs(x - is.cx) + abs(y - is.cy) < is.r - 1
    end
    local function marcar(x, y) usado[y * N + x] = true end
    marcar(is.cx, is.cy)
    if is.tipo == "pradera" or is.tipo == "bosque" then
        local n = is.tipo == "bosque" and 7 or 4
        for _ = 1, 80 do
            if n <= 0 then break end
            local x, y = alAzar()
            if libre(x, y, 2) then arbol(x, y); marcar(x, y); n = n - 1 end
        end
        for _ = 1, 10 do
            local x, y = alAzar()
            if libre(x, y, 0) then pon(x, y, alto(x, y) + 1, 15); marcar(x, y) end
        end
        if is.tipo == "pradera" then pon(is.cx, is.cy, alto(is.cx, is.cy) + 1, 13) end
    elseif is.tipo == "cristal" or is.tipo == "dorada" then
        local id = is.tipo == "cristal" and 7 or 8
        local n = 6
        for _ = 1, 80 do
            if n <= 0 then break end
            local x, y = alAzar()
            if libre(x, y, 1) then
                local h = alto(x, y)
                for z = h + 1, h + rng:random(1, 3) do pon(x, y, z, id) end
                marcar(x, y); n = n - 1
            end
        end
        if is.tipo == "dorada" then
            for _ = 1, 3 do
                local x, y = alAzar()
                if libre(x, y, 1) then arbol(x, y); marcar(x, y) end
            end
        end
    elseif is.tipo == "nevada" then
        -- pinos con nieve y picos de hielo
        local n = 5
        for _ = 1, 80 do
            if n <= 0 then break end
            local x, y = alAzar()
            if libre(x, y, 2) then
                local h = alto(x, y)
                for z = h + 1, h + 4 do pon(x, y, z, 4) end
                for z = h + 2, h + 5 do
                    local rr = (z <= h + 3) and 1 or 0
                    for yy = y - rr, y + rr do for xx = x - rr, x + rr do
                        if not (xx == x and yy == y and z <= h + 4) then pon(xx, yy, z, (z == h + 5 or rr == 0) and 16 or 5) end
                    end end
                end
                pon(x, y, h + 6, 16)
                marcar(x, y); n = n - 1
            end
        end
        for _ = 1, 4 do
            local x, y = alAzar()
            if libre(x, y, 1) then local h = alto(x, y); for z = h + 1, h + rng:random(2, 4) do pon(x, y, z, 17) end; marcar(x, y) end
        end
    elseif is.tipo == "hongos" then
        -- hongos gigantes: tallo y sombrero rojo con puntos
        local n = 5
        for _ = 1, 80 do
            if n <= 0 then break end
            local x, y = alAzar()
            if libre(x, y, 2) then
                local h = alto(x, y)
                local t = rng:random(3, 5)
                for z = h + 1, h + t do pon(x, y, z, 19) end
                for yy = y - 2, y + 2 do for xx = x - 2, x + 2 do
                    local dd = abs(xx - x) + abs(yy - y)
                    if dd <= 3 then pon(xx, yy, h + t + 1, 18) end
                    if dd <= 1 then pon(xx, yy, h + t + 2, 18) end
                end end
                marcar(x, y); n = n - 1
            end
        end
        for _ = 1, 8 do
            local x, y = alAzar()
            if libre(x, y, 0) then pon(x, y, alto(x, y) + 1, rng:random() < 0.5 and 18 or 15); marcar(x, y) end
        end
    elseif is.tipo == "volcan" then
        -- el crater con magma en medio
        local h = alto(is.cx, is.cy)
        for yy = is.cy - 1, is.cy + 1 do for xx = is.cx - 1, is.cx + 1 do
            if alto(xx, yy) then pon(xx, yy, alto(xx, yy), 21); pon(xx, yy, alto(xx, yy) - 1, 21) end
        end end
        for _ = 1, 6 do
            local x, y = alAzar()
            if libre(x, y, 0) then pon(x, y, alto(x, y), 21); marcar(x, y) end
        end
        if h then pon(is.cx, is.cy - 2, h + 1, 23) end
    elseif is.tipo == "arcoiris" then
        for _ = 1, 12 do
            local x, y = alAzar()
            if libre(x, y, 0) then pon(x, y, alto(x, y) + 1, 15); marcar(x, y) end
        end
        -- un arco de colores
        for k = -3, 3 do
            local z = alto(is.cx, is.cy) + 1 + floor(sqrt(max(0, 9 - k * k)) + 0.5)
            pon(is.cx + k, is.cy, z, 22)
        end
    elseif is.tipo == "castillo" then
        -- una torre de ladrillo vieja con un TESORO arriba
        local h = alto(is.cx, is.cy)
        if h then
            for z = h + 1, h + 6 do
                for yy = is.cy - 2, is.cy + 2 do for xx = is.cx - 2, is.cx + 2 do
                    local borde = abs(xx - is.cx) == 2 or abs(yy - is.cy) == 2
                    local puerta = (yy == is.cy + 2 and xx == is.cx and z <= h + 2)
                    local ventana = (z == h + 4 and (xx == is.cx or yy == is.cy))
                    if borde and not puerta and not ventana then pon(xx, yy, z, 10) end
                end end
            end
            -- escalera de caracol por dentro (6 escalones) y el techo con un hoyito para salir
            local ESC = {{-1, 1}, {-1, 0}, {-1, -1}, {0, -1}, {1, -1}, {1, 0}}
            for k, e in ipairs(ESC) do pon(is.cx + e[1], is.cy + e[2], h + k, 9) end
            for yy = is.cy - 2, is.cy + 2 do for xx = is.cx - 2, is.cx + 2 do
                if not (xx == is.cx + 1 and yy == is.cy) then pon(xx, yy, h + 7, 9) end
                if (abs(xx - is.cx) == 2 or abs(yy - is.cy) == 2) and (xx + yy) % 2 == 0 then pon(xx, yy, h + 8, 10) end
            end end
            pon(is.cx - 1, is.cy, h + 8, 23)
            pon(is.cx + 1, is.cy + 1, h + 1, 12)
        end
        for _ = 1, 3 do
            local x, y = alAzar()
            if libre(x, y, 2) then arbol(x, y); marcar(x, y) end
        end
    -- ===== (ACTUALIZACION 2) las islas nuevas =====
    elseif is.tipo == "selva" or is.tipo == "gigante" then
        local n = is.tipo == "selva" and 11 or 6
        for _ = 1, 120 do
            if n <= 0 then break end
            local x, y = alAzar()
            if libre(x, y, is.tipo == "selva" and 1 or 2) then arbol(x, y); marcar(x, y); n = n - 1 end
        end
        for _ = 1, 16 do
            local x, y = alAzar()
            if libre(x, y, 0) then pon(x, y, alto(x, y) + 1, rng:random() < 0.3 and 18 or 15); marcar(x, y) end
        end
        if is.tipo == "gigante" then
            -- unas ruinas de ladrillo con un tesoro
            local h = alto(is.cx, is.cy)
            if h then
                for k = -2, 2 do
                    for z = h + 1, h + (abs(k) == 2 and 3 or 1) do pon(is.cx + k, is.cy - 2, z, 10); pon(is.cx + k, is.cy + 2, z, 10) end
                end
                pon(is.cx, is.cy, h + 1, 23)
            end
        end
    elseif is.tipo == "desierto" then
        -- una piramide de arena con un tesoro adentro y columnas
        local h = alto(is.cx, is.cy)
        if h then
            for k = 0, 3 do
                for yy = is.cy - 3 + k, is.cy + 3 - k do for xx = is.cx - 3 + k, is.cx + 3 - k do pon(xx, yy, h + 1 + k, 6) end end
            end
            pon(is.cx, is.cy, h + 1, 23); pon(is.cx, is.cy + 3, h + 1, 0); pon(is.cx, is.cy + 2, h + 1, 0); pon(is.cx, is.cy + 1, h + 1, 0)
            pon(is.cx, is.cy + 3, h + 2, 0); pon(is.cx, is.cy + 2, h + 2, 0)
        end
        for _ = 1, 5 do
            local x, y = alAzar()
            if libre(x, y, 1) then local hh = alto(x, y); for z = hh + 1, hh + rng:random(2, 3) do pon(x, y, z, 5) end; marcar(x, y) end
        end
    elseif is.tipo == "nubes" then
        -- nubecitas que flotan arriba y flores
        for _ = 1, 5 do
            local x, y = alAzar()
            local h = alto(x, y)
            if h and h + 4 < NZ - 1 then
                for yy = y - 1, y + 1 do for xx = x - 1, x + 1 do pon(xx, yy, h + 4, 14) end end
                pon(x, y, h + 5, 14)
            end
        end
        for _ = 1, 10 do
            local x, y = alAzar()
            if libre(x, y, 0) then pon(x, y, alto(x, y) + 1, 15); marcar(x, y) end
        end
        local h = alto(is.cx, is.cy)
        if h then pon(is.cx, is.cy, h + 1, 22); pon(is.cx, is.cy, h + 2, 22) end
    elseif is.tipo == "hielo" then
        for _ = 1, 8 do
            local x, y = alAzar()
            if libre(x, y, 1) then local h = alto(x, y); for z = h + 1, h + rng:random(2, 5) do pon(x, y, z, 17) end; marcar(x, y) end
        end
    elseif is.tipo == "tesoro" then
        -- palmeras y 3 tesoros escondidos
        local n = 4
        for _ = 1, 80 do
            if n <= 0 then break end
            local x, y = alAzar()
            if libre(x, y, 2) then
                local h = alto(x, y)
                for z = h + 1, h + 4 do pon(x, y, z, 4) end
                for k = -2, 2 do pon(x + k, y, h + 5, 5); pon(x, y + k, h + 5, 5) end
                pon(x, y, h + 6, 5)
                marcar(x, y); n = n - 1
            end
        end
        for _ = 1, 3 do
            local x, y = alAzar()
            if libre(x, y, 0) then pon(x, y, alto(x, y) + 1, 23); marcar(x, y) end
        end
    elseif is.tipo == "cuevas" then
        -- rocas de basalto con faroles viejos (la cueva grande se cava aparte)
        for _ = 1, 6 do
            local x, y = alAzar()
            if libre(x, y, 1) then local h = alto(x, y); for z = h + 1, h + rng:random(1, 3) do pon(x, y, z, 20) end; marcar(x, y) end
        end
        local h = alto(is.cx, is.cy)
        if h then pon(is.cx + 1, is.cy + 1, h + 1, 12) end
    end
    return L
end
function Mundo.meterIsla(i, semilla)
    for _, p in ipairs(Mundo.isla(i, semilla)) do Mundo.poner(p[1], p[2], p[3], p[4]) end
end
-- el piso mas alto debajo de z en la columna (x, y): regresa el nivel donde pararse, o nil
local function pararse(x, y, z)
    for zz = min(z, NZ) - 1, 0, -1 do
        if vox(x, y, zz) ~= 0 and B[vox(x, y, zz)].n ~= "FLOR" then return zz + 1 end
    end
    return nil
end
local function caminable(id) return id == 0 or id == 15 end

-- =====================================================================
-- DIBUJOS DE LOS CUBOS (hechos con codigo al empezar)
-- =====================================================================
local Arte = {quads = {}}
function Arte.crear()
    local nB = #B
    local d = love.image.newImageData(16 * nB, 16 * 2)
    local function hash(x, y, v) return ((x * 73 + y * 151 + v * 37) * 2654435761 % 1000) / 1000 end
    for id = 1, nB do
        local b = B[id]
        for v = 0, 1 do
            local ox, oy = (id - 1) * 16, v * 16
            for y = 0, 15 do
                for x = 0, 15 do
                    local px, py = x + 0.5, y + 0.5
                    local cara = nil
                    if abs(px - 8) / 8 + abs(py - 4) / 4 <= 1 then cara = "top"
                    elseif px < 8 and py >= 4 + px / 2 and py <= 12 + px / 2 then cara = "izq"
                    elseif px >= 8 and py >= 8 - (px - 8) / 2 and py <= 16 - (px - 8) / 2 then cara = "der" end
                    local r, g, bb, a = 0, 0, 0, 0
                    if cara then
                        local c = (cara == "top") and b.top or (b.lado or b.top)
                        local h = hash(x, y, v + id * 3)
                        local k = 1 + (h - 0.5) * 0.16
                        if cara == "izq" then k = k * 0.78 elseif cara == "der" then k = k * 0.62 end
                        r, g, bb, a = c[1] * k, c[2] * k, c[3] * k, 1
                        -- detalles de cada bloque
                        if b.franja and cara ~= "top" then
                            local yb = (cara == "izq") and (4 + px / 2) or (8 - (px - 8) / 2)
                            if py - yb < 2 + (h > 0.5 and 1 or 0) then r, g, bb = b.franja[1] * k, b.franja[2] * k, b.franja[3] * k end
                        end
                        if b.aros and cara == "top" then
                            local e = sqrt(((px - 8) / 2) ^ 2 + (py - 4) ^ 2)
                            if floor(e) % 2 == 0 then r, g, bb = r * 0.82, g * 0.82, bb * 0.82 end
                        end
                        if b.aros and cara ~= "top" and floor(x / 2) % 2 == 0 then r, g, bb = r * 0.85, g * 0.85, bb * 0.85 end
                        if b.tablas and floor((y + (cara == "der" and x / 2 or -x / 2)) / 3) % 2 == 0 then r, g, bb = r * 0.85, g * 0.85, bb * 0.85 end
                        if b.ladrillo and cara ~= "top" then
                            local yy = y - ((cara == "izq") and floor(x / 2) or -floor((x - 8) / 2))
                            if yy % 4 == 0 or (x + floor(yy / 4) * 3) % 6 == 0 then r, g, bb = 0.8, 0.75, 0.68 end
                        end
                        if b.trans and not b.vidrio and not b.flor and h < 0.16 then a = 0 end
                        if b.trans and not b.vidrio and not b.flor and h > 0.75 then r, g, bb = r * 1.25, g * 1.25, bb * 1.15 end
                        if b.vidrio then a = 0.45; if (x + y) % 7 == 0 then r, g, bb, a = 1, 1, 1, 0.9 end end
                        if b.brilla and h > 0.82 then r, g, bb = 1, 1, 1 end
                        if b.puntos and cara == "top" and h > 0.8 then r, g, bb = 1, 1, 1 end
                        if b.puntos and cara ~= "top" then r, g, bb = 0.92 * k, 0.85 * k, 0.72 * k end
                        if b.arcoiris then
                            local c2 = ARCOIRIS[floor((x + y) / 3) % 6 + 1]
                            local kk = (cara == "izq") and 0.8 or ((cara == "der") and 0.66 or 1)
                            r, g, bb = c2[1] * kk, c2[2] * kk, c2[3] * kk
                        end
                        if b.tesoro and ((cara ~= "top" and (x % 5 == 2)) or (cara == "top" and abs(px - 8) < 1)) then r, g, bb = 1, 0.9, 0.4 end
                        if b.farol then
                            if cara ~= "top" and ((x % 8) < 2 or y > 13) then r, g, bb = 0.35, 0.22, 0.1 end
                        end
                        if b.cofre then
                            if cara ~= "top" and abs(y - 10 - ((cara == "izq") and px / 4 or -(px - 8) / 4)) < 1 then r, g, bb = 1, 0.85, 0.3 end
                            if cara == "top" and (abs(px - 8) < 1 or abs(py - 4) < 0.6) then r, g, bb = 1, 0.85, 0.3 end
                        end
                        if b.flor then
                            -- una florecita en vez de un cubo
                            a = 0
                            local cx, cy = 8, 6
                            if abs(px - cx) < 0.6 and py > cy and py < 12 then r, g, bb, a = 0.3, 0.7, 0.3, 1 end
                            if abs(px - cx) + abs(py - cy) < 3 then r, g, bb, a = b.top[1], b.top[2] - v * 0.2, b.top[3] + v * 0.3, 1 end
                            if abs(px - cx) + abs(py - cy) < 1.1 then r, g, bb, a = 1, 0.95, 0.4, 1 end
                        end
                        -- borde oscurito para que se vea cada cubo
                        local borde = (cara == "top" and abs(px - 8) / 8 + abs(py - 4) / 4 > 0.86)
                            or (cara ~= "top" and (x == 0 or x == 15 or abs(px - 8) < 0.6 or py > ((cara == "izq") and (12 + px / 2) or (16 - (px - 8) / 2)) - 1))
                        if borde and not b.flor and a > 0 then r, g, bb = r * 0.75, g * 0.75, bb * 0.75 end
                    end
                    d:setPixel(ox + x, oy + y, min(1, r), min(1, g), min(1, bb), a)
                end
            end
        end
    end
    Arte.img = lg.newImage(d)
    Arte.img:setFilter("nearest", "nearest")
    for id = 1, nB do
        Arte.quads[id] = {lg.newQuad((id - 1) * 16, 0, 16, 16, d:getDimensions()), lg.newQuad((id - 1) * 16, 16, 16, 16, d:getDimensions())}
    end
    Arte.batch = lg.newSpriteBatch(Arte.img, 6000, "static")
    Arte.cap = 6000
    Arte.cubetas = {}
end
local function icono(id, x, y, esc)
    lg.setColor(1, 1, 1, 1)
    lg.draw(Arte.img, Arte.quads[id][1], x, y, 0, esc or 1, esc or 1)
end

-- arma el SpriteBatch: solo los cubos que se pueden ver, en orden de atras para adelante
function Mundo.armar()
    local t0 = love.timer.getTime()
    local cub = Arte.cubetas
    local maxS = 2 * N + NZ
    for s = 0, maxS do local c = cub[s]; if c then for k = #c, 1, -1 do c[k] = nil end else cub[s] = {} end end
    local q = Arte.quads
    local cuenta = 0
    for y = 0, N - 1 do
        for x = 0, N - 1 do
            local u, v = vista(x, y)
            -- las caras que ve la camara son +u y +v: busca esos vecinos en el mundo
            local ax, ay = dirMundo(1, 0)
            local bx, by = dirMundo(0, 1)
            local base = (y * N + x) + 1
            for z = 0, NZ - 1 do
                local id = V[z * N * N + base]
                if id ~= 0 then
                    if not (opaco(x, y, z + 1) and opaco(x + ax, y + ay, z) and opaco(x + bx, y + by, z)) then
                        local s = u + v + z
                        local c = cub[s]
                        local sx, sy = proy(u, v, z)
                        c[#c + 1] = q[id][((x * 7 + y * 13 + z * 3) % 2) + 1]
                        c[#c + 1] = sx
                        c[#c + 1] = sy
                        cuenta = cuenta + 1
                    end
                end
            end
        end
    end
    local b = Arte.batch
    if cuenta > Arte.cap then
        Arte.cap = cuenta + 2000
        Arte.batch = lg.newSpriteBatch(Arte.img, Arte.cap, "static")
        b = Arte.batch
    end
    b:clear()
    for s = 0, maxS do
        local c = cub[s]
        for k = 1, #c, 3 do b:add(c[k], c[k + 1], c[k + 2]) end
    end
    Mundo.cuenta = cuenta
    Mundo.sucio = false
    Mundo.msArmar = (love.timer.getTime() - t0) * 1000
end

-- =====================================================================
-- CONTROLES
-- =====================================================================

-- =====================================================================
-- CONTROLES (se leen en cada cuadro: el control y el teclado juntos)
-- =====================================================================
local IN = {act = {}, ant = {}, pres = {}, t = {}, ultimo = 0}
local TECLAS = {izq = {"left", "a"}, der = {"right", "d"}, arriba = {"up", "w"}, abajo = {"down", "s"},
    a = {"z", "space"}, b = {"x"}, x = {"c"}, y = {"v"}, l1 = {"q"}, r1 = {"e"}, start = {"return", "kpenter"}, cam = {"f"}}
local BOTONES = {izq = "dpleft", der = "dpright", arriba = "dpup", abajo = "dpdown", a = "a", b = "b", x = "x", y = "y",
    l1 = "leftshoulder", r1 = "rightshoulder", start = "start", cam = "rightstick"}
function IN.leer(dt)
    local ahora = love.timer.getTime()
    local salto = ahora - IN.ultimo > 0.2      -- el juego estuvo en pausa (menu rapido): no cuenta lo que estaba apretado
    IN.ultimo = ahora
    local js = love.joystick.getJoysticks()
    local ax, ay = 0, 0
    local rx, ry, gat = 0, 0, false
    if love.keyboard.isDown("j") then rx = -1 elseif love.keyboard.isDown("l") then rx = 1 end
    if love.keyboard.isDown("i") then ry = -1 elseif love.keyboard.isDown("k") then ry = 1 end
    for _, j in ipairs(js) do
        if j:isGamepad() then
            if j:isGamepadDown("back") and j:isGamepadDown("start") then IN.salir = true end
            local a1, a2 = j:getGamepadAxis("leftx"), j:getGamepadAxis("lefty")
            if abs(a1) > abs(ax) then ax = a1 end
            if abs(a2) > abs(ay) then ay = a2 end
            -- (pedido de Maximo) joystick derecho mueve la camara; L2/R2 la cambian
            local b1, b2 = j:getGamepadAxis("rightx"), j:getGamepadAxis("righty")
            if abs(b1) > abs(rx) then rx = b1 end
            if abs(b2) > abs(ry) then ry = b2 end
            if j:getGamepadAxis("triggerleft") > 0.5 or j:getGamepadAxis("triggerright") > 0.5 then gat = true end
        end
    end
    for id, ks in pairs(TECLAS) do
        local d = love.keyboard.isDown(unpack(ks))
        if not d then
            for _, j in ipairs(js) do
                if j:isGamepad() and j:isGamepadDown(BOTONES[id]) then d = true; break end
            end
        end
        if not d then
            if id == "izq" then d = ax < -0.5 elseif id == "der" then d = ax > 0.5
            elseif id == "arriba" then d = ay < -0.5 elseif id == "abajo" then d = ay > 0.5
            elseif id == "cam" then d = gat end
        end
        IN.ant[id] = IN.act[id]
        IN.act[id] = d
        IN.pres[id] = d and not IN.ant[id] and not salto
        if salto and d then IN.act[id] = d end
        IN.t[id] = d and ((IN.t[id] or 0) + dt) or 0
    end
    IN.rx, IN.ry = rx, ry
end
-- para los menus: se repite si lo dejas apretado
function IN.rep(id)
    if IN.pres[id] then return true end
    local t = IN.t[id] or 0
    return t > 0.35 and floor((t - 0.35) / 0.09) ~= floor((t - 0.35 - love.timer.getDelta()) / 0.09)
end


-- =====================================================================
-- EFECTOS
-- =====================================================================
local Fx = {parts = {}, aviso = nil, nubes = {}}
function Fx.chispas(x, y, c, n, vel)
    for _ = 1, n do
        local a = rnd() * math.pi * 2
        local v = (vel or 40) * (0.4 + rnd())
        Fx.parts[#Fx.parts + 1] = {x = x, y = y, vx = cos(a) * v, vy = sin(a) * v - 30, t = 0.35 + rnd() * 0.35, c = c}
    end
    while #Fx.parts > 120 do table.remove(Fx.parts, 1) end
end
function Fx.avisar(s, t, c) Fx.aviso = {s = s, t = t or 2.5, c = c or C.amarillo} end
function Fx.update(dt)
    for k = #Fx.parts, 1, -1 do
        local p = Fx.parts[k]
        p.t = p.t - dt
        if p.t <= 0 then table.remove(Fx.parts, k)
        else p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt; p.vy = p.vy + 200 * dt end
    end
    if Fx.aviso then Fx.aviso.t = Fx.aviso.t - dt; if Fx.aviso.t <= 0 then Fx.aviso = nil end end
end
for i = 1, 9 do Fx.nubes[i] = {x = rnd(0, 400), y = rnd(0, 260), w = rnd(30, 70), v = 2 + rnd() * 5, capa = i % 3} end

-- =====================================================================
-- LA PARTIDA
-- =====================================================================
local Partida = {}
local P = {x = 24, y = 26, z = 8, dx = 0, dy = 1, mov = 0, de = nil}   -- el jugador
local Cam = {x = 0, y = 0}
function Partida.nueva()
    S = {inv = {}, sel = 9, cofre = 1, islas = 1, corona = false, jugado = 0, rot = 0, semilla = rnd(1, 999999)}
    Mundo.vaciar()
    Mundo.meterIsla(1, S.semilla)
    Mundo.rot = 0
    P.x, P.y = 24, 26
    P.z = pararse(P.x, P.y, NZ) or 9
    P.dx, P.dy, P.mov, P.de = 0, 1, 0, nil
    S.inv[9] = 6       -- unas tablas para empezar
    Mundo.sucio = true
end
local CH = {}
for i = 0, 40 do CH[i] = string.char(65 + i) end
function Partida.guardar()
    if not S then return end
    local t = {}
    for i = 1, N * N * NZ do t[i] = CH[V[i]] end
    local s = table.concat(t)
    local ok, comp = pcall(love.data.compress, "string", "zlib", s)
    love.filesystem.write("mundo.dat", ok and comp or s)
    local p = {"return {"}
    local function poner(k, v) p[#p + 1] = k .. "=" .. ((type(v) == "string") and string.format("%q", v) or tostring(v)) .. "," end
    for _, k in ipairs({"sel", "cofre", "islas", "corona", "jugado", "semilla"}) do poner(k, S[k]) end
    poner("rot", Mundo.rot); poner("x", P.x); poner("y", P.y); poner("z", P.z); poner("dx", P.dx); poner("dy", P.dy)
    poner("comp", ok)
    local inv = {}
    for k, v in pairs(S.inv) do if v > 0 then inv[#inv + 1] = k .. ":" .. v end end
    poner("inv", table.concat(inv, ";"))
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
    if #datos == 48 * 48 * NZ and N ~= 48 then
        -- (ACTUALIZACION 2) un mundo de antes era de 48 x 48: se acomoda igualito en el mundo grande
        for i = 1, N * N * NZ do V[i] = 0 end
        local k = 0
        for z = 0, NZ - 1 do for y = 0, 47 do for x = 0, 47 do
            k = k + 1
            local v = datos:byte(k) - 65
            if not B[v] then v = 0 end
            V[(z * N + y) * N + x + 1] = v
        end end end
    else
        if #datos ~= N * N * NZ then return false end
        for i = 1, N * N * NZ do
            local v = datos:byte(i) - 65
            if not B[v] then v = 0 end
            V[i] = v
        end
    end
    local function n(v, a, b, def) v = tonumber(v); if not v or v ~= v then return def end; return max(a, min(b, floor(v))) end
    S = {inv = {}}
    S.sel = n(d.sel, 1, #B, 9); S.cofre = n(d.cofre, 1, #COFRE + 1, 1); S.islas = n(d.islas, 1, #ISLAS, 1)
    S.corona = d.corona == true; S.jugado = tonumber(d.jugado) or 0; S.semilla = n(d.semilla, 1, 999999, 1)
    for k, v in tostring(d.inv or ""):gmatch("(%d+):(%d+)") do
        k = tonumber(k); if B[k] then S.inv[k] = n(v, 0, 99999, 0) end
    end
    Mundo.rot = n(d.rot, 0, 3, 0)
    P.x, P.y, P.z = n(d.x, 0, N - 1, 24), n(d.y, 0, N - 1, 26), n(d.z, 1, NZ - 1, 8)
    P.dx, P.dy = n(d.dx, -1, 1, 0), n(d.dy, -1, 1, 1)
    if P.dx == 0 and P.dy == 0 then P.dy = 1 end
    P.mov, P.de = 0, nil
    -- si quedo en el aire o adentro de un bloque, lo pone encima
    if not caminable(vox(P.x, P.y, P.z)) or not pararse(P.x, P.y, P.z) then
        P.z = pararse(P.x, P.y, NZ) or 9
    end
    Mundo.sucio = true
    return true
end

-- =====================================================================
-- INVENTARIO
-- =====================================================================
local Inv = {}
function Inv.dar(id, n) S.inv[id] = (S.inv[id] or 0) + n end
function Inv.hay(id) return S.inv[id] or 0 end
function Inv.quitar(id, n) S.inv[id] = max(0, (S.inv[id] or 0) - n) end
function Inv.lista()
    local l = {}
    for _, id in ipairs(ORDEN) do if Inv.hay(id) > 0 then l[#l + 1] = id end end
    return l
end
function Inv.cambiar(d)
    local l = Inv.lista()
    if #l == 0 then return end
    local k = 1
    for i, id in ipairs(l) do if id == S.sel then k = i end end
    if Inv.hay(S.sel) <= 0 then k = d > 0 and 0 or 1 end
    k = (k - 1 + d) % #l + 1
    S.sel = l[k]
    sonar("menu")
end

-- =====================================================================
-- EL JUGADOR
-- =====================================================================
local DIRS = {arriba = {0, -1}, der = {1, 0}, abajo = {0, 1}, izq = {-1, 0}}   -- en la vista
P.quitar = nil
function P.frente() return P.x + P.dx, P.y + P.dy end
-- que bloque quitaria B
function P.objetivoQuitar()
    local fx, fy = P.frente()
    for _, z in ipairs({P.z, P.z + 1, P.z - 1}) do
        local id = vox(fx, fy, z)
        if id ~= 0 then return fx, fy, z end
    end
    return nil
end
-- donde pondria A
function P.objetivoPoner()
    local fx, fy = P.frente()
    if fx < 0 or fy < 0 or fx >= N or fy >= N then return nil end
    for _, z in ipairs({P.z - 1, P.z, P.z + 1}) do
        if z >= 0 and z < NZ and caminable(vox(fx, fy, z)) then
            if z == P.z - 1 or vox(fx, fy, z - 1) ~= 0 or z == P.z then return fx, fy, z end
        end
    end
    return nil
end
function P.intentar(dx, dy)
    local nx, ny = P.x + dx, P.y + dy
    if nx < 0 or ny < 0 or nx >= N or ny >= N then return false end
    local z = P.z
    if caminable(vox(nx, ny, z)) then
        local pz = pararse(nx, ny, z + 1)
        if not pz then return false end            -- vacio: no te caes de la isla
        if z - pz > 6 then return false end        -- muy alto para saltar
        P.de = {P.x, P.y, P.z}
        P.x, P.y, P.z = nx, ny, pz
    elseif caminable(vox(nx, ny, z + 1)) and caminable(vox(P.x, P.y, z + 1)) then
        P.de = {P.x, P.y, P.z}
        P.x, P.y, P.z = nx, ny, z + 1               -- sube un escalon
    else
        return false
    end
    P.mov = 0.15
    sonar("paso")
    return true
end
function P.caer()
    local pz = pararse(P.x, P.y, P.z)
    if pz and pz < P.z then
        P.de = {P.x, P.y, P.z}
        P.z = pz; P.mov = 0.15
    end
end
-- (pedido de Maximo) el TESORO del castillo y del volcan da premios
local PREMIOS = {{8, 4}, {7, 4}, {22, 6}, {21, 3}, {11, 6}, {12, 3}, {16, 6}, {18, 4}}
function P.romper(x, y, z)
    local id = vox(x, y, z)
    local b = B[id]
    Mundo.poner(x, y, z, 0)
    local da = b.da or id
    if b.tesoro then
        local txt = {}
        for _ = 1, 3 do
            local pr = PREMIOS[rnd(1, #PREMIOS)]
            Inv.dar(pr[1], pr[2]); txt[#txt + 1] = pr[2] .. " " .. B[pr[1]].n
        end
        Fx.avisar("TESORO! " .. table.concat(txt, ", "), 4, C.amarillo)
        sonar("isla")
    else
        Inv.dar(da, 1)
    end
    local u, v = vista(x, y)
    local sx, sy = proy(u, v, z)
    Fx.chispas(sx + 8, sy + 6, b.top, 8, 45)
    sonar("quita")
    P.quitar = nil
    -- si quitaste el piso, bajas
    P.caer()
end
function P.update(dt)
    if P.mov > 0 then P.mov = max(0, P.mov - dt) end
    -- caminar
    local d = nil
    for k, dd in pairs(DIRS) do if IN.act[k] then d = d or {k, dd} end end
    for k, dd in pairs(DIRS) do if IN.pres[k] then d = {k, dd} end end
    -- 1RA PERSONA: arriba camina, izquierda/derecha voltean, abajo da la vuelta
    if d and V3.activo() and V3.modo == 2 and d[1] ~= "arriba" then
        if IN.pres[d[1]] then
            if d[1] == "der" then P.dx, P.dy = -P.dy, P.dx
            elseif d[1] == "izq" then P.dx, P.dy = P.dy, -P.dx
            else P.dx, P.dy = -P.dx, -P.dy end
            V3.teclaDir = {}
            V3.mirar(math.atan2(P.dy, P.dx))
        end
        d = nil
    end
    if d then
        local wx, wy = V3.dir(d[1], d[2][1], d[2][2])
        if IN.pres[d[1]] and (wx ~= P.dx or wy ~= P.dy) then
            P.dx, P.dy = wx, wy
            P.giro = 0.14            -- toque rapido: solo voltea
        elseif P.mov <= 0 then
            P.giro = (P.giro or 0) - dt
            if P.giro <= 0 then
                P.dx, P.dy = wx, wy
                P.intentar(wx, wy)
            end
        end
    else
        P.giro = 0
    end
    -- quitar bloque (B) o cavar abajo (Y)
    local tx, ty, tz
    if IN.act.y then
        if vox(P.x, P.y, P.z - 1) ~= 0 then
            local hay = false
            for z = P.z - 2, 0, -1 do if vox(P.x, P.y, z) ~= 0 then hay = true; break end end
            if hay then tx, ty, tz = P.x, P.y, P.z - 1
            elseif IN.pres.y then Fx.avisar("NO ROMPAS EL FONDO DE LA ISLA!", 1.5, C.rojo); sonar("error") end
        end
    elseif IN.act.b or IN.act.r1 then
        tx, ty, tz = P.objetivoQuitar()
    end
    if tx and P.mov <= 0 then
        local id = vox(tx, ty, tz)
        if B[id].cofre then
            if IN.pres.b then Fx.avisar("EL COFRE MAGICO NO SE QUITA: ABRELO CON START", 2) end
        else
            if not P.quitar or P.quitar.x ~= tx or P.quitar.y ~= ty or P.quitar.z ~= tz then
                P.quitar = {x = tx, y = ty, z = tz, p = 0, s = 0}
            end
            local q = P.quitar
            q.p = q.p + dt / B[id].dur * (Herr and Herr.vel(id) or 1)   -- (picos y hachas) mas rapido, o 0 si no se puede con la mano
            q.s = q.s - dt
            if q.s <= 0 then q.s = 0.15; sonar("pica") end
            if q.p >= 1 then P.romper(tx, ty, tz) end
        end
    else
        P.quitar = nil
    end
    -- poner bloque (A), se repite si lo dejas apretado
    P.poneT = max(0, (P.poneT or 0) - dt)
    if (IN.act.a or IN.act.l1) and (IN.pres.a or IN.pres.l1 or P.poneT <= 0) and P.mov <= 0 then
        if Inv.hay(S.sel) <= 0 then
            local l = Inv.lista()
            if #l > 0 then S.sel = l[1] end
        end
        if Inv.hay(S.sel) <= 0 then
            if IN.pres.a or IN.pres.l1 then Fx.avisar("NO TIENES BLOQUES: QUITA ALGUNOS CON B O R1", 2); sonar("error") end
        else
            local x, y, z = P.objetivoPoner()
            if x then
                Mundo.poner(x, y, z, S.sel)
                Inv.quitar(S.sel, 1)
                local u, v = vista(x, y)
                local sx, sy = proy(u, v, z)
                Fx.chispas(sx + 8, sy + 4, C.blanco, 4, 25)
                sonar("pone")
            elseif IN.pres.a or IN.pres.l1 then sonar("error") end
        end
        P.poneT = 0.22
    end
    if IN.pres.x then Inv.cambiar(1) end
end
-- donde se dibuja el jugador (con el paso suavecito)
function P.pantalla()
    local u, v = vista(P.x, P.y)
    local z = P.z
    if P.de and P.mov > 0 then
        local k = P.mov / 0.15
        local u0, v0 = vista(P.de[1], P.de[2])
        u, v = u + (u0 - u) * k, v + (v0 - v) * k
        z = z + (P.de[3] - z) * k
        if P.de[3] < P.z or P.de[3] > P.z then z = z + sin((1 - k) * math.pi) * 0.4 end
    end
    local sx, sy = proy(u, v, z)
    return sx + 8, sy + 4, u, v, z
end

-- =====================================================================
-- COFRE MAGICO Y TALLER (menu de START)
-- =====================================================================
local Menu = {tab = 1, sel = 1}
local TABS = {"COFRE MAGICO", "TALLER", "AYUDA"}
function Menu.puedeCofre()
    local m = COFRE[S.cofre]
    if not m then return false end
    for _, p in ipairs(m.pide) do if Inv.hay(p[1]) < p[2] then return false end end
    return true
end
function Menu.entregar()
    local m = COFRE[S.cofre]
    if not m then return end
    if not Menu.puedeCofre() then Fx.avisar("TODAVIA TE FALTAN COSAS", 1.5, C.rojo); sonar("error"); return end
    for _, p in ipairs(m.pide) do Inv.quitar(p[1], p[2]) end
    S.cofre = S.cofre + 1
    S.estado = "juego"
    if m.isla then
        S.islas = max(S.islas, m.isla)
        Mundo.meterIsla(m.isla, S.semilla)
        local is = ISLAS[m.isla]
        Cam.foco = {x = is.cx, y = is.cy, t = 3}
        if V3 and V3.activo() then V3.mirar(math.atan2(is.cy - P.y, is.cx - P.x)); V3.pitch = 0.55 end
        Fx.avisar("APARECIO LA " .. is.n .. "! HAZ UN PUENTE (A)", 5, C.verde)
        sonar("isla")
    elseif m.corona then
        S.corona = true
        S.fiesta = 6
        Fx.avisar("ERES EL REY DE CUBOLANDIA! TIENES LA CORONA!", 6, C.amarillo)
        sonar("corona")
    end
end
function Menu.puede(r)
    for _, p in ipairs(r.pide) do if Inv.hay(p[1]) < p[2] then return false end end
    return true
end
function Menu.update()
    if IN.pres.l1 or IN.pres.izq then Menu.tab = (Menu.tab - 2) % #TABS + 1; Menu.sel = 1; sonar("menu") end
    if IN.pres.r1 or IN.pres.der then Menu.tab = Menu.tab % #TABS + 1; Menu.sel = 1; sonar("menu") end
    if Menu.tab == 2 then
        if IN.rep("arriba") then Menu.sel = (Menu.sel - 2) % #RECETAS + 1; sonar("menu") end
        if IN.rep("abajo") then Menu.sel = Menu.sel % #RECETAS + 1; sonar("menu") end
    end
    if IN.pres.a then
        if Menu.tab == 1 then Menu.entregar()
        elseif Menu.tab == 2 then
            local r = RECETAS[Menu.sel]
            if Menu.puede(r) then
                for _, p in ipairs(r.pide) do Inv.quitar(p[1], p[2]) end
                Inv.dar(r.da, r.cant)
                sonar("fabrica")
                Fx.avisar("HICISTE " .. r.cant .. " " .. B[r.da].n, 1.5, C.verde)
            else sonar("error"); Fx.avisar("TE FALTAN MATERIALES", 1.5, C.rojo) end
        end
    end
    if IN.pres.start or IN.pres.b then S.estado = "juego"; sonar("menu") end
end

-- =====================================================================
-- DIBUJAR
-- =====================================================================
local Dib = {}
function Dib.cielo()
    local fr = H / 12
    for i = 0, 11 do
        local k = i / 11
        lg.setColor(0.42 + k * 0.35, 0.7 + k * 0.2, 0.98 - k * 0.05)
        lg.rectangle("fill", 0, floor(i * fr), W, math.ceil(fr) + 1)
    end
    for _, n in ipairs(Fx.nubes) do
        local par = 0.15 + n.capa * 0.12
        local x = ((n.x + tiempo * n.v - Cam.x * par) % (W + 140)) - 70
        local y = ((n.y - Cam.y * par) % (H + 80)) - 40
        lg.setColor(1, 1, 1, 0.55 + n.capa * 0.12)
        lg.rectangle("fill", x, y, n.w, 8); lg.rectangle("fill", x + n.w * 0.2, y - 5, n.w * 0.5, 6)
    end
end
function Dib.marco(x, y, z, r, g, b, a)
    local u, v = vista(x, y)
    local sx, sy = proy(u, v, z)
    sx, sy = sx - floor(Cam.x), sy - floor(Cam.y)
    lg.setColor(r, g, b, a)
    lg.setLineWidth(1)
    lg.polygon("line", sx + 8, sy, sx + 16, sy + 4, sx + 8, sy + 8, sx, sy + 4)
    lg.line(sx, sy + 4, sx, sy + 12, sx + 8, sy + 16, sx + 16, sy + 12, sx + 16, sy + 4)
    lg.line(sx + 8, sy + 8, sx + 8, sy + 16)
end
function Dib.jugador(fantasma)
    local px, py = P.pantalla()
    local x, y = floor(px - Cam.x), floor(py - Cam.y)
    local a = fantasma and 0.4 or 1
    if not fantasma then lg.setColor(0, 0, 0, 0.25); lg.ellipse("fill", x, y, 5, 2) end
    -- mira para donde va
    local u0, v0 = vista(P.x, P.y)
    local u1, v1 = vista(P.x + P.dx, P.y + P.dy)
    local du, dv = u1 - u0, v1 - v0
    local lado = (du - dv) >= 0 and 1 or -1         -- derecha o izquierda en la pantalla
    local atras = (du + dv) < 0                     -- de espaldas
    local paso = (P.mov > 0) and (floor(P.mov * 40) % 2) or 0
    -- piernas
    lg.setColor(0.25, 0.3, 0.6, a)
    lg.rectangle("fill", x - 3, y - 4 - paso, 2, 4 + paso); lg.rectangle("fill", x + 1, y - 4 - (1 - paso), 2, 4 + (1 - paso))
    -- cuerpo (playera naranja)
    lg.setColor(1, 0.55, 0.2, a); lg.rectangle("fill", x - 4, y - 10, 8, 7)
    lg.setColor(0.95, 0.78, 0.62, a); lg.rectangle("fill", x - 5, y - 9, 1, 4); lg.rectangle("fill", x + 4, y - 9, 1, 4)
    -- cabeza
    lg.setColor(0.95, 0.78, 0.62, a); lg.rectangle("fill", x - 4, y - 17, 8, 7)
    lg.setColor(0.35, 0.22, 0.12, a); lg.rectangle("fill", x - 4, y - 17, 8, 2)
    if atras then lg.rectangle("fill", x - 4, y - 15, 8, 4)
    else
        lg.setColor(0.1, 0.1, 0.15, a)
        lg.rectangle("fill", x - 2 + lado, y - 14, 1, 2); lg.rectangle("fill", x + 1 + lado, y - 14, 1, 2)
    end
    -- gorrito de aviador azul (o la corona de Cubolandia)
    if S.corona then
        lg.setColor(1, 0.85, 0.25, a)
        lg.rectangle("fill", x - 4, y - 20, 8, 3)
        lg.rectangle("fill", x - 4, y - 22, 2, 2); lg.rectangle("fill", x - 1, y - 23, 2, 3); lg.rectangle("fill", x + 2, y - 22, 2, 2)
        lg.setColor(1, 0.3, 0.4, a); lg.rectangle("fill", x - 1, y - 19, 2, 1)
    else
        lg.setColor(0.3, 0.55, 0.95, a); lg.rectangle("fill", x - 5, y - 19, 10, 3)
        lg.setColor(0.85, 0.95, 1, a); lg.rectangle("fill", x - 3 + lado, y - 19, 3, 1)
    end
    return x, y
end
-- los cubos que estan enfrente del jugador se dibujan otra vez encima de el
function Dib.tapan()
    local _, _, pu, pv, pzf = P.pantalla()
    local pk = floor(pu + 0.5) + floor(pv + 0.5) + floor(pzf + 0.5)
    local px, py = proy(pu, pv, pzf)
    local hay = false
    local q = Arte.quads
    for z = floor(pzf), min(NZ - 1, floor(pzf) + 4) do
        for du = -1, 4 do
            for dv = -1, 4 do
                local u, v = floor(pu + 0.5) + du, floor(pv + 0.5) + dv
                if u + v + z > pk then
                    -- de la vista otra vez al mundo
                    local x, y
                    local r = Mundo.rot
                    if r == 0 then x, y = u, v elseif r == 1 then x, y = v, N - 1 - u
                    elseif r == 2 then x, y = N - 1 - u, N - 1 - v else x, y = N - 1 - v, u end
                    local id = vox(x, y, z)
                    if id ~= 0 and not B[id].flor then
                        local sx, sy = proy(u, v, z)
                        if sx < px + 13 and sx + 16 > px + 3 and sy < py + 10 and sy + 16 > py - 14 then
                            lg.setColor(1, 1, 1, 1)
                            lg.draw(Arte.img, q[id][((x * 7 + y * 13 + z * 3) % 2) + 1], sx - floor(Cam.x), sy - floor(Cam.y))
                            hay = true
                        end
                    end
                end
            end
        end
    end
    if hay then Dib.jugador(true) end
end
function Dib.efectos()
    for _, p in ipairs(Fx.parts) do
        color(p.c, min(1, p.t * 3))
        lg.rectangle("fill", floor(p.x - Cam.x), floor(p.y - Cam.y), 2, 2)
    end
end
function Dib.panel(x, y, w, h)
    lg.setColor(0.08, 0.1, 0.2, 0.97); lg.rectangle("fill", x, y, w, h)
    lg.setColor(0.55, 0.75, 1); lg.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1)
end
function Dib.hud()
    -- el bloque elegido
    lg.setColor(0, 0, 0, 0.45); lg.rectangle("fill", 3, 3, 96, 22)
    if Inv.hay(S.sel) > 0 then
        icono(S.sel, 5, 5, 1.2)
        texto(B[S.sel].n, 27, 7, 1, C.crema)
        texto("X" .. Inv.hay(S.sel) .. "   (X CAMBIA)", 27, 15, 1, C.gris)
    else
        texto("SIN BLOQUES", 8, 7, 1, C.crema)
        texto("QUITA CON B", 8, 15, 1, C.gris)
    end
    -- lo que pide el cofre
    local m = COFRE[S.cofre]
    local s
    if m then
        s = "COFRE: "
        for i, p in ipairs(m.pide) do s = s .. (i > 1 and " + " or "") .. min(Inv.hay(p[1]), p[2]) .. "/" .. p[2] .. " " .. B[p[1]].n end
    else s = "CUBOLANDIA ES TUYA: CONSTRUYE LO QUE QUIERAS!" end
    local w = textoAncho(s) + 8
    lg.setColor(0, 0, 0, 0.45); lg.rectangle("fill", W - w - 3, 3, w, 11)
    texto(s, W - w + 1, 6, 1, (m and Menu.puedeCofre()) and C.verde or C.amarillo)
    if m and Menu.puedeCofre() and floor(tiempo * 2) % 2 == 0 then texto("YA PUEDES ENTREGAR (START)", W - textoAncho("YA PUEDES ENTREGAR (START)") - 5, 17, 1, C.verde) end
    if S.jugado < 45 then
        if V3.activo() then textoCentro("A: SALTAR  R1: ROMPER  L1: PONER  X: BLOQUE  L2/R2: CAMARA", H - 10, 1, C.blanco, 0.85)
        else textoCentro("A/L1: PONER  B/R1: QUITAR  Y: CAVAR  L2/R2: CAMARA  START: COFRE", H - 10, 1, C.blanco, 0.85) end
    end
    if Fx.aviso then
        local a = Fx.aviso
        local ww = textoAncho(a.s) + 12
        lg.setColor(0, 0, 0, 0.65); lg.rectangle("fill", (W - ww) / 2, 34, ww, 13)
        textoCentro(a.s, 38, 1, a.c)
    end
end
function Dib.menu() lg.setColor(0, 0, 0, 0.5); lg.rectangle("fill", 0, 0, W, H); caja(Dib.menuCaja) end
function Dib.menuCaja()
    Dib.panel(14, 14, W - 28, H - 28)
    -- pestanas
    local x = 20
    for i, t in ipairs(TABS) do
        local w = textoAncho(t) + 10
        if i == Menu.tab then lg.setColor(0.3, 0.45, 0.8); lg.rectangle("fill", x, 19, w, 11) end
        texto(t, x + 5, 22, 1, i == Menu.tab and C.blanco or C.gris)
        x = x + w + 4
    end
    texto("L1/R1", W - 46, 22, 1, C.gris)
    if Menu.tab == 1 then
        local m = COFRE[S.cofre]
        -- el cofre dibujado grande
        icono(13, 30, 44, 3)
        if m then
            local que = m.isla and ("PARA QUE APAREZCA LA " .. ISLAS[m.isla].n) or "PARA GANAR LA CORONA DE CUBOLANDIA"
            texto("EL COFRE MAGICO PIDE:", 90, 46, 1, C.amarillo)
            texto(que, 90, 56, 1, C.crema)
            for i, p in ipairs(m.pide) do
                local y = 72 + (i - 1) * 22
                icono(p[1], 92, y)
                local tengo = Inv.hay(p[1])
                texto(B[p[1]].n, 112, y + 3, 1, C.crema)
                texto(min(tengo, p[2]) .. " / " .. p[2], 112, y + 11, 1, tengo >= p[2] and C.verde or C.rojo)
            end
            if Menu.puedeCofre() then textoCentro("A: ENTREGAR!", 150, 2, C.verde)
            else textoCentro("JUNTA LO QUE FALTA Y REGRESA", 156, 1, C.gris) end
        else
            texto("YA LE DISTE TODO AL COFRE!", 90, 56, 1, C.verde)
            texto("ERES EL REY DE CUBOLANDIA", 90, 70, 1, C.amarillo)
        end
        textoCentro("ISLAS: " .. S.islas .. " DE " .. #ISLAS, 186, 1, C.cian)
    elseif Menu.tab == 2 then
        local ini = max(0, Menu.sel - 6)
        if ini > 0 then textoCentro("^", 33, 1, C.gris) end
        if ini + 6 < #RECETAS then textoCentro("MAS ABAJO", 196, 1, C.gris) end
        for k = 1, min(6, #RECETAS) do
            local i = k + ini
            local r = RECETAS[i]
            local y = 40 + (k - 1) * 26
            local ok = Menu.puede(r)
            if i == Menu.sel then lg.setColor(0.3, 0.45, 0.8, 0.6); lg.rectangle("fill", 20, y - 3, W - 40, 24) end
            icono(r.da, 26, y)
            texto(r.cant .. " " .. B[r.da].n, 48, y + 2, 1, ok and C.verde or C.gris)
            local xx = 48
            for _, p in ipairs(r.pide) do
                local tengo = Inv.hay(p[1])
                texto(p[2] .. " " .. B[p[1]].n .. " (" .. tengo .. ")", xx, y + 11, 1, tengo >= p[2] and C.crema or C.rojo)
                xx = xx + textoAncho(p[2] .. " " .. B[p[1]].n .. " (" .. tengo .. ")") + 12
            end
        end
        textoCentro("A: HACER", H - 30, 1, C.amarillo)
    elseif Menu.tab == 3 then
        local l = {
            "JOYSTICK IZQUIERDO: CAMINAR (Y DE LADO)",
            "JOYSTICK DERECHO: MIRAR A TODOS LADOS",
            "A: SALTAR (LOS ESCALONES SE SUBEN SOLOS)",
            "R1 O B: ROMPER EL BLOQUE DE LA MIRITA",
            "L1: PONER UN BLOQUE (DEJALO APRETADO)",
            "X: CAMBIAR DE BLOQUE   Y: CAVAR ABAJO",
            "L2/R2: 3RA PERSONA, 1RA PERSONA O ARRIBA",
            "BAJO TIERRA SE VE TU MINA DESDE ARRIBA",
            "ARRIBA: JOYSTICK DERECHO GIRA EL MAPA",
            "SELECT: MENU RAPIDO (GUARDAR Y SALIR)",
            "Y JUNTO A TU CAMA: DORMIR (EN LA NOCHE)",
            "START > ARMAS: ESPADAS Y ARMADURAS",
            "LOS FAROLES ALEJAN A LOS ZOMBIS",
        }
        for i, s in ipairs(l) do texto(s, 26, 40 + (i - 1) * 12, 1, C.crema) end
    end
    textoCentro("B O START: CERRAR", H - 20, 1, C.gris)
end

-- =====================================================================
-- TITULO
-- =====================================================================
local Titulo = {confirmar = 0}
function Titulo.dibujar() Dib.cielo(); caja(Titulo.dibujarCaja) end
function Titulo.dibujarCaja()
    -- una islita girando de adorno
    local cx, cy = W / 2, 150
    for z = 0, 2 do
        for v = 0, 4 do
            for u = 0, 4 do
                if (u - 2) ^ 2 + (v - 2) ^ 2 <= 5 - z * 2 then
                    local id = (z == 2 or ((u - 2) ^ 2 + (v - 2) ^ 2 > 2 - z)) and 1 or 3
                    if z < 2 and (u - 2) ^ 2 + (v - 2) ^ 2 <= 5 - (z + 1) * 2 then id = 2 end
                    icono(id, cx - 8 + (u - v) * 8, cy + (u + v) * 4 - z * 8 - 20 + sin(tiempo * 1.5) * 3)
                end
            end
        end
    end
    icono(4, cx - 8, cy - 4 * 8 + sin(tiempo * 1.5) * 3)
    icono(5, cx - 8, cy - 5 * 8 + sin(tiempo * 1.5) * 3)
    lg.setColor(0.05, 0.08, 0.2, 0.7); lg.rectangle("fill", 30, 14, W - 60, 72)
    textoArcoiris("CUBOLANDIA", 22, 4, true)
    textoArcoiris("MAXIMOT", 54, 4, true)
    if floor(tiempo * 2) % 2 == 0 then textoCentro(Titulo.hay and "A: CONTINUAR" or "A: EMPEZAR", 186, 2, C.blanco) end
    if Titulo.hay then
        if Titulo.confirmar > 0 then textoCentro("Y OTRA VEZ = BORRAR Y EMPEZAR DE NUEVO", 206, 1, C.rojo)
        else textoCentro("Y: MUNDO NUEVO", 206, 1, C.crema) end
    end
    textoCentro("UN JUEGO DE MAXIMOTO100", H - 10, 1, C.crema)
end
function Titulo.update(dt)
    Titulo.confirmar = max(0, Titulo.confirmar - dt)
    local empezar = false
    if IN.pres.a or IN.pres.start then
        if not (Titulo.hay and Partida.cargar()) then Partida.nueva() end
        empezar = true
    elseif IN.pres.y and Titulo.hay then
        if Titulo.confirmar > 0 then Partida.nueva(); Partida.guardar(); empezar = true
        else Titulo.confirmar = 3; sonar("menu") end
    end
    if empezar then
        S.estado = "juego"
        Fx.avisar("BIENVENIDO A CUBOLANDIA! ABRE EL COFRE CON START", 4, C.verde)
        sonar("isla")
        Mundo.armar()
        local px, py = P.pantalla()
        Cam.x, Cam.y = px - W / 2, py - H / 2
        V3.yaw = math.atan2(P.dy, P.dx); V3.mirar(V3.yaw); V3.dist = nil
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
    Mundo.vaciar()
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
function Juego.camara(dt)
    local tx, ty
    if Cam.foco then
        local u, v = vista(Cam.foco.x, Cam.foco.y)
        tx, ty = proy(u, v, 8)
        Cam.foco.t = Cam.foco.t - dt
        if Cam.foco.t <= 0 then Cam.foco = nil end
    else
        tx, ty = P.pantalla()
    end
    tx, ty = tx - W / 2, ty - H / 2 + 8
    local k = min(1, dt * 7)
    Cam.x = Cam.x + (tx - Cam.x) * k
    Cam.y = Cam.y + (ty - Cam.y) * k
end
function love.update(dt)
    dt = min(dt, 1 / 20)
    tiempo = tiempo + dt
    IN.leer(dt)
    if IN.salir then
        if S and S.estado then Partida.guardar() end
        love.event.quit(); return
    end
    Fx.update(dt)
    if not S or not S.estado then Titulo.update(dt); return end
    S.jugado = S.jugado + dt
    if S.estado == "juego" then
        if IN.pres.start then S.estado = "menu"; Menu.sel = 1; sonar("menu")
        else
            if IN.pres.cam then V3.cambiar() end
            local rxv = IN.rx or 0
            local giraMapa = (not V3.activo()) and abs(rxv) > 0.5 and not V3.rxAnt
            V3.rxAnt = abs(rxv) > 0.5
            if giraMapa then
                Mundo.rot = (Mundo.rot + (rxv < 0 and 3 or 1)) % 4
                Mundo.sucio = true
                sonar("gira")
                local px, py = P.pantalla()
                Cam.x, Cam.y = px - W / 2, py - H / 2 + 8
            end
            P.update(dt)
            V3.update(dt)
        end
    elseif S.estado == "menu" then
        Menu.update()
    end
    if S.fiesta then
        S.fiesta = S.fiesta - dt
        if rnd() < 0.4 then Fx.chispas(Cam.x + rnd(20, W - 20), Cam.y + rnd(20, 120), ARCOIRIS[rnd(1, 6)], 10, 60) end
        if S.fiesta <= 0 then S.fiesta = nil end
    end
    Juego.camara(dt)
    Juego.guardarT = Juego.guardarT - dt
    if Juego.guardarT <= 0 then Juego.guardarT = 30; Partida.guardar() end
end
function love.draw()
    lg.setCanvas(canvas)
    lg.clear(0, 0, 0, 1)
    if not S or not S.estado then
        Titulo.dibujar()
    else
      if V3.activo() then V3.dibujar() else
        if Mundo.sucio then Mundo.armar() end
        Dib.cielo()
        lg.setColor(1, 1, 1, 1)
        lg.draw(Arte.batch, -floor(Cam.x), -floor(Cam.y))
        -- el cubo que vas a quitar o donde vas a poner
        if S.estado == "juego" and P.mov <= 0 then
            local q = P.quitar
            if q then
                Dib.marco(q.x, q.y, q.z, 1, 0.3, 0.3, 0.9)
                local u, v = vista(q.x, q.y)
                local sx, sy = proy(u, v, q.z)
                lg.setColor(0, 0, 0, 0.5)
                for i = 1, floor(q.p * 6) do lg.rectangle("fill", sx - floor(Cam.x) + 3 + (i * 5) % 10, sy - floor(Cam.y) + 3 + (i * 3) % 9, 2, 1) end
            elseif Inv.hay(S.sel) > 0 then
                local x, y, z = P.objetivoPoner()
                if x then Dib.marco(x, y, z, 1, 1, 0.6, 0.4 + sin(tiempo * 8) * 0.25) end
            end
        end
        if Superv then Superv.dibujar2d() end
        Dib.jugador(false)
        Dib.tapan()
        Dib.efectos()
      end
        Dib.hud()
        if S.estado == "menu" then Dib.menu() end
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
    MAXIMOT_PRUEBA.juego = {S = function() return S end, P = P, Mundo = Mundo, vox = vox, Inv = Inv, Menu = Menu,
        Partida = Partida, Cam = Cam, V3 = function() return V3 end, ISLAS = ISLAS, COFRE = COFRE, N = N, NZ = NZ, pararse = pararse}
end

-- MaximotOS: MENU RAPIDO (SELECT en la consola, F1 en la PC): seguir, guardar, cargar, brillo, volumen, salir, apagar
require("menurapido").poner({nombre = "CUBOLANDIA MAXIMOT", guardar = function() if S and S.estado then Partida.guardar() end end})

-- =====================================================================
-- (pedido de Maximo) CAMARA EN 3RA PERSONA Y EN 1RA PERSONA, en 3D de verdad
--   L2/R2 (o F en la PC): cambia la camara  3RA PERSONA -> 1RA PERSONA -> DE ARRIBA (la de antes)
--   JOYSTICK DERECHO (o I/J/K/L en la PC): mueve la camara
--   L1/R1: gira la camara 90 grados
-- Rendimiento: el mundo se parte en pedazos de 16 x 16 columnas; cada pedazo es un Mesh que solo
-- se vuelve a armar cuando cambia uno de sus bloques. Las caras tapadas no se dibujan.
-- =====================================================================
local okFfi, ffi = pcall(require, "ffi")
V3 = {modo = 1, yaw = math.pi / 2, pitch = 0.42, libre = 0, trozos = {}, teclaDir = {}}
-- si esta consola no puede con el 3D, se queda con la vista de arriba (nunca se traba)
V3.roto = not okFfi
local MODOS = {"3RA PERSONA", "1RA PERSONA", "DE ARRIBA"}
V3.MODOS = MODOS
local TROZO = 16
local NT = math.ceil(N / TROZO)
local FORMATO = {{"VertexPosition", "float", 3}, {"VertexTexCoord", "float", 2}, {"VertexColor", "byte", 4}}
if okFfi then ffi.cdef [[ typedef struct { float x, y, z, u, v; unsigned char r, g, b, a; } vert3d; ]] end

function V3.activo() return V3.modo ~= 3 and not V3.roto end

-- ---------- texturas cuadradas para las caras (hechas con codigo) ----------
function V3.crearArte()
    local nB = #B
    local d = love.image.newImageData(16 * (nB * 2 + 1), 16)
    local function hash(x, y, v) return ((x * 73 + y * 151 + v * 37) * 2654435761 % 1000) / 1000 end
    for id = 1, nB do
        local b = B[id]
        for lado = 0, 1 do
            local ox = ((id - 1) * 2 + lado) * 16
            for y = 0, 15 do for x = 0, 15 do
                local c = (lado == 0) and b.top or (b.lado or b.top)
                local h = hash(x, y, id * 5 + lado)
                local k = 1 + (h - 0.5) * 0.18
                local r, g, bb, a = c[1] * k, c[2] * k, c[3] * k, 1
                if b.franja and lado == 1 and y < 3 + (h > 0.5 and 1 or 0) then r, g, bb = b.franja[1] * k, b.franja[2] * k, b.franja[3] * k end
                if b.aros and lado == 0 then
                    local e = sqrt((x - 7.5) ^ 2 + (y - 7.5) ^ 2)
                    if floor(e / 1.6) % 2 == 0 then r, g, bb = r * 0.82, g * 0.82, bb * 0.82 end
                end
                if b.aros and lado == 1 and floor(x / 2) % 2 == 0 then r, g, bb = r * 0.85, g * 0.85, bb * 0.85 end
                if b.tablas and (y % 4 == 0 or (x + floor(y / 4) * 5) % 16 == 0) then r, g, bb = r * 0.78, g * 0.78, bb * 0.78 end
                if b.ladrillo and (y % 4 == 0 or (x + floor(y / 4) * 4) % 8 == 0) then r, g, bb = 0.8, 0.75, 0.68 end
                if b.trans and not b.vidrio and not b.flor then
                    if h < 0.16 then a = 0 end
                    if h > 0.75 then r, g, bb = r * 1.25, g * 1.25, bb * 1.15 end
                end
                if b.vidrio then a = 0.45; if (x + y) % 9 == 0 then r, g, bb, a = 1, 1, 1, 0.9 end end
                if b.brilla and h > 0.84 then r, g, bb = 1, 1, 1 end
                if b.puntos and lado == 0 and ((x - 3) % 6 < 2 and (y - 2) % 6 < 2) then r, g, bb = 1, 1, 1 end
                if b.puntos and lado == 1 then r, g, bb = 0.92 * k, 0.85 * k, 0.72 * k end
                if b.arcoiris then local c2 = ARCOIRIS[floor(y / 3) % 6 + 1]; r, g, bb = c2[1] * k, c2[2] * k, c2[3] * k end
                if b.tesoro and ((lado == 1 and (y == 3 or y == 12 or x == 2 or x == 13)) or (lado == 0 and (x == 7 or x == 8 or y == 7 or y == 8))) then r, g, bb = 1, 0.9, 0.4 end
                if b.farol and lado == 1 and ((x % 8) < 2 or y > 13 or y < 2) then r, g, bb = 0.35, 0.22, 0.1 end
                if b.cofre then
                    if lado == 1 and (y == 7 or y == 8) then r, g, bb = 1, 0.85, 0.3 end
                    if lado == 1 and y >= 7 and y <= 10 and x >= 6 and x <= 9 then r, g, bb = 1, 0.95, 0.5 end
                    if lado == 0 and (x == 7 or x == 8) then r, g, bb = 1, 0.85, 0.3 end
                end
                if b.flor then
                    a = 0
                    if (x == 7 or x == 8) and y > 7 then r, g, bb, a = 0.3, 0.7, 0.3, 1 end
                    if y == 11 and (x == 9 or x == 10) then r, g, bb, a = 0.35, 0.75, 0.3, 1 end
                    if abs(x - 7.5) + abs(y - 5) < 3.6 then r, g, bb, a = b.top[1], b.top[2] - lado * 0.2, b.top[3] + lado * 0.3, 1 end
                    if abs(x - 7.5) + abs(y - 5) < 1.2 then r, g, bb, a = 1, 0.95, 0.4, 1 end
                end
                if not b.flor and a > 0 and (x == 0 or y == 0 or x == 15 or y == 15) then r, g, bb = r * 0.78, g * 0.78, bb * 0.78 end
                d:setPixel(ox + x, y, min(1, r), min(1, g), min(1, bb), a)
            end end
        end
    end
    local blanco = nB * 2 * 16
    for y = 0, 15 do for x = 0, 15 do d:setPixel(blanco + x, y, 1, 1, 1, 1) end end
    V3.img = lg.newImage(d)
    V3.img:setFilter("nearest", "nearest")
    V3.tw = d:getWidth()
    V3.blanco = nB * 2
    V3.sh = lg.newShader([[
        varying float lejos;
        varying float alto;
        #ifdef VERTEX
        uniform mat4 pv;
        uniform vec3 ojo;
        vec4 position(mat4 tp, vec4 v) { lejos = distance(v.xyz, ojo); alto = v.y; return pv * v; }
        #endif
        #ifdef PIXEL
        uniform vec3 niebla;
        uniform float corte;
        uniform float luz;
        vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) {
            if (alto > corte) discard;
            vec4 p = Texel(t, uv) * c;
            p.rgb *= luz;
            if (p.a < 0.1) discard;
            float f = clamp((lejos - 26.0) / 34.0, 0.0, 1.0);
            return vec4(mix(p.rgb, niebla, f), p.a);
        }
        #endif
    ]])
end

-- ---------- armar los pedazos del mundo ----------
-- caras: vecino, 4 esquinas (x, y-arriba, z), sombra
local CARAS = {
    {0, 0, 1, {{0, 1, 0}, {1, 1, 0}, {1, 1, 1}, {0, 1, 1}}, 1.0, 0},       -- arriba (z + 1 del mundo)
    {0, 0, -1, {{0, 0, 1}, {1, 0, 1}, {1, 0, 0}, {0, 0, 0}}, 0.55, 0},     -- abajo
    {1, 0, 0, {{1, 1, 0}, {1, 1, 1}, {1, 0, 1}, {1, 0, 0}}, 0.8, 1},       -- +x
    {-1, 0, 0, {{0, 1, 1}, {0, 1, 0}, {0, 0, 0}, {0, 0, 1}}, 0.8, 1},      -- -x
    {0, 1, 0, {{1, 1, 1}, {0, 1, 1}, {0, 0, 1}, {1, 0, 1}}, 0.66, 1},      -- +y del mundo
    {0, -1, 0, {{0, 1, 0}, {1, 1, 0}, {1, 0, 0}, {0, 0, 0}}, 0.66, 1},     -- -y del mundo
}
local UV = {{0, 0}, {1, 0}, {1, 1}, {0, 1}}
-- las dos laminas cruzadas de la florecita (hechas una sola vez)
local FLOR = {}
for li, l in ipairs({{{0.15, 0.85}, {0.85, 0.15}}, {{0.15, 0.15}, {0.85, 0.85}}}) do
    FLOR[li] = {{l[1][1], 1, l[1][2]}, {l[2][1], 1, l[2][2]}, {l[2][1], 0, l[2][2]}, {l[1][1], 0, l[1][2]}}
end
local TRI = {1, 2, 3, 1, 3, 4}
local buf, bufN = nil, 0
local function asegurar(n)
    if n > bufN then
        bufN = n + 4096
        V3.data = love.data.newByteData(bufN * ffi.sizeof("vert3d"))
        buf = ffi.cast("vert3d*", V3.data:getFFIPointer())
    end
end
local function hacerMesh(viejo, n)
    if n == 0 then return nil end
    local m = viejo
    if not m or m:getVertexCount() < n then
        m = lg.newMesh(FORMATO, n + 600, "triangles", "dynamic")
        m:setTexture(V3.img)
    end
    m:setVertices(love.data.newDataView(V3.data, 0, n * ffi.sizeof("vert3d")), 1)
    m:setDrawRange(1, n)
    return m
end
function V3.armarTrozo(ti, tj)
    local x0, y0 = ti * TROZO, tj * TROZO
    local tw, inset = V3.tw, 0.02
    local pasadas = {0, 0}
    local hayVidrio = false
    for pasada = 1, 2 do   -- 1: bloques normales, 2: vidrio (se dibuja despues, transparente)
      if pasada == 1 or hayVidrio then
        local n = 0
        asegurar(TROZO * TROZO * NZ * 6)
        for y = y0, min(N, y0 + TROZO) - 1 do
            for x = x0, min(N, x0 + TROZO) - 1 do
                local base = y * N + x + 1
                for z = 0, NZ - 1 do
                    local id = V[z * N * N + base]
                    if id ~= 0 and pasada == 1 and B[id].vidrio then hayVidrio = true end
                    if id ~= 0 and ((pasada == 2) == (B[id].vidrio == true)) then
                        local b = B[id]
                        if b.flor then
                            -- florecita: dos laminas cruzadas
                            asegurar(n + 12 + 64)
                            local u0 = (((id - 1) * 2) * 16 + inset) / tw
                            local u1 = (((id - 1) * 2 + 1) * 16 - inset) / tw
                            for li = 1, 2 do
                                local p = FLOR[li]
                                for ti = 1, 6 do
                                    local k = TRI[ti]
                                    local q = buf[n]
                                    q.x, q.y, q.z = x + p[k][1], z + p[k][2], y + p[k][3]
                                    q.u, q.v = UV[k][1] == 0 and u0 or u1, UV[k][2] == 0 and 0.01 or 0.99
                                    q.r, q.g, q.b, q.a = 255, 255, 255, 255
                                    n = n + 1
                                end
                            end
                        else
                            for _, cf in ipairs(CARAS) do
                                local vid = vox(x + cf[1], y + cf[2], z + cf[3])
                                local ve = (vid ~= 0) and B[vid] or nil
                                local tapa = ve and not ve.trans and not ve.flor
                                if ve and ve.trans and vid == id then tapa = true end
                                if z + cf[3] < 0 then tapa = false end
                                if not tapa then
                                    asegurar(n + 64)
                                    local t = (id - 1) * 2 + cf[6]
                                    local u0 = (t * 16 + inset) / tw
                                    local u1 = ((t + 1) * 16 - inset) / tw
                                    local s = floor(cf[5] * 255)
                                    local e = cf[4]
                                    for ti = 1, 6 do
                                        local k = TRI[ti]
                                        local q = buf[n]
                                        q.x, q.y, q.z = x + e[k][1], z + e[k][2], y + e[k][3]
                                        q.u, q.v = UV[k][1] == 0 and u0 or u1, UV[k][2] == 0 and 0.01 or 0.99
                                        q.r, q.g, q.b, q.a = s, s, s, 255
                                        n = n + 1
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        local tr = V3.trozos[tj * NT + ti] or {}
        V3.trozos[tj * NT + ti] = tr
        tr[pasada] = hacerMesh(tr[pasada], n)
        pasadas[pasada] = n
      else
        local tr = V3.trozos[tj * NT + ti]
        if tr then tr[2] = nil end
      end
    end
    return pasadas[1] + pasadas[2]
end
V3.sucios = {}
function V3.marcar(x, y)
    for dx = -1, 1, 2 do for dy = -1, 1, 2 do
        -- las 4 esquinas de alrededor: casi siempre caen en el mismo pedazo
        local ti, tj = floor((x + dx) / TROZO), floor((y + dy) / TROZO)
        if ti >= 0 and tj >= 0 and ti < NT and tj < NT then V3.sucios[tj * NT + ti] = true end
    end end
end
function V3.todo() for k = 0, NT * NT - 1 do V3.sucios[k] = true end end
V3.todo()
local ponerViejo = Mundo.poner
function Mundo.poner(x, y, z, id) ponerViejo(x, y, z, id); V3.marcar(x, y) end
local vaciarViejo = Mundo.vaciar
function Mundo.vaciar() vaciarViejo(); V3.todo() end
function V3.armar()
    if not V3.img then V3.crearArte() end
    local t0 = love.timer.getTime()
    for k in pairs(V3.sucios) do
        V3.armarTrozo(k % NT, floor(k / NT))
        V3.sucios[k] = nil
    end
    V3.msArmar = (love.timer.getTime() - t0) * 1000
end

-- ---------- matematicas de la camara ----------
local function norm(x, y, z) local l = sqrt(x * x + y * y + z * z); return x / l, y / l, z / l end
local function cruz(ax, ay, az, bx, by, bz) return ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx end
local function mult(a, b, r)
    r = r or {}
    for i = 1, 4 do r[i] = r[i] or {} for j = 1, 4 do
        r[i][j] = a[i][1] * b[1][j] + a[i][2] * b[2][j] + a[i][3] * b[3][j] + a[i][4] * b[4][j]
    end end
    return r
end
local MV = {{0, 0, 0, 0}, {0, 0, 0, 0}, {0, 0, 0, 0}, {0, 0, 0, 1}}
local MP = {{0, 0, 0, 0}, {0, 0, 0, 0}, {0, 0, 0, 0}, {0, 0, -1, 0}}
function V3.matriz(ox, oy, oz, tx, ty, tz)
    local fx, fy, fz = norm(tx - ox, ty - oy, tz - oz)
    local sx, sy, sz = norm(cruz(fx, fy, fz, 0, 1, 0))
    local ux, uy, uz = cruz(sx, sy, sz, fx, fy, fz)
    local vista = MV
    vista[1][1], vista[1][2], vista[1][3], vista[1][4] = sx, sy, sz, -(sx * ox + sy * oy + sz * oz)
    vista[2][1], vista[2][2], vista[2][3], vista[2][4] = ux, uy, uz, -(ux * ox + uy * oy + uz * oz)
    vista[3][1], vista[3][2], vista[3][3], vista[3][4] = -fx, -fy, -fz, (fx * ox + fy * oy + fz * oz)
    local cerca, lejos = 0.08, 90
    local f = 1 / math.tan(math.rad(V3.modo == 2 and 74 or 64) / 2)
    -- y al reves: en LOVE el Canvas se guarda de cabeza
    local proy = MP
    proy[1][1], proy[2][2] = f / (W / H), -f
    proy[3][3], proy[3][4] = (lejos + cerca) / (cerca - lejos), 2 * lejos * cerca / (cerca - lejos)
    V3.pv = mult(proy, vista, V3.pv)
    V3.ojo = V3.ojo or {}
    V3.ojo[1], V3.ojo[2], V3.ojo[3] = ox, oy, oz
    V3.adelante = V3.adelante or {}
    V3.adelante[1], V3.adelante[2], V3.adelante[3] = fx, fy, fz
end
-- de un punto 3D a la pantalla (para las pruebas y los efectos)
function V3.aPantalla(x, y, z)
    local m = V3.pv
    local cx = m[1][1] * x + m[1][2] * y + m[1][3] * z + m[1][4]
    local cy = m[2][1] * x + m[2][2] * y + m[2][3] * z + m[2][4]
    local cw = m[4][1] * x + m[4][2] * y + m[4][3] * z + m[4][4]
    if cw <= 0.01 then return nil end
    return (cx / cw + 1) / 2 * W, (1 + cy / cw) / 2 * H
end

-- donde esta Maximot (con el paso suavecito), en coordenadas 3D: x, arriba, y
function V3.posJugador()
    local x, y, z = P.x, P.y, P.z
    if P.de and P.mov > 0 then
        local k = P.mov / 0.15
        x = x + (P.de[1] - x) * k; y = y + (P.de[2] - y) * k
        local z0 = z
        z = z + (P.de[3] - z) * k
        if P.de[3] ~= z0 then z = z + sin((1 - k) * math.pi) * 0.4 end
    end
    return x + 0.5, z, y + 0.5
end
local function angulo(a) return (a + math.pi) % (2 * math.pi) - math.pi end
-- (Maximo: "cuando te mueves esta confuso") la camara YA NO se gira sola cuando volteas.
-- Siempre queda derechita (de frente a un lado del mundo) y solo la giras tu: L1/R1 o el joystick derecho.
-- Asi ARRIBA siempre es "hacia el fondo de la pantalla" e IZQUIERDA/DERECHA son los lados de la pantalla.
local CUARTO = math.pi / 2
function V3.derecha(a) return floor(a / CUARTO + 0.5) * CUARTO end
function V3.mirar(a) V3.yawObj = V3.derecha(a) end
function V3.update(dt)
    if not V3.activo() then return end
    V3.yawObj = V3.yawObj or V3.derecha(V3.yaw)
    -- joystick derecho: mueve la camara libre; al soltarlo se acomoda derechita
    if abs(IN.rx or 0) > 0.25 then V3.yaw = V3.yaw + IN.rx * dt * 2.6; V3.libre = 0.6; V3.yawObj = nil end
    if abs(IN.ry or 0) > 0.25 then V3.pitch = max(-0.9, min(1.2, V3.pitch + IN.ry * dt * 1.8)) end
    V3.libre = max(0, V3.libre - dt)
    if not V3.yawObj then
        if V3.libre <= 0 then V3.yawObj = V3.derecha(V3.yaw) end
    else
        -- en 1ra persona la camara son los ojos de Maximot
        if V3.modo == 2 then V3.yawObj = V3.derecha(math.atan2(P.dy, P.dx)) end
        -- (Maximo: "se siente raro, la camara no gira") en 3ra persona, cuando CAMINAS la camara se pone
        -- detras de ti poquito a poco, como en los juegos de carros. Abajo (regresar) no la voltea.
        local sigue = false
        if V3.modo == 1 and P.mov > 0 and not IN.act.abajo then
            V3.yawObj = V3.derecha(math.atan2(P.dy, P.dx)); sigue = true
        end
        local dif = angulo(V3.yawObj - V3.yaw)
        V3.yaw = V3.yaw + dif * min(1, dt * ((V3.modo == 2) and 12 or (sigue and 4 or 8)))
    end
    if V3.modo == 2 and V3.pitch > 0.9 then V3.pitch = 0.9 end
end
-- una flecha de la cruceta: hacia donde es en el mundo, segun para donde mira la camara.
-- Se decide cuando la aprietas y se queda asi mientras la dejas apretada.
function V3.dir(k, du, dv)
    if not V3.activo() then return dirMundo(du, dv) end
    if IN.pres[k] or not V3.teclaDir[k] then
        local a = V3.yawObj or V3.yaw
        local fx, fy = cos(a), sin(a)
        local ax, ay
        if abs(fx) >= abs(fy) then ax, ay = (fx > 0 and 1 or -1), 0 else ax, ay = 0, (fy > 0 and 1 or -1) end
        local rx, ry = -ay, ax     -- a la derecha de la camara
        if k == "arriba" then V3.teclaDir[k] = {ax, ay}
        elseif k == "abajo" then V3.teclaDir[k] = {-ax, -ay}
        elseif k == "der" then V3.teclaDir[k] = {rx, ry}
        else V3.teclaDir[k] = {-rx, -ry} end
    end
    return V3.teclaDir[k][1], V3.teclaDir[k][2]
end
function V3.girar(d) V3.yawObj = V3.derecha((V3.yawObj or V3.yaw) + d * CUARTO); V3.teclaDir = {} end

-- ---------- Maximot en 3D: cajitas ----------
local caja3 = {}
local function cubo(n, cx, cy, cz, sx, sy, sz, col, rot, px, py, pz, giraPierna)
    local c, s = cos(rot), sin(rot)
    local u = (V3.blanco * 16 + 8) / V3.tw
    for ci = 1, 6 do
        local cf = CARAS[ci]
        local e = cf[4]
        local sh = cf[5]
        for ti = 1, 6 do
            local k = TRI[ti]
            local lx, ly, lz = (e[k][1] - 0.5) * sx, (e[k][2] - 0.5) * sy, (e[k][3] - 0.5) * sz
            if giraPierna then   -- la pierna o el brazo se balancea desde arriba
                local a = giraPierna
                local yy = ly - sy / 2
                lx, ly = lx * cos(a) - yy * sin(a), lx * sin(a) + yy * cos(a) + sy / 2
            end
            lx, ly, lz = lx + cx, ly + cy, lz + cz
            local wx, wz = lx * c - lz * s, lx * s + lz * c
            local q = buf[n]
            q.x, q.y, q.z = px + wx, py + ly, pz + wz
            q.u, q.v = u, 0.5
            q.r, q.g, q.b, q.a = floor(col[1] * sh * 255), floor(col[2] * sh * 255), floor(col[3] * sh * 255), 255
            n = n + 1
        end
    end
    return n
end
local JUG = {}
local COLJ = {piel = {0.95, 0.78, 0.62}, playera = {1, 0.55, 0.2}, pantalon = {0.25, 0.3, 0.6}, pelo = {0.35, 0.22, 0.12}, gorra = {0.3, 0.55, 0.95}, ojo = {0.1, 0.1, 0.15}}
function V3.meshJugador()
    local px, py, pz = V3.posJugador()
    -- mira hacia (dx, dy): el "frente" del cuerpo es +x local
    local rot = (P.fx and P.ang) or math.atan2(P.dy, P.dx)
    local paso = (P.fx and P.anda) and sin((P.pasoT or 0) * 11) * 0.5 or ((P.mov > 0) and sin(P.mov / 0.15 * math.pi * 2) * 0.5 or 0)
    if V3.mJug and JUG[1] == px and JUG[2] == py and JUG[3] == pz and JUG[4] == rot and JUG[5] == paso and JUG[6] == S.corona then return end
    JUG[1], JUG[2], JUG[3], JUG[4], JUG[5], JUG[6] = px, py, pz, rot, paso, S.corona
    asegurar(2000)
    local n = 0
    local piel, playera, pantalon, pelo, gorra = COLJ.piel, COLJ.playera, COLJ.pantalon, COLJ.pelo, COLJ.gorra
    n = cubo(n, 0, 0.3, -0.12, 0.2, 0.6, 0.18, pantalon, rot, px, py, pz, paso)
    n = cubo(n, 0, 0.3, 0.12, 0.2, 0.6, 0.18, pantalon, rot, px, py, pz, -paso)
    n = cubo(n, 0, 0.88, 0, 0.3, 0.58, 0.5, playera, rot, px, py, pz)
    n = cubo(n, 0, 0.9, -0.32, 0.16, 0.5, 0.14, piel, rot, px, py, pz, -paso)
    n = cubo(n, 0, 0.9, 0.32, 0.16, 0.5, 0.14, piel, rot, px, py, pz, paso)
    n = cubo(n, 0, 1.4, 0, 0.44, 0.44, 0.44, piel, rot, px, py, pz)
    n = cubo(n, -0.04, 1.6, 0, 0.42, 0.1, 0.46, pelo, rot, px, py, pz)
    n = cubo(n, 0.23, 1.44, -0.1, 0.02, 0.08, 0.06, COLJ.ojo, rot, px, py, pz)
    n = cubo(n, 0.23, 1.44, 0.1, 0.02, 0.08, 0.06, COLJ.ojo, rot, px, py, pz)
    if S.corona then
        n = cubo(n, 0, 1.7, 0, 0.46, 0.14, 0.46, {1, 0.85, 0.25}, rot, px, py, pz)
        n = cubo(n, 0, 1.8, 0, 0.12, 0.14, 0.12, {1, 0.3, 0.4}, rot, px, py, pz)
    else
        n = cubo(n, 0, 1.67, 0, 0.48, 0.12, 0.48, gorra, rot, px, py, pz)
        n = cubo(n, 0.3, 1.63, 0, 0.2, 0.04, 0.4, gorra, rot, px, py, pz)
    end
    V3.mJug = hacerMesh(V3.mJug, n)
end
-- el marco del cubo que vas a quitar (rojo) o donde vas a poner (amarillo)
local MARCO = {}
function V3.meshMarco(x, y, z, col, p)
    if V3.mMarco and MARCO[1] == x and MARCO[2] == y and MARCO[3] == z and MARCO[4] == col[1] and MARCO[5] == col[2] and MARCO[6] == p and MARCO[7] == V3.modo then return end
    MARCO[1], MARCO[2], MARCO[3], MARCO[4], MARCO[5], MARCO[6], MARCO[7] = x, y, z, col[1], col[2], p, V3.modo
    asegurar(800)
    local n = 0
    local g = (V3.modo == 2) and 0.015 or 0.05
    local cx, cy, cz = x + 0.5, z + 0.5, y + 0.5
    for _, a in ipairs({{1, 0, 0}, {0, 1, 0}, {0, 0, 1}}) do
        for _, s1 in ipairs({-1, 1}) do for _, s2 in ipairs({-1, 1}) do
            local ox, oy, oz
            if a[1] == 1 then ox, oy, oz = 0, s1 * 0.5, s2 * 0.5
            elseif a[2] == 1 then ox, oy, oz = s1 * 0.5, 0, s2 * 0.5
            else ox, oy, oz = s1 * 0.5, s2 * 0.5, 0 end
            n = cubo(n, ox, oy, oz, a[1] == 1 and 1.04 or g, a[2] == 1 and 1.04 or g, a[3] == 1 and 1.04 or g, col, 0, cx, cy, cz)
        end end
    end
    if p and p > 0 then n = cubo(n, 0, 0, 0, 1.02, 1.02, 1.02, {0.1, 0.05, 0.05}, 0, cx, cy, cz) end
    V3.mMarco = hacerMesh(V3.mMarco, n)
    return n
end

-- ---------- dibujar ----------
-- los 6 puntitos alrededor de la camara que no deben tocar un bloque (una sola tabla, no una nueva cada vez)
local OJOS = {{0, 0, 0}, {0.25, 0, 0}, {-0.25, 0, 0}, {0, 0, 0.25}, {0, 0, -0.25}, {0, -0.2, 0}}
function V3.camara()
    local px, py, pz = V3.posJugador()
    local cy, sy, cp, sp = cos(V3.yaw), sin(V3.yaw), cos(V3.pitch), sin(V3.pitch)
    if V3.modo == 2 then
        local ox, oy, oz = px + cy * 0.1, py + 1.5, pz + sy * 0.1
        V3.matriz(ox, oy, oz, ox + cy * cp, oy - sp, oz + sy * cp)
    else
        local tx, ty, tz = px, py + 1.4, pz
        -- la camara no se mete en los bloques: si algo le estorba se acerca, y si no cabe, sube
        local function libre(pitch)
            local c2, s2 = cos(pitch), sin(pitch)
            local d = 0.3
            while d < 5.2 do
                local x, y, z = tx - cy * c2 * d, ty + s2 * d, tz - sy * c2 * d
                for k = 1, 6 do
                    local o = OJOS[k]
                    local h = floor(y + o[2])
                    local id = vox(floor(x + o[1]), floor(z + o[3]), h)
                    if id ~= 0 and not B[id].flor and not (V3.corte and h >= V3.corte) then return max(0.3, d - 0.3) end
                end
                d = d + 0.2
            end
            return 5.2
        end
        -- (mirar para arriba: la camara se queda detras de ti y solo voltea hacia arriba)
        local pitch = V3.corte and max(V3.pitch, 0.85) or max(V3.pitch, 0.12)
        local d = libre(pitch)
        -- (mirando hacia arriba la camara baja y se acerca, no se sube)
        while d < 2.6 and pitch < 1.35 and V3.pitch > 0.15 do
            pitch = pitch + 0.15
            local d2 = libre(pitch)
            if d2 > d then d = d2 end
            if d2 >= 2.6 then break end
        end
        V3.pitchVer = (V3.pitchVer or pitch) + (pitch - (V3.pitchVer or pitch)) * 0.2
        V3.dist = V3.dist or d
        if d < V3.dist then V3.dist = d else V3.dist = V3.dist + (d - V3.dist) * 0.15 end
        local cp2, sp2 = cos(V3.pitchVer), sin(V3.pitchVer)
        local dd = min(V3.dist, libre(V3.pitchVer))
        local ox, oy, oz = tx - cy * cp2 * dd, ty + sp2 * dd, tz - sy * cp2 * dd
        if V3.pitch < 0.12 and not V3.corte then
            local cpp, spp = cos(V3.pitch), sin(V3.pitch)
            V3.matriz(ox, oy, oz, ox + cy * cpp, oy - spp, oz + sy * cpp)
        else
            V3.matriz(ox, oy, oz, tx, ty, tz)
        end
    end
    -- el cielo de fondo se mueve con la camara
    Cam.x, Cam.y = V3.yaw * 140, -V3.pitch * 120
end
function V3.dibujar()
    local ok, err = pcall(V3.dibujar3d)
    if not ok then
        print("CUBOLANDIA: el 3D no funciona aqui, uso la vista de arriba: " .. tostring(err))
        lg.setShader(); lg.setDepthMode(); lg.setCanvas(canvas)
        V3.roto = true; V3.modo = 3; Mundo.sucio = true
        Fx.avisar("ESTA CONSOLA USA LA VISTA DE ARRIBA", 3)
    end
end
local NIEBLA = {0.78, 0.89, 0.97}
local NIEBLA_CUEVA = {0.05, 0.04, 0.06}
function V3.dibujar3d()
    if next(V3.sucios) then V3.armar() end
    V3.camara()
    -- bajo tierra: fondo oscuro de cueva (y se ve tu mina cortada)
    if V3.corte then lg.setColor(0.05, 0.04, 0.06); lg.rectangle("fill", 0, 0, W, H) else Dib.cielo() end
    lg.setCanvas({canvas, depth = true})
    lg.clear(false, false, true)
    lg.setDepthMode("lequal", true)
    lg.setShader(V3.sh)
    V3.sh:send("pv", "row", V3.pv)
    V3.sh:send("ojo", V3.ojo)
    V3.sh:send("niebla", V3.corte and NIEBLA_CUEVA or (Noche and Noche.niebla(NIEBLA) or NIEBLA))
    V3.sh:send("luz", Noche and Noche.luz() or 1)
    V3.sh:send("corte", V3.corte and (V3.corte - 0.01) or 999)
    lg.setColor(1, 1, 1, 1)
    for _, tr in pairs(V3.trozos) do if tr[1] then lg.draw(tr[1]) end end
    if V3.modo == 1 then V3.meshJugador(); if V3.mJug then lg.draw(V3.mJug) end end
    if Superv then Superv.dibujar3d() end
    if Armas then Armas.dibujar3d() end
    -- el cubo que vas a quitar o donde vas a poner
    if S.estado == "juego" and P.mov <= 0 then
        local q = P.quitar
        if q then V3.meshMarco(q.x, q.y, q.z, {1, 0.3, 0.3}); lg.draw(V3.mMarco)
        elseif P.fx then
            local x, y, z = P.objetivoQuitar()
            if x then V3.meshMarco(x, y, z, {1, 1, 0.6}); lg.draw(V3.mMarco) end
        elseif Inv.hay(S.sel) > 0 then
            local x, y, z = P.objetivoPoner()
            if x then V3.meshMarco(x, y, z, {1, 1, 0.6}); lg.draw(V3.mMarco) end
        end
    end
    -- el vidrio al final, transparente
    lg.setDepthMode("lequal", false)
    for _, tr in pairs(V3.trozos) do if tr[2] then lg.draw(tr[2]) end end
    lg.setShader()
    lg.setDepthMode()
    lg.setCanvas(canvas)
    -- grietas del bloque que estas quitando
    -- (ACTUALIZACION 4) ahora son grietas de verdad en las caras del cubo (pro.lua)
    -- la miritita de la 1ra persona
    if V3.modo == 2 or P.fx then
        lg.setColor(1, 1, 1, 0.8)
        lg.rectangle("fill", floor(W / 2) - 3, floor(H / 2), 7, 1); lg.rectangle("fill", floor(W / 2), floor(H / 2) - 3, 1, 7)
    end
    -- el nombre de la camara cuando la cambias
    if (V3.avisoT or 0) > 0 then
        V3.avisoT = V3.avisoT - love.timer.getDelta()
        local s = "CAMARA: " .. MODOS[V3.modo]
        lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", floor(W / 2 - textoAncho(s) / 2) - 4, H - 46, textoAncho(s) + 8, 11)
        textoCentro(s, H - 44, 1, C.amarillo)
    end
end
function V3.cambiar()
    if V3.roto then Fx.avisar("ESTA CONSOLA SOLO TIENE LA VISTA DE ARRIBA", 2); return end
    V3.modo = V3.modo % 3 + 1
    V3.avisoT = 2
    V3.libre = 0
    V3.teclaDir = {}
    if V3.modo == 2 then V3.pitch = 0.15 elseif V3.modo == 1 then V3.pitch = 0.42 end
    V3.yaw = math.atan2(P.dy, P.dx); V3.mirar(V3.yaw)
    Mundo.sucio = true
    sonar("gira")
end

-- =====================================================================
-- (Maximo: "que la camara y los controles sean como los juegos de construir") CONTROLES LIBRES EN 3D
--   joystick izquierdo / cruceta: caminar libre (adelante, atras y de lado, segun la camara)
--   joystick derecho: mirar a todos lados          A: saltar (los escalones de 1 se suben solitos)
--   R1 (o B): romper el bloque de la mirita         L1: poner un bloque ahi
--   X: cambiar de bloque   Y: cavar abajo   L2/R2: 3ra persona, 1ra persona o arriba
-- (la vista de arriba sigue caminando de cuadrito en cuadrito)
-- Bajo tierra, en 3ra persona, se quitan los bloques de arriba para que veas tu mina.
-- =====================================================================
Libre = {r = 0.3, alto = 1.75, vel = 4.2, alcance = 6}
local function duro(x, y, z)
    if x < 0 or y < 0 or x >= N or y >= N then return true end
    -- (Maximo: "me caigo al vacio y no pasa nada") abajo de las islas ya NO hay piso invisible
    if z < 0 then return false end
    if z >= NZ then return false end
    local id = V[(z * N + y) * N + x + 1]
    if id == 0 or caminable(id) then return false end
    return not B[id].flor
end
Libre.duro = duro
local function choca(fx, fy, fz)
    local r = Libre.r
    for x = floor(fx - r), floor(fx + r - 1e-4) do
        for y = floor(fy - r), floor(fy + r - 1e-4) do
            for z = floor(fz), floor(fz + Libre.alto - 1e-4) do
                if duro(x, y, z) then return true end
            end
        end
    end
    return false
end
Libre.choca = choca
-- si alguien (las pruebas, una isla, cargar) movio a Maximot de cuadrito, la posicion libre se pone ahi
function Libre.sincronizar()
    if not P.fx or P.x ~= P.lx or P.y ~= P.ly or P.z ~= P.lz then
        P.fx, P.fy, P.fz, P.vz = P.x + 0.5, P.y + 0.5, P.z, 0
        P.ojoZ = P.fz
        P.ang = math.atan2(P.dy, P.dx)
        P.seguro = {P.fx, P.fy, P.fz}
        Libre.fijar()
    end
end
function Libre.fijar()
    P.x, P.y, P.z = floor(P.fx), floor(P.fy), floor(P.fz + 1e-3)
    P.lx, P.ly, P.lz = P.x, P.y, P.z
end
-- hay piso en algun lado debajo? (no te caes de la isla)
local function hayPiso(fx, fy, fz) return pararse(floor(fx), floor(fy), floor(fz + 1e-3) + 1) ~= nil end
function Libre.mover(dx, dy)
    local nx, ny = P.fx + dx, P.fy + dy
    local r = Libre.r
    if nx < r or ny < r or nx > N - r or ny > N - r then return false end
    if not choca(nx, ny, P.fz) then
        if not hayPiso(nx, ny, P.fz) then return false end
        P.fx, P.fy = nx, ny
        return true
    end
    -- un escaloncito de 1 bloque: lo sube solito
    local arriba = floor(P.fz + 1e-3) + 1
    if (P.suelo or P.vz <= 0) and not choca(nx, ny, arriba) and not choca(P.fx, P.fy, arriba) then
        P.fz = arriba; P.vz = 0
        P.fx, P.fy = nx, ny
        return true
    end
    return false
end
-- (ACTUALIZACION 4) te caiste al vacio: regresas a un lugar con piso de verdad (si ya no hay, a tu cama o a la pradera)
function Libre.vacio()
    local s = P.seguro
    local donde = "A LA ISLA"
    if s and hayPiso(s[1], s[2], s[3]) and not choca(s[1], s[2], s[3]) and pararse(floor(s[1]), floor(s[2]), floor(s[3] + 1e-3) + 1) == floor(s[3] + 1e-3) then
        P.fx, P.fy, P.fz = s[1], s[2], s[3]
    else
        local c = S.cama
        local x, y, z
        if c and vox(c[1], c[2], c[3] - 1) == 24 then x, y, z = c[1], c[2], c[3]; donde = "A TU CAMA"
        else x, y = 24, 26; z = pararse(x, y, NZ) or 9; donde = "A LA PRADERA" end
        P.fx, P.fy, P.fz = x + 0.5, y + 0.5, z
    end
    P.vz, P.ojoZ = 0, P.fz
    P.seguro = {P.fx, P.fy, P.fz}
    Libre.caidas = (Libre.caidas or 0) + 1
    Libre.vacioT = 1.2
    sonar("error")
    if S.superv and Superv then
        Superv.inv = 0
        Fx.avisar("TE CAISTE AL VACIO! -2 CORAZONES. REGRESASTE " .. donde, 3, C.rojo)
        Superv.dano(2)
    else
        Fx.avisar("TE CAISTE AL VACIO! REGRESASTE " .. donde, 3, C.amarillo)
    end
end
function Libre.update(dt)
    Libre.sincronizar()
    P.mov, P.de = 0, nil
    local f = (IN.act.arriba and 1 or 0) - (IN.act.abajo and 1 or 0)
    local s = (IN.act.der and 1 or 0) - (IN.act.izq and 1 or 0)
    local a = V3.yaw
    local cx, cy = cos(a), sin(a)
    local mx, my = cx * f - cy * s, cy * f + cx * s
    local l = sqrt(mx * mx + my * my)
    P.anda = l > 0
    if l > 0 then
        mx, my = mx / l, my / l
        -- el cuerpo voltea poquito a poco hacia donde caminas
        local obj = math.atan2(my, mx)
        local dif = (obj - (P.ang or obj) + math.pi) % (2 * math.pi) - math.pi
        P.ang = (P.ang or obj) + dif * min(1, dt * 12)
        if abs(mx) >= abs(my) then P.dx, P.dy = (mx > 0) and 1 or -1, 0 else P.dx, P.dy = 0, (my > 0) and 1 or -1 end
        local v = Libre.vel * dt
        Libre.mover(mx * v, 0)
        Libre.mover(0, my * v)
        P.pasoT = (P.pasoT or 0) + dt
        P.pasoSon = (P.pasoSon or 0) - dt
        if P.pasoSon <= 0 and P.suelo then P.pasoSon = 0.34; sonar("paso") end
    end
    -- saltar y caer
    if IN.pres.a and P.suelo then P.vz = 8.4; P.suelo = false end
    P.vz = max(-22, (P.vz or 0) - 28 * dt)
    local nz = P.fz + P.vz * dt
    if choca(P.fx, P.fy, nz) then
        if P.vz < 0 then P.fz = floor(nz) + 1 end
        P.vz = 0
    else
        P.fz = nz
    end
    P.suelo = P.vz <= 0 and choca(P.fx, P.fy, P.fz - 0.06)
    if P.suelo then P.seguro = P.seguro or {}; P.seguro[1], P.seguro[2], P.seguro[3] = P.fx, P.fy, P.fz end
    -- si te caes al vacio, regresas a donde estabas
    if P.fz < -4 then Libre.vacio() end
    -- los ojos suben suave en los escalones
    P.ojoZ = (P.ojoZ or P.fz) + (P.fz - (P.ojoZ or P.fz)) * min(1, dt * 14)
    if abs(P.ojoZ - P.fz) > 1.5 then P.ojoZ = P.fz end
    Libre.fijar()
    -- bajo tierra (en 3ra persona): hay techo encima de Maximot?
    local techo = false
    if V3.modo == 1 then
        for z = floor(P.fz + 1e-3) + 2, NZ - 1 do
            local id = vox(P.x, P.y, z)
            if id ~= 0 and not B[id].trans then techo = true; break end
        end
    end
    Libre.techoT = techo and min(0.3, (Libre.techoT or 0) + dt) or max(0, (Libre.techoT or 0) - dt)
    if Libre.techoT >= 0.3 then V3.corte = floor(P.fz + 1e-3) + 2
    elseif Libre.techoT <= 0 then V3.corte = nil end
end

-- la mirita: el bloque al que apuntas (y el hueco de antes, para poner)
function Libre.rayo()
    local d = V3.adelante
    if not d then return nil end
    local wx, wy, wz = d[1], d[3], d[2]
    local ox, oy, oz, t0
    if V3.modo == 1 and V3.ojo then
        -- 3ra persona: desde la camara, por en medio de la pantalla (empieza en Maximot)
        ox, oy, oz = V3.ojo[1], V3.ojo[3], V3.ojo[2]
        local ex, ey, ez = P.fx - ox, P.fy - oy, P.ojoZ + 1.5 - oz
        t0 = max(0, sqrt(ex * ex + ey * ey + ez * ez) - 0.6)
    else
        ox, oy, oz, t0 = P.fx, P.fy, P.ojoZ + 1.55, 0
    end
    local tmax = t0 + Libre.alcance
    local x, y, z = floor(ox), floor(oy), floor(oz)
    local sx, sy, sz = wx > 0 and 1 or -1, wy > 0 and 1 or -1, wz > 0 and 1 or -1
    local function primero(o, w, c) if w == 0 then return math.huge end; return ((w > 0) and (c + 1 - o) or (o - c)) / abs(w) end
    local tx, ty, tz = primero(ox, wx, x), primero(oy, wy, y), primero(oz, wz, z)
    local dx, dy, dz = (wx ~= 0) and 1 / abs(wx) or math.huge, (wy ~= 0) and 1 / abs(wy) or math.huge, (wz ~= 0) and 1 / abs(wz) or math.huge
    local t, px, py, pz = 0, nil, nil, nil
    for _ = 1, 64 do
        if t > tmax then break end
        if t >= t0 then
            local id = vox(x, y, z)
            local cortado = V3.corte and z >= V3.corte
            if id ~= 0 and not cortado then return x, y, z, px, py, pz end
            px, py, pz = x, y, z
        end
        if tx < ty and tx < tz then x = x + sx; t = tx; tx = tx + dx
        elseif ty < tz then y = y + sy; t = ty; ty = ty + dy
        else z = z + sz; t = tz; tz = tz + dz end
    end
    return nil
end
local quitarGrid, ponerGrid, caerGrid, updGrid = P.objetivoQuitar, P.objetivoPoner, P.caer, P.update
function P.objetivoQuitar()
    if not (V3.activo() and P.fx) then return quitarGrid() end
    local x, y, z = Libre.rayo()
    return x, y, z
end
function P.objetivoPoner()
    if not (V3.activo() and P.fx) then return ponerGrid() end
    local x, y, z, px, py, pz = Libre.rayo()
    if not x or not px then return nil end
    if px < 0 or py < 0 or px >= N or py >= N or pz < 0 or pz >= NZ then return nil end
    if not caminable(vox(px, py, pz)) then return nil end
    -- no lo pongas encima de Maximot
    local r = Libre.r
    if px < P.fx + r and px + 1 > P.fx - r and py < P.fy + r and py + 1 > P.fy - r and pz < P.fz + Libre.alto and pz + 1 > P.fz then return nil end
    return px, py, pz
end
function P.caer() if V3.activo() and P.fx then return end; return caerGrid() end
function P.update(dt)
    if not V3.activo() then P.fx = nil; V3.corte = nil; return updGrid(dt) end
    Libre.update(dt)
    -- romper: R1 o B (dejalo apretado). Y: cavar abajo de tus pies
    local tx, ty, tz
    if IN.act.y then
        if vox(P.x, P.y, P.z - 1) ~= 0 then
            local hay = false
            for z = P.z - 2, 0, -1 do if vox(P.x, P.y, z) ~= 0 then hay = true; break end end
            if hay then tx, ty, tz = P.x, P.y, P.z - 1
            elseif IN.pres.y then Fx.avisar("NO ROMPAS EL FONDO DE LA ISLA!", 1.5, C.rojo); sonar("error") end
        end
    elseif IN.act.r1 or IN.act.b then
        tx, ty, tz = P.objetivoQuitar()
    end
    if tx then
        local id = vox(tx, ty, tz)
        if B[id].cofre then
            if IN.pres.b or IN.pres.r1 then Fx.avisar("EL COFRE MAGICO NO SE QUITA: ABRELO CON START", 2) end
        else
            if not P.quitar or P.quitar.x ~= tx or P.quitar.y ~= ty or P.quitar.z ~= tz then
                P.quitar = {x = tx, y = ty, z = tz, p = 0, s = 0}
            end
            local q = P.quitar
            q.p = q.p + dt / B[id].dur * (Herr and Herr.vel(id) or 1)   -- (picos y hachas)
            q.s = q.s - dt
            if q.s <= 0 then q.s = 0.15; sonar("pica") end
            if q.p >= 1 then P.romper(tx, ty, tz) end
        end
    else
        P.quitar = nil
    end
    -- poner: L1 (se repite si lo dejas apretado)
    P.poneT = max(0, (P.poneT or 0) - dt)
    if IN.act.l1 and (IN.pres.l1 or P.poneT <= 0) then
        if Inv.hay(S.sel) <= 0 then
            local l = Inv.lista()
            if #l > 0 then S.sel = l[1] end
        end
        if Inv.hay(S.sel) <= 0 then
            if IN.pres.l1 then Fx.avisar("NO TIENES BLOQUES: ROMPE ALGUNOS CON R1", 2); sonar("error") end
        else
            local x, y, z = P.objetivoPoner()
            if x then
                Mundo.poner(x, y, z, S.sel)
                Inv.quitar(S.sel, 1)
                sonar("pone")
            elseif IN.pres.l1 then sonar("error") end
        end
        P.poneT = 0.25
    end
    if IN.pres.x then Inv.cambiar(1) end
end
-- donde esta Maximot en 3D (x, arriba, y)
local posGrid = V3.posJugador
function V3.posJugador()
    if P.fx and V3.activo() then return P.fx, P.ojoZ or P.fz, P.fy end
    return posGrid()
end
-- la camara: el joystick derecho mira libre (sin acomodarse en angulos)
function V3.update(dt)
    if not V3.activo() then return end
    local rx, ry = IN.rx or 0, IN.ry or 0
    if abs(rx) > 0.2 then V3.yaw = V3.yaw + rx * dt * 2.8; V3.yawObj = nil end
    if abs(ry) > 0.2 then V3.pitch = V3.pitch + ry * dt * 1.9 end
    if V3.modo == 2 then V3.pitch = max(-1.35, min(1.35, V3.pitch)) else V3.pitch = max(-0.95, min(1.3, V3.pitch)) end   -- (Maximo) 3ra persona: ya puedes ver para arriba
    -- (cuando sale una isla nueva) la camara voltea a verla
    if V3.yawObj then
        local dif = (V3.yawObj - V3.yaw + math.pi) % (2 * math.pi) - math.pi
        V3.yaw = V3.yaw + dif * min(1, dt * 5)
        if abs(dif) < 0.02 then V3.yawObj = nil end
    end
end

-- =====================================================================
-- (idea de Maximo) MODO SUPERVIVENCIA: zombis, islas con cuevas llenas de zombis y corazones
--   Se escoge en el titulo al hacer un mundo nuevo (IZQ/DER), o en la pausa con Y.
--   Los zombis de Cubolandia son "musgosos": piel verde de musgo, ojos amarillos y un hongito en la cabeza.
--   R1 o B les pega (3 golpes). Te quitan 1 corazon; los corazones se llenan solitos si descansas.
-- =====================================================================
Superv = {lista = {}, VMAX = 10, tCueva = 0, tSup = 8, rojo = 0, quieto = 0, inv = 0, cura = 0}
Superv._NATURAL = {[2] = true, [3] = true, [20] = true}   -- solo se cava tierra, piedra y basalto
Superv._COL_Z = {piel = {0.42, 0.68, 0.46}, ropa = {0.48, 0.28, 0.6}, pant = {0.25, 0.25, 0.3}, ojo = {1, 0.9, 0.2},
    hongo = {0.95, 0.4, 0.15}, casco = {1, 0.8, 0.2}, punto = {1, 0.95, 0.85}, golpe = {1, 0.35, 0.35}}

-- ---------- las cuevas adentro de las islas ----------
function Superv.cavar(x, y, z)
    if x < 1 or y < 1 or x >= N - 1 or y >= N - 1 or z < 1 or z >= NZ then return end
    if Superv._NATURAL[vox(x, y, z)] then Mundo.poner(x, y, z, 0) end
end
-- cada isla tiene un cuarto escondido abajo y una escalera de tierra que sube hasta afuera
function Superv.cueva(i)
    local is = ISLAS[i]
    if not is then return end
    local cx, cy = floor(is.cx), floor(is.cy)
    -- solo si la isla ya esta ahi
    if not pararse(cx, cy, NZ) then return end
    local rng = love.math.newRandomGenerator((S.semilla or 1) + i * 313)
    local rc = max(2, floor(is.r * 0.55))
    local z0 = 2
    for x = cx - rc, cx + rc do
        for y = cy - rc, cy + rc do
            local d = ((x - cx) ^ 2 + (y - cy) ^ 2) / (rc * rc)
            if d <= 1 then
                for z = z0, z0 + 2 do Superv.cavar(x, y, z) end
            end
        end
    end
    -- la escalera: sale del cuarto y sube un escalon por bloque hasta llegar a la superficie
    local a = rng:random() * math.pi * 2
    local ca, sa = cos(a), sin(a)
    local z = z0
    for k = 0, 14 do
        local x, y = floor(cx + ca * (rc + k) + 0.5), floor(cy + sa * (rc + k) + 0.5)
        for zz = z, z + 3 do Superv.cavar(x, y, zz) end
        local top = pararse(x, y, NZ)
        if not top or z >= top - 1 then break end
        if k > 0 then z = z + 1 end
    end
    -- un tunelito al otro lado (mas lugar para los zombis)
    local b = a + math.pi * (0.7 + rng:random() * 0.6)
    for k = 0, rc + 2 do
        local x, y = floor(cx + cos(b) * k + 0.5), floor(cy + sin(b) * k + 0.5)
        for zz = z0, z0 + 1 do Superv.cavar(x, y, zz) end
    end
    S.cuevas = S.cuevas or {}
    S.cuevas[i] = true
    Mundo.sucio = true
    if V3 and V3.todo then V3.todo() end
end
function Superv.todasLasCuevas()
    for i = 1, #ISLAS do if not (S.cuevas and S.cuevas[i]) then Superv.cueva(i) end end
end
Superv._meterViejo = Mundo.meterIsla
function Mundo.meterIsla(i, semilla)
    Superv._meterViejo(i, semilla)
    if S and S.superv then Superv.cueva(i) end
end

-- ---------- donde estas tu (en 3D libre o en la vista de arriba) ----------
function Superv.yo()
    if V3.activo() and P.fx then return P.fx, P.fy, P.fz end
    return P.x + 0.5, P.y + 0.5, P.z
end
-- un lugar para que salga un zombi: en una cueva cercana, o arriba de una isla lejos de ti
function Superv.lugar(enCueva)
    local yx, yy = Superv.yo()
    for _ = 1, 30 do
        local x, y, z
        if enCueva then
            local i = rnd(1, #ISLAS)
            local is = ISLAS[i]
            if S.cuevas and S.cuevas[i] and abs(is.cx - yx) < 16 and abs(is.cy - yy) < 16 then
                x, y = floor(is.cx) + rnd(-2, 2), floor(is.cy) + rnd(-2, 2)
                z = 2
                if not (vox(x, y, z) == 0 and vox(x, y, z + 1) == 0 and Libre.duro(x, y, z - 1)) then x = nil end
            end
        else
            x, y = rnd(2, N - 3), rnd(2, N - 3)
            z = pararse(x, y, NZ)
            if not z or z >= NZ - 1 then x = nil end
        end
        if x then
            local d = sqrt((x + 0.5 - yx) ^ 2 + (y + 0.5 - yy) ^ 2)
            if d > (enCueva and 3 or 9) and d < 22 and not Libre.choca(x + 0.5, y + 0.5, z) and not Superv.cercaDeFarol(x, y, z) then return x + 0.5, y + 0.5, z end
        end
    end
end
-- (ACTUALIZACION 2) cerca de un farol no salen zombis: haz tu base con faroles
function Superv.cercaDeFarol(x, y, z)
    for zz = max(0, z - 2), min(NZ - 1, z + 3) do
        for yy = max(0, y - 5), min(N - 1, y + 5) do
            for xx = max(0, x - 5), min(N - 1, x + 5) do
                if V[(zz * N + yy) * N + xx + 1] == 12 then return true end
            end
        end
    end
    return false
end
function Superv.nuevo(x, y, z, tipo)
    -- (ACTUALIZACION 2) zombis normales, MINEROS (con casco, en las cuevas) y GRANDOTES (en la noche)
    if not tipo then
        if z < 5 then tipo = rnd() < 0.35 and "minero" or "normal"
        elseif Noche and Noche.esNoche() and rnd() < 0.25 then tipo = "grandote" else tipo = "normal" end
    end
    local vida = ({normal = 5, minero = 7, grandote = 14})[tipo] or 5
    local zb = {x = x, y = y, z = z, vz = 0, ang = rnd() * 6.28, vida = vida, golpe = 0, pega = 0, t = 0, paso = 0, vx = 0, vy = 0,
        tipo = tipo, k = tipo == "grandote" and 1.3 or 1, dano = tipo == "grandote" and 2 or 1, vel = tipo == "grandote" and 1.35 or 1.7}
    Superv.lista[#Superv.lista + 1] = zb
    return zb
end
-- los zombis chocan igual que tu (un poquito mas flacos)
function Superv.zchoca(x, y, z) return Libre.choca(x, y, z) end
function Superv.zmover(zb, dx, dy)
    local nx, ny = zb.x + dx, zb.y + dy
    if nx < 0.4 or ny < 0.4 or nx > N - 0.4 or ny > N - 0.4 then return false end
    if not Superv.zchoca(nx, ny, zb.z) then
        -- no se avientan de la isla
        if not pararse(floor(nx), floor(ny), floor(zb.z + 1e-3) + 1) then return false end
        zb.x, zb.y = nx, ny; return true
    end
    local arriba = floor(zb.z + 1e-3) + 1
    if zb.suelo and not Superv.zchoca(nx, ny, arriba) and not Superv.zchoca(zb.x, zb.y, arriba) then
        zb.z = arriba; zb.x, zb.y = nx, ny; return true
    end
    return false
end
-- ---------- te pegan / les pegas ----------
function Superv.dano(n, dx, dy)
    if Superv.inv > 0 or S.estado ~= "juego" then return end
    -- (ACTUALIZACION 2) la armadura a veces para el golpe
    if (S.armadura or 0) > 0 and rnd() < S.armadura * 0.15 then
        Superv.inv = 0.6; sonar("pone"); Fx.avisar("TU ARMADURA TE CUIDO!", 1, C.cian); return
    end
    S.vida = max(0, (S.vida or Superv.VMAX) - n)
    Superv.rojo, Superv.quieto, Superv.inv = 0.35, 0, 0.9
    sonar("error")
    -- te empuja poquito
    if V3.activo() and P.fx and dx then
        for _ = 1, 4 do Libre.mover(dx * 0.12, dy * 0.12) end
        Libre.fijar()
    end
    if S.vida <= 0 then Superv.perder() end
end
function Superv.perder()
    S.vida = Superv.VMAX
    Superv.lista = {}
    Superv.inv = 3
    local c = S.cama
    if c and vox(c[1], c[2], c[3] - 1) == 24 then
        Fx.avisar("TE ATRAPARON LOS ZOMBIS! REGRESAS A TU CAMA", 4, C.rojo)
        P.x, P.y, P.z = c[1], c[2], c[3]
    else
        Fx.avisar("TE ATRAPARON LOS ZOMBIS! REGRESAS A LA PRADERA", 4, C.rojo)
        P.x, P.y = 24, 26
        P.z = pararse(P.x, P.y, NZ) or 9
    end
    P.fx = nil
    P.mov, P.de = 0, nil
    sonar("isla")
end
Superv._PREMIOS = {{3, 3}, {4, 2}, {7, 1}, {8, 1}, {9, 3}, {12, 1}}
function Superv.pegar()
    local yx, yy, yz = Superv.yo()
    local fx, fy
    if V3.activo() and P.fx then fx, fy = cos(V3.yaw), sin(V3.yaw) else fx, fy = P.dx, P.dy end
    local mejor, md
    for _, zb in ipairs(Superv.lista) do
        local dx, dy = zb.x - yx, zb.y - yy
        local d = sqrt(dx * dx + dy * dy)
        if d < 2.7 + (S.espada or 0) * 0.15 and abs(zb.z - yz) < 2 and (d < 0.9 or (dx * fx + dy * fy) / d > 0.35) and (not md or d < md) then mejor, md = zb, d end
    end
    if not mejor then return false end
    mejor.vida = mejor.vida - (Armas and Armas.dano() or 1)
    mejor.golpe = 0.25
    local l = max(0.01, md)
    mejor.vx, mejor.vy = (mejor.x - yx) / l * 6, (mejor.y - yy) / l * 6
    mejor.vz = 4
    sonar("pica")
    if mejor.vida <= 0 then
        local p = Superv._PREMIOS[rnd(1, #Superv._PREMIOS)]
        if mejor.tipo == "grandote" then p = {8, 4} elseif mejor.tipo == "minero" and rnd() < 0.5 then p = {7, 2} end
        Inv.dar(p[1], p[2])
        S.zombis = (S.zombis or 0) + 1
        Fx.avisar("VENCISTE A UN ZOMBI! +" .. p[2] .. " " .. B[p[1]].n .. "  (" .. S.zombis .. " EN TOTAL)", 2.5, C.verde)
        sonar("quita")
        for k, zb in ipairs(Superv.lista) do if zb == mejor then table.remove(Superv.lista, k); break end end
    end
    return true
end

-- ---------- cada cuadro ----------
function Superv.update(dt)
    if not (S and S.superv) or S.estado ~= "juego" then return end
    S.vida = S.vida or Superv.VMAX
    Superv.rojo = max(0, Superv.rojo - dt)
    Superv.inv = max(0, Superv.inv - dt)
    -- descansas y se llenan los corazones
    Superv.quieto = Superv.quieto + dt
    if Superv.quieto > 4 and S.vida < Superv.VMAX then
        Superv.cura = Superv.cura + dt
        if Superv.cura >= 3 then Superv.cura = 0; S.vida = S.vida + 1 end
    end
    -- pegarle a un zombi con R1 o B
    if IN.pres.r1 or IN.pres.b then Superv.golpeo = Superv.pegar() end
    -- salen zombis: muchos en las cuevas, poquitos afuera
    local yx, yy, yz = Superv.yo()
    local enCuevas = 0
    for _, zb in ipairs(Superv.lista) do if zb.z < 5 then enCuevas = enCuevas + 1 end end
    Superv.tCueva = Superv.tCueva - dt
    if Superv.tCueva <= 0 then
        Superv.tCueva = 2.5
        local cuevaGrande = abs(ISLAS[15].cx - yx) < 12 and abs(ISLAS[15].cy - yy) < 12 and S.cuevas and S.cuevas[15]
        if enCuevas < (cuevaGrande and 10 or 6) and #Superv.lista < (cuevaGrande and 13 or 9) then
            local x, y, z = Superv.lugar(true)
            if x then Superv.nuevo(x, y, z) end
        end
    end
    Superv.tSup = Superv.tSup - dt
    if Superv.tSup <= 0 then
        -- (ACTUALIZACION 2) en la noche salen MUCHOS zombis afuera; de dia casi nada
        local noche = Noche and Noche.esNoche()
        Superv.tSup = noche and 3 or 20
        if #Superv.lista - enCuevas < (noche and 7 or 1) and #Superv.lista < 12 then
            local x, y, z = Superv.lugar(false)
            if x then Superv.nuevo(x, y, z) end
        end
    end
    for k = #Superv.lista, 1, -1 do
        local zb = Superv.lista[k]
        -- (si te atraparon, la lista se vacio a media vuelta)
        if not zb then break end
        local dx, dy = yx - zb.x, yy - zb.y
        local d = sqrt(dx * dx + dy * dy)
        if d > 30 then table.remove(Superv.lista, k)
        else
            zb.golpe = max(0, zb.golpe - dt)
            zb.pega = max(0, zb.pega - dt)
            -- empujon de cuando le pegas
            if abs(zb.vx) + abs(zb.vy) > 0.1 then
                Superv.zmover(zb, zb.vx * dt, 0); Superv.zmover(zb, 0, zb.vy * dt)
                zb.vx, zb.vy = zb.vx * (1 - min(1, dt * 8)), zb.vy * (1 - min(1, dt * 8))
            end
            local mx, my = 0, 0
            if d < 11 and abs(yz - zb.z) < 4 then
                -- te persigue
                if d > 0.7 * (zb.k or 1) then mx, my = dx / d, dy / d end
                zb.ang = math.atan2(dy, dx)
                if d < 0.95 * (zb.k or 1) and abs(yz - zb.z) < 1.3 and zb.pega <= 0 then
                    zb.pega = 1.1
                    Superv.dano(zb.dano or 1, dx / max(d, 0.01), dy / max(d, 0.01))
                end
            else
                -- camina por ahi
                zb.t = zb.t - dt
                if zb.t <= 0 then zb.t = 1.5 + rnd() * 2.5; zb.anda = rnd() < 0.6; zb.ang = rnd() * 6.28 end
                if zb.anda then mx, my = cos(zb.ang), sin(zb.ang) end
            end
            zb.mueve = (mx ~= 0 or my ~= 0)
            if zb.mueve then
                local v = (zb.vel or 1.7) * dt
                local okx = Superv.zmover(zb, mx * v, 0)
                local oky = Superv.zmover(zb, 0, my * v)
                if not okx and not oky then zb.t = 0 end
                zb.paso = zb.paso + dt
            end
            zb.vz = max(-20, zb.vz - 28 * dt)
            local nz = zb.z + zb.vz * dt
            if Superv.zchoca(zb.x, zb.y, nz) then
                if zb.vz < 0 then zb.z = floor(nz) + 1 end
                zb.vz = 0
            else zb.z = nz end
            zb.suelo = zb.vz <= 0 and Superv.zchoca(zb.x, zb.y, zb.z - 0.06)
            if zb.z < -3 then table.remove(Superv.lista, k) end
        end
    end
end

-- ---------- dibujar ----------
Superv._ZM = {}
function Superv.cuboK(n, k, cx, cy, cz, sx, sy, sz, col, rot, px, py, pz, g)
    return cubo(n, cx * k, cy * k, cz * k, sx * k, sy * k, sz * k, col, rot, px, py, pz, g)
end
function Superv.dibujar3d()
    if not (S and S.superv) or #Superv.lista == 0 then return end
    asegurar(500 * #Superv.lista + 100)
    local n = 0
    local yx, yy = Superv.yo()
    for _, zb in ipairs(Superv.lista) do
        if abs(zb.x - yx) < 22 and abs(zb.y - yy) < 22 then
            local px, py, pz = zb.x, zb.z, zb.y
            local rot = zb.ang
            local paso = zb.mueve and sin(zb.paso * 9) * 0.5 or 0
            local g = zb.golpe > 0
            local k = zb.k or 1
            local piel, ropa = g and Superv._COL_Z.golpe or Superv._COL_Z.piel, g and Superv._COL_Z.golpe or Superv._COL_Z.ropa
            n = Superv.cuboK(n, k, 0, 0.3, -0.12, 0.2, 0.6, 0.18, Superv._COL_Z.pant, rot, px, py, pz, paso)
            n = Superv.cuboK(n, k, 0, 0.3, 0.12, 0.2, 0.6, 0.18, Superv._COL_Z.pant, rot, px, py, pz, -paso)
            n = Superv.cuboK(n, k, 0, 0.88, 0, 0.3, 0.58, 0.5, ropa, rot, px, py, pz)
            -- los brazos para adelante
            n = Superv.cuboK(n, k, 0.25, 1.05, -0.32, 0.55, 0.14, 0.14, piel, rot, px, py, pz)
            n = Superv.cuboK(n, k, 0.25, 1.05, 0.32, 0.55, 0.14, 0.14, piel, rot, px, py, pz)
            n = Superv.cuboK(n, k, 0, 1.4, 0, 0.44, 0.44, 0.44, piel, rot, px, py, pz)
            n = Superv.cuboK(n, k, 0.23, 1.46, -0.1, 0.02, 0.07, 0.08, Superv._COL_Z.ojo, rot, px, py, pz)
            n = Superv.cuboK(n, k, 0.23, 1.46, 0.1, 0.02, 0.07, 0.08, Superv._COL_Z.ojo, rot, px, py, pz)
            if zb.tipo == "minero" then
                -- casco de minero con lucecita
                n = Superv.cuboK(n, k, 0, 1.66, 0, 0.5, 0.1, 0.5, Superv._COL_Z.casco, rot, px, py, pz)
                n = Superv.cuboK(n, k, 0.26, 1.6, 0, 0.04, 0.08, 0.1, Superv._COL_Z.ojo, rot, px, py, pz)
            else
                -- el hongito que le salio en la cabeza
                n = Superv.cuboK(n, k, -0.05, 1.66, 0.1, 0.06, 0.1, 0.06, Superv._COL_Z.punto, rot, px, py, pz)
                n = Superv.cuboK(n, k, -0.05, 1.74, 0.1, 0.24, 0.08, 0.24, Superv._COL_Z.hongo, rot, px, py, pz)
            end
        end
    end
    V3.mZomb = hacerMesh(V3.mZomb, n)
    if V3.mZomb and n > 0 then lg.draw(V3.mZomb) end
end
-- en la vista de arriba
function Superv.dibujar2d()
    if not (S and S.superv) then return end
    for _, zb in ipairs(Superv.lista) do
        local u, v = vista(zb.x - 0.5, zb.y - 0.5)
        local sx, sy = proy(u, v, zb.z)
        local x, y = floor(sx + 8 - Cam.x), floor(sy + 4 - Cam.y)
        if x > -20 and x < W + 20 and y > -30 and y < H + 20 then
            local g = zb.golpe > 0
            local paso = zb.mueve and (floor(zb.paso * 8) % 2) or 0
            lg.setColor(0, 0, 0, 0.25); lg.ellipse("fill", x, y, 5, 2)
            color(Superv._COL_Z.pant)
            lg.rectangle("fill", x - 3, y - 4 - paso, 2, 4 + paso); lg.rectangle("fill", x + 1, y - 4 - (1 - paso), 2, 4 + (1 - paso))
            color(g and Superv._COL_Z.golpe or Superv._COL_Z.ropa); lg.rectangle("fill", x - 4, y - 10, 8, 7)
            color(g and Superv._COL_Z.golpe or Superv._COL_Z.piel); lg.rectangle("fill", x - 6, y - 9, 2, 2); lg.rectangle("fill", x + 4, y - 9, 2, 2)
            lg.rectangle("fill", x - 4, y - 17, 8, 7)
            color(Superv._COL_Z.ojo); lg.rectangle("fill", x - 2, y - 14, 1, 1); lg.rectangle("fill", x + 1, y - 14, 1, 1)
            color(Superv._COL_Z.hongo); lg.rectangle("fill", x - 1, y - 20, 4, 2)
            color(Superv._COL_Z.punto); lg.rectangle("fill", x, y - 18, 1, 1)
        end
    end
end
-- los corazones (con borde, uno junto al otro)
Superv._CORA = {".##.##.", "#rr#rr#", "#rrrrr#", ".#rrr#.", "..#r#..", "...#..."}
function Superv.corazon(x, y, lleno)
    for j, fila in ipairs(Superv._CORA) do
        for i = 1, #fila do
            local ch = fila:sub(i, i)
            if ch == "#" then lg.setColor(0.15, 0.05, 0.08)
            elseif ch == "r" then if lleno then lg.setColor(0.95, 0.2, 0.3) else lg.setColor(0.3, 0.25, 0.28) end end
            if ch ~= "." then lg.rectangle("fill", x + i - 1, y + j - 1, 1, 1) end
        end
    end
    if lleno then lg.setColor(1, 0.7, 0.75); lg.rectangle("fill", x + 1, y + 1, 1, 1) end
end
Superv._hudViejo = Dib.hud
function Dib.hud()
    Superv._hudViejo()
    if not (S and S.superv) then return end
    if Superv.rojo > 0 then lg.setColor(1, 0, 0, Superv.rojo); lg.rectangle("fill", 0, 0, W, H) end
    lg.setColor(0, 0, 0, 0.45); lg.rectangle("fill", 3, 27, Superv.VMAX * 8 + 4, 10)
    local tiembla = (S.vida <= 3 and floor(tiempo * 6) % 2 == 0) and 1 or 0
    for i = 1, Superv.VMAX do Superv.corazon(5 + (i - 1) * 8, 29 - ((i <= S.vida) and tiembla or 0), i <= (S.vida or 0)) end
end

-- ---------- escoger el modo ----------
Titulo.modo = 1
Superv._MODOS_J = {"MODO TRANQUILO", "MODO SUPERVIVENCIA"}
Superv._tUpd, Superv._tDib = Titulo.update, Titulo.dibujarCaja
function Titulo.update(dt)
    -- el modo se escoge cuando vas a hacer un mundo nuevo
    if (not Titulo.hay or Titulo.confirmar > 0) and (IN.pres.izq or IN.pres.der) then
        Titulo.modo = 3 - Titulo.modo; sonar("menu")
    end
    Superv._tUpd(dt)
end
-- (antes) este era el titulo con el textito "< MODO ... >"; ahora el titulo nuevo esta al final (busca MENU3)
function Titulo.dibujarCaja()
    Superv._tDib()
    if not Titulo.hay or Titulo.confirmar > 0 then
        local s = "<  " .. Superv._MODOS_J[Titulo.modo] .. "  >"
        lg.setColor(0, 0, 0, 0.55); lg.rectangle("fill", floor(W / 2 - textoAncho(s) / 2) - 5, 171, textoAncho(s) + 10, 12)
        textoCentro(s, 174, 1, Titulo.modo == 2 and C.rojo or C.verde)
    end
end
Superv._nuevaVieja = Partida.nueva
function Partida.nueva()
    Superv._nuevaVieja()
    S.superv = Titulo.modo == 2
    S.vida = Superv.VMAX
    S.cuevas = {}
    Superv.lista = {}
    if S.superv then Superv.cueva(1) end
end
-- en la pausa: Y prende o apaga la supervivencia
Superv._menuUpd, Superv._menuDib = Menu.update, Dib.menuCaja
function Menu.update()
    if IN.pres.y then
        S.superv = not S.superv
        Superv.lista = {}
        S.vida = S.vida or Superv.VMAX
        if S.superv then Superv.todasLasCuevas(); Fx.avisar("MODO SUPERVIVENCIA: CUIDADO CON LOS ZOMBIS!", 3, C.rojo)
        else Fx.avisar("MODO TRANQUILO: SIN ZOMBIS", 2.5, C.verde) end
        sonar("menu")
        return
    end
    Superv._menuUpd()
end
function Dib.menuCaja()
    Superv._menuDib()
    -- local s = "Y: " .. (S.superv and "MODO SUPERVIVENCIA (CON ZOMBIS)" or "MODO TRANQUILO (SIN ZOMBIS)")   (antes)
    -- lg.setColor(0, 0, 0, 0.75); lg.rectangle("fill", 14, H - 13, textoAncho(s) + 12, 11)   (antes)
    -- texto(s, 20, H - 10, 1, S.superv and C.rojo or C.verde)   (antes)
    MENU3.pausaModo()   -- (menu) el aviso del modo en un panel con el boton Y
end
-- ---------- guardar ----------
Superv._guardarViejo, Superv._cargarViejo = Partida.guardar, Partida.cargar
function Partida.guardar()
    Superv._guardarViejo()
    if not S then return end
    local c = {}
    for i in pairs(S.cuevas or {}) do c[#c + 1] = i end
    love.filesystem.write("superv.txt", (S.superv and "1" or "0") .. ";" .. (S.vida or Superv.VMAX) .. ";" .. table.concat(c, ",") .. ";" .. (S.zombis or 0))
end
function Partida.cargar()
    local ok = Superv._cargarViejo()
    if not ok then return ok end
    S.superv, S.vida, S.cuevas, S.zombis = false, Superv.VMAX, {}, 0
    Superv.lista = {}
    local t = love.filesystem.read("superv.txt")
    if t then
        local a, v, c, zz = t:match("^(%d);(%d+);([%d,]*);?(%d*)")
        S.superv = a == "1"
        S.vida = max(1, min(Superv.VMAX, tonumber(v) or Superv.VMAX))
        for i in tostring(c or ""):gmatch("%d+") do S.cuevas[tonumber(i)] = true end
        S.zombis = tonumber(zz) or 0
    end
    return ok
end
-- conectar al juego
Superv._updViejo = P.update
function P.update(dt)
    -- si le pegaste a un zombi, ese boton no rompe el bloque
    Superv.update(dt)
    if Superv.golpeo then
        Superv.golpeo = false
        if P.quitar then P.quitar = nil end
    end
    if IN.act.izq or IN.act.der or IN.act.arriba or IN.act.abajo or IN.act.r1 or IN.act.b then Superv.quieto = min(Superv.quieto, 2) end
    Superv._updViejo(dt)
end

-- =====================================================================
-- (ideas de Maximo) ACTUALIZACION 2: EL DIA Y LA NOCHE, LA CAMA, ESPADAS Y ARMADURAS
--   * El dia dura 4 minutos y la noche 2. En la noche todo se pone oscuro y salen MUCHOS zombis.
--   * Los faroles alejan a los zombis y los zombis no rompen bloques: haz tu BASE.
--   * La CAMA (TALLER): parate junto a ella y aprieta Y. En la noche duermes y se hace de dia;
--     y si los zombis te atrapan, apareces en tu cama.
--   * START > ARMAS: 5 espadas y 4 armaduras.
-- =====================================================================
Noche = {DURA = 360, dormir = 0, avisoNoche = false}
-- hora: 0 = amanece, 0.62 = anochece, 0.97 = ya va a amanecer
function Noche.factor()
    local h = (S and S.hora) or 0.2
    if h < 0.6 then return 0
    elseif h < 0.67 then return (h - 0.6) / 0.07
    elseif h < 0.94 then return 1
    else return max(0, 1 - (h - 0.94) / 0.06) end
end
function Noche.esNoche() local h = (S and S.hora) or 0.2; return h >= 0.64 and h < 0.97 end
function Noche.luz() return 1 - 0.58 * Noche.factor() end
Noche.NIE = {0.78, 0.89, 0.97}
function Noche.niebla(dia)
    local f = Noche.factor()
    local t = Noche.NIE
    t[1], t[2], t[3] = dia[1] + (0.04 - dia[1]) * f, dia[2] + (0.06 - dia[2]) * f, dia[3] + (0.16 - dia[3]) * f
    return t
end
-- la cama mas cerca (a 2 bloques)
function Noche.camaCerca()
    local fx, fy, fz = Superv.yo()
    local x0, y0, z0 = floor(fx), floor(fy), floor(fz + 1e-3)
    for z = max(0, z0 - 1), min(NZ - 1, z0 + 1) do
        for y = max(0, y0 - 2), min(N - 1, y0 + 2) do
            for x = max(0, x0 - 2), min(N - 1, x0 + 2) do
                if V[(z * N + y) * N + x + 1] == 24 then return x, y, z end
            end
        end
    end
end
function Noche.usarCama(x, y, z)
    -- el lugar donde apareces: arriba de la cama
    S.cama = {x, y, z + 1}
    if Noche.esNoche() then
        Noche.dormir = 2.2
        sonar("menu")
    else
        Fx.avisar("AQUI ES TU CASA! (SOLO PUEDES DORMIR EN LA NOCHE)", 3, C.verde)
        sonar("pone")
    end
end
function Noche.update(dt)
    if not S or S.estado ~= "juego" then return end
    -- durmiendo: la pantalla se pone negra y amanece
    if Noche.dormir > 0 then
        Noche.dormir = Noche.dormir - dt
        if Noche.dormir <= 0 then
            S.hora = 0.02
            S.noches = (S.noches or 0) + 1
            S.vida = Superv.VMAX
            -- los zombis de afuera se van
            for k = #Superv.lista, 1, -1 do if Superv.lista[k].z >= 5 then table.remove(Superv.lista, k) end end
            Fx.avisar("BUENOS DIAS! YA AMANECIO (DIA " .. (S.noches + 1) .. ")", 3, C.amarillo)
            sonar("isla")
        end
        return
    end
    local antes = Noche.esNoche()
    S.hora = ((S.hora or 0.1) + dt / Noche.DURA) % 1
    local ahora = Noche.esNoche()
    if ahora and not antes then
        if S.superv then Fx.avisar("LLEGO LA NOCHE! SALEN ZOMBIS: HAZ TU BASE CON FAROLES Y UNA CAMA", 5, C.rojo)
        else Fx.avisar("LLEGO LA NOCHE... HAZ UNA CAMA PARA DORMIR", 4, C.cian) end
        sonar("gira")
    elseif antes and not ahora then
        S.noches = (S.noches or 0) + 1
        Fx.avisar("YA AMANECIO! LOS ZOMBIS DE AFUERA SE ESCONDEN", 3, C.amarillo)
    end
    -- de dia los zombis de afuera se van escondiendo
    if not ahora then
        for k = #Superv.lista, 1, -1 do
            local zb = Superv.lista[k]
            if zb.z >= 5 and rnd() < dt * 0.12 then table.remove(Superv.lista, k) end
        end
    end
end

-- ---------- las armas ----------
Armas = {swing = 0, sel = 1}
Armas.L = {
    {n = "ESPADA DE MADERA", espada = 1, pide = {{9, 6}, {4, 1}}, col = {0.78, 0.58, 0.32}},
    {n = "ESPADA DE PIEDRA", espada = 2, pide = {{3, 10}, {9, 2}}, col = {0.66, 0.68, 0.74}},
    {n = "ESPADA DE CRISTAL", espada = 3, pide = {{7, 6}, {9, 2}}, col = {0.45, 0.95, 1}},
    {n = "ESPADA DE ORO", espada = 4, pide = {{8, 8}, {7, 2}}, col = {1, 0.82, 0.25}},
    {n = "ESPADA ARCOIRIS", espada = 5, pide = {{22, 8}, {8, 4}}, col = {1, 0.4, 0.8}, arcoiris = true},
    {n = "ARMADURA DE MADERA", arm = 1, pide = {{9, 14}}, col = {0.78, 0.58, 0.32}},
    {n = "ARMADURA DE PIEDRA", arm = 2, pide = {{3, 20}, {10, 4}}, col = {0.66, 0.68, 0.74}},
    {n = "ARMADURA DE CRISTAL", arm = 3, pide = {{7, 10}, {17, 4}}, col = {0.45, 0.95, 1}},
    {n = "ARMADURA DE ORO", arm = 4, pide = {{8, 12}, {21, 2}}, col = {1, 0.82, 0.25}},
}
Armas.DANO = {[0] = 1, 2, 3, 4, 6, 9}
function Armas.dano() return Armas.DANO[S.espada or 0] or 1 end
function Armas.espada() return Armas.L[S.espada or 0] end
function Armas.colEspada()
    local a = Armas.espada()
    if not a then return nil end
    if a.arcoiris then return ARCOIRIS[floor(tiempo * 6) % #ARCOIRIS + 1] end
    return a.col
end
function Armas.tiene(a) if a.espada then return (S.espada or 0) >= a.espada else return (S.armadura or 0) >= a.arm end end
function Armas.puede(a)
    if Armas.tiene(a) then return false end
    for _, p in ipairs(a.pide) do if Inv.hay(p[1]) < p[2] then return false end end
    return true
end
function Armas.hacer(a)
    if Armas.tiene(a) then Fx.avisar("YA TIENES ESA (O UNA MEJOR)", 1.5, C.gris); sonar("error"); return end
    if not Armas.puede(a) then Fx.avisar("TE FALTAN MATERIALES", 1.5, C.rojo); sonar("error"); return end
    for _, p in ipairs(a.pide) do Inv.quitar(p[1], p[2]) end
    if a.espada then S.espada = a.espada else S.armadura = a.arm end
    sonar("fabrica")
    Fx.avisar("HICISTE: " .. a.n .. "!", 2.5, C.verde)
end
-- la pestana ARMAS del menu
TABS[#TABS + 1] = "ARMAS"
Armas.TAB = #TABS
-- un dibujito de espada o de armadura
function Armas.icono(a, x, y)
    local c = a.arcoiris and ARCOIRIS[floor(tiempo * 6) % #ARCOIRIS + 1] or a.col
    if a.espada then
        lg.setColor(0.4, 0.25, 0.12); lg.rectangle("fill", x + 2, y + 12, 3, 3); lg.rectangle("fill", x + 1, y + 11, 5, 1)
        color(c); lg.rectangle("fill", x + 3, y + 1, 2, 10)
        lg.setColor(1, 1, 1, 0.6); lg.rectangle("fill", x + 3, y + 2, 1, 7)
    else
        color(c); lg.rectangle("fill", x + 1, y + 3, 12, 8); lg.rectangle("fill", x - 1, y + 3, 3, 4); lg.rectangle("fill", x + 12, y + 3, 3, 4)
        lg.setColor(0, 0, 0, 0.3); lg.rectangle("fill", x + 6, y + 3, 2, 8)
    end
end
Armas.menuUpd, Armas.menuDib = Menu.update, Dib.menuCaja
function Menu.update()
    if Menu.tab == Armas.TAB and not IN.pres.y then
        if IN.rep("arriba") then Armas.sel = (Armas.sel - 2) % #Armas.L + 1; sonar("menu") end
        if IN.rep("abajo") then Armas.sel = Armas.sel % #Armas.L + 1; sonar("menu") end
        if IN.pres.a then Armas.hacer(Armas.L[Armas.sel]); return end
    end
    Armas.menuUpd()
end
function Dib.menuCaja()
    Armas.menuDib()
    if Menu.tab ~= Armas.TAB then return end
    local ini = max(0, Armas.sel - 6)
    for k = 1, min(6, #Armas.L) do
        local i = k + ini
        local a = Armas.L[i]
        local y = 40 + (k - 1) * 26
        if i == Armas.sel then lg.setColor(0.3, 0.45, 0.8, 0.6); lg.rectangle("fill", 20, y - 3, W - 40, 24) end
        Armas.icono(a, 28, y + 1)
        local tiene = Armas.tiene(a)
        local extra = a.extra or a.espada and ("  GOLPE " .. Armas.DANO[a.espada]) or ("  CUIDA " .. a.arm * 15 .. "%")
        texto(a.n .. extra, 48, y + 2, 1, tiene and C.gris or (Armas.puede(a) and C.verde or C.crema))
        if tiene then texto("YA LA TIENES", 48, y + 11, 1, C.gris)
        else
            local xx = 48
            for _, p in ipairs(a.pide) do
                local tengo = Inv.hay(p[1])
                local s = p[2] .. " " .. B[p[1]].n .. " (" .. tengo .. ")"
                texto(s, xx, y + 11, 1, tengo >= p[2] and C.crema or C.rojo)
                xx = xx + textoAncho(s) + 12
            end
        end
    end
    if ini + 6 < #Armas.L then textoCentro("MAS ABAJO", 196, 1, C.gris) end
    textoCentro("A: HACER", H - 30, 1, C.amarillo)
end
-- la espada en la mano (3ra persona)
function Armas.dibujar3d()
    if not (S and (S.espada or 0) > 0 and V3.modo == 1 and P.fx) then return end
    asegurar(200)
    local px, py, pz = V3.posJugador()
    local rot = P.ang or 0
    local giro = -sin(min(1, Armas.swing / 0.3) * math.pi) * 1.6
    local c = Armas.colEspada()
    local n = 0
    n = cubo(n, 0.1, 0.78, 0.36, 0.08, 0.1, 0.08, {0.4, 0.25, 0.12}, rot, px, py, pz, giro)
    n = cubo(n, 0.1, 0.86, 0.36, 0.2, 0.04, 0.06, {0.4, 0.25, 0.12}, rot, px, py, pz, giro)
    n = cubo(n, 0.1, 1.2, 0.36, 0.07, 0.62, 0.1, c, rot, px, py, pz, giro)
    V3.mEsp = hacerMesh(V3.mEsp, n)
    if V3.mEsp then lg.draw(V3.mEsp) end
end

-- ---------- conectar al juego ----------
Noche.pUpd = P.update
function P.update(dt)
    Armas.swing = max(0, Armas.swing - dt)
    if IN.pres.r1 or IN.pres.b then Armas.swing = 0.3 end
    Noche.update(dt)
    if Noche.dormir > 0 then return end
    -- Y junto a tu cama: dormir (en vez de cavar)
    if IN.pres.y then
        local x, y, z = Noche.camaCerca()
        if x then Noche.usarCama(x, y, z); Noche.yBloq = true end
    end
    if Noche.yBloq then
        if IN.act.y then IN.pres.y = false; IN.act.y = false else Noche.yBloq = false end
    end
    Noche.pUpd(dt)
end
-- el cielo de noche: oscuro, con estrellas y luna
Noche.cieloViejo = Dib.cielo
function Dib.cielo()
    Noche.cieloViejo()
    if not (S and S.estado) then return end
    local f = Noche.factor()
    if f <= 0 then return end
    lg.setColor(0.02, 0.03, 0.12, f * 0.88); lg.rectangle("fill", 0, 0, W, H)
    for i = 1, 40 do
        local x = (i * 97 - Cam.x * 0.1) % W
        local y = (i * 53 - Cam.y * 0.1) % (H * 0.7)
        lg.setColor(1, 1, 0.9, f * (0.4 + (i % 3) * 0.2)); lg.rectangle("fill", floor(x), floor(y), 1, 1)
    end
    local mx, my = floor((W * 0.75 - Cam.x * 0.05) % W), floor(30 - Cam.y * 0.05) % H
    lg.setColor(0.95, 0.95, 0.85, f); lg.circle("fill", mx, my, 9)
    lg.setColor(0.02, 0.03, 0.12, f); lg.circle("fill", mx + 4, my - 2, 8)
end
Noche.hudViejo = Dib.hud
function Dib.hud()
    -- la vista de arriba tambien se pone oscura
    if not V3.activo() and Noche.factor() > 0 then lg.setColor(0.02, 0.03, 0.12, Noche.factor() * 0.5); lg.rectangle("fill", 0, 0, W, H) end
    -- la espada en la 1ra persona
    if V3.activo() and V3.modo == 2 and (S.espada or 0) > 0 then
        local c = Armas.colEspada()
        local a = 0.5 - sin(min(1, Armas.swing / 0.3) * math.pi) * 0.9
        lg.push(); lg.translate(W - 70, H - 20); lg.rotate(a)
        lg.setColor(0.4, 0.25, 0.12); lg.rectangle("fill", -4, -4, 8, 22); lg.rectangle("fill", -14, -8, 28, 6)
        color(c); lg.rectangle("fill", -6, -78, 12, 72)
        lg.setColor(1, 1, 1, 0.5); lg.rectangle("fill", -4, -74, 3, 60)
        lg.pop()
    end
    Noche.hudViejo()
    -- el sol o la luna y que hora es
    local y = (S.superv and 39 or 27)
    local noche = Noche.esNoche()
    lg.setColor(0, 0, 0, 0.45); lg.rectangle("fill", 3, y, 60, 10)
    if noche then lg.setColor(0.95, 0.95, 0.85); lg.circle("fill", 9, y + 5, 3); lg.setColor(0, 0, 0); lg.circle("fill", 10, y + 4, 2.5)
    else lg.setColor(1, 0.85, 0.3); lg.circle("fill", 9, y + 5, 3) end
    texto(noche and "NOCHE" or "DIA", 15, y + 2, 1, noche and C.cian or C.amarillo)
    -- la barrita: cuanto falta para que cambie
    local h = S.hora or 0
    lg.setColor(0.2, 0.2, 0.25); lg.rectangle("fill", 40, y + 4, 20, 2)
    lg.setColor(1, 1, 1); lg.rectangle("fill", 40 + floor(h * 19), y + 3, 1, 4)
    if (S.espada or 0) > 0 or (S.armadura or 0) > 0 then
        local s = ""
        if (S.espada or 0) > 0 then s = Armas.L[S.espada].n end
        if (S.armadura or 0) > 0 then s = s .. ((s ~= "") and " + " or "") .. "ARMADURA " .. S.armadura end
        lg.setColor(0, 0, 0, 0.45); lg.rectangle("fill", 3, y + 11, textoAncho(s) + 6, 10)
        texto(s, 6, y + 13, 1, C.crema)
    end
    -- junto a tu cama
    if S.estado == "juego" and Noche.dormir <= 0 and Noche.camaCerca() then
        local s = noche and "Y: DORMIR HASTA LA MANANA" or "Y: AQUI ES TU CASA (APARECES AQUI)"
        lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", floor(W / 2 - textoAncho(s) / 2) - 4, H - 34, textoAncho(s) + 8, 11)
        textoCentro(s, H - 32, 1, C.amarillo)
    end
    -- durmiendo
    if Noche.dormir > 0 then
        local a = min(1, (2.2 - Noche.dormir) / 0.6) * min(1, Noche.dormir / 0.4 + 0.3)
        lg.setColor(0, 0, 0.03, a); lg.rectangle("fill", 0, 0, W, H)
        textoCentro("Z Z Z", floor(H / 2 - 10 + sin(tiempo * 3) * 3), 2, C.cian)
        textoCentro("DURMIENDO...", floor(H / 2 + 14), 1, C.crema)
    end
end
-- la isla de las cuevas siempre trae su cueva grande (con muchos zombis en supervivencia)
Noche.meterViejo = Mundo.meterIsla
function Mundo.meterIsla(i, semilla)
    Noche.meterViejo(i, semilla)
    local is = ISLAS[i]
    if is and is.tipo == "cuevas" and S then
        if not (S.cuevas and S.cuevas[i]) then Superv.cueva(i) end
        -- tuneles de mas para todos lados
        local rng = love.math.newRandomGenerator((S.semilla or 1) + 4242)
        for t = 1, 4 do
            local a = t * 1.57 + rng:random() * 0.6
            local x, y, z = is.cx, is.cy, 2
            for k = 1, 9 do
                x, y = x + cos(a), y + sin(a)
                a = a + (rng:random() - 0.5) * 0.7
                for dx = 0, 1 do for zz = z, z + 1 do Superv.cavar(floor(x) + dx, floor(y), zz) end end
            end
        end
        Mundo.sucio = true
        if V3 and V3.todo then V3.todo() end
    end
end
-- ---------- el titulo: ACTUALIZACION 2 ----------
Noche.titDib = Titulo.dibujarCaja
function Titulo.dibujarCaja()
    Noche.titDib()
    local s = "ACTUALIZACION 4: SUPER BLOQUES!"
    local w = textoAncho(s) * 1 + 12
    local x = floor(W / 2 - w / 2)
    local y = 90 + floor(sin(tiempo * 3) * 2)
    lg.setColor(0.12, 0.45, 0.2); lg.rectangle("fill", x, y, w, 12); lg.setColor(1, 0.85, 0.3); lg.rectangle("line", x + 0.5, y + 0.5, w - 1, 11)
    texto(s, x + 6, y + 3, 1, C.amarillo)
    local s2 = "TEXTURAS NUEVAS, 14 BLOQUES, 9 ISLAS Y EL DOOMSDAY"
    lg.setColor(0.05, 0.1, 0.25, 0.75); lg.rectangle("fill", floor(W / 2 - textoAncho(s2) / 2) - 4, H - 24, textoAncho(s2) + 8, 11)
    textoCentro(s2, H - 22, 1, C.amarillo)
end
-- ---------- guardar ----------
Noche.guardarViejo, Noche.cargarViejo, Noche.nuevaVieja = Partida.guardar, Partida.cargar, Partida.nueva
function Partida.guardar()
    Noche.guardarViejo()
    if not S then return end
    local c = S.cama and (S.cama[1] .. "," .. S.cama[2] .. "," .. S.cama[3]) or ""
    love.filesystem.write("act2.txt", string.format("%.4f;%d;%d;%s;%d", S.hora or 0.1, S.espada or 0, S.armadura or 0, c, S.noches or 0))
end
function Partida.cargar()
    local ok = Noche.cargarViejo()
    if not ok then return ok end
    S.hora, S.espada, S.armadura, S.cama, S.noches = 0.1, 0, 0, nil, 0
    local t = love.filesystem.read("act2.txt")
    if t then
        local h, e, a, c, nn = t:match("^([%d%.]+);(%d+);(%d+);([%d,]*);?(%d*)")
        S.hora = (tonumber(h) or 0.1) % 1
        S.espada = max(0, min(#Armas.DANO, tonumber(e) or 0))
        S.armadura = max(0, min(#Armas.DANO - 1, tonumber(a) or 0))
        local x, y, z = tostring(c or ""):match("(%d+),(%d+),(%d+)")
        if x then S.cama = {tonumber(x), tonumber(y), tonumber(z)} end
        S.noches = tonumber(nn) or 0
    else
        Partida.aviso2 = true
    end
    -- un mundo de antes: la isla de las cuevas tambien trae su cueva si ya salio
    return ok
end
function Partida.nueva()
    Noche.nuevaVieja()
    S.hora, S.espada, S.armadura, S.cama, S.noches = 0.08, 0, 0, nil, 0
end

-- =====================================================================
-- (idea de Maximo) EL DOOMSDAY: un evento raro y epico
--   El cielo se pone rojo, suena la alarma y por 50 segundos LLUEVEN METEORITOS.
--   En supervivencia ademas llega una HORDA de zombis (aunque sea de dia).
--   Escondete bajo un techo! Si aguantas: premio grande y BLOQUES DOOMSDAY,
--   con los que haces la ESPADA DOOMSDAY (la mas fuerte, solo de aqui).
-- =====================================================================
Doom = {estado = nil, t = 0, lista = {}, booms = {}, sale = 0, horda = 0, espera = 900, finT = 0, DURA = 50}
-- (ACTUALIZACION 3) DOOMSITA: el mineral nuevo que cae del espacio con los meteoritos
B[25] = {n = "DOOMSITA", dur = 0.6, top = {0.16, 0.28, 0.66}, lado = {0.1, 0.15, 0.38}, brilla = true}
-- el TRONO DEL REY: solo te lo da el Rey del Fin cuando lo vences
B[26] = {n = "TRONO DEL REY", dur = 0.5, top = {1, 0.8, 0.2}, lado = {0.2, 0.32, 0.75}, tesoro = true}
ORDEN[#ORDEN + 1] = 25; ORDEN[#ORDEN + 1] = 26
table.insert(Armas.L, 6, {n = "ESPADA DOOMSITA", espada = 6, pide = {{25, 6}, {8, 6}}, col = {0.35, 0.65, 1}})
Armas.L[#Armas.L + 1] = {n = "ARMADURA DOOMSITA", arm = 5, pide = {{25, 8}, {8, 4}}, col = {0.3, 0.55, 1}}
Armas.DANO[6] = 12
Doom.CINE = 7.5
Doom.reyFin = 0; Doom.bajaT = 0
Doom._NATURAL = {[1] = true, [2] = true, [3] = true, [6] = true, [14] = true, [16] = true, [20] = true}
Doom._COL = {roca = {0.38, 0.2, 0.14}, fuego = {1, 0.5, 0.1}, brasa = {1, 0.85, 0.3}, humo = {0.3, 0.25, 0.25}}

function Doom.empezar()
    if Doom.estado then return end
    Doom.estado = "aviso"; Doom.t = Doom.CINE; Doom.lista = {}; Doom.booms = {}; Doom.sale = 1; Doom.horda = 2
    sonar("error"); sonar("gira")
    Fx.avisar("EL REY DEL FIN MANDA METEORITOS: ESCONDETE BAJO UN TECHO!", 4, C.rojo)
end

function Doom.terminar(gano, rey)
    Doom.estado = nil; Doom.lista = {}; Doom.rey = nil
    Doom.espera = rnd(900, 1500)
    if gano then
        S.dooms = (S.dooms or 0) + 1
        Inv.dar(25, 6); Inv.dar(8, 10); Inv.dar(7, 8); Inv.dar(22, 4)
        S.vida = Superv.VMAX
        -- la horda se va
        for k = #Superv.lista, 1, -1 do if Superv.lista[k].z >= 5 then table.remove(Superv.lista, k) end end
        Doom.finT = 5
        S.fiesta = 3
        sonar("isla")
        Fx.avisar("PREMIO: 6 DOOMSITAS + ORO, CRISTAL Y ARCOIRIS!", 5, C.amarillo)
        if rey then
            -- premio GIGANTE por vencer al Rey del Fin
            S.reyes = (S.reyes or 0) + 1
            Inv.dar(25, 12); Inv.dar(26, 1); Inv.dar(8, 15); Inv.dar(22, 8)
            Doom.finT = 0; Doom.reyFin = 6; S.fiesta = 6
            Fx.avisar("PREMIO GIGANTE: 18 DOOMSITAS, EL TRONO DEL REY, ORO Y ARCOIRIS!", 6, C.amarillo)
        end
    else
        Fx.avisar("EL DOOMSDAY SE CALMO. LA PROXIMA LO LOGRAS!", 4, C.crema)
    end
end

function Doom.duro(x, y, z)
    local fx, fy, fz = floor(x), floor(y), floor(z)
    if fx < 0 or fy < 0 or fx >= N or fy >= N then return false end
    if fz < 0 then return true end
    if fz >= NZ then return false end
    local id = V[(fz * N + fy) * N + fx + 1]
    return id ~= 0 and id ~= 15
end

function Doom.explota(m)
    Doom.booms[#Doom.booms + 1] = {x = m.x, y = m.y, z = m.z, t = 0.5, g = m.g}
    sonar("quita")
    local x, y, z = floor(m.x), floor(m.y), floor(m.z)
    if z >= 1 and z < NZ and rnd() < 0.4 and vox(x, y, z) == 0 and Doom._NATURAL[vox(x, y, z - 1)] then Mundo.poner(x, y, z, 25) end
    if S.superv then
        local yx, yy, yz = Superv.yo()
        local dx, dy = yx - m.x, yy - m.y
        local r = m.g and 2.4 or 1.7
        if dx * dx + dy * dy < r * r and abs(yz - m.z) < 2.2 then
            local d = max(0.01, sqrt(dx * dx + dy * dy))
            Superv.dano(m.g and 2 or 1, dx / d, dy / d)
        end
    end
end

function Doom.update(dt)
    for k = #Doom.booms, 1, -1 do
        local b = Doom.booms[k]
        b.t = b.t - dt
        if b.t <= 0 then table.remove(Doom.booms, k) end
    end
    if Doom.finT > 0 then Doom.finT = Doom.finT - dt end
    if Doom.reyFin > 0 then Doom.reyFin = Doom.reyFin - dt end
    if not Doom.estado then
        if S.jugado < 120 then return end
        Doom.espera = Doom.espera - dt
        if Doom.espera <= 0 then Doom.empezar() end
        return
    end
    Doom.t = Doom.t - dt
    if Doom.bajaT > 0 then Doom.bajaT = Doom.bajaT - dt end
    if Doom.estado == "jefe" then Doom.reyUpdate(dt); return end
    if Doom.estado == "aviso" then
        Superv.inv = max(Superv.inv, 0.3)
        if Doom.t <= 0 then Doom.estado = "activo"; Doom.t = Doom.DURA end
        return
    end
    local yx, yy = Superv.yo()
    -- llueven meteoritos cerca de ti (cada vez mas seguido)
    Doom.sale = Doom.sale - dt
    if Doom.sale <= 0 then
        local fuerza = 1 - Doom.t / Doom.DURA
        Doom.sale = 0.75 - fuerza * 0.4 + rnd() * 0.25
        for _ = 1, (rnd() < fuerza) and 2 or 1 do
            local x, y = yx + rnd() * 18 - 9, yy + rnd() * 18 - 9
            if x > 0.5 and y > 0.5 and x < N - 0.5 and y < N - 0.5 then
                Doom.lista[#Doom.lista + 1] = {x = x, y = y, z = NZ + 6, vx = rnd() * 2 - 1, vy = rnd() * 2 - 1, vz = -7, g = rnd() < 0.2, r = rnd() * 6}
            end
        end
    end
    for k = #Doom.lista, 1, -1 do
        local m = Doom.lista[k]
        m.vz = max(-16, m.vz - 9 * dt)
        m.x, m.y, m.z = m.x + m.vx * dt, m.y + m.vy * dt, m.z + m.vz * dt
        m.r = m.r + dt * 5
        if m.x < 0 or m.y < 0 or m.x >= N or m.y >= N then table.remove(Doom.lista, k)
        elseif Doom.duro(m.x, m.y, m.z) then
            m.z = floor(m.z) + 1
            Doom.explota(m); table.remove(Doom.lista, k)
        end
    end
    -- en supervivencia: la HORDA DOOMSDAY
    if S.superv then
        Doom.horda = Doom.horda - dt
        if Doom.horda <= 0 then
            Doom.horda = 4
            if #Superv.lista < 14 then
                local x, y, z = Superv.lugar(false)
                if x then Superv.nuevo(x, y, z, rnd() < 0.3 and "grandote" or "normal") end
            end
        end
    end
    if Doom.t <= 0 then Doom.llamarRey() end
end

-- ---------- dibujar los meteoritos ----------
function Doom.dibujar3d()
    Doom.reyDibujar3d()
    if #Doom.lista == 0 and #Doom.booms == 0 then return end
    asegurar(120 * (#Doom.lista + #Doom.booms) + 50)
    local n = 0
    local c = Doom._COL
    for _, m in ipairs(Doom.lista) do
        local s = m.g and 1.3 or 0.8
        n = cubo(n, 0, 0, 0, s, s, s, c.roca, m.r, m.x, m.z, m.y)
        n = cubo(n, 0, 0, 0, s * 0.6, s * 1.08, s * 0.6, c.brasa, m.r + 0.7, m.x, m.z, m.y)
        for k = 1, 4 do
            local q = s * (1 - k * 0.18)
            n = cubo(n, 0, 0, 0, q, q, q, k < 3 and c.fuego or c.humo, m.r * 0.5 + k, m.x - m.vx * k * 0.12, m.z + k * s * 0.8, m.y - m.vy * k * 0.12)
        end
    end
    for _, b in ipairs(Doom.booms) do
        local p = 1 - b.t / 0.5
        local s = (b.g and 3 or 2) * (0.4 + p)
        n = cubo(n, 0, 0, 0, s, s * 0.6, s, p < 0.5 and c.brasa or c.fuego, p * 3, b.x, b.z + s * 0.2, b.y)
    end
    V3.mDoom = hacerMesh(V3.mDoom, n)
    if V3.mDoom and n > 0 then lg.draw(V3.mDoom) end
end
function Doom.dibujar2d()
    local r = Doom.rey
    if r then
        local u, v = vista(r.x - 0.5, r.y - 0.5)
        local sx, sy = proy(u, v, r.z)
        Doom.reyDibujo(floor(sx + 8 - Cam.x) - 16, floor(sy + 4 - Cam.y) - 46, 1.25, r.golpe > 0, r.paso)
    end
    for _, m in ipairs(Doom.lista) do
        local u, v = vista(m.x - 0.5, m.y - 0.5)
        local sx, sy = proy(u, v, min(m.z, NZ + 4))
        local x, y = floor(sx + 8 - Cam.x), floor(sy + 4 - Cam.y)
        local q = m.g and 2 or 1
        for k = 4, 1, -1 do
            lg.setColor(1, 0.35 + k * 0.1, 0.1, 0.7 - k * 0.13)
            lg.rectangle("fill", x - 2 * q, y - k * 5 * q - 2 * q, 4 * q, 4 * q)
        end
        lg.setColor(1, 0.55, 0.1); lg.rectangle("fill", x - 4 * q, y - 4 * q, 8 * q, 8 * q)
        color(Doom._COL.roca); lg.rectangle("fill", x - 3 * q, y - 3 * q, 6 * q, 6 * q)
    end
    for _, b in ipairs(Doom.booms) do
        local u, v = vista(b.x - 0.5, b.y - 0.5)
        local sx, sy = proy(u, v, b.z)
        local p = 1 - b.t / 0.5
        lg.setColor(1, 0.6 - p * 0.4, 0.1, 1 - p)
        lg.circle("fill", floor(sx + 8 - Cam.x), floor(sy + 4 - Cam.y), (b.g and 16 or 10) * (0.3 + p))
    end
end

-- ---------- conectar al juego ----------
Doom._upd = P.update
function P.update(dt)
    Doom.update(dt)
    local pego = false
    if Doom.rey and S.estado == "juego" and (IN.pres.r1 or IN.pres.b) then pego = Doom.pegarRey() end
    Doom._upd(dt)
    if pego then P.quitar = nil end
end
Doom._perder = Superv.perder
function Superv.perder()
    Doom.rey = nil
    Doom._perder()
    if Doom.estado then Doom.terminar(false) end
end
Doom._d3 = Armas.dibujar3d
function Armas.dibujar3d()
    Doom._d3()
    Doom.dibujar3d()
end
Doom._d2 = Superv.dibujar2d
function Superv.dibujar2d()
    Doom._d2()
    Doom.dibujar2d()
end
Doom._hud = Dib.hud
function Dib.hud()
    if Doom.estado then
        lg.setColor(0.95, 0.08, 0.02, 0.16 + 0.06 * sin(tiempo * 6)); lg.rectangle("fill", 0, 0, W, H)
    end
    Doom._hud()
    if Doom.estado == "aviso" then Doom.pelicula(Doom.CINE - Doom.t); return end
    if Doom.bajaT > 0 then Doom.barras(min(1, Doom.bajaT * 2)); textoCentro("EL REY DEL FIN BAJA DEL CIELO...", H - 16, 1, C.rojo) end
    if Doom.estado == "jefe" and Doom.rey then
        local r = Doom.rey
        local w = W - 140
        lg.setColor(0.05, 0.05, 0.12, 0.9); lg.rectangle("fill", 70, 52, w, 16)
        lg.setColor(0.3, 0.55, 1); lg.rectangle("line", 70.5, 52.5, w - 1, 15)
        lg.setColor(0.9, 0.15, 0.1); lg.rectangle("fill", 73, 62, (w - 6) * max(0, r.vida) / r.max, 4)
        textoCentro("REY DEL FIN", 54, 1, C.crema)
        local s = "VENCE AL REY DEL FIN! (R1 O B: PEGAR)"
        lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", floor(W / 2 - textoAncho(s) / 2) - 4, 72, textoAncho(s) + 8, 10)
        textoCentro(s, 74, 1, C.amarillo)
    elseif Doom.estado then
        if floor(tiempo * 3) % 2 == 0 then
            local s = "!! DOOMSDAY !!"
            local w = textoAncho(s) * 2 + 12
            lg.setColor(0.2, 0, 0, 0.75); lg.rectangle("fill", floor(W / 2 - w / 2), 52, w, 18)
            textoCentro(s, 55, 2, C.rojo)
        end
        local s = ("AGUANTA: " .. max(0, math.ceil(Doom.t)) .. "   ESCONDETE BAJO UN TECHO")
        lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", floor(W / 2 - textoAncho(s) / 2) - 4, 72, textoAncho(s) + 8, 10)
        textoCentro(s, 74, 1, C.amarillo)
    elseif Doom.reyFin > 0 then
        Doom.barras(min(1, Doom.reyFin))
        lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", 0, 50, W, 46)
        textoArcoiris("DERROTASTE AL", 54, 2, true)
        textoArcoiris("REY DEL FIN!", 70, 2, true)
        textoCentro("REYES VENCIDOS: " .. (S.reyes or 0) .. "   DOOMSDAY: " .. (S.dooms or 0), 86, 1, C.crema)
    elseif Doom.finT > 0 then
        lg.setColor(0, 0, 0, 0.55); lg.rectangle("fill", 0, 52, W, 32)
        textoArcoiris("SOBREVIVISTE AL DOOMSDAY", 56, 2, true)
        textoCentro("DOOMSDAY SOBREVIVIDOS: " .. (S.dooms or 0), 74, 1, C.crema)
    end
end
-- sacudida suave de la pantalla
Doom._draw = love.draw
function love.draw()
    if Doom.estado == "activo" and S and S.estado == "juego" then
        local ox, oy = offX, offY
        offX, offY = ox + floor(sin(tiempo * 53) * 1.5 + 0.5), oy + floor(cos(tiempo * 47) * 1.5 + 0.5)
        Doom._draw()
        offX, offY = ox, oy
    else
        Doom._draw()
    end
end
-- ---------- guardar (aparte): cuantos Doomsday sobreviviste ----------
Doom._guardar, Doom._cargar, Doom._nueva = Partida.guardar, Partida.cargar, Partida.nueva
function Partida.guardar()
    Doom._guardar()
    if S then love.filesystem.write("doomsday.txt", (S.dooms or 0) .. ";" .. floor(Doom.espera) .. ";" .. (S.reyes or 0)) end
end
function Partida.cargar()
    local ok = Doom._cargar()
    if not ok then return ok end
    Doom.estado = nil; Doom.lista = {}; Doom.booms = {}; Doom.finT = 0; Doom.rey = nil; Doom.reyFin = 0; Doom.bajaT = 0
    local d = love.filesystem.read("doomsday.txt") or ""
    local a, b, c = d:match("^(%d+);(%-?%d+);?(%d*)")
    S.reyes = min(9999, tonumber(c) or 0)
    S.dooms = min(9999, tonumber(a) or 0)
    Doom.espera = max(60, min(3000, tonumber(b) or rnd(900, 1500)))
    return ok
end
function Partida.nueva()
    Doom._nueva()
    S.dooms = 0; S.reyes = 0; Doom.estado = nil; Doom.lista = {}; Doom.booms = {}; Doom.finT = 0; Doom.rey = nil; Doom.reyFin = 0; Doom.bajaT = 0
    Doom.espera = rnd(900, 1500)
end
-- el cielo y la niebla se ponen rojos
Doom._niebla = Noche.niebla
Doom._ROJO = {0.78, 0.16, 0.08}
function Noche.niebla(dia)
    local t = Doom._niebla(dia)
    if Doom.estado then
        local k = 0.55 + 0.1 * sin(tiempo * 4)
        local r = Doom._ROJO
        t[1], t[2], t[3] = t[1] + (r[1] - t[1]) * k, t[2] + (r[2] - t[2]) * k, t[3] + (r[3] - t[3]) * k
    end
    return t
end
Doom._cielo = Dib.cielo
function Dib.cielo()
    Doom._cielo()
    if Doom.estado and S then lg.setColor(0.8, 0.12, 0.05, 0.5 + 0.1 * sin(tiempo * 4)); lg.rectangle("fill", 0, 0, W, H) end
end

-- =====================================================================
-- (ACTUALIZACION 3) EL REY DEL FIN: el jefe final del Doomsday, en 3D
--   un rey robot gigante de metal azul oscuro, corona dorada de picos y ojos rojos
-- =====================================================================
Doom._RC = {met = {0.08, 0.11, 0.26}, met2 = {0.16, 0.24, 0.48}, azul = {0.3, 0.52, 0.95}, oro = {1, 0.8, 0.2},
    ojo = {1, 0.12, 0.08}, nucleo = {1, 0.3, 0.1}, golpe = {1, 0.9, 0.9}}
function Doom.llamarRey()
    Doom.lista = {}
    local yx, yy, yz = Superv.yo()
    for k = 0, 15 do
        local a = k * 0.785 + rnd() * 0.3
        local dd = k < 8 and 5 or 3
        local x, y = floor(yx + cos(a) * dd), floor(yy + sin(a) * dd)
        if x > 1 and y > 1 and x < N - 2 and y < N - 2 then
            local z = pararse(x, y, min(NZ, floor(yz) + 4))
            if z and z < NZ - 2 and not Libre.choca(x + 0.5, y + 0.5, z) and not Libre.choca(x + 0.5, y + 0.5, z + 1) then
                Doom.rey = {x = x + 0.5, y = y + 0.5, z = z + 5, vz = 0, vida = 80, max = 80, golpe = 0, pega = 1, paso = 0,
                    ang = math.atan2(yy - y, yx - x), pisa = 4, vx = 0, vy = 0, k = 2.2}
                Doom.estado = "jefe"; Doom.t = 120; Doom.bajaT = 2.5
                sonar("corona")
                Fx.avisar("EL REY DEL FIN BAJO! VENCELO!", 3.5, C.rojo)
                return
            end
        end
    end
    Doom.terminar(true)   -- no cupo: ganaste igual
end
function Doom.reyChoca(x, y, z)
    for _, d in ipairs({{0, 0}, {0.35, 0}, {-0.35, 0}, {0, 0.35}, {0, -0.35}}) do
        if Libre.choca(x + d[1], y + d[2], z) or Libre.choca(x + d[1], y + d[2], z + 1.5) then return true end
    end
    return false
end
function Doom.reyMover(r, dx, dy)
    local nx, ny = r.x + dx, r.y + dy
    if nx < 0.6 or ny < 0.6 or nx > N - 0.6 or ny > N - 0.6 then return false end
    -- (ACTUALIZACION 4) no camina hacia el vacio
    if not pararse(floor(nx), floor(ny), floor(r.z + 1e-3) + 1) then return false end
    if not Doom.reyChoca(nx, ny, r.z) then r.x, r.y = nx, ny; return true end
    local arriba = floor(r.z + 1e-3) + 1
    if r.suelo and not Doom.reyChoca(nx, ny, arriba) then r.z = arriba; r.x, r.y = nx, ny; return true end
    return false
end
function Doom.reyUpdate(dt)
    local r = Doom.rey
    if not r then Doom.terminar(true); return end
    if Doom.t <= 0 then Fx.avisar("EL REY DEL FIN SE CANSO Y SE FUE...", 3); Doom.terminar(true); return end
    r.golpe = max(0, r.golpe - dt); r.pega = max(0, r.pega - dt)
    local yx, yy, yz = Superv.yo()
    local dx, dy = yx - r.x, yy - r.y
    local d = max(0.01, sqrt(dx * dx + dy * dy))
    r.ang = math.atan2(dy, dx)
    -- empujon de cuando le pegas
    if abs(r.vx) + abs(r.vy) > 0.1 then
        Doom.reyMover(r, r.vx * dt, 0); Doom.reyMover(r, 0, r.vy * dt)
        r.vx, r.vy = r.vx * (1 - min(1, dt * 8)), r.vy * (1 - min(1, dt * 8))
    end
    -- camina hacia ti
    r.mueve = d > 1.3 and d < 24
    if r.mueve then
        local v = (r.vida < r.max / 2 and 1.7 or 1.25) * dt
        Doom.reyMover(r, dx / d * v, 0); Doom.reyMover(r, 0, dy / d * v)
        r.paso = r.paso + dt
    end
    -- gravedad
    r.vz = max(-20, r.vz - 28 * dt)
    local nz = r.z + r.vz * dt
    if Doom.reyChoca(r.x, r.y, nz) then
        if r.vz < -8 then sonar("quita") end
        if r.vz < 0 then r.z = floor(nz) + 1 end
        r.vz = 0
    else r.z = nz end
    r.suelo = r.vz <= 0 and Doom.reyChoca(r.x, r.y, r.z - 0.06)
    if r.z < -4 then
        -- si se cae al vacio, vuelve a bajar del cielo junto a ti
        local px, py = floor(yx), floor(yy)
        local z = pararse(px, py, NZ)
        if not z then Doom.terminar(true); return end
        r.x, r.y, r.z, r.vz = px + 0.5, py + 0.5, min(NZ - 2, z + 5), 0
    end
    -- te pega
    if d < 1.6 and abs(yz - r.z) < 2.5 and r.pega <= 0 then
        r.pega = 1.4
        if S.superv then Superv.dano(2, dx / d, dy / d)
        elseif V3.activo() and P.fx then for _ = 1, 6 do Libre.mover(dx / d * 0.15, dy / d * 0.15) end; Libre.fijar() end
        sonar("error")
    end
    -- pisoton: llama mas meteoritos cerca de ti
    r.pisa = r.pisa - dt
    if r.pisa <= 0 then
        r.pisa = r.vida < r.max / 2 and 3.5 or 5
        for _ = 1, 3 do
            Doom.lista[#Doom.lista + 1] = {x = yx + rnd() * 8 - 4, y = yy + rnd() * 8 - 4, z = NZ + 4, vx = 0, vy = 0, vz = -8, g = false, r = rnd() * 6}
        end
        Fx.avisar("EL REY DEL FIN LLAMA METEORITOS!", 1.5, C.rojo)
    end
    for k = #Doom.lista, 1, -1 do
        local m = Doom.lista[k]
        m.vz = max(-16, m.vz - 9 * dt)
        m.z = m.z + m.vz * dt
        if Doom.duro(m.x, m.y, m.z) then m.z = floor(m.z) + 1; Doom.explota(m); table.remove(Doom.lista, k) end
    end
end
-- le pegas con R1 o B (con la espada pega mas)
function Doom.pegarRey()
    local r = Doom.rey
    local yx, yy, yz = Superv.yo()
    local fx, fy
    if V3.activo() and P.fx then fx, fy = cos(V3.yaw), sin(V3.yaw) else fx, fy = P.dx, P.dy end
    local dx, dy = r.x - yx, r.y - yy
    local d = max(0.01, sqrt(dx * dx + dy * dy))
    if d > 3.4 + (S.espada or 0) * 0.15 or abs(r.z - yz) > 3 or (d > 1.2 and (dx * fx + dy * fy) / d < 0.3) then return false end
    r.vida = r.vida - (Armas and Armas.dano() or 1)
    r.golpe = 0.25
    r.vx, r.vy = dx / d * 3, dy / d * 3
    sonar("pica")
    if r.vida <= 0 then
        sonar("corona")
        Doom.terminar(true, true)
    end
    return true
end
function Doom.reyDibujar3d()
    local r = Doom.rey
    if not r then return end
    asegurar(40 * 30)
    local n = 0
    local c = Doom._RC
    local k, rot = r.k, r.ang
    local px, py, pz = r.x, r.z, r.y
    local g = r.golpe > 0
    local function col(x) return g and c.golpe or x end
    local p = r.mueve and sin(r.paso * 6) * 0.45 or 0
    local K = Superv.cuboK
    n = K(n, k, 0, 0.3, -0.15, 0.24, 0.6, 0.22, col(c.met), rot, px, py, pz, p)
    n = K(n, k, 0, 0.3, 0.15, 0.24, 0.6, 0.22, col(c.met), rot, px, py, pz, -p)
    n = K(n, k, 0, 0.9, 0, 0.38, 0.62, 0.64, col(c.met2), rot, px, py, pz)
    n = K(n, k, 0.005, 1.16, 0, 0.39, 0.08, 0.66, col(c.azul), rot, px, py, pz)
    n = K(n, k, 0.005, 0.66, 0, 0.39, 0.08, 0.66, col(c.azul), rot, px, py, pz)
    n = K(n, k, 0.2, 0.9, 0, 0.02, 0.18, 0.18, col(c.nucleo), rot, px, py, pz)
    n = K(n, k, 0, 0.95, -0.42, 0.2, 0.55, 0.18, col(c.met2), rot, px, py, pz, -p * 0.6)
    n = K(n, k, 0, 0.95, 0.42, 0.2, 0.55, 0.18, col(c.met2), rot, px, py, pz, p * 0.6)
    n = K(n, k, 0, 0.62, -0.42, 0.26, 0.16, 0.24, col(c.azul), rot, px, py, pz, -p * 0.6)
    n = K(n, k, 0, 0.62, 0.42, 0.26, 0.16, 0.24, col(c.azul), rot, px, py, pz, p * 0.6)
    n = K(n, k, 0, 1.42, 0, 0.42, 0.4, 0.42, col(c.met2), rot, px, py, pz)
    n = K(n, k, 0.215, 1.46, -0.1, 0.02, 0.07, 0.1, c.ojo, rot, px, py, pz)
    n = K(n, k, 0.215, 1.46, 0.1, 0.02, 0.07, 0.1, c.ojo, rot, px, py, pz)
    n = K(n, k, 0, 1.66, 0, 0.46, 0.1, 0.46, c.oro, rot, px, py, pz)
    for _, q in ipairs({{0.19, -0.19}, {0.19, 0.19}, {-0.19, -0.19}, {-0.19, 0.19}}) do
        n = K(n, k, q[1], 1.78, q[2], 0.08, 0.16, 0.08, c.oro, rot, px, py, pz)
    end
    n = K(n, k, 0.2, 1.82, 0, 0.08, 0.24, 0.08, c.oro, rot, px, py, pz)
    n = K(n, k, 0.235, 1.66, 0, 0.02, 0.06, 0.06, c.ojo, rot, px, py, pz)
    V3.mRey = hacerMesh(V3.mRey, n)
    if V3.mRey and n > 0 then lg.draw(V3.mRey) end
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

-- =====================================================================
-- (ACTUALIZACION 4: SUPER BLOQUES, pedido de Maximo: "cuando rompe, mejora la textura... mejora todo,
--  mas islas, mas bloques")
--   * TEXTURAS NUEVAS para todos los bloques (pasto con orillita, piedra, madera, ladrillos...)
--   * Sombritas suaves en las esquinas del mundo 3D
--   * Al romper: GRIETAS de verdad que crecen en el cubo, PEDACITOS 3D que brincan y el bloque
--     vuela hacia ti ("+1 PIEDRA"). Cada material suena distinto.
--   * 14 BLOQUES NUEVOS y 9 ISLAS NUEVAS (el mundo crece a 80 x 80)
--   * En 1ra persona ves el bloque en tu mano
-- Todo es original: colores, dibujos e islas hechos con codigo.
-- =====================================================================
Pro = {ped = {}, vuela = {}, letreros = {}}

-- ---------- 14 bloques nuevos ----------
B[27] = {n = "TRONCO ROSA", dur = 0.45, top = {0.95, 0.78, 0.8}, lado = {0.62, 0.36, 0.42}, aros = true}
B[28] = {n = "HOJAS ROSAS", dur = 0.12, top = {1, 0.62, 0.78}, trans = true}
B[29] = {n = "PIEDRA LUNAR", dur = 0.5, top = {0.72, 0.72, 0.82}}
B[30] = {n = "CUARZO ESTRELLA", dur = 0.6, top = {1, 0.95, 0.7}, brilla = true}
B[31] = {n = "ARENA ROJA", dur = 0.3, top = {0.88, 0.45, 0.25}}
B[32] = {n = "CACTUS", dur = 0.25, top = {0.45, 0.78, 0.35}, lado = {0.3, 0.62, 0.28}}
B[33] = {n = "GALLETA", dur = 0.25, top = {0.86, 0.64, 0.36}}
B[34] = {n = "CHOCOLATE", dur = 0.3, top = {0.42, 0.24, 0.14}}
B[35] = {n = "DULCE", dur = 0.25, top = {1, 0.95, 0.95}}
B[36] = {n = "CORAL", dur = 0.3, top = {1, 0.5, 0.5}}
B[37] = {n = "PERLA", dur = 0.5, top = {0.96, 0.95, 1}, brilla = true}
B[38] = {n = "SANDIA", dur = 0.3, top = {0.95, 0.3, 0.35}, lado = {0.25, 0.6, 0.25}}
B[39] = {n = "PIEDRA PULIDA", dur = 0.55, top = {0.72, 0.74, 0.8}}
B[40] = {n = "LAMPARA ESTRELLA", dur = 0.2, top = {1, 0.88, 0.4}}
for id = 27, 40 do ORDEN[#ORDEN + 1] = id end
RECETAS[#RECETAS + 1] = {da = 9, cant = 4, pide = {{27, 1}}}
RECETAS[#RECETAS + 1] = {da = 39, cant = 4, pide = {{3, 4}}}
RECETAS[#RECETAS + 1] = {da = 40, cant = 2, pide = {{30, 1}, {11, 1}}}
RECETAS[#RECETAS + 1] = {da = 35, cant = 2, pide = {{33, 1}, {34, 1}}}
RECETAS[#RECETAS + 1] = {da = 37, cant = 1, pide = {{36, 4}}}

-- ---------- 9 islas nuevas (el mundo ahora es de 80 x 80) ----------
ISLAS[#ISLAS + 1] = {n = "ISLA DE LOS CEREZOS", cx = 72, cy = 8, r = 5.6, tipo = "cerezos"}
ISLAS[#ISLAS + 1] = {n = "ISLA LUNAR", cx = 72, cy = 24, r = 5.6, tipo = "luna"}
ISLAS[#ISLAS + 1] = {n = "ISLA DE ROCA ROJA", cx = 72, cy = 40, r = 5.6, tipo = "roja"}
ISLAS[#ISLAS + 1] = {n = "ISLA DE DULCES", cx = 72, cy = 56, r = 5.8, tipo = "dulces"}
ISLAS[#ISLAS + 1] = {n = "ISLA DE CORAL", cx = 72, cy = 72, r = 5.6, tipo = "coral"}
ISLAS[#ISLAS + 1] = {n = "ISLA DEL JARDIN", cx = 56, cy = 72, r = 5.8, tipo = "jardin"}
ISLAS[#ISLAS + 1] = {n = "ISLA DEL TEMPLO", cx = 40, cy = 72, r = 5.8, tipo = "templo"}
ISLAS[#ISLAS + 1] = {n = "ISLA DE LAS ESTRELLAS", cx = 24, cy = 72, r = 5.6, tipo = "estrellas"}
ISLAS[#ISLAS + 1] = {n = "ISLA MAXIMOT", cx = 8, cy = 72, r = 6, tipo = "maximot"}
COFRE[#COFRE + 1] = {isla = 17, pide = {{20, 10}, {21, 4}}}
COFRE[#COFRE + 1] = {isla = 18, pide = {{27, 10}, {28, 10}}}
COFRE[#COFRE + 1] = {isla = 19, pide = {{29, 12}, {30, 4}}}
COFRE[#COFRE + 1] = {isla = 20, pide = {{31, 12}, {32, 6}}}
COFRE[#COFRE + 1] = {isla = 21, pide = {{33, 10}, {34, 10}}}
COFRE[#COFRE + 1] = {isla = 22, pide = {{36, 8}, {37, 3}}}
COFRE[#COFRE + 1] = {isla = 23, pide = {{38, 6}, {9, 20}}}
COFRE[#COFRE + 1] = {isla = 24, pide = {{39, 16}, {40, 4}}}
COFRE[#COFRE + 1] = {isla = 25, pide = {{40, 6}, {14, 20}}}

-- =====================================================================
-- LAS TEXTURAS: un dibujo de 16 x 16 para cada cara (lado 0: arriba, lado 1: los lados)
-- =====================================================================
do
    local function h(x, y, s) return ((x * 73 + y * 151 + s * 37) * 2654435761 % 1000) / 1000 end
    -- ruido suave que se repite cada 16 pixeles (para que los cubos peguen bien)
    local function vn(x, y, s, e)
        local p = 16 / e
        local gx, gy = floor(x / e), floor(y / e)
        local fx, fy = (x % e) / e, (y % e) / e
        local a = h(gx % p, gy % p, s); local b = h((gx + 1) % p, gy % p, s)
        local c = h(gx % p, (gy + 1) % p, s); local d = h((gx + 1) % p, (gy + 1) % p, s)
        local ab = a + (b - a) * fx
        return ab + (c + (d - c) * fx - ab) * fy
    end
    Pro.h, Pro.vn = h, vn
    local TEX = {"pasto", "tierra", "piedra", "tronco", "hojas", "arena", "cristal", "oro", "tablas", "ladrillo",
        "vidrio", "farol", "cofre", "nube", "flor", "nieve", "hielo", "hongo", "tallo", "basalto", "magma", "arcoiris",
        "tesoro", "cama", "doomsita", "trono", "tronco", "hojas", "luna", "cuarzo", "roja", "cactus", "galleta",
        "chocolate", "dulce", "coral", "perla", "sandia", "pulida", "lampara"}
    Pro.TEX = TEX
    local function estrella(x, y, cx, cy, r)
        local dx, dy = abs(x - cx), abs(y - cy)
        return (dx + dy * 0.45 <= r) or (dy + dx * 0.45 <= r)
    end
    -- regresa r, g, b, a de un pixel
    function Pro.px(id, x, y, lado)
        local b = B[id]
        local t = TEX[id] or "piedra"
        local c = (lado == 0) and b.top or (b.lado or b.top)
        local s = id * 7 + lado
        local n1, n2 = vn(x, y, s, 4), h(x, y, s)
        local k = 0.9 + n1 * 0.14 + (n2 - 0.5) * 0.1
        local r, g, bb, a = c[1] * k, c[2] * k, c[3] * k, 1
        local function pon(cc, kk) kk = kk or k; r, g, bb = cc[1] * kk, cc[2] * kk, cc[3] * kk end
        local function mul(m) r, g, bb = r * m, g * m, bb * m end
        local bisel = true
        if t == "pasto" or t == "nieve" then
            if lado == 0 then
                if t == "pasto" then
                    if n2 > 0.8 then mul(1.16) elseif n2 < 0.14 then mul(0.8) end
                    if vn(x, y, s + 3, 8) < 0.3 then mul(0.92) end
                else
                    if n2 > 0.93 then r, g, bb = 1, 1, 1 elseif n2 < 0.1 then mul(0.94) end
                end
            else
                local f = 3 + floor(h(x, 1, s) * 3)
                if t == "pasto" then
                    if n2 > 0.88 then mul(1.2) elseif n2 < 0.08 then mul(0.72) end
                    if y < f then pon(b.franja or b.top, 0.92 + n2 * 0.14) elseif y == f then pon(b.franja or b.top, 0.7) end
                else
                    if y < f then pon(b.top, 0.97 + n2 * 0.05) elseif y == f then pon(b.top, 0.84) end
                end
            end
        elseif t == "tierra" then
            if n2 > 0.88 then mul(1.25) elseif n2 < 0.09 then mul(0.7) end
            if h(floor(x / 2), floor(y / 2), s) > 0.9 then mul(0.85) end
        elseif t == "piedra" or t == "basalto" or t == "luna" then
            if n2 > 0.86 then mul(1.13) elseif n2 < 0.1 then mul(0.82) end
            if abs(vn(x, y, s + 5, 8) - 0.5) < 0.035 then mul(0.7) end
            if t == "basalto" then
                if lado == 1 and x % 4 == 0 then mul(0.72) end
                if lado == 0 and abs(vn(x, y, s + 9, 4) - 0.5) < 0.05 then mul(0.7) end
            elseif t == "luna" then
                for _, cr in ipairs({{4, 4, 2.6}, {11, 9, 2}, {5, 12, 1.5}}) do
                    local d = sqrt((x - cr[1]) ^ 2 + (y - cr[2]) ^ 2)
                    if d < cr[3] - 0.6 then mul(0.84) elseif d < cr[3] + 0.4 then mul((x + y < cr[1] + cr[2]) and 0.72 or 1.15) end
                end
            end
        elseif t == "tronco" then
            if lado == 0 then
                local e = sqrt((x - 7.5) ^ 2 + (y - 7.5) ^ 2) + (vn(x, y, s, 4) - 0.5) * 1.5
                if e > 6.6 then pon(b.lado, k) elseif floor(e / 1.5) % 2 == 0 then mul(0.84) end
                if e < 1 then mul(0.8) end
            else
                local o = floor(vn(x, y, s, 8) * 2)
                if (x + o) % 4 == 0 then mul(0.68) elseif (x + o) % 4 == 1 then mul(1.1) end
                if h(x, floor(y / 3), s) > 0.93 then mul(0.75) end
            end
        elseif t == "hojas" then
            local v = vn(x, y, s, 4)
            if v < 0.3 and n2 < 0.55 then a = 0 end
            if n2 > 0.8 then mul(1.25) elseif v < 0.45 then mul(0.78) end
            if id == 28 and n2 > 0.93 then r, g, bb = 1, 0.92, 0.96 end
            bisel = false
        elseif t == "arena" or t == "roja" then
            if (y + floor(sin(x * 0.8 + lado) * 1.3)) % 6 == 0 then mul(0.9) end
            if n2 > 0.9 then mul(1.1) elseif n2 < 0.06 then mul(0.84) end
            if t == "roja" and lado == 1 then
                local banda = floor((y + vn(x, y, s, 8) * 3) / 3) % 3
                if banda == 1 then mul(0.85) elseif banda == 2 then r, g, bb = r * 1.05, g * 1.12, bb * 1.25 end
            end
        elseif t == "cristal" or t == "cuarzo" then
            if (x + y) % 8 < 4 then mul(1.1) else mul(0.9) end
            if x == y or x + y == 15 then r, g, bb = min(1, r * 1.35), min(1, g * 1.35), min(1, bb * 1.35) end
            if t == "cuarzo" and estrella(x, y, 7.5, 7.5, 3.2) then r, g, bb = 1, 1, 0.85 end
            if n2 > 0.94 then r, g, bb = 1, 1, 1 end
        elseif t == "oro" then
            mul(1.12 - y * 0.018)
            local fila = floor(y / 8)
            if y % 8 == 7 or (x + fila * 8) % 16 == 0 then mul(0.72) end
            if (x - y) % 16 == 3 or (x - y) % 16 == 4 then r, g, bb = 1, 1, 0.8 end
        elseif t == "tablas" then
            local fila = floor(y / 4)
            if y % 4 == 3 then mul(0.66)
            elseif (x + fila * 6 + 3) % 16 == 0 then mul(0.72)
            elseif h(floor(x / 3), fila, s) > 0.5 and (x + fila) % 5 == 0 then mul(0.88) end
            mul(0.94 + h(0, fila, s) * 0.12)
            if y % 4 == 1 and ((x + fila * 6 + 2) % 16 == 0 or (x + fila * 6 + 4) % 16 == 0) then r, g, bb = 0.45, 0.42, 0.4 end
        elseif t == "ladrillo" then
            local fila = floor(y / 4)
            local col = floor((x + (fila % 2) * 4) / 8)
            if y % 4 == 3 or (x + (fila % 2) * 4) % 8 == 7 then pon({0.78, 0.74, 0.68}, 0.92 + n2 * 0.1)
            else mul(0.88 + h(col, fila, s) * 0.24); if y % 4 == 0 then mul(1.08) end end
            bisel = false
        elseif t == "vidrio" or t == "hielo" then
            a = (t == "vidrio") and 0.35 or 0.6
            if t == "hielo" and abs(vn(x, y, s, 8) - 0.5) < 0.04 then r, g, bb, a = 0.95, 1, 1, 0.9 end
            if (x - y == 3 or x - y == 4 or x - y == -6) and x < 12 then r, g, bb, a = 1, 1, 1, 0.8 end
            if t == "vidrio" and (x == 0 or y == 0 or x == 15 or y == 15) then r, g, bb, a = 0.82, 0.9, 0.95, 1 end
            bisel = false
        elseif t == "farol" or t == "lampara" then
            local d = sqrt((x - 7.5) ^ 2 + (y - 7.5) ^ 2)
            r, g, bb = min(1, c[1] * (1.3 - d * 0.05)), min(1, c[2] * (1.3 - d * 0.06)), min(1, c[3] * (1.2 - d * 0.06))
            if t == "farol" then
                if x < 2 or x > 13 or y < 2 or y > 13 or x == 7 or x == 8 then pon({0.35, 0.22, 0.1}, 0.85 + n2 * 0.2) end
            else
                if x == 0 or y == 0 or x == 15 or y == 15 then pon({0.55, 0.5, 0.65}) end
                if estrella(x, y, 7.5, 7.5, 3.6) then r, g, bb = 1, 1, 0.9 end
            end
        elseif t == "cofre" then
            if lado == 1 and (y == 7 or y == 8) then r, g, bb = 1, 0.85, 0.3 end
            if lado == 1 and y >= 7 and y <= 10 and x >= 6 and x <= 9 then r, g, bb = 1, 0.95, 0.5 end
            if lado == 0 and (x == 7 or x == 8) then r, g, bb = 1, 0.85, 0.3 end
            if estrella(x, y, 3.5, 3.5, 1.6) or estrella(x, y, 12, 12, 1.2) then r, g, bb = 1, 1, 1 end
        elseif t == "nube" then
            mul(0.96 + vn(x, y, s, 8) * 0.06)
            if vn(x, y, s + 2, 4) < 0.25 then mul(0.94) end
        elseif t == "hongo" then
            if lado == 1 and y > 11 then pon({0.95, 0.9, 0.78}) else
                for _, p in ipairs({{4, 4, 1.8}, {11, 6, 1.4}, {6, 11, 1.5}, {12, 12, 1}}) do
                    if (x - p[1]) ^ 2 + (y - p[2]) ^ 2 < p[3] ^ 2 then r, g, bb = 1, 0.97, 0.95 end
                end
            end
        elseif t == "tallo" then
            if lado == 1 and x % 3 == 0 then mul(0.9) end
            if lado == 0 and floor(sqrt((x - 7.5) ^ 2 + (y - 7.5) ^ 2) / 2) % 2 == 0 then mul(0.94) end
        elseif t == "magma" then
            local v = vn(x, y, s, 4)
            if abs(v - 0.5) < 0.1 then r, g, bb = 1, 0.6 + n2 * 0.3, 0.15
            elseif abs(v - 0.5) < 0.16 then r, g, bb = 0.85, 0.3, 0.08
            else r, g, bb = 0.32 * k, 0.12 * k, 0.07 * k end
        elseif t == "arcoiris" then
            local c2 = ARCOIRIS[floor((x + y) / 3) % 6 + 1]
            pon(c2, 0.95 + n2 * 0.1)
            if (x + y) % 3 == 0 then mul(1.08) end
        elseif t == "tesoro" or t == "trono" then
            if lado == 1 then
                if y == 2 or y == 13 or x == 2 or x == 13 then r, g, bb = 1, 0.88, 0.35 end
                if t == "tesoro" and y > 5 and y < 9 and x > 5 and x < 10 then r, g, bb = 0.95, 0.95, 0.9 end
            else
                if x == 7 or x == 8 or y == 7 or y == 8 then r, g, bb = 1, 0.92, 0.45 end
                if t == "trono" and x > 3 and x < 12 and y > 3 and y < 12 then pon({0.25, 0.4, 0.9}) end
            end
        elseif t == "cama" then
            if lado == 0 then
                if y < 5 then pon({0.97, 0.96, 0.92}, 0.95 + n2 * 0.08)
                elseif (x + y) % 6 == 0 then mul(0.85) end
            else
                if y > 11 then pon({0.55, 0.36, 0.2}) elseif y > 4 then pon({0.96, 0.94, 0.88}) end
            end
        elseif t == "doomsita" then
            local v = vn(x, y, s, 4)
            if v > 0.66 then r, g, bb = 0.35 + n2 * 0.2, 0.65 + n2 * 0.2, 1 end
            if n2 > 0.95 then r, g, bb = 1, 1, 1 end
        elseif t == "cactus" then
            if lado == 1 then
                if x % 4 == 0 then mul(0.7) elseif x % 4 == 1 then mul(1.15) end
                if n2 > 0.93 and x % 4 ~= 0 then r, g, bb = 0.98, 0.95, 0.8 end
            else
                if floor(sqrt((x - 7.5) ^ 2 + (y - 7.5) ^ 2) / 2) % 2 == 0 then mul(0.88) end
            end
        elseif t == "galleta" then
            if h(floor(x / 2), floor(y / 2), s) > 0.82 then r, g, bb = 0.3, 0.17, 0.1 end
            if n2 < 0.1 then mul(0.85) end
        elseif t == "chocolate" then
            local cx, cy = x % 8, y % 8
            if cx == 7 or cy == 7 then mul(0.7) elseif cx == 0 or cy == 0 then mul(1.25) end
        elseif t == "dulce" then
            if floor((x + y + lado * 2) / 3) % 2 == 0 then r, g, bb = 0.92 * k, 0.15 * k, 0.22 * k end
            if (x - y) % 16 == 2 then mul(1.15) end
        elseif t == "coral" then
            if vn(x, y, s, 4) > 0.6 then r, g, bb = r, g * 1.25, bb * 0.8 end
            if h(floor(x / 2), floor(y / 2), s) > 0.85 and (x + y) % 2 == 0 then mul(0.62) end
        elseif t == "perla" then
            local v = vn(x, y, s, 8)
            r, g, bb = r * (0.95 + v * 0.08), g * (0.93 + (1 - v) * 0.08), bb
            local d = sqrt((x - 5) ^ 2 + (y - 5) ^ 2)
            if d < 3 then r, g, bb = 1, 1, 1 end
        elseif t == "sandia" then
            if lado == 1 then
                if floor((x + sin(y * 0.7) * 1.5) / 3) % 2 == 0 then pon({0.15, 0.42, 0.18}) end
            else
                if x == 0 or y == 0 or x == 15 or y == 15 then pon({0.25, 0.6, 0.25})
                elseif x == 1 or y == 1 or x == 14 or y == 14 then pon({0.85, 0.95, 0.7})
                elseif (x * 5 + y * 3) % 11 == 0 and x > 2 and y > 2 then r, g, bb = 0.1, 0.08, 0.08 end
            end
        elseif t == "pulida" then
            mul(1.04 - y * 0.008)
            if x == 2 or y == 2 or x == 13 or y == 13 then mul(0.8) elseif x == 3 or y == 3 then mul(1.08) end
        end
        if bisel and a > 0.5 then
            if x == 0 or y == 0 then mul(1.12) elseif x == 15 or y == 15 then mul(0.72) end
        end
        return min(1, max(0, r)), min(1, max(0, g)), min(1, max(0, bb)), a
    end
end

-- texturas 3D nuevas (las mismas casillas que antes, dibujo nuevo)
do
    local crearViejo = V3.crearArte
    function V3.crearArte()
        crearViejo()
        local nB = #B
        local d = love.image.newImageData(16 * (nB * 2 + 1), 16)
        for id = 1, nB do
            local b = B[id]
            for lado = 0, 1 do
                local ox = ((id - 1) * 2 + lado) * 16
                for y = 0, 15 do for x = 0, 15 do
                    if b.flor then
                        local r, g, bb, a = 0, 0, 0, 0
                        if (x == 7 or x == 8) and y > 7 then r, g, bb, a = 0.3, 0.7, 0.3, 1 end
                        if y == 11 and (x == 9 or x == 10) then r, g, bb, a = 0.35, 0.75, 0.3, 1 end
                        if y == 10 and (x == 5 or x == 6) then r, g, bb, a = 0.35, 0.75, 0.3, 1 end
                        if abs(x - 7.5) + abs(y - 5) < 3.6 then r, g, bb, a = b.top[1], b.top[2] - lado * 0.2, b.top[3] + lado * 0.3, 1 end
                        if abs(x - 7.5) + abs(y - 5) < 1.2 then r, g, bb, a = 1, 0.95, 0.4, 1 end
                        d:setPixel(ox + x, y, min(1, r), min(1, g), min(1, bb), a)
                    else
                        d:setPixel(ox + x, y, Pro.px(id, x, y, lado))
                    end
                end end
            end
        end
        local blanco = nB * 2 * 16
        for y = 0, 15 do for x = 0, 15 do d:setPixel(blanco + x, y, 1, 1, 1, 1) end end
        V3.img = lg.newImage(d)
        V3.img:setFilter("nearest", "nearest")
        Pro.crearGrietas()
    end
end

-- texturas de la vista de arriba (los cubitos chuecos): misma idea, pegada en las 3 caras
do
    local crearViejo = Arte.crear
    function Arte.crear()
        crearViejo()
        local nB = #B
        local d = love.image.newImageData(16 * nB, 16 * 2)
        for id = 1, nB do
            local b = B[id]
            for v = 0, 1 do
                local ox, oy = (id - 1) * 16, v * 16
                for y = 0, 15 do for x = 0, 15 do
                    local px, py = x + 0.5, y + 0.5
                    local r, g, bb, a = 0, 0, 0, 0
                    if b.flor then
                        local cx, cy = 8, 6
                        if abs(px - cx) < 0.6 and py > cy and py < 12 then r, g, bb, a = 0.3, 0.7, 0.3, 1 end
                        if abs(px - cx) + abs(py - cy) < 3 then r, g, bb, a = b.top[1], b.top[2] - v * 0.2, b.top[3] + v * 0.3, 1 end
                        if abs(px - cx) + abs(py - cy) < 1.1 then r, g, bb, a = 1, 0.95, 0.4, 1 end
                    else
                        local cara, u, w
                        local s, t = (px - 8) / 8, (py - 4) / 4
                        if abs(s) + abs(t) <= 1 then cara, u, w = 0, (s + t + 1) / 2, (t - s + 1) / 2
                        elseif px < 8 and py >= 4 + px / 2 and py <= 12 + px / 2 then cara, u, w = 1, px / 8, (py - 4 - px / 2) / 8
                        elseif px >= 8 and py >= 8 - (px - 8) / 2 and py <= 16 - (px - 8) / 2 then cara, u, w = 2, (px - 8) / 8, (py - 8 + (px - 8) / 2) / 8 end
                        if cara then
                            local tx, ty = max(0, min(15, floor(u * 16))), max(0, min(15, floor(w * 16)))
                            r, g, bb, a = Pro.px(id, tx, ty, cara == 0 and 0 or 1)
                            local kk = (cara == 1) and 0.8 or ((cara == 2) and 0.64 or 1)
                            -- variacion de cada cubo (v) para que el piso no se vea repetido
                            kk = kk * (v == 1 and 0.97 or 1)
                            r, g, bb = r * kk, g * kk, bb * kk
                            local borde = (cara == 0 and abs(s) + abs(t) > 0.88) or (cara ~= 0 and (x == 0 or x == 15 or abs(px - 8) < 0.6))
                            if borde and a > 0 then r, g, bb = r * 0.8, g * 0.8, bb * 0.8 end
                        end
                    end
                    d:setPixel(ox + x, oy + y, r, g, bb, a)
                end end
            end
        end
        Arte.img:replacePixels(d)
    end
end

-- =====================================================================
-- SOMBRITAS EN LAS ESQUINAS (el mundo 3D se ve con mas profundidad)
-- =====================================================================
do
    local TRI2 = {2, 3, 4, 2, 4, 1}
    local ao = {1, 1, 1, 1}
    local AOK = {[0] = 1, 0.82, 0.68, 0.55}
    local function sol(x, y, z) if opaco(x, y, z) then return 1 end return 0 end
    function V3.armarTrozo(ti, tj)
        local x0, y0 = ti * TROZO, tj * TROZO
        local tw, inset = V3.tw, 0.02
        local pasadas = {0, 0}
        local hayVidrio = false
        for pasada = 1, 2 do
          if pasada == 1 or hayVidrio then
            local n = 0
            asegurar(TROZO * TROZO * NZ * 6)
            for y = y0, min(N, y0 + TROZO) - 1 do
                for x = x0, min(N, x0 + TROZO) - 1 do
                    local base = y * N + x + 1
                    for z = 0, NZ - 1 do
                        local id = V[z * N * N + base]
                        if id ~= 0 and pasada == 1 and B[id].vidrio then hayVidrio = true end
                        if id ~= 0 and ((pasada == 2) == (B[id].vidrio == true)) then
                            local b = B[id]
                            if b.flor then
                                asegurar(n + 12 + 64)
                                local u0 = (((id - 1) * 2) * 16 + inset) / tw
                                local u1 = (((id - 1) * 2 + 1) * 16 - inset) / tw
                                for li = 1, 2 do
                                    local p = FLOR[li]
                                    for t6 = 1, 6 do
                                        local k = TRI[t6]
                                        local q = buf[n]
                                        q.x, q.y, q.z = x + p[k][1], z + p[k][2], y + p[k][3]
                                        q.u, q.v = UV[k][1] == 0 and u0 or u1, UV[k][2] == 0 and 0.01 or 0.99
                                        q.r, q.g, q.b, q.a = 255, 255, 255, 255
                                        n = n + 1
                                    end
                                end
                            else
                                for _, cf in ipairs(CARAS) do
                                    local nx, ny, nz = cf[1], cf[2], cf[3]
                                    local vid = vox(x + nx, y + ny, z + nz)
                                    local ve = (vid ~= 0) and B[vid] or nil
                                    local tapa = ve and not ve.trans and not ve.flor
                                    if ve and ve.trans and vid == id then tapa = true end
                                    if z + nz < 0 then tapa = false end
                                    if not tapa then
                                        asegurar(n + 64)
                                        local t = (id - 1) * 2 + cf[6]
                                        local u0 = (t * 16 + inset) / tw
                                        local u1 = ((t + 1) * 16 - inset) / tw
                                        local s = cf[5] * 255
                                        local e = cf[4]
                                        local lx, ly, lz = x + nx, y + ny, z + nz
                                        for k = 1, 4 do
                                            local dx = e[k][1] == 1 and 1 or -1
                                            local dz = e[k][2] == 1 and 1 or -1
                                            local dy = e[k][3] == 1 and 1 or -1
                                            local s1, s2, cc
                                            if nx ~= 0 then s1, s2, cc = sol(lx, ly + dy, lz), sol(lx, ly, lz + dz), sol(lx, ly + dy, lz + dz)
                                            elseif ny ~= 0 then s1, s2, cc = sol(lx + dx, ly, lz), sol(lx, ly, lz + dz), sol(lx + dx, ly, lz + dz)
                                            else s1, s2, cc = sol(lx + dx, ly, lz), sol(lx, ly + dy, lz), sol(lx + dx, ly + dy, lz) end
                                            ao[k] = (s1 == 1 and s2 == 1) and 3 or (s1 + s2 + cc)
                                        end
                                        local tri = (ao[1] + ao[3] > ao[2] + ao[4]) and TRI2 or TRI
                                        for t6 = 1, 6 do
                                            local k = tri[t6]
                                            local q = buf[n]
                                            q.x, q.y, q.z = x + e[k][1], z + e[k][2], y + e[k][3]
                                            q.u, q.v = UV[k][1] == 0 and u0 or u1, UV[k][2] == 0 and 0.01 or 0.99
                                            local sh = floor(s * AOK[ao[k]])
                                            q.r, q.g, q.b, q.a = sh, sh, sh, 255
                                            n = n + 1
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
            local tr = V3.trozos[tj * NT + ti] or {}
            V3.trozos[tj * NT + ti] = tr
            tr[pasada] = hacerMesh(tr[pasada], n)
            pasadas[pasada] = n
          else
            local tr = V3.trozos[tj * NT + ti]
            if tr then tr[2] = nil end
          end
        end
        return pasadas[1] + pasadas[2]
    end
    -- un bloque cambia la sombrita de sus vecinos: tambien se arman los pedazos de al lado
    function V3.marcar(x, y)
        for dx = -1, 1 do for dy = -1, 1 do
            local ti, tj = floor((x + dx) / TROZO), floor((y + dy) / TROZO)
            if ti >= 0 and tj >= 0 and ti < NT and tj < NT then V3.sucios[tj * NT + ti] = true end
        end end
    end
end

-- =====================================================================
-- GRIETAS de verdad: 8 dibujos que van creciendo, pegados en las 6 caras del cubo
-- =====================================================================
function Pro.crearGrietas()
    local d = love.image.newImageData(16 * 8, 16)
    local orden = {}
    local rng = love.math.newRandomGenerator(4242)
    for ra = 1, 7 do
        local x, y = 7.5 + rng:random() * 1.5 - 0.75, 7.5 + rng:random() * 1.5 - 0.75
        local ang = (ra / 7) * math.pi * 2 + rng:random() * 0.6
        local largo = 6 + rng:random() * 4
        local retraso = (ra - 1) * 0.07
        for paso = 0, largo, 0.5 do
            local px, py = floor(x), floor(y)
            if px >= 0 and py >= 0 and px < 16 and py < 16 then
                local o = retraso + paso / largo * 0.55
                local kk = py * 16 + px
                if not orden[kk] or orden[kk] > o then orden[kk] = o end
            end
            ang = ang + (rng:random() - 0.5) * 0.9
            x, y = x + cos(ang) * 0.5, y + sin(ang) * 0.5
        end
    end
    for st = 1, 8 do
        local lim = st / 8
        for y = 0, 15 do for x = 0, 15 do
            local o = orden[y * 16 + x]
            local r, g, b, a = 0, 0, 0, 0
            if o and o <= lim then r, g, b, a = 0.08, 0.06, 0.06, 0.85
            else
                local o2 = (x > 0 and y > 0) and orden[(y - 1) * 16 + x - 1]
                if o2 and o2 <= lim then r, g, b, a = 1, 1, 1, 0.3 end
            end
            d:setPixel((st - 1) * 16 + x, y, r, g, b, a)
        end end
    end
    Pro.imgGrieta = lg.newImage(d)
    Pro.imgGrieta:setFilter("nearest", "nearest")
end
function Pro.meshGrieta(x, y, z, st)
    local key = x .. "," .. y .. "," .. z .. "," .. st
    if Pro.mGrieta and Pro.keyGrieta == key then return Pro.mGrieta end
    Pro.keyGrieta = key
    local L = {}
    local u0, u1 = (st - 1) * 16 / 128 + 0.002, st * 16 / 128 - 0.002
    for _, cf in ipairs(CARAS) do
        local e = cf[4]
        local sh = cf[5]
        for t6 = 1, 6 do
            local k = TRI[t6]
            L[#L + 1] = {x + 0.5 + (e[k][1] - 0.5) * 1.008, z + 0.5 + (e[k][2] - 0.5) * 1.008, y + 0.5 + (e[k][3] - 0.5) * 1.008,
                UV[k][1] == 0 and u0 or u1, UV[k][2] == 0 and 0.01 or 0.99, sh, sh, sh, 1}
        end
    end
    if not Pro.mGrieta then
        Pro.mGrieta = lg.newMesh(FORMATO, L, "triangles", "dynamic")
        Pro.mGrieta:setTexture(Pro.imgGrieta)
    else
        Pro.mGrieta:setVertices(L)
    end
    return Pro.mGrieta
end

-- =====================================================================
-- PEDACITOS 3D, el bloque que vuela hacia ti y los letreros "+1"
-- =====================================================================
do
    local function colorDe(id, lado)
        -- color promedio de un pedacito de la textura (para que los pedazos se parezcan al bloque)
        local x, y = rnd(1, 14), rnd(1, 14)
        local r, g, b, a = Pro.px(id, x, y, lado)
        if a < 0.5 then local c = B[id].top; return {c[1], c[2], c[3]} end
        return {r, g, b}
    end
    function Pro.pedazos(x, y, z, id, n, fuerza)
        local b = B[id]
        if not b then return end
        for i = 1, n do
            local col = colorDe(id, (i % 3 == 0) and 0 or 1)
            if b.flor then col = (i % 2 == 0) and {0.3, 0.7, 0.3} or {b.top[1], b.top[2], b.top[3]} end
            local a = rnd() * math.pi * 2
            local v = (fuerza or 1) * (1.2 + rnd() * 2)
            Pro.ped[#Pro.ped + 1] = {x = x + 0.2 + rnd() * 0.6, y = z + 0.2 + rnd() * 0.6, z = y + 0.2 + rnd() * 0.6,
                vx = cos(a) * v, vy = (2.5 + rnd() * 3) * (fuerza or 1), vz = sin(a) * v,
                t = 0.7 + rnd() * 0.6, s = 0.06 + rnd() * 0.09, c = col, rot = rnd() * 6}
        end
        while #Pro.ped > 90 do table.remove(Pro.ped, 1) end
    end
    function Pro.update(dt)
        for k = #Pro.ped, 1, -1 do
            local p = Pro.ped[k]
            p.t = p.t - dt
            if p.t <= 0 then table.remove(Pro.ped, k)
            else
                p.vy = p.vy - 18 * dt
                local nx, ny, nz = p.x + p.vx * dt, p.y + p.vy * dt, p.z + p.vz * dt
                if opaco(floor(nx), floor(nz), floor(ny - p.s / 2)) then
                    if p.vy < 0 then ny = floor(ny - p.s / 2) + 1 + p.s / 2; p.vy = -p.vy * 0.35; p.vx = p.vx * 0.6; p.vz = p.vz * 0.6
                    else p.vy = 0 end
                    if opaco(floor(nx), floor(nz), floor(ny)) then nx, nz = p.x, p.z; p.vx, p.vz = -p.vx * 0.3, -p.vz * 0.3 end
                end
                p.x, p.y, p.z = nx, ny, nz
                p.rot = p.rot + dt * 6
            end
        end
        -- el bloque que vuela hacia Maximot
        for k = #Pro.vuela, 1, -1 do
            local f = Pro.vuela[k]
            f.t = f.t + dt
            if f.t >= 0.55 then
                table.remove(Pro.vuela, k)
                local s = "+" .. f.cant .. " " .. B[f.id].n
                local jx, jy, jz = V3.posJugador()
                Pro.letreros[#Pro.letreros + 1] = {s = s, x = jx, y = jy + 2, z = jz, t = 1.1, id = f.id}
                while #Pro.letreros > 4 do table.remove(Pro.letreros, 1) end
            end
        end
        for k = #Pro.letreros, 1, -1 do
            local l = Pro.letreros[k]
            l.t = l.t - dt; l.y = l.y + dt * 0.8
            if l.t <= 0 then table.remove(Pro.letreros, k) end
        end
    end
    function Pro.dibujar3d()
        if #Pro.ped == 0 and #Pro.vuela == 0 then return end
        asegurar(36 * (#Pro.ped + #Pro.vuela) + 100)
        local n = 0
        for _, p in ipairs(Pro.ped) do
            local s = p.s * min(1, p.t * 3)
            n = cubo(n, 0, 0, 0, s, s, s, p.c, p.rot, p.x, p.y, p.z)
        end
        local jx, jy, jz = V3.posJugador()
        for _, f in ipairs(Pro.vuela) do
            local k = f.t / 0.55
            local sube = (k < 0.4) and (k / 0.4) * 0.6 or 0.6
            local e = (k < 0.4) and 0 or ((k - 0.4) / 0.6) ^ 2
            local x = f.x + (jx - f.x) * e
            local y = f.y + sube + (jy + 1 - f.y - sube) * e
            local z = f.z + (jz - f.z) * e
            local s = 0.3 * (1 - e * 0.6)
            local c = B[f.id].top
            local gira = f.t * 7
            n = cubo(n, 0, 0, 0, s, s, s, c, gira, x, y, z)
            local c2 = B[f.id].lado or c
            n = cubo(n, 0, -s * 0.3, 0, s * 1.02, s * 0.45, s * 1.02, c2, gira, x, y, z)
        end
        Pro.mPed = hacerMesh(Pro.mPed, n)
        if Pro.mPed then lg.setColor(1, 1, 1, 1); lg.draw(Pro.mPed) end
    end
end

-- se dibuja junto con lo demas del 3D (dentro de la pasada con profundidad)
do
    local armasViejo = Armas.dibujar3d
    function Armas.dibujar3d()
        armasViejo()
        local q = P.quitar
        if q and S.estado == "juego" and Pro.imgGrieta then
            local st = max(1, min(8, floor(q.p * 8) + 1))
            lg.setColor(1, 1, 1, 1)
            lg.draw(Pro.meshGrieta(q.x, q.y, q.z, st))
        end
        Pro.dibujar3d()
    end
end

-- letreros "+1" y el bloque en tu mano (1ra persona), encima del 3D
do
    local d3Viejo = V3.dibujar3d
    function V3.dibujar3d()
        d3Viejo()
        for _, l in ipairs(Pro.letreros) do
            local sx, sy = V3.aPantalla(l.x, l.y, l.z)
            if sx then
                local a = min(1, l.t * 3)
                local w = textoAncho(l.s, 1) + 14
                lg.setColor(0, 0, 0, 0.5 * a); lg.rectangle("fill", floor(sx - w / 2), floor(sy) - 2, w, 11)
                lg.setColor(1, 1, 1, a); icono(l.id, floor(sx - w / 2) + 1, floor(sy) - 2, 0.6)
                texto(l.s, floor(sx - w / 2) + 12, floor(sy), 1, C.amarillo, a)
            end
        end
        -- te caiste al vacio: la pantalla se pone oscura con estrellitas un momento
        if (Libre.vacioT or 0) > 0 then
            Libre.vacioT = Libre.vacioT - love.timer.getDelta()
            local a = min(1, Libre.vacioT / 0.6)
            lg.setColor(0.03, 0.03, 0.12, a * 0.85); lg.rectangle("fill", 0, 0, W, H)
            for i = 1, 30 do
                lg.setColor(1, 1, 0.8, a * (0.4 + (i % 3) * 0.2))
                lg.rectangle("fill", (i * 97) % W, (i * 53 + floor(tiempo * 40 * (1 + i % 3))) % H, 1 + i % 2, 1 + i % 2)
            end
        end
        if V3.modo == 2 and S and S.estado == "juego" and Inv.hay(S.sel) > 0 and not (Herr and Herr.enMano()) then
            local golpe = P.quitar and sin(tiempo * 22) * 6 or 0
            local camina = (P.anda or P.mov > 0) and sin(tiempo * 10) * 2 or 0
            lg.setColor(1, 1, 1, 1)
            icono(S.sel, W - 118 - golpe, H - 50 + abs(golpe) + camina, 3)
        end
    end
end

-- =====================================================================
-- SONIDOS: cada material suena distinto al picarlo y al romperlo
-- =====================================================================
do
    local GRUPO = {}
    for _, id in ipairs({3, 7, 8, 10, 20, 21, 25, 29, 30, 39}) do GRUPO[id] = "Piedra" end
    for _, id in ipairs({4, 9, 12, 13, 23, 24, 26, 27, 32}) do GRUPO[id] = "Madera" end
    for _, id in ipairs({11, 17, 37, 40}) do GRUPO[id] = "Vidrio" end
    Pro.GRUPO = GRUPO
    local cargarViejo = Son.cargar
    function Son.cargar()
        cargarViejo()
        local s = Son.sfx
        Pro.base = {quita = s.quita, pica = s.pica}
        s.quitaPiedra = generar(0.13, function(t, p) return ruido() * (1 - p) * 0.55 + cuadrada(170 - p * 60, t) * 0.45 * (1 - p) end, 0.2)
        s.picaPiedra  = generar(0.05, function(t, p) return ruido() * 0.5 * (1 - p) + cuadrada(420, t) * 0.5 * (1 - p) end, 0.11)
        s.quitaMadera = generar(0.11, function(t, p) return cuadrada(140 - p * 50, t) * 0.7 * (1 - p) + ruido() * 0.2 end, 0.17)
        s.picaMadera  = generar(0.045, function(t, p) return cuadrada(230, t) * (1 - p) * 0.8 + ruido() * 0.2 end, 0.1)
        s.quitaVidrio = generar(0.22, function(t, p) return (sin(t * 2 * math.pi * 1900) * 0.5 + sin(t * 2 * math.pi * 2650) * 0.3 + ruido() * 0.25) * (1 - p) end, 0.13)
        s.picaVidrio  = generar(0.04, function(t, p) return sin(t * 2 * math.pi * 2400) * (1 - p) end, 0.07)
        s.quitaSuave  = generar(0.1, function(t, p) return ruido() * (1 - p) * 0.8 end, 0.14)
        s.picaSuave   = generar(0.035, function(t, p) return ruido() * (1 - p) end, 0.07)
        s.pop = generar(0.06, function(t, p) return cuadrada(700 + p * 500, t) * (1 - p) end, 0.08)
    end
    function Pro.sonidos(id)
        if not Son.sfx.quitaSuave then return end
        local g = GRUPO[id] or "Suave"
        Son.sfx.quita = Son.sfx["quita" .. g]
        Son.sfx.pica = Son.sfx["pica" .. g]
    end
end

-- =====================================================================
-- ROMPER Y PONER con efectos
-- =====================================================================
do
    local romperViejo = P.romper
    function P.romper(x, y, z)
        local id = vox(x, y, z)
        Pro.sonidos(id)
        local antes = Inv.hay(B[id] and (B[id].da or id) or id)
        romperViejo(x, y, z)
        if id ~= 0 and B[id] then
            Pro.pedazos(x, y, z, id, 10, 1)
            local da = B[id].da or id
            local gano = Inv.hay(da) - antes
            if gano > 0 and not B[id].tesoro then
                Pro.vuela[#Pro.vuela + 1] = {id = da, cant = gano, x = x + 0.5, y = z + 0.35, z = y + 0.5, t = 0}
                while #Pro.vuela > 6 do table.remove(Pro.vuela, 1) end
            end
            if not V3.activo() then
                local u, v = vista(x, y)
                local sx, sy = proy(u, v, z)
                Fx.chispas(sx + 8, sy + 6, B[id].lado or B[id].top, 6, 60)
            end
        end
    end
    local updViejo = P.update
    function P.update(dt)
        local tx, ty, tz, antes
        if S and S.estado == "juego" and (IN.act.l1 or IN.act.a) and P.objetivoPoner then
            tx, ty, tz = P.objetivoPoner()
            if tx then antes = vox(tx, ty, tz) end
        end
        updViejo(dt)
        if tx and antes == 0 then
            local id = vox(tx, ty, tz)
            if id ~= 0 then Pro.pedazos(tx, ty, tz, id, 5, 0.35); Pro.puestos = (Pro.puestos or 0) + 1 end
        end
        local q = P.quitar
        if q then Pro.sonidos(vox(q.x, q.y, q.z)) end
    end
    local fxViejo = Fx.update
    function Fx.update(dt)
        fxViejo(dt)
        Pro.update(dt)
    end
end

-- =====================================================================
-- LAS 9 ISLAS NUEVAS
-- =====================================================================
do
    local NUEVAS = {cerezos = true, luna = true, roja = true, dulces = true, coral = true, jardin = true, templo = true, estrellas = true, maximot = true}
    local islaVieja = Mundo.isla
    function Mundo.isla(i, semilla)
        local is = ISLAS[i]
        if not NUEVAS[is.tipo] then return islaVieja(i, semilla) end
        local T = is.tipo
        local rng = love.math.newRandomGenerator(semilla + i * 977)
        local nz = love.math.noise
        local o = rng:random() * 100
        local L, top = {}, {}
        local function pon(x, y, z, id) if z >= 0 and z < NZ and x >= 1 and y >= 1 and x < N - 1 and y < N - 1 then L[#L + 1] = {x, y, z, id} end end
        local base = 6
        for y = floor(is.cy - is.r - 2), floor(is.cy + is.r + 2) do
            for x = floor(is.cx - is.r - 2), floor(is.cx + is.r + 2) do
                local dx, dy = x - is.cx, y - is.cy
                local d = sqrt(dx * dx + dy * dy) / (is.r * (0.85 + nz(x * 0.3 + o, y * 0.3) * 0.3))
                if d <= 1 and x >= 1 and y >= 1 and x < N - 1 and y < N - 1 then
                    local alto = base + floor((1 - d * d) * 2.5 + nz(x * 0.2 + o, y * 0.2 + o) * 1.5)
                    if T == "luna" or T == "templo" or T == "maximot" then alto = base + floor((1 - d * d) * 1.5 + nz(x * 0.2 + o, y * 0.2 + o) * 0.8) end
                    local fondo = base - floor((1 - d) * 6 + rng:random() * 1.5)
                    top[y * N + x] = alto
                    for z = fondo, alto do
                        local prof = alto - z
                        local id
                        if T == "luna" then
                            id = (prof <= 2) and 29 or 3
                            if prof >= 1 and rng:random() < 0.1 then id = 30 end
                        elseif T == "roja" then
                            id = (prof <= 3) and 31 or 3
                        elseif T == "dulces" then
                            id = (prof == 0) and 33 or ((prof <= 2) and 34 or 33)
                        elseif T == "coral" then
                            id = (prof <= 1) and 6 or 36
                            if prof >= 2 and rng:random() < 0.06 then id = 37 end
                        elseif T == "estrellas" then
                            id = (prof == 0) and 14 or ((prof <= 1) and 29 or 3)
                            if prof >= 2 and rng:random() < 0.12 then id = 30 end
                        elseif T == "templo" then
                            id = (prof == 0) and 1 or ((prof <= 1) and 2 or 39)
                        else
                            id = (prof == 0) and 1 or ((prof <= 2) and 2 or 3)
                        end
                        pon(x, y, z, id)
                    end
                end
            end
        end
        local function alto(x, y) return top[y * N + x] end
        local cand = {}
        for k in pairs(top) do cand[#cand + 1] = k end
        table.sort(cand)
        local function alAzar() local k = cand[rng:random(1, #cand)]; return k % N, floor(k / N) end
        local usado = {}
        local function libre(x, y, r)
            for yy = y - r, y + r do for xx = x - r, x + r do if usado[yy * N + xx] then return false end end end
            return alto(x, y) and sqrt((x - is.cx) ^ 2 + (y - is.cy) ^ 2) < is.r - 1
        end
        local function marcar(x, y, r)
            r = r or 0
            for yy = y - r, y + r do for xx = x - r, x + r do usado[yy * N + xx] = true end end
        end
        local function varias(cuantas, r, fn)
            for _ = 1, 120 do
                if cuantas <= 0 then break end
                local x, y = alAzar()
                if libre(x, y, r) then fn(x, y, alto(x, y)); marcar(x, y); cuantas = cuantas - 1 end
            end
        end
        local function arbol(x, y, h, tronco, hojas, grande)
            local t = 4 + rng:random(0, 1)
            for z = h + 1, h + t do pon(x, y, z, tronco) end
            local R = grande and 3 or 2
            for yy = y - R, y + R do for xx = x - R, x + R do
                local dd = abs(xx - x) + abs(yy - y)
                if dd > 0 and dd <= R then pon(xx, yy, h + t - 1, hojas) end
                if dd > 0 and abs(xx - x) <= R - 1 and abs(yy - y) <= R - 1 then pon(xx, yy, h + t, hojas) end
                if dd <= R - 1 then pon(xx, yy, h + t + 1, hojas) end
            end end
        end
        local cx, cy = floor(is.cx), floor(is.cy)
        marcar(cx, cy, 1)
        local hc = alto(cx, cy) or base
        if T == "cerezos" then
            varias(6, 2, function(x, y, h) arbol(x, y, h, 27, 28, true) end)
            varias(14, 0, function(x, y, h) pon(x, y, h + 1, 15) end)
            varias(6, 0, function(x, y, h) pon(x, y, h + 1, 28) end)
        elseif T == "luna" then
            -- crateres
            for _ = 1, 3 do
                local x, y = alAzar()
                for yy = y - 1, y + 1 do for xx = x - 1, x + 1 do
                    local h = alto(xx, yy)
                    if h and not (xx == cx and yy == cy) then pon(xx, yy, h, 0) end
                end end
            end
            varias(5, 1, function(x, y, h) for z = h + 1, h + rng:random(1, 3) do pon(x, y, z, 30) end end)
            -- un cohete
            for z = hc + 1, hc + 4 do pon(cx, cy, z, 39) end
            pon(cx, cy, hc + 5, 40)
            pon(cx - 1, cy, hc + 1, 10); pon(cx + 1, cy, hc + 1, 10); pon(cx, cy - 1, hc + 1, 10); pon(cx, cy + 1, hc + 1, 10)
        elseif T == "roja" then
            varias(7, 1, function(x, y, h) for z = h + 1, h + rng:random(2, 4) do pon(x, y, z, 32) end end)
            -- una meseta en medio con un tesoro arriba
            for yy = cy - 1, cy + 1 do for xx = cx - 1, cx + 1 do for z = hc + 1, hc + 3 do pon(xx, yy, z, 31) end end end
            pon(cx, cy, hc + 4, 23)
            varias(3, 1, function(x, y, h) for z = h + 1, h + rng:random(3, 5) do pon(x, y, z, 31) end end)
        elseif T == "dulces" then
            -- casita de galleta con techo de chocolate
            for yy = cy - 2, cy + 2 do for xx = cx - 2, cx + 2 do
                local orilla = abs(xx - cx) == 2 or abs(yy - cy) == 2
                if orilla then for z = hc + 1, hc + 2 do pon(xx, yy, z, 33) end end
                pon(xx, yy, hc + 3, 34)
            end end
            pon(cx, cy + 2, hc + 1, 0); pon(cx, cy + 2, hc + 2, 0)
            pon(cx, cy, hc + 4, 34)
            marcar(cx, cy, 2)
            -- bastones de dulce y paletas
            varias(4, 1, function(x, y, h) for z = h + 1, h + 3 do pon(x, y, z, 35) end; pon(x + 1, y, h + 4, 35); pon(x, y, h + 4, 35) end)
            varias(3, 2, function(x, y, h)
                for z = h + 1, h + 3 do pon(x, y, z, 19) end
                for dx = -1, 1 do for dz = 0, 2 do pon(x + dx, y, h + 4 + dz, (dx == 0 and dz == 1) and 22 or 35) end end
            end)
            varias(5, 0, function(x, y, h) pon(x, y, h + 1, 34) end)
        elseif T == "coral" then
            varias(7, 1, function(x, y, h)
                local alt = rng:random(2, 4)
                for z = h + 1, h + alt do pon(x, y, z, 36) end
                pon(x + 1, y, h + alt, 36); pon(x - 1, y, h + alt - 1, 36); pon(x, y + 1, h + alt + 1 > NZ - 1 and h + alt or h + alt + 1, 36)
            end)
            varias(5, 0, function(x, y, h) pon(x, y, h + 1, 37) end)
            varias(1, 1, function(x, y, h) pon(x, y, h + 1, 23) end)
        elseif T == "jardin" then
            -- huerto con cerca de tablas y sandias
            for yy = cy - 3, cy + 3 do for xx = cx - 3, cx + 3 do
                local h = alto(xx, yy)
                if h then
                    if abs(xx - cx) == 3 or abs(yy - cy) == 3 then
                        if not (xx == cx and yy == cy + 3) then pon(xx, yy, h + 1, 9) end
                    else
                        pon(xx, yy, h, 2)
                        if (xx + yy) % 2 == 0 then pon(xx, yy, h + 1, 38) end
                    end
                end
            end end
            marcar(cx, cy, 4)
            varias(3, 2, function(x, y, h) arbol(x, y, h, 4, 5) end)
            varias(14, 0, function(x, y, h) pon(x, y, h + 1, 15) end)
        elseif T == "templo" then
            -- piramide de escalones de piedra pulida con una lampara arriba y un tesoro adentro
            for k = 0, 2 do
                local R = 3 - k
                for yy = cy - R, cy + R do for xx = cx - R, cx + R do pon(xx, yy, hc + 1 + k, 39) end end
            end
            pon(cx, cy, hc + 4, 40)
            pon(cx, cy, hc + 1, 23)
            for k = 1, 3 do pon(cx, cy + k, hc + 1, 0) end
            pon(cx, cy + 3, hc + 2, 0)
            marcar(cx, cy, 4)
            varias(4, 1, function(x, y, h) for z = h + 1, h + 3 do pon(x, y, z, 39) end; pon(x, y, h + 4, 12) end)
        elseif T == "estrellas" then
            varias(6, 1, function(x, y, h) for z = h + 1, h + rng:random(1, 3) do pon(x, y, z, 30) end end)
            varias(4, 1, function(x, y, h) pon(x, y, h + 1, 9); pon(x, y, h + 2, 40) end)
            -- nubecitas con lamparas
            for _ = 1, 3 do
                local x, y = alAzar()
                local h = alto(x, y)
                if h and h + 5 < NZ - 1 then
                    for yy = y - 1, y + 1 do for xx = x - 1, x + 1 do pon(xx, yy, h + 5, 14) end end
                    pon(x, y, h + 6, 40)
                end
            end
            pon(cx, cy, hc + 1, 40)
        elseif T == "maximot" then
            -- LA ESTATUA GIGANTE DE MAXIMOT (de cubos)
            local h = hc
            for _, yy in ipairs({cy, cy + 1}) do
                for z = h + 1, h + 3 do pon(cx - 1, yy, z, 25); pon(cx + 1, yy, z, 25) end
                for xx = cx - 1, cx + 1 do for z = h + 4, h + 6 do pon(xx, yy, z, 31) end end
                for z = h + 4, h + 6 do pon(cx - 2, yy, z, 6); pon(cx + 2, yy, z, 6) end
                for xx = cx - 1, cx + 1 do for z = h + 7, h + 9 do pon(xx, yy, z, 6) end end
            end
            for xx = cx - 1, cx + 1 do for z = h + 7, h + 9 do pon(xx, cy - 1, z, 6) end end
            pon(cx - 1, cy - 1, h + 8, 20); pon(cx + 1, cy - 1, h + 8, 20)
            for yy = cy - 2, cy + 1 do for xx = cx - 1, cx + 1 do pon(xx, yy, h + 10, 25) end end
            marcar(cx, cy, 3)
            varias(4, 2, function(x, y, hh) arbol(x, y, hh, 4, 5) end)
            varias(12, 0, function(x, y, hh) pon(x, y, hh + 1, 15) end)
        end
        return L
    end
end

-- =====================================================================
-- un mundo de antes (64 x 64) se acomoda igualito en el mundo nuevo de 80 x 80
-- =====================================================================
do
    local cargarViejo = Partida.cargar
    function Partida.cargar()
        local datos = love.filesystem.read("mundo.dat")
        local f = love.filesystem.load and love.filesystem.getInfo("partida.lua") and love.filesystem.read("partida.lua")
        if datos and f then
            local comp = f:find("comp=true", 1, true)
            local plano = datos
            if comp then local ok, m = pcall(love.data.decompress, "string", "zlib", datos); plano = ok and m or nil end
            if plano and #plano == 64 * 64 * NZ and N ~= 64 then
                local t = {}
                local cero = CH[0]
                for i = 1, N * N * NZ do t[i] = cero end
                local k = 0
                for z = 0, NZ - 1 do for y = 0, 63 do for x = 0, 63 do
                    k = k + 1
                    t[(z * N + y) * N + x + 1] = plano:sub(k, k)
                end end end
                local s = table.concat(t)
                if comp then
                    local ok, c2 = pcall(love.data.compress, "string", "zlib", s)
                    if ok then s = c2 end
                end
                love.filesystem.write("mundo.dat", s)
                Pro.migrado = true
            end
        end
        return cargarViejo()
    end
end
for i = 41, 60 do CH[i] = string.char(65 + i) end

-- =====================================================================
-- (menu) (pedido de Maximo) EL TITULO NUEVO, como el de Excavabot:
--   cielo con sol que late y cubos que flotan, la isla con Maximot saltando y un zombi,
--   el logo que sube y baja, opciones en paneles con flechas, barra de progreso y ayuda.
--   Al hacer un mundo nuevo, el modo se escoge con DOS TARJETAS (izquierda/derecha).
--   Nada se crea en cada cuadro: los textos se arman una vez y las tablas son fijas.
-- =====================================================================
MENU3 = MENU3 or {}
MENU3.tituloViejo = Titulo.dibujarCaja   -- (antes) el titulo de antes (ya no se usa)
-- cubos que flotan a los lados: {x, velocidad, bloque, fase}   (menu)
MENU3.CUBOS = {{8, 9, 1, 0}, {30, 6, 7, 90}, {46, 11, 8, 170}, {16, 7, 4, 40}, {276, 8, 11, 20}, {296, 10, 3, 120}, {284, 6, 6, 200}, {302, 12, 10, 60}}
MENU3.TXT_SUB = "ISLAS DE CUBOS ENTRE LAS NUBES"
MENU3.TXT_ACT = "ACTUALIZACION 4: SUPER BLOQUES!"
MENU3.AY_HAY = {{"A", "CONTINUAR"}, {"Y", "MUNDO NUEVO"}}
MENU3.AY_MODO = {{"<>", "MODO"}, {"A", "EMPEZAR"}}
MENU3.AY_BORRAR = {{"<>", "MODO"}, {"Y", "BORRAR Y EMPEZAR"}, {"A", "CONTINUAR"}}
MENU3.MODO_T = {
    {n = "MODO TRANQUILO", d = "SIN ZOMBIS", borde = {0.45, 0.95, 0.45}, fondo = {0.06, 0.26, 0.1}, cx = 88},
    {n = "MODO SUPERVIVENCIA", d = "ZOMBIS, CUEVAS Y CORAZONES", borde = {1, 0.35, 0.35}, fondo = {0.3, 0.05, 0.07}, cx = 232},
}
MENU3.PAUSA = {[true] = "MODO SUPERVIVENCIA (CON ZOMBIS)", [false] = "MODO TRANQUILO (SIN ZOMBIS)"}
MENU3.SEL = {0.22, 0.36, 0.72}

-- lo de la barra de abajo: se lee de la partida guardada UNA vez (o cuando cambia)   (menu)
function MENU3.leer()
    MENU3.leido = Titulo.hay
    if not Titulo.hay then MENU3.barra = "UN MUNDO NUEVO TE ESPERA ENTRE LAS NUBES"; return end
    local ok, d = pcall(function()
        local f = love.filesystem.load("partida.lua")
        setfenv(f, {})
        return f()
    end)
    if not (ok and type(d) == "table") then d = {} end
    local dm = love.filesystem.read("doomsday.txt") or ""
    local a, _, c = dm:match("^(%d+);(%-?%d+);?(%d*)")
    local sv = love.filesystem.read("superv.txt") or ""
    local s = "ISLAS " .. (tonumber(d.islas) or 1) .. " DE " .. #ISLAS .. "   DOOMSDAY " .. (tonumber(a) or 0) .. "   REYES " .. (tonumber(c) or 0)
    MENU3.barra = s .. ((sv:sub(1, 1) == "1") and "   ZOMBIS" or "")
    MENU3.corona = d.corona == true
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
-- la islita de adorno (la misma de antes)   (menu)
function MENU3.isla(cx, cy)
    local b = sin(tiempo * 1.5) * 3
    for z = 0, 2 do
        for v = 0, 4 do
            for u = 0, 4 do
                if (u - 2) ^ 2 + (v - 2) ^ 2 <= 5 - z * 2 then
                    local id = (z == 2 or ((u - 2) ^ 2 + (v - 2) ^ 2 > 2 - z)) and 1 or 3
                    if z < 2 and (u - 2) ^ 2 + (v - 2) ^ 2 <= 5 - (z + 1) * 2 then id = 2 end
                    icono(id, cx - 8 + (u - v) * 8, cy + (u + v) * 4 - z * 8 - 20 + b)
                end
            end
        end
    end
    icono(4, cx - 8, cy - 4 * 8 + b)
    icono(5, cx - 8, cy - 5 * 8 + b)
end
-- Maximot (el mismo muñequito del juego, mirando al frente)   (menu)
function MENU3.monito(x, y, corona)
    lg.setColor(0, 0, 0, 0.25); lg.ellipse("fill", x, y, 5, 2)
    local sy = y - floor(abs(sin(tiempo * 3.2)) * 7)
    lg.setColor(0.25, 0.3, 0.6); lg.rectangle("fill", x - 3, sy - 4, 2, 4); lg.rectangle("fill", x + 1, sy - 4, 2, 4)
    lg.setColor(1, 0.55, 0.2); lg.rectangle("fill", x - 4, sy - 10, 8, 7)
    lg.setColor(0.95, 0.78, 0.62); lg.rectangle("fill", x - 5, sy - 9, 1, 4); lg.rectangle("fill", x + 4, sy - 9, 1, 4)
    lg.rectangle("fill", x - 4, sy - 17, 8, 7)
    lg.setColor(0.35, 0.22, 0.12); lg.rectangle("fill", x - 4, sy - 17, 8, 2)
    lg.setColor(0.1, 0.1, 0.15); lg.rectangle("fill", x - 2, sy - 14, 1, 2); lg.rectangle("fill", x + 1, sy - 14, 1, 2)
    if corona then
        lg.setColor(1, 0.85, 0.25); lg.rectangle("fill", x - 4, sy - 20, 8, 3)
        lg.rectangle("fill", x - 4, sy - 22, 2, 2); lg.rectangle("fill", x - 1, sy - 23, 2, 3); lg.rectangle("fill", x + 2, sy - 22, 2, 2)
    else
        lg.setColor(0.3, 0.55, 0.95); lg.rectangle("fill", x - 5, sy - 19, 10, 3)
        lg.setColor(0.85, 0.95, 1); lg.rectangle("fill", x - 3, sy - 19, 3, 1)
    end
end
-- un zombi hecho con rectangulos; k = tamaño (1 o 2)   (menu)
function MENU3.zombi(x, y, k, paso)
    local Z = Superv._COL_Z
    lg.setColor(0, 0, 0, 0.25); lg.ellipse("fill", x, y, 5 * k, 2 * k)
    color(Z.pant)
    lg.rectangle("fill", x - 3 * k, y - (4 + paso) * k, 2 * k, (4 + paso) * k); lg.rectangle("fill", x + 1 * k, y - (5 - paso) * k, 2 * k, (5 - paso) * k)
    color(Z.ropa); lg.rectangle("fill", x - 4 * k, y - 10 * k, 8 * k, 7 * k)
    color(Z.piel); lg.rectangle("fill", x - 7 * k, y - 9 * k, 3 * k, 2 * k); lg.rectangle("fill", x + 4 * k, y - 9 * k, 3 * k, 2 * k)
    lg.rectangle("fill", x - 4 * k, y - 17 * k, 8 * k, 7 * k)
    color(Z.ojo); lg.rectangle("fill", x - 2 * k, y - 14 * k, k, k); lg.rectangle("fill", x + 1 * k, y - 14 * k, k, k)
    color(Z.hongo); lg.rectangle("fill", x - 1 * k, y - 20 * k, 4 * k, 2 * k)
    color(Z.punto); lg.rectangle("fill", x, y - 18 * k, k, k)
end
-- un arbolito de cubos (menu)
function MENU3.arbol(x, y)
    lg.setColor(0.5, 0.33, 0.18); lg.rectangle("fill", x - 2, y - 12, 4, 12)
    lg.setColor(0.22, 0.55, 0.25); lg.rectangle("fill", x - 9, y - 22, 18, 11)
    lg.setColor(0.3, 0.7, 0.32); lg.rectangle("fill", x - 6, y - 27, 12, 8)
    lg.setColor(0.45, 0.85, 0.4); lg.rectangle("fill", x - 5, y - 26, 3, 2); lg.rectangle("fill", x + 2, y - 20, 3, 2)
    lg.setColor(1, 0.45, 0.6); lg.rectangle("fill", x - 8, y - 2, 2, 2)
end
-- las DOS TARJETAS para escoger el modo (menu)
function MENU3.tarjetas()
    for i = 1, 2 do
        local m = MENU3.MODO_T[i]
        local sel = Titulo.modo == i
        local w, h = sel and 136 or 124, sel and 72 or 64
        local x, y = m.cx - w / 2, (sel and 84 or 88)
        if sel then
            -- brillo que late alrededor
            local a = 0.35 + 0.25 * sin(tiempo * 5)
            color(m.borde, a); lg.rectangle("line", x - 2.5, y - 2.5, w + 5, h + 5)
            color(m.borde, a * 0.5); lg.rectangle("line", x - 4.5, y - 4.5, w + 9, h + 9)
        end
        MENU3.panel(x, y, w, h, m.fondo, sel and m.borde or C.gris, 0.95)
        textoCentroEn(m.n, m.cx, y + 5, 1, sel and C.amarillo or C.crema)
        local py = y + 16 + (sel and floor(sin(tiempo * 3) * 1.5) or 0)
        if i == 1 then
            -- un cubo de pasto grande y un arbolito
            icono(1, m.cx - 34, py + 3, 2)
            MENU3.arbol(m.cx + 22, py + 35)
        else
            -- corazones y un zombi chiquito
            MENU3.zombi(m.cx - 24, py + 36, 2, sel and (floor(tiempo * 4) % 2) or 0)
            lg.push()
            lg.translate(m.cx + 6, py + 6)
            lg.scale(2, 2)
            Superv.corazon(0, 0, true); Superv.corazon(8, 0, true); Superv.corazon(4, 7, sel or false)
            lg.pop()
        end
        textoCentroEn(m.d, m.cx, y + h - 11, 1, m.borde)
        if not sel then lg.setColor(0, 0, 0, 0.35); lg.rectangle("fill", x, y, w, h) end
        if sel then
            local b = floor(tiempo * 4) % 2
            texto(">", x - 8 + b, y + h / 2 - 2, 1, C.amarillo)
            texto("<", x + w + 5 - b, y + h / 2 - 2, 1, C.amarillo)
        end
    end
end
-- una opcion en su panel (menu)
function MENU3.opcion(t, letra, y, sel, rojo)
    local w, x = 156, 82
    MENU3.panel(x, y, w, 14, sel and MENU3.SEL or C.oscuro, sel and (rojo and C.rojo or C.amarillo) or C.gris, 0.95)
    MENU3.chip(letra, x + 4, y + 3)
    textoCentroEn(t, x + w / 2 + 4, y + 5, 1, sel and (rojo and C.rojo or C.amarillo) or C.blanco)
    if sel then
        local b = floor(tiempo * 4) % 2
        texto(">", x - 8 + b, y + 5, 1, C.amarillo); texto("<", x + w + 5 - b, y + 5, 1, C.amarillo)
    end
end

-- el titulo nuevo (menu)
-- function Titulo.dibujarCaja() ... (antes: el de arriba, con Superv._tDib y Noche.titDib)
function Titulo.dibujarCaja()
    if MENU3.leido ~= Titulo.hay then MENU3.leer() end
    local escoger = not Titulo.hay or Titulo.confirmar > 0
    -- el sol que late
    lg.setColor(1, 0.9, 0.35, 0.25); lg.circle("fill", 302, 72, 12 + sin(tiempo * 2) * 1.5)
    lg.setColor(1, 0.88, 0.3); lg.circle("fill", 302, 72, 8)
    -- cubos que flotan hacia arriba a los lados
    for i = 1, #MENU3.CUBOS do
        local c = MENU3.CUBOS[i]
        icono(c[3], c[1] + floor(sin(tiempo + c[4]) * 3), (c[4] - tiempo * c[2]) % 270 - 22)
    end
    if escoger then
        MENU3.tarjetas()
    else
        -- la isla con Maximot saltando y un zombi que se asoma en su islita
        local b = sin(tiempo * 1.5) * 3
        MENU3.isla(160, 128)
        -- chispitas de colores alrededor (12 fijas)
        for i = 1, 12 do
            local an = i * 0.5236 + tiempo * 0.7
            color(ARCOIRIS[(i - 1) % 6 + 1], 0.5 + 0.5 * sin(tiempo * 4 + i))
            lg.rectangle("fill", floor(160 + cos(an) * 62), floor(118 + sin(an) * 30 + b), 2, 2)
        end
        local yb = 122 + floor(sin(tiempo * 1.5 + 1) * 3)
        icono(1, 80, yb); icono(2, 80, yb + 8)
        MENU3.monito(88, yb + 4, MENU3.corona)
        local yz = 128 + floor(sin(tiempo * 1.5 + 2) * 3)
        icono(3, 224, yz); icono(3, 224, yz + 8)
        MENU3.zombi(232 + floor(sin(tiempo * 1.2) * 2), yz + 4, 1, floor(tiempo * 3) % 2)
    end
    -- el logo (letras que suben y bajan, con sombra)
    MENU3.panel(28, 5, W - 56, 47, C.oscuro, {0.55, 0.75, 1}, 0.72)
    textoArcoiris("CUBOLANDIA", 10, 4, true)
    textoArcoiris("MAXIMOT", 33, 2, true)
    lg.setColor(0, 0, 0, 0.5); lg.rectangle("fill", floor((W - textoAncho(MENU3.TXT_SUB)) / 2) - 5, 53, textoAncho(MENU3.TXT_SUB) + 10, 10)
    textoCentro(MENU3.TXT_SUB, 55, 1, C.blanco)
    -- ACTUALIZACION 4 (el cartelito; antes decia ACTUALIZACION 3)
    local wa = textoAncho(MENU3.TXT_ACT) + 12
    local ya = 66 + floor(sin(tiempo * 3) * 1.5)
    MENU3.panel(floor(W / 2 - wa / 2), ya, wa, 11, {0.75, 0.1, 0.06}, {0.3, 0.55, 1}, 1)
    textoCentro(MENU3.TXT_ACT, ya + 3, 1, C.amarillo)
    -- las opciones (A y Y, como siempre)
    if Titulo.hay then
        MENU3.opcion("CONTINUAR", "A", 160, Titulo.confirmar <= 0)
        MENU3.opcion(Titulo.confirmar > 0 and "SEGURO? Y OTRA VEZ" or "MUNDO NUEVO", "Y", 177, Titulo.confirmar > 0, true)
    else
        MENU3.opcion("EMPEZAR", "A", 166, true)
    end
    -- la barra de progreso
    lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", 0, 195, W, 11)
    textoCentro(MENU3.barra, 198, 1, C.amarillo)
    MENU3.ayuda(Titulo.confirmar > 0 and MENU3.AY_BORRAR or (Titulo.hay and MENU3.AY_HAY or MENU3.AY_MODO), 211)
    lg.setColor(0, 0, 0, 0.35); lg.rectangle("fill", 0, 223, W, 17)
    textoCentro(MENU3.TXT_ABAJO or "TEXTURAS NUEVAS, 14 BLOQUES, 9 ISLAS Y EL DOOMSDAY", 225, 1, C.cian)
    textoCentro("UN JUEGO DE MAXIMOTO100", 233, 1, C.crema)
end

-- en la pausa: el modo en un panel con el boton Y (menu)
function MENU3.pausaModo()
    local s = MENU3.PAUSA[S.superv and true or false]
    local m = MENU3.MODO_T[S.superv and 2 or 1]
    local w = textoAncho(s) + 36
    local x, y = 14, H - 14
    MENU3.panel(x, y, w, 13, m.fondo, m.borde, 1)
    MENU3.chip("Y", x + 3, y + 2)
    texto(s, x + 14, y + 4, 1, m.borde)
    if S.superv then Superv.corazon(x + w - 11, y + 4, true)
    else lg.setColor(0.3, 0.7, 0.32); lg.rectangle("fill", x + w - 11, y + 3, 7, 5); lg.setColor(0.5, 0.33, 0.18); lg.rectangle("fill", x + w - 8, y + 8, 2, 3) end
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

-- =====================================================================
-- (ideas de Maximo) PICOS Y HACHAS
--   * START > ARMAS: 6 PICOS y 6 HACHAS (madera, piedra, cristal, oro, arcoiris y doomsita).
--   * El PICO rompe mas rapido piedras, minerales y vidrio; el HACHA, madera.
--   * ALGUNOS bloques no se rompen con la mano: necesitan pico o hacha (y a veces uno bueno).
--     La piedra, la tierra y el tronco normal SI se rompen con la mano, para poder empezar.
--   * Cuando rompes, el pico o el hacha aparece en tu mano y se mueve.
-- =====================================================================
Herr = {avisoT = 0, golpe = 0}
Herr.NOMBRE = {"MADERA", "PIEDRA", "CRISTAL", "ORO", "ARCOIRIS", "DOOMSITA"}
Herr.COL = {{0.78, 0.58, 0.32}, {0.66, 0.68, 0.74}, {0.45, 0.95, 1}, {1, 0.82, 0.25}, {1, 0.4, 0.8}, {0.3, 0.55, 1}}
-- que herramienta sirve para cada bloque (los demas: la mano sirve igual)
Herr.USA = {}
for _, id in ipairs({3, 7, 8, 10, 11, 17, 20, 21, 25, 29, 30, 37, 39, 40}) do Herr.USA[id] = "pico" end
for _, id in ipairs({4, 9, 12, 23, 24, 26, 27, 32}) do Herr.USA[id] = "hacha" end
-- los que NO se rompen con la mano: {herramienta, nivel minimo}
Herr.PIDE = {
    [7] = {"pico", 1}, [10] = {"pico", 1}, [20] = {"pico", 1}, [29] = {"pico", 1}, [39] = {"pico", 1},
    [8] = {"pico", 2}, [21] = {"pico", 2}, [30] = {"pico", 2},
    [25] = {"pico", 3},
    [27] = {"hacha", 1}, [26] = {"hacha", 2},
}
-- que tan rapido rompe (0 = no se puede)
function Herr.vel(id)
    local p = Herr.PIDE[id]
    if p and (S[p[1]] or 0) < p[2] then
        if Herr.avisoT <= 0 then
            Herr.avisoT = 2.2
            local tiene = (S[p[1]] or 0) > 0
            Fx.avisar(B[id].n .. ": NECESITAS " .. (tiene and "UN MEJOR " or "UN ") .. (p[1] == "pico" and "PICO" or "HACHA")
                .. (p[2] > 1 and (" DE " .. Herr.NOMBRE[p[2]] .. " O MEJOR") or ""), 2.2, C.rojo)
            sonar("error")
        end
        return 0
    end
    local h = Herr.USA[id]
    local n = h and (S[h] or 0) or 0
    return 1 + 0.55 * n
end
-- la herramienta que tienes en la mano ahora (cuando rompes)
function Herr.enMano()
    local q = P.quitar
    if not q then return nil end
    local id = vox(q.x, q.y, q.z)
    local h = Herr.USA[id]
    if h and (S[h] or 0) > 0 then return h, S[h] end
end

-- ---------- en la mesa de ARMAS ----------
do
    local pos = 1
    for i, a in ipairs(Armas.L) do if a.espada then pos = i + 1 end end
    local L = {}
    local mat = {9, 3, 7, 8, 22, 25}
    for nv = 1, 6 do
        local m = mat[nv]
        local otro = (nv <= 2) and 4 or 9
        L[#L + 1] = {n = "PICO DE " .. Herr.NOMBRE[nv], herr = "pico", nivel = nv, pide = {{m, 3 + nv}, {otro, 2}}, col = Herr.COL[nv],
            arcoiris = (nv == 5), extra = "  RAPIDO x" .. string.format("%.1f", 1 + 0.55 * nv)}
    end
    for nv = 1, 6 do
        local m = mat[nv]
        local otro = (nv <= 2) and 4 or 9
        L[#L + 1] = {n = "HACHA DE " .. Herr.NOMBRE[nv], herr = "hacha", nivel = nv, pide = {{m, 2 + nv}, {otro, 2}}, col = Herr.COL[nv],
            arcoiris = (nv == 5), extra = "  RAPIDO x" .. string.format("%.1f", 1 + 0.55 * nv)}
    end
    -- "PICO DE ARCOIRIS" se llama mejor "PICO ARCOIRIS"
    for _, a in ipairs(L) do a.n = a.n:gsub(" DE ARCOIRIS", " ARCOIRIS"):gsub(" DE DOOMSITA", " DOOMSITA") end
    for k = #L, 1, -1 do table.insert(Armas.L, pos, L[k]) end
end
Herr._tiene, Herr._hacer, Herr._icono = Armas.tiene, Armas.hacer, Armas.icono
function Armas.tiene(a)
    if a.herr then return (S[a.herr] or 0) >= a.nivel end
    return Herr._tiene(a)
end
function Armas.hacer(a)
    if not a.herr then return Herr._hacer(a) end
    if Armas.tiene(a) then Fx.avisar("YA TIENES ESA (O UNA MEJOR)", 1.5, C.gris); sonar("error"); return end
    if not Armas.puede(a) then Fx.avisar("TE FALTAN MATERIALES", 1.5, C.rojo); sonar("error"); return end
    for _, p in ipairs(a.pide) do Inv.quitar(p[1], p[2]) end
    S[a.herr] = a.nivel
    sonar("fabrica")
    Fx.avisar("HICISTE: " .. a.n .. "!", 2.5, C.verde)
end
function Armas.icono(a, x, y)
    if not a.herr then return Herr._icono(a, x, y) end
    local c = a.arcoiris and ARCOIRIS[floor(tiempo * 6) % #ARCOIRIS + 1] or a.col
    lg.setColor(0.45, 0.28, 0.13); lg.rectangle("fill", x + 6, y + 3, 2, 12)
    color(c)
    if a.herr == "pico" then
        lg.rectangle("fill", x + 1, y + 2, 12, 2); lg.rectangle("fill", x, y + 4, 2, 2); lg.rectangle("fill", x + 12, y + 4, 2, 2)
    else
        lg.rectangle("fill", x + 8, y + 1, 5, 7); lg.rectangle("fill", x + 12, y + 2, 2, 5)
    end
    lg.setColor(1, 1, 1, 0.5); lg.rectangle("fill", x + 2, y + 2, 4, 1)
end

-- ---------- en la mano ----------
Herr._d3 = Armas.dibujar3d
function Armas.dibujar3d()
    local h, nv = Herr.enMano()
    if not (h and S and V3.modo == 1 and P.fx) then return Herr._d3() end
    asegurar(200)
    local px, py, pz = V3.posJugador()
    local rot = P.ang or 0
    local giro = -abs(sin(tiempo * 9)) * 1.4
    local c = (nv == 5) and ARCOIRIS[floor(tiempo * 6) % #ARCOIRIS + 1] or Herr.COL[nv]
    local n = 0
    n = cubo(n, 0.1, 1.02, 0.36, 0.06, 0.62, 0.06, {0.45, 0.28, 0.13}, rot, px, py, pz, giro)
    if h == "pico" then
        n = cubo(n, 0.1, 1.32, 0.36, 0.46, 0.08, 0.08, c, rot, px, py, pz, giro)
        n = cubo(n, -0.12, 1.27, 0.36, 0.06, 0.08, 0.06, c, rot, px, py, pz, giro)
        n = cubo(n, 0.32, 1.27, 0.36, 0.06, 0.08, 0.06, c, rot, px, py, pz, giro)
    else
        n = cubo(n, 0.2, 1.24, 0.36, 0.18, 0.2, 0.06, c, rot, px, py, pz, giro)
        n = cubo(n, 0.3, 1.24, 0.36, 0.05, 0.26, 0.06, c, rot, px, py, pz, giro)
    end
    Herr.m = hacerMesh(Herr.m, n)
    if Herr.m then lg.draw(Herr.m) end
end
Herr._hud = Dib.hud
function Dib.hud()
    local h, nv = nil, nil
    if V3.activo() and V3.modo == 2 then h, nv = Herr.enMano() end
    if not h then return Herr._hud() end
    local e = S.espada; S.espada = 0
    Herr._hud()
    S.espada = e
    local c = (nv == 5) and ARCOIRIS[floor(tiempo * 6) % #ARCOIRIS + 1] or Herr.COL[nv]
    lg.push(); lg.translate(W - 64, H - 14); lg.rotate(0.35 - abs(sin(tiempo * 9)) * 0.75)
    lg.setColor(0.45, 0.28, 0.13); lg.rectangle("fill", -4, -72, 8, 78)
    color(c)
    if h == "pico" then
        lg.rectangle("fill", -34, -84, 68, 11); lg.rectangle("fill", -40, -76, 10, 10); lg.rectangle("fill", 30, -76, 10, 10)
        lg.setColor(1, 1, 1, 0.45); lg.rectangle("fill", -30, -82, 50, 3)
    else
        lg.rectangle("fill", 3, -80, 26, 30); lg.rectangle("fill", 24, -84, 8, 38)
        lg.setColor(1, 1, 1, 0.45); lg.rectangle("fill", 26, -82, 3, 32)
    end
    lg.pop()
end
Herr._fx = Fx.update
function Fx.update(dt)
    Herr._fx(dt)
    Herr.avisoT = max(0, Herr.avisoT - dt)
end

-- ---------- guardar ----------
Herr._guardar, Herr._cargar, Herr._nueva = Partida.guardar, Partida.cargar, Partida.nueva
function Partida.guardar()
    Herr._guardar()
    if S then love.filesystem.write("herramientas.txt", (S.pico or 0) .. ";" .. (S.hacha or 0)) end
end
function Partida.cargar()
    local ok = Herr._cargar()
    if not ok then return ok end
    local t = love.filesystem.read("herramientas.txt") or ""
    local a, b = t:match("^(%d+);(%d+)")
    S.pico = max(0, min(6, tonumber(a) or 0)); S.hacha = max(0, min(6, tonumber(b) or 0))
    if not a then Herr.nuevo = 4 end
    return ok
end
function Partida.nueva()
    Herr._nueva()
    S.pico = 0; S.hacha = 0
    Herr.nuevo = 4
end
-- un aviso al empezar: que hay picos y hachas
Herr._pUpd = P.update
function P.update(dt)
    if Herr.nuevo then
        Herr.nuevo = Herr.nuevo - dt
        if Herr.nuevo <= 0 then
            Herr.nuevo = nil
            Fx.avisar("NUEVO: PICOS Y HACHAS EN START > ARMAS!", 4, C.amarillo)
        end
    end
    Herr._pUpd(dt)
end
-- el titulo dice que hay actualizacion nueva
if MENU3 then
    MENU3.TXT_ACT = "ACTUALIZACION 5: PICOS Y HACHAS!"
    MENU3.TXT_ABAJO = "PICOS, HACHAS, MUSICA DEL DOOMSDAY Y SUPER BLOQUES"
end
