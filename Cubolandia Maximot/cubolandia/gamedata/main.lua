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
local N, NZ = 48, 20            -- el mundo: 48 x 48 columnas, 20 de alto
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
}
local ORDEN = {9, 2, 3, 4, 5, 6, 10, 11, 12, 7, 8, 14, 15}
local RECETAS = {
    {da = 9, cant = 4, pide = {{4, 1}}},
    {da = 10, cant = 2, pide = {{3, 2}}},
    {da = 11, cant = 2, pide = {{6, 2}}},
    {da = 12, cant = 2, pide = {{9, 1}, {7, 1}}},
    {da = 14, cant = 3, pide = {{8, 1}}},
}
local ISLAS = {
    {n = "ISLA PRADERA", cx = 24, cy = 24, r = 7.5, tipo = "pradera"},
    {n = "ISLA DEL BOSQUE", cx = 24, cy = 8, r = 5.6, tipo = "bosque"},
    {n = "ISLA DE CRISTAL", cx = 40, cy = 24, r = 5.6, tipo = "cristal"},
    {n = "ISLA DORADA", cx = 8, cy = 24, r = 5.6, tipo = "dorada"},
}
local COFRE = {
    {isla = 2, pide = {{4, 8}, {3, 10}}},
    {isla = 3, pide = {{9, 16}, {5, 10}}},
    {isla = 4, pide = {{7, 8}, {11, 6}}},
    {corona = true, pide = {{8, 10}, {10, 8}}},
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
    a = {"z", "space"}, b = {"x"}, x = {"c"}, y = {"v"}, l1 = {"q"}, r1 = {"e"}, start = {"return", "kpenter"}}
local BOTONES = {izq = "dpleft", der = "dpright", arriba = "dpup", abajo = "dpdown", a = "a", b = "b", x = "x", y = "y",
    l1 = "leftshoulder", r1 = "rightshoulder", start = "start"}
function IN.leer(dt)
    local ahora = love.timer.getTime()
    local salto = ahora - IN.ultimo > 0.2      -- el juego estuvo en pausa (menu rapido): no cuenta lo que estaba apretado
    IN.ultimo = ahora
    local js = love.joystick.getJoysticks()
    local ax, ay = 0, 0
    for _, j in ipairs(js) do
        if j:isGamepad() then
            if j:isGamepadDown("back") and j:isGamepadDown("start") then IN.salir = true end
            local a1, a2 = j:getGamepadAxis("leftx"), j:getGamepadAxis("lefty")
            if abs(a1) > abs(ax) then ax = a1 end
            if abs(a2) > abs(ay) then ay = a2 end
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
    if #datos ~= N * N * NZ then return false end
    for i = 1, N * N * NZ do
        local v = datos:byte(i) - 65
        if not B[v] then v = 0 end
        V[i] = v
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
function P.romper(x, y, z)
    local id = vox(x, y, z)
    local b = B[id]
    Mundo.poner(x, y, z, 0)
    local da = b.da or id
    Inv.dar(da, 1)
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
    if d then
        local wx, wy = dirMundo(d[2][1], d[2][2])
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
    elseif IN.act.b then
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
            q.p = q.p + dt / B[id].dur
            q.s = q.s - dt
            if q.s <= 0 then q.s = 0.15; sonar("pica") end
            if q.p >= 1 then P.romper(tx, ty, tz) end
        end
    else
        P.quitar = nil
    end
    -- poner bloque (A), se repite si lo dejas apretado
    P.poneT = max(0, (P.poneT or 0) - dt)
    if IN.act.a and (IN.pres.a or P.poneT <= 0) and P.mov <= 0 then
        if Inv.hay(S.sel) <= 0 then
            local l = Inv.lista()
            if #l > 0 then S.sel = l[1] end
        end
        if Inv.hay(S.sel) <= 0 then
            if IN.pres.a then Fx.avisar("NO TIENES BLOQUES: QUITA ALGUNOS CON B", 2); sonar("error") end
        else
            local x, y, z = P.objetivoPoner()
            if x then
                Mundo.poner(x, y, z, S.sel)
                Inv.quitar(S.sel, 1)
                local u, v = vista(x, y)
                local sx, sy = proy(u, v, z)
                Fx.chispas(sx + 8, sy + 4, C.blanco, 4, 25)
                sonar("pone")
            elseif IN.pres.a then sonar("error") end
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
        textoCentro("A: PONER   B: QUITAR   Y: CAVAR   L1/R1: GIRAR   START: COFRE", H - 10, 1, C.blanco, 0.85)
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
        for i, r in ipairs(RECETAS) do
            local y = 40 + (i - 1) * 26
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
    else
        local l = {
            "CRUCETA: CAMINAR (TOCALA RAPIDO PARA VOLTEAR)",
            "A: PONER BLOQUE ENFRENTE (DEJALO APRETADO)",
            "B: QUITAR EL BLOQUE DE ENFRENTE",
            "Y: CAVAR ABAJO DE TUS PIES",
            "X: CAMBIAR DE BLOQUE",
            "L1/R1: GIRAR LA CAMARA",
            "SUBES UN BLOQUE SOLITO; PARA MAS ALTO",
            "HAZ ESCALONES. NO TE PUEDES CAER DE LA ISLA.",
            "SELECT: MENU RAPIDO (GUARDAR Y SALIR)",
        }
        for i, s in ipairs(l) do texto(s, 26, 42 + (i - 1) * 14, 1, C.crema) end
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
            if IN.pres.l1 or IN.pres.r1 then
                Mundo.rot = (Mundo.rot + (IN.pres.l1 and 3 or 1)) % 4
                Mundo.sucio = true
                sonar("gira")
                local px, py = P.pantalla()
                Cam.x, Cam.y = px - W / 2, py - H / 2 + 8
            end
            P.update(dt)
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
        Dib.jugador(false)
        Dib.tapan()
        Dib.efectos()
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
        Partida = Partida, Cam = Cam, ISLAS = ISLAS, COFRE = COFRE, N = N, NZ = NZ, pararse = pararse}
end

-- MaximotOS: MENU RAPIDO (SELECT en la consola, F1 en la PC): seguir, guardar, cargar, brillo, volumen, salir, apagar
require("menurapido").poner({nombre = "CUBOLANDIA MAXIMOT", guardar = function() if S and S.estado then Partida.guardar() end end})
