-- =====================================================================
-- COMANDO MAXIMOT  -  juego original para MaximotOS (LOVE 11.5)
-- =====================================================================
-- MAXI, un robot soldado, corre, salta y dispara en 8 direcciones para
-- detener a los robots rebeldes, drones, torretas y bichos alienigenas.
--   * 8 misiones (jungla de metal, fabrica, ciudad, nieve, cueva que
--     sube, base voladora, desierto en moto y nave alien), cada una con
--     un JEFE de varias fases
--   * capsulas de armas: ABANICO, RAYO, BUSCADOR, LLAMA y TURBO
--   * 3 robotitos para rescatar por mision, estrellas, monedas
--   * GARAJE con mejoras, MAPA de misiones y modo ARCADE sin fin
--   * dificultad FACIL / NORMAL / DIFICIL
--   * ZONA 2 (se abre al vencer la mision 8): VOLCAN, LUNA (salto lunar),
--     TORRE DE CRISTAL (se sube) y FORTALEZA OMEGA, con 4 jefes nuevos
--   * armas nuevas: ONDA, GRANADA, SIERRA y CHISPA (tambien en el GARAJE)
--   * capsulas nuevas: V (+1 corazon) e I (invencible un rato)
--   * enemigos nuevos: MAGMITA, ESCUDOBOT, OVNI, TOPO y COHETE
--   * (3.0) DOOMSDAY: EL REY DEL FIN, INVASION DE ROBOTS, MISILES DE JUGUETE y MEGABOT;
--     DOOMSITA, MEGA BOMBA, MINIBOT, ALCANCIA, LLUVIA DE MONEDAS y escenas de cine
--   * (4.0) DOOMSDAY: CHOQUE DE PLANETAS: los planetas chocan y el REY DEL FIN trae su MASCARA DE
--     METAL (evento.lua), lluvia de pedazos de planeta y enemigo PEDRUSCO; evento hasta el 28 de
--     febrero de 2027. LA FORJA (forja.lua) con CHATARRA y DOOMSITA: canones, armaduras, granadas,
--     BARRICADAS y TORRETAS (ABAJO + X), COFRES de MADERA, HIERRO, ORO y DOOMSITA y VISOR DOOMSITA.
--
-- Consola: cruceta o palanca = correr y apuntar
--          A saltar (abajo + A baja de una plataforma)
--          B disparar (dejalo apretado = rafaga)
--          X/Y cambiar de arma
--          (4.0) ABAJO + X = usar lo de la FORJA, ABAJO + L1 = cambiar cual
--          L1 (mantener) = quedarse quieto y apuntar a donde quieras
--          R1 (mantener) = apuntar en diagonal mientras corres
--          START pausa, SELECT + START salir
-- PC:      flechas/WASD, Z saltar, X disparar, C arma, Q, E, Enter pausa
-- =====================================================================
local W, H = 200, 200
local TS = 8
local PASO = 1 / 60
local lg = love.graphics
local rnd = love.math.random
local floor, min, max, sin, cos, abs, sqrt = math.floor, math.min, math.max, math.sin, math.cos, math.abs, math.sqrt
local atan2, PI = math.atan2, math.pi
local canvas
local escala, offX, offY = 3, 0, 0
local tiempo = 0
local save
local G = {estado = "titulo", acum = 0, temblor = 0, flash = 0, sel = 1, modo = "historia"}
G.txAncho, G.txN = {}, 0   -- (4.0) RAPIDEZ: anchos de texto ya medidos
local Jug, Ene, Jefe, Nivel, Flujo, Dib, IN, ART, Menu = {}, {}, {}, {}, {}, {}, {}, {}, {}
local LV          -- nivel actual
local J = {}      -- el jugador (MAXI)
local B = {on = false}   -- el jefe
local cam = {x = 0, y = 0, minX = 0, fija = false}
local ATL, QP     -- atlas y su cuadrito blanco

local function clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
local function signo(v) if v > 0 then return 1 elseif v < 0 then return -1 end return 0 end
local function choca(ax, ay, aw, ah, bx, by, bw, bh) return ax < bx + bw and bx < ax + aw and ay < by + bh and by < ay + ah end

-- ------------------------------------------------------------------ colores
local C = {
    fondo    = {0.04, 0.04, 0.08},
    panel    = {0.1, 0.11, 0.19},
    negro    = {0, 0, 0},
    blanco   = {1, 1, 1},
    gris     = {0.55, 0.57, 0.66},
    oscuro   = {0.28, 0.3, 0.4},
    rojo     = {1, 0.27, 0.25},
    naranja  = {1, 0.6, 0.12},
    amarillo = {1, 0.9, 0.25},
    verde    = {0.3, 0.88, 0.42},
    azul     = {0.3, 0.58, 1},
    morado   = {0.66, 0.42, 1},
    rosa     = {1, 0.45, 0.78},
    cian     = {0.4, 0.95, 1},
}
local ARCOIRIS = {C.rojo, C.naranja, C.amarillo, C.verde, C.azul, C.morado}
local V2 = {}   -- (2.0) todo lo nuevo de la ACTUALIZACION 2.0 vive aqui
V2.lotes = {}   -- (2.0) SpriteBatch de los cuadros del nivel, se reusan entre misiones
local function color(c, a) lg.setColor(c[1], c[2], c[3], a or 1) end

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
    ["("]={"010","100","100","100","010"}, [")"]={"010","001","001","001","010"}, ["="]={"000","111","000","111","000"},
}

local function glifo(ch) return GLIFOS[ch] or GLIFOS[ch:upper()] or GLIFOS[" "] end

local function textoAncho(s, t)
    -- (antes) s = tostring(s)
    -- (antes) local w = 0
    -- (antes) for i = 1, #s do w = w + #glifo(s:sub(i, i))[1] + 1 end
    -- (antes) return max(0, w - 1) * (t or 1)
    -- (4.0) RAPIDEZ: el ancho de cada texto se mide letra por letra UNA vez y se recuerda
    local w = G.txAncho[s]
    if not w then
        local s2 = tostring(s)
        w = 0
        for i = 1, #s2 do w = w + #glifo(s2:sub(i, i))[1] + 1 end
        w = max(0, w - 1)
        G.txN = G.txN + 1
        if G.txN > 800 then G.txAncho, G.txN = {}, 0 end   -- tope: que no crezca para siempre
        G.txAncho[s] = w
    end
    return w * (t or 1)
end

-- revision de textos fuera de la pantalla (solo la usa la prueba automatica)
local TXT = {chequeo = false, malos = 0, ultimo = ""}

local function texto(s, x, y, t, col, a)
    t = t or 1
    if col then color(col, a) end
    s = tostring(s)
    if TXT.chequeo then
        local w = textoAncho(s, t)
        if x < -0.01 or y < -0.01 or x + w > W + 0.01 or y + 5 * t > H + 0.01 then
            TXT.malos = TXT.malos + 1
            TXT.ultimo = s .. " en " .. floor(x) .. "," .. floor(y) .. " (" .. tostring(G.estado) .. ")"
        end
    end
    if s:find(ART.raro) then s = s:gsub(ART.raro, " ") end
    lg.print(s, floor(x), floor(y), 0, t, t)
end
local function textoCentro(s, y, t, col, a) texto(s, floor((W - textoAncho(s, t)) / 2), y, t, col, a) end
local function textoCentroEn(s, cx, y, col, a) texto(s, floor(cx - textoAncho(s) / 2), y, 1, col, a) end
local function textoSombra(s, x, y, col, t)
    t = t or 1
    texto(s, x + t, y + t, t, C.negro, 0.85); texto(s, x, y, t, col)
end
local function textoCentroSombra(s, y, col, t) textoSombra(s, floor((W - textoAncho(s, t or 1)) / 2), y, col, t) end
local function textoArcoiris(s, y, t, ondula)
    local x = floor((W - textoAncho(s, t)) / 2)
    for i = 1, #s do
        local ch = s:sub(i, i)
        local dy = ondula and floor(sin(tiempo * 3 + i * 0.7) * 1.5) or 0
        texto(ch, x + t, y + dy + t, t, C.negro, 0.7)
        texto(ch, x, y + dy, t, ARCOIRIS[(i - 1) % 6 + 1])
        x = x + (#glifo(ch)[1] + 1) * t
    end
end

-- ------------------------------------------------------------------ sonidos generados
local SFX = {}
do
local function generar(dur, fn, vol)
    local sr = 22050
    local n = floor(dur * sr)
    local sd = love.sound.newSoundData(n, sr, 16, 1)
    for i = 0, n - 1 do
        local env = 1 - i / n
        sd:setSample(i, max(-1, min(1, fn(i / sr, i / n) * env * (vol or 0.3))))
    end
    return love.audio.newSource(sd, "static")
end
local function cuadrada(f, t) return (sin(2 * PI * f * t) >= 0) and 1 or -1 end
local function ruido() return love.math.random() * 2 - 1 end

function SFX.cargar()
    SFX.disparo = generar(0.06, function(t, p) return cuadrada(950 - 550 * p, t) end, 0.05)
    SFX.rayo    = generar(0.12, function(t, p) return cuadrada(1500 - 1100 * p, t) end, 0.05)
    SFX.llama   = generar(0.08, function(t, p) return ruido() end, 0.05)
    SFX.salto   = generar(0.12, function(t, p) return cuadrada(280 + 520 * p, t) end, 0.06)
    SFX.golpe   = generar(0.05, function(t, p) return ruido() * 0.5 + cuadrada(220, t) * 0.5 end, 0.06)
    SFX.boom    = generar(0.45, function(t, p) return ruido() * (1 - p) + cuadrada(55, t) * 0.4 end, 0.22)
    SFX.boomG   = generar(0.9, function(t, p) return ruido() * (1 - p * 0.6) + cuadrada(40 + 20 * (1 - p), t) * 0.5 end, 0.3)
    SFX.moneda  = generar(0.12, function(t, p) return cuadrada((p < 0.4) and 1320 or 1760, t) end, 0.05)
    SFX.capsula = generar(0.45, function(t, p)
        local notas = {523, 659, 784, 1046, 1318}
        return cuadrada(notas[min(5, floor(p * 5) + 1)], t)
    end, 0.09)
    SFX.dano    = generar(0.3, function(t, p) return cuadrada(420 - 260 * p, t) * ((floor(p * 12) % 2 == 0) and 1 or 0.3) end, 0.12)
    SFX.menu    = generar(0.04, function(t) return cuadrada(660, t) end, 0.06)
    SFX.no      = generar(0.18, function(t, p) return cuadrada((p < 0.5) and 220 or 165, t) end, 0.1)
    SFX.compra  = generar(0.4, function(t, p) return cuadrada((p < 0.3) and 988 or 1318, t) end, 0.1)
    SFX.alarma  = generar(0.9, function(t, p) return cuadrada((floor(p * 6) % 2 == 0) and 880 or 620, t) end, 0.07)
    SFX.control = generar(0.5, function(t, p) return cuadrada((p < 0.25) and 784 or ((p < 0.5) and 988 or 1175), t) end, 0.08)
    SFX.rescate = generar(0.6, function(t, p)
        local notas = {659, 784, 988, 1318, 988, 1318}
        return cuadrada(notas[min(6, floor(p * 6) + 1)], t)
    end, 0.08)
    SFX.victoria = generar(1.4, function(t, p)
        local notas = {523, 523, 659, 784, 659, 784, 1046, 1046}
        return cuadrada(notas[min(8, floor(p * 8) + 1)], t) * 0.7 + cuadrada(notas[min(8, floor(p * 8) + 1)] / 2, t) * 0.3
    end, 0.12)
    SFX.fase    = generar(0.6, function(t, p) return cuadrada(200 + 600 * p, t) * 0.6 + ruido() * 0.4 end, 0.12)
    SFX.sirena  = generar(1.0, function(t, p) return cuadrada(520 + 380 * sin(p * PI * 2), t) end, 0.07)   -- (3.0) sirena del DOOMSDAY
end
end

local function sonar(s)
    if s and save and save.sonido then s:stop(); s:play() end
end

-- ------------------------------------------------------------------ musica chiptune (se genera al cargar)
local MUS = {pistas = {}, actual = nil, nombre = nil}
do

local function notasDe(s)
    local t = {}
    for tok in s:gmatch("%S+") do
        if tok == "." then t[#t + 1] = false else t[#t + 1] = tonumber(tok) or false end
    end
    return t
end

local function crearPista(bpm, melS, bajS, batS, vol)
    local sr = 11025
    local mel, baj = notasDe(melS), notasDe(bajS)
    local n = #mel
    local spn = 60 / bpm / 4 * sr        -- muestras por semicorchea
    local total = floor(n * spn)
    local sd = love.sound.newSoundData(total, sr, 16, 1)
    local fm, fb = {}, {}
    for k = 1, n do if mel[k] then fm[k] = 440 * 2 ^ (mel[k] / 12) end end
    for k = 1, #baj do if baj[k] then fb[k] = 440 * 2 ^ (baj[k] / 12) end end
    local nb = #batS
    for i = 0, total - 1 do
        local k = floor(i / spn)
        local tl = (i - k * spn) / sr
        local v = 0
        local f = fm[k + 1]
        if f then v = v + (((tl * f) % 1 < 0.25) and 0.32 or -0.32) * max(0, 1 - tl * 2.5) end
        local kb = floor(k / 2)
        local tb = (i - kb * 2 * spn) / sr
        f = fb[kb + 1]
        if f then
            local ph = (tb * f) % 1
            v = v + (ph < 0.5 and (ph * 4 - 1) or (3 - ph * 4)) * 0.3 * max(0.2, 1 - tb * 2)
        end
        local d = batS:sub(k % nb + 1, k % nb + 1)
        if d == "k" and tl < 0.07 then v = v + sin(2 * PI * (90 - tl * 600) * tl) * 0.5 * (1 - tl / 0.07)
        elseif d == "s" and tl < 0.06 then v = v + (love.math.random() * 2 - 1) * 0.28 * (1 - tl / 0.06)
        elseif d == "h" and tl < 0.02 then v = v + (love.math.random() * 2 - 1) * 0.12 end
        sd:setSample(i, max(-1, min(1, v * (vol or 0.6))))
    end
    local src = love.audio.newSource(sd, "static")
    src:setLooping(true)
    src:setVolume(0.45)
    return src
end

function MUS.cargar()
    MUS.pistas.titulo = crearPista(120,
        "3 . . 3 7 . 10 . 15 . . . 12 . 10 . 8 . . 8 12 . 15 . 17 . 15 . 12 . . . " ..
        "10 . . 10 14 . 17 . 22 . . . 19 . 17 . 15 . 14 . 12 . 10 . 15 . . . . . . .",
        "-21 -9 -21 -9 -21 -9 -21 -9 -25 -13 -25 -13 -25 -13 -25 -13 " ..
        "-23 -11 -23 -11 -23 -11 -23 -11 -21 -9 -21 -9 -16 -4 -16 -4",
        "k...s...k.k.s...")
    MUS.pistas.accion = crearPista(150,
        "0 . 0 3 . 5 . 3 0 . -2 . 0 . . . 0 . 0 3 . 5 . 7 8 . 7 . 5 . 3 . " ..
        "5 . 5 8 . 10 . 8 5 . 3 . 5 . . . 7 . 7 10 . 12 . 10 7 . 5 . 3 . 2 .",
        "-24 -12 -24 -12 -24 -12 -24 -12 -24 -12 -24 -12 -28 -16 -28 -16 " ..
        "-19 -7 -19 -7 -19 -7 -19 -7 -17 -5 -17 -5 -17 -5 -17 -5",
        "k.h.s.h.k.h.s.hh")
    MUS.pistas.jefe = crearPista(165,
        "0 . 0 1 . 0 . 6 . 0 . 1 . 7 . 6 0 . 0 1 . 0 . 6 . 0 . 1 . 3 . 1 " ..
        "-2 . -2 -1 . -2 . 4 . -2 . -1 . 5 . 4 -2 . -2 -1 . -2 . 4 . 5 6 7 8 9 10 11",
        "-24 -24 -12 -24 -24 -12 -18 -17 -24 -24 -12 -24 -24 -12 -18 -17 " ..
        "-26 -26 -14 -26 -26 -14 -20 -19 -26 -26 -14 -26 -26 -14 -20 -19",
        "k.hkk.h.s.hkk.s.")
end
end

local function tocarMusica(nombre)
    MUS.pedida = nombre
    if MUS.nombre == nombre and MUS.actual and MUS.actual:isPlaying() then return end
    if MUS.actual then MUS.actual:stop() end
    MUS.actual, MUS.nombre = nil, nil
    if not (save and save.musica) then return end
    local p = MUS.pistas[nombre]
    if p then MUS.actual = p; MUS.nombre = nombre; p:play() end
end

-- ------------------------------------------------------------------ guardado (con copia de respaldo)
-- local NETAPAS = 8   (antes: solo la zona 1)
local NETAPAS = 12      -- 8 de la zona 1 + 4 de la zona 2
local NARMAS = 9        -- (antes eran 5 armas)
local FIN_ZONA1 = 8     -- la mision 8 termina la zona 1 y abre la zona 2
local function porDefecto()
    return {dif = 2, desbloq = 1, estrellas = {}, records = {}, monedas = 0, totalMonedas = 0,
        corazon = 0, escudo = 0, vidas = 0, iman = 0, turbo = false, armasC = {true}, armaIni = 1,
        arcadeRec = 0, arcadeRonda = 0, ganado = false, sonido = true, musica = true, jugadas = 0,
        ganado2 = false,
        botas = 0, dron = 0,   -- (2.0) BOTAS COHETE y DRON AMIGO del garaje
        doomsday = 0, reyes = 0, doomsita = 0, alcancia = 0, escDS = 0, corona = 0,   -- (3.0) DOOMSDAY, DOOMSITA y garaje nuevo
        radar = 0}   -- (3.0) RADAR de jaulas
end

local guardar, cargarGuardado
do
local function entero(v, a, b, def)
    if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return def end
    return max(a, min(b, floor(v)))
end
local function bits(t, n) local r = {} for i = 1, n do r[i] = t[i] and "1" or "0" end return table.concat(r) end
local function leerBits(s, n) local t = {} if type(s) == "string" then for i = 1, n do t[i] = s:sub(i, i) == "1" end end return t end

local function serializar()
    local p = {"return {"}
    local function poner(k, v)
        if type(v) == "string" then p[#p + 1] = k .. "=" .. string.format("%q", v) .. ","
        else p[#p + 1] = k .. "=" .. tostring(v) .. "," end
    end
    for _, k in ipairs({"dif", "desbloq", "monedas", "totalMonedas", "corazon", "escudo", "vidas", "iman", "turbo",
        "armaIni", "arcadeRec", "arcadeRonda", "ganado", "sonido", "musica", "jugadas", "ganado2",
        "botas", "dron",
        "doomsday", "reyes", "doomsita", "alcancia", "escDS", "corona", "radar"}) do poner(k, save[k]) end   -- (2.0) botas y dron; (3.0) DOOMSDAY
    local e = {}
    for i = 1, NETAPAS do for k = 1, 3 do e[#e + 1] = (save.estrellas[i] and save.estrellas[i][k]) and "1" or "0" end end
    poner("estrellas", table.concat(e))
    local r = {}
    for i = 1, NETAPAS do r[i] = tostring(save.records[i] or 0) end
    poner("records", table.concat(r, ","))
    -- poner("armasC", bits(save.armasC, 5))   (antes)
    poner("armasC", bits(save.armasC, NARMAS))
    p[#p + 1] = "}"
    return table.concat(p)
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

function guardar()
    if not save then return end
    local datos = serializar()
    -- el guardado anterior (si estaba bien) pasa a ser el respaldo
    if leerArchivo("partida.lua") then
        local viejo = love.filesystem.read("partida.lua")
        if viejo then love.filesystem.write("partida.bak", viejo) end
    end
    love.filesystem.write("partida.lua", datos)
end

local function aplicarGuardado(d)
    save = porDefecto()
    if type(d) ~= "table" then return end
    save.dif = entero(d.dif, 1, 3, 2)
    save.desbloq = entero(d.desbloq, 1, NETAPAS, 1)
    save.monedas = entero(d.monedas, 0, 999999, 0)
    save.totalMonedas = entero(d.totalMonedas, 0, 99999999, 0)
    save.corazon = entero(d.corazon, 0, 3, 0)
    save.escudo = entero(d.escudo, 0, 3, 0)
    save.vidas = entero(d.vidas, 0, 3, 0)
    save.iman = entero(d.iman, 0, 2, 0)
    save.turbo = d.turbo == true
    -- save.armasC = leerBits(d.armasC, 5)   (antes)
    save.armasC = leerBits(d.armasC, NARMAS)   -- un guardado viejo trae 5: las nuevas quedan sin comprar
    save.armasC[1] = true
    -- save.armaIni = entero(d.armaIni, 1, 5, 1)   (antes)
    save.armaIni = entero(d.armaIni, 1, NARMAS, 1)
    if not save.armasC[save.armaIni] then save.armaIni = 1 end
    save.arcadeRec = entero(d.arcadeRec, 0, 99999999, 0)
    save.arcadeRonda = entero(d.arcadeRonda, 0, 9999, 0)
    save.ganado = d.ganado == true
    if type(d.sonido) == "boolean" then save.sonido = d.sonido end
    if type(d.musica) == "boolean" then save.musica = d.musica end
    save.jugadas = entero(d.jugadas, 0, 9999999, 0)
    save.ganado2 = d.ganado2 == true
    save.botas = entero(d.botas, 0, 1, 0)   -- (2.0) un guardado viejo no las trae: quedan en 0
    save.dron = entero(d.dron, 0, 1, 0)
    save.doomsday = entero(d.doomsday, 0, 99999, 0)   -- (3.0) un guardado viejo no los trae: quedan en 0
    save.reyes = entero(d.reyes, 0, 99999, 0)
    save.doomsita = entero(d.doomsita, 0, 999999, 0)
    save.alcancia = entero(d.alcancia, 0, 2, 0)
    save.escDS = entero(d.escDS, 0, 1, 0)
    save.corona = entero(d.corona, 0, 1, 0)
    save.radar = entero(d.radar, 0, 1, 0)   -- (3.0)
    -- quien ya vencio la zona 1 con la version vieja encuentra la zona 2 abierta
    if save.ganado and save.desbloq < FIN_ZONA1 + 1 then save.desbloq = FIN_ZONA1 + 1 end
    if type(d.estrellas) == "string" then
        for i = 1, NETAPAS do
            save.estrellas[i] = {}
            for k = 1, 3 do save.estrellas[i][k] = d.estrellas:sub((i - 1) * 3 + k, (i - 1) * 3 + k) == "1" end
        end
    end
    if type(d.records) == "string" then
        local i = 0
        for v in d.records:gmatch("[^,]+") do
            i = i + 1
            if i <= NETAPAS then save.records[i] = entero(tonumber(v), 0, 99999999, 0) end
        end
    end
end

function cargarGuardado()
    local d = leerArchivo("partida.lua")
    local de = "partida"
    if not d then d = leerArchivo("partida.bak"); de = d and "respaldo" or "nuevo" end
    aplicarGuardado(d)
    for i = 1, NETAPAS do save.estrellas[i] = save.estrellas[i] or {} end
    return de
end
end

local function estrellasDe(i) local e = save.estrellas[i] or {} return (e[1] and 1 or 0) + (e[2] and 1 or 0) + (e[3] and 1 or 0) end
local function arcadeAbierto() return save.desbloq >= 5 or save.ganado end

-- =====================================================================
-- ARTE: un solo atlas de 512x512 hecho con codigo (pixel art)
-- =====================================================================
ART.q, ART.w, ART.h = {}, {}, {}
local PAL = {
    k = {0.06, 0.06, 0.1}, w = {1, 1, 1}, s = {0.8, 0.83, 0.9}, g = {0.5, 0.53, 0.62}, h = {0.27, 0.29, 0.37},
    b = {0.25, 0.55, 1}, d = {0.12, 0.27, 0.62}, c = {0.45, 0.95, 1}, y = {1, 0.88, 0.2}, o = {1, 0.55, 0.12},
    r = {0.95, 0.22, 0.2}, R = {0.55, 0.08, 0.1}, G = {0.32, 0.85, 0.35}, D = {0.1, 0.45, 0.2}, l = {0.75, 1, 0.45},
    p = {0.62, 0.35, 0.95}, P = {1, 0.5, 0.8}, m = {0.55, 0.35, 0.2}, n = {0.95, 0.78, 0.5}, B = {0.62, 0.8, 1},
    M = {0.3, 0.2, 0.12}, V = {0.35, 0.18, 0.5},
}
-- dibujar con el atlas (todo cae en el mismo lote: pocas llamadas)
local function rect(x, y, w, h) lg.draw(ATL, QP, x, y, 0, w, h) end
local function spr(n, x, y, flip, flipV)
    local q = ART.q[n]
    if flip or flipV then
        lg.draw(ATL, q, floor(x) + (flip and ART.w[n] or 0), floor(y) + (flipV and ART.h[n] or 0), 0, flip and -1 or 1, flipV and -1 or 1)
    else
        lg.draw(ATL, q, floor(x), floor(y))
    end
end
local function sprE(n, x, y, e, flip)   -- escalado (portada, titulo)
    lg.draw(ATL, ART.q[n], floor(x) + (flip and ART.w[n] * e or 0), floor(y), 0, flip and -e or e, e)
end
local function sprC(n, cx, cy, r, sx, sy) lg.draw(ATL, ART.q[n], cx, cy, r or 0, sx or 1, sy or 1, ART.w[n] / 2, ART.h[n] / 2) end

local TEMAS = {
    {id = "jungla",   top = {0.36, 0.78, 0.34}, fill = {0.38, 0.4, 0.46}, dark = {0.2, 0.22, 0.28}, acc = {0.95, 0.72, 0.2}, estilo = "placas"},
    {id = "fabrica",  top = {0.78, 0.48, 0.2},  fill = {0.44, 0.37, 0.33}, dark = {0.22, 0.18, 0.17}, acc = {1, 0.82, 0.1},   estilo = "placas"},
    {id = "ciudad",   top = {0.62, 0.64, 0.72}, fill = {0.38, 0.38, 0.48}, dark = {0.18, 0.18, 0.27}, acc = {1, 0.88, 0.4},   estilo = "ladrillo"},
    {id = "nieve",    top = {0.96, 0.98, 1},    fill = {0.55, 0.65, 0.86}, dark = {0.3, 0.38, 0.62},  acc = {0.7, 0.92, 1},   estilo = "roca"},
    {id = "cueva",    top = {0.66, 0.5, 0.38},  fill = {0.4, 0.3, 0.27},   dark = {0.2, 0.14, 0.14},  acc = {0.66, 0.45, 1},  estilo = "roca"},
    {id = "base",     top = {0.78, 0.84, 0.92}, fill = {0.46, 0.51, 0.62}, dark = {0.25, 0.28, 0.37}, acc = {0.3, 0.92, 1},   estilo = "placas"},
    {id = "desierto", top = {1, 0.82, 0.48},    fill = {0.82, 0.56, 0.31}, dark = {0.5, 0.32, 0.2},   acc = {0.92, 0.42, 0.2}, estilo = "roca"},
    {id = "nave",     top = {0.6, 0.96, 0.5},   fill = {0.44, 0.26, 0.52}, dark = {0.22, 0.12, 0.28}, acc = {1, 0.42, 0.82},  estilo = "organico"},
    -- ZONA 2
    {id = "volcan",   top = {0.55, 0.3, 0.25},  fill = {0.3, 0.2, 0.2},    dark = {0.15, 0.08, 0.09}, acc = {1, 0.5, 0.1},    estilo = "roca"},
    {id = "luna",     top = {0.86, 0.87, 0.9},  fill = {0.55, 0.56, 0.62}, dark = {0.32, 0.33, 0.4},  acc = {0.7, 0.75, 0.85}, estilo = "roca"},
    {id = "cristal",  top = {0.6, 0.9, 1},      fill = {0.3, 0.3, 0.6},    dark = {0.16, 0.14, 0.36}, acc = {0.5, 1, 1},      estilo = "placas"},
    {id = "fortaleza", top = {0.7, 0.25, 0.3},  fill = {0.32, 0.27, 0.35}, dark = {0.16, 0.12, 0.2},  acc = {1, 0.25, 0.3},    estilo = "ladrillo"},
}

do
local AID   -- ImageData del atlas mientras se construye
local pinta = {ox = 0, oy = 0, w = 0, h = 0}

local function reservar(w, h)
    local pk = ART.pack
    if pk.x + w + 1 > 512 then pk.x = 1; pk.y = pk.y + pk.fila + 1; pk.fila = 0 end
    local x, y = pk.x, pk.y
    pk.x = pk.x + w + 1
    if h > pk.fila then pk.fila = h end
    return x, y
end
local function pset(x, y, c, a)
    x, y = floor(x), floor(y)
    if x >= 0 and y >= 0 and x < pinta.w and y < pinta.h then AID:setPixel(pinta.ox + x, pinta.oy + y, c[1], c[2], c[3], a or 1) end
end
local function pget(x, y)
    if x < 0 or y < 0 or x >= pinta.w or y >= pinta.h then return 0 end
    local _, _, _, a = AID:getPixel(pinta.ox + x, pinta.oy + y)
    return a
end
local function prect(x, y, w, h, c, a) for j = y, y + h - 1 do for i = x, x + w - 1 do pset(i, j, c, a) end end end
local function pell(cx, cy, rx, ry, c, a)
    for j = floor(cy - ry), floor(cy + ry) do
        for i = floor(cx - rx), floor(cx + rx) do
            local dx, dy = (i + 0.5 - cx) / rx, (j + 0.5 - cy) / ry
            if dx * dx + dy * dy <= 1 then pset(i, j, c, a) end
        end
    end
end
local function pcirc(cx, cy, r, c, a) pell(cx, cy, r, r, c, a) end
local function plinea(x0, y0, x1, y1, c)
    local n = max(abs(x1 - x0), abs(y1 - y0))
    for i = 0, n do local t = (n == 0) and 0 or i / n; pset(x0 + (x1 - x0) * t + 0.5, y0 + (y1 - y0) * t + 0.5, c) end
end
-- contorno oscuro alrededor de todo lo pintado
local function pcontorno(c)
    c = c or PAL.k
    local marcas = {}
    for y = 0, pinta.h - 1 do
        for x = 0, pinta.w - 1 do
            if pget(x, y) == 0 and (pget(x - 1, y) > 0 or pget(x + 1, y) > 0 or pget(x, y - 1) > 0 or pget(x, y + 1) > 0) then
                marcas[#marcas + 1] = x; marcas[#marcas + 1] = y
            end
        end
    end
    for i = 1, #marcas, 2 do pset(marcas[i], marcas[i + 1], c) end
end
local function pglifo(ch, x, y, c)
    local g = glifo(ch)
    for f = 1, 5 do for k = 1, #g[1] do if g[f]:sub(k, k) == "1" then pset(x + k - 1, y + f - 1, c) end end end
end

local function defSpr(nombre, filas)
    local w, h = #filas[1], #filas
    local x, y = reservar(w, h)
    pinta.ox, pinta.oy, pinta.w, pinta.h = x, y, w, h
    for j = 1, h do
        local f = filas[j]
        for i = 1, w do
            local c = PAL[f:sub(i, i)]
            if c then pset(i - 1, j - 1, c) end
        end
    end
    ART.def[nombre] = {x, y, w, h}
end
local function defPint(nombre, w, h, fn)
    local x, y = reservar(w, h)
    pinta.ox, pinta.oy, pinta.w, pinta.h = x, y, w, h
    fn(w, h)
    ART.def[nombre] = {x, y, w, h}
end

-- ------------------------------------------------------------------ sprites de MAXI y la moto
local function spritesHeroe()
    defSpr("maxi", {
        "....yy....",
        ".....k....",
        "..kkkkkk..",
        ".kbbbbbbk.",
        ".kbkkkkkkk",
        ".kbkccccwk",
        ".kbkccccck",
        ".kbbkkkkk.",
        "..kssssk..",
        ".kdbbbbdk.",
        ".kbbyybbk.",
        ".kdbbbbdk.",
        "..kkkkkk..",
    })
    defSpr("maxi_parpadeo", {
        "....yy....",
        ".....k....",
        "..kkkkkk..",
        ".kbbbbbbk.",
        ".kbkkkkkkk",
        ".kbkkkkkkk",
        ".kbkccccck",
        ".kbbkkkkk.",
        "..kssssk..",
        ".kdbbbbdk.",
        ".kbbyybbk.",
        ".kdbbbbdk.",
        "..kkkkkk..",
    })
    defSpr("arma_diag", {
        ".....kk",
        "....ksk",
        "...kgk.",
        "..kgk..",
        ".kgk...",
        "kgk....",
        "kk.....",
    })
    defSpr("moto", {
        "......kkkkk.......",
        ".....kcccccck.....",
        "kkkkkkrrrrrrrkkkk.",
        "krrrrrrrrrrrrrrrok",
        "kRRRRRRRRRRRRRRRRk",
        ".kkhhhhhhhhhhhhkk.",
        "..kgggk....kgggk..",
        "...kok......kok...",
    })
    defSpr("minimaxi", {
        "...y..",
        "..kk..",
        ".kbbk.",
        "kbcck.",
        "kbbbbk",
        ".kddk.",
        ".k..k.",
    })
end

-- ------------------------------------------------------------------ enemigos
local function spritesEnemigos()
    local cuerpo = {
        "...kkkk...",
        "..krrrrk..",
        ".krrrrrrk.",
        ".krkyyykk.",
        ".krrrrrrk.",
        "..kkkkkk..",
        ".khhhhhhk.",
        "khgRhhhghk",
        "khhhhhhhhk",
        ".kkhhhhkk.",
    }
    local a, b = {}, {}
    for i = 1, #cuerpo do a[i] = cuerpo[i]; b[i] = cuerpo[i] end
    a[11] = "..kh..hk.."; a[12] = "..kk..kk.."
    b[11] = ".kh....hk."; b[12] = ".kk....kk."
    defSpr("soldabot1", a); defSpr("soldabot2", b)
    defPint("rodabot", 11, 11, function()
        pcirc(5.5, 5.5, 5.5, PAL.h); pcirc(5.5, 5.5, 4.2, PAL.g)
        plinea(2, 5, 9, 5, PAL.h); plinea(5, 2, 5, 9, PAL.h)
        pcirc(5.5, 5.5, 2, PAL.r); pset(5, 4, PAL.y)
    end)
    defSpr("dron1", {
        "kkkkk..kkkkk",
        "..k......k..",
        "..kkkkkkkk..",
        ".kggggggggk.",
        "kgsgkrrkgsgk",
        ".kggggggggk.",
        "..khk..khk..",
        "...k....k...",
    })
    defSpr("dron2", {
        ".kkk....kkk.",
        "..k......k..",
        "..kkkkkkkk..",
        ".kggggggggk.",
        "kgsgkrrkgsgk",
        ".kggggggggk.",
        "..khk..khk..",
        "...k....k...",
    })
    defSpr("torreta", {
        "...kkkkkk...",
        "..khhhhhhk..",
        ".khgrrrrghk.",
        ".khhhhhhhhk.",
        "kggggggggggk",
        "khhhhhhhhhhk",
        "kkkkkkkkkkkk",
    })
    defSpr("canon_diag", {
        "....kk",
        "...kgk",
        "..kgk.",
        ".kgk..",
        "kgk...",
        "kk....",
    })
    local bicho = {
        "...kkkkk...",
        "..kGGGGGk..",
        ".kGlGGGlGk.",
        "kGGrGGGrGGk",
        "kDGGGGGGGDk",
        ".kDDDDDDDk.",
    }
    a, b = {}, {}
    for i = 1, #bicho do a[i] = bicho[i]; b[i] = bicho[i] end
    a[7] = "k.k.k.k.k.k"; b[7] = ".k.k.k.k.k."
    defSpr("bicho1", a); defSpr("bicho2", b)
    defSpr("avispa1", {
        "..cc....cc..",
        ".cccc..cccc.",
        "..ccckkccc..",
        "...kppppk...",
        "..kpPrrPpk..",
        "..kppppppk..",
        "...kpkpkpk..",
        "....kpkpk...",
        ".....kkk....",
    })
    defSpr("avispa2", {
        "............",
        "cccc....cccc",
        ".cccckkcccc.",
        "...kppppk...",
        "..kpPrrPpk..",
        "..kppppppk..",
        "...kpkpkpk..",
        "....kpkpk...",
        ".....kkk....",
    })
    defSpr("mortero", {
        "....kkk.....",
        "...kgggk....",
        "...kgggk....",
        "..kkkkkkk...",
        ".kooooooook.",
        ".kokkkkkkok.",
        ".kokyyyykok.",
        ".kooooooook.",
        "khhhhhhhhhhk",
        "khkkhhhhkkhk",
        ".kk......kk.",
    })
    defSpr("saltarin1", {
        "..kkkkkk..",
        ".kPPPPPPk.",
        "kPPwkPwkPk",
        "kPPPPPPPPk",
        ".kPPPPPPk.",
        "..kkkkkk..",
        "...kgk....",
        "....kgk...",
        "...kgk....",
        "....kgk...",
        "..kkkkkk..",
        "..khhhhk..",
    })
    defSpr("saltarin2", {
        "..kkkkkk..",
        ".kPPPPPPk.",
        "kPPwkPwkPk",
        "kPPPPPPPPk",
        ".kPPPPPPk.",
        "..kkkkkk..",
        "...kgk....",
        "....kgk...",
        "..kkkkkk..",
        "..khhhhk..",
    })
    defSpr("huevo", {
        "...kkkk...",
        "..kllllk..",
        ".klGGGGlk.",
        ".kGGPPGGk.",
        "klGPrrPGlk",
        "kGGPrrPGGk",
        "kGGGPPGGGk",
        "kDGGGGGGDk",
        ".kDGGGGDk.",
        ".kDDDDDDk.",
        "kDDkDDkDDk",
        "kkk.kk.kkk",
    })
    defPint("jaula", 14, 15, function()
        prect(0, 0, 14, 2, PAL.h); prect(0, 13, 14, 2, PAL.h)
        for x = 0, 13, 3 do prect(x, 2, 1, 11, PAL.g) end
        prect(13, 2, 1, 11, PAL.g)
        prect(1, 0, 12, 1, PAL.s)
        pset(6, 1, PAL.y); pset(7, 1, PAL.y)
    end)
    -- ZONA 2: enemigos nuevos
    defSpr("magmita", {
        "...kkkk...",
        "..korrok..",
        ".korrrrok.",
        "korwkrwkok",
        "korrrrrrok",
        "kooryyrook",
        ".kooooook.",
        "..kkkkkk..",
    })
    defSpr("escudobot", {
        "..kkkkk.....",
        ".khhhhhk....",
        ".khrrrhk.kk.",
        ".khhhhhk.kck",
        "..kkkkk.kcBk",
        ".kgggggkkcBk",
        "kgsggggkkcBk",
        "kggggggkkcBk",
        "kggggggkkcBk",
        ".kgggggk.kck",
        "..kg.gk...k.",
        "..kg.gk.....",
        ".kkk.kkk....",
    })
    defSpr("ovni", {
        ".....kkkk.....",
        "....kcwcck....",
        "..kkkkkkkkkk..",
        ".kssyssyssysk.",
        "kggggggggggggk",
        ".kkhhhhhhhhkk.",
        "...k.k..k.k...",
    })
    defSpr("topo", {
        "...kkkkk....",
        "..kmmmmmk...",
        ".kmmwkmmmk..",
        ".kmmmmmmmkk.",
        "kmmnnmmmmksk",
        "kmnnnmmmmkss",
        "kmmmmmmmmksk",
        ".kmmmmmmmkk.",
        ".khkhkhkhk..",
        "..k.k.k.k...",
    })
    defSpr("cohete", {
        "...kkkkkk.....",
        "..khhhhhhkk...",
        "okhrrhhhhhhkk.",
        "ykhrrhhhwhhhck",
        "okhrrhhhhhhkk.",
        "..khhhhhhkk...",
        "...kkkkkk.....",
    })
    defSpr("caja", {
        "kkkkkkkkkk",
        "kyyyyyyyyk",
        "kmokmmkomk",
        "kmmokkommk",
        "kmmmkkmmmk",
        "kmmokkommk",
        "kmokmmkomk",
        "kommmmmmok",
        "kkkkkkkkkk",
    })
end

-- ------------------------------------------------------------------ objetos, balas y detalles
local function spritesObjetos()
    -- local capsulas = {A = PAL.o, R = PAL.c, B = PAL.G, L = PAL.r, T = PAL.y, E = PAL.B, M = PAL.y}   (antes)
    --[[ (antes)
    local capsulas = {A = PAL.o, R = PAL.c, B = PAL.G, L = PAL.r, T = PAL.y, E = PAL.B, M = PAL.y,
        O = PAL.p, G = PAL.l, S = PAL.s, C = PAL.w, V = PAL.P}
    ]]
    local capsulas = {A = PAL.o, R = PAL.c, B = PAL.G, L = PAL.r, T = PAL.y, E = PAL.B, M = PAL.y,
        O = PAL.p, G = PAL.l, S = PAL.s, C = PAL.w, V = PAL.P,
        D = PAL.b}   -- (2.0) D = DRON AMIGO
    for letra, col in pairs(capsulas) do
        defPint("cap_" .. letra, 11, 11, function()
            pcirc(5.5, 5.5, 5.5, PAL.k); pcirc(5.5, 5.5, 4.5, col); pcirc(4.5, 4, 2, PAL.w, 0.55)
            pglifo(letra, 4, 3, PAL.k)
        end)
    end
    defPint("cap_I", 11, 11, function()   -- invencible: capsula arcoiris
        pcirc(5.5, 5.5, 5.5, PAL.k)
        local bandas = {PAL.r, PAL.o, PAL.y, PAL.G, PAL.b, PAL.p}
        for j = 1, 9 do for i = 1, 9 do
            local dx, dy = i + 0.5 - 5.5, j + 0.5 - 5.5
            if dx * dx + dy * dy <= 20.25 then pset(i, j, bandas[floor((j - 1) / 1.5) + 1]) end
        end end
        pcirc(4.5, 4, 2, PAL.w, 0.55)
        pglifo("I", 4, 3, PAL.k)
    end)
    -- (2.0) el DRON AMIGO: robotito verde con helice
    defSpr("dron_amigo", {
        ".kkkkk.",
        "...s...",
        ".kkkkk.",
        "kGGGGGk",
        "kGwkwGk",
        "kGGGGGk",
        ".kDDDk.",
    })
    defPint("moneda1", 7, 7, function() pcirc(3.5, 3.5, 3.5, PAL.o); pcirc(3.5, 3.5, 2.6, PAL.y); pset(3, 3, PAL.o); pset(2, 2, PAL.w) end)
    defPint("moneda2", 7, 7, function() prect(2, 0, 3, 7, PAL.o); prect(3, 1, 1, 5, PAL.y) end)
    defSpr("corazon", {
        ".rr.rr.",
        "rwrrrrr",
        "rrrrrrr",
        ".rrrrr.",
        "..rrr..",
        "...r...",
    })
    defSpr("corazon_vacio", {
        ".hh.hh.",
        "h..h..h",
        "h.....h",
        ".h...h.",
        "..h.h..",
        "...h...",
    })
    defSpr("escudo", {
        "kkkkkkk",
        "kcccddk",
        "kcwccdk",
        "kccccdk",
        ".kccck.",
        "..kck..",
        "...k...",
    })
    defSpr("estrella", {
        "...y...",
        "...y...",
        "yyyyyyy",
        ".yyyyy.",
        "..yyy..",
        ".yy.yy.",
        "y.....y",
    })
    defSpr("estrella_vacia", {
        "...h...",
        "...h...",
        "hhhhhhh",
        ".hhhhh.",
        "..hhh..",
        ".hh.hh.",
        "h.....h",
    })
    defSpr("candado", {
        "..kkk..",
        ".k...k.",
        ".k...k.",
        "kyyyyyk",
        "kyykyyk",
        "kyykyyk",
        "kyyyyyk",
        "kkkkkkk",
    })
    defPint("bandera_off", 10, 20, function() prect(1, 0, 2, 20, PAL.g); prect(3, 1, 7, 5, PAL.r); prect(0, 18, 4, 2, PAL.h) end)
    defPint("bandera_on", 10, 20, function() prect(1, 0, 2, 20, PAL.s); prect(3, 1, 7, 5, PAL.G); pset(5, 3, PAL.w); prect(0, 18, 4, 2, PAL.h) end)
    defPint("burbuja", 18, 22, function()
        pell(9, 11, 9, 11, PAL.c, 0.35); pell(9, 11, 7.5, 9.5, PAL.c, 0); pell(9, 11, 8, 10, PAL.c, 0)
        for j = 0, 21 do for i = 0, 17 do
            local dx, dy = (i + 0.5 - 9) / 9, (j + 0.5 - 11) / 11
            local d = dx * dx + dy * dy
            if d <= 1 and d > 0.72 then pset(i, j, PAL.c, 0.55) end
        end end
        pset(5, 4, PAL.w); pset(4, 5, PAL.w)
    end)
    -- balas de MAXI
    defSpr("b_blaster", {".yy.", "ywwy", ".yy."})
    defSpr("b_abanico", {".o.", "owo", ".o."})
    defPint("b_rayo", 10, 3, function() prect(0, 0, 10, 3, PAL.c); prect(1, 1, 8, 1, PAL.w) end)
    defSpr("b_busca", {"..G..", ".GlG.", "GlwlG", ".GlG.", "..G.."})
    defPint("b_llama1", 7, 7, function() pcirc(3.5, 3.5, 3.5, PAL.r); pcirc(3.5, 3.5, 2.4, PAL.o); pcirc(3.5, 3.5, 1.2, PAL.y) end)
    defPint("b_llama2", 7, 7, function() pcirc(3.5, 3.5, 3, PAL.o); pcirc(3.5, 3.5, 1.8, PAL.y); pset(3, 3, PAL.w) end)
    defPint("b_onda", 5, 5, function() pcirc(2.5, 2.5, 2.5, PAL.p); pcirc(2.5, 2.5, 1.5, PAL.P); pset(2, 2, PAL.w) end)
    defPint("b_granada", 6, 7, function() pcirc(3, 4, 3, PAL.D); pcirc(3, 4, 2, PAL.G); pset(2, 3, PAL.l); prect(2, 0, 2, 2, PAL.g) end)
    defPint("b_sierra", 9, 9, function()
        for k = 0, 7 do local a = k * PI / 4; pset(4.5 + cos(a) * 4, 4.5 + sin(a) * 4, PAL.g) end
        pcirc(4.5, 4.5, 3.4, PAL.s); pcirc(4.5, 4.5, 1.4, PAL.h); pset(3, 3, PAL.w)
    end)
    -- balas enemigas
    defPint("e_fuego", 5, 5, function() pcirc(2.5, 2.5, 2.5, PAL.r); pcirc(2.5, 2.5, 1.6, PAL.o); pset(2, 2, PAL.y) end)
    defSpr("e_bola", {".rr.", "rPPr", "rPPr", ".rr."})
    defSpr("e_bomba", {"..y..", ".kk..", "khhhk", "khhhk", "khhhk", ".kkk."})
    defPint("e_onda", 10, 7, function()
        for i = 0, 9 do local hgt = floor(6 - abs(i - 4.5) * 1.1); prect(i, 7 - hgt, 1, hgt, PAL.c) end
        for i = 2, 7 do pset(i, 6, PAL.w) end
    end)
    defPint("e_roca", 7, 7, function() pcirc(3.5, 3.5, 3.5, PAL.M); pcirc(3, 3, 2.5, PAL.m); pset(2, 2, PAL.n) end)
    defSpr("e_acido", {".ll.", "lGGl", "lGGl", ".ll."})
    defPint("e_nieve", 6, 6, function() pcirc(3, 3, 3, PAL.B); pcirc(2.6, 2.6, 2.2, PAL.w) end)
    defSpr("e_misil", {"kkkk...", "ksssrro", "kkkk..."})
    -- explosiones
    for i = 1, 3 do
        defPint("expl" .. i, 18, 18, function()
            local r = 3 + i * 2.2
            pcirc(9, 9, r, PAL.r); pcirc(9, 9, r * 0.72, PAL.o); pcirc(9, 9, r * 0.42, PAL.y)
            if i == 3 then pcirc(9, 9, r * 0.6, PAL.h); pcirc(9, 9, r * 0.35, PAL.g) end
        end)
    end
    defSpr("flecha", {"k....", "kk...", "kyk..", "kyyk.", "kyk..", "kk...", "k...."})
end

-- ------------------------------------------------------------------ jefes (pintados con codigo)
local function spritesJefes()
    -- 1 TRONCOTRON: arbol de metal
    defPint("j1", 44, 76, function()
        pell(22, 17, 21, 16, PAL.D); pell(13, 12, 8, 6, PAL.G); pell(31, 13, 7, 6, PAL.G); pell(22, 7, 7, 4, PAL.l)
        for i = 0, 6 do pset(6 + i * 5, 22 + (i % 2) * 3, PAL.l) end
        prect(13, 27, 18, 45, {0.42, 0.4, 0.44}); prect(13, 27, 3, 45, {0.56, 0.54, 0.58})
        for yy = 30, 68, 6 do prect(13, yy, 18, 1, PAL.h) end
        for yy = 32, 66, 8 do pset(17, yy, PAL.s); pset(27, yy + 3, PAL.s) end
        prect(5, 70, 34, 6, PAL.h); prect(9, 68, 26, 2, PAL.g)
        prect(15, 33, 5, 3, PAL.y); prect(24, 33, 5, 3, PAL.y); pset(17, 34, PAL.k); pset(26, 34, PAL.k)
        pcirc(22, 50, 7, PAL.g); pcirc(22, 50, 5, PAL.h); prect(16, 49, 13, 2, PAL.k)
        pcontorno()
    end)
    defPint("j1_rama", 18, 7, function()
        prect(5, 2, 13, 3, PAL.m); prect(5, 2, 13, 1, PAL.n); prect(0, 1, 7, 5, PAL.h); prect(0, 2, 2, 3, PAL.k); pset(4, 2, PAL.s)
        pcontorno()
    end)
    defPint("j1_nucleo", 12, 12, function() pcirc(6, 6, 6, PAL.R); pcirc(6, 6, 4.5, PAL.r); pcirc(6, 6, 2.5, PAL.o); pcirc(5, 5, 1.2, PAL.y) end)
    -- 2 PRENSATRON: grua prensa de fabrica
    defPint("j2", 46, 42, function()
        prect(3, 0, 40, 15, PAL.y)
        for i = -14, 40, 6 do for k = 0, 2 do plinea(3 + i + k, 14, 3 + i + k + 14, 0, PAL.k) end end
        prect(3, 0, 40, 1, PAL.w)
        prect(8, 15, 30, 7, PAL.h); prect(11, 17, 24, 3, PAL.k); prect(13, 18, 20, 1, PAL.r)
        prect(9, 22, 4, 10, PAL.s); prect(33, 22, 4, 10, PAL.s)
        prect(1, 32, 44, 9, PAL.g); prect(1, 32, 44, 2, PAL.s); prect(1, 39, 44, 2, PAL.h)
        for i = 4, 42, 6 do pset(i, 36, PAL.k) end
        pcontorno()
    end)
    -- 3 HELICOBOT
    defPint("j3", 54, 28, function()
        pell(27, 15, 22, 9, PAL.g); pell(27, 13, 20, 6, PAL.s)
        prect(44, 11, 10, 4, PAL.h); prect(50, 7, 3, 10, PAL.h)
        pell(11, 15, 7, 6, PAL.R); pell(10, 14, 5, 4, PAL.r); pset(8, 12, PAL.w); pset(9, 12, PAL.w)
        prect(19, 20, 16, 4, PAL.h); prect(19, 21, 3, 2, PAL.r); prect(32, 21, 3, 2, PAL.r)
        prect(9, 26, 34, 2, PAL.k); prect(14, 23, 2, 3, PAL.k); prect(36, 23, 2, 3, PAL.k)
        prect(25, 2, 4, 5, PAL.h)
        pcontorno()
    end)
    -- 4 YETIMECA
    defPint("j4", 42, 46, function()
        pell(21, 26, 17, 16, PAL.w); pell(25, 30, 12, 11, PAL.B)
        pell(21, 10, 10, 9, PAL.w)
        prect(14, 7, 14, 6, PAL.h); prect(16, 9, 3, 2, PAL.r); prect(23, 9, 3, 2, PAL.r)
        pell(5, 27, 5, 11, PAL.B); pell(37, 27, 5, 11, PAL.B); pell(4, 24, 4, 7, PAL.w); pell(38, 24, 4, 7, PAL.w)
        prect(7, 32, 28, 3, PAL.g); prect(18, 32, 6, 3, PAL.y)
        prect(10, 40, 9, 6, PAL.g); prect(23, 40, 9, 6, PAL.g); prect(9, 44, 11, 2, PAL.h); prect(22, 44, 11, 2, PAL.h)
        pcontorno()
    end)
    -- 5 GUSANO ROCA
    defPint("j5", 26, 26, function()
        pcirc(13, 13, 12, PAL.m); pcirc(11, 11, 9, {0.66, 0.46, 0.3})
        for i = 0, 5 do pset(5 + i * 3, 6 + (i % 3) * 5, PAL.M) end
        for k = 0, 3 do plinea(1 + k, 13 - k, 1 + k, 13 + k, PAL.s) end
        prect(0, 12, 4, 2, PAL.g)
        prect(9, 7, 4, 3, PAL.y); prect(9, 16, 4, 3, PAL.y); pset(10, 8, PAL.k); pset(10, 17, PAL.k)
        pcontorno()
    end)
    defPint("j5_seg", 18, 18, function()
        pcirc(9, 9, 8, PAL.m); pcirc(8, 8, 6, {0.66, 0.46, 0.3}); prect(2, 8, 14, 2, PAL.M); pset(6, 5, PAL.n)
        pcontorno()
    end)
    -- 6 NUCLEO CENTINELA
    defPint("j6", 38, 38, function()
        pcirc(19, 19, 18, PAL.V); pcirc(19, 19, 15, PAL.p); pcirc(15, 14, 6, {0.8, 0.6, 1})
        for i = 0, 7 do local a = i * PI / 4; pcirc(19 + cos(a) * 15, 19 + sin(a) * 15, 1.5, PAL.s) end
        pcirc(19, 19, 8, PAL.k); pcirc(19, 19, 7, PAL.c); pcirc(19, 19, 3, PAL.k); pset(17, 16, PAL.w)
        pcontorno()
    end)
    defPint("j6_orbe", 10, 10, function() pcirc(5, 5, 5, PAL.d); pcirc(5, 5, 3.8, PAL.c); pcirc(4, 4, 1.5, PAL.w); pcontorno() end)
    -- 7 ESCORPIOTRON
    defPint("j7", 62, 32, function()
        for i = 0, 3 do
            local x = 18 + i * 8
            plinea(x, 22, x - 4, 31, PAL.h); plinea(x + 1, 22, x - 3, 31, PAL.h)
        end
        pell(32, 19, 22, 9, PAL.n); pell(32, 16, 19, 5, {1, 0.9, 0.65})
        for i = 0, 4 do prect(17 + i * 7, 13, 1, 13, PAL.m) end
        pell(9, 19, 5, 4, PAL.n); prect(4, 18, 4, 2, PAL.k)
        pell(6, 11, 6, 4, PAL.n); prect(0, 10, 5, 2, PAL.k); pell(6, 27, 6, 4, PAL.n); prect(0, 27, 5, 2, PAL.k)
        prect(9, 16, 2, 2, PAL.r); prect(9, 21, 2, 2, PAL.r)
        pcontorno()
    end)
    defPint("j7_cola", 10, 10, function() pcirc(5, 5, 5, PAL.n); pcirc(4, 4, 3, {1, 0.9, 0.65}); pcontorno() end)
    defPint("j7_aguijon", 12, 12, function()
        pcirc(7, 7, 5, PAL.n); for k = 0, 4 do plinea(2 + k, 7 - k, 0, 7 - k * 0.5, PAL.r) end
        pset(0, 7, PAL.r); pset(1, 6, PAL.r); pcontorno()
    end)
    -- 8 REINA COLMENA
    defPint("j8", 74, 74, function()
        pell(37, 46, 33, 27, PAL.V); pell(37, 44, 29, 23, PAL.p)
        for i = 0, 4 do pell(37, 30 + i * 10, 26 - i * 2, 2, PAL.V) end
        pell(37, 20, 21, 17, PAL.P); pell(37, 22, 18, 13, PAL.p)
        for i = 0, 4 do local x = 21 + i * 8; plinea(x, 8, x - 2 + i, 0, PAL.P); plinea(x + 1, 8, x - 1 + i, 0, PAL.P) end
        pcirc(29, 18, 4, PAL.k); pcirc(45, 18, 4, PAL.k); pcirc(29, 18, 3, PAL.G); pcirc(45, 18, 3, PAL.G)
        pcirc(33, 26, 2, PAL.l); pcirc(41, 26, 2, PAL.l); pset(28, 17, PAL.w); pset(44, 17, PAL.w)
        for k = 0, 6 do plinea(26 + k, 32, 30, 40, PAL.h); plinea(48 - k, 32, 44, 40, PAL.h) end
        pcirc(37, 52, 9, PAL.R); pcirc(37, 52, 7, PAL.k)
        pcontorno()
    end)
    defPint("j8_corazon", 16, 16, function()
        pcirc(5, 6, 5, PAL.r); pcirc(11, 6, 5, PAL.r); for j = 6, 15 do local w = floor((15 - j) * 1.1); prect(8 - w, j, w * 2, 1, PAL.r) end
        pcirc(5, 5, 2, PAL.P); pcontorno()
    end)
    -- 9 MAGMATRON: gigante de roca y lava
    defPint("j9", 44, 46, function()
        pell(5, 29, 5, 10, PAL.M); pell(39, 29, 5, 10, PAL.M)
        pcirc(5, 39, 4.5, PAL.m); pcirc(39, 39, 4.5, PAL.m)
        prect(11, 38, 9, 7, PAL.M); prect(24, 38, 9, 7, PAL.M); prect(10, 43, 11, 3, PAL.k); prect(23, 43, 11, 3, PAL.k)
        pell(22, 27, 17, 15, PAL.M); pell(21, 25, 14, 12, PAL.m)
        plinea(12, 21, 17, 33, PAL.o); plinea(31, 19, 27, 35, PAL.o); plinea(18, 31, 23, 40, PAL.r)
        pcirc(22, 28, 4.5, PAL.o); pcirc(22, 28, 2.5, PAL.y)
        pell(22, 10, 10, 9, PAL.M); pell(21, 9, 8, 7, PAL.m)
        prect(15, 7, 5, 3, PAL.y); prect(24, 7, 5, 3, PAL.y); pset(17, 8, PAL.r); pset(26, 8, PAL.r)
        prect(16, 14, 12, 2, PAL.o); prect(18, 14, 8, 1, PAL.y)
        pset(14, 2, PAL.o); pset(22, 1, PAL.o); pset(29, 3, PAL.o)
        pcontorno()
    end)
    -- 10 PLATILLO MAYOR: la nave nodriza
    defPint("j10", 62, 28, function()
        pell(31, 10, 12, 9, PAL.c); pell(31, 10, 10, 7, PAL.B)
        pcirc(31, 10, 4, PAL.G); pset(29, 9, PAL.k); pset(33, 9, PAL.k); pset(28, 7, PAL.w)
        pell(31, 18, 30, 7, PAL.g); pell(31, 16, 28, 4, PAL.s)
        for i = 0, 6 do pcirc(4 + i * 9, 19, 1.6, (i % 2 == 0) and PAL.y or PAL.r) end
        prect(18, 23, 26, 4, PAL.h); pcirc(31, 25, 3, PAL.r); pset(30, 24, PAL.w)
        pcontorno()
    end)
    -- 11 GOLEM CRISTAL
    defPint("j11", 40, 44, function()
        for k = 0, 4 do local x = 8 + k * 6; plinea(x, 12, x + 2, 1 + (k % 2) * 3, PAL.c); plinea(x + 1, 12, x + 3, 2 + (k % 2) * 3, PAL.B) end
        pell(4, 26, 4, 10, PAL.d); pell(36, 26, 4, 10, PAL.d)
        pell(20, 25, 16, 18, PAL.d); pell(20, 23, 13, 15, PAL.b)
        plinea(9, 14, 20, 40, PAL.B); plinea(31, 14, 20, 40, PAL.B); plinea(20, 8, 20, 42, PAL.c)
        prect(12, 17, 5, 3, PAL.w); prect(23, 17, 5, 3, PAL.w); pset(14, 18, PAL.p); pset(25, 18, PAL.p)
        pcirc(20, 30, 4, PAL.P); pcirc(19, 29, 1.5, PAL.w)
        prect(11, 40, 7, 4, PAL.d); prect(22, 40, 7, 4, PAL.d)
        pcontorno()
    end)
    defPint("j11_orbe", 9, 11, function()
        for j = 0, 10 do local w = floor(4.5 - abs(j - 5) * 0.85 + 0.5); if w > 0 then prect(4 - w + 1, j, w * 2 - 1, 1, PAL.c) end end
        plinea(4, 1, 4, 9, PAL.w); pset(3, 4, PAL.B); pset(5, 6, PAL.B)
        pcontorno()
    end)
    -- 12 OMEGA: el robot gigante del final
    defPint("j12", 58, 64, function()
        pell(9, 25, 9, 7, PAL.h); pell(49, 25, 9, 7, PAL.h)
        prect(3, 28, 10, 20, PAL.g); prect(45, 28, 10, 20, PAL.g); prect(3, 28, 2, 20, PAL.s); prect(45, 28, 2, 20, PAL.s)
        prect(1, 46, 13, 6, PAL.k); prect(44, 46, 13, 6, PAL.k); prect(2, 48, 3, 2, PAL.r); prect(53, 48, 3, 2, PAL.r)
        prect(15, 47, 11, 13, PAL.h); prect(32, 47, 11, 13, PAL.h)
        prect(12, 59, 15, 5, PAL.k); prect(31, 59, 15, 5, PAL.k)
        prect(12, 21, 34, 28, PAL.V); prect(14, 23, 30, 24, PAL.p); prect(14, 23, 30, 2, PAL.P)
        pcirc(29, 35, 7, PAL.k); pcirc(29, 35, 5, PAL.R); pcirc(29, 35, 3, PAL.r); pset(28, 34, PAL.w)
        prect(17, 3, 24, 19, PAL.h); prect(17, 3, 24, 2, PAL.s)
        prect(19, 9, 20, 6, PAL.k); prect(20, 10, 18, 3, PAL.r); prect(22, 11, 3, 1, PAL.y); prect(33, 11, 3, 1, PAL.y)
        prect(23, 17, 12, 2, PAL.k)
        prect(28, 0, 2, 4, PAL.g); pset(28, 0, PAL.r); pset(29, 0, PAL.r)
        pcontorno()
    end)
end

-- ------------------------------------------------------------------ cuadros (tiles) por tema
local function spritesTiles()
    local sem = 7
    local function aleat() sem = (sem * 1103515245 + 12345) % 2147483648; return sem / 2147483648 end
    local function mezcla(a, b, t) return {a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t} end
    for ti, T in ipairs(TEMAS) do
        local claro = mezcla(T.fill, {1, 1, 1}, 0.25)
        local function relleno()
            prect(0, 0, 8, 8, T.fill)
            if T.estilo == "placas" then
                prect(0, 7, 8, 1, T.dark); prect(7, 0, 1, 8, T.dark); prect(0, 0, 7, 1, claro)
                pset(1, 1, T.dark); pset(5, 5, T.dark)
            elseif T.estilo == "ladrillo" then
                prect(0, 3, 8, 1, T.dark); prect(0, 7, 8, 1, T.dark); prect(3, 0, 1, 3, T.dark); prect(6, 4, 1, 3, T.dark)
                if aleat() < 0.4 then prect(4, 1, 2, 1, T.acc, 0.6) end
            elseif T.estilo == "roca" then
                for k = 1, 5 do pset(floor(aleat() * 8), floor(aleat() * 8), T.dark) end
                for k = 1, 3 do pset(floor(aleat() * 8), floor(aleat() * 8), claro) end
            else
                for k = 1, 4 do pset(floor(aleat() * 8), floor(aleat() * 8), T.dark) end
                pset(floor(aleat() * 8), floor(aleat() * 8), T.acc)
            end
        end
        defPint("t" .. ti .. "_relleno", 8, 8, relleno)
        defPint("t" .. ti .. "_relleno2", 8, 8, function()
            relleno()
            if T.estilo == "roca" or T.estilo == "organico" then pset(2, 4, T.acc); pset(3, 4, T.acc) else prect(2, 2, 4, 4, T.dark); prect(3, 3, 2, 2, T.acc) end
        end)
        defPint("t" .. ti .. "_arriba", 8, 8, function()
            relleno()
            prect(0, 0, 8, 3, T.top); prect(0, 0, 8, 1, mezcla(T.top, {1, 1, 1}, 0.4)); prect(0, 3, 8, 1, T.dark)
            if T.id == "jungla" or T.id == "nave" then pset(floor(aleat() * 8), 3, T.top); pset(floor(aleat() * 8), 4, T.top) end
        end)
        defPint("t" .. ti .. "_plat", 8, 8, function()
            prect(0, 0, 8, 3, T.top); prect(0, 0, 8, 1, mezcla(T.top, {1, 1, 1}, 0.4)); prect(0, 3, 8, 1, T.dark)
            prect(1, 4, 1, 2, T.dark); prect(6, 4, 1, 2, T.dark)
        end)
        defPint("t" .. ti .. "_pinchos", 8, 8, function()
            for k = 0, 1 do
                local x0 = k * 4
                for j = 0, 3 do prect(x0 + 2 - floor(j / 2), 3 + j, 1 + floor(j / 2) * 2, 1, PAL.s) end
                pset(x0 + 2, 3, PAL.w)
            end
            prect(0, 7, 8, 1, PAL.h)
        end)
        defPint("t" .. ti .. "_cinta", 8, 8, function()
            prect(0, 0, 8, 8, PAL.h); prect(0, 0, 8, 1, PAL.g); prect(0, 7, 8, 1, PAL.k)
            prect(1, 2, 2, 1, T.acc); prect(2, 3, 2, 1, T.acc); prect(1, 4, 2, 1, T.acc)
            prect(5, 2, 2, 1, T.acc); prect(6, 3, 2, 1, T.acc); prect(5, 4, 2, 1, T.acc)
        end)
        defPint("t" .. ti .. "_hielo", 8, 8, function()
            relleno(); prect(0, 0, 8, 3, {0.7, 0.92, 1}); prect(0, 0, 8, 1, PAL.w); pset(2, 1, PAL.w); pset(3, 1, PAL.w)
        end)
        -- local liq = (T.id == "nave") and PAL.l or ((T.id == "fabrica") and PAL.o or PAL.G)   (antes)
        -- local liq2 = (T.id == "nave") and PAL.G or ((T.id == "fabrica") and PAL.r or PAL.D)  (antes)
        local lava = (T.id == "fabrica" or T.id == "volcan")
        local liq = (T.id == "nave") and PAL.l or (lava and PAL.o or PAL.G)
        local liq2 = (T.id == "nave") and PAL.G or (lava and PAL.r or PAL.D)
        defPint("t" .. ti .. "_acido1", 8, 8, function()
            prect(0, 3, 8, 5, liq2); prect(0, 2, 8, 1, liq); pset(1, 1, liq); pset(5, 1, liq); pset(3, 4, PAL.w)
        end)
        defPint("t" .. ti .. "_acido2", 8, 8, function() prect(0, 0, 8, 8, liq2); pset(2, 3, liq); pset(6, 6, liq) end)
    end
end

-- ------------------------------------------------------------------ fuente de imagen con los glifos 3x5
function ART.crearFuente()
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
    ART.fuente = lg.newImageFont(id, table.concat(chars), 1)
    ART.fuente:setFilter("nearest", "nearest")
    local clase = {}
    for _, ch in ipairs(chars) do clase[#clase + 1] = ch:match("%w") and ch or ("%" .. ch) end
    ART.raro = "[^" .. table.concat(clase) .. "]"
    lg.setFont(ART.fuente)
end

function ART.construir()
    AID = love.image.newImageData(512, 512)
    ART.pack = {x = 1, y = 1, fila = 0}
    ART.def = {}
    defPint("pix", 2, 2, function() prect(0, 0, 2, 2, PAL.w) end)
    spritesHeroe()
    spritesEnemigos()
    spritesObjetos()
    spritesTiles()
    spritesJefes()
    V3.sprites(defSpr, defPint, pcirc, pglifo)   -- (3.0) MINIBOT, misil de juguete, MEGA BOMBA, DOOMSITA y corona
    if ART.TEX then ART.TEX.atlas(AID, defPint) end   -- (texturas) mas detalle en los cuadros y luz/sombra en los personajes
    ATL = lg.newImage(AID)
    ATL:setFilter("nearest", "nearest")
    for n, d in pairs(ART.def) do
        ART.q[n] = lg.newQuad(d[1], d[2], d[3], d[4], 512, 512)
        ART.w[n], ART.h[n] = d[3], d[4]
    end
    local d = ART.def.pix
    QP = lg.newQuad(d[1], d[2], 1, 1, 512, 512)
    ART.usado = ART.pack.y + ART.pack.fila
    AID = nil
end
end

-- ------------------------------------------------------------------ fondos (2 capas por tema, se hacen al entrar a la mision)
local FONDO = {}
do
local function nuevaCapa()
    local c = lg.newCanvas(256, 256)
    c:setFilter("nearest", "nearest")
    c:setWrap("repeat", "repeat")
    return c
end

function ART.crearFondo(tema)
    if FONDO.tema == tema then return end
    local r = love.math.newRandomGenerator(tema * 977 + 3)
    -- local vertical = (tema == 5)   (antes)
    local vertical = (tema == 5 or tema == 11)
    local fw, fh = vertical and 200 or 256, vertical and 256 or 200
    -- local lejos, cerca = nuevaCapa(), nuevaCapa()   (antes: 2 canvas nuevos en cada mision con otro tema)
    -- (2.0) los 2 canvas de 256x256 se hacen una vez y se vuelven a pintar
    local lejos, cerca = FONDO.lejos or nuevaCapa(), FONDO.cerca or nuevaCapa()
    local prev = lg.getCanvas()
    lg.push("all")
    lg.origin()
    -- capa lejana: cielo con bandas y siluetas
    lg.setCanvas(lejos)
    lg.clear(0, 0, 0, 0)   -- (2.0) el canvas reusado trae el fondo de antes
    local cielos = {
        {{0.1, 0.32, 0.3}, {0.16, 0.45, 0.38}, {0.24, 0.56, 0.42}},
        {{0.16, 0.08, 0.06}, {0.3, 0.14, 0.08}, {0.46, 0.22, 0.1}},
        {{0.07, 0.04, 0.18}, {0.16, 0.08, 0.3}, {0.32, 0.12, 0.38}},
        {{0.5, 0.7, 0.95}, {0.66, 0.82, 1}, {0.82, 0.92, 1}},
        {{0.1, 0.06, 0.1}, {0.14, 0.09, 0.14}, {0.18, 0.12, 0.17}},
        {{0.3, 0.6, 1}, {0.45, 0.72, 1}, {0.66, 0.85, 1}},
        {{0.95, 0.5, 0.25}, {1, 0.65, 0.3}, {1, 0.8, 0.45}},
        {{0.08, 0.02, 0.1}, {0.15, 0.04, 0.18}, {0.24, 0.07, 0.26}},
        {{0.12, 0.03, 0.03}, {0.3, 0.07, 0.04}, {0.55, 0.16, 0.06}},     -- volcan
        {{0.01, 0.01, 0.04}, {0.03, 0.03, 0.08}, {0.06, 0.06, 0.14}},    -- luna
        {{0.06, 0.04, 0.16}, {0.1, 0.08, 0.26}, {0.16, 0.12, 0.36}},     -- torre de cristal
        {{0.06, 0.05, 0.1}, {0.12, 0.09, 0.16}, {0.2, 0.12, 0.2}},       -- fortaleza
    }
    local cs = cielos[tema]
    for i = 0, 19 do
        local t = i / 19
        local a, b = cs[1], cs[2]
        local tt = t * 2
        if t > 0.5 then a, b = cs[2], cs[3]; tt = (t - 0.5) * 2 end
        lg.setColor(a[1] + (b[1] - a[1]) * tt, a[2] + (b[2] - a[2]) * tt, a[3] + (b[3] - a[3]) * tt)
        lg.rectangle("fill", 0, floor(i * fh / 20), fw, floor(fh / 20) + 1)
    end
    if tema == 1 then        -- jungla de metal: arboles con copas de hojas metalicas
        for i = 0, 9 do
            local x = r:random(0, fw); local hh = r:random(60, 110)
            lg.setColor(0.12, 0.3, 0.26); lg.rectangle("fill", x - 4, fh - hh, 8, hh)
            lg.setColor(0.14, 0.38, 0.3); lg.circle("fill", x, fh - hh, r:random(16, 26))
            lg.setColor(0.2, 0.46, 0.34); lg.circle("fill", x - 6, fh - hh - 6, r:random(8, 12))
        end
    elseif tema == 2 then    -- fabrica: tubos, engranes y ventanas encendidas
        for i = 0, 6 do
            local x = r:random(0, fw)
            lg.setColor(0.22, 0.11, 0.07); lg.rectangle("fill", x, 40, 24, fh)
            lg.setColor(1, 0.55, 0.15, 0.7)
            for k = 0, 5 do lg.rectangle("fill", x + 4, 52 + k * 22, 6, 8); lg.rectangle("fill", x + 14, 52 + k * 22, 6, 8) end
        end
        lg.setColor(0.3, 0.16, 0.08)
        for i = 0, 3 do
            local x, y, rr = r:random(0, fw), r:random(30, 120), r:random(12, 20)
            lg.circle("fill", x, y, rr)
            for k = 0, 7 do local a = k * PI / 4; lg.rectangle("fill", x + cos(a) * rr - 3, y + sin(a) * rr - 3, 6, 6) end
        end
        lg.setColor(0.18, 0.09, 0.05); lg.rectangle("fill", 0, 24, fw, 6); lg.rectangle("fill", 0, 34, fw, 3)
    elseif tema == 3 then    -- ciudad de noche
        lg.setColor(1, 1, 1)
        for i = 1, 40 do lg.rectangle("fill", r:random(0, fw), r:random(0, 90), 1, 1) end
        lg.setColor(1, 0.95, 0.75); lg.circle("fill", 190, 30, 12)
        lg.setColor(0.07, 0.04, 0.18); lg.circle("fill", 185, 27, 10)
        local x = 0
        while x < fw do
            local bw, bh = r:random(18, 34), r:random(50, 130)
            lg.setColor(0.13, 0.08, 0.24); lg.rectangle("fill", x, fh - bh, bw, bh)
            lg.setColor(1, 0.85, 0.35, 0.8)
            for wy = fh - bh + 4, fh - 6, 7 do for wx = x + 3, x + bw - 5, 5 do
                if r:random() < 0.4 then lg.rectangle("fill", wx, wy, 2, 3) end
            end end
            x = x + bw + r:random(0, 4)
        end
    elseif tema == 4 then    -- nieve: montanas blancas
        for i = 0, 4 do
            local x = i * 64 + r:random(-10, 10)
            lg.setColor(0.62, 0.72, 0.9); lg.polygon("fill", x - 60, fh, x, 70 + r:random(0, 30), x + 60, fh)
            lg.setColor(1, 1, 1); lg.polygon("fill", x - 16, 100, x, 72, x + 16, 100)
        end
        for i = 0, 3 do
            local x = i * 64 + 32
            lg.setColor(0.75, 0.84, 0.98); lg.polygon("fill", x - 50, fh, x, 110, x + 50, fh)
        end
    elseif tema == 5 then    -- cueva: rocas y cristales (se repite hacia arriba)
        for i = 1, 30 do
            lg.setColor(0.2, 0.13, 0.17); lg.circle("fill", r:random(0, fw), r:random(0, fh), r:random(6, 18))
        end
        for i = 1, 14 do
            local x, y = r:random(10, fw - 10), r:random(0, fh)
            lg.setColor(0.5, 0.3, 0.9, 0.8); lg.polygon("fill", x, y, x + 4, y - 10, x + 8, y)
            lg.setColor(0.8, 0.6, 1, 0.8); lg.polygon("fill", x + 2, y, x + 4, y - 6, x + 6, y)
        end
    elseif tema == 6 then    -- base voladora: nubes y estructuras lejanas
        lg.setColor(1, 1, 1, 0.8)
        for i = 1, 8 do local x, y = r:random(0, fw), r:random(20, 150); lg.circle("fill", x, y, 10); lg.circle("fill", x + 10, y + 2, 8); lg.circle("fill", x - 10, y + 3, 7) end
        lg.setColor(0.4, 0.5, 0.68)
        for i = 0, 2 do
            local x, y = i * 90 + r:random(0, 30), r:random(50, 100)
            lg.ellipse("fill", x + 20, y + 8, 26, 7); lg.ellipse("fill", x + 20, y + 2, 11, 7)
            lg.rectangle("fill", x + 19, y - 12, 2, 8)
            lg.setColor(0.3, 0.9, 1, 0.8)
            for k = 0, 4 do lg.rectangle("fill", x + 2 + k * 9, y + 8, 3, 2) end
            lg.setColor(0.4, 0.5, 0.68)
        end
    elseif tema == 7 then    -- desierto: sol, dunas y mesetas
        lg.setColor(1, 0.95, 0.6); lg.circle("fill", 60, 50, 18)
        lg.setColor(0.85, 0.45, 0.3)
        for i = 0, 2 do local x = i * 90 + r:random(0, 40); lg.rectangle("fill", x, 110, 46, 90); lg.rectangle("fill", x - 6, 106, 58, 6) end
        lg.setColor(0.95, 0.66, 0.38)
        for x = 0, fw - 1 do local hh = 150 + sin(x / 256 * PI * 4) * 10; lg.rectangle("fill", x, hh, 1, fh - hh) end
    elseif tema == 9 then    -- volcan: volcanes que echan lava
        for i = 0, 2 do
            local x = i * 96 + r:random(0, 30)
            lg.setColor(0.2, 0.07, 0.06); lg.polygon("fill", x - 70, fh, x - 12, 90, x + 12, 90, x + 70, fh)
            lg.setColor(1, 0.45, 0.1); lg.rectangle("fill", x - 10, 88, 20, 4)
            lg.setColor(1, 0.3, 0.05, 0.8); lg.polygon("fill", x - 4, 92, x + 4, 92, x + 10, 140, x + 2, 140)
        end
        lg.setColor(0.35, 0.3, 0.3, 0.6)
        for i = 1, 6 do lg.circle("fill", r:random(0, fw), r:random(20, 70), r:random(8, 16)) end
    elseif tema == 10 then   -- luna: estrellas y un planeta grande
        lg.setColor(1, 1, 1)
        for i = 1, 70 do lg.rectangle("fill", r:random(0, fw), r:random(0, fh), 1, 1) end
        lg.setColor(0.25, 0.5, 0.9); lg.circle("fill", 190, 50, 26)
        lg.setColor(0.35, 0.75, 0.45); lg.circle("fill", 182, 44, 9); lg.circle("fill", 198, 60, 7)
        lg.setColor(1, 1, 1, 0.5); lg.circle("fill", 180, 58, 5)
        lg.setColor(0.3, 0.31, 0.38)
        for x = 0, fw - 1, 2 do local hh = 140 + sin(x / 256 * PI * 6) * 12 + sin(x / 256 * PI * 2) * 8; lg.rectangle("fill", x, hh, 2, fh - hh) end
        lg.setColor(0.22, 0.23, 0.29)
        for i = 1, 6 do lg.ellipse("fill", r:random(0, fw), r:random(160, 190), r:random(6, 12), 3) end
    elseif tema == 11 then   -- torre de cristal (se repite hacia arriba)
        for i = 1, 16 do
            local x, y = r:random(0, fw), r:random(0, fh)
            local hh = r:random(20, 50)
            lg.setColor(0.25, 0.2, 0.55, 0.9); lg.polygon("fill", x - 7, y, x, y - hh, x + 7, y)
            lg.setColor(0.45, 0.7, 1, 0.7); lg.polygon("fill", x - 2, y, x, y - hh + 8, x + 2, y)
        end
        lg.setColor(0.7, 0.9, 1, 0.8)
        for i = 1, 30 do lg.rectangle("fill", r:random(0, fw), r:random(0, fh), 1, 1) end
    elseif tema == 12 then   -- fortaleza: torres con ventanas rojas y tormenta
        lg.setColor(0.25, 0.2, 0.3)
        for i = 1, 7 do lg.ellipse("fill", r:random(0, fw), r:random(10, 50), r:random(20, 34), 8) end
        local x = 0
        while x < fw do
            local bw, bh = r:random(20, 30), r:random(60, 120)
            lg.setColor(0.1, 0.07, 0.14); lg.rectangle("fill", x, fh - bh, bw, bh)
            for k = 0, floor(bw / 6) do lg.rectangle("fill", x + k * 6, fh - bh - 4, 3, 4) end
            lg.setColor(1, 0.2, 0.25, 0.8)
            for wy = fh - bh + 8, fh - 10, 14 do if r:random() < 0.6 then lg.rectangle("fill", x + floor(bw / 2) - 1, wy, 2, 4) end end
            x = x + bw + r:random(6, 20)
        end
    else                     -- nave alien: tubos que laten y capsulas verdes
        for i = 0, 7 do
            local x = r:random(0, fw)
            lg.setColor(0.25, 0.08, 0.3); lg.rectangle("fill", x, 0, 10, fh)
            lg.setColor(0.35, 0.12, 0.38); lg.rectangle("fill", x + 2, 0, 3, fh)
        end
        for i = 1, 8 do
            local x, y = r:random(0, fw), r:random(30, 170)
            lg.setColor(0.2, 0.5, 0.2); lg.ellipse("fill", x, y, 6, 9)
            lg.setColor(0.5, 1, 0.45, 0.8); lg.ellipse("fill", x, y, 3, 5)
        end
    end
    -- capa cercana (transparente): siluetas oscuras
    lg.setCanvas(cerca)
    lg.clear(0, 0, 0, 0)
    if tema == 1 then
        for i = 0, 7 do
            local x = r:random(0, fw)
            lg.setColor(0.06, 0.18, 0.14); lg.rectangle("fill", x, 0, 2, r:random(20, 70))
            lg.setColor(0.1, 0.3, 0.2); lg.polygon("fill", x - 6, 0, x + 8, 0, x + 1, 18)
        end
        for i = 0, 5 do local x = r:random(0, fw); lg.setColor(0.08, 0.2, 0.15); lg.ellipse("fill", x, 190, 20, 24) end
    elseif tema == 2 then
        lg.setColor(0.12, 0.07, 0.05)
        for i = 0, 3 do local x = r:random(0, fw); lg.rectangle("fill", x, 0, 3, 60); lg.rectangle("fill", x - 5, 60, 13, 6) end
        lg.rectangle("fill", 0, 12, fw, 5)
    elseif tema == 3 then
        local x = 0
        while x < fw do
            local bw, bh = r:random(26, 44), r:random(30, 80)
            lg.setColor(0.08, 0.05, 0.14); lg.rectangle("fill", x, fh - bh, bw, bh)
            lg.rectangle("fill", x + floor(bw / 2), fh - bh - 12, 1, 12)
            lg.setColor(1, 0.3, 0.3); lg.rectangle("fill", x + floor(bw / 2), fh - bh - 13, 1, 1)
            x = x + bw + r:random(10, 30)
        end
    elseif tema == 4 then
        for i = 0, 6 do
            local x = r:random(0, fw)
            lg.setColor(0.2, 0.42, 0.4); lg.polygon("fill", x - 10, 196, x, 150, x + 10, 196)
            lg.setColor(1, 1, 1); lg.polygon("fill", x - 4, 164, x, 150, x + 4, 164)
        end
    elseif tema == 5 then
        for i = 1, 10 do local x, y = r:random(0, fw), r:random(0, fh); lg.setColor(0.12, 0.08, 0.1, 0.8); lg.circle("fill", x, y, r:random(8, 14)) end
    elseif tema == 6 then
        lg.setColor(1, 1, 1, 0.9)
        for i = 1, 5 do local x, y = r:random(0, fw), r:random(140, 195); lg.circle("fill", x, y, 14); lg.circle("fill", x + 14, y + 3, 11) end
    elseif tema == 7 then
        for i = 0, 3 do
            local x = r:random(0, fw)
            lg.setColor(0.55, 0.34, 0.2); lg.rectangle("fill", x, 160, 5, 40); lg.rectangle("fill", x - 6, 168, 4, 10); lg.rectangle("fill", x - 6, 174, 8, 3)
            lg.rectangle("fill", x + 7, 164, 4, 10); lg.rectangle("fill", x + 3, 172, 8, 3)
        end
    elseif tema == 9 then
        for i = 0, 5 do
            local x = r:random(0, fw)
            lg.setColor(0.1, 0.04, 0.04); lg.polygon("fill", x - 14, 200, x - 4, 160, x + 6, 168, x + 16, 200)
            lg.setColor(1, 0.4, 0.1, 0.7); lg.rectangle("fill", x - 2, 176, 2, 6)
        end
    elseif tema == 10 then
        for i = 0, 5 do
            local x = r:random(0, fw)
            lg.setColor(0.18, 0.18, 0.24); lg.ellipse("fill", x, 196, r:random(14, 24), 10)
            lg.setColor(0.28, 0.28, 0.35); lg.ellipse("fill", x - 3, 192, 5, 2)
        end
    elseif tema == 11 then
        for i = 0, 3 do
            local x = r:random(0, fw)
            lg.setColor(0.1, 0.08, 0.24, 0.9); lg.rectangle("fill", x, 0, 8, fh)
            lg.setColor(0.4, 0.8, 1, 0.5); lg.rectangle("fill", x + 2, 0, 1, fh)
        end
    elseif tema == 12 then
        lg.setColor(0.06, 0.04, 0.08)
        for i = 0, 3 do
            local x = r:random(0, fw)
            lg.rectangle("fill", x, 0, 12, 200)
            for k = 0, 9 do lg.rectangle("fill", x - 2, k * 22, 16, 3) end
        end
    else
        for i = 0, 6 do
            local x = r:random(0, fw)
            lg.setColor(0.16, 0.04, 0.2); lg.ellipse("fill", x, 0, 12, 26)
            lg.setColor(0.6, 0.2, 0.5, 0.6); lg.circle("fill", x, 18, 3)
        end
    end
    lg.pop()
    lg.setCanvas(prev)
    FONDO.tema, FONDO.lejos, FONDO.cerca, FONDO.vertical = tema, lejos, cerca, vertical
    FONDO.fw, FONDO.fh = fw, fh
    -- FONDO.qL = lg.newQuad(0, 0, W, H, 256, 256)   (antes)
    -- FONDO.qC = lg.newQuad(0, 0, W, H, 256, 256)   (antes)
    FONDO.qL = FONDO.qL or lg.newQuad(0, 0, W, H, 256, 256)   -- (2.0) se reusan
    FONDO.qC = FONDO.qC or lg.newQuad(0, 0, W, H, 256, 256)
end
end

-- =====================================================================
-- DATOS
-- =====================================================================
local ETAPAS = {
    {nombre = "JUNGLA DE METAL", sub = "ROBOTS ENTRE LOS ARBOLES", tema = 1, jefe = 1, largo = 170,
        ene = {"soldabot", "dron", "rodabot", "torreta", "saltarin"}, caps = {"A", "B", "T", "E", "M"}},
    {nombre = "FABRICA", sub = "CINTAS Y PINCHOS", tema = 2, jefe = 2, largo = 180,
        ene = {"soldabot", "torreta", "rodabot", "mortero", "dron"}, caps = {"R", "L", "E", "T", "M"}},
    {nombre = "CIUDAD", sub = "SALTA DE TECHO EN TECHO", tema = 3, jefe = 3, largo = 180,
        ene = {"soldabot", "dron", "torreta", "mortero", "rodabot"}, caps = {"A", "B", "R", "E", "M"}},
    {nombre = "NIEVE", sub = "CUIDADO: EL HIELO RESBALA", tema = 4, jefe = 4, largo = 180,
        ene = {"soldabot", "saltarin", "mortero", "rodabot", "dron"}, caps = {"L", "A", "T", "E", "M"}},
    {nombre = "CUEVA", sub = "SUBE HASTA ARRIBA", tema = 5, jefe = 5, vertical = true, alto = 126,
        ene = {"bicho", "avispa", "torreta", "saltarin"}, caps = {"B", "A", "E", "R", "M"}},
    {nombre = "BASE VOLADORA", sub = "ISLAS EN EL CIELO", tema = 6, jefe = 6, largo = 180,
        ene = {"dron", "torreta", "soldabot", "avispa", "rodabot"}, caps = {"R", "B", "T", "E", "M"}},
    {nombre = "DESIERTO", sub = "A TODA VELOCIDAD EN MOTO", tema = 7, jefe = 7, largo = 200, moto = true,
        ene = {"rodabot", "dron", "mortero", "soldabot"}, caps = {"A", "L", "E", "T", "M"}},
    {nombre = "NAVE ALIEN", sub = "LA ULTIMA MISION", tema = 8, jefe = 8, largo = 190,
        ene = {"bicho", "avispa", "huevo", "torreta"}, caps = {"L", "R", "B", "E", "A"}},
    -- ZONA 2 (se abre al vencer la mision 8)
    {nombre = "VOLCAN", sub = "CUIDADO: LLUEVEN ROCAS", tema = 9, jefe = 9, largo = 180, lava = true,
        ene = {"magmita", "soldabot", "topo", "dron", "torreta", "magmita"}, caps = {"O", "G", "V", "E", "M"},
        amb = {"magmita", "dron", "cohete"}},
    {nombre = "LUNA", sub = "SALTOS LUNARES", tema = 10, jefe = 10, largo = 190, grav = 0.6, salto = 0.85,
        ene = {"ovni", "topo", "escudobot", "rodabot", "soldabot"}, caps = {"S", "G", "I", "E", "M"},
        amb = {"ovni", "cohete", "rodabot"}},
    {nombre = "TORRE DE CRISTAL", sub = "SUBE HASTA LA CIMA", tema = 11, jefe = 11, vertical = true, alto = 141,
        eneV = {"escudobot", "magmita", "ovni", "torreta"}, caps = {"C", "S", "V", "E", "M"},
        amb = {"cohete", "ovni"}},
    {nombre = "FORTALEZA OMEGA", sub = "LA BATALLA FINAL", tema = 12, jefe = 12, largo = 200,
        ene = {"escudobot", "cohete", "torreta", "topo", "soldabot", "mortero"}, caps = {"C", "O", "S", "G", "I", "V"},
        amb = {"cohete", "ovni", "dron"}},
}

local DIF = {
    {nombre = "FACIL",   hp = 5, vidas = 5, cont = 99, fuego = 0.55, velB = 0.7, jefe = 0.6, dens = 0.7},
    {nombre = "NORMAL",  hp = 3, vidas = 3, cont = 3,  fuego = 1,    velB = 1,   jefe = 1,   dens = 1},
    {nombre = "DIFICIL", hp = 2, vidas = 2, cont = 1,  fuego = 1.45, velB = 1.2, jefe = 1.4, dens = 1.25},
}
local function dif() return DIF[save.dif] end

local ARMAS = {
    {id = "blaster",  nombre = "BLASTER",  letra = "",  cd = 0.16, vel = 240, dmg = 1,   vida = 0.85, spr = "b_blaster"},
    {id = "abanico",  nombre = "ABANICO",  letra = "A", cd = 0.3,  vel = 220, dmg = 1,   vida = 0.55, spr = "b_abanico"},
    {id = "rayo",     nombre = "RAYO",     letra = "R", cd = 0.26, vel = 330, dmg = 2.4, vida = 0.75, spr = "b_rayo", perfora = true},
    {id = "buscador", nombre = "BUSCADOR", letra = "B", cd = 0.2,  vel = 170, dmg = 1.3, vida = 1.6,  spr = "b_busca"},
    {id = "llama",    nombre = "LLAMA",    letra = "L", cd = 0.09, vel = 150, dmg = 0.9, vida = 0.42, spr = "b_llama1"},
    -- armas nuevas
    {id = "onda",     nombre = "ONDA",     letra = "O", cd = 0.22, vel = 190, dmg = 1.1, vida = 0.8,  spr = "b_onda", perfora = true},
    {id = "granada",  nombre = "GRANADA",  letra = "G", cd = 0.42, vel = 150, dmg = 3,   vida = 1.6,  spr = "b_granada"},
    {id = "sierra",   nombre = "SIERRA",   letra = "S", cd = 0.34, vel = 230, dmg = 1.4, vida = 1.4,  spr = "b_sierra", perfora = true},
    {id = "chispa",   nombre = "CHISPA",   letra = "C", cd = 0.3,  vel = 0,   dmg = 1.6, vida = 0,    spr = "b_onda"},
}
-- local ARMA_LETRA = {A = 2, R = 3, B = 4, L = 5}   (antes)
local ARMA_LETRA = {A = 2, R = 3, B = 4, L = 5, O = 6, G = 7, S = 8, C = 9}
for _, a in ipairs(ARMAS) do if a.letra ~= "" then a.cap = "cap_" .. a.letra end end

-- enemigos: w,h = caja de choque; hp; pts; mon = monedas que suelta
local EDEF = {
    soldabot = {w = 8,  h = 12, hp = 3, pts = 100, mon = 1, grav = true},
    rodabot  = {w = 10, h = 10, hp = 2, pts = 80,  mon = 1, grav = true},
    dron     = {w = 11, h = 7,  hp = 2, pts = 100, mon = 1},
    torreta  = {w = 12, h = 7,  hp = 6, pts = 200, mon = 2, grav = true},
    bicho    = {w = 10, h = 6,  hp = 2, pts = 80,  mon = 1, grav = true},
    avispa   = {w = 11, h = 8,  hp = 2, pts = 120, mon = 1},
    mortero  = {w = 11, h = 11, hp = 5, pts = 200, mon = 2, grav = true},
    saltarin = {w = 9,  h = 11, hp = 3, pts = 150, mon = 1, grav = true},
    huevo    = {w = 10, h = 12, hp = 8, pts = 250, mon = 3, grav = true},
    jaula    = {w = 14, h = 15, hp = 4, pts = 500, mon = 0, grav = true, inofensivo = true},
    caja     = {w = 10, h = 9,  hp = 2, pts = 50,  mon = 0, grav = true, inofensivo = true},
    -- enemigos nuevos
    magmita   = {w = 10, h = 8,  hp = 2, pts = 120, mon = 1, grav = true},
    escudobot = {w = 10, h = 13, hp = 4, pts = 250, mon = 2, grav = true},
    ovni      = {w = 12, h = 7,  hp = 3, pts = 200, mon = 2},
    topo      = {w = 12, h = 10, hp = 3, pts = 200, mon = 2, grav = true},
    cohete    = {w = 12, h = 6,  hp = 1, pts = 80,  mon = 1},
}
-- local VOLADORES = {dron = true, avispa = true}   (antes)
local VOLADORES = {dron = true, avispa = true, ovni = true, cohete = true}

-- =====================================================================
-- ALMACENES (se reusan: nada de basura en cada cuadro)
-- =====================================================================
local function crearPool(n) local p = {libre = 1, n = n} for i = 1, n do p[i] = {on = false, id = 0} end return p end
local SERIE = 0
local function tomar(p)
    local n = p.n
    for k = 0, n - 1 do
        local i = (p.libre + k - 1) % n + 1
        local o = p[i]
        if not o.on then o.on = true; p.libre = i % n + 1; SERIE = SERIE + 1; o.id = SERIE; return o end
    end
    return nil
end
local function vaciar(p) for i = 1, p.n do p[i].on = false end end
local function cuantos(p) local c = 0 for i = 1, p.n do if p[i].on then c = c + 1 end end return c end

local BAL   = crearPool(48)    -- balas de MAXI
local BALE  = crearPool(90)    -- balas enemigas
local PART  = crearPool(220)   -- particulas
local EXPL  = crearPool(20)    -- explosiones
local ITEMS = crearPool(40)    -- capsulas y monedas sueltas
local ENE   = crearPool(40)    -- enemigos
local POPS  = crearPool(10)    -- textos flotantes

local function particula(x, y, vx, vy, vida, col, tam, grav)
    local p = tomar(PART)
    if not p then return end
    p.x, p.y, p.vx, p.vy, p.vida, p.max, p.col, p.tam, p.grav = x, y, vx, vy, vida, vida, col, tam or 1, grav or 0
end
local function explosion(x, y, n, grande)
    for i = 1, n do
        local a = rnd() * 2 * PI
        local v = 20 + rnd() * (grande and 90 or 55)
        particula(x, y, cos(a) * v, sin(a) * v - 15, 0.25 + rnd() * 0.4, (i % 3 == 0) and C.amarillo or ((i % 3 == 1) and C.naranja or C.rojo), (rnd() < 0.3) and 2 or 1, 70)
    end
    local e = tomar(EXPL)
    if e then e.x, e.y, e.t, e.esc = x, y, 0, grande and 2 or 1 end
end
local function chispas(x, y, col, n)
    for i = 1, n do particula(x, y, (rnd() - 0.5) * 80, (rnd() - 0.8) * 70, 0.18 + rnd() * 0.15, col, 1, 120) end
end
local function popup(x, y, txt, col)
    local p = tomar(POPS)
    if p then p.x, p.y, p.txt, p.col, p.t, p.w = x, y, txt, col or C.amarillo, 0.8, textoAncho(txt) end
end

-- clima del tema (nieve, arena, chispas): 40 puntitos fijos
local CLIMA = {}
for i = 1, 40 do CLIMA[i] = {x = rnd() * W, y = rnd() * H, v = 0.5 + rnd()} end

-- =====================================================================
-- NIVELES: se generan con una semilla (siempre igual para cada mision)
-- =====================================================================
-- cuadros: 0 vacio 1 solido 2 plataforma 3 pinchos 4 cinta izq 5 cinta der 6 hielo 7 acido arriba 8 acido
local SOLIDO = {[1] = true, [4] = true, [5] = true, [6] = true}
local PELIGRO = {[3] = true, [7] = true, [8] = true}

function Nivel.tile(c, r)
    if c < 1 or c > LV.w then return 1 end
    if r < 1 then return 0 end
    if r > LV.h then return LV.vertical and 1 or 0 end
    return LV.t[(r - 1) * LV.w + c]
end
local function tileEn(px, py) return Nivel.tile(floor(px / TS) + 1, floor(py / TS) + 1) end

do
local function nuevoNivel(w, h)
    local L = {w = w, h = h, t = {}, spawns = {}, monedas = {}, checks = {}, si = 1}
    for i = 1, w * h do L.t[i] = 0 end
    return L
end
local function ponerT(L, c, r, v) if c >= 1 and c <= L.w and r >= 1 and r <= L.h then L.t[(r - 1) * L.w + c] = v end end
local function leerT(L, c, r) if c >= 1 and c <= L.w and r >= 1 and r <= L.h then return L.t[(r - 1) * L.w + c] end return 0 end
local function agregarSpawn(L, tipo, x, y, extra)
    L.spawns[#L.spawns + 1] = {tipo = tipo, x = x, y = y, extra = extra, k = L.vertical and -y or x}
end
local function agregarMoneda(L, x, y) L.monedas[#L.monedas + 1] = {x = x, y = y, on = true} end

-- nivel de lado (todas menos la cueva)
function Nivel.generarH(et, semilla, ronda)
    local rg = love.math.newRandomGenerator(semilla)          -- forma del nivel
    local re = love.math.newRandomGenerator(semilla + 99)     -- enemigos (cambia con la dificultad)
    local function R(a, b) return rg:random(a, b) end
    local largo = et.largo
    local L = nuevoNivel(largo + 70, 25)
    L.tema, L.moto = et.tema, et.moto
    local tema = et.tema
    local flot = (tema == 6)
    local suelo, techoMin = {}, {}
    local c, g = 1, 20
    local dens = dif().dens * (1 + 0.15 * ((ronda or 1) - 1))
    local ultimoEne = 0
    local function columna(gg, top)
        suelo[c] = gg
        local fondo = flot and min(L.h, gg + 2 + ((c % 4 == 0) and 1 or 0)) or L.h
        for r = gg, fondo do ponerT(L, c, r, 1) end
        if top then ponerT(L, c, gg, top) end
        c = c + 1
    end
    local function pozo(n) for i = 1, n do suelo[c] = nil; c = c + 1 end end
    local function sueloY(cc) return ((suelo[cc] or 20) - 1) * TS end
    local function enemigoSuelo(tipo, cc)
        if not suelo[cc] or not SOLIDO[leerT(L, cc, suelo[cc])] then return end
        agregarSpawn(L, tipo, (cc - 1) * TS, sueloY(cc) - EDEF[tipo].h)
    end
    local function ponerEnemigos(c0, c1)
        if c0 > largo - 6 or c0 < 14 then return end
        local n = 0
        if re:random() < 0.75 * dens then n = 1 end
        if re:random() < 0.3 * dens then n = n + 1 end
        for i = 1, n do
            local tipo = et.ene[re:random(1, #et.ene)]
            local cc = re:random(c0, max(c0, c1))
            if VOLADORES[tipo] then
                local alto = (tema == 8) and re:random(28, 40) or re:random(36, 76)
                agregarSpawn(L, tipo, (cc - 1) * TS, clamp(sueloY(cc) - alto, 24, 150))
            elseif tipo == "huevo" or tipo == "torreta" or tipo == "mortero" then
                if cc - ultimoEne > 4 then enemigoSuelo(tipo, cc); ultimoEne = cc end
            else
                enemigoSuelo(tipo, cc)
            end
        end
    end
    -- inicio plano
    for i = 1, 16 do columna(g) end
    local proxCaja = 30
    while c < largo do
        local c0 = c
        local x = R(1, 100)
        local esp = nil
        if tema == 2 and R(1, 100) < 45 then esp = (R(1, 2) == 1) and 4 or 5 end
        if tema == 4 and R(1, 100) < 60 then esp = 6 end
        if tema == 12 and R(1, 100) < 30 then esp = (R(1, 2) == 1) and 4 or 5 end   -- fortaleza: cintas
        if x <= 22 then                                       -- plano
            local n = R(5, 9)
            for i = 1, n do columna(g, esp) end
            if R(1, 100) < 30 then for i = 1, 3 do agregarMoneda(L, (c0 + i) * TS + 2, sueloY(c0) - 14) end end
        elseif x <= 40 then                                   -- escalon
            local d = L.moto and R(-2, 2) or R(-3, 3)
            if d == 0 then d = 1 end
            if tema == 3 then d = R(-3, 5) end      -- la ciudad baja mucho pero nunca sube mas de 3
            g = clamp(g + d, (tema == 3) and 14 or 15, 21)
            local n = R(4, 7)
            for i = 1, n do columna(g, esp) end
        elseif x <= 58 then                                   -- pozo (o pinchos / acido)
            local n = (R(1, 100) < 20) and 4 or R(2, 3)
            --[[ (antes)
            if tema == 8 or tema == 2 then
                for i = 1, n + 1 do
                    suelo[c] = g + 1
                    ponerT(L, c, g + 1, (tema == 8) and 7 or 3)
                    for r = g + 2, L.h do ponerT(L, c, r, (tema == 8) and 8 or 1) end
                    if tema == 2 then for r = g + 2, L.h do ponerT(L, c, r, 1) end end
                    c = c + 1
                end
            ]]
            local liquido = (tema == 8 or tema == 9)      -- acido de la nave / lava del volcan
            if liquido or tema == 2 or tema == 12 then    -- pinchos en la fabrica y la fortaleza
                for i = 1, n + 1 do
                    suelo[c] = g + 1
                    ponerT(L, c, g + 1, liquido and 7 or 3)
                    for r = g + 2, L.h do ponerT(L, c, r, liquido and 8 or 1) end
                    c = c + 1
                end
            else
                local gm = (tema == 3) and g or nil
                pozo(n)
                if gm then g = clamp(g + R(-2, 2), 14, 21) end
            end
            for i = 0, 2 do agregarMoneda(L, (c0 + 0.5 + i * n / 2) * TS, sueloY(c0 - 1) - 22 - ((i == 1) and 8 or 0)) end
            for i = 1, R(3, 5) do columna(g) end
        elseif x <= 72 and not L.moto then                    -- plataformas
            local n = R(11, 13)
            for i = 1, n do columna(g, esp) end
            local r1, r2 = g - 4, g - 8
            for k = c0 + 1, c0 + 5 do ponerT(L, k, r1, 2); techoMin[k] = r1 end
            if r2 >= 4 and tema ~= 8 then
                for k = c0 + 5, c0 + 10 do ponerT(L, k, r2, 2) end
                for k = c0 + 6, c0 + 9 do agregarMoneda(L, (k - 1) * TS + 1, (r2 - 3) * TS + 2) end
                if re:random() < 0.5 * dens then agregarSpawn(L, "soldabot", (c0 + 8) * TS, (r2 - 1) * TS - 12) end
            end
        elseif x <= 84 then                                   -- bloque para saltar
            for i = 1, 2 do columna(g) end
            local alto = L.moto and R(1, 2) or R(2, 3)
            local n = R(2, 3)
            for i = 1, n do
                columna(g)
                for r = g - alto, g - 1 do ponerT(L, c - 1, r, 1) end
                suelo[c - 1] = g - alto
            end
            if re:random() < 0.35 * dens and not L.moto then agregarSpawn(L, "torreta", (c - 2) * TS - 2, (g - alto - 1) * TS - 7) end
            for i = 1, 3 do columna(g) end
        else                                                  -- puente sobre un pozo ancho
            local n = R(5, 8)
            for i = 1, n do
                suelo[c] = g
                ponerT(L, c, g, 2)
                c = c + 1
            end
            for i = 1, R(2, 4) do columna(g) end
        end
        ponerEnemigos(c0, c - 1)
        if c >= proxCaja and suelo[c - 1] and leerT(L, c - 1, suelo[c - 1]) ~= 2 then
            proxCaja = c + R(26, 34)
            agregarSpawn(L, "caja", (c - 2) * TS, sueloY(c - 1) - 9, et.caps[(#L.spawns % #et.caps) + 1])
        end
    end
    -- antes del jefe: plano y la arena (25 columnas al nivel 21)
    for i = 1, 6 do columna(g) end
    for i = 1, 3 do columna(21) end
    L.arenaC = c
    L.arenaX = (c - 1) * TS
    for i = 1, 25 do columna(21) end
    for k = c, L.w do for r = 1, L.h do ponerT(L, k, r, 1) end end
    L.largo = c - 1
    -- techo de la nave alien
    if tema == 8 then
        local prevG = 20
        for k = 1, L.arenaC - 1 do
            local gg = suelo[k] or prevG
            prevG = gg
            local m = 20
            for d = -2, 2 do
                if suelo[k + d] and suelo[k + d] < m then m = suelo[k + d] end
                if techoMin[k + d] and techoMin[k + d] < m then m = techoMin[k + d] end
            end
            local fondo = m - 9 - ((k % 7 < 3) and 1 or 0)
            for r = 1, fondo do ponerT(L, k, r, 1) end
        end
    end
    -- puntos de control (1/3, 2/3 y antes del jefe) y robotitos para rescatar
    local function buscarSuelo(desde)
        for k = desde, L.arenaC - 2 do
            if suelo[k] and suelo[k + 1] == suelo[k] and SOLIDO[leerT(L, k, suelo[k])] and not SOLIDO[leerT(L, k, suelo[k] - 1)] then return k end
        end
        return desde
    end
    for _, f in ipairs({0.33, 0.66}) do
        local k = buscarSuelo(floor(L.largo * f))
        L.checks[#L.checks + 1] = {x = (k - 1) * TS, y = (suelo[k] - 1) * TS, on = false}
    end
    L.checks[#L.checks + 1] = {x = L.arenaX - 5 * TS, y = 20 * TS, on = false}
    for _, f in ipairs({0.2, 0.52, 0.82}) do
        local k = buscarSuelo(floor(L.largo * f) + 3)
        agregarSpawn(L, "jaula", (k - 1) * TS, (suelo[k] - 1) * TS - 15)
    end
    L.inicioX, L.inicioY = 3 * TS, 19 * TS - 15
    table.sort(L.spawns, function(a, b) return a.k < b.k end)
    return L
end

-- la cueva: se sube (nivel vertical)
function Nivel.generarV(et, semilla, ronda)
    local rg = love.math.newRandomGenerator(semilla)
    local re = love.math.newRandomGenerator(semilla + 99)
    local function R(a, b) return rg:random(a, b) end
    local L = nuevoNivel(25, et.alto)
    L.tema, L.vertical = et.tema, true
    local dens = dif().dens
    local EV = et.eneV or {"bicho", "saltarin", "avispa", "torreta"}   -- la torre de cristal trae otros
    for r = 1, L.h do ponerT(L, 1, r, 1); ponerT(L, 25, r, 1) end
    for c = 1, 25 do ponerT(L, c, 1, 1); ponerT(L, c, L.h, 1); ponerT(L, c, L.h - 1, 1) end
    -- arena arriba: piso de plataforma en la fila 21
    for c = 2, 24 do ponerT(L, c, 21, 2) end
    L.arenaY = 0
    L.arenaX = 0
    local capas = {}
    local r = L.h - 5      -- (alto - 30) debe ser multiplo de 3: las capas llegan justo a la fila 25
    for _, t in ipairs({{2, 6}, {11, 15}, {20, 24}}) do for c = t[1], t[2] do ponerT(L, c, 23, 2) end end
    local n = 0
    while r >= 25 do
        n = n + 1
        local c = 2
        local tienePlat = false
        while c <= 24 do
            local x = R(1, 100)
            if x <= 55 or not tienePlat then
                local len = R(3, 7)
                for k = c, min(24, c + len - 1) do ponerT(L, k, r, 2) end
                tienePlat = true
                c = c + len
            elseif x <= 75 then
                c = c + R(1, 3)
            else
                local len = R(2, 4)
                for k = c, min(24, c + len - 1) do ponerT(L, k, r, 1) end
                c = c + len
            end
        end
        capas[#capas + 1] = r
        -- enemigos de la capa
        if n > 1 then
            if re:random() < 0.45 * dens then
                -- local tipo = (re:random() < 0.6) and "bicho" or "saltarin"   (antes)
                local tipo = (re:random() < 0.6) and EV[1] or EV[2]
                local cc = re:random(3, 22)
                if leerT(L, cc, r) ~= 0 then agregarSpawn(L, tipo, (cc - 1) * TS, (r - 1) * TS - EDEF[tipo].h) end
            end
            -- if re:random() < 0.3 * dens then agregarSpawn(L, "avispa", re:random(20, 170), (r - 3) * TS) end   (antes)
            if re:random() < 0.3 * dens then agregarSpawn(L, EV[3], re:random(20, 170), (r - 3) * TS) end
            if re:random() < 0.25 * dens then
                for cc = 3, 22 do
                    if leerT(L, cc, r) == 1 and leerT(L, cc + 1, r) == 1 then agregarSpawn(L, EV[4], (cc - 1) * TS, (r - 1) * TS - EDEF[EV[4]].h); break end
                end
            end
        end
        if R(1, 100) < 35 then
            local cc = R(3, 21)
            for k = 0, 2 do agregarMoneda(L, (cc + k - 1) * TS + 1, (r - 3) * TS) end
        end
        if n % 6 == 3 then
            for cc = 4, 21 do
                if leerT(L, cc, r) == 2 and leerT(L, cc + 1, r) == 2 then agregarSpawn(L, "caja", (cc - 1) * TS, (r - 1) * TS - 9, et.caps[(n % #et.caps) + 1]); break end
            end
        end
        r = r - 3
    end
    local function puntoEnCapa(rr, desde)
        for cc = desde, 22 do if leerT(L, cc, rr) ~= 0 and leerT(L, cc + 1, rr) ~= 0 then return cc end end
        return 12
    end
    for _, f in ipairs({0.33, 0.66}) do
        local rr = capas[floor(#capas * f)]
        local cc = puntoEnCapa(rr, 3)
        L.checks[#L.checks + 1] = {x = (cc - 1) * TS, y = (rr - 1) * TS, on = false, k = rr}
    end
    L.checks[#L.checks + 1] = {x = 11 * TS, y = (capas[#capas] - 1) * TS, on = false}
    for _, f in ipairs({0.25, 0.5, 0.8}) do
        local rr = capas[max(2, floor(#capas * f))]
        local cc = puntoEnCapa(rr, 6)
        agregarSpawn(L, "jaula", (cc - 1) * TS, (rr - 1) * TS - 15)
    end
    L.inicioX, L.inicioY = 12 * TS, (L.h - 2) * TS - 15
    L.capas = capas
    table.sort(L.spawns, function(a, b) return a.k < b.k end)
    return L
end

end

-- lotes de cuadros (SpriteBatch por pedazos de 16 columnas o filas)
function Nivel.construirLotes()
    local tam = 16
    local vert = LV.vertical
    local n = vert and math.ceil(LV.h / tam) or math.ceil(LV.w / tam)
    LV.lotes = {}
    LV.tamLote = tam
    -- for i = 1, n do LV.lotes[i] = lg.newSpriteBatch(ATL, tam * (vert and LV.w or LV.h) + 8, "static") end   (antes)
    -- (2.0) los lotes se REUSAN: antes cada mision creaba 12 a 15 SpriteBatch nuevos y los viejos
    -- se quedaban ocupando memoria de video hasta que pasaba el recolector
    local cap = tam * (vert and LV.w or LV.h) + 8
    local pool = V2.lotes
    for i = 1, n do
        local sb = pool[i]
        if not sb or sb:getBufferSize() < cap then
            sb = lg.newSpriteBatch(ATL, max(cap, sb and sb:getBufferSize() or 0), "static")
            pool[i] = sb
        else
            sb:clear()
        end
        LV.lotes[i] = sb
    end
    local pre = "t" .. LV.tema .. "_"
    local nom = {[2] = "plat", [3] = "pinchos", [4] = "cinta", [5] = "cinta", [6] = "hielo", [7] = "acido1", [8] = "acido2"}
    for r = 1, LV.h do
        for c = 1, LV.w do
            local v = LV.t[(r - 1) * LV.w + c]
            if v ~= 0 then
                local nombre = nom[v]
                if v == 1 then
                    -- if not SOLIDO[Nivel.tile(c, r - 1)] and r > 1 then nombre = "arriba"   (antes)
                    -- else nombre = ((c * 7 + r * 13) % 11 == 0) and "relleno2" or "relleno" end   (antes)
                    -- (texturas) cada cuadro escoge su dibujo con una semilla fija por lugar (mas variedad, sin parpadeo)
                    if not SOLIDO[Nivel.tile(c, r - 1)] and r > 1 then nombre = ART.TEX and ART.TEX.arriba(c, r) or "arriba"
                    else nombre = ART.TEX and ART.TEX.relleno(c, r) or (((c * 7 + r * 13) % 11 == 0) and "relleno2" or "relleno") end
                end
                local lote = LV.lotes[vert and (floor((r - 1) / tam) + 1) or (floor((c - 1) / tam) + 1)]
                if v == 4 then lote:add(ART.q[pre .. nombre], c * TS, (r - 1) * TS, 0, -1, 1)
                else lote:add(ART.q[pre .. nombre], (c - 1) * TS, (r - 1) * TS) end
            end
        end
    end
end

-- ------------------------------------------------------------------ movimiento contra los cuadros
function Nivel.moverX(o, dx)
    if dx == 0 then return false end
    o.x = o.x + dx
    local r1 = floor(o.y / TS) + 1
    local r2 = floor((o.y + o.h - 0.01) / TS) + 1
    if dx > 0 then
        local c = floor((o.x + o.w - 0.01) / TS) + 1
        for r = r1, r2 do if SOLIDO[Nivel.tile(c, r)] then o.x = (c - 1) * TS - o.w; return true end end
    else
        local c = floor(o.x / TS) + 1
        for r = r1, r2 do if SOLIDO[Nivel.tile(c, r)] then o.x = c * TS; return true end end
    end
    return false
end

function Nivel.moverY(o, dy, plataformas)
    o.suelo = false
    if dy == 0 then return false end
    local fondoAntes = o.y + o.h
    o.y = o.y + dy
    local c1 = floor(o.x / TS) + 1
    local c2 = floor((o.x + o.w - 0.01) / TS) + 1
    if dy > 0 then
        local r = floor((o.y + o.h - 0.01) / TS) + 1
        local top = (r - 1) * TS
        for c = c1, c2 do
            local v = Nivel.tile(c, r)
            if SOLIDO[v] or (v == 2 and plataformas and fondoAntes <= top + 0.01) then
                o.y = top - o.h; o.vy = 0; o.suelo = true; o.sueloTile = v
                return true
            end
        end
    else
        local r = floor(o.y / TS) + 1
        for c = c1, c2 do if SOLIDO[Nivel.tile(c, r)] then o.y = r * TS; o.vy = 0; return true end end
    end
    return false
end

-- hay suelo para pararse en la columna de px, buscando desde py hacia abajo
function Nivel.sueloDebajo(px, py, maxFilas)
    local c = floor(px / TS) + 1
    local r0 = floor(py / TS) + 1
    for r = r0, r0 + (maxFilas or 30) do
        local v = Nivel.tile(c, r)
        if SOLIDO[v] or v == 2 then return (r - 1) * TS, v end
        if PELIGRO[v] then return nil end
        if r > LV.h then return nil end
    end
    return nil
end

-- =====================================================================
-- MAXI (el jugador)
-- =====================================================================
local RUN, GRAV, SALTO, CAIDA = 72, 620, 215, 300
local Item = {}

function Jug.ponerEnSeguro()
    local x, y = J.seguroX or LV.inicioX, J.seguroY or LV.inicioY
    if not LV.vertical then
        local minX = cam.x + 12
        if x < minX or LV.moto then
            if LV.moto then minX = cam.x + 50 end
            x = minX
            for k = 0, 20 do
                local px = minX + k * TS
                local gy = Nivel.sueloDebajo(px + 4, 100, 28)
                if gy and Nivel.sueloDebajo(px + J.w - 1, 100, 28) == gy then x = px; y = gy - J.h - 18; break end
            end
        end
        if x > cam.x + W - 20 then x = cam.x + W - 20 end
    end
    J.x, J.y, J.vx, J.vy = x, y, 0, 0
end

function Jug.reiniciar()
    J.w, J.h = 8, 15
    if LV.moto then J.w = 12 end
    J.moto = LV.moto
    J.vx, J.vy, J.face, J.ax, J.ay = 0, 0, 1, 1, 0
    J.suelo, J.agach, J.inv, J.cd, J.anim, J.dropT, J.coyote, J.buf = false, false, 2, 0, 0, 0, 0, 0
    J.muerto, J.prevSalto, J.saltando = false, true, false
    J.hp = J.hpMax
    J.escudo = save.escudo
    J.seguroT = 0
    J.estrella = 0     -- capsula I: invencible un rato
end

function Jug.nuevaPartida()
    J.hpMax = dif().hp + save.corazon
    J.vidas = dif().vidas + save.vidas
    -- J.tiene = {true, false, false, false, false}   (antes)
    J.tiene = {true}
    for k = 2, NARMAS do J.tiene[k] = false end
    J.arma = save.armaIni
    J.tiene[J.arma] = true
    J.turbo = save.turbo
end

function Jug.danar()
    if J.muerto or J.inv > 0 or G.invencible or G.estado ~= "juego" then return end
    if J.estrella and J.estrella > 0 then return end
    if J.escudo > 0 then
        J.escudo = J.escudo - 1; J.inv = 1.0
        sonar(SFX.golpe); chispas(J.x + J.w / 2, J.y + 6, C.cian, 10)
        return
    end
    J.hp = J.hp - 1; J.inv = 1.5
    G.temblor = 0.2
    sonar(SFX.dano)
    chispas(J.x + J.w / 2, J.y + 6, C.rojo, 8)
    if J.hp <= 0 then Jug.morir() end
end

function Jug.morir()
    J.muerto = true; J.muertoT = 1.3
    explosion(J.x + J.w / 2, J.y + J.h / 2, 22, true)
    sonar(SFX.boom)
    G.temblor = 0.35
    G.vidasPerdidas = G.vidasPerdidas + 1
    J.vidas = J.vidas - 1
    if save.dif > 1 then
        if J.arma ~= save.armaIni and J.arma ~= 1 then J.tiene[J.arma] = false; J.arma = save.armaIni end
        if not save.turbo then J.turbo = false end
    end
end

function Jug.caer()
    if G.invencible then Jug.ponerEnSeguro(); J.inv = 1; G.caidas = (G.caidas or 0) + 1; return end
    if save.dif == 1 then          -- en FACIL un pozo solo quita un corazon
        J.hp = J.hp - 1
        sonar(SFX.dano)
        if J.hp <= 0 then Jug.morir(); return end
        Jug.ponerEnSeguro(); J.inv = 2
    else
        J.hp = 0
        Jug.morir()
    end
end

function Jug.cambiarArma(d)
    if not J.tiene then return end
    local a = J.arma
    -- for k = 1, 5 do a = (a + d - 1) % 5 + 1 ... (antes: 5 armas)
    for k = 1, NARMAS do
        a = (a + d - 1) % NARMAS + 1
        if J.tiene[a] then break end
    end
    if a ~= J.arma then J.arma = a; sonar(SFX.menu); popup(J.x - 8, J.y - 8, ARMAS[a].nombre, C.cian) end
end

function Jug.boca()
    local sx = J.x + J.w / 2 + J.face
    local sy = J.y + (J.agach and 4 or 8)
    if J.moto then sy = J.y + 7 end
    local k = (J.ax ~= 0 and J.ay ~= 0) and 7 or 9
    return sx + J.ax * k, sy + J.ay * k
end

function Jug.bala(x, y, vx, vy, a)
    local b = tomar(BAL)
    if not b then return end
    b.x, b.y, b.vx, b.vy = x, y, vx, vy
    b.vida, b.dmg, b.arma, b.spr, b.perfora = a.vida, a.dmg, a.id, a.spr, a.perfora
    b.ultimo, b.obj, b.objId, b.t = 0, nil, 0, 0
    b.r = atan2(vy, vx)
    b.bx, b.by, b.fase, b.vuelta = x, y, 0, false
    return b
end

-- CHISPA: un rayo electrico que salta de enemigo en enemigo (hasta 3)
local CHISPA = {n = 0, t = 0, x = {0, 0, 0, 0}, y = {0, 0, 0, 0}, usado = {}}
function Jug.chispa(bx, by, a)
    local CH = CHISPA
    CH.n, CH.t = 1, 0.14
    CH.x[1], CH.y[1] = bx, by
    for k in pairs(CH.usado) do CH.usado[k] = nil end
    local px, py = bx, by
    local jefeUsado = false
    for salto = 1, 3 do
        local mejor, md = nil, (salto == 1) and (110 * 110) or (70 * 70)
        for i = 1, ENE.n do
            local e = ENE[i]
            if e.on and not e.oculto and not CH.usado[e.id] then
                local dx, dy = e.x + e.w / 2 - px, e.y + e.h / 2 - py
                local d = dx * dx + dy * dy
                local delante = (salto > 1) or (dx * J.ax + dy * J.ay > 0) or d < 24 * 24
                if d < md and delante then md = d; mejor = e end
            end
        end
        local jx, jy
        if not jefeUsado and B.on and B.entrando <= 0 and not B.muriendo then
            local cx, cy = Jefe.centro()
            local dx, dy = cx - px, cy - py
            local d = dx * dx + dy * dy
            if d < md and ((salto > 1) or (dx * J.ax + dy * J.ay > 0)) then mejor = nil; jx, jy = cx, cy end
        end
        if mejor then
            CH.usado[mejor.id] = true
            px, py = mejor.x + mejor.w / 2, mejor.y + mejor.h / 2
            Ene.danar(mejor, a.dmg)
        elseif jx then
            jefeUsado = true
            px, py = jx, jy
            Jefe.danar(a.dmg)
        else
            break
        end
        CH.n = CH.n + 1
        CH.x[CH.n], CH.y[CH.n] = px, py
        chispas(px, py, C.cian, 3)
    end
    if CH.n == 1 then   -- no habia nadie: chispazo corto
        CH.n = 2
        CH.x[2], CH.y[2] = bx + J.ax * 36, by + J.ay * 36
    end
end

-- GRANADA: explota y lastima a todos los que esten cerca
function Jug.explotar(b)
    b.on = false
    explosion(b.x, b.y, 14, true)
    sonar(SFX.boom)
    G.temblor = max(G.temblor, 0.12)
    local R = 24
    for i = 1, ENE.n do
        local e = ENE[i]
        if e.on and not e.oculto then
            local dx = clamp(b.x, e.x, e.x + e.w) - b.x
            local dy = clamp(b.y, e.y, e.y + e.h) - b.y
            if dx * dx + dy * dy < R * R then Ene.danar(e, b.dmg) end
        end
    end
    if B.on and B.entrando <= 0 and not B.muriendo then
        local hx, hy, hw, hh = Jefe.caja()
        local dx = clamp(b.x, hx, hx + hw) - b.x
        local dy = clamp(b.y, hy, hy + hh) - b.y
        if dx * dx + dy * dy < R * R then Jefe.danar(b.dmg) end
    end
end

function Jug.disparar()
    local a = ARMAS[J.arma]
    local tv = J.turbo and 1.25 or 1
    J.cd = a.cd / (J.turbo and 1.5 or 1)
    local ax, ay = J.ax, J.ay
    local ang = atan2(ay, ax)
    local bx, by = Jug.boca()
    if a.id == "abanico" then
        for k = -2, 2 do local g = ang + k * 0.17; Jug.bala(bx, by, cos(g) * a.vel * tv, sin(g) * a.vel * tv, a) end
        sonar(SFX.disparo)
    elseif a.id == "llama" then
        local g = ang + (rnd() - 0.5) * 0.3
        Jug.bala(bx, by, cos(g) * a.vel * tv, sin(g) * a.vel * tv, a)
        sonar(SFX.llama)
    elseif a.id == "onda" then
        for k = 0, 1 do
            local b = Jug.bala(bx, by, cos(ang) * a.vel * tv, sin(ang) * a.vel * tv, a)
            if b then b.fase = k * PI end
        end
        sonar(SFX.rayo)
    elseif a.id == "granada" then
        -- sale hacia arriba y cae (apuntando abajo cae casi derecho)
        local vy = sin(ang) * a.vel * tv - ((ay > 0) and 0 or 110)
        Jug.bala(bx, by, cos(ang) * a.vel * tv * ((ay ~= 0 and ax == 0) and 0 or 1), vy, a)
        sonar(SFX.salto)
    elseif a.id == "chispa" then
        Jug.chispa(bx, by, a)
        sonar(SFX.rayo)
    else
        Jug.bala(bx, by, cos(ang) * a.vel * tv, sin(ang) * a.vel * tv, a)
        sonar(a.id == "rayo" and SFX.rayo or SFX.disparo)
    end
    particula(bx, by, 0, 0, 0.05, C.amarillo, 3, 0)
    G.disparos = (G.disparos or 0) + 1
end

function Jug.actualizar(dt)
    if J.muerto then
        J.muertoT = J.muertoT - dt
        if J.muertoT <= 0 then Flujo.reaparecer() end
        return
    end
    J.inv = max(0, J.inv - dt)
    J.estrella = max(0, (J.estrella or 0) - dt)
    J.cd = J.cd - dt
    J.dropT = max(0, J.dropT - dt)
    J.anim = J.anim + dt
    local izq, der, arr, aba = IN.boton("izq"), IN.boton("der"), IN.boton("arriba"), IN.boton("abajo")
    local salto, disp, fijo, diag = IN.boton("saltar"), IN.boton("disparar"), IN.boton("l1"), IN.boton("r1")
    if G.bloqueo and G.bloqueo > 0 then izq, der, arr, aba, salto, disp, fijo, diag = false, false, false, false, false, false, false, false end
    local dx = (der and 1 or 0) - (izq and 1 or 0)
    local dy = (aba and 1 or 0) - (arr and 1 or 0)
    if dx ~= 0 then J.face = dx end
    -- a donde apunta
    local ax, ay, agach = J.face, 0, false
    if diag then
        ax, ay = J.face, (dy > 0) and 1 or -1
    elseif dx == 0 and dy < 0 then ax, ay = 0, -1
    elseif dx == 0 and dy > 0 then
        if J.suelo and not J.moto then agach = true elseif J.moto then ax, ay = J.face, 1 else ax, ay = 0, 1 end
    elseif dx ~= 0 then ax, ay = dx, dy end
    J.ax, J.ay = ax, ay
    -- cuanto quiere correr
    local quiero = dx * RUN
    if J.moto then quiero = dx * 62 end
    if fijo or agach or (dx == 0 and dy < 0) then quiero = 0 end
    if fijo and dx == 0 and dy > 0 and J.suelo and not J.moto then agach = true end
    -- agacharse / pararse
    if agach and not J.agach then J.agach = true; J.y = J.y + 5; J.h = 10
    elseif not agach and J.agach then
        local libre = not SOLIDO[tileEn(J.x + 1, J.y - 4)] and not SOLIDO[tileEn(J.x + J.w - 1, J.y - 4)]
        if libre then J.agach = false; J.y = J.y - 5; J.h = 15 end
    end
    -- correr (el hielo resbala, las cintas empujan)
    local extra = 0
    if J.suelo and J.sueloTile == 6 then
        J.vx = J.vx + (quiero - J.vx) * min(1, dt * 2.5)
    else
        J.vx = quiero
    end
    if J.suelo then
        if J.sueloTile == 4 then extra = -32 elseif J.sueloTile == 5 then extra = 32 end
    end
    if LV.moto and not B.on then extra = extra + G.scroll end
    -- saltar (o bajar de una plataforma con abajo + A)
    if salto and not J.prevSalto then J.buf = 0.12 end
    J.prevSalto = salto
    J.buf = J.buf - dt
    if J.suelo then J.coyote = 0.08 else J.coyote = J.coyote - dt end
    if J.buf > 0 and J.coyote > 0 then
        J.buf, J.coyote = 0, 0
        if dy > 0 and J.sueloTile == 2 and not J.moto then
            J.dropT = 0.25; J.y = J.y + 2
        else
            if J.agach then J.agach = false; J.y = J.y - 5; J.h = 15 end
            -- J.vy = -(J.moto and 235 or SALTO); J.saltando = true   (antes)
            J.vy = -(J.moto and 235 or SALTO * (LV.et.salto or 1)); J.saltando = true   -- en la luna se salta distinto
            sonar(SFX.salto)
        end
    end
    -- (2.0) BOTAS COHETE: un segundo salto en el aire (A otra vez)
    if J.suelo then J.salto2 = false end
    if save.botas > 0 and J.buf > 0 and not J.suelo and J.coyote <= 0 and not J.salto2 and not J.moto then
        J.buf, J.salto2 = 0, true
        J.vy = -SALTO * 0.9 * (LV.et.salto or 1); J.saltando = true
        sonar(SFX.salto)
        for k = 1, 6 do particula(J.x + J.w / 2, J.y + J.h, (rnd() - 0.5) * 60, 20 + rnd() * 30, 0.3, (k % 2 == 0) and C.naranja or C.amarillo, 2, 0) end
    end
    if J.saltando and not salto and J.vy < -70 then J.vy = -70 end
    if J.vy >= 0 then J.saltando = false end
    -- J.vy = min(CAIDA, J.vy + GRAV * dt)   (antes)
    J.vy = min(CAIDA, J.vy + GRAV * (LV.et.grav or 1) * dt)   -- la luna tiene menos gravedad
    -- moverse
    Nivel.moverX(J, (J.vx + extra) * dt)
    if not LV.vertical then
        if J.x < cam.x + 1 then J.x = cam.x + 1 end
        if J.x + J.w > cam.x + W - 1 then J.x = cam.x + W - 1 - J.w end
        -- si la orilla de la pantalla lo empuja contra una pared, sube
        local k = 0
        while k < 40 and (SOLIDO[tileEn(J.x + 1, J.y + J.h - 1)] or SOLIDO[tileEn(J.x + J.w - 1, J.y + J.h - 1)]) do J.y = J.y - 1; k = k + 1 end
    end
    Nivel.moverY(J, J.vy * dt, J.dropT <= 0)
    -- peligros: pinchos y acido rebotan y lastiman
    if PELIGRO[tileEn(J.x + 2, J.y + J.h - 1)] or PELIGRO[tileEn(J.x + J.w - 2, J.y + J.h - 1)] or PELIGRO[tileEn(J.x + J.w / 2, J.y + J.h / 2)] then
        Jug.danar()
        J.vy = -250; J.saltando = false
    end
    -- lugar seguro para reaparecer
    if J.suelo and SOLIDO[J.sueloTile] then
        J.seguroT = J.seguroT + dt
        if J.seguroT > 0.3 then
            local y1 = Nivel.sueloDebajo(J.x + 1, J.y + J.h - 1, 1)
            local y2 = Nivel.sueloDebajo(J.x + J.w - 1, J.y + J.h - 1, 1)
            if y1 and y2 then J.seguroX, J.seguroY = J.x, J.y end
            J.seguroT = 0
        end
    end
    -- se cayo
    if not LV.vertical and J.y > LV.h * TS + 12 then Jug.caer(); return end
    -- disparar (dejar apretado = rafaga)
    if disp and J.cd <= 0 then Jug.disparar() end
end

-- ------------------------------------------------------------------ balas de MAXI
local CUADRO = 0
function Jug.actualizarBalas(dt)
    for i = 1, BAL.n do
        local b = BAL[i]
        if b.on then
            b.t = b.t + dt
            b.vida = b.vida - dt
            if b.arma == "buscador" then
                if (CUADRO + i) % 5 == 0 then Ene.buscarObjetivo(b) end
                local ox, oy
                if b.obj == B and B.on then ox, oy = Jefe.centro()
                elseif b.obj and b.obj.on and b.obj.id == b.objId then ox, oy = b.obj.x + b.obj.w / 2, b.obj.y + b.obj.h / 2 end
                if ox then
                    local ang = atan2(b.vy, b.vx)
                    local quiere = atan2(oy - b.y, ox - b.x)
                    local d = (quiere - ang + PI) % (2 * PI) - PI
                    ang = ang + clamp(d, -6 * dt, 6 * dt)
                    local v = sqrt(b.vx * b.vx + b.vy * b.vy)
                    b.vx, b.vy = cos(ang) * v, sin(ang) * v
                end
            elseif b.arma == "llama" then
                b.vy = b.vy - 40 * dt
            elseif b.arma == "granada" then
                b.vy = b.vy + 380 * dt
            elseif b.arma == "sierra" then
                b.r = b.r + 20 * dt
                if b.t > 0.32 then        -- regresa a las manos de MAXI
                    if not b.vuelta then b.vuelta = true; b.ultimo = 0 end
                    local cx, cy = J.x + J.w / 2, J.y + J.h / 2
                    local dx, dy = cx - b.x, cy - b.y
                    local d = max(1, sqrt(dx * dx + dy * dy))
                    b.vx, b.vy = dx / d * 240, dy / d * 240
                    if d < 8 then b.on = false end
                end
            end
            if b.arma == "onda" then      -- dos bolitas que se cruzan en zigzag
                b.bx = b.bx + b.vx * dt
                b.by = b.by + b.vy * dt
                local o = sin(b.t * 22 + b.fase) * 7
                b.x = b.bx - sin(b.r) * o
                b.y = b.by + cos(b.r) * o
            else
                b.x = b.x + b.vx * dt
                b.y = b.y + b.vy * dt
            end
            if b.vida <= 0 or b.x < cam.x - 12 or b.x > cam.x + W + 12 or b.y < cam.y - 12 or b.y > cam.y + H + 12 then
                if b.arma == "granada" and b.vida <= 0 then Jug.explotar(b) else b.on = false end
            elseif b.arma ~= "sierra" and SOLIDO[tileEn(b.x, b.y)] then
                if b.arma == "granada" then Jug.explotar(b)
                else
                    b.on = false
                    chispas(b.x, b.y, C.amarillo, 3)
                end
            else
                Ene.golpearConBala(b)
            end
        end
    end
end

-- =====================================================================
-- ENEMIGOS
-- =====================================================================
local function balaE(x, y, vx, vy, spr, g)
    local b = tomar(BALE)
    if not b then return nil end
    b.x, b.y, b.vx, b.vy, b.spr, b.g, b.t = x, y, vx, vy, spr or "e_bola", g or 0, 0
    b.home = 0     -- misiles de OMEGA: segundos que persiguen a MAXI
    b.r = ((b.spr == "e_bola" or b.spr == "e_acido" or b.spr == "e_nieve") and 2) or 3
    return b
end
local function centroJ() return J.x + J.w / 2, J.y + J.h / 2 end
local function apuntarE(x, y, vel, spr, desvio)
    local px, py = centroJ()
    local ang = atan2(py - y, px - x) + (desvio or 0)
    vel = vel * dif().velB
    return balaE(x, y, cos(ang) * vel, sin(ang) * vel, spr)
end
local function enPantalla(e, m)
    m = m or 0
    return e.x + e.w > cam.x - m and e.x < cam.x + W + m and e.y + e.h > cam.y - m and e.y < cam.y + H + m
end

function Ene.crear(tipo, x, y, extra)
    local e = tomar(ENE)
    if not e then return nil end
    local d = EDEF[tipo]
    e.tipo, e.d = tipo, d
    e.x, e.y, e.w, e.h = x, y, d.w, d.h
    e.vx, e.vy = 0, 0
    e.hp = d.hp * ((G.modo == "arcade") and (1 + 0.15 * (G.ronda - 1)) or 1)
    e.t, e.cd, e.flash, e.face, e.suelo, e.estado = 0, 0.8 + rnd() * 1.5, 0, -1, false, 0
    e.extra, e.x0, e.y0, e.rot, e.ax, e.ay = extra, x, y, 0, -1, -1
    e.minion, e.clave = false, nil
    if tipo == "rodabot" then e.vx = (J.x < x) and -70 or 70 end
    if tipo == "dron" then e.vx = (J.x < x) and -32 or 32 end
    e.oculto, e.salto, e.et, e.rayoY = (tipo == "topo"), false, 0, 0
    -- la primera vez que sale un enemigo nuevo, un consejo
    local cons = Ene.CONSEJO[tipo]
    if cons and G.vistos and not G.vistos[tipo] and not B.on and G.estado == "juego" then
        G.vistos[tipo] = true
        G.aviso = {txt = cons, col = C.cian, t = 2.5}
    end
    return e
end
Ene.CONSEJO = {
    magmita = "MAGMITA: SALTA Y ESCUPE FUEGO",
    escudobot = "ESCUDOBOT: DISPARALE DESDE ARRIBA",
    ovni = "OVNI: NO TE QUEDES DEBAJO",
    topo = "TOPO: SALE DE LA TIERRA",
    cohete = "COHETE: SALTA PARA ESQUIVARLO",
}

-- enemigos que llegan solos en las misiones de la zona 2
function Ene.ambiente(tipo)
    if tipo == "cohete" then
        local x
        if LV.vertical then x = (rnd() < 0.5) and 9 or 179
        else x = cam.x + W + 2 end
        local e = Ene.crear("cohete", x, clamp(J.y - 4, cam.y + 16, cam.y + H - 30))
        if e then e.estado = 1; e.et = 0; e.y0 = e.y end
    elseif tipo == "ovni" then
        local x = LV.vertical and (20 + rnd() * 160) or (cam.x + W + 4)
        local e = Ene.crear("ovni", x, cam.y + 24 + rnd() * 20)
    elseif tipo == "magmita" or tipo == "rodabot" or tipo == "topo" then
        local gy = Nivel.sueloDebajo(cam.x + W + 4, 100, 30)
        if gy then
            local e = Ene.crear(tipo, cam.x + W + 2, gy - EDEF[tipo].h)
            if e and tipo == "rodabot" then e.vx = -70 end
        end
    else
        local gy = Nivel.sueloDebajo(cam.x + W + 4, 100, 30) or 150
        Ene.crear(tipo, cam.x + W + 4, gy - 36 - rnd() * 40)
    end
end

function Ene.buscarObjetivo(b)
    local mejor, md = nil, 140 * 140
    for i = 1, ENE.n do
        local e = ENE[i]
        if e.on and not e.d.inofensivo and not e.oculto and enPantalla(e) then
            local dx, dy = e.x + e.w / 2 - b.x, e.y + e.h / 2 - b.y
            local d = dx * dx + dy * dy
            if d < md then md = d; mejor = e end
        end
    end
    if B.on and not B.muriendo and B.entrando <= 0 then
        local cx, cy = Jefe.centro()
        local dx, dy = cx - b.x, cy - b.y
        if dx * dx + dy * dy < md * 1.5 or not mejor then mejor = B end
    end
    b.obj = mejor
    b.objId = mejor and mejor.id or 0
end

function Ene.morir(e, premio)
    e.on = false
    explosion(e.x + e.w / 2, e.y + e.h / 2, (e.tipo == "caja") and 6 or 12, e.tipo == "huevo")
    sonar(SFX.boom)
    if not premio then return end
    G.puntos = G.puntos + e.d.pts
    popup(e.x, e.y - 4, tostring(e.d.pts), C.blanco)
    for k = 1, e.d.mon do if rnd() < 0.7 then Item.crear("moneda", e.x + e.w / 2, e.y) end end
    if e.tipo == "caja" then
        -- Item.crear(e.extra or "M", e.x + e.w / 2 - 5, e.y - 4)   (antes)
        Item.crear((rnd() < 0.15) and "D" or (e.extra or "M"), e.x + e.w / 2 - 5, e.y - 4)   -- (2.0) a veces sale el DRON AMIGO
        Item.crear("moneda", e.x + 2, e.y); Item.crear("moneda", e.x + 7, e.y)
    elseif e.tipo == "jaula" then
        G.rescates = G.rescates + 1
        if e.clave then G.rescatadas[e.clave] = true end
        sonar(SFX.rescate)
        popup(e.x - 10, e.y - 10, "RESCATE " .. G.rescates .. "/3!", C.verde)
        for k = 1, 5 do Item.crear("moneda", e.x + e.w / 2, e.y) end
        G.libre = {x = e.x + 4, y = e.y + 6, t = 1.5}
    else
        G.bajas = G.bajas + 1
        V2.sumarCombo(e)   -- (2.0) COMBO
    end
end

function Ene.danar(e, dmg)
    e.hp = e.hp - dmg
    e.flash = 0.07
    if e.hp <= 0 then Ene.morir(e, true) else sonar(SFX.golpe) end
end

function Ene.golpearConBala(b)
    local r = (b.arma == "rayo") and 3 or ((b.arma == "llama") and 3 or 2)
    for i = 1, ENE.n do
        local e = ENE[i]
        -- if e.on and e.id ~= b.ultimo and choca(...) then   (antes: sin topo escondido ni escudo)
        if e.on and not e.oculto and e.id ~= b.ultimo and choca(b.x - r, b.y - r, r * 2, r * 2, e.x, e.y, e.w, e.h) then
            if b.arma == "granada" then Jug.explotar(b); return end
            -- el ESCUDOBOT para las balas que le llegan de frente
            if e.tipo == "escudobot" and b.vx * e.face < 0 and abs(b.vy) < abs(b.vx) * 0.8 then
                b.on = false
                chispas(b.x, b.y, C.cian, 4)
                sonar(SFX.golpe)
                return
            end
            Ene.danar(e, b.dmg)
            chispas(b.x, b.y, C.blanco, 2)
            if b.perfora then b.ultimo = e.id else b.on = false; return end
        end
    end
    if B.on and B.entrando <= 0 and not B.muriendo then
        -- if LV.jefe == 6 then   (antes: solo el nucleo tenia orbes)
        if B.d.orbita then
            for k = 1, B.nOrbes do
                local o = B.orbes[k]
                if abs(o.x - b.x) < 6 and abs(o.y - b.y) < 6 then b.on = false; chispas(b.x, b.y, C.cian, 4); sonar(SFX.golpe); return end
            end
        end
        local hx, hy, hw, hh = Jefe.caja()
        if b.ultimo ~= -1 and choca(b.x - r, b.y - r, r * 2, r * 2, hx, hy, hw, hh) then
            if b.arma == "granada" then Jug.explotar(b); return end
            Jefe.danar(b.dmg)
            chispas(b.x, b.y, C.blanco, 3)
            if b.perfora then b.ultimo = -1 else b.on = false end
        end
    end
end

local function tocaSuelo(e, dt)
    e.vy = min(CAIDA, e.vy + 520 * dt)
    Nivel.moverY(e, e.vy * dt, true)
end

local IA = {}
function IA.soldabot(e, dt)
    local px = J.x + J.w / 2
    local dx = px - (e.x + e.w / 2)
    e.face = (dx < 0) and -1 or 1
    local vel = 0
    if abs(dx) > 50 and enPantalla(e) then vel = e.face * 22 end
    if vel ~= 0 then
        local adelante = e.x + ((vel > 0) and (e.w + 2) or -2)
        if not Nivel.sueloDebajo(adelante, e.y + e.h, 2) then vel = 0 end
    end
    e.vx = vel
    if Nivel.moverX(e, vel * dt) then e.vx = 0 end
    tocaSuelo(e, dt)
    if enPantalla(e) and abs(dx) < 160 then
        e.cd = e.cd - dt
        if e.cd <= 0 then
            e.cd = (1.7 + rnd()) / dif().fuego
            apuntarE(e.x + e.w / 2 + e.face * 5, e.y + 8, 85)
        end
    end
end
function IA.rodabot(e, dt)
    if Nivel.moverX(e, e.vx * dt) then e.vx = -e.vx end
    tocaSuelo(e, dt)
    e.rot = e.rot + e.vx * dt / 5
end
function IA.dron(e, dt)
    e.x = e.x + e.vx * dt
    e.y = e.y0 + sin(e.t * 3) * 10
    local dx = (J.x + J.w / 2) - (e.x + e.w / 2)
    if abs(dx) > 70 then e.vx = (dx < 0) and -32 or 32 end
    e.cd = e.cd - dt
    if e.cd <= 0 and abs(dx) < 14 and enPantalla(e) then
        e.cd = 1.4 / dif().fuego
        balaE(e.x + e.w / 2, e.y + e.h, 0, 20, "e_bomba", 260)
    end
end
function IA.torreta(e, dt)
    tocaSuelo(e, dt)
    local cx, cy = e.x + e.w / 2, e.y + 2
    local px, py = centroJ()
    local ang = atan2(py - cy, px - cx)
    local o = floor((ang / (PI / 4)) + 0.5) % 8
    local dirs = Ene.DIRS
    e.ax, e.ay = dirs[o * 2 + 1], dirs[o * 2 + 2]
    if e.ay > 0 then e.ay = 0; if e.ax == 0 then e.ax = (px < cx) and -1 or 1 end end
    if enPantalla(e) then
        e.cd = e.cd - dt
        if e.cd <= 0 then
            e.cd = 1.9 / dif().fuego
            local l = (e.ax ~= 0 and e.ay ~= 0) and 0.7071 or 1
            local v = 80 * dif().velB
            balaE(cx + e.ax * 7, cy + e.ay * 7, e.ax * l * v, e.ay * l * v, "e_bola")
        end
    end
end
Ene.DIRS = {1, 0, 1, 1, 0, 1, -1, 1, -1, 0, -1, -1, 0, -1, 1, -1}
function IA.bicho(e, dt)
    if e.suelo then
        e.vx = 0
        e.cd = e.cd - dt
        if e.cd <= 0 and enPantalla(e, 20) then
            e.cd = 0.7 + rnd() * 0.5
            e.face = (J.x < e.x) and -1 or 1
            e.vx = e.face * 60; e.vy = -150
        end
    end
    if Nivel.moverX(e, e.vx * dt) then e.vx = -e.vx end
    tocaSuelo(e, dt)
end
function IA.avispa(e, dt)
    local px, py = centroJ()
    if e.estado == 0 then
        e.x = e.x + ((px < e.x) and -18 or 18) * dt
        e.y = e.y0 + sin(e.t * 4) * 6
        if abs(px - e.x) < 60 and enPantalla(e) and e.t > 1 then
            e.estado = 1; e.et = 0
            local ang = atan2(py - e.y, px - e.x)
            e.vx, e.vy = cos(ang) * 95 * dif().velB, sin(ang) * 95 * dif().velB
        end
    elseif e.estado == 1 then
        e.et = e.et + dt
        e.x = e.x + e.vx * dt; e.y = e.y + e.vy * dt
        if e.et > 1.1 then e.estado = 2 end
    else
        e.y = e.y - 50 * dt
        e.x = e.x + e.vx * 0.3 * dt
        if e.y < e.y0 then e.estado = 0; e.y0 = e.y; e.t = 0 end
    end
    e.face = (e.vx < 0 or px < e.x) and -1 or 1
end
function IA.mortero(e, dt)
    tocaSuelo(e, dt)
    if enPantalla(e) then
        e.cd = e.cd - dt
        if e.cd <= 0 then
            e.cd = 2.6 / dif().fuego
            local px = J.x + J.w / 2
            local vx = clamp((px - (e.x + e.w / 2)) / 1.25, -85, 85)
            balaE(e.x + e.w / 2 - 1, e.y, vx, -175, "e_bomba", 240)
        end
    end
end
function IA.saltarin(e, dt)
    if e.suelo then
        e.vx = 0
        e.cd = e.cd - dt
        if e.cd <= 0 and enPantalla(e, 10) then
            e.cd = 1.1 + rnd() * 0.6
            e.face = (J.x < e.x) and -1 or 1
            e.vx = e.face * 50; e.vy = -210
        end
    end
    if Nivel.moverX(e, e.vx * dt) then e.vx = -e.vx end
    tocaSuelo(e, dt)
end
function IA.huevo(e, dt)
    tocaSuelo(e, dt)
    if enPantalla(e) then
        e.cd = e.cd - dt
        if e.cd <= 0 then
            e.cd = 3.6 / dif().fuego
            if cuantos(ENE) < 14 then
                local m = Ene.crear("bicho", e.x, e.y - 2)
                if m then m.vy = -140; m.vx = (J.x < e.x) and -50 or 50 end
            end
        end
    end
end
-- ------------------------------------------------------------------ enemigos nuevos (zona 2)
function IA.magmita(e, dt)       -- salta hacia MAXI y al caer escupe dos chispas de fuego
    if e.suelo then
        e.vx = 0
        e.cd = e.cd - dt
        if e.cd <= 0 and enPantalla(e, 10) then
            e.cd = 1.3 + rnd() * 0.8
            e.face = (J.x < e.x) and -1 or 1
            e.vx = e.face * 45; e.vy = -240
            e.salto = true
        end
    end
    if Nivel.moverX(e, e.vx * dt) then e.vx = -e.vx end
    tocaSuelo(e, dt)
    if e.suelo and e.salto then
        e.salto = false
        local v = 70 * dif().velB
        balaE(e.x + e.w / 2, e.y + 2, -v, -90, "e_fuego", 300)
        balaE(e.x + e.w / 2, e.y + 2, v, -90, "e_fuego", 300)
    end
end
function IA.escudobot(e, dt)     -- camina con un escudo enfrente: hay que darle desde arriba o por atras
    local dx = (J.x + J.w / 2) - (e.x + e.w / 2)
    e.face = (dx < 0) and -1 or 1
    local vel = 0
    if abs(dx) > 24 and enPantalla(e) then vel = e.face * 16 end
    if vel ~= 0 then
        local adelante = e.x + ((vel > 0) and (e.w + 2) or -2)
        if not Nivel.sueloDebajo(adelante, e.y + e.h, 2) then vel = 0 end
    end
    e.vx = vel
    if Nivel.moverX(e, vel * dt) then e.vx = 0 end
    tocaSuelo(e, dt)
    if enPantalla(e) then
        e.cd = e.cd - dt
        if e.cd <= 0 then
            e.cd = (2.2 + rnd()) / dif().fuego
            local v = 90 * dif().velB
            balaE(e.x + e.w / 2 + e.face * 6, e.y + 5, e.face * v, 0, "e_bola")
        end
    end
end
function IA.ovni(e, dt)          -- vuela encima de MAXI y tira un rayo hacia abajo
    local px = J.x + J.w / 2
    local cx = e.x + e.w / 2
    if e.estado == 0 then
        e.x = e.x + clamp(px - cx, -40 * dt, 40 * dt)
        e.y = e.y0 + sin(e.t * 3) * 3
        if enPantalla(e) then e.cd = e.cd - dt end
        if e.cd <= 0 and abs(px - cx) < 30 then
            e.estado = 1; e.et = 0
            e.rayoY = Nivel.sueloDebajo(cx, e.y + e.h, 26) or (cam.y + H)
        end
    elseif e.estado == 1 then
        e.et = e.et + dt
        if e.et > 0.7 then e.estado = 2; e.et = 0; sonar(SFX.rayo) end
    else
        e.et = e.et + dt
        if not J.muerto and abs(px - cx) < 5 and J.y + J.h > e.y and J.y < e.rayoY then Jug.danar() end
        if e.et > 0.45 then e.estado = 0; e.cd = 2.6 / dif().fuego + rnd() end
    end
end
function IA.topo(e, dt)          -- viaja bajo tierra y sale junto a MAXI
    tocaSuelo(e, dt)
    local dx = (J.x + J.w / 2) - (e.x + e.w / 2)
    if e.estado == 0 then
        e.oculto = true
        local vel = 0
        if enPantalla(e) and abs(dx) > 6 then vel = (dx < 0) and -38 or 38 end
        if vel ~= 0 then
            local adelante = e.x + ((vel > 0) and (e.w + 2) or -2)
            if Nivel.sueloDebajo(adelante, e.y + e.h, 2) then Nivel.moverX(e, vel * dt) end
        end
        e.cd = e.cd - dt
        if e.cd <= 0 and abs(dx) < 26 and enPantalla(e) then e.estado = 1; e.et = 0 end
    elseif e.estado == 1 then
        e.et = e.et + dt
        if e.et > 0.35 then
            e.oculto = false; e.estado = 2; e.et = 0
            e.face = (dx < 0) and -1 or 1
            for k = -1, 1 do apuntarE(e.x + e.w / 2, e.y, 80, "e_roca", k * 0.3) end
        end
    else
        e.et = e.et + dt
        if e.et > 1.4 then e.estado = 0; e.cd = 1.5 + rnd(); e.oculto = true end
    end
end
function IA.cohete(e, dt)        -- se pone a tu altura, parpadea y sale disparado
    local px, py = centroJ()
    if e.estado == 0 then
        e.y = e.y0 + sin(e.t * 4) * 2
        e.face = (px < e.x) and -1 or 1
        if enPantalla(e) and abs(px - e.x) < 180 then e.estado = 1; e.et = 0 end
    elseif e.estado == 1 then
        e.et = e.et + dt
        e.y = e.y + clamp(py - 3 - e.y, -50 * dt, 50 * dt)
        e.face = (px < e.x) and -1 or 1
        if e.et > 0.7 then e.estado = 2; e.et = 0; sonar(SFX.salto) end
    else
        e.et = e.et + dt
        e.x = e.x + e.face * 150 * dif().velB * dt
        if e.et > 0.15 and SOLIDO[tileEn(e.x + e.w / 2 + e.face * 6, e.y + e.h / 2)] then Ene.morir(e, false) end
        if e.t > 0 and (e.t * 30) % 1 < 0.5 then particula(e.x + e.w / 2 - e.face * 7, e.y + 3, -e.face * 30, 0, 0.15, C.naranja, 1, 0) end
    end
end

function IA.jaula(e, dt) tocaSuelo(e, dt) end
IA.caja = IA.jaula

function Ene.actualizar(dt)
    -- aparecer los que ya estan cerca
    if not B.on then
        local lim = LV.vertical and -(cam.y - 30) or (cam.x + W + 24)
        local sp = LV.spawns
        while LV.si <= #sp and sp[LV.si].k <= lim do
            local s = sp[LV.si]
            LV.si = LV.si + 1
            local lejos = LV.vertical and (s.y > cam.y + H + 30) or (s.x + 16 < cam.x)
            local clave = s.x * 1000 + s.y
            if not lejos and not (s.tipo == "jaula" and G.rescatadas[clave]) then
                local e = Ene.crear(s.tipo, s.x, s.y, s.extra)
                if e then e.clave = clave end
            end
        end
        -- refuerzos que llegan solos
        G.ambT = G.ambT - dt
        -- volcan: caen rocas del cielo
        if LV.et.lava then
            G.lavaT = (G.lavaT or 3) - dt
            if G.lavaT <= 0 then
                G.lavaT = 2 + rnd() * 2.5
                balaE(cam.x + 16 + rnd() * (W - 32), cam.y - 4, (rnd() - 0.5) * 30, 10, "e_roca", 170)
            end
        end
        if G.ambT <= 0 then
            G.ambT = (LV.moto and 3.2 or 7) / (dif().dens * ((G.modo == "arcade") and (1 + 0.1 * G.ronda) or 1)) + rnd() * 3
            local et = LV.et
            if et.amb then
                Ene.ambiente(et.amb[floor(rnd() * #et.amb) + 1])
            elseif LV.vertical then
                Ene.crear("avispa", 20 + rnd() * 160, cam.y - 10)
            elseif LV.moto and rnd() < 0.5 then
                local gy = Nivel.sueloDebajo(cam.x + 4, 100, 30)
                if gy then local e = Ene.crear("rodabot", cam.x - 8, gy - 10); if e then e.vx = 95 end end
            else
                local tipo = (et.tema == 8 or et.tema == 5) and "avispa" or ((rnd() < 0.6) and "dron" or "rodabot")
                if tipo == "rodabot" then
                    local gy = Nivel.sueloDebajo(cam.x + W + 4, 100, 30)
                    if gy then Ene.crear("rodabot", cam.x + W + 2, gy - 10) end
                else
                    local gy = Nivel.sueloDebajo(cam.x + W + 4, 100, 30) or 150
                    Ene.crear(tipo, cam.x + W + 4, gy - 36 - rnd() * ((et.tema == 8) and 6 or 40))
                end
            end
        end
    end
    for i = 1, ENE.n do
        local e = ENE[i]
        if e.on then
            e.t = e.t + dt
            e.flash = max(0, e.flash - dt)
            IA[e.tipo](e, dt)
            -- tocar a MAXI lastima
            -- if not e.d.inofensivo and not J.muerto and choca(...) then Jug.danar() end   (antes)
            if not e.d.inofensivo and not e.oculto and not J.muerto and choca(e.x + 1, e.y + 1, e.w - 2, e.h - 2, J.x + 1, J.y + 2, J.w - 2, J.h - 3) then
                if J.estrella > 0 then Ene.danar(e, 99)                      -- invencible: los tumba al tocarlos
                else
                    Jug.danar()
                    if e.tipo == "cohete" and e.on then Ene.morir(e, false) end
                end
            end
            -- se fue muy lejos
            if LV.vertical then
                if e.y > cam.y + H + 90 or e.y < cam.y - 160 then e.on = false end
            elseif e.x + e.w < cam.x - 50 or e.x > cam.x + W + 220 or e.y > LV.h * TS + 20 then
                e.on = false
            end
        end
    end
end

-- balas enemigas
function Ene.actualizarBalas(dt)
    local jx, jy, jw, jh = J.x + 1, J.y + 2, J.w - 2, J.h - 3
    for i = 1, BALE.n do
        local b = BALE[i]
        if b.on then
            b.t = b.t + dt
            b.vy = b.vy + b.g * dt
            if b.home > 0 then
                b.home = b.home - dt
                local ang = atan2(b.vy, b.vx)
                local q = atan2(J.y + J.h / 2 - b.y, J.x + J.w / 2 - b.x)
                local d = (q - ang + PI) % (2 * PI) - PI
                ang = ang + clamp(d, -3 * dt, 3 * dt)
                local v = 85 * dif().velB
                b.vx, b.vy = cos(ang) * v, sin(ang) * v
            end
            b.x = b.x + b.vx * dt
            b.y = b.y + b.vy * dt
            local r = b.r
            if b.t > 7 or b.x < cam.x - 40 or b.x > cam.x + W + 40 or b.y > cam.y + H + 30 or b.y < cam.y - 120 then
                b.on = false
            elseif b.spr ~= "e_onda" and b.t > 0.05 and SOLIDO[tileEn(b.x, b.y)] then
                b.on = false
                if b.g > 0 then explosion(b.x, b.y - 2, 5) else chispas(b.x, b.y, C.rosa, 3) end
            elseif b.spr == "e_onda" and SOLIDO[tileEn(b.x + ((b.vx > 0) and 5 or -5), b.y - 3)] then
                b.on = false
            elseif not J.muerto and choca(b.x - r, b.y - r, r * 2, r * 2, jx, jy, jw, jh) then
                b.on = false
                Jug.danar()
            end
        end
    end
end

-- =====================================================================
-- OBJETOS (capsulas y monedas)
-- =====================================================================
function Item.crear(tipo, x, y)
    local it = tomar(ITEMS)
    if not it then return end
    it.tipo, it.x, it.y = tipo, x, y
    it.vx, it.vy = (rnd() - 0.5) * 50, -130 - rnd() * 40
    it.t, it.suelo = 0, false
    if tipo == "moneda" then it.w, it.h, it.spr = 7, 7, nil else it.w, it.h, it.spr = 11, 11, "cap_" .. tipo; it.vx = 0 end
end

-- local NOMBRE_CAP = {A = "ABANICO", R = "RAYO", B = "BUSCADOR", L = "LLAMA", T = "TURBO!", E = "ESCUDO", M = "+5 MONEDAS"}   (antes)
local NOMBRE_CAP = {A = "ABANICO", R = "RAYO", B = "BUSCADOR", L = "LLAMA", T = "TURBO!", E = "ESCUDO", M = "+5 MONEDAS",
    O = "ONDA", G = "GRANADA", S = "SIERRA", C = "CHISPA", V = "+1 CORAZON", I = "INVENCIBLE!"}
NOMBRE_CAP.D = "DRON AMIGO!"   -- (2.0)
function Item.tomar(tipo)
    if tipo == "moneda" then
        save.monedas = save.monedas + 1; save.totalMonedas = save.totalMonedas + 1
        G.monedas = G.monedas + 1
        G.puntos = G.puntos + 10
        sonar(SFX.moneda)
        return
    end
    sonar(SFX.capsula)
    G.puntos = G.puntos + 100
    popup(J.x - 10, J.y - 10, NOMBRE_CAP[tipo] or "", C.amarillo)
    local a = ARMA_LETRA[tipo]
    if a then J.tiene[a] = true; J.arma = a
    elseif tipo == "T" then J.turbo = true
    elseif tipo == "E" then J.escudo = min(3, J.escudo + 1)
    elseif tipo == "M" then
        save.monedas = save.monedas + 5; save.totalMonedas = save.totalMonedas + 5; G.monedas = G.monedas + 5
    elseif tipo == "V" then
        if J.hp < J.hpMax then J.hp = J.hp + 1
        else save.monedas = save.monedas + 3; save.totalMonedas = save.totalMonedas + 3; G.monedas = G.monedas + 3 end
    elseif tipo == "I" then
        J.estrella = 8
    elseif tipo == "D" then
        V2.llamarDron(15)   -- (2.0) DRON AMIGO 15 segundos
    end
    G.capsulas = (G.capsulas or 0) + 1
end

function Item.actualizar(dt)
    local cx, cy = centroJ()
    local radio = (save.iman > 0) and (24 + 22 * save.iman) or 0
    for i = 1, ITEMS.n do
        local it = ITEMS[i]
        if it.on then
            it.t = it.t + dt
            local dx, dy = cx - (it.x + it.w / 2), cy - (it.y + it.h / 2)
            if it.tipo == "moneda" and radio > 0 and it.t > 0.3 and dx * dx + dy * dy < radio * radio then
                it.x = it.x + dx * 6 * dt; it.y = it.y + dy * 6 * dt
            else
                it.vy = min(200, it.vy + 420 * dt)
                Nivel.moverX(it, it.vx * dt)
                if Nivel.moverY(it, it.vy * dt, true) then it.vx = 0 end
            end
            if not J.muerto and choca(it.x, it.y, it.w, it.h, J.x - 1, J.y, J.w + 2, J.h) and it.t > 0.25 then
                it.on = false
                Item.tomar(it.tipo)
            elseif (it.tipo == "moneda" and it.t > 9) or it.y > cam.y + H + 40 or it.x + it.w < cam.x - 30 then
                it.on = false
            end
        end
    end
    -- monedas puestas en el nivel
    local m = LV.monedas
    -- for i = 1, #m do   (antes: revisaba todas las monedas del nivel en cada cuadro)
    local hasta = LV.vertical and math.huge or (cx + radio + 90)   -- (3.0) solo las que estan cerca
    for i = LV.vertical and 1 or V3.primeraMoneda(m, cx - radio - 90), #m do
        local o = m[i]
        if o.x0 > hasta then break end
        if o.on then
            local dx, dy = cx - (o.x + 3), cy - (o.y + 3)
            if radio > 0 and dx * dx + dy * dy < radio * radio then o.x = o.x + dx * 6 * dt; o.y = o.y + dy * 6 * dt end
            if abs(dx) < 7 and abs(dy) < 10 then o.on = false; Item.tomar("moneda") end
        end
    end
end

-- =====================================================================
-- JEFES (varias fases cada uno)
-- =====================================================================
local SUELO_ARENA = 160
local JEFES = {
    {nombre = "TRONCOTRON", spr = "j1", mov = "fijo", caja = {12, 8, 24, 66}, minion = "dron",
        fases = {{hp = 45, ataques = {"apunta", "apunta", "lluvia"}, cd = 1.3}, {hp = 55, ataques = {"abanico", "lluvia", "apunta"}, cd = 1.1}}},
    {nombre = "PRENSATRON", spr = "j2", mov = "flota", caja = {1, 0, 44, 41}, minion = "dron",
        fases = {{hp = 50, ataques = {"lluvia", "apunta"}, cd = 1.3}, {hp = 60, ataques = {"aplasta", "abanico", "apunta"}, cd = 1.4}}},
    {nombre = "HELICOBOT", spr = "j3", mov = "flota", caja = {2, 4, 50, 22}, minion = "dron",
        fases = {{hp = 50, ataques = {"apunta", "lluvia"}, cd = 1.2}, {hp = 60, ataques = {"abanico", "minion", "lluvia"}, cd = 1.1}}},
    {nombre = "YETIMECA", spr = "j4", mov = "camina", caja = {5, 2, 32, 44}, minion = "saltarin",
        fases = {{hp = 55, ataques = {"lanza", "lanza", "apunta"}, cd = 1.3}, {hp = 65, ataques = {"salto", "lanza", "abanico"}, cd = 1.2}}},
    {nombre = "GUSANO ROCA", spr = "j5", mov = "serpiente", caja = {2, 2, 22, 22}, minion = "bicho",
        fases = {{hp = 55, ataques = {"anillo", "apunta"}, cd = 1.5}, {hp = 65, ataques = {"abanico", "lluvia", "anillo"}, cd = 1.1}}},
    -- (antes sin orbita = true ni orbeSpr; ahora los orbes sirven para cualquier jefe)
    {nombre = "NUCLEO CENTINELA", spr = "j6", mov = "orbita", caja = {4, 4, 30, 30}, minion = "dron", orbita = true, orbeSpr = "j6_orbe",
        fases = {{hp = 45, ataques = {"anillo", "apunta"}, cd = 1.4, orbes = 4}, {hp = 50, ataques = {"rayo", "apunta"}, cd = 1.6, orbes = 3},
            {hp = 55, ataques = {"anillo", "minion", "rayo"}, cd = 1.2, orbes = 2}}},
    {nombre = "ESCORPIOTRON", spr = "j7", mov = "camina", caja = {6, 6, 50, 24}, minion = "rodabot",
        fases = {{hp = 60, ataques = {"apunta", "embiste"}, cd = 1.4}, {hp = 70, ataques = {"abanico", "salto", "embiste"}, cd = 1.2}}},
    {nombre = "REINA COLMENA", spr = "j8", mov = "fijo", caja = {6, 6, 62, 64}, minion = "bicho",
        fases = {{hp = 55, ataques = {"minion", "apunta"}, cd = 1.5}, {hp = 60, ataques = {"abanico", "lluvia", "minion"}, cd = 1.2},
            {hp = 70, ataques = {"anillo", "rayo", "abanico"}, cd = 1.1}}},
    -- ZONA 2
    {nombre = "MAGMATRON", spr = "j9", mov = "camina", caja = {6, 4, 32, 42}, minion = "magmita",
        fases = {{hp = 60, ataques = {"lluvia", "apunta", "salto"}, cd = 1.3}, {hp = 70, ataques = {"abanico", "salto", "minion", "lluvia"}, cd = 1.1}}},
    {nombre = "PLATILLO MAYOR", spr = "j10", mov = "flota", caja = {2, 2, 58, 24}, minion = "ovni",
        fases = {{hp = 55, ataques = {"apunta", "minion", "lluvia"}, cd = 1.3}, {hp = 65, ataques = {"rayo", "abanico", "minion", "apunta"}, cd = 1.2}}},
    {nombre = "GOLEM CRISTAL", spr = "j11", mov = "orbita", caja = {4, 4, 32, 36}, minion = "cohete", orbita = true, orbeSpr = "j11_orbe",
        fases = {{hp = 55, ataques = {"anillo", "apunta"}, cd = 1.4, orbes = 4}, {hp = 60, ataques = {"rayo", "minion", "abanico"}, cd = 1.4, orbes = 3},
            {hp = 65, ataques = {"anillo", "rayo", "apunta", "minion"}, cd = 1.2, orbes = 4}}},
    {nombre = "OMEGA", spr = "j12", mov = "fijo", caja = {6, 2, 46, 60}, minion = "escudobot",
        fases = {{hp = 60, ataques = {"misiles", "apunta", "minion"}, cd = 1.4}, {hp = 70, ataques = {"abanico", "misiles", "lluvia", "rayo"}, cd = 1.25},
            {hp = 80, ataques = {"anillo", "misiles", "abanico", "minion"}, cd = 1.1}}},
}
B.orbes = {}
for i = 1, 4 do B.orbes[i] = {x = 0, y = 0} end
B.hist = {}
for i = 1, 64 do B.hist[i] = {x = 0, y = 0} end

function Jefe.caja()
    local c = B.d.caja
    return B.x + c[1], B.y + c[2], c[3], c[4]
end
function Jefe.centro()
    local x, y, w, h = Jefe.caja()
    return x + w / 2, y + h / 2
end

function Jefe.iniciar()
    local d = JEFES[LV.jefe]
    B.on, B.d, B.fase, B.t, B.cd, B.ai = true, d, 1, 0, 2.2, 0
    B.estado, B.inv, B.flash, B.muriendo, B.muerteT, B.entrando = nil, 0, 0, false, 0, 2.2
    B.mult = dif().jefe * ((G.modo == "arcade") and (1 + 0.2 * (G.ronda - 1)) or 1)
    B.hp = d.fases[1].hp * B.mult
    B.hpMax = B.hp
    B.vx, B.vy, B.face = 0, 0, -1
    B.w, B.h = ART.w[d.spr], ART.h[d.spr]
    B.ax = LV.arenaX
    B.nOrbes = d.fases[1].orbes or 0
    B.fasesVistas = {true}
    B.etiqueta = d.nombre .. "  1/" .. #d.fases
    B.hi = 1
    local ax = B.ax
    local hx, hy
    if d.mov == "fijo" then hx = ax + W - B.w - 6; hy = SUELO_ARENA - B.h
    elseif d.mov == "flota" then hx = ax + 100 - B.w / 2; hy = 22
    elseif d.mov == "camina" then hx = ax + W - B.w - 10; hy = SUELO_ARENA - B.h
    elseif d.mov == "serpiente" then hx = ax + 100 - B.w / 2; hy = 60
    else hx = ax + 100 - B.w / 2; hy = 36 end
    B.hx, B.hy = hx, hy
    B.sx, B.sy = hx, hy
    if d.mov == "fijo" or d.mov == "camina" then B.sx = ax + W + 10 else B.sy = -B.h - 20 end
    if d.mov == "serpiente" then B.sx, B.sy = hx, SUELO_ARENA + 40 end
    B.x, B.y = B.sx, B.sy
    for i = 1, 64 do B.hist[i].x, B.hist[i].y = B.x, B.y end
    -- limpiar la arena
    for i = 1, ENE.n do if ENE[i].on and ENE[i].tipo ~= "jaula" then ENE[i].on = false end end
    vaciar(BALE)
    G.alerta = 2.2
    sonar(SFX.alarma)
    tocarMusica("jefe")
end

local function ondas(x)
    local v = 105 * dif().velB
    local b1 = balaE(x - 6, SUELO_ARENA - 4, -v, 0, "e_onda"); if b1 then b1.r = 3 end
    local b2 = balaE(x + 6, SUELO_ARENA - 4, v, 0, "e_onda"); if b2 then b2.r = 3 end
    G.temblor = 0.25
    sonar(SFX.boom)
end

function Jefe.canon()
    local id = LV.jefe
    local x, y = B.x, B.y
    if id == 1 then
        if B.fase == 1 then if B.ai % 2 == 0 then return x - 6, y + 27 else return x - 6, y + 43 end end
        return x + 22, y + 50
    elseif id == 2 then return x + 23, y + 40
    elseif id == 3 then return x + 26, y + 24
    elseif id == 4 then return x + ((B.face < 0) and 3 or B.w - 3), y + 22
    elseif id == 7 then return B.colaX or (x + 30), B.colaY or y
    elseif id == 8 then return x + 37, y + 40
    elseif id == 9 then return x + 22, y + 15
    elseif id == 10 then return x + 31, y + 25
    elseif id == 12 then return x + ((B.ai % 2 == 0) and 7 or 51), y + 49 end
    return Jefe.centro()
end

function Jefe.atacar(nombre)
    local cx, cy = Jefe.canon()
    local px, py = centroJ()
    local tema = LV.tema
    if nombre == "apunta" then
        local n = (B.fase > 1 or save.dif == 3) and 3 or 2
        if save.dif == 1 then n = 1 end
        for k = 1, n do apuntarE(cx, cy, 95, "e_bola", (k - (n + 1) / 2) * 0.14) end
    elseif nombre == "abanico" then
        local n = (save.dif == 1) and 3 or 5
        for k = 1, n do apuntarE(cx, cy, 80, "e_bola", (k - (n + 1) / 2) * 0.22) end
    elseif nombre == "lluvia" then
        local spr = (tema == 5) and "e_roca" or ((tema == 8) and "e_acido" or "e_bomba")
        if tema == 9 then spr = "e_fuego" elseif tema == 11 then spr = "e_nieve" end
        local n = (save.dif == 1) and 3 or 4
        for k = 1, n do
            local x = (k == 1) and px or (B.ax + 16 + rnd() * 168)
            balaE(x, cam.y + 14 + rnd() * 10, 0, 10, spr, 190)
        end
    elseif nombre == "anillo" then
        local n = (save.dif == 1) and 8 or 12
        for k = 1, n do
            local a = B.t + k * 2 * PI / n
            local v = 65 * dif().velB
            balaE(cx, cy, cos(a) * v, sin(a) * v, "e_bola")
        end
    elseif nombre == "minion" then
        local cuenta = 0
        for i = 1, ENE.n do if ENE[i].on and ENE[i].minion then cuenta = cuenta + 1 end end
        if cuenta < 3 then
            for k = -1, 1, 2 do
                local tipo = B.d.minion
                local yy = VOLADORES[tipo] and (cy - 10) or (SUELO_ARENA - EDEF[tipo].h - 1)
                local e = Ene.crear(tipo, clamp(cx + k * 20, B.ax + 10, B.ax + 180), yy)
                if e then e.minion = true; e.y0 = yy; if tipo == "rodabot" then e.vx = k * 70 end end
            end
        end
    elseif nombre == "lanza" then
        local vx = clamp((px - cx) / 1.1, -120, 120)
        balaE(cx, cy, vx, -170, "e_nieve", 280)
    elseif nombre == "rayo" then
        B.estado, B.et, B.rayoY = "rayo", 0, clamp(py, 40, SUELO_ARENA - 4)
        sonar(SFX.alarma)
    elseif nombre == "embiste" then
        B.estado, B.et = "embiste", 0
        B.face = (px < B.x + B.w / 2) and -1 or 1
    elseif nombre == "salto" then
        if B.y + B.h >= SUELO_ARENA - 1 then B.estado, B.vy = "salto", -290; B.vx = (px < B.x + B.w / 2) and -60 or 60 end
    elseif nombre == "aplasta" then
        B.estado, B.et = "aplasta", 0
    elseif nombre == "misiles" then          -- OMEGA: misiles que te persiguen un rato
        local n = (save.dif == 1) and 1 or 2
        if B.fase >= 3 then n = n + 1 end
        for k = 1, n do
            local b = balaE(cx, cy, (k - (n + 1) / 2) * 70, -80, "e_misil")
            if b then b.home = 1.8; b.r = 3 end
        end
        sonar(SFX.salto)
    end
end

function Jefe.mover(dt)
    local d = B.d
    local mov = d.mov
    if B.estado then return end
    if mov == "fijo" then
        B.x = B.hx; B.y = B.hy + floor(sin(B.t * 1.5) * 1.5)
    elseif mov == "flota" then
        B.x = clamp(B.hx + sin(B.t * 0.7) * 58, B.ax + 2, B.ax + W - B.w - 2); B.y = B.hy + sin(B.t * 1.6) * 10
    elseif mov == "camina" then
        if B.vx == 0 then B.vx = -38 end
        B.x = B.x + B.vx * dt * (1 + 0.3 * (B.fase - 1))
        if B.x < B.ax + 6 then B.x = B.ax + 6; B.vx = abs(B.vx) end
        if B.x + B.w > B.ax + W - 6 then B.x = B.ax + W - 6 - B.w; B.vx = -abs(B.vx) end
        B.face = ((J.x + J.w / 2) < B.x + B.w / 2) and -1 or 1
        B.y = SUELO_ARENA - B.h
    elseif mov == "serpiente" then
        B.x = B.hx + sin(B.t * 0.9) * 66; B.y = B.hy + sin(B.t * 1.7) * 36
    else
        B.x = B.hx; B.y = B.hy + sin(B.t) * 8
    end
end

function Jefe.estado(dt)
    B.et = (B.et or 0) + dt
    local e = B.estado
    if e == "rayo" then
        if B.et > 1.4 then B.estado = nil
        elseif B.et > 0.9 then
            if not J.muerto and abs((J.y + J.h / 2) - B.rayoY) < 6 then Jug.danar() end
        end
        -- B.x = B.hx; B.y = B.hy + sin(B.t) * 3   (antes: el que flota tambien brincaba al centro)
        if B.d.mov ~= "flota" then B.x = B.hx; B.y = B.hy + sin(B.t) * 3 end
    elseif e == "embiste" then
        if B.et < 0.6 then
            B.x = B.x + sin(B.et * 60) * 0.8
        else
            B.x = B.x + B.face * 170 * dt
            if B.x < B.ax + 4 or B.x + B.w > B.ax + W - 4 then
                B.x = clamp(B.x, B.ax + 4, B.ax + W - 4 - B.w)
                B.estado = nil; G.temblor = 0.3; sonar(SFX.boom)
                B.vx = -B.face * 38
            end
        end
    elseif e == "salto" then
        B.vy = B.vy + 600 * dt
        B.y = B.y + B.vy * dt
        B.x = clamp(B.x + B.vx * dt, B.ax + 6, B.ax + W - 6 - B.w)
        if B.y + B.h >= SUELO_ARENA and B.vy > 0 then
            B.y = SUELO_ARENA - B.h; B.estado = nil; B.vx = -38
            ondas(B.x + B.w / 2)
        end
    elseif e == "aplasta" then
        local px = J.x + J.w / 2
        if B.et < 0.9 then
            B.x = B.x + clamp(px - (B.x + B.w / 2), -120 * dt, 120 * dt)
            B.y = B.y + (14 - B.y) * min(1, dt * 4)
        elseif B.et < 1.2 then
            B.x = B.x + sin(B.et * 70) * 0.6
        elseif not B.aplastado then
            B.vy = (B.vy or 0) + 900 * dt
            B.y = B.y + B.vy * dt
            if B.y + B.h >= SUELO_ARENA then B.y = SUELO_ARENA - B.h; B.aplastado = B.et; B.vy = 0; ondas(B.x + B.w / 2) end
        elseif B.et - B.aplastado > 0.6 then
            B.y = B.y - 70 * dt
            if B.y <= B.hy then B.estado = nil; B.aplastado = nil; B.vy = 0; B.hx = clamp(B.x, B.ax + 2, B.ax + W - B.w - 2) - sin(B.t * 0.7) * 58 end
        end
    else
        B.estado = nil
    end
end

function Jefe.danar(dmg)
    if B.entrando > 0 or B.inv > 0 or B.muriendo then return end
    B.hp = B.hp - dmg
    B.flash = 0.06
    G.danoJefe = (G.danoJefe or 0) + dmg
    if B.hp > 0 then return end
    local fases = B.d.fases
    if B.fase < #fases then
        B.fase = B.fase + 1
        local f = fases[B.fase]
        B.hp = f.hp * B.mult; B.hpMax = B.hp
        B.inv = 1.3; B.cd = 1.6; B.estado = nil; B.aplastado = nil; B.ai = 0
        B.nOrbes = f.orbes or 0
        B.fasesVistas[B.fase] = true
        B.etiqueta = B.d.nombre .. "  " .. B.fase .. "/" .. #fases
        local cx, cy = Jefe.centro()
        explosion(cx, cy, 30, true)
        G.temblor = 0.5
        sonar(SFX.fase)
        popup(cx - 12, cy - 20, "FASE " .. B.fase .. "!", C.naranja)
        if LV.jefe == 2 or LV.jefe == 3 then B.y = min(B.y, B.hy) end
    else
        B.muriendo = true; B.muerteT = 2.4
        vaciar(BALE)
        for i = 1, ENE.n do if ENE[i].on and ENE[i].minion then Ene.morir(ENE[i], false) end end
        G.puntos = G.puntos + 5000
        sonar(SFX.boomG)
        local cx, cy = Jefe.centro()
        for k = 1, 12 do Item.crear("moneda", cx + (rnd() - 0.5) * 30, cy) end
    end
end

function Jefe.actualizar(dt)
    if not B.on then return end
    B.t = B.t + dt
    if B.entrando > 0 then
        B.entrando = B.entrando - dt
        local k = 1 - max(0, B.entrando) / 2.2
        k = 1 - (1 - k) * (1 - k)
        B.x = B.sx + (B.hx - B.sx) * k
        B.y = B.sy + (B.hy - B.sy) * k
        if B.entrando <= 0 then B.t = 0 end
        Jefe.historia()
        return
    end
    if B.muriendo then
        B.muerteT = B.muerteT - dt
        if floor(B.muerteT * 12) ~= floor((B.muerteT + dt) * 12) then
            local x, y, w, h = Jefe.caja()
            explosion(x + rnd() * w, y + rnd() * h, 8, rnd() < 0.3)
            sonar(SFX.boom)
            G.temblor = 0.2
        end
        if B.muerteT <= 0 then
            local cx, cy = Jefe.centro()
            explosion(cx, cy, 40, true)
            B.on = false
            Flujo.victoria()
        end
        return
    end
    B.inv = max(0, B.inv - dt)
    B.flash = max(0, B.flash - dt)
    Jefe.mover(dt)
    if B.estado then
        Jefe.estado(dt)
    else
        B.cd = B.cd - dt
        if B.cd <= 0 then
            local f = B.d.fases[B.fase]
            B.ai = B.ai + 1
            Jefe.atacar(f.ataques[(B.ai - 1) % #f.ataques + 1])
            B.cd = f.cd / dif().fuego * ((save.dif == 1) and 1.25 or 1)
        end
    end
    Jefe.historia()
    -- orbes del nucleo (y del golem de cristal)
    -- if LV.jefe == 6 then   (antes)
    if B.d.orbita then
        local cx, cy = Jefe.centro()
        for k = 1, B.nOrbes do
            local a = B.t * 1.6 + k * 2 * PI / B.nOrbes
            B.orbes[k].x, B.orbes[k].y = cx + cos(a) * 30, cy + sin(a) * 30
            if not J.muerto and choca(B.orbes[k].x - 4, B.orbes[k].y - 4, 8, 8, J.x, J.y, J.w, J.h) then Jug.danar() end
        end
    end
    -- tocar al jefe lastima
    local x, y, w, h = Jefe.caja()
    if not J.muerto and choca(x + 2, y + 2, w - 4, h - 4, J.x + 1, J.y + 2, J.w - 2, J.h - 3) then Jug.danar() end
end

function Jefe.historia()
    if LV.jefe ~= 5 then return end
    B.hi = B.hi % 64 + 1
    B.hist[B.hi].x, B.hist[B.hi].y = B.x, B.y
end

-- =====================================================================
-- FLUJO DEL JUEGO
-- =====================================================================
local function aviso(txt, col, t) G.aviso = {txt = txt, col = col or C.amarillo, t = t or 2} end

function Flujo.cargarNivel(et, semilla, ronda, check)
    G.semilla, G.etActual = semilla, et
    LV = et.vertical and Nivel.generarV(et, semilla, ronda) or Nivel.generarH(et, semilla, ronda)
    LV.et, LV.jefe, LV.tema = et, et.jefe, et.tema
    Nivel.construirLotes()
    ART.crearFondo(et.tema)
    vaciar(BAL); vaciar(BALE); vaciar(PART); vaciar(EXPL); vaciar(ITEMS); vaciar(ENE); vaciar(POPS)
    B.on = false
    G.jefeHecho, G.alerta, G.libre, G.aviso = false, 0, nil, nil
    G.vistos, G.lavaT = {}, 3
    CHISPA.t = 0
    G.combo, G.comboT = 0, 0   -- (2.0)
    V2.dron.t = 0
    if save.dron > 0 then V2.dron.t = 25 end   -- (2.0) DRON AMIGO comprado: te acompana al empezar
    G.scroll = LV.moto and 50 or 0
    G.ambT = 8
    cam.fija = false
    local x, y = LV.inicioX, LV.inicioY
    if check and LV.checks[check] then
        for i = 1, check do LV.checks[i].on = true end
        local ck = LV.checks[check]
        x, y = ck.x, ck.y - 15
    end
    G.checkpoint = check
    Jug.reiniciar()
    J.x, J.y = x, y
    J.seguroX, J.seguroY = x, y
    V2.dron.x, V2.dron.y = x, y - 10   -- (2.0)
    if LV.vertical then
        cam.x = 0; cam.y = clamp(J.y - 110, 0, LV.h * TS - H)
    else
        cam.y = 0; cam.x = clamp(J.x - 60, 0, LV.arenaX)
        if LV.moto then cam.x = clamp(J.x - 50, 0, LV.arenaX) end
    end
    cam.minX = cam.x
    -- saltar los enemigos que quedaron atras
    LV.si = 1
    local sp = LV.spawns
    if LV.vertical then
        while sp[LV.si] and sp[LV.si].y > cam.y + H + 10 do LV.si = LV.si + 1 end
    else
        while sp[LV.si] and sp[LV.si].x + 16 < cam.x do LV.si = LV.si + 1 end
    end
    G.estado = "intro"
    G.introT = 2.2
    tocarMusica("accion")
end

local function reiniciarStats()
    G.puntos, G.monedas, G.rescates, G.vidasPerdidas, G.bajas, G.tiempo = 0, 0, 0, 0, 0, 0
    G.contUsados = 0
    G.rescatadas = {}
end

function Flujo.empezarEtapa(i)
    G.modo, G.etapa, G.ronda = "historia", i, 1
    save.jugadas = save.jugadas + 1
    Jug.nuevaPartida()
    reiniciarStats()
    Flujo.cargarNivel(ETAPAS[i], 1000 + i * 37, 1)
end

local ARCADE_TEMAS = {1, 2, 3, 4, 6, 8, 7}
local ARCADE_TEMAS2 = {1, 2, 3, 4, 6, 8, 7, 9, 10, 12}   -- con la zona 2 abierta
function Flujo.rondaArcade()
    --[[ (antes)
    local base = ETAPAS[ARCADE_TEMAS[(G.ronda - 1) % #ARCADE_TEMAS + 1] ]
    local et = {nombre = "ARCADE RONDA " .. G.ronda, sub = base.nombre, tema = base.tema, jefe = (G.ronda - 1) % 8 + 1,
        largo = 120, ene = base.ene, caps = base.caps, moto = base.moto}
    ]]
    local z2 = save.desbloq > FIN_ZONA1
    local lista = z2 and ARCADE_TEMAS2 or ARCADE_TEMAS
    local base = ETAPAS[lista[(G.ronda - 1) % #lista + 1]]
    local et = {nombre = "ARCADE RONDA " .. G.ronda, sub = base.nombre, tema = base.tema, jefe = (G.ronda - 1) % (z2 and #JEFES or 8) + 1,
        largo = 120, ene = base.ene, caps = base.caps, moto = base.moto, grav = base.grav, salto = base.salto, amb = base.amb, lava = base.lava}
    G.rescates, G.rescatadas = 0, {}
    Flujo.cargarNivel(et, 5000 + G.ronda * 131 + floor(rnd() * 900), G.ronda)
end

function Flujo.empezarArcade()
    G.modo, G.ronda, G.etapa = "arcade", 1, 0
    Jug.nuevaPartida()
    reiniciarStats()
    Flujo.rondaArcade()
end

function Flujo.reaparecer()
    if J.vidas < 0 then
        if G.modo == "arcade" then Flujo.finJuego(); return end
        G.estado = "continuar"
        G.contT = 9.99
        tocarMusica(nil)
        return
    end
    Jug.ponerEnSeguro()
    J.hp, J.escudo, J.inv, J.muerto, J.vy = J.hpMax, save.escudo, 2.5, false, 0
    J.agach, J.h = false, 15
end

function Flujo.continuar()
    if G.contUsados >= dif().cont then Flujo.finJuego(); return end
    G.contUsados = G.contUsados + 1
    J.vidas = dif().vidas + save.vidas
    G.puntos = floor(G.puntos / 2)
    local rescates = G.rescates
    Flujo.cargarNivel(G.etActual, G.semilla, G.ronda, G.checkpoint)
    G.rescates = rescates
end

function Flujo.finJuego()
    G.estado = "fin"
    G.finT = 0
    if G.modo == "arcade" then
        G.nuevoRecord = G.puntos > save.arcadeRec
        save.arcadeRec = max(save.arcadeRec, G.puntos)
        save.arcadeRonda = max(save.arcadeRonda, G.ronda)
    end
    guardar()
    tocarMusica("titulo")
end

function Flujo.victoria()
    G.estado = "victoria"
    G.victT = 2.6
    G.ambT = 999
    sonar(SFX.victoria)
    if MUS.actual then MUS.actual:stop(); MUS.actual, MUS.nombre = nil, nil end
end

function Flujo.trasVictoria()
    if G.modo == "arcade" then
        G.ronda = G.ronda + 1
        J.vidas = J.vidas + 1
        save.arcadeRonda = max(save.arcadeRonda, G.ronda)
        guardar()
        Flujo.rondaArcade()
        return
    end
    local i = G.etapa
    local e = save.estrellas[i]
    G.nuevas = {not e[1], (G.vidasPerdidas <= 1) and not e[2], (G.rescates >= 3) and not e[3]}
    G.logro = {true, G.vidasPerdidas <= 1, G.rescates >= 3}
    for k = 1, 3 do if G.logro[k] then e[k] = true end end
    G.nuevoRecord = G.puntos > (save.records[i] or 0)
    save.records[i] = max(save.records[i] or 0, G.puntos)
    -- G.verFinal = (i == NETAPAS and not save.ganado)   (antes)
    -- if i == NETAPAS then save.ganado = true end      (antes)
    G.verFinal = (i == FIN_ZONA1 and not save.ganado) or (i == NETAPAS and not save.ganado2)
    G.finalZona = (i == NETAPAS) and 2 or 1
    if i == FIN_ZONA1 then save.ganado = true end
    if i == NETAPAS then save.ganado2 = true end
    save.desbloq = max(save.desbloq, min(NETAPAS, i + 1))
    G.mapaSel = min(NETAPAS, i + 1)
    guardar()
    G.estado = "resultados"
    G.resT = 0
    tocarMusica("titulo")
end

function Flujo.salir()
    guardar()
    love.event.quit()
end

function Flujo.camara(dt)
    if LV.vertical then
        cam.x = 0
        if B.on or G.jefeHecho then cam.y = max(0, cam.y - 140 * dt)
        else
            local obj = clamp(J.y - 110, 0, LV.h * TS - H)
            cam.y = cam.y + (obj - cam.y) * min(1, dt * 6)
        end
    else
        cam.y = 0
        if cam.fija then
            cam.x = cam.x + clamp(LV.arenaX - cam.x, -160 * dt, 160 * dt)
        elseif LV.moto then
            cam.x = min(LV.arenaX, cam.x + G.scroll * dt)
            if J.x > cam.x + 130 then cam.x = min(LV.arenaX, cam.x + 30 * dt) end
        else
            local obj = J.x - 80
            if obj > cam.x then cam.x = min(obj, LV.arenaX) end
        end
    end
end

function Flujo.revisar()
    -- puntos de control
    for i = 1, #LV.checks do
        local ck = LV.checks[i]
        if not ck.on and not J.muerto then
            local paso = LV.vertical and (J.y + J.h <= ck.y + 2) or (J.x >= ck.x)
            if paso then
                ck.on = true
                G.checkpoint = i
                J.seguroX, J.seguroY = ck.x, ck.y - 15
                sonar(SFX.control)
                popup(ck.x - 20, ck.y - 30, "PUNTO DE CONTROL", C.verde)
            end
        end
    end
    -- llegar a la arena del jefe
    if not B.on and not G.jefeHecho and not J.muerto then
        local llega
        if LV.vertical then llega = J.y + J.h < SUELO_ARENA + 1 and J.y < 150
        elseif LV.moto then llega = cam.x >= LV.arenaX - 0.5
        else llega = J.x > LV.arenaX + 24 end
        if llega then
            G.jefeHecho = true
            cam.fija = true
            Jefe.iniciar()
        end
    end
end

local function efectos(dt)
    for i = 1, PART.n do
        local p = PART[i]
        if p.on then
            p.vida = p.vida - dt
            if p.vida <= 0 then p.on = false
            else p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt; p.vy = p.vy + p.grav * dt end
        end
    end
    for i = 1, EXPL.n do local e = EXPL[i]; if e.on then e.t = e.t + dt; if e.t > 0.36 then e.on = false end end end
    CHISPA.t = max(0, CHISPA.t - dt)
    for i = 1, POPS.n do local p = POPS[i]; if p.on then p.t = p.t - dt; p.y = p.y - 14 * dt; if p.t <= 0 then p.on = false end end end
    if G.aviso then G.aviso.t = G.aviso.t - dt; if G.aviso.t <= 0 then G.aviso = nil end end
    if G.libre then G.libre.t = G.libre.t - dt; G.libre.y = G.libre.y - 30 * dt; if G.libre.t <= 0 then G.libre = nil end end
    G.temblor = max(0, G.temblor - dt)
    G.alerta = max(0, (G.alerta or 0) - dt)
    -- clima
    if LV then
        local t = LV.tema
        for i = 1, #CLIMA do
            local s = CLIMA[i]
            if t == 4 then s.y = s.y + 16 * s.v * dt; s.x = s.x - 8 * dt + sin(tiempo + i) * 6 * dt
            elseif t == 7 then s.x = s.x - 70 * s.v * dt; s.y = s.y + 6 * dt
            -- elseif t == 2 or t == 8 then s.y = s.y - 10 * s.v * dt   (antes)
            elseif t == 2 or t == 8 or t == 9 then s.y = s.y - 10 * s.v * dt
            elseif t == 12 then s.y = s.y + 110 * s.v * dt; s.x = s.x - 30 * dt   -- lluvia de la fortaleza
            else s.y = s.y + 5 * s.v * dt end
            if s.y > H then s.y = s.y - H elseif s.y < 0 then s.y = s.y + H end
            if s.x < 0 then s.x = s.x + W elseif s.x > W then s.x = s.x - W end
        end
    end
end

-- =====================================================================
-- (2.0) ACTUALIZACION 2.0: DRON AMIGO y COMBO
-- =====================================================================
V2.dron = {t = 0, x = 0, y = 0, cd = 0}
V2.ARMA_DRON = {id = "blaster", vida = 0.8, dmg = 1, spr = "b_blaster"}
function V2.llamarDron(seg)
    local d = V2.dron
    if d.t <= 0 then d.x, d.y = J.x + J.w / 2, J.y - 10 end
    d.t = max(d.t, seg)
    d.cd = 0.5
end
function V2.actualizarDron(dt)
    local d = V2.dron
    if d.t <= 0 then return end
    d.t = d.t - dt
    -- vuela detras y arriba de MAXI
    local tx, ty = J.x + J.w / 2 - J.face * 12, J.y - 10 + sin(tiempo * 4) * 2
    local k = min(1, dt * 6)
    d.x, d.y = d.x + (tx - d.x) * k, d.y + (ty - d.y) * k
    if J.muerto then return end
    d.cd = d.cd - dt
    if d.cd > 0 then return end
    -- dispara al enemigo mas cercano que este en la pantalla
    local mejor, md = nil, 120 * 120
    for i = 1, ENE.n do
        local e = ENE[i]
        if e.on and not e.oculto and not e.d.inofensivo and enPantalla(e) then
            local dx, dy = e.x + e.w / 2 - d.x, e.y + e.h / 2 - d.y
            local dd = dx * dx + dy * dy
            if dd < md then md = dd; mejor = e end
        end
    end
    local bx, by
    if mejor then bx, by = mejor.x + mejor.w / 2, mejor.y + mejor.h / 2
    elseif B.on and B.entrando <= 0 and not B.muriendo then bx, by = Jefe.centro() end
    if not bx then d.cd = 0.15; return end
    local dx, dy = bx - d.x, by - d.y
    local l = sqrt(dx * dx + dy * dy)
    if l < 1 or l > 170 then d.cd = 0.15; return end
    Jug.bala(d.x, d.y, dx / l * 230, dy / l * 230, V2.ARMA_DRON)
    d.cd = 0.45
end
function V2.dibujarDron()
    local d = V2.dron
    if d.t <= 0 or J.muerto then return end
    if d.t < 3 and floor(d.t * 8) % 2 == 0 then return end   -- parpadea cuando ya se va
    local x, y = floor(d.x) - 3, floor(d.y) - 3
    lg.setColor(1, 1, 1)
    spr("dron_amigo", x, y)
    color((floor(tiempo * 20) % 2 == 0) and C.blanco or C.gris)   -- la helice gira
    rect(x + ((floor(tiempo * 20) % 2 == 0) and 0 or 2), y - 1, 3, 1)
    rect(x + ((floor(tiempo * 20) % 2 == 0) and 4 or 2), y - 1, 3, 1)
    lg.setColor(1, 1, 1)
end

-- COMBO: los enemigos que tumbas seguidos (sin pasar 2.2 seg) dan puntos extra; cada 5, monedas
function V2.sumarCombo(e)
    if (G.comboT or 0) > 0 then G.combo = (G.combo or 0) + 1 else G.combo = 1 end
    G.comboT = 2.2
    if G.combo >= 2 then G.puntos = G.puntos + floor(e.d.pts * min(G.combo - 1, 9) * 0.1) end
    if G.combo % 5 == 0 then
        local m = min(6, G.combo / 5 + 1)
        save.monedas = save.monedas + m; save.totalMonedas = save.totalMonedas + m; G.monedas = G.monedas + m
        popup(e.x - 10, e.y - 14, "COMBO X" .. G.combo .. "! +" .. m, C.naranja)
        sonar(SFX.moneda)
    end
end
V2.hud = {c = -1, s = ""}
function V2.dibujarCombo()
    if (G.combo or 0) < 2 or (G.comboT or 0) <= 0 then return end
    if V2.hud.c ~= G.combo then V2.hud.c = G.combo; V2.hud.s = "COMBO X" .. G.combo end
    local col = (G.combo >= 10) and ARCOIRIS[floor(tiempo * 10) % 6 + 1] or ((G.combo >= 5) and C.naranja or C.amarillo)
    textoSombra(V2.hud.s, 2, 26, col)
    color(col, 0.8); rect(2, 33, floor(30 * G.comboT / 2.2), 1)
end

function Flujo.actualizarJuego(dt)
    CUADRO = CUADRO + 1
    G.tiempo = G.tiempo + dt
    if G.bloqueo then G.bloqueo = max(0, G.bloqueo - dt) end
    Jug.actualizar(dt)
    V2.actualizarDron(dt)   -- (2.0)
    if (G.comboT or 0) > 0 then G.comboT = G.comboT - dt end   -- (2.0) el combo se acaba solo
    Flujo.camara(dt)
    Ene.actualizar(dt)
    V3.actualizar(dt)   -- (3.0) DOOMSDAY, misiles de juguete, LLUVIA DE MONEDAS y escenas de cine
    Jefe.actualizar(dt)
    Jug.actualizarBalas(dt)
    Ene.actualizarBalas(dt)
    Item.actualizar(dt)
    if G.estado == "juego" then Flujo.revisar() end
    efectos(dt)
end

-- =====================================================================
-- MENUS
-- =====================================================================
local TITULO_OPS = {"JUGAR", "ARCADE", "DIFICULTAD", "GARAJE", "SONIDO", "MUSICA", "CONTROLES", "SALIR"}
local PAUSA_OPS = {"SEGUIR", "SONIDO", "MUSICA", "SALIR"}
local TIENDA = {
    {id = "corazon", nombre = "CORAZON EXTRA", desc = "+1 CORAZON EN CADA VIDA", max = 3, precios = {60, 120, 200}},
    {id = "escudo", nombre = "ESCUDO", desc = "AGUANTA UN GOLPE MAS", max = 3, precios = {50, 100, 180}},
    {id = "vidas", nombre = "VIDA EXTRA", desc = "+1 VIDA EN CADA MISION", max = 3, precios = {80, 150, 250}},
    {id = "iman", nombre = "IMAN", desc = "JALA LAS MONEDAS CERCANAS", max = 2, precios = {70, 160}},
    {id = "turbo", nombre = "TURBO SIEMPRE", desc = "DISPARA MAS RAPIDO SIEMPRE", max = 1, precios = {220}},
    {id = "botas", nombre = "BOTAS COHETE", desc = "SALTA OTRA VEZ EN EL AIRE", max = 1, precios = {180}},   -- (2.0)
    {id = "dron", nombre = "DRON AMIGO", desc = "UN DRON TE AYUDA AL EMPEZAR", max = 1, precios = {250}},   -- (2.0)
    {arma = 1, nombre = "BLASTER", desc = "EL ARMA DE SIEMPRE", precio = 0},
    {arma = 2, nombre = "ABANICO", desc = "EMPIEZA CON 5 BALAS EN ABANICO", precio = 100},
    {arma = 3, nombre = "RAYO", desc = "EMPIEZA CON EL RAYO QUE ATRAVIESA", precio = 140},
    {arma = 4, nombre = "BUSCADOR", desc = "EMPIEZA CON BALAS QUE PERSIGUEN", precio = 120},
    {arma = 5, nombre = "LLAMA", desc = "EMPIEZA CON FUEGO DE CERCA", precio = 120},
    -- armas nuevas: se pueden comprar al avanzar en el mapa (abre = mision que hay que tener abierta)
    {arma = 6, nombre = "ONDA", desc = "EMPIEZA CON LA ONDA QUE ATRAVIESA", precio = 160, abre = 3},
    {arma = 7, nombre = "GRANADA", desc = "EMPIEZA CON GRANADAS QUE EXPLOTAN", precio = 180, abre = 5},
    {arma = 8, nombre = "SIERRA", desc = "EMPIEZA CON LA SIERRA QUE REGRESA", precio = 200, abre = 7},
    {arma = 9, nombre = "CHISPA", desc = "EMPIEZA CON LA CHISPA ELECTRICA", precio = 240, abre = 9},
}
-- local MAPA_POS = {{24, 126}, {60, 108}, {36, 74}, {76, 52}, {114, 76}, {150, 42}, {172, 92}, {134, 124}}   (antes)
local MAPA_POS = {{24, 126}, {60, 108}, {36, 74}, {76, 52}, {114, 76}, {150, 42}, {172, 92}, {134, 124},
    {30, 118}, {78, 70}, {126, 108}, {168, 56}}   -- zona 2
local ESTADOS_MENU = {titulo = true, mapa = true, garaje = true, pausa = true, controles = true, resultados = true,
    continuar = true, fin = true, final = true}

local function nivelTienda(it)
    if it.id == "turbo" then return save.turbo and 1 or 0 end
    return save[it.id]
end

function Menu.abrirGaraje(volver)
    G.estado = "garaje"
    G.gsel = G.gsel or 1
    G.garajeVolver = volver
    G.aviso = nil
end
function Menu.abrirMapa()
    G.estado = "mapa"
    G.mapaSel = clamp(G.mapaSel or save.desbloq, 1, save.desbloq)
    G.aviso = nil
    if MUS.nombre ~= "titulo" then tocarMusica("titulo") end
end
function Menu.abrirTitulo()
    G.estado = "titulo"
    G.aviso = nil
    ART.crearFondo(3)
    if MUS.nombre ~= "titulo" then tocarMusica("titulo") end
end

function Menu.comprar()
    local it = TIENDA[G.gsel]
    if it.abre and save.desbloq < it.abre then
        sonar(SFX.no)
        aviso("PRIMERO VENCE LA MISION " .. (it.abre - 1) .. "!", C.naranja)
        return
    end
    if it.arma then
        if save.armasC[it.arma] then
            save.armaIni = it.arma
            sonar(SFX.menu)
            aviso(it.nombre .. " EQUIPADA", C.verde)
        elseif save.monedas >= it.precio then
            save.monedas = save.monedas - it.precio
            save.armasC[it.arma] = true
            save.armaIni = it.arma
            sonar(SFX.compra)
            aviso("COMPRASTE " .. it.nombre .. "!", C.verde)
        else
            sonar(SFX.no)
            aviso("TE FALTAN " .. (it.precio - save.monedas) .. " MONEDAS", C.rojo)
        end
    else
        local n = nivelTienda(it)
        if n >= it.max then sonar(SFX.no); aviso("YA ESTA AL MAXIMO", C.naranja); return end
        local precio = it.precios[n + 1]
        if save.monedas >= precio then
            save.monedas = save.monedas - precio
            if it.id == "turbo" then save.turbo = true else save[it.id] = n + 1 end
            sonar(SFX.compra)
            aviso("COMPRASTE " .. it.nombre .. "!", C.verde)
        else
            sonar(SFX.no)
            aviso("TE FALTAN " .. (precio - save.monedas) .. " MONEDAS", C.rojo)
        end
    end
    guardar()
end

function Menu.tituloAceptar()
    local op = TITULO_OPS[G.sel]
    sonar(SFX.menu)
    if op == "JUGAR" then Menu.abrirMapa()
    elseif op == "ARCADE" then
        if arcadeAbierto() then Flujo.empezarArcade() else sonar(SFX.no); aviso("SE ABRE AL VENCER LA MISION 4", C.naranja) end
    elseif op == "DIFICULTAD" then save.dif = save.dif % 3 + 1; guardar()
    elseif op == "GARAJE" then Menu.abrirGaraje("titulo")
    elseif op == "SONIDO" then save.sonido = not save.sonido; guardar()
    elseif op == "MUSICA" then save.musica = not save.musica; guardar(); tocarMusica(MUS.pedida or "titulo")
    elseif op == "CONTROLES" then G.estado = "controles"
    elseif op == "LOGROS" then G.LG.pantalla()   -- (logros) la pantalla de LOGROS
    elseif op == "FORJA" then G.V4.FJ.pantalla()   -- (4.0) LA FORJA
    elseif op == "SALIR" then Flujo.salir() end
end

function Menu.dir(d)
    local e = G.estado
    local mas = (d == "abajo" or d == "der") and 1 or -1
    if e == "titulo" then
        if d == "arriba" or d == "abajo" then G.sel = (G.sel + mas - 1) % #TITULO_OPS + 1; sonar(SFX.menu)
        elseif TITULO_OPS[G.sel] == "DIFICULTAD" then save.dif = (save.dif + mas - 1) % 3 + 1; sonar(SFX.menu); guardar() end
    elseif e == "mapa" then
        local n = clamp(G.mapaSel + mas, 1, save.desbloq)
        if n ~= G.mapaSel then G.mapaSel = n; sonar(SFX.menu) end
    elseif e == "garaje" then
        if d == "arriba" or d == "abajo" then G.gsel = (G.gsel + mas - 1) % #TIENDA + 1; sonar(SFX.menu) end
    elseif e == "pausa" then
        if d == "arriba" or d == "abajo" then G.psel = (G.psel + mas - 1) % #PAUSA_OPS + 1; sonar(SFX.menu) end
    end
end

function Menu.boton(id)
    local e = G.estado
    if e == "juego" then
        if id == "start" then G.estado = "pausa"; G.psel = 1; sonar(SFX.menu)
        elseif id == "x" then Jug.cambiarArma(1) end
        return
    elseif e == "intro" then
        if id == "start" then G.introT = min(G.introT, 0.3) end
        return
    elseif e == "victoria" or e == "portada" then
        return
    end
    local acepta = (id == "a" or id == "start")
    local atras = (id == "b" or id == "back")
    if e == "titulo" then
        if acepta then Menu.tituloAceptar() end
    elseif e == "controles" then
        if acepta or atras then G.estado = "titulo"; sonar(SFX.menu) end
    elseif e == "mapa" then
        if acepta then sonar(SFX.menu); Flujo.empezarEtapa(G.mapaSel)
        elseif atras then sonar(SFX.menu); Menu.abrirTitulo()
        elseif id == "x" then sonar(SFX.menu); Menu.abrirGaraje("mapa") end
    elseif e == "garaje" then
        if id == "a" then Menu.comprar()
        elseif id == "x" then sonar(SFX.menu); G.V4.FJ.pantalla()   -- (4.0) X en el GARAJE abre la FORJA
        elseif atras or id == "start" then
            sonar(SFX.menu); guardar()
            if G.garajeVolver == "titulo" then Menu.abrirTitulo() else Menu.abrirMapa() end
        end
    elseif e == "pausa" then
        if id == "start" or atras then G.estado = "juego"; J.prevSalto = true; sonar(SFX.menu)
        elseif id == "a" then
            local op = PAUSA_OPS[G.psel]
            sonar(SFX.menu)
            if op == "SEGUIR" then G.estado = "juego"; J.prevSalto = true
            elseif op == "SONIDO" then save.sonido = not save.sonido
            elseif op == "MUSICA" then save.musica = not save.musica; tocarMusica(MUS.pedida or "accion")
            elseif op == "LOGROS" then G.LG.pantalla()   -- (logros) la pantalla de LOGROS
            elseif op == "FORJA" then G.V4.FJ.pantalla()   -- (4.0) LA FORJA
            else
                guardar()
                if G.modo == "arcade" then Flujo.finJuego() else Menu.abrirMapa() end
            end
        end
    elseif e == "resultados" then
        if acepta and G.resT > 1.2 then
            sonar(SFX.menu)
            if G.verFinal then G.estado = "final"; G.finT = 0 else Menu.abrirGaraje("mapa") end
        end
    elseif e == "final" then
        if acepta and G.finT > 1 then sonar(SFX.menu); Menu.abrirGaraje("mapa") end
    elseif e == "continuar" then
        if acepta then sonar(SFX.menu); Flujo.continuar()
        elseif atras then Flujo.finJuego() end
    elseif e == "fin" then
        if acepta and G.finT > 0.8 then
            sonar(SFX.menu)
            if G.modo == "arcade" then Menu.abrirTitulo() else Menu.abrirMapa() end
        end
    end
end

-- =====================================================================
-- ENTRADA: control y teclado (cada boton llega dos veces en la consola)
-- =====================================================================
IN.js = {}
function IN.actualizarMandos() IN.js = love.joystick.getJoysticks() end
local function padAbajo(b)
    local js = IN.js
    for i = 1, #js do local j = js[i]; if j:isGamepad() and j:isGamepadDown(b) then return true end end
    return false
end
local function palanca(eje, s)
    local js = IN.js
    for i = 1, #js do local j = js[i]; if j:isGamepad() and j:getGamepadAxis(eje) * s > 0.5 then return true end end
    return false
end
-- continuo: lee el teclado Y el control (los dos llegan en la consola)
function IN.boton(n)
    if G.forzar then return G.forzar[n] == true end
    local kb = love.keyboard.isDown
    if n == "izq" then return kb("left", "a") or padAbajo("dpleft") or palanca("leftx", -1)
    elseif n == "der" then return kb("right", "d") or padAbajo("dpright") or palanca("leftx", 1)
    elseif n == "arriba" then return kb("up", "w") or padAbajo("dpup") or palanca("lefty", -1)
    elseif n == "abajo" then return kb("down", "s") or padAbajo("dpdown") or palanca("lefty", 1)
    elseif n == "saltar" then return kb("z", "space", "j") or padAbajo("a")
    elseif n == "disparar" then return kb("x", "k") or padAbajo("b")
    elseif n == "l1" then return kb("q") or padAbajo("leftshoulder")
    elseif n == "r1" then return kb("e") or padAbajo("rightshoulder") end
    return false
end

-- FILTRO DE ECO: si el mismo boton llega por la otra via en menos de 0.12 s, es el eco y se ignora.
local ECO = {t = {}, via = {}}
local TECLA_BOTON = {z = "a", space = "a", j = "a", x = "b", k = "b", backspace = "b", c = "x", v = "x",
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
    if k == "f11" then love.window.setFullscreen(not love.window.getFullscreen()); return end
    local id = TECLA_BOTON[k]
    if not id then return end
    if id == "start" and love.keyboard.isDown("escape") then Flujo.salir(); return end
    if esEco(id, "tecla") then return end
    Menu.boton(id)
end

function love.gamepadpressed(js, b)
    local id = PAD_BOTON[b]
    if not id then return end
    if id == "start" and js:isGamepadDown("back") then Flujo.salir(); return end
    if esEco(id, "control") then return end
    Menu.boton(id)
end

function love.joystickadded() IN.actualizarMandos() end
function love.joystickremoved() IN.actualizarMandos() end

-- cruceta y palanca en los menus (repite si la mantienes)
local rep = {dir = nil, t = 0}
local function repetirMenus(dt)
    if not ESTADOS_MENU[G.estado] or G.forzar then rep.dir = nil; return end
    local d = nil
    if IN.boton("arriba") then d = "arriba" elseif IN.boton("abajo") then d = "abajo"
    elseif IN.boton("izq") then d = "izq" elseif IN.boton("der") then d = "der" end
    if d ~= rep.dir then
        rep.dir = d; rep.t = 0.35
        if d then Menu.dir(d) end
        return
    end
    if not d then return end
    rep.t = rep.t - dt
    if rep.t <= 0 then rep.t = 0.12; Menu.dir(d) end
end

-- =====================================================================
-- LOVE
-- =====================================================================
local function paso(dt)
    tiempo = tiempo + dt
    repetirMenus(dt)
    local e = G.estado
    if e == "juego" then
        Flujo.actualizarJuego(dt)
    elseif e == "intro" then
        G.introT = G.introT - dt
        efectos(dt)
        if G.introT <= 0 then G.estado = "juego"; J.prevSalto = true end
    elseif e == "victoria" then
        G.bloqueo = 1
        Flujo.actualizarJuego(dt)
        G.victT = G.victT - dt
        if G.victT <= 0 then G.bloqueo = 0; Flujo.trasVictoria() end
    elseif e == "continuar" then
        G.contT = G.contT - dt
        if G.contT <= 0 then Flujo.finJuego() end
    elseif e == "resultados" then
        G.resT = G.resT + dt
        efectos(dt)
    elseif e == "fin" or e == "final" then
        G.finT = G.finT + dt
    else
        if G.aviso then G.aviso.t = G.aviso.t - dt; if G.aviso.t <= 0 then G.aviso = nil end end
    end
end

function love.load()
    lg.setDefaultFilter("nearest", "nearest")
    lg.setLineStyle("rough")
    love.mouse.setVisible(false)
    canvas = lg.newCanvas(W, H)
    G.cargado = cargarGuardado()
    SFX.cargar()
    MUS.cargar()
    ART.construir()
    ART.crearFuente()
    IN.actualizarMandos()
    G.mapaSel = save.desbloq
    Menu.abrirTitulo()
    tocarMusica("titulo")
    love.resize(lg.getDimensions())
end

function love.resize(w, h)
    escala = min(w / W, h / H)
    offX = floor((w - W * escala) / 2)
    offY = floor((h - H * escala) / 2)
end

-- paso fijo de 1/60 s (maximo 4 pasos por cuadro)
function love.update(dt)
    if dt > 0.25 then dt = 0.25 end
    G.acum = G.acum + dt
    local n = 0
    while G.acum >= PASO - 1e-6 and n < 4 do
        paso(PASO)
        G.acum = G.acum - PASO
        n = n + 1
    end
    if n == 4 or G.acum < 0 then G.acum = 0 end
end

function love.quit()
    if save then guardar() end
end

-- =====================================================================
-- DIBUJO
-- =====================================================================
local function panel(x, y, w, h, borde)
    color(C.negro, 0.55); rect(x + 2, y + 2, w, h)
    color(C.panel, 0.95); rect(x, y, w, h)
    color(borde or C.azul); rect(x, y, w, 1); rect(x, y + h - 1, w, 1); rect(x, y, 1, h); rect(x + w - 1, y, 1, h)
end

function Dib.fondo()
    lg.setColor(1, 1, 1)
    local F = FONDO
    if F.vertical then
        F.qL:setViewport(0, (cam.y * 0.25) % F.fh, W, H, 256, 256)
        lg.draw(F.lejos, F.qL, 0, 0)
        F.qC:setViewport(0, (cam.y * 0.55) % F.fh, W, H, 256, 256)
        lg.draw(F.cerca, F.qC, 0, 0)
    else
        F.qL:setViewport((cam.x * 0.2) % F.fw, 0, W, H, 256, 256)
        lg.draw(F.lejos, F.qL, 0, 0)
        F.qC:setViewport((cam.x * 0.5) % F.fw, 0, W, H, 256, 256)
        lg.draw(F.cerca, F.qC, 0, 0)
    end
end

function Dib.arma(x, y)
    local f = J.face
    local sx = x + floor(J.w / 2) + ((f > 0) and 0 or -1)
    local sy = y + (J.agach and 4 or 8)
    if J.moto then sy = y + 7 end
    local ax, ay = J.ax, J.ay
    if ay == 0 then
        color(PAL.k); rect((ax > 0) and sx or sx - 8, sy - 1, 9, 3)
        color(PAL.g); rect((ax > 0) and sx + 1 or sx - 7, sy, 7, 1)
        color(PAL.s); rect((ax > 0) and sx + 7 or sx - 7, sy - 1, 1, 1)
    elseif ax == 0 then
        color(PAL.k); rect(sx - 1, (ay < 0) and sy - 8 or sy, 3, 9)
        color(PAL.g); rect(sx, (ay < 0) and sy - 7 or sy + 1, 1, 7)
    else
        lg.setColor(1, 1, 1)
        spr("arma_diag", (ax > 0) and sx - 1 or sx - 6, (ay < 0) and sy - 6 or sy - 1, ax < 0, ay > 0)
    end
    color(PAL.s); rect(sx - 1, sy - 1, 2, 2)
end

function Dib.maxi()
    if J.muerto then return end
    if J.inv > 0 and G.estado == "juego" and floor(J.inv * 16) % 2 == 0 then return end
    local x, y = floor(J.x), floor(J.y)
    local fl = J.face < 0
    local cara = ((tiempo % 3.2) < 0.12) and "maxi_parpadeo" or "maxi"
    if J.moto then
        color(C.naranja, 0.6 + 0.4 * sin(tiempo * 40)); rect(fl and x + 14 or x - 7, y + 10, 4, 2)
        lg.setColor(1, 1, 1)
        spr(cara, x + 1, y - 3, fl)
        Dib.arma(x, y)
        lg.setColor(1, 1, 1)
        spr("moto", x - 3, y + 7 + floor(sin(tiempo * 10) * 0.6), fl)
    else
        if J.agach then
            color(PAL.d); rect(x - 1, y + 6, 3, 3); rect(x + 6, y + 6, 3, 3)
            color(PAL.k); rect(x - 2, y + 9, 4, 1); rect(x + 6, y + 9, 4, 1)
            lg.setColor(1, 1, 1)
            spr(cara, x - 1, y - 4, fl)
        elseif not J.suelo then
            color(PAL.d); rect(x + 1, y + 11, 3, 2); rect(x + 5, y + 10, 3, 2)
            color(PAL.k); rect(x + 1, y + 13, 3, 1); rect(x + 5, y + 12, 3, 1)
            lg.setColor(1, 1, 1)
            spr(cara, x - 1, y - 2, fl)
        else
            local a = 0
            if abs(J.vx) > 1 then a = floor(sin(J.anim * 14) * 2 + 0.5) end
            color(PAL.d); rect(x + 1 + a, y + 11, 3, 3); rect(x + 5 - a, y + 11, 3, 3)
            color(PAL.k); rect(x + a, y + 14, 4, 1); rect(x + 5 - a, y + 14, 4, 1)
            lg.setColor(1, 1, 1)
            spr(cara, x - 1, y - 2 + ((a ~= 0 and floor(J.anim * 14) % 2 == 0) and 1 or 0), fl)
        end
        Dib.arma(x, y)
    end
    if J.escudo > 0 then
        lg.setColor(1, 1, 1, 0.7 + 0.3 * sin(tiempo * 6))
        spr("burbuja", x + J.w / 2 - 9, y + J.h / 2 - 12)
    end
end

function Dib.enemigo(e)
    local x, y = floor(e.x), floor(e.y)
    if e.flash > 0 then lg.setColor(1, 0.45, 0.45) else lg.setColor(1, 1, 1) end
    local t = e.tipo
    if V3.DIB[t] then V3.DIB[t](e, x, y); return end   -- (3.0) MINIBOT, MEGABOT y EL REY DEL FIN
    if t == "soldabot" then
        spr((abs(e.vx) > 0 and floor(e.t * 6) % 2 == 0) and "soldabot2" or "soldabot1", x - 1, y, e.face < 0)
        color(PAL.k); rect((e.face > 0) and x + 7 or x - 4, y + 7, 5, 2)
    elseif t == "rodabot" then
        sprC("rodabot", x + 5, y + 5, e.rot)
    elseif t == "dron" then
        spr((floor(e.t * 20) % 2 == 0) and "dron1" or "dron2", x, y)
    elseif t == "torreta" then
        local px, py = x + 6, y + 2
        color(PAL.k)
        if e.ax ~= 0 and e.ay ~= 0 then
            lg.setColor(1, 1, 1); spr("canon_diag", (e.ax > 0) and px or px - 6, py - 6, e.ax < 0)
        elseif e.ay < 0 then rect(px - 1, py - 8, 3, 8)
        else rect((e.ax > 0) and px or px - 8, py - 1, 9, 3) end
        if e.flash > 0 then lg.setColor(1, 0.45, 0.45) else lg.setColor(1, 1, 1) end
        spr("torreta", x, y)
    elseif t == "bicho" then
        spr((floor(e.t * 8) % 2 == 0) and "bicho1" or "bicho2", x, y - 1, e.face > 0)
    elseif t == "avispa" then
        spr((floor(e.t * 16) % 2 == 0) and "avispa1" or "avispa2", x, y, e.face > 0)
    elseif t == "mortero" then
        spr("mortero", x, y)
    elseif t == "saltarin" then
        if e.suelo then spr("saltarin2", x, y + 2) else spr("saltarin1", x, y) end
    elseif t == "huevo" then
        local k = 1 + sin(e.t * 5) * 0.06
        lg.draw(ATL, ART.q.huevo, x + 5, y + 12, 0, k, 2 - k, 5, 12)
    elseif t == "jaula" then
        spr("minimaxi", x + 4, y + 6 + ((floor(e.t * 3) % 2 == 0) and 0 or -1))
        spr("jaula", x, y)
        if floor(e.t * 2) % 2 == 0 then color(C.verde); rect(x + 3, y - 4, 1, 2); rect(x + 10, y - 4, 1, 2) end
    elseif t == "caja" then
        spr("caja", x, y)
    elseif t == "magmita" then
        spr("magmita", x, y, e.face > 0)
        color(C.amarillo, 0.5 + 0.5 * sin(e.t * 12)); rect(x + 4, y - 2, 2, 2)
    elseif t == "escudobot" then
        spr("escudobot", x - 1, y, e.face < 0)
    elseif t == "ovni" then
        spr("ovni", x - 1, y)
        local cx = x + 6
        color(ARCOIRIS[floor(e.t * 8) % 6 + 1]); rect(x + 3, y + 3, 1, 1); rect(x + 9, y + 3, 1, 1)
        if e.estado == 1 and floor(e.et * 12) % 2 == 0 then
            color(C.rojo, 0.8); rect(cx, y + e.h, 1, max(0, e.rayoY - y - e.h))
        elseif e.estado == 2 then
            color(C.verde, 0.75); rect(cx - 3, y + e.h, 7, max(0, e.rayoY - y - e.h))
            color(C.blanco); rect(cx - 1, y + e.h, 3, max(0, e.rayoY - y - e.h))
        end
    elseif t == "topo" then
        if e.estado == 0 then           -- montoncito de tierra que se mueve
            color(PAL.m); rect(x + 2, y + e.h - 3, 8, 3); rect(x + 4, y + e.h - 5, 4, 2)
            color(PAL.M); rect(x + 3, y + e.h - 2, 1, 1); rect(x + 7, y + e.h - 4, 1, 1)
        elseif e.estado == 1 then       -- va saliendo
            local k = clamp(e.et / 0.35, 0.1, 1)
            local fl = e.face < 0
            lg.draw(ATL, ART.q.topo, x + (fl and 12 or 0), y + e.h, 0, fl and -1 or 1, k, 0, 10)
            color(PAL.m); rect(x + 1, y + e.h - 2, 10, 2)
        else
            spr("topo", x, y, e.face < 0)
        end
    elseif t == "cohete" then
        spr("cohete", x - 1, y, e.face < 0)
        if e.estado == 1 and floor(e.et * 10) % 2 == 0 then
            color(C.rojo); rect(x + 5, y - 9, 2, 4); rect(x + 5, y - 4, 2, 1)
        end
    end
end

function Dib.jefe()
    if not B.on then return end
    local x, y = floor(B.x), floor(B.y)
    local id = LV.jefe
    local r, g, b, a = 1, 1, 1, 1
    if B.flash > 0 then r, g, b = 1, 0.45, 0.45
    elseif B.inv > 0 and floor(B.inv * 15) % 2 == 0 then a = 0.45 end
    if B.muriendo and floor(B.muerteT * 20) % 2 == 0 then r, g, b = 1, 0.6, 0.3 end
    lg.setColor(r, g, b, a)
    if id == 1 then
        if B.fase == 1 then
            spr("j1_rama", x - 8, y + 24 + floor(sin(B.t * 3) * 1.5))
            spr("j1_rama", x - 8, y + 40 + floor(sin(B.t * 3 + 1.5) * 1.5))
        end
        spr("j1", x, y)
        if B.fase >= 2 then
            local k = 1 + sin(B.t * 8) * 0.12
            sprC("j1_nucleo", x + 22, y + 50, 0, k, k)
        end
    elseif id == 2 then
        color(PAL.h, a); rect(x + 20, cam.y, 6, max(0, y - cam.y))
        color(PAL.k, a); rect(x + 22, cam.y, 2, max(0, y - cam.y))
        lg.setColor(r, g, b, a); spr("j2", x, y)
    elseif id == 3 then
        local rl = floor(4 + 22 * abs(sin(B.t * 22)))
        color(PAL.k, a); rect(x + 27 - rl, y, rl * 2, 2); rect(x + 25, y + 1, 4, 3)
        lg.setColor(r, g, b, a); spr("j3", x, y)
        if B.fase == 2 and floor(B.t * 10) % 3 == 0 then particula(x + 48, y + 10, -10, -20, 0.6, C.gris, 2, -10) end
    elseif id == 4 then
        spr("j4", x, y, B.face > 0)
    elseif id == 5 then
        for k = 6, 1, -1 do
            local i = (B.hi - k * 6 - 1) % 64 + 1
            local hp = B.hist[i]
            spr("j5_seg", floor(hp.x) + 4, floor(hp.y) + 4)
        end
        spr("j5", x, y, cos(B.t * 0.9) > 0)
    elseif id == 6 then
        spr("j6", x, y)
        local px, py = J.x + J.w / 2 - (x + 19), J.y + J.h / 2 - (y + 19)
        local d = max(1, sqrt(px * px + py * py))
        color(PAL.k, a); rect(x + 18 + floor(px / d * 3), y + 18 + floor(py / d * 3), 3, 3)
        lg.setColor(r, g, b, a)
        for k = 1, B.nOrbes do spr("j6_orbe", B.orbes[k].x - 5, B.orbes[k].y - 5) end
    elseif id == 7 then
        local fx = (B.face > 0) and -1 or 1
        local bx = (fx > 0) and (x + 50) or (x + 12)
        local by = y + 12
        local cola = Dib.COLA
        local w = sin(B.t * 4) * 2
        for k = 1, 4 do
            local cx = bx + cola[k * 2 - 1] * fx + w * k * 0.3
            local cy = by + cola[k * 2]
            spr("j7_cola", cx - 5, cy - 5)
        end
        local sx, sy = bx + cola[9] * fx + w * 1.5, by + cola[10]
        spr("j7_aguijon", sx - 6, sy - 6, fx < 0)
        B.colaX, B.colaY = sx - 4 * fx, sy
        spr("j7", x, y, B.face > 0)
    elseif id == 8 then
        spr("j8", x, y)
        if B.fase >= 3 then
            local k = 1 + abs(sin(B.t * 5)) * 0.2
            sprC("j8_corazon", x + 37, y + 52, 0, k, k)
        end
        color(PAL.l, 0.6 + 0.4 * sin(B.t * 6)); rect(x + 28, y + 17, 3, 2); rect(x + 44, y + 17, 3, 2)
    else                       -- jefes de la zona 2
        spr(B.d.spr, x, y, id == 9 and B.face > 0)
        if id == 9 then
            color(C.amarillo, (0.6 + 0.4 * sin(B.t * 7)) * a); rect(x + 20, y + 26, 4, 4)
        elseif id == 10 then
            color(ARCOIRIS[floor(B.t * 8) % 6 + 1], a); rect(x + 30, y + 24, 3, 2)
        elseif id == 12 then
            color(C.rojo, (0.5 + 0.5 * sin(B.t * 9)) * a); rect(x + 20, y + 10, 18, 3)
            if B.fase >= 3 then
                lg.setColor(r, g, b, a)
                local k = 1 + sin(B.t * 8) * 0.15
                sprC("j1_nucleo", x + 29, y + 35, 0, k, k)
            end
        end
        lg.setColor(r, g, b, a)
        if B.d.orbita then for k = 1, B.nOrbes do sprC(B.d.orbeSpr, B.orbes[k].x, B.orbes[k].y) end end
    end
    -- rayo del jefe
    if B.estado == "rayo" then
        if B.et < 0.9 then
            if floor(B.et * 16) % 2 == 0 then color(C.rojo, 0.8); rect(B.ax, B.rayoY, W, 1) end
        else
            color(C.cian, 0.9); rect(B.ax, B.rayoY - 4, W, 8)
            color(C.blanco); rect(B.ax, B.rayoY - 1, W, 2)
        end
    end
end
Dib.COLA = {6, -4, 9, -12, 6, -20, -2, -25, -10, -24}

function Dib.mundo()
    -- cuadros del nivel (solo los lotes que se ven)
    lg.setColor(1, 1, 1)
    local tam = LV.tamLote * TS
    if LV.vertical then
        for i = floor(cam.y / tam) + 1, floor((cam.y + H) / tam) + 1 do if LV.lotes[i] then lg.draw(LV.lotes[i]) end end
    else
        for i = floor(cam.x / tam) + 1, floor((cam.x + W) / tam) + 1 do if LV.lotes[i] then lg.draw(LV.lotes[i]) end end
    end
    -- banderas
    for i = 1, #LV.checks do
        local ck = LV.checks[i]
        if ck.x > cam.x - 12 and ck.x < cam.x + W and ck.y > cam.y - 10 and ck.y < cam.y + H + 24 then
            spr(ck.on and "bandera_on" or "bandera_off", ck.x, ck.y - 20)
        end
    end
    -- monedas del nivel
    local mf = (floor(tiempo * 6) % 3 == 0) and "moneda2" or "moneda1"
    local m = LV.monedas
    -- for i = 1, #m do   (antes: todas las monedas del nivel en cada cuadro)
    local hasta = LV.vertical and math.huge or (cam.x + W + 90)   -- (3.0) solo las de la pantalla
    for i = LV.vertical and 1 or V3.primeraMoneda(m, cam.x - 90), #m do
        local o = m[i]
        if o.x0 > hasta then break end
        if o.on and o.x > cam.x - 8 and o.x < cam.x + W and o.y > cam.y - 8 and o.y < cam.y + H then spr(mf, o.x, o.y) end
    end
    -- objetos sueltos
    for i = 1, ITEMS.n do
        local it = ITEMS[i]
        if it.on and not (it.tipo == "moneda" and it.t > 7 and floor(it.t * 10) % 2 == 0) then
            if it.tipo == "moneda" then spr(mf, it.x, it.y)
            else
                -- (antes) spr(it.spr, it.x, it.y + floor(sin(tiempo * 5 + i) * 1.5))
                if it.tipo:byte(1) == 75 then G.V4.sprCofre(it)   -- (4.0) los COFRES ("K1".."K4") no flotan y brillan
                else spr(it.spr, it.x, it.y + floor(sin(tiempo * 5 + i) * 1.5)) end
            end
        end
    end
    for i = 1, ENE.n do local e = ENE[i]; if e.on then Dib.enemigo(e) end end
    Dib.jefe()
    if J.estrella and J.estrella > 0 and not J.muerto then   -- invencible: brillo arcoiris
        color(ARCOIRIS[floor(tiempo * 12) % 6 + 1], (J.estrella < 2 and floor(tiempo * 8) % 2 == 0) and 0.15 or 0.45)
        lg.circle("fill", J.x + J.w / 2, J.y + J.h / 2, 12)
    end
    lg.setColor(1, 1, 1)
    Dib.maxi()
    if G.libre then
        lg.setColor(1, 1, 1, min(1, G.libre.t))
        spr("minimaxi", G.libre.x, G.libre.y + floor(sin(G.libre.t * 20) * 2))
    end
    -- balas
    lg.setColor(1, 1, 1)
    local llama = (floor(tiempo * 20) % 2 == 0) and "b_llama1" or "b_llama2"
    for i = 1, BAL.n do
        local b = BAL[i]
        if b.on then
            if b.arma == "rayo" then sprC("b_rayo", b.x, b.y, b.r)
            elseif b.arma == "sierra" then sprC("b_sierra", b.x, b.y, b.r)
            elseif b.arma == "llama" then local k = 0.6 + b.t * 1.6; sprC(llama, b.x, b.y, 0, k, k)
            else sprC(b.spr, b.x, b.y) end
        end
    end
    for i = 1, BALE.n do
        local b = BALE[i]
        if b.on then
            -- if b.spr == "e_onda" then ... else sprC(b.spr, b.x, b.y) end   (antes)
            if b.spr == "e_onda" then spr("e_onda", b.x - 5, b.y - 3, b.vx < 0)
            elseif b.spr == "e_misil" then sprC("e_misil", b.x, b.y, atan2(b.vy, b.vx) + PI)
            else sprC(b.spr, b.x, b.y) end
        end
    end
    -- rayo de la CHISPA (zigzag)
    if CHISPA.t > 0 then
        for k = 1, CHISPA.n - 1 do
            local x1, y1, x2, y2 = CHISPA.x[k], CHISPA.y[k], CHISPA.x[k + 1], CHISPA.y[k + 1]
            local mx = (x1 + x2) / 2 + sin(tiempo * 90 + k) * 5
            local my = (y1 + y2) / 2 + cos(tiempo * 70 + k) * 5
            color(C.cian); lg.line(x1, y1, mx, my, x2, y2)
            color(C.blanco); lg.line(x1, y1 + 1, mx + 1, my, x2, y2 + 1)
        end
        lg.setColor(1, 1, 1)
    end
    -- particulas y explosiones
    for i = 1, PART.n do
        local p = PART[i]
        if p.on then color(p.col, min(1, p.vida / p.max * 2)); rect(floor(p.x), floor(p.y), p.tam, p.tam) end
    end
    lg.setColor(1, 1, 1)
    for i = 1, EXPL.n do
        local e = EXPL[i]
        if e.on then sprC((e.t < 0.12) and "expl1" or ((e.t < 0.24) and "expl2" or "expl3"), e.x, e.y, 0, e.esc, e.esc) end
    end
end

function Dib.clima()
    local t = LV.tema
    if t == 4 then color(C.blanco, 0.85)
    elseif t == 7 then color(PAL.n, 0.5)
    elseif t == 2 then color(C.naranja, 0.7)
    elseif t == 8 then color(PAL.l, 0.5)
    elseif t == 9 then color(C.naranja, 0.8)
    elseif t == 11 then color(C.cian, 0.6)
    elseif t == 12 then color(PAL.B, 0.45)
    else return end
    for i = 1, #CLIMA do
        local s = CLIMA[i]
        if t == 7 then rect(floor(s.x), floor(s.y), 3, 1)
        elseif t == 12 then rect(floor(s.x), floor(s.y), 1, 4)
        else rect(floor(s.x), floor(s.y), 1, 1) end
    end
end

-- textos del HUD guardados (no crear cadenas cada cuadro)
local HUDC = {p = -1, ps = "", m = -1, ms = "", v = -1, vs = ""}
function Dib.hud()
    color(C.negro, 0.55); rect(0, 0, W, 11)
    lg.setColor(1, 1, 1)
    for i = 1, J.hpMax do spr((i <= J.hp) and "corazon" or "corazon_vacio", 2 + (i - 1) * 8, 2) end
    for i = 1, J.escudo do spr("escudo", 2 + (i - 1) * 8, 12) end
    if J.estrella > 0 then color(ARCOIRIS[floor(tiempo * 10) % 6 + 1]); rect(2, 21, floor(J.estrella * 6), 2); lg.setColor(1, 1, 1) end
    spr("minimaxi", 68, 2)
    local a = ARMAS[J.arma]
    if a.cap then spr(a.cap, 86, 0) else sprC("b_blaster", 91, 5, 0, 2, 2) end
    if J.turbo then color(C.negro, 0.55); rect(97, 11, 23, 8); texto("TURBO", 99, 12, 1, C.naranja) end
    spr("moneda1", 134, 2)
    if G.puntos ~= HUDC.p then HUDC.p = G.puntos; HUDC.ps = tostring(G.puntos) end
    if save.monedas ~= HUDC.m then HUDC.m = save.monedas; HUDC.ms = tostring(min(9999, save.monedas)) end
    if J.vidas ~= HUDC.v then HUDC.v = J.vidas; HUDC.vs = "x" .. max(0, J.vidas) end
    texto(HUDC.vs, 75, 3, 1, C.blanco)
    texto(a.nombre, 99, 3, 1, C.cian)
    texto(HUDC.ms, 142, 3, 1, C.amarillo)
    texto(HUDC.ps, W - 2 - textoAncho(HUDC.ps), 3, 1, C.blanco)
    -- barra del jefe
    if B.on and B.entrando <= 0 then
        color(C.negro, 0.6); rect(18, 187, 164, 11)
        color(C.oscuro); rect(20, 193, 160, 3)
        local f = max(0, B.hp / B.hpMax)
        color((B.fase == #B.d.fases) and C.rojo or C.naranja); rect(20, 193, floor(160 * f), 3)
        textoCentroEn(B.etiqueta, 100, 187, C.blanco)
    end
    if G.alerta > 0 and floor(G.alerta * 4) % 2 == 0 then
        color(C.rojo, 0.35); rect(0, 84, W, 26)
        textoCentroSombra("ALERTA!", 87, C.rojo, 2)
        textoCentroSombra(B.d and B.d.nombre or "", 100, C.amarillo)
    end
end

function Dib.popups()
    for i = 1, POPS.n do
        local p = POPS[i]
        if p.on then
            local w = p.w
            local x = clamp(floor(p.x - cam.x), 1, W - 1 - w)
            local y = clamp(floor(p.y - cam.y), 13, H - 7)
            texto(p.txt, x + 1, y + 1, 1, C.negro, min(1, p.t * 3))
            texto(p.txt, x, y, 1, p.col, min(1, p.t * 3))
        end
    end
end

function Dib.juego()
    Dib.fondo()
    lg.push()
    local sx, sy = 0, 0
    if G.temblor > 0 then sx, sy = floor((rnd() - 0.5) * 4), floor((rnd() - 0.5) * 4) end
    lg.translate(-floor(cam.x) + sx, -floor(cam.y) + sy)
    Dib.mundo()
    V2.dibujarDron()   -- (2.0)
    lg.pop()
    Dib.clima()
    Dib.hud()
    V2.dibujarCombo()   -- (2.0)
    Dib.popups()
    if G.aviso then textoCentroSombra(G.aviso.txt, 30, G.aviso.col) end
    V3.dibujarHUD()   -- (3.0) DOOMSDAY y escenas de cine
end

function Dib.intro()
    color(C.negro, 0.55); rect(0, 62, W, 70)
    local et = LV.et
    if G.modo == "arcade" then
        textoCentroSombra("ARCADE", 68, C.naranja, 2)
        textoCentroSombra("RONDA " .. G.ronda, 84, C.amarillo, 3)
        textoCentroSombra(et.sub, 108, C.blanco)
    else
        textoCentroSombra("MISION " .. G.etapa, 66, C.amarillo, 3)
        textoCentroSombra(et.nombre, 88, C.blanco, 2)
        textoCentroSombra(et.sub, 104, C.cian)
    end
    if G.introT < 1.2 and floor(G.introT * 6) % 2 == 0 then textoCentroSombra("LISTO!", 118, C.verde) end
    textoCentroSombra(dif().nombre, 190, C.gris)
end

-- (antes) pausa vieja: ya no se usa, la nueva esta en MENU3 al final del archivo (menu)
function Dib.pausa()
    color(C.negro, 0.6); rect(0, 0, W, H)
    panel(46, 50, 108, 96, C.amarillo)
    textoCentroSombra("PAUSA", 58, C.amarillo, 2)
    for i, op in ipairs(PAUSA_OPS) do
        local txt = op
        if op == "SONIDO" then txt = "SONIDO: " .. (save.sonido and "SI" or "NO")
        elseif op == "MUSICA" then txt = "MUSICA: " .. (save.musica and "SI" or "NO")
        elseif op == "SALIR" then txt = (G.modo == "arcade") and "TERMINAR" or "SALIR AL MAPA" end
        local y = 80 + (i - 1) * 14
        if i == G.psel then color(C.azul, 0.5); rect(52, y - 3, 96, 11); textoCentro(txt, y, 1, C.amarillo)
        else textoCentro(txt, y, 1, C.blanco) end
    end
    local etn = (G.modo == "arcade") and ("RONDA " .. G.ronda) or ("MISION " .. G.etapa)
    textoCentroSombra(etn .. "  RESCATES " .. G.rescates .. "/3", 150, C.cian)
end

function Dib.continuar()
    color(C.negro, 0.65); rect(0, 0, W, H)
    textoCentroSombra("CONTINUAR?", 60, C.amarillo, 2)
    textoCentroSombra(tostring(floor(G.contT)), 82, C.blanco, 4)
    local quedan = dif().cont - G.contUsados
    textoCentroSombra((dif().cont >= 99) and "SIN LIMITE" or ("QUEDAN " .. max(0, quedan)), 112, C.cian)
    textoCentroSombra("A: SI      B: NO", 130, C.blanco)
    textoCentroSombra("VUELVES AL ULTIMO PUNTO DE CONTROL", 146, C.gris)
end

function Dib.victoria()
    textoCentroSombra("MISION CUMPLIDA!", 70, C.amarillo, 2)
    if G.modo == "arcade" then textoCentroSombra("SIGUIENTE RONDA...", 90, C.blanco) end
end

-- ------------------------------------------------------------------ pantallas de menu
local function fondoMenu()
    Dib.fondoMenuCam = (Dib.fondoMenuCam or 0) + 0.3
    cam.x, cam.y = Dib.fondoMenuCam, 0
    Dib.fondo()
    color(C.negro, 0.35); rect(0, 0, W, H)
end

-- (antes) titulo viejo: ya no se usa, el nuevo esta en MENU3 al final del archivo (menu)
function Dib.titulo()
    fondoMenu()
    -- suelo
    color(TEMAS[3].fill); rect(0, 176, W, 24)
    color(TEMAS[3].top); rect(0, 176, W, 3)
    textoArcoiris("COMANDO", 12, 3, true)
    textoArcoiris("MAXIMOT", 34, 3, true)
    -- textoSombra("V2.0", 176, 53, C.cian)   -- (2.0)   (antes)
    textoSombra("V3.0", 176, 53, C.rojo)   -- (3.0)
    V3.dibujarTitulo()   -- (3.0) DOOMSDAY sobrevividos y DOOMSITA
    lg.setColor(1, 1, 1)
    local by = 126 + floor(sin(tiempo * 2) * 2)
    sprE("maxi", 10, by - 8, 3)
    color(PAL.d); rect(16, by + 31, 7, 9); rect(28, by + 31, 7, 9)
    color(PAL.k); rect(14, by + 40, 10, 3); rect(27, by + 40, 10, 3)
    color(PAL.k); rect(33, by + 20, 22, 6); color(PAL.g); rect(35, by + 22, 18, 2)
    lg.setColor(1, 1, 1)
    sprE("dron1", 160, 60 + floor(sin(tiempo * 3) * 4), 2)
    sprE("soldabot1", 166, 152, 2, true)
    -- menu
    panel(62, 64, 76, 106, C.azul)
    for i, op in ipairs(TITULO_OPS) do
        local txt = op
        if op == "DIFICULTAD" then txt = "< " .. DIF[save.dif].nombre .. " >"
        elseif op == "SONIDO" then txt = "SONIDO: " .. (save.sonido and "SI" or "NO")
        elseif op == "MUSICA" then txt = "MUSICA: " .. (save.musica and "SI" or "NO") end
        local y = 70 + (i - 1) * 12
        local col = C.blanco
        if op == "ARCADE" and not arcadeAbierto() then col = C.gris end
        if i == G.sel then color(C.azul, 0.55); rect(64, y - 3, 72, 11); col = C.amarillo end
        textoCentro(txt, y, 1, col)
        if op == "ARCADE" and not arcadeAbierto() then lg.setColor(1, 1, 1); spr("candado", 127, y - 2) end
    end
    -- if G.aviso then ... else textoCentroSombra("A: ACEPTAR   CRUCETA: ELEGIR", 186, C.gris) end   (antes)
    if G.aviso then textoCentroSombra(G.aviso.txt, 178, G.aviso.col)
    -- elseif floor(tiempo / 3) % 2 == 1 then textoCentroSombra("NUEVO: ZONA 2, ARMAS Y ENEMIGOS!", 186, C.verde)   (antes)
    -- elseif floor(tiempo / 3) % 3 == 1 then textoCentroSombra("NUEVO 2.0: BOTAS COHETE Y DRON AMIGO!", 186, C.verde)   -- (2.0)   (antes)
    -- elseif floor(tiempo / 3) % 3 == 2 then textoCentroSombra("NUEVO 2.0: COMBOS QUE DAN MONEDAS!", 186, C.verde)   (antes)
    elseif floor(tiempo / 3) % 3 == 1 then textoCentroSombra("NUEVO 3.0: !! DOOMSDAY !! Y EL REY DEL FIN", 186, C.rojo)   -- (3.0)
    elseif floor(tiempo / 3) % 3 == 2 then textoCentroSombra("NUEVO 3.0: DOOMSITA, MEGA BOMBA Y ALCANCIA", 186, C.verde)
    else textoCentroSombra("A: ACEPTAR   CRUCETA: ELEGIR", 186, C.gris) end
end

function Dib.controles()
    fondoMenu()
    panel(6, 8, 188, 184, C.amarillo)
    textoCentroSombra("CONTROLES", 14, C.amarillo, 2)
    --[==[ (antes: la lista se creaba de nuevo en cada cuadro)
    local l = {
        {"CRUCETA", "CORRER Y APUNTAR"},
        {"A", "SALTAR"},
        {"ABAJO + A", "BAJAR DE PLATAFORMA"},
        {"B", "DISPARAR (MANTENER)"},
        {"X / Y", "CAMBIAR DE ARMA"},
        {"L1", "QUIETO PARA APUNTAR"},
        {"R1", "APUNTAR EN DIAGONAL"},
        {"START", "PAUSA"},
        {"SELECT+START", "SALIR"},
    }
    ]==]
    local l = Dib.LISTA_CONTROLES   -- (3.0) se hace una sola vez
    for i, f in ipairs(l) do
        texto(f[1], 14, 32 + (i - 1) * 10, 1, C.cian)
        texto(f[2], 72, 32 + (i - 1) * 10, 1, C.blanco)
    end
    --[==[ (antes: 6 capsulas en 2 columnas)
    textoCentroSombra("CAPSULAS", 126, C.amarillo)
    local caps = {{"A", "ABANICO"}, {"R", "RAYO"}, {"B", "BUSCADOR"}, {"L", "LLAMA"}, {"T", "TURBO"}, {"E", "ESCUDO"}}
    for i, c in ipairs(caps) do
        local col = (i - 1) % 2
        local fila = floor((i - 1) / 2)
        local x, y = 22 + col * 90, 138 + fila * 14
        lg.setColor(1, 1, 1); spr("cap_" .. c[1], x, y - 3)
        texto(c[2], x + 14, y, 1, C.blanco)
    end
    ]==]
    textoCentroSombra("CAPSULAS", 121, C.amarillo)
    for i, c in ipairs(Dib.CAPS) do
        local col = (i - 1) % 3
        local fila = floor((i - 1) / 3)
        -- local x, y = 10 + col * 62, 134 + fila * 11   (antes)
        -- local x, y = 10 + col * 62, 132 + fila * 10   (2.0)
        local x, y = 10 + col * 62, 132 + fila * ((#Dib.CAPS > 15) and 8 or 10)   -- (3.0) cabe la CAMARA LENTA
        lg.setColor(1, 1, 1); spr("cap_" .. c[1], x, y - 3)
        texto(c[2], x + 13, y, 1, C.blanco)
    end
    textoCentroSombra("A: VOLVER", 182, C.gris)
end

Dib.LISTA_CONTROLES = {   -- (3.0) antes se creaba en cada cuadro
    {"CRUCETA", "CORRER Y APUNTAR"}, {"A", "SALTAR"}, {"ABAJO + A", "BAJAR DE PLATAFORMA"}, {"B", "DISPARAR (MANTENER)"},
    {"X / Y", "CAMBIAR DE ARMA"}, {"L1", "QUIETO PARA APUNTAR"}, {"R1", "APUNTAR EN DIAGONAL"}, {"START", "PAUSA"},
    {"SELECT+START", "SALIR"},
}
Dib.COL = {garaje = {0.12, 0.1, 0.16}, garaje2 = {0.18, 0.15, 0.24}, resultados = {0.06, 0.08, 0.16}, fin = {0.08, 0.02, 0.04}}   -- (3.0)
Dib.NOMBRES_RES = {"TERMINAR LA MISION", "PERDER 1 VIDA O MENOS", "RESCATAR A LOS 3"}   -- (3.0)
Dib.CAPS = {{"A", "ABANICO"}, {"R", "RAYO"}, {"B", "BUSCADOR"}, {"L", "LLAMA"}, {"T", "TURBO"}, {"E", "ESCUDO"},
    {"O", "ONDA"}, {"G", "GRANADA"}, {"S", "SIERRA"}, {"C", "CHISPA"}, {"V", "CORAZON"}, {"I", "INVENCIBLE"}}
Dib.CAPS[#Dib.CAPS + 1] = {"D", "DRON AMIGO"}   -- (2.0)

--[==[ (antes: el mapa solo tenia la zona 1)
function Dib.mapa()
    color({0.1, 0.24, 0.46}); rect(0, 0, W, H)
    color({0.14, 0.3, 0.55})
    for i = 0, 12 do rect(0, i * 16 + floor(tiempo * 4) % 16, W, 1) end
    -- islas
    for i = 1, NETAPAS do
        local p = MAPA_POS[i]
        local T = TEMAS[ETAPAS[i].tema]
        color(T.dark); lg.circle("fill", p[1], p[2] + 2, 15)
        color((i <= save.desbloq) and T.top or C.oscuro); lg.circle("fill", p[1], p[2], 14)
        color((i <= save.desbloq) and T.fill or C.oscuro, 0.7); lg.circle("fill", p[1] + 3, p[2] + 3, 7)
    end
    -- camino
    for i = 1, NETAPAS - 1 do
        local a, b = MAPA_POS[i], MAPA_POS[i + 1]
        for k = 1, 9 do
            local t = k / 10
            color((i < save.desbloq) and C.amarillo or C.gris)
            rect(floor(a[1] + (b[1] - a[1]) * t), floor(a[2] + (b[2] - a[2]) * t), 2, 2)
        end
    end
    for i = 1, NETAPAS do
        local p = MAPA_POS[i]
        if i <= save.desbloq then
            color(C.negro, 0.6); rect(p[1] - 5, p[2] - 4, 11, 9)
            texto(tostring(i), p[1] - 1, p[2] - 2, 1, C.blanco)
            lg.setColor(1, 1, 1)
            for k = 1, 3 do spr(((save.estrellas[i] or {})[k]) and "estrella" or "estrella_vacia", p[1] - 12 + (k - 1) * 8, p[2] + 7) end
        else
            lg.setColor(1, 1, 1); spr("candado", p[1] - 3, p[2] - 4)
        end
    end
    local p = MAPA_POS[G.mapaSel]
    lg.setColor(1, 1, 1)
    spr("maxi", p[1] - 5, p[2] - 28 + floor(sin(tiempo * 5) * 2))
    textoCentroSombra("MAPA DE MISIONES", 4, C.amarillo)
    local estr = 0
    for i = 1, NETAPAS do estr = estr + estrellasDe(i) end
    texto(estr .. "/24", 170, 14, 1, C.amarillo); lg.setColor(1, 1, 1); spr("estrella", 160, 13)
    -- datos de la mision
    panel(4, 146, 192, 50, C.amarillo)
    local et = ETAPAS[G.mapaSel]
    textoSombra("MISION " .. G.mapaSel .. ": " .. et.nombre, 10, 151, C.amarillo)
    textoSombra(et.sub, 10, 160, C.cian)
    textoSombra("JEFE: " .. JEFES[et.jefe].nombre, 10, 169, C.rosa)
    textoSombra("RECORD " .. (save.records[G.mapaSel] or 0), 10, 178, C.blanco)
    lg.setColor(1, 1, 1)
    for k = 1, 3 do spr(((save.estrellas[G.mapaSel] or {})[k]) and "estrella" or "estrella_vacia", 160 + (k - 1) * 9, 170) end
    texto("A: JUGAR  X: GARAJE  B: MENU", 10, 188, 1, C.gris)
    textoSombra(dif().nombre, W - 8 - textoAncho(dif().nombre), 151, C.verde)
end
]==]

-- mapa con dos zonas: la 1 (mar azul) y la 2 (mar morado, se abre al vencer la mision 8)
function Dib.mapa()
    local zona2 = G.mapaSel > FIN_ZONA1
    local z0, z1 = zona2 and (FIN_ZONA1 + 1) or 1, zona2 and NETAPAS or FIN_ZONA1
    if zona2 then lg.setColor(0.2, 0.08, 0.24) else lg.setColor(0.1, 0.24, 0.46) end
    rect(0, 0, W, H)
    if zona2 then lg.setColor(0.28, 0.12, 0.32) else lg.setColor(0.14, 0.3, 0.55) end
    for i = 0, 12 do rect(0, i * 16 + floor(tiempo * 4) % 16, W, 1) end
    -- islas
    for i = z0, z1 do
        local p = MAPA_POS[i]
        local T = TEMAS[ETAPAS[i].tema]
        color(T.dark); lg.circle("fill", p[1], p[2] + 2, 15)
        color((i <= save.desbloq) and T.top or C.oscuro); lg.circle("fill", p[1], p[2], 14)
        color((i <= save.desbloq) and T.fill or C.oscuro, 0.7); lg.circle("fill", p[1] + 3, p[2] + 3, 7)
    end
    -- camino
    for i = z0, z1 - 1 do
        local a, b = MAPA_POS[i], MAPA_POS[i + 1]
        for k = 1, 9 do
            local t = k / 10
            color((i < save.desbloq) and C.amarillo or C.gris)
            rect(floor(a[1] + (b[1] - a[1]) * t), floor(a[2] + (b[2] - a[2]) * t), 2, 2)
        end
    end
    for i = z0, z1 do
        local p = MAPA_POS[i]
        if i <= save.desbloq then
            local s = tostring(i)
            color(C.negro, 0.6); rect(p[1] - 5, p[2] - 4, 11, 9)
            texto(s, p[1] - floor(textoAncho(s) / 2), p[2] - 2, 1, C.blanco)
            lg.setColor(1, 1, 1)
            for k = 1, 3 do spr(((save.estrellas[i] or {})[k]) and "estrella" or "estrella_vacia", p[1] - 12 + (k - 1) * 8, p[2] + 7) end
        else
            lg.setColor(1, 1, 1); spr("candado", p[1] - 3, p[2] - 4)
        end
    end
    local p = MAPA_POS[G.mapaSel]
    lg.setColor(1, 1, 1)
    spr("maxi", p[1] - 5, p[2] - 28 + floor(sin(tiempo * 5) * 2))
    textoCentroSombra("MAPA DE MISIONES", 4, C.amarillo)
    if zona2 then textoSombra("< ZONA 2", 4, 14, C.rosa)
    else textoSombra((save.desbloq > FIN_ZONA1) and "ZONA 1 >" or "ZONA 1", 4, 14, C.cian) end
    local estr = 0
    for i = 1, NETAPAS do estr = estr + estrellasDe(i) end
    local es = estr .. "/" .. (NETAPAS * 3)
    texto(es, 196 - textoAncho(es), 14, 1, C.amarillo); lg.setColor(1, 1, 1); spr("estrella", 186 - textoAncho(es), 13)
    -- datos de la mision
    panel(4, 146, 192, 50, zona2 and C.rosa or C.amarillo)
    local et = ETAPAS[G.mapaSel]
    textoSombra("MISION " .. G.mapaSel .. ": " .. et.nombre, 10, 151, C.amarillo)
    textoSombra(et.sub, 10, 160, C.cian)
    textoSombra("JEFE: " .. JEFES[et.jefe].nombre, 10, 169, C.rosa)
    textoSombra("RECORD " .. (save.records[G.mapaSel] or 0), 10, 178, C.blanco)
    lg.setColor(1, 1, 1)
    for k = 1, 3 do spr(((save.estrellas[G.mapaSel] or {})[k]) and "estrella" or "estrella_vacia", 160 + (k - 1) * 9, 170) end
    texto("A: JUGAR  X: GARAJE  B: MENU", 10, 188, 1, C.gris)
    textoSombra(dif().nombre, W - 8 - textoAncho(dif().nombre), 160, C.verde)
end

function Dib.garaje()
    -- color({0.12, 0.1, 0.16}); rect(0, 0, W, H)   (antes: tablas nuevas en cada cuadro)
    -- color({0.18, 0.15, 0.24})   (antes)
    color(Dib.COL.garaje); rect(0, 0, W, H)   -- (3.0)
    color(Dib.COL.garaje2)
    for i = 0, 9 do rect(i * 22, 0, 1, H) end
    color(C.amarillo, 0.8); for i = 0, 19 do rect(i * 10 + 2, 18, 6, 2) end
    textoSombra("GARAJE DE MAXI", 4, 4, C.amarillo, 2)
    lg.setColor(1, 1, 1); spr("moneda1", 160, 6)
    texto(tostring(save.monedas), 169, 7, 1, C.amarillo)
    V3.garajeArriba()   -- (3.0) tu DOOMSITA
    -- for i, it in ipairs(TIENDA) do local y = 25 + (i - 1) * 12   (antes: cabian todas)
    local VIS = 10                     -- renglones que se ven; la lista se desliza
    G.gtop = clamp(G.gtop or 1, max(1, G.gsel - VIS + 1), G.gsel)
    G.gtop = clamp(G.gtop, 1, max(1, #TIENDA - VIS + 1))
    color(C.amarillo)
    if G.gtop > 1 then rect(190, 22, 5, 1); rect(191, 21, 3, 1); rect(192, 20, 1, 1) end
    if G.gtop + VIS - 1 < #TIENDA then rect(190, 142, 5, 1); rect(191, 143, 3, 1); rect(192, 144, 1, 1) end
    for i = G.gtop, min(#TIENDA, G.gtop + VIS - 1) do
        local it = TIENDA[i]
        local y = 25 + (i - G.gtop) * 12
        local sel = (i == G.gsel)
        -- if sel then color(C.azul, 0.55); rect(4, y - 2, 192, 11) end   (antes)
        if sel then   -- (menu) renglon elegido con borde amarillo y flecha que se mueve
            color(C.azul, 0.55); rect(4, y - 2, 192, 11)
            color(C.amarillo); rect(4, y - 2, 192, 1); rect(4, y + 8, 192, 1)
            texto(">", 1 + floor(tiempo * 4) % 2, y, 1, C.amarillo)
        end
        texto(it.nombre, 8, y, 1, sel and C.amarillo or C.blanco)
        if it.abre and save.desbloq < it.abre then
            lg.setColor(1, 1, 1); spr("candado", 170, y - 2)
            spr("cap_" .. ARMAS[it.arma].letra, 76, y - 3)
        elseif it.arma then
            if save.armaIni == it.arma then texto("EQUIPADA", 152, y, 1, C.verde)
            elseif save.armasC[it.arma] then texto("EQUIPAR", 156, y, 1, C.cian)
            else lg.setColor(1, 1, 1); spr("moneda1", 166, y - 1); texto(tostring(it.precio), 175, y, 1, C.amarillo) end
            if it.arma > 1 then lg.setColor(1, 1, 1); spr("cap_" .. ARMAS[it.arma].letra, 76, y - 3) end
        else
            local n = nivelTienda(it)
            for k = 1, it.max do
                color((k <= n) and C.verde or C.oscuro); rect(92 + (k - 1) * 8, y, 6, 5)
            end
            -- if n >= it.max then texto("MAX", 172, y, 1, C.verde)   (antes)
            if n >= it.max then texto(it.ds and "TUYO" or "MAX", 170, y, 1, C.verde)   -- (3.0)
            elseif it.ds then V3.precioDS(it, y)   -- (3.0) lo EXCLUSIVO se compra con DOOMSITA
            else lg.setColor(1, 1, 1); spr("moneda1", 166, y - 1); texto(tostring(it.precios[n + 1]), 175, y, 1, C.amarillo) end
        end
    end
    -- MAXI en el elevador
    local it = TIENDA[G.gsel]
    panel(4, 148, 192, 30, C.azul)
    -- textoSombra(it.desc, 10, 153, C.blanco)   (antes)
    if it.abre and save.desbloq < it.abre then textoSombra("SE ABRE AL VENCER LA MISION " .. (it.abre - 1), 10, 153, C.naranja)
    else textoSombra(it.desc, 10, 153, C.blanco) end
    if G.aviso then textoSombra(G.aviso.txt, 10, 165, G.aviso.col)
    else textoSombra("VIDA " .. (dif().hp + save.corazon) .. "  VIDAS " .. (dif().vidas + save.vidas) .. "  ESCUDO " .. save.escudo, 10, 165, C.gris) end
    -- (antes) texto("A: COMPRAR / EQUIPAR    B: SALIR", 8, 188, 1, C.gris)
    texto("A: COMPRAR  B: SALIR  X: FORJA", 8, 188, 1, C.gris)   -- (4.0)
end

function Dib.resultados()
    -- color({0.06, 0.08, 0.16}); rect(0, 0, W, H)   (antes)
    color(Dib.COL.resultados); rect(0, 0, W, H)   -- (3.0)
    textoCentroSombra("MISION CUMPLIDA!", 10, C.amarillo, 2)
    textoCentroSombra(ETAPAS[G.etapa].nombre, 28, C.cian)
    panel(14, 40, 172, 70, C.azul)
    textoSombra("PUNTOS", 22, 47, C.blanco); texto(tostring(G.puntos), 178 - textoAncho(tostring(G.puntos)), 47, 1, C.amarillo)
    textoSombra("MONEDAS", 22, 59, C.blanco); texto("+" .. G.monedas, 178 - textoAncho("+" .. G.monedas), 59, 1, C.amarillo)
    textoSombra("RESCATES", 22, 71, C.blanco); texto(G.rescates .. "/3", 178 - textoAncho(G.rescates .. "/3"), 71, 1, C.verde)
    textoSombra("VIDAS PERDIDAS", 22, 83, C.blanco); texto(tostring(G.vidasPerdidas), 178 - textoAncho(tostring(G.vidasPerdidas)), 83, 1, C.rosa)
    if G.nuevoRecord then textoSombra("NUEVO RECORD!", 22, 96, C.verde) end
    -- local nombres = {"TERMINAR LA MISION", "PERDER 1 VIDA O MENOS", "RESCATAR A LOS 3"}   (antes)
    local nombres = Dib.NOMBRES_RES   -- (3.0)
    for k = 1, 3 do
        local y = 118 + (k - 1) * 18
        local visible = G.resT > 0.4 + k * 0.35
        lg.setColor(1, 1, 1)
        local ok = G.logro[k]
        if visible and ok then
            local e = (G.resT < 0.75 + k * 0.35) and 2 or 1
            sprE("estrella", 18 - (e - 1) * 3, y - 2 - (e - 1) * 3, e)
        else spr("estrella_vacia", 18, y - 2) end
        texto(nombres[k], 32, y, 1, (visible and ok) and C.amarillo or C.gris)
        if visible and G.nuevas[k] then texto("NUEVA!", 160, y, 1, C.verde) end
    end
    if G.resT > 1.2 and floor(tiempo * 3) % 2 == 0 then textoCentroSombra("A: SEGUIR", 186, C.blanco) end
end

function Dib.fin()
    -- color({0.08, 0.02, 0.04}); rect(0, 0, W, H)   (antes)
    color(Dib.COL.fin); rect(0, 0, W, H)   -- (3.0)
    if G.modo == "arcade" then
        textoCentroSombra("FIN DEL ARCADE", 40, C.rojo, 2)
        textoCentroSombra("RONDA " .. G.ronda, 70, C.amarillo, 2)
        textoCentroSombra("PUNTOS " .. G.puntos, 92, C.blanco)
        textoCentroSombra("RECORD " .. save.arcadeRec, 104, C.cian)
        if G.nuevoRecord then textoCentroSombra("NUEVO RECORD!", 120, C.verde) end
    else
        textoCentroSombra("FIN DEL JUEGO", 60, C.rojo, 2)
        textoCentroSombra("LAS MONEDAS SE QUEDAN EN TU GARAJE", 90, C.amarillo)
        textoCentroSombra("COMPRA MEJORAS Y VUELVE A INTENTAR!", 102, C.blanco)
    end
    lg.setColor(1, 1, 1); sprE("maxi_parpadeo", 85, 132, 3)
    if G.finT > 0.8 then textoCentroSombra("A: SEGUIR", 186, C.gris) end
end

function Dib.final()
    fondoMenu()
    textoArcoiris("FELICIDADES!", 30, 2, true)
    if G.finalZona == 2 then                -- final de la zona 2
        textoCentroSombra("VENCISTE A OMEGA", 56, C.blanco)
        textoCentroSombra("LA ZONA 2 ESTA A SALVO!", 68, C.blanco)
        textoCentroSombra("ERES UN COMANDO LEGENDARIO", 86, C.amarillo)
        textoCentroSombra("SIGUE JUGANDO EL ARCADE!", 98, C.verde)
    else
    textoCentroSombra("VENCISTE A LA REINA COLMENA", 60, C.blanco)
    textoCentroSombra("Y SALVASTE A MAXIMOT!", 72, C.blanco)
    -- textoCentroSombra("MODO ARCADE ABIERTO", 92, C.verde)   (antes)
    textoCentroSombra("MODO ARCADE ABIERTO", 86, C.verde)
    textoCentroSombra("NUEVA ZONA 2 ABIERTA!", 98, C.amarillo)
    end
    lg.setColor(1, 1, 1)
    sprE("maxi", 85, 112 + floor(sin(tiempo * 6) * 3), 3)
    for k = 1, 5 do sprE("minimaxi", 20 + k * 26, 160 + floor(sin(tiempo * 8 + k) * 3), 2) end
    if G.finT > 1 then textoCentroSombra("A: SEGUIR", 188, C.gris) end
end

-- portada (para la imagen del menu de MaximotOS)
function Dib.portada()
    ART.crearFondo(1)
    cam.x, cam.y = 40, 0
    Dib.fondo()
    color(TEMAS[1].fill); rect(0, 170, W, 30)
    color(TEMAS[1].top); rect(0, 170, W, 4)
    color(TEMAS[1].dark); for i = 0, 24 do rect(i * 8 + 7, 174, 1, 26) end
    lg.setColor(1, 1, 1)
    sprE("j1", 138, 22, 2)
    sprE("dron1", 18, 84, 2)
    sprE("avispa1", 158, 150, 2, true)
    sprE("soldabot1", 120, 146, 2, true)
    -- MAXI grande disparando
    local x, y = 26, 104
    color(PAL.d); rect(x + 8, y + 50, 9, 12); rect(x + 26, y + 50, 9, 12)
    color(PAL.k); rect(x + 5, y + 62, 13, 4); rect(x + 25, y + 62, 13, 4)
    lg.setColor(1, 1, 1); sprE("maxi", x, y, 4)
    color(PAL.k); rect(x + 24, y + 30, 34, 10); color(PAL.g); rect(x + 27, y + 33, 28, 4); color(PAL.s); rect(x + 52, y + 32, 4, 2)
    lg.setColor(1, 1, 1)
    for k = 0, 2 do sprE("b_rayo", 92 + k * 28, 136, 2) end
    sprE("expl2", 112, 120, 3)
    sprE("cap_A", 62, 86, 2); sprE("cap_R", 98, 76, 2)
    color(C.negro, 0.45); rect(0, 4, W, 64)
    textoArcoiris("COMANDO", 8, 5, false)
    textoArcoiris("MAXIMOT", 38, 5, false)
end

function love.draw()
    lg.setCanvas(canvas)
    lg.clear(C.fondo[1], C.fondo[2], C.fondo[3], 1)
    lg.setColor(1, 1, 1)
    local e = G.estado
    if e == "juego" or e == "intro" or e == "victoria" or e == "pausa" or e == "continuar" then
        Dib.juego()
        if e == "intro" then Dib.intro()
        elseif e == "pausa" then Dib.pausa()
        elseif e == "continuar" then Dib.continuar()
        elseif e == "victoria" then Dib.victoria() end
    elseif e == "titulo" then Dib.titulo()
    elseif e == "controles" then Dib.controles()
    elseif e == "mapa" then Dib.mapa()
    elseif e == "garaje" then Dib.garaje()
    elseif e == "resultados" then Dib.resultados()
    elseif e == "fin" then Dib.fin()
    elseif e == "final" then Dib.final()
    elseif e == "portada" then Dib.portada() end
    lg.setCanvas()
    lg.clear(0, 0, 0, 1)
    lg.setColor(1, 1, 1, 1)
    lg.draw(canvas, offX, offY, 0, escala, escala)
end

-- =====================================================================
-- (3.0) ACTUALIZACION 3.0 "DOOMSDAY"
--   DOOMSDAY: llega EL REY DEL FIN (villano original: robot rey de traje azul, corona dorada y ojos rojos),
--   una INVASION DE ROBOTS, una lluvia de MISILES DE JUGUETE y el gigante MEGABOT. Si sobrevives baja
--   EL REY DEL FIN como jefe final. Premios: monedas, DOOMSITA (cristal rojo y morado) y cosas exclusivas.
--   Tambien: MINIBOT, capsula MEGA BOMBA, ALCANCIA en el garaje, LLUVIA DE MONEDAS y escenas de cine.
-- Todo vive en la tabla V3 (sin locales nuevas).
-- =====================================================================
V3 = V3 or {}
V3.DD_AVISO, V3.DD_DURACION, V3.REY_TIEMPO = 5, 50, 50
V3.PREMIO_MON, V3.PREMIO_MEGA, V3.PREMIO_REY = 300, 200, 500
V3.FUERZA = {0.7, 1, 1.3}           -- vida del MEGABOT y del REY segun la dificultad
V3.dd = {fase = nil, t = 0}
V3.marcas = {}
for i = 1, 10 do V3.marcas[i] = {on = false, x = 0, t = 0} end
V3.cd = {}
V3.cine = {t = 0, dur = 1, l1 = "", l2 = ""}
V3.flashT, V3.alc = 0, 0

-- enemigos nuevos
EDEF.minibot = {w = 8,  h = 9,  hp = 2,  pts = 120,   mon = 1, grav = true}
EDEF.megabot = {w = 20, h = 26, hp = 45, pts = 3000,  mon = 8, grav = true}
EDEF.reyfin  = {w = 30, h = 32, hp = 90, pts = 20000, mon = 0}
-- capsulas nuevas
NOMBRE_CAP.X = "MEGA BOMBA!"
NOMBRE_CAP.Q = "+1 DOOMSITA"
Dib.CAPS[#Dib.CAPS + 1] = {"X", "MEGA BOMBA"}
Dib.CAPS[#Dib.CAPS + 1] = {"Q", "DOOMSITA"}
-- garaje: ALCANCIA (con monedas) y 2 cosas EXCLUSIVAS del DOOMSDAY (con DOOMSITA)
table.insert(TIENDA, 8, {id = "alcancia", nombre = "ALCANCIA", desc = "1 MONEDA EXTRA CADA 4 Y LUEGO CADA 2", max = 2, precios = {150, 300}})
table.insert(TIENDA, 9, {id = "escDS", nombre = "ESCUDO DOOMSDAY", desc = "EXCLUSIVO: +1 ESCUDO EN CADA VIDA", max = 1, ds = 15})
table.insert(TIENDA, 10, {id = "corona", nombre = "TRAJE DEL REY", desc = "EXCLUSIVO: CORONA DORADA PARA MAXI", max = 1, ds = 30})

-- dibujos nuevos dentro del atlas (se llama desde ART.construir)
function V3.sprites(defSpr, defPint, pcirc, pglifo)
    defSpr("minibot", {"...kk...", "..kssk..", ".kkkkkk.", ".ksrsrk.", ".kkkkkk.", "khhbbhhk", ".kbbbbk.", ".kk..kk.", "kkk..kkk"})
    defSpr("e_jmisil", {"y...y", "yk.ky", ".kwk.", ".krk.", ".kwk.", ".krk.", ".kwk.", ".krk.", "..k.."})
    defPint("cap_X", 11, 11, function()
        pcirc(5.5, 5.5, 5.5, PAL.k); pcirc(5.5, 5.5, 4.5, PAL.r); pcirc(4.5, 4, 2, PAL.w, 0.55)
        pglifo("X", 4, 3, PAL.k)
    end)
    defSpr("cap_Q", {"...k...", "..kwk..", ".kprrk.", "kpprrrk", "kpppPrk", ".kpprk.", "..kpk..", "...k..."})
    defSpr("corona", {"y.yy.y", "yyyyyy", "yryyry"})
end

-- ------------------------------------------------------------------ dibujo de los nuevos
V3.AZ = {brazo = {0.12, 0.28, 0.7}, hombro = {0.25, 0.5, 0.95}, metal = {0.72, 0.76, 0.84}, cuerpo = {0.08, 0.18, 0.5},
    cabeza = {0.16, 0.36, 0.85}, boca = {0.03, 0.05, 0.15}, oro = {1, 0.82, 0.2}, rojo = {1, 0.15, 0.15},
    gema = {0.9, 0.15, 0.2}, fuego = {1, 0.55, 0.12}}
-- EL REY DEL FIN con TRAJE AZUL: armadura azul con metal, corona dorada de picos y ojos rojos (solo rectangulos)
function V3.dibujarRey(x, y, s, flash, a)
    a = a or 1
    lg.push()
    lg.translate(floor(x), floor(y))
    lg.scale(s, s)
    local Z = V3.AZ
    local function c(col) if flash then lg.setColor(1, 1, 1, a) else lg.setColor(col[1], col[2], col[3], a) end end
    local f = floor(tiempo * 20) % 2
    c(Z.fuego); rect(-7, 13, 4, 2 + f); rect(3, 13, 4, 2 + f)            -- cohetes de los pies
    c(Z.brazo); rect(-17, -2, 5, 15); rect(12, -2, 5, 15)
    c(Z.metal); rect(-17, 9, 5, 2); rect(12, 9, 5, 2)
    c(Z.hombro); rect(-16, -3, 32, 6)
    c(Z.metal); rect(-15, -2, 2, 2); rect(13, -2, 2, 2)
    c(Z.cuerpo); rect(-11, 0, 22, 13)
    c(Z.metal); rect(-11, 11, 22, 2)
    c(Z.oro); rect(-3, 3, 6, 6)
    c(Z.gema); rect(-1, 5, 2, 2)
    c(Z.cabeza); rect(-8, -14, 16, 11)
    c(Z.metal); rect(-8, -8, 2, 4); rect(6, -8, 2, 4)
    c(Z.boca); rect(-5, -6, 10, ((V3.hablando or V3.cine.t > 0) and floor(tiempo * 8) % 2 == 0) and 3 or 2)
    c(Z.metal); for k = -4, 3, 2 do rect(k, -6, 1, 2) end
    c(Z.oro); rect(-9, -17, 18, 3)
    for k = -8, 8, 4 do rect(k - 1, -19, 3, 2); rect(k, -21, 1, 2) end
    c(Z.gema); rect(-1, -16, 2, 1); rect(-6, -16, 1, 1); rect(5, -16, 1, 1)
    if not flash then lg.setColor(1, 0.1, 0.1, (0.35 + 0.2 * sin(tiempo * 6)) * a); rect(-7, -13, 6, 6); rect(1, -13, 6, 6) end
    c(Z.rojo); rect(-5, -11, 3, 3); rect(2, -11, 3, 3)
    lg.pop()
end
function V3.dibujarMega(e, x, y)
    local fl = e.flash > 0
    local function c(col) if fl then lg.setColor(1, 0.6, 0.6) else color(col) end end
    c(PAL.h); rect(x + 3, y + 18, 5, 6); rect(x + 12, y + 18, 5, 6)
    c(PAL.k); rect(x + 1, y + 24, 8, 2); rect(x + 11, y + 24, 8, 2)
    c(PAL.g); rect(x + 1, y + 8, 18, 11)
    c(PAL.h); rect(x + 5, y + 10, 10, 6)
    c((floor(tiempo * 4) % 2 == 0) and PAL.y or PAL.o); rect(x + 9, y + 12, 2, 2)
    c(PAL.s); rect(x - 3, y + 9, 4, 9); rect(x + 19, y + 9, 4, 9)
    c(PAL.h); rect(x - 4, y + 17, 5, 4); rect(x + 19, y + 17, 5, 4)
    c(PAL.s); rect(x + 4, y, 12, 8)
    c(PAL.k); rect(x + 5, y + 3, 10, 3)
    local ex = (e.face > 0) and 2 or 0
    c(PAL.r); rect(x + 6 + ex, y + 4, 2, 1); rect(x + 11 + ex, y + 4, 2, 1); rect(x + 9, y - 3, 2, 3)
    lg.setColor(1, 1, 1)
end
V3.DIB = {}
function V3.DIB.minibot(e, x, y) spr("minibot", x, y, e.face < 0) end
function V3.DIB.megabot(e, x, y) V3.dibujarMega(e, x, y) end
function V3.DIB.reyfin(e, x, y) V3.dibujarRey(x + 15, y + 21, 1, e.flash > 0, 1); lg.setColor(1, 1, 1) end

-- ------------------------------------------------------------------ como se mueven
function V3.dentro(e)
    if V3.dd.fase and not LV.vertical then e.x = clamp(e.x, cam.x - 4, cam.x + W - e.w + 4) end
end
function IA.minibot(e, dt)
    e.face = (J.x < e.x) and -1 or 1
    local suelo = e.suelo
    if suelo then
        e.vx = e.face * 38
        e.cd = e.cd - dt
        if e.cd <= 0 then e.cd = 1.2 + rnd() * 1.2; e.vy = -170 end
    end
    if Nivel.moverX(e, e.vx * dt) and suelo then e.vy = -170 end
    tocaSuelo(e, dt)
    V3.dentro(e)
end
function IA.megabot(e, dt)
    local dx = (J.x + J.w / 2) - (e.x + e.w / 2)
    e.face = (dx < 0) and -1 or 1
    local antes = e.suelo
    local vel = 0
    if not antes then vel = e.vx elseif abs(dx) > 34 then vel = e.face * 16 end
    e.vx = vel
    Nivel.moverX(e, vel * dt)
    tocaSuelo(e, dt)
    if e.suelo and not antes and e.t > 0.3 then          -- aterriza: la pantalla tiembla
        G.temblor = max(G.temblor, 0.3); sonar(SFX.boom)
        if e.pisoton then
            e.pisoton = false
            local v = 95 * dif().velB
            local b1 = balaE(e.x - 4, e.y + e.h - 4, -v, 0, "e_onda"); if b1 then b1.r = 3 end
            local b2 = balaE(e.x + e.w + 4, e.y + e.h - 4, v, 0, "e_onda"); if b2 then b2.r = 3 end
        end
    end
    V3.dentro(e)
    if not e.suelo then return end
    e.cd = e.cd - dt
    if e.cd <= 0 then
        e.ataque = (e.ataque or 0) % 3 + 1
        e.cd = 2.3 / dif().fuego
        if e.ataque == 1 then
            for k = -1, 1 do apuntarE(e.x + e.w / 2, e.y + 6, 80, "e_bola", k * 0.25) end
        elseif e.ataque == 2 then
            balaE(e.x + e.w / 2 + e.face * 12, e.y + 18, e.face * 100 * dif().velB, 0, "e_misil")
        else
            e.vy, e.vx, e.pisoton, e.suelo = -230, e.face * 40, true, false
        end
        sonar(SFX.disparo)
    end
end
function IA.reyfin(e, dt)
    if e.huye then e.y = e.y - 50 * dt; if e.y < cam.y - 70 then e.on = false end; return end
    local cx = cam.x + W / 2 - e.w / 2
    if e.entrando then
        e.x = cx
        e.y = e.y + 22 * dt
        if e.y >= cam.y + 26 then e.entrando = false; e.t = 0 end
        return
    end
    e.x = cx + sin(e.t * 0.55) * 62
    e.y = cam.y + 26 + sin(e.t * 1.3) * 6
    e.cd = e.cd - dt
    if e.cd <= 0 then
        e.ataque = (e.ataque or 0) % 4 + 1
        local mx, my = e.x + e.w / 2, e.y + e.h - 6
        if e.ataque == 1 then          -- abanico de 5
            for k = -2, 2 do apuntarE(mx, my, 75, "e_bola", k * 0.22) end
            e.cd = 1.8 / dif().fuego
        elseif e.ataque == 2 then      -- lluvia de misiles de juguete (con aviso)
            for k = 1, 5 do V3.marca(cam.x + 14 + (k - 1) * 43 + rnd() * 10, 0.6 + k * 0.12) end
            e.cd = 2.2
        elseif e.ataque == 3 then      -- rayo de los ojos
            apuntarE(mx - 4, e.y + 10, 120, "e_bola", -0.03); apuntarE(mx + 4, e.y + 10, 120, "e_bola", 0.03)
            e.cd = 1.4 / dif().fuego
        else                           -- llama a 2 MINIBOTS
            V3.soltarRobot("minibot", true); V3.soltarRobot("minibot", false)
            e.cd = 1.6
        end
    end
end

-- ------------------------------------------------------------------ cambios a funciones (se envuelven)
V3.crearBase = Ene.crear
function Ene.crear(tipo, x, y, extra)
    local e = V3.crearBase(tipo, x, y, extra)
    if e then
        e.dd, e.entrando, e.huye, e.ataque, e.pisoton = nil, nil, nil, nil, nil
        if tipo == "megabot" or tipo == "reyfin" then e.hp = e.hp * V3.FUERZA[save.dif]; e.hpMax = e.hp; e.cd = 2 end
        if tipo == "reyfin" then e.entrando = true end
    end
    return e
end
V3.danarBase = Ene.danar
function Ene.danar(e, dmg)
    if e.tipo == "reyfin" or e.tipo == "megabot" then
        if e.entrando or e.huye then e.flash = 0.05; return end
        if dmg > 10 then dmg = 4 end         -- tocarlo con la INVENCIBLE no lo tumba de un golpe
    end
    return V3.danarBase(e, dmg)
end
V3.morirBase = Ene.morir
function Ene.morir(e, premio)
    V3.morirBase(e, premio)
    if premio then V3.alMorir(e) end
end
V3.tomarBase = Item.tomar
function Item.tomar(tipo)
    V3.tomarBase(tipo)
    if tipo == "moneda" then
        if save.alcancia > 0 then           -- ALCANCIA: una moneda extra cada 4 (o cada 2)
            V3.alc = V3.alc + 1
            if V3.alc >= ((save.alcancia >= 2) and 2 or 4) then V3.alc = 0; V3.sumarMonedas(1) end
        end
    elseif tipo == "Q" then
        save.doomsita = save.doomsita + 1
    elseif tipo == "X" then
        V3.megaBomba()
    end
end
V3.reiniciarBase = Jug.reiniciar
function Jug.reiniciar()
    V3.reiniciarBase()
    if save.escDS > 0 then J.escudo = J.escudo + 1 end    -- ESCUDO DOOMSDAY
end
V3.reaparecerBase = Flujo.reaparecer
function Flujo.reaparecer()
    V3.reaparecerBase()
    if not J.muerto and save.escDS > 0 then J.escudo = J.escudo + 1 end
end
V3.cargarBase = Flujo.cargarNivel
function Flujo.cargarNivel(...)
    V3.cargarBase(...)
    local d = V3.dd
    d.fase, d.tNivel, d.revisa, d.lluvia = nil, 0, 10, 0
    d.lluviaT = 60 + rnd() * 40
    V3.borrarMarcas()
    V3.cine.t, V3.flashT = 0, 0
end
V3.camaraBase = Flujo.camara
function Flujo.camara(dt)
    V3.camaraBase(dt)
    if V3.dd.fase and not LV.vertical then cam.x = V3.dd.camX end   -- en el DOOMSDAY la pantalla se queda quieta
end
V3.maxiBase = Dib.maxi
function Dib.maxi()
    V3.maxiBase()
    -- TRAJE DEL REY: corona dorada sobre la cabeza de MAXI
    if save.corona > 0 and not J.muerto and not (J.inv > 0 and G.estado == "juego" and floor(J.inv * 16) % 2 == 0) then
        local x, y = floor(J.x), floor(J.y)
        local sy = J.moto and (y - 3) or (J.agach and (y - 4) or (y - 2))
        lg.setColor(1, 1, 1)
        spr("corona", x + 1, sy - 1)
        if floor(tiempo * 3) % 4 == 0 then color(C.blanco); rect(x + 2 + floor(tiempo * 3) % 3, sy - 1, 1, 1); lg.setColor(1, 1, 1) end
    end
end
V3.comprarBase = Menu.comprar
function Menu.comprar()
    local it = TIENDA[G.gsel]
    if it and it.ds then                    -- cosas EXCLUSIVAS: se pagan con DOOMSITA
        if (save[it.id] or 0) >= 1 then sonar(SFX.no); aviso("YA ES TUYO", C.naranja); return end
        if save.doomsita >= it.ds then
            save.doomsita = save.doomsita - it.ds
            save[it.id] = 1
            sonar(SFX.compra)
            aviso("CONSEGUISTE " .. it.nombre .. "!", C.rosa)
            guardar()
        else
            sonar(SFX.no)
            aviso("TE FALTAN " .. (it.ds - save.doomsita) .. " DOOMSITA", C.rojo)
        end
        return
    end
    return V3.comprarBase()
end

-- ------------------------------------------------------------------ ayudantes
function V3.sumarMonedas(n)
    save.monedas = save.monedas + n; save.totalMonedas = save.totalMonedas + n; G.monedas = G.monedas + n
end
function V3.marca(x, t)
    for i = 1, #V3.marcas do
        local m = V3.marcas[i]
        if not m.on then m.on, m.x, m.t = true, x, t; return end
    end
end
function V3.borrarMarcas() for i = 1, #V3.marcas do V3.marcas[i].on = false end end
function V3.contarDD()
    local n = 0
    for i = 1, ENE.n do if ENE[i].on and ENE[i].dd then n = n + 1 end end
    return n
end
function V3.soltarRobot(tipo, izq)
    if cuantos(ENE) >= 30 then return end
    local x = izq and (cam.x - 8) or (cam.x + W + 2)
    local e
    if tipo == "dron" then
        e = Ene.crear("dron", x, cam.y + 30 + rnd() * 30)
    else
        local gy = Nivel.sueloDebajo(x + 4, cam.y + 20, 40)
        if not gy then x = izq and (cam.x + W + 2) or (cam.x - 8); gy = Nivel.sueloDebajo(x + 4, cam.y + 20, 40) end
        if not gy then return end
        e = Ene.crear(tipo, x, gy - EDEF[tipo].h)
        if e and tipo == "rodabot" then e.vx = (x < cam.x) and 70 or -70 end
    end
    if e then e.dd = true end
    return e
end
function V3.limpiarEjercito(sinRey)
    for i = 1, ENE.n do
        local e = ENE[i]
        if e.on and e.dd and not (sinRey and e.tipo == "reyfin") then Ene.morir(e, false) end
    end
end
function V3.megaBomba()
    for i = 1, ENE.n do
        local e = ENE[i]
        if e.on and not e.d.inofensivo and not e.oculto and enPantalla(e) then
            Ene.danar(e, (e.tipo == "megabot" or e.tipo == "reyfin") and 8 or 99)
        end
    end
    if B.on and B.entrando <= 0 and not B.muriendo then Jefe.danar(6) end
    for i = 1, BALE.n do BALE[i].on = false end
    V3.borrarMarcas()
    G.temblor = 0.45
    V3.flashT = 0.35
    sonar(SFX.boomG)
end
function V3.vivo(e, id) return e and e.on and e.id == id end

-- premios al tumbar enemigos
function V3.alMorir(e)
    local d = V3.dd
    if e.tipo == "caja" and rnd() < 0.06 then Item.crear("X", e.x, e.y - 4) end
    if e.dd and e.tipo ~= "reyfin" and rnd() < 0.35 then Item.crear("Q", e.x + e.w / 2 - 3, e.y) end
    if e.tipo == "megabot" then
        for k = 1, 3 do explosion(e.x + rnd() * e.w, e.y + rnd() * e.h, 10, true) end
        G.temblor = 0.5
        sonar(SFX.boomG)
        Item.crear("X", e.x + 2, e.y); Item.crear("V", e.x + 10, e.y)
        for k = 1, 3 do Item.crear("Q", e.x + k * 5, e.y) end
        d.megaVencido = true
        popup(e.x - 14, e.y - 10, "MEGABOT VENCIDO!", C.naranja)
    elseif e.tipo == "reyfin" then
        for k = 1, 5 do explosion(e.x + rnd() * e.w, e.y + rnd() * e.h, 12, true) end
        G.temblor = 0.8
        sonar(SFX.boomG)
        for k = 1, 8 do Item.crear("Q", e.x + rnd() * e.w, e.y + 10) end
        Item.crear("V", e.x + 12, e.y + 10)
        V3.sumarMonedas(V3.PREMIO_REY)
        save.reyes = save.reyes + 1
        V3.limpiarEjercito()
        vaciar(BALE)
        V3.borrarMarcas()
        d.fase, d.t = "fin2", 5
        V3.escena("NOOO! PERDI!", "VOLVERE...", 3.5)
        guardar()
    end
end

-- ------------------------------------------------------------------ DOOMSDAY
function V3.forzarDoomsday()
    local d = V3.dd
    if not LV or d.fase or G.estado ~= "juego" then return end
    LV.ddHecho = true
    d.fase, d.t, d.sirena, d.spawn, d.mis = "aviso", V3.DD_AVISO, 0, 1.5, 1.5
    d.mega, d.megaId, d.megaVencido, d.rey, d.reyId, d.premio = nil, 0, false, nil, 0, 0
    d.camX = cam.x
    vaciar(BALE)
    G.aviso = nil
    G.temblor = 0.5
    tocarMusica("jefe")
end
-- es raro: se revisa cada 10 seg, despues de 40 seg en la mision, 12% (una vez por mision como mucho)
function V3.revisar(dt)
    local d = V3.dd
    d.tNivel = (d.tNivel or 0) + dt
    if d.fase or LV.ddHecho or B.on or G.jefeHecho or LV.moto or LV.vertical or J.muerto or G.estado ~= "juego" then return end
    d.revisa = (d.revisa or 10) - dt
    if d.revisa > 0 then return end
    d.revisa = 10
    if d.tNivel < 40 or cam.x > LV.arenaX - 260 then return end
    if (G.modo == "arcade" or (G.etapa or 1) >= 2) and rnd() < 0.12 then V3.forzarDoomsday() end
end
function V3.terminarDD()
    V3.dd.fase = nil
    G.ambT = 4
    tocarMusica("accion")
end
function V3.perderDD()        -- perder una vida en el DOOMSDAY: se acaba (sin premio)
    V3.limpiarEjercito()
    V3.borrarMarcas()
    V3.cine.t = 0
    V3.terminarDD()
    aviso("EL DOOMSDAY TE GANO ESTA VEZ", C.naranja, 3)
end
function V3.ganarDD()
    local d = V3.dd
    V3.limpiarEjercito()
    vaciar(BALE)
    V3.borrarMarcas()
    local m = V3.PREMIO_MON + (d.megaVencido and V3.PREMIO_MEGA or 0)
    V3.sumarMonedas(m)
    G.puntos = G.puntos + 5000
    save.doomsday = save.doomsday + 1
    save.doomsita = save.doomsita + 5
    d.premio = m
    d.fase, d.t = "fin", 4.5
    G.aviso = nil
    sonar(SFX.victoria)
    guardar()
end
function V3.actualizarDD(dt)
    local d = V3.dd
    if not d.fase then return end
    if J.muerto and (d.fase == "aviso" or d.fase == "activo" or d.fase == "rey") then V3.perderDD(); return end
    G.ambT = max(G.ambT, 3)
    d.t = d.t - dt
    if d.fase == "aviso" then
        G.aviso = nil
        d.sirena = d.sirena - dt
        if d.sirena <= 0 then d.sirena = 1.1; sonar(SFX.sirena) end
        G.temblor = max(G.temblor, 0.06)
        if d.t <= 0 then
            d.fase, d.t = "activo", V3.DD_DURACION
            aviso("SOBREVIVE A LA INVASION!", C.rojo, 2.5)
            sonar(SFX.alarma)
        end
    elseif d.fase == "activo" then
        local pasado = V3.DD_DURACION - d.t
        d.spawn = d.spawn - dt
        if d.spawn <= 0 then              -- el ejercito de robots
            d.spawn = (1.9 - min(0.7, pasado * 0.02)) / dif().dens
            if V3.contarDD() < 9 then
                local r = rnd()
                local tipo = (r < 0.45) and "minibot" or ((r < 0.65) and "soldabot" or ((r < 0.8) and "rodabot" or "dron"))
                V3.soltarRobot(tipo, rnd() < 0.5)
            end
        end
        d.mis = d.mis - dt
        if d.mis <= 0 then                -- lluvia de misiles de juguete (siempre con aviso rojo)
            d.mis = max(0.6, 1.3 - pasado * 0.014)
            V3.marca(clamp(J.x + J.w / 2 + (rnd() - 0.5) * 120, cam.x + 8, cam.x + W - 8), 0.9)
        end
        if not d.mega and pasado >= 12 then   -- el robot gigante
            d.mega = Ene.crear("megabot", cam.x + ((J.x - cam.x < W / 2) and (W - 40) or 20), cam.y - 30)
            if d.mega then d.mega.dd = true; d.megaId = d.mega.id end
            aviso("CUIDADO: MEGABOT!", C.naranja, 2.5)
            sonar(SFX.alarma)
        end
        if d.t <= 0 then V3.ganarDD() end
    elseif d.fase == "fin" then
        if d.t <= 0 then
            d.fase, d.t = "rey", V3.REY_TIEMPO
            d.rey = Ene.crear("reyfin", cam.x + W / 2 - 15, cam.y - 40)
            if d.rey then d.rey.dd = true; d.reyId = d.rey.id else V3.terminarDD(); return end
            V3.escena("NADIE ESCAPA DEL", "REY DEL FIN!", 3)
            sonar(SFX.alarma)
        end
    elseif d.fase == "rey" then
        if not V3.vivo(d.rey, d.reyId) then V3.terminarDD(); return end
        if d.t <= 0 then
            d.rey.huye = true
            V3.limpiarEjercito(true)
            vaciar(BALE)
            V3.borrarMarcas()
            V3.escena("ME VOY... POR", "AHORA!", 3)
            V3.terminarDD()
        end
    elseif d.fase == "fin2" then
        if d.t <= 0 then V3.terminarDD() end
    end
end
function V3.actualizarMarcas(dt)
    for i = 1, #V3.marcas do
        local m = V3.marcas[i]
        if m.on then
            m.t = m.t - dt
            if m.t <= 0 then
                m.on = false
                balaE(m.x, cam.y - 6, 0, 70, "e_jmisil", 200)
            end
        end
    end
end
-- LLUVIA DE MONEDAS: de vez en cuando caen monedas del cielo por 6 segundos
function V3.lluvia(dt)
    local d = V3.dd
    if d.fase or B.on or G.estado ~= "juego" then return end
    if (d.lluvia or 0) > 0 then
        d.lluvia = d.lluvia - dt
        d.lluviaSig = (d.lluviaSig or 0) - dt
        if d.lluviaSig <= 0 then d.lluviaSig = 0.22; Item.crear("moneda", cam.x + 10 + rnd() * (W - 20), cam.y + 16) end
        return
    end
    d.lluviaT = (d.lluviaT or 70) - dt
    if d.lluviaT <= 0 then
        d.lluviaT = 75 + rnd() * 40
        d.lluvia, d.lluviaSig = 6, 0
        aviso("LLUVIA DE MONEDAS!", C.amarillo, 2)
        sonar(SFX.moneda)
    end
end
-- ESCENAS DE CINE: barras negras, EL REY DEL FIN hablando y la pantalla que tiembla
function V3.escena(l1, l2, dur)
    local c = V3.cine
    c.l1, c.l2, c.dur, c.t = l1, l2, dur, dur
    G.temblor = max(G.temblor, 0.35)
end
function V3.actualizar(dt)
    if not LV then return end
    V3.revisar(dt)
    V3.actualizarDD(dt)
    V3.actualizarMarcas(dt)
    V3.lluvia(dt)
    local c = V3.cine
    if c.t > 0 then
        c.t = c.t - dt
        if floor(c.t * 2) ~= floor((c.t + dt) * 2) then G.temblor = max(G.temblor, 0.12) end
    end
    if V3.flashT > 0 then V3.flashT = V3.flashT - dt end
end

-- ------------------------------------------------------------------ dibujo encima del juego
function V3.barrasCine(k)
    local h = floor(26 * k)
    color(C.negro); rect(0, 0, W, h); rect(0, H - h - 14, W, h + 14)
end
function V3.dibujarCine()
    local c = V3.cine
    if c.t <= 0 then return end
    local k = min(1, (c.dur - c.t) * 4, c.t * 4)
    V3.barrasCine(k)
    if k < 0.9 then return end
    texto("EL REY DEL FIN:", 4, 9, 1, C.azul)
    V3.dibujarRey(22, H - 18, 1, false, 1)
    local t2 = (textoAncho(c.l1, 2) <= W - 46 and textoAncho(c.l2, 2) <= W - 46) and 2 or 1
    texto(c.l1, 42, H - 36, t2, C.blanco)
    texto(c.l2, 42, H - 36 + 7 * t2, t2, C.amarillo)
end
function V3.barraVida(e, nombre, col)
    color(C.negro, 0.6); rect(18, 187, 164, 11)
    color(C.oscuro); rect(20, 193, 160, 3)
    color(e.flash > 0 and C.blanco or col); rect(20, 193, floor(160 * max(0, e.hp / e.hpMax)), 3)
    textoCentroEn(nombre, 100, 187, C.blanco)
end
function V3.panel(y, h)
    color(C.negro, 0.65); rect(6, y, W - 12, h)
    color(C.rojo); rect(6, y, W - 12, 1); rect(6, y + h - 1, W - 12, 1)
end
function V3.dibujarHUD()
    local d = V3.dd
    V3.hablando = false
    -- avisos rojos donde va a caer un misil de juguete
    for i = 1, #V3.marcas do
        local m = V3.marcas[i]
        if m.on then
            local x = floor(m.x - cam.x)
            color(C.rojo, 0.12 + 0.08 * sin(tiempo * 20)); rect(x - 3, 12, 7, H - 12)
            if floor(m.t * 8) % 2 == 0 then
                color(C.rojo); rect(x - 3, 13, 7, 2); rect(x - 2, 15, 5, 1); rect(x - 1, 16, 3, 1); rect(x, 17, 1, 1)
            end
        end
    end
    if V3.flashT > 0 then lg.setColor(1, 1, 1, V3.flashT * 2); rect(0, 0, W, H) end
    local f = d.fase
    if f == "aviso" and d.t > 2 then
        -- escena de cine: llega EL REY DEL FIN: "HA LLEGADO EL DOOMSDAY"
        local a = min(1, (V3.DD_AVISO - d.t) * 2)
        V3.barrasCine(min(1, (V3.DD_AVISO - d.t) * 4))
        V3.hablando = true
        V3.dibujarRey(W / 2, 84 + floor(sin(tiempo * 2) * 2), 2.3, false, a)
        textoCentro("HA LLEGADO EL DOOMSDAY", 133, 2, C.negro, a)
        textoCentro("HA LLEGADO EL DOOMSDAY", 132, 2, (floor(tiempo * 6) % 2 == 0) and C.rojo or C.amarillo, a)
        textoCentro("EL REY DEL FIN", 9, 1, C.azul, a)
    elseif f == "aviso" then
        if floor(tiempo * 6) % 2 == 0 then lg.setColor(1, 0.05, 0.05, 0.28); rect(0, 0, W, H) end
        local t1 = (textoAncho("!! DOOMSDAY !!", 3) > W - 6) and 2 or 3
        textoCentroSombra("!! DOOMSDAY !!", 62, (floor(tiempo * 8) % 2 == 0) and C.rojo or C.amarillo, t1)
        textoCentroSombra("INVASION DE ROBOTS", 92, C.blanco)
        textoCentroSombra("CUIDADO CON LOS MISILES DEL CIELO", 102, C.cian)
        local n = math.ceil(d.t)
        if V3.cd.a ~= n then V3.cd.a = n; V3.cd.as = "EMPIEZA EN " .. n end
        textoCentroSombra(V3.cd.as, 114, C.naranja)
    elseif f == "activo" then
        lg.setColor(1, 0.1, 0.1, 0.35 + 0.25 * sin(tiempo * 5))
        rect(0, 11, W, 2); rect(0, H - 2, W, 2); rect(0, 11, 2, H); rect(W - 2, 11, 2, H)
        if d.t < 5 and floor(tiempo * 4) % 2 == 0 then lg.setColor(1, 0.1, 0.1, 0.1); rect(0, 0, W, H) end
        local n = max(0, math.ceil(d.t))
        if V3.cd.n ~= n then V3.cd.n = n; V3.cd.s = "DOOMSDAY " .. floor(n / 60) .. ":" .. string.format("%02d", n % 60) end
        textoCentroSombra(V3.cd.s, 14, (n <= 10 and floor(tiempo * 6) % 2 == 0) and C.blanco or C.rojo)
        if V3.vivo(d.mega, d.megaId) then V3.barraVida(d.mega, "MEGABOT", C.naranja) end
    elseif f == "fin" then
        V3.panel(58, 58)
        textoCentroSombra("SOBREVIVISTE AL DOOMSDAY", 62, ARCOIRIS[floor(tiempo * 8) % 6 + 1])
        if V3.cd.po ~= d.premio then V3.cd.po = d.premio; V3.cd.ps = "+" .. d.premio .. " MONEDAS  +5000 PUNTOS" end
        textoCentroSombra(V3.cd.ps, 74, C.amarillo)
        textoCentroSombra("+5 DOOMSITA", 84, C.rosa)
        textoCentroSombra(d.megaVencido and "MEGABOT VENCIDO!" or "EL MEGABOT SE ROMPIO", 94, C.naranja)
        textoCentroSombra("CUIDADO: BAJA EL REY DEL FIN!", 105, (floor(tiempo * 4) % 2 == 0) and C.rojo or C.amarillo)
    elseif f == "rey" then
        if V3.vivo(d.rey, d.reyId) and not d.rey.entrando then
            V3.barraVida(d.rey, "REY DEL FIN", C.azul)
            local n = max(0, math.ceil(d.t))
            if V3.cd.r ~= n then V3.cd.r = n; V3.cd.rs = tostring(n) end
            texto(V3.cd.rs, 186, 188, 1, C.gris)
        end
    elseif f == "fin2" then
        V3.panel(58, 46)
        textoCentroSombra("DERROTASTE AL REY DEL FIN", 62, ARCOIRIS[floor(tiempo * 8) % 6 + 1])
        textoCentroSombra("+" .. V3.PREMIO_REY .. " MONEDAS  +20000 PUNTOS", 74, C.amarillo)
        textoCentroSombra("Y MUCHA DOOMSITA!", 84, C.rosa)
        textoCentroSombra("ERES EL HEROE DEL MUNDO!", 94, C.cian)
    end
    V3.dibujarCine()
    lg.setColor(1, 1, 1)
end
-- en el titulo: cuantos DOOMSDAY sobreviviste y tu DOOMSITA
function V3.dibujarTitulo()
    textoSombra("DOOMSDAY", 145, 96, C.rojo)
    textoSombra("X" .. save.doomsday, 145, 104, C.blanco)
    lg.setColor(1, 1, 1); spr("cap_Q", 145, 113)
    textoSombra(tostring(save.doomsita), 154, 114, C.rosa)
end
-- en el garaje: tu DOOMSITA y el precio de lo exclusivo
function V3.garajeArriba()
    lg.setColor(1, 1, 1); spr("cap_Q", 128, 6)
    texto(tostring(save.doomsita), 137, 7, 1, C.rosa)
end
function V3.precioDS(it, y)
    lg.setColor(1, 1, 1); spr("cap_Q", 165, y - 2)
    texto(tostring(it.ds), 175, y, 1, (save.doomsita >= it.ds) and C.rosa or C.rojo)
end

-- =====================================================================
-- (3.0) MAS COSAS (segunda ronda de la 3.0): enemigo HELIBOT, mini jefe TANQUEBOT, capsula CAMARA LENTA,
-- RADAR de jaulas en el garaje y polvo al correr y caer. Tambien: las monedas del nivel se ordenan una vez
-- y solo se revisan las que estan cerca (antes se revisaban TODAS, dos veces en cada cuadro).
-- =====================================================================
EDEF.helibot   = {w = 13, h = 9,  hp = 3,  pts = 150,  mon = 1}
EDEF.tanquebot = {w = 24, h = 15, hp = 30, pts = 2500, mon = 6, grav = true}
Ene.CONSEJO.helibot = "HELIBOT: SUELTA BOMBAS DESDE ARRIBA"
NOMBRE_CAP.Z = "CAMARA LENTA!"
Dib.CAPS[#Dib.CAPS + 1] = {"Z", "CAMARA LENTA"}
table.insert(TIENDA, 11, {id = "radar", nombre = "RADAR", desc = "UNA FLECHA TE DICE DONDE HAY JAULAS", max = 1, precios = {130}})
V3.lento, V3.polvoT, V3.aire, V3.radarT, V3.tanqueHecho = 0, 0, 0, 0, false
V3.radar = {on = false, x = 0, y = 0, m = -1, s = ""}

V3.spritesBase = V3.sprites
function V3.sprites(defSpr, defPint, pcirc, pglifo)
    V3.spritesBase(defSpr, defPint, pcirc, pglifo)
    defSpr("helibot", {".............", "......k......", "...kkkkkkk...", "..kbbbbbbbk..", "kkbbbkcwkbbk.",
                       "khbbbbkkkbbk.", "..kbbbbbbbk..", "...kk...kk...", "..kkkk.kkkk.."})
    defSpr("tanquebot", {"..........kkkk..........", ".........kGGGGk.........", "...kkkkkkGkrrkGkkkkkkkk.",
                         "...kDDDDDGGGGGGkGGGGGGsk", "..kGGGGGGGGGGGGGkkkkkkkk", ".kGGGGlGGGGGGlGGGGk......",
                         ".kGGGGGGGGGGGGGGGGk.....", "kDDDDDDDDDDDDDDDDDDk....", "khhhhhhhhhhhhhhhhhhhk...",
                         "khkkhkkhkkhkkhkkhkkhk...", "khsshsshsshsshsshsshk...", "khkkhkkhkkhkkhkkhkkhk...",
                         ".khhhhhhhhhhhhhhhhhk....", "..kkkkkkkkkkkkkkkkk.....", "........................"})
    defPint("cap_Z", 11, 11, function()
        pcirc(5.5, 5.5, 5.5, PAL.k); pcirc(5.5, 5.5, 4.5, PAL.b); pcirc(4.5, 4, 2, PAL.w, 0.55)
        pglifo("Z", 4, 3, PAL.k)
    end)
end

-- HELIBOT: vuela arriba de MAXI y suelta bombas (con aviso: parpadea antes de soltar)
function IA.helibot(e, dt)
    local dx = (J.x + J.w / 2) - (e.x + e.w / 2)
    e.vx = e.vx + clamp(dx * 2, -60, 60) * dt
    e.vx = clamp(e.vx, -45, 45)
    e.x = e.x + e.vx * dt
    e.y = e.y + ((cam.y + 34 + sin(e.t * 2) * 5) - e.y) * min(1, 2 * dt)
    e.cd = e.cd - dt
    if e.cd < 0.35 then e.flash = 0.05 end
    if e.cd <= 0 and enPantalla(e) then
        e.cd = 2.2 / dif().fuego
        balaE(e.x + e.w / 2, e.y + e.h, e.vx * 0.5, 10, "e_bomba", 260)
    end
end
V3.DIB.helibot = function(e, x, y)
    spr("helibot", x, y, e.vx < 0)
    color(PAL.k)
    local a = floor(e.t * 24) % 2
    rect(x + 1 + a * 2, y, 11 - a * 4, 1)
    lg.setColor(1, 1, 1)
end

-- TANQUEBOT: mini jefe; dispara balas de canon y lanza bombas en arco
function IA.tanquebot(e, dt)
    local dx = (J.x + J.w / 2) - (e.x + e.w / 2)
    e.face = (dx < 0) and -1 or 1
    local vel = 0
    if abs(dx) > 70 then vel = e.face * 22 elseif abs(dx) < 40 then vel = -e.face * 14 end
    if e.x + e.w > cam.x + W + 10 then vel = -22 end
    Nivel.moverX(e, vel * dt)
    e.rot = e.rot + vel * dt * 0.3
    tocaSuelo(e, dt)
    if not enPantalla(e) then return end
    e.cd = e.cd - dt
    if e.cd <= 0 then
        e.ataque = (e.ataque or 0) % 3 + 1
        local bx = (e.face > 0) and (e.x + e.w) or e.x
        if e.ataque == 3 then
            for k = 1, 2 do balaE(e.x + e.w / 2, e.y, e.face * (40 + k * 25), -170, "e_bomba", 260) end
            e.cd = 2 / dif().fuego
        else
            balaE(bx, e.y + 4, e.face * 110 * dif().velB, 0, "e_misil")
            e.cd = 1.3 / dif().fuego
        end
        sonar(SFX.disparo)
    end
end
V3.DIB.tanquebot = function(e, x, y)
    spr("tanquebot", x, y, e.face < 0)
    if e.cd < 0.3 then color(C.naranja); rect((e.face > 0) and (x + e.w) or (x - 2), y + 3, 2, 2) end
    lg.setColor(1, 1, 1)
end
function V3.revisarTanque(dt)
    if V3.tanqueHecho or LV.vertical or LV.moto or B.on or V3.dd.fase then return end
    if (V3.dd.tNivel or 0) < 35 or cam.x > LV.arenaX - 260 then return end
    local x = cam.x + W + 2
    local gy = Nivel.sueloDebajo(x + 12, cam.y + 20, 40)
    if not gy then return end
    V3.tanqueHecho = true
    local e = Ene.crear("tanquebot", x, gy - EDEF.tanquebot.h)
    if not e then return end
    e.hp = e.hp * V3.FUERZA[save.dif]; e.hpMax = e.hp; e.cd = 2
    V3.tanque, V3.tanqueId = e, e.id
    aviso("!! LLEGA EL TANQUEBOT !!", C.naranja, 2.5)
    G.temblor = max(G.temblor, 0.3)
    sonar(SFX.sirena or SFX.boom)
end
-- el HELIBOT sale con los refuerzos (en misiones normales y no en la moto)
V3.ambT = 14
function V3.revisarHeli(dt)
    if LV.moto or B.on or V3.dd.fase or LV.vertical then return end
    V3.ambT = V3.ambT - dt
    if V3.ambT > 0 then return end
    V3.ambT = 16 + rnd() * 10
    if cuantos(ENE) < 24 then Ene.crear("helibot", (rnd() < 0.5) and (cam.x - 14) or (cam.x + W + 2), cam.y + 20) end
end

-- CAMARA LENTA: los enemigos, sus balas y el jefe van a la mitad por 8 segundos
V3.eneActBase = Ene.actualizar
function Ene.actualizar(dt) return V3.eneActBase((V3.lento > 0) and dt * 0.5 or dt) end
V3.eneBalBase = Ene.actualizarBalas
function Ene.actualizarBalas(dt) return V3.eneBalBase((V3.lento > 0) and dt * 0.5 or dt) end
V3.jefeActBase = Jefe.actualizar
function Jefe.actualizar(dt) return V3.jefeActBase((V3.lento > 0) and dt * 0.5 or dt) end
V3.tomarBase2 = Item.tomar
function Item.tomar(tipo)
    V3.tomarBase2(tipo)
    if tipo == "Z" then V3.lento = 8 end
end
V3.alMorirBase = V3.alMorir
function V3.alMorir(e)
    V3.alMorirBase(e)
    if (e.tipo == "caja" and rnd() < 0.08) or (not e.dd and e.tipo ~= "jaula" and rnd() < 0.02) then Item.crear("Z", e.x, e.y - 4) end
    if e.tipo == "tanquebot" then
        for k = 1, 3 do explosion(e.x + rnd() * e.w, e.y + rnd() * e.h, 10, true) end
        G.temblor = 0.5
        sonar(SFX.boomG)
        Item.crear("V", e.x + 4, e.y); Item.crear((rnd() < 0.5) and "Z" or "X", e.x + 14, e.y)
        V3.sumarMonedas(50)
        popup(e.x - 14, e.y - 10, "TANQUEBOT VENCIDO!", C.naranja)
    end
end
V3.danarBase2 = Ene.danar
function Ene.danar(e, dmg)
    if e.tipo == "tanquebot" and dmg > 10 then dmg = 4 end   -- con la INVENCIBLE no cae de un golpe
    return V3.danarBase2(e, dmg)
end

-- POLVO al correr y al caer (usa las particulas que ya hay: no crea nada nuevo)
function V3.polvo(dt)
    if J.muerto then return end
    if not J.suelo then V3.aire = V3.aire + dt; return end
    local px, py = J.x + J.w / 2, J.y + J.h
    if V3.aire > 0.3 then
        for k = -2, 2 do if k ~= 0 then particula(px + k * 2, py - 1, k * 14, -12 - rnd() * 10, 0.35, C.gris, 1, 40) end end
    end
    V3.aire = 0
    V3.polvoT = V3.polvoT - dt
    if abs(J.vx) > 40 and V3.polvoT <= 0 then
        V3.polvoT = 0.12
        particula(px - ((J.vx > 0) and 4 or -4), py - 1, -J.vx * 0.15, -8 - rnd() * 8, 0.3, C.gris, 1, 30)
    end
end

-- RADAR: busca la siguiente jaula que no has rescatado (dos veces por segundo, no en cada cuadro)
function V3.revisarRadar(dt)
    local r = V3.radar
    V3.radarT = V3.radarT - dt
    if V3.radarT > 0 then return end
    V3.radarT = 0.5
    r.on = false
    if save.radar < 1 or LV.vertical or B.on then return end
    local sp = LV.spawns
    for i = LV.si, #sp do
        local s = sp[i]
        if s.tipo == "jaula" and not G.rescatadas[s.x * 1000 + s.y] then
            r.on, r.x, r.y = true, s.x, s.y
            local m = floor((s.x - J.x) / TS)
            if m ~= r.m then r.m = m; r.s = "JAULA " .. m .. "M" end
            return
        end
    end
end
function V3.dibujarRadar()
    local r = V3.radar
    if not r.on or r.x < cam.x + W then return end
    local y = clamp(floor(r.y - cam.y) - 8, 30, H - 40)
    local a = 0.6 + 0.4 * sin(tiempo * 6)
    color(C.negro, 0.5); rect(W - 11 - textoAncho(r.s), y - 3, textoAncho(r.s) + 4, 7)
    color(C.verde, a)
    rect(W - 6, y - 3, 2, 7); rect(W - 4, y - 2, 1, 5); rect(W - 3, y - 1, 1, 3); rect(W - 2, y, 1, 1)
    texto(r.s, W - 9 - textoAncho(r.s), y - 2, 1, C.verde, a)
end

V3.actualizarBase2 = V3.actualizar
function V3.actualizar(dt)
    V3.actualizarBase2(dt)
    if not LV then return end
    if V3.lento > 0 then V3.lento = V3.lento - dt end
    V3.revisarTanque(dt)
    V3.revisarHeli(dt)
    V3.revisarRadar(dt)
    V3.polvo(dt)
end
V3.hudBase2 = V3.dibujarHUD
function V3.dibujarHUD()
    if V3.lento > 0 then
        lg.setColor(0.3, 0.6, 1, 0.35 + 0.15 * sin(tiempo * 4))
        rect(0, 11, W, 2); rect(0, H - 2, W, 2); rect(0, 11, 2, H); rect(W - 2, 11, 2, H)
        local n = math.ceil(V3.lento)
        if V3.cd.l ~= n then V3.cd.l = n; V3.cd.ls = "LENTO " .. n end
        textoSombra(V3.cd.ls, 4, 24, C.cian)
    end
    if V3.vivo(V3.tanque, V3.tanqueId) and not V3.dd.fase and not B.on then V3.barraVida(V3.tanque, "TANQUEBOT", C.verde) end
    V3.dibujarRadar()
    V3.hudBase2()
end

-- OPTIMIZACION: monedas del nivel ordenadas de izquierda a derecha (una vez al cargar)
function V3.ordenarMonedas()
    local m = LV.monedas
    for i = 1, #m do m[i].x0 = m[i].x end
    table.sort(m, function(a, b) return a.x0 < b.x0 end)
end
-- primera moneda con x0 >= x (busqueda rapida, sin recorrer todas)
function V3.primeraMoneda(m, x)
    local a, b = 1, #m + 1
    while a < b do
        local c = floor((a + b) / 2)
        if m[c].x0 < x then a = c + 1 else b = c end
    end
    return a
end
V3.cargarBase2 = Flujo.cargarNivel
function Flujo.cargarNivel(...)
    V3.cargarBase2(...)
    V3.ordenarMonedas()
    V3.lento, V3.aire, V3.radarT, V3.tanqueHecho, V3.tanque = 0, 0, 0, false, nil
    V3.ambT = 14 + rnd() * 8
end

-- =====================================================================
-- (menu) TITULO NUEVO, como el de EXCAVABOT (Maximo lo pidio): la ciudad de fondo con MAXI disparando,
-- su DRON AMIGO, un dron enemigo y un SOLDABOT que recibe los tiros; logo con letras que suben y bajan,
-- cada opcion en su panel con flechas > <, barra de progreso y la version chiquita.
-- Nada se crea en cada cuadro: los textos se arman solo cuando cambian y las balas y chispas se reusan.
-- =====================================================================
MENU3 = MENU3 or {}   -- (menu) todo lo nuevo vive aqui (el archivo ya casi llega a 200 locales)
MENU3.SUB = "RESCATA A LOS MINIMAXI"   -- (menu)
MENU3.balas, MENU3.chispas = {}, {}   -- (menu) se crean una vez
for k = 1, 4 do MENU3.balas[k] = {on = false, x = 0, y = 0} end
for k = 1, 24 do MENU3.chispas[k] = {vida = 0, x = 0, y = 0, vx = 0, vy = 0, col = C.amarillo} end
MENU3.etq, MENU3.etqX, MENU3.petq = {}, {}, {}
MENU3.tiro, MENU3.fogon, MENU3.golpe, MENU3.sucio = 0.5, 0, 0, true
MENU3.CHISPAS_COL = {C.amarillo, C.naranja, C.blanco, C.rojo}

-- (menu) textos de las opciones: solo se arman cuando cambia la dificultad, el sonido o la musica
function MENU3.etiquetas()
    local k = save.dif * 100 + (save.sonido and 10 or 0) + (save.musica and 1 or 0)
    if k == MENU3.clave then return end
    MENU3.clave = k
    for i, op in ipairs(TITULO_OPS) do
        local txt = op
        if op == "DIFICULTAD" then txt = "< " .. DIF[save.dif].nombre .. " >"
        elseif op == "SONIDO" then txt = "SONIDO: " .. (save.sonido and "SI" or "NO")
        elseif op == "MUSICA" then txt = "MUSICA: " .. (save.musica and "SI" or "NO") end
        MENU3.etq[i] = txt
        MENU3.etqX[i] = floor((W - textoAncho(txt)) / 2)
    end
end
-- (menu) barra de abajo: monedas, estrellas y record del arcade (se arma solo si cambia)
function MENU3.textoBarra()
    if not MENU3.sucio and MENU3.bm == save.monedas and MENU3.ba == save.arcadeRec and MENU3.bd == save.desbloq then return end
    MENU3.sucio, MENU3.bm, MENU3.ba, MENU3.bd = false, save.monedas, save.arcadeRec, save.desbloq
    local e = 0
    for i = 1, NETAPAS do e = e + estrellasDe(i) end
    MENU3.barra = "MONEDAS " .. min(99999, save.monedas) .. "   ESTRELLAS " .. e .. "/" .. (NETAPAS * 3) .. "   ARCADE " .. save.arcadeRec
    if textoAncho(MENU3.barra) > W - 4 then MENU3.barra = "$" .. min(99999, save.monedas) .. "  ESTRELLAS " .. e .. "/" .. (NETAPAS * 3) .. "  ARCADE " .. save.arcadeRec end
    MENU3.barraX = floor((W - textoAncho(MENU3.barra)) / 2)
    MENU3.dd = "X" .. save.doomsday
    MENU3.ds = tostring(save.doomsita)
    MENU3.dk1, MENU3.dk2 = save.doomsday, save.doomsita
end
MENU3.abrirBase = Menu.abrirTitulo
function Menu.abrirTitulo(...)   -- (menu) al volver al titulo se rehace la barra (estrellas nuevas)
    MENU3.sucio = true
    return MENU3.abrirBase(...)
end

-- (menu) logo: cada letra sube y baja con su sombra, colores de arcoiris
function MENU3.logo(s, y, t)
    local x = floor((W - textoAncho(s, t)) / 2)
    for i = 1, #s do
        local ch = s:sub(i, i)
        local dy = floor(sin(tiempo * 3 + i * 0.8) * 2)
        texto(ch, x + 1, y + dy + 2, t, C.negro, 0.6)
        texto(ch, x, y + dy, t, ARCOIRIS[(i - 1) % 6 + 1])
        x = x + (#glifo(ch)[1] + 1) * t
    end
end

function MENU3.chispa(x, y, n)
    for _, p in ipairs(MENU3.chispas) do
        if n <= 0 then return end
        if p.vida <= 0 then
            p.vida = 0.25 + rnd() * 0.35
            p.x, p.y = x, y
            p.vx, p.vy = (rnd() - 0.8) * 70, (rnd() - 0.7) * 60
            p.col = MENU3.CHISPAS_COL[rnd(1, #MENU3.CHISPAS_COL)]
            n = n - 1
        end
    end
end

-- (menu) la escena animada del titulo (MAXI le dispara a un SOLDABOT)
function MENU3.escena(dt)
    -- suelo de la ciudad
    color(TEMAS[3].fill); rect(0, 172, W, 28)
    color(TEMAS[3].top); rect(0, 172, W, 3)
    color(TEMAS[3].dark); for i = 0, 24 do rect(i * 8 + 3, 176, 1, 24) end
    -- SOLDABOT que camina de un lado a otro
    local sx = 160 + floor(sin(tiempo * 0.7) * 10)
    local sh = ART.h["soldabot1"] * 2
    lg.setColor(1, 1, 1)
    if MENU3.golpe > 0 then lg.setColor(1, 0.55, 0.55) end
    sprE((floor(tiempo * 4) % 2 == 0) and "soldabot1" or "soldabot2", sx, 172 - sh, 2, true)
    -- MAXI con su arma
    local by = 129 - floor(abs(sin(tiempo * 2)) * 2)
    lg.setColor(1, 1, 1)
    sprE("maxi", 10, by - 8, 3)
    color(PAL.d); rect(16, by + 31, 7, 9); rect(28, by + 31, 7, 9)
    color(PAL.k); rect(14, by + 40, 10, 3); rect(27, by + 40, 10, 3)
    color(PAL.k); rect(33, by + 20, 22, 6); color(PAL.g); rect(35, by + 22, 18, 2)
    -- dispara cada rato
    MENU3.tiro = MENU3.tiro - dt
    if MENU3.tiro <= 0 then
        MENU3.tiro = 0.55 + rnd() * 0.5
        for _, b in ipairs(MENU3.balas) do
            if not b.on then b.on, b.x, b.y = true, 56, by + 21; MENU3.fogon = 0.07; break end
        end
    end
    if MENU3.fogon > 0 then
        MENU3.fogon = MENU3.fogon - dt
        color(C.amarillo); rect(55, by + 20, 4, 4); color(C.blanco); rect(56, by + 21, 2, 2)
    end
    for _, b in ipairs(MENU3.balas) do
        if b.on then
            b.x = b.x + 170 * dt
            color(C.naranja, 0.6); rect(floor(b.x) - 4, floor(b.y), 4, 2)
            color(C.amarillo); rect(floor(b.x), floor(b.y), 3, 2)
            if b.x >= sx + 4 then
                b.on = false
                MENU3.golpe = 0.1
                MENU3.chispa(sx + 4, b.y, 6)
            end
        end
    end
    if MENU3.golpe > 0 then MENU3.golpe = MENU3.golpe - dt end
    -- el DRON AMIGO de MAXI y un dron enemigo
    lg.setColor(1, 1, 1)
    sprE("dron_amigo", 24 + floor(sin(tiempo * 1.3) * 6), 100 + floor(sin(tiempo * 2.6) * 3), 2)
    sprE((floor(tiempo * 8) % 2 == 0) and "dron1" or "dron2", 162 + floor(sin(tiempo * 0.8) * 10), 64 + floor(sin(tiempo * 1.6) * 4), 2)
    -- chispas (tope de 24)
    for _, p in ipairs(MENU3.chispas) do
        if p.vida > 0 then
            p.vida = p.vida - dt
            p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
            p.vy = p.vy + 120 * dt
            color(p.col, min(1, p.vida * 4)); rect(floor(p.x), floor(p.y), 1, 1)
        end
    end
end

-- (menu) un panel de opcion: el elegido amarillo con flechas que se mueven
function MENU3.opcion(x, y, w, h, txt, tx, sel, col)
    panel(x, y, w, h, sel and C.amarillo or C.oscuro)
    if sel then
        color(C.azul, 0.35); rect(x + 1, y + 1, w - 2, h - 2)
        local b = floor(tiempo * 4) % 2
        texto(">", x + 3 + b, y + floor((h - 5) / 2), 1, C.amarillo)
        texto("<", x + w - 6 - b, y + floor((h - 5) / 2), 1, C.amarillo)
    end
    texto(txt, tx, y + floor((h - 5) / 2), 1, sel and C.amarillo or (col or C.blanco))
end

MENU3.tituloAntes = Dib.titulo   -- (antes) el titulo viejo se queda guardado aqui
function Dib.titulo()   -- (menu)
    local dt = min(0.05, love.timer.getDelta())
    fondoMenu()
    MENU3.escena(dt)
    -- logo y subtitulo en su franja
    MENU3.logo("COMANDO", 7, 3)
    MENU3.logo("MAXIMOT", 26, 3)
    local ws = textoAncho(MENU3.SUB)
    color(C.negro, 0.55); rect(floor((W - ws) / 2) - 5, 46, ws + 10, 9)
    textoCentro(MENU3.SUB, 48, 1, C.blanco)
    -- la version, chiquita arriba a la derecha
    -- (antes) texto("V3.0", W - 16, 3, 1, C.negro, 0.7); texto("V3.0", W - 17, 2, 1, C.rojo)
    texto("V4.0", W - 16, 3, 1, C.negro, 0.7); texto("V4.0", W - 17, 2, 1, C.naranja)   -- (4.0)
    -- opciones, cada una en su panel
    MENU3.etiquetas()
    for i, op in ipairs(TITULO_OPS) do
        -- local y = 57 + (i - 1) * 14   (antes: 8 opciones)
        -- (antes) local y = 57 + (i - 1) * 13   -- (logros) 9 opciones (con LOGROS): un poco mas juntas
        local y = 57 + (i - 1) * 12   -- (4.0) 10 opciones (con la FORJA)
        local cerrado = op == "ARCADE" and not arcadeAbierto()
        -- MENU3.opcion(56, y, 88, 12, MENU3.etq[i], MENU3.etqX[i], i == G.sel, cerrado and C.gris or nil)   (antes)
        local et, ex = MENU3.etq[i], MENU3.etqX[i]
        if op == "LOGROS" and G.LGX then et, ex = G.LGX.etiqueta() end   -- (logros) "LOGROS  120 PM"
        if op == "FORJA" and G.V4 then et, ex = G.V4.etiqueta() end   -- (4.0) "FORJA !" si ya puedes fabricar algo
        -- (antes) MENU3.opcion(56, y, 88, 12, et, ex, i == G.sel, cerrado and C.gris or nil)
        MENU3.opcion(56, y, 88, 11, et, ex, i == G.sel, cerrado and C.gris or nil)   -- (4.0)
        if cerrado then lg.setColor(1, 1, 1); spr("candado", 125, y + 2) end
    end
    -- DOOMSDAY sobrevividos y DOOMSITA en su panelito (antes: V3.dibujarTitulo() suelto)
    MENU3.textoBarra()
    if MENU3.dk1 ~= save.doomsday or MENU3.dk2 ~= save.doomsita then MENU3.sucio = true; MENU3.textoBarra() end
    panel(150, 96, 46, 30, C.rojo)
    texto("DOOMSDAY", 153, 99, 1, C.rojo)
    texto(MENU3.dd, 153, 107, 1, C.blanco)
    lg.setColor(1, 1, 1); spr("cap_Q", 153, 115)
    texto(MENU3.ds, 162, 116, 1, C.rosa)
    -- barra de progreso
    color(C.negro, 0.65); rect(0, 180, W, 10)
    texto(MENU3.barra, MENU3.barraX, 182, 1, C.amarillo)
    -- avisos, novedades y la ayuda de botones
    if G.aviso then textoCentroSombra(G.aviso.txt, 193, G.aviso.col)
    -- elseif floor(tiempo / 3) % 3 == 1 then textoCentroSombra("NUEVO 3.0: !! DOOMSDAY !! Y EL REY DEL FIN", 193, C.rojo)   (antes)
    -- elseif floor(tiempo / 3) % 3 == 2 then textoCentroSombra("NUEVO 3.0: DOOMSITA, MEGA BOMBA Y ALCANCIA", 193, C.verde)   (antes)
    -- (logros) (texturas) las novedades ahora tambien dicen LOGROS y TEXTURAS NUEVAS
    -- (antes) elseif floor(tiempo / 3) % 4 == 1 then textoCentroSombra("NUEVO: LOGROS Y TEXTURAS NUEVAS!", 193, C.amarillo)
    -- (antes) elseif floor(tiempo / 3) % 4 == 2 then textoCentroSombra("NUEVO 3.0: !! DOOMSDAY !! Y EL REY DEL FIN", 193, C.rojo)
    -- (antes) elseif floor(tiempo / 3) % 4 == 3 then textoCentroSombra("NUEVO 3.0: DOOMSITA, MEGA BOMBA Y ALCANCIA", 193, C.verde)
    -- (4.0) las novedades de la 4.0 y el EVENTO DOOMSDAY (cuantos dias quedan)
    elseif floor(tiempo / 3) % 4 == 1 then textoCentroSombra(G.V4.EV.textoAviso(), 193, G.V4.EV.activo() and C.rojo or C.gris)
    elseif floor(tiempo / 3) % 4 == 2 then textoCentroSombra(G.V4.NOVEDAD, 193, C.naranja)
    elseif floor(tiempo / 3) % 4 == 3 then textoCentroSombra(G.V4.NOVEDAD2, 193, C.cian)
    else textoCentroSombra("A: ACEPTAR   CRUCETA: ELEGIR", 193, C.blanco) end
end

-- (menu) PAUSA: logo que se mueve y cada opcion en su panel con flechas
function MENU3.etiquetasPausa()
    local k = (save.sonido and 10 or 0) + (save.musica and 1 or 0) + ((G.modo == "arcade") and 100 or 0)
    if k == MENU3.pclave then return end
    MENU3.pclave = k
    MENU3.petqX = MENU3.petqX or {}
    for i, op in ipairs(PAUSA_OPS) do
        local txt = op
        if op == "SONIDO" then txt = "SONIDO: " .. (save.sonido and "SI" or "NO")
        elseif op == "MUSICA" then txt = "MUSICA: " .. (save.musica and "SI" or "NO")
        elseif op == "SALIR" then txt = (G.modo == "arcade") and "TERMINAR" or "SALIR AL MAPA" end
        MENU3.petq[i] = txt
        MENU3.petqX[i] = floor((W - textoAncho(txt)) / 2)
    end
end
MENU3.pausaAntes = Dib.pausa   -- (antes) la pausa vieja se queda guardada aqui
function Dib.pausa()   -- (menu)
    color(C.negro, 0.6); rect(0, 0, W, H)
    panel(46, 46, 108, 92, C.amarillo)
    MENU3.logo("PAUSA", 54, 2)
    MENU3.etiquetasPausa()
    for i = 1, #PAUSA_OPS do
        -- MENU3.opcion(56, 74 + (i - 1) * 15, 88, 12, MENU3.petq[i], MENU3.petqX[i], i == G.psel)   (antes: 4 opciones)
        local et, ex = MENU3.petq[i], MENU3.petqX[i]
        if PAUSA_OPS[i] == "LOGROS" and G.LGX then et, ex = G.LGX.etiqueta() end   -- (logros) "LOGROS  120 PM"
        if PAUSA_OPS[i] == "FORJA" and G.V4 then et, ex = G.V4.etiqueta() end   -- (4.0)
        -- (antes) MENU3.opcion(56, 72 + (i - 1) * 13, 88, 12, et, ex, i == G.psel)   -- (logros) 5 opciones: un poco mas juntas
        MENU3.opcion(56, 70 + (i - 1) * 11, 88, 10, et, ex, i == G.psel)   -- (4.0) 6 opciones (con la FORJA)
    end
    local kp = (G.modo == "arcade") and G.ronda or -G.etapa
    if kp ~= MENU3.etn or G.rescates ~= MENU3.resc then   -- (menu) se arma solo si cambia
        MENU3.etn, MENU3.resc = kp, G.rescates
        local etn = (G.modo == "arcade") and ("RONDA " .. G.ronda) or ("MISION " .. G.etapa)
        MENU3.pie = etn .. "  RESCATES " .. G.rescates .. "/3"
    end
    textoCentroSombra(MENU3.pie, 142, C.cian)
    textoCentroSombra(G.V4.EV.textoAviso(), 152, G.V4.EV.activo() and C.rojo or C.gris)   -- (4.0) el EVENTO DOOMSDAY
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
-- ---- lo de este juego (Comando Maximot) ----
DMus.TONO, DMus.PULSO = -2, 0.25
DMus.BPM_DOOM, DMus.BPM_JEFE = 156, 176
DMus.ORDEN_DOOM, DMus.ORDEN_JEFE = {1, 3, 2, 4}, {1, 2, 3, 4}
DMus.CAMBIOS_DOOM, DMus.CAMBIOS_JEFE = {}, {}
-- el Doomsday vive en V3.dd.fase ("aviso", "activo", "fin" = festejo antes del rey);
-- el REY DEL FIN pelea en "rey" y "fin2" es su escena de cuando pierde
function DMus.quiere()
    local d = V3 and V3.dd
    if not d or not d.fase then return nil end
    if d.fase == "rey" or d.fase == "fin2" then return DMus.jefe end
    return DMus.doom
end
-- la musica de siempre es MUS.actual (la pone tocarMusica)
function DMus.normal() return MUS.actual end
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
--   Se pinta UNA VEZ en el ATLAS al cargar: los cuadros de cada mision con mas detalle (bisel,
--   motitas, grietas y piedritas con luz y sombra), 3 dibujos nuevos de relleno y 1 de orilla para
--   que no se vea repetido, y luz arriba / sombra abajo en MAXI, los robots y los jefes.
--   Los cuadros ya se dibujaban con SpriteBatch "static": en cada cuadro no cuesta nada.
-- =====================================================================
ART.TEX = {}
function ART.TEX.hash(c, r) return (c * 92821 + r * 68917 + (c * r) % 13 * 7919) % 997 end
-- que dibujo lleva cada cuadro (lo usa Nivel.construirLotes; solo textos fijos: no hace basura)
function ART.TEX.relleno(c, r)
    local h = ART.TEX.hash(c, r)
    if h % 11 == 0 then return "relleno2"
    elseif h % 7 == 1 then return "relleno3"
    elseif h % 7 == 4 then return "relleno4"
    elseif h % 13 == 6 then return "relleno5" end
    return "relleno"
end
function ART.TEX.arriba(c, r)
    if ART.TEX.hash(c, r) % 3 == 0 then return "arriba2" end
    return "arriba"
end
function ART.TEX.atlas(id, defPint)
    local function leer(d)
        local px = {}
        for y = 0, d[4] - 1 do for x = 0, d[3] - 1 do
            local r, g, b, a = id:getPixel(d[1] + x, d[2] + y)
            px[y * d[3] + x] = {r, g, b, a}
        end end
        return px
    end
    local function mult(d, x, y, f)
        if x < 0 or y < 0 or x >= d[3] or y >= d[4] then return end
        local r, g, b, a = id:getPixel(d[1] + x, d[2] + y)
        if a > 0 then id:setPixel(d[1] + x, d[2] + y, min(1, r * f), min(1, g * f), min(1, b * f), a) end
    end
    local function copiar(desde, hacia)
        for y = 0, desde[4] - 1 do for x = 0, desde[3] - 1 do
            id:setPixel(hacia[1] + x, hacia[2] + y, id:getPixel(desde[1] + x, desde[2] + y))
        end end
    end
    -- 1) los cuadros de cada mision
    for ti = 1, #TEMAS do
        local pre = "t" .. ti .. "_"
        local base = ART.def[pre .. "relleno"]
        if base then
            -- 3 rellenos nuevos y una orilla nueva (copias que luego llevan su calcomania)
            for _, n in ipairs({"relleno3", "relleno4", "relleno5"}) do
                defPint(pre .. n, 8, 8, function() end)
                copiar(base, ART.def[pre .. n])
            end
            defPint(pre .. "arriba2", 8, 8, function() end)
            copiar(ART.def[pre .. "arriba"], ART.def[pre .. "arriba2"])
            -- detalle para todos los rellenos: bisel y motitas (luz x1.14, sombra x0.8)
            for k, n in ipairs({"relleno", "relleno2", "relleno3", "relleno4", "relleno5", "arriba", "arriba2"}) do
                local d = ART.def[pre .. n]
                local y0 = (n == "arriba" or n == "arriba2") and 4 or 0
                for y = y0, 7 do mult(d, 0, y, 1.1); mult(d, 7, y, 0.86) end
                local h = ART.TEX.hash(ti * 3 + k, k * 5 + ti)
                mult(d, 1 + h % 5, y0 + 1 + h % (7 - y0), 1.16)
                mult(d, 2 + floor(h / 7) % 5, y0 + 1 + floor(h / 3) % (7 - y0), 0.78)
            end
            -- relleno3: una grieta (raya oscura con su orilla clara abajo)
            local d = ART.def[pre .. "relleno3"]
            for _, p in ipairs({{1, 2}, {2, 3}, {3, 3}, {4, 4}, {5, 5}}) do mult(d, p[1], p[2], 0.55); mult(d, p[1], p[2] + 1, 1.18) end
            -- relleno4: dos piedritas con luz arriba a la izquierda y sombra abajo a la derecha
            d = ART.def[pre .. "relleno4"]
            for _, p in ipairs({{2, 2}, {5, 5}}) do
                mult(d, p[1], p[2], 1.25); mult(d, p[1] + 1, p[2], 1.1)
                mult(d, p[1] + 1, p[2] + 1, 0.7); mult(d, p[1], p[2] + 1, 0.8)
            end
            -- relleno5: segun el estilo: remaches (placas), ladrillo gastado, o un hoyito (roca y organico)
            d = ART.def[pre .. "relleno5"]
            local T = TEMAS[ti]
            if T.estilo == "placas" then
                for _, p in ipairs({{1, 1}, {5, 1}, {1, 5}, {5, 5}}) do mult(d, p[1], p[2], 1.35); mult(d, p[1] + 1, p[2] + 1, 0.65) end
            elseif T.estilo == "ladrillo" then
                for x = 4, 6 do mult(d, x, 5, 0.75) end
                mult(d, 1, 1, 1.25); mult(d, 2, 1, 1.15)
            else
                mult(d, 3, 3, 0.5); mult(d, 4, 3, 0.55); mult(d, 3, 4, 0.6); mult(d, 4, 4, 0.75); mult(d, 4, 5, 1.2); mult(d, 5, 4, 1.15)
            end
            -- arriba2: la orilla con una matita o un brillo de mas
            d = ART.def[pre .. "arriba2"]
            mult(d, 2, 1, 1.3); mult(d, 3, 1, 1.2); mult(d, 5, 2, 0.8); mult(d, 6, 4, 0.7)
        end
    end
    -- 2) luz arriba y sombra abajo/derecha en los personajes (no en cuadros, textos ni cosas chiquitas)
    local CUADROS = {}
    for ti = 1, #TEMAS do CUADROS["t" .. ti .. "_"] = true end
    for nombre, d in pairs(ART.def) do
        if d[3] >= 7 and d[4] >= 7 and not CUADROS[nombre:match("^t%d+_") or ""] and not nombre:find("^cap_") then
            local px = leer(d)
            local w, h = d[3], d[4]
            local function solido(x, y)
                if x < 0 or y < 0 or x >= w or y >= h then return false end
                local p = px[y * w + x]
                return p[4] > 0 and not (p[1] < 0.1 and p[2] < 0.1 and p[3] < 0.14)
            end
            for y = 0, h - 1 do for x = 0, w - 1 do
                if solido(x, y) then
                    local p, f = px[y * w + x], 1
                    if not solido(x, y - 1) then f = 1.16
                    elseif not solido(x, y + 1) or not solido(x + 1, y) then f = 0.82 end
                    if f ~= 1 then id:setPixel(d[1] + x, d[2] + y, min(1, p[1] * f), min(1, p[2] * f), min(1, p[3] * f), p[4]) end
                end
            end end
        end
    end
end
-- (texturas) fin

-- =====================================================================
-- (logros) (idea de Maximo) LOGROS: GANA PUNTOS MAXIMOT
--   El modulo comun es logros.lua (el mismo en todos los juegos). Aqui esta la lista de
--   Comando Maximot y donde se ganan. Todo vive en G.LG y G.LGX (sin locales nuevos):
--   las funciones del juego (Ene.morir, Item.tomar, Flujo.victoria...) se envuelven sin tocarlas.
-- =====================================================================
G.LGX = {}
G.LGX.LISTA = {
    -- robots
    {id = "primera_baja",  nombre = "PRIMER ROBOT",         txt = "VENCE A TU PRIMER ROBOT",          pts = 10,  cuenta = "robots", meta = 1},
    {id = "robots_250",    nombre = "CHATARRERO",           txt = "VENCE A 250 ROBOTS",               pts = 25,  cuenta = "robots", meta = 250},
    {id = "robots_2000",   nombre = "AZOTE DE ROBOTS",      txt = "VENCE A 2000 ROBOTS",              pts = 50,  cuenta = "robots", meta = 2000},
    {id = "robots_10000",  nombre = "COMANDO LEGENDARIO",   txt = "VENCE A 10000 ROBOTS",             pts = 100, cuenta = "robots", meta = 10000},
    {id = "combo_10",      nombre = "COMBO X10",            txt = "HAZ UN COMBO DE 10",               pts = 25},
    {id = "combo_25",      nombre = "IMPARABLE",            txt = "HAZ UN COMBO DE 25",               pts = 50},
    -- rescates y capsulas
    {id = "rescate_1",     nombre = "AL RESCATE",           txt = "RESCATA A UN MINIMAXI",            pts = 10,  cuenta = "rescates", meta = 1},
    {id = "rescate_30",    nombre = "HEROE DE LOS MINIMAXI", txt = "RESCATA A 30 MINIMAXI",           pts = 50,  cuenta = "rescates", meta = 30},
    {id = "capsula",       nombre = "SORPRESA!",            txt = "TOMA TU PRIMERA CAPSULA",          pts = 10},
    {id = "dron",          nombre = "DRON AMIGO",           txt = "TOMA LA CAPSULA DEL DRON",         pts = 10},
    {id = "mega_bomba",    nombre = "MEGA BOMBA",           txt = "TOMA UNA MEGA BOMBA",              pts = 25},
    {id = "armas_9",       nombre = "ARSENAL COMPLETO",     txt = "TEN LAS 9 ARMAS DEL GARAJE",       pts = 50,  meta = NARMAS},
    -- misiones
    {id = "mision_1",      nombre = "MISION CUMPLIDA",      txt = "GANA LA PRIMERA MISION",           pts = 10},
    {id = "estrellas_3",   nombre = "TRES ESTRELLAS",       txt = "3 ESTRELLAS EN UNA MISION",        pts = 25},
    {id = "estrellas_todas", nombre = "GENERAL ESTRELLA",   txt = "JUNTA TODAS LAS ESTRELLAS",        pts = 100, meta = NETAPAS * 3},
    {id = "jefes_5",       nombre = "CAZAJEFES",            txt = "VENCE A 5 JEFES",                  pts = 50,  cuenta = "jefes", meta = 5},
    {id = "zona1",         nombre = "ZONA 1 LIBRE",         txt = "GANA LA MISION 8",                 pts = 50},
    {id = "zona2",         nombre = "FORTALEZA OMEGA",      txt = "GANA LA MISION 12",                pts = 100},
    -- arcade
    {id = "arcade",        nombre = "MODO ARCADE",          txt = "JUEGA EL MODO ARCADE",             pts = 10},
    {id = "arcade_5",      nombre = "RONDA 5",              txt = "LLEGA A LA RONDA 5 DEL ARCADE",    pts = 50,  meta = 5},
    {id = "arcade_50000",  nombre = "PUNTAJE MONSTRUO",     txt = "50000 PUNTOS EN EL ARCADE",        pts = 50,  meta = 50000},
    -- monedas y garaje
    {id = "monedas_1000",  nombre = "BOLSA DE MONEDAS",     txt = "GANA 1000 MONEDAS EN TOTAL",       pts = 25,  meta = 1000},
    {id = "monedas_10000", nombre = "TESORO DE GUERRA",     txt = "GANA 10000 MONEDAS EN TOTAL",      pts = 50,  meta = 10000},
    {id = "garaje",        nombre = "MEJORADO",             txt = "COMPRA ALGO EN EL GARAJE",         pts = 10},
    -- DOOMSDAY y REY DEL FIN
    {id = "doom_1",        nombre = "SOBREVIVIENTE",        txt = "SOBREVIVE A UN DOOMSDAY",          pts = 25},
    {id = "doom_5",        nombre = "VETERANO DEL FIN",     txt = "SOBREVIVE A 5 DOOMSDAY",           pts = 50,  meta = 5},
    {id = "megabot",       nombre = "GIGANTE CAIDO",        txt = "VENCE AL MEGABOT",                 pts = 50},
    {id = "rey_1",         nombre = "ADIOS REY DEL FIN",    txt = "VENCE AL REY DEL FIN",             pts = 100},
    {id = "doomsita_25",   nombre = "CRISTALERO",           txt = "GANA 25 DOOMSITA EN TOTAL",        pts = 25,  cuenta = "doomsita", meta = 25},
    {id = "corona",        nombre = "CORONA DEL FIN",       txt = "COMPRA LA CORONA",                 pts = 50},
    -- (4.0) CHOQUE DE PLANETAS, FORJA, COFRES y BLOQUES
    {id = "forja_1",       nombre = "PRIMERA FORJA",        txt = "FABRICA ALGO EN LA FORJA",         pts = 10},                                  -- (4.0)
    {id = "forja_10",      nombre = "HERRERO",              txt = "FABRICA 10 COSAS EN LA FORJA",     pts = 25,  meta = 10},                      -- (4.0)
    {id = "canon_ds",      nombre = "CANON DEL FIN",        txt = "FABRICA EL CANON DOOMSITA",        pts = 50},                                  -- (4.0)
    {id = "cofre_ds",      nombre = "COFRE DEL FIN",        txt = "ABRE UN COFRE DOOMSITA",           pts = 25},                                  -- (4.0)
    {id = "choque",        nombre = "CHOQUE DE PLANETAS",   txt = "VE CHOCAR LOS PLANETAS",           pts = 25},                                  -- (4.0)
    {id = "bloques_10",    nombre = "CONSTRUCTOR",          txt = "PON 10 BARRICADAS O TORRETAS",     pts = 25,  cuenta = "bloques", meta = 10},  -- (4.0)
    -- secretos (salen como ??? hasta que los ganas)
    {id = "vacio",         nombre = "AL VACIO",             txt = "CAETE A UN POZO",                  pts = 10,  secreto = true},
    {id = "continuar",     nombre = "NUNCA TE RINDAS",      txt = "USA UN CONTINUAR",                 pts = 10,  secreto = true},
    {id = "ovni",          nombre = "CAZA OVNIS",           txt = "VENCE A UN OVNI",                  pts = 25,  secreto = true},
    {id = "pedrusco_10",   nombre = "ROMPE PLANETAS",       txt = "VENCE A 10 PEDRUSCOS",             pts = 50,  secreto = true, cuenta = "pedrusco", meta = 10},   -- (4.0)
}
-- las funciones del juego se envuelven (lo viejo sigue igual)
G.LGX.morirBase = Ene.morir
function Ene.morir(e, premio, ...)
    local LG = G.LG
    if LG and premio and e and e.on then
        if e.tipo == "jaula" then LG.sumar("rescates", 1)
        elseif e.tipo ~= "caja" then
            LG.sumar("robots", 1)
            if e.tipo == "megabot" then LG.ganar("megabot") end
            if e.tipo == "ovni" then LG.ganar("ovni") end
        end
    end
    return G.LGX.morirBase(e, premio, ...)
end
G.LGX.tomarBase = Item.tomar
function Item.tomar(tipo, ...)
    local LG = G.LG
    if LG and tipo ~= "moneda" then
        LG.ganar("capsula")
        if tipo == "D" then LG.ganar("dron") end
        if tipo == "X" then LG.ganar("mega_bomba") end
    end
    return G.LGX.tomarBase(tipo, ...)
end
G.LGX.victoriaBase = Flujo.victoria
function Flujo.victoria(...)
    if G.LG and G.estado ~= "victoria" then G.LG.sumar("jefes", 1) end
    return G.LGX.victoriaBase(...)
end
G.LGX.caerBase = Jug.caer
function Jug.caer(...)
    if G.LG then G.LG.ganar("vacio") end
    return G.LGX.caerBase(...)
end
G.LGX.continuarBase = Flujo.continuar
function Flujo.continuar(...)
    local antes = G.contUsados
    local r = G.LGX.continuarBase(...)
    if G.LG and antes and G.contUsados and G.contUsados > antes then G.LG.ganar("continuar") end
    return r
end
-- cada medio segundo: los contadores que el juego ya guarda
function G.LGX.revisar()
    local LG, X = G.LG, G.LGX
    if not save or not save.estrellas then return end
    local enJuego = G.estado == "juego" or G.estado == "pausa" or G.estado == "victoria" or G.estado == "resultados"
    local ds = save.doomsita or 0
    if enJuego and X.ds and ds > X.ds then LG.sumar("doomsita", ds - X.ds) end
    X.ds = ds
    if enJuego and (G.combo or 0) >= 10 and (G.comboT or 0) > 0 then LG.ganar("combo_10") end
    if enJuego and (G.combo or 0) >= 25 and (G.comboT or 0) > 0 then LG.ganar("combo_25") end
    if G.estado == "juego" and G.modo == "arcade" then LG.ganar("arcade") end
    local na = 0
    for i = 1, NARMAS do if save.armasC[i] then na = na + 1 end end
    LG.progreso("armas_9", na)
    local te, tres = 0, false
    for i = 1, NETAPAS do local e = estrellasDe(i); te = te + e; if e >= 3 then tres = true end end
    if (save.desbloq or 1) >= 2 then LG.ganar("mision_1") end
    if tres then LG.ganar("estrellas_3") end
    LG.progreso("estrellas_todas", te)
    if save.ganado then LG.ganar("zona1") end
    if save.ganado2 then LG.ganar("zona2") end
    LG.progreso("arcade_5", save.arcadeRonda or 0)
    LG.progreso("arcade_50000", save.arcadeRec or 0)
    if G.modo == "arcade" and enJuego then LG.progreso("arcade_50000", G.puntos or 0) end
    LG.progreso("monedas_1000", save.totalMonedas or 0)
    LG.progreso("monedas_10000", save.totalMonedas or 0)
    if na > 1 or save.corazon > 0 or save.escudo > 0 or save.vidas > 0 or save.iman > 0 or save.turbo
        or (save.botas or 0) > 0 or (save.dron or 0) > 0 or (save.alcancia or 0) > 0 or (save.radar or 0) > 0 then LG.ganar("garaje") end
    if (save.doomsday or 0) >= 1 then LG.ganar("doom_1") end
    LG.progreso("doom_5", save.doomsday or 0)
    if (save.reyes or 0) >= 1 then LG.ganar("rey_1") end
    if (save.corona or 0) >= 1 then LG.ganar("corona") end
    if G.V4 then G.V4.revisarLogros(LG) end   -- (4.0) FORJA
end
-- el texto de la opcion LOGROS y donde va (se calcula solo si cambia)
function G.LGX.etiqueta()
    local X = G.LGX
    local t = G.LG.textoMenu()
    if t ~= X.etT then X.etT = t; X.etX = floor((W - textoAncho(t)) / 2) end
    return t, X.etX
end
-- el fondo de la pantalla de LOGROS: la ciudad del titulo con MAXI disparando
function G.LGX.fondo()
    fondoMenu()
    MENU3.escena(G.LGX.dtF or 0)
    G.LGX.dtF = 0
end
G.LG = require("logros")
G.LG.iniciar({
    juego = "comandomaximot", ancho = W, alto = H,
    lista = G.LGX.LISTA,
    fondo = G.LGX.fondo,
    actualizarFondo = function(dt) tiempo = tiempo + dt; G.LGX.dtF = min(0.05, dt) end,
    revisar = G.LGX.revisar,
    sonarMenu = function() sonar(SFX.menu) end,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.oscuro, fondo = C.fondo},
})
G.LG.enganchar()
-- la opcion LOGROS en el TITULO y en la PAUSA (antes de SALIR)
table.insert(TITULO_OPS, #TITULO_OPS, "LOGROS")
table.insert(PAUSA_OPS, #PAUSA_OPS, "LOGROS")
-- (logros) fin

-- =====================================================================
-- (4.0) ACTUALIZACION 4.0 "DOOMSDAY: CHOQUE DE PLANETAS"  (ideas de Maximo)
--   * DOOMSDAY 2: en la escena de cine dos PLANETAS CHOCAN y el REY DEL FIN trae su MASCARA DE
--     METAL y TRAJE AZUL (evento.lua, el mismo archivo en todos los juegos). Mientras dura caen
--     pedazos de planeta y bajan PEDRUSCOS (enemigo nuevo de roca y lava).
--   * Evento por TIEMPO LIMITADO: hasta el 28 de febrero de 2027. Despues ya no llega.
--   * LA FORJA (forja.lua): con CHATARRA (la sueltan los robots, las cajas y los cofres), DOOMSITA
--     y MONEDAS se fabrican canones, armaduras, GRANADAS DOOMSITA, BARRICADAS, TORRETAS y mas.
--     Se abre en el TITULO, en la PAUSA y en el GARAJE (boton X).
--     En la mision: ABAJO + X usa lo de la FORJA, ABAJO + L1 cambia cual (X solo sigue igual).
--   * COFRES de MADERA, HIERRO, ORO y DOOMSITA (horneados en el ATLAS) que se abren con animacion.
--   Todo vive en G.V4 (sin locales nuevas).
-- =====================================================================
G.V4 = {anims = {}, torretas = {}, sel = 1, pedT = 6, lluT = 0, dmgX = 1, hudK = -1, hudS = ""}
G.V4.EV = require("evento")
G.V4.NOVEDAD = "NUEVO 4.0: CHOQUE DE PLANETAS!"
G.V4.NOVEDAD2 = "NUEVO 4.0: FORJA, COFRES Y MAS!"
-- (antes) solo se turnaban "NUEVO: LOGROS..." y las novedades de la 3.0

-- ---------------------------------------------------------------- dibujos nuevos (se pintan UNA vez en el ATLAS)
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
-- PEDRUSCO (pedazo de planeta con corazon de lava): letras de la paleta del juego
G.V4.DIB_PED = {
    {"..kkkkkk..", ".kgssgggk.", "kgsggghggk", "kgwwggwwgk", "kgwkggwkgk", "kggggooggk", "khgoyyoghk", "khggooghhk", ".khhghhhk.", "..kk..kk.."},
    {"..kkkkkk..", ".kgssgggk.", "kgsggghggk", "kgwwggwwgk", "kgkwggkwgk", "kgggoyoggk", "khgyyyyghk", "khgooooghk", ".khhghhhk.", ".kk....kk."},
}
G.V4.LETRA = {o = "1", L = "2", S = "3", W = "4", G = "5", B = "6", R = "7", K = "8", k = "9"}
G.V4.spritesBase = V3.sprites
function V3.sprites(defSpr, defPint, pcirc, pglifo)
    G.V4.spritesBase(defSpr, defPint, pcirc, pglifo)
    G.V4.hornear(defSpr)
end
function G.V4.hornear(defSpr)
    local V4 = G.V4
    local filas = {}
    for y = 1, #V4.DIB_COFRE do filas[y] = (V4.DIB_COFRE[y]:gsub("%a", V4.LETRA)) end
    for k = 1, 4 do   -- (los numeros solo existen en la paleta mientras se pinta)
        local pal = V4.PAL_COFRE[k]
        for ch, d in pairs(V4.LETRA) do PAL[d] = pal[ch] end
        defSpr("cap_K" .. k, filas)
        defSpr("cofT" .. k, {filas[1], filas[2], filas[3], filas[4]})
        defSpr("cofC" .. k, {filas[5], filas[6], filas[7], filas[8], filas[9], filas[10]})
    end
    for _, d in pairs(V4.LETRA) do PAL[d] = nil end
    defSpr("pedrusco1", V4.DIB_PED[1])
    defSpr("pedrusco2", V4.DIB_PED[2])
end

-- ---------------------------------------------------------------- PEDRUSCO: enemigo nuevo del DOOMSDAY
EDEF.pedrusco = {w = 10, h = 10, hp = 4, pts = 300, mon = 2, grav = true}
Ene.CONSEJO.pedrusco = "PEDRUSCO: PEDAZO DE PLANETA"
function IA.pedrusco(e, dt)
    e.face = (J.x < e.x) and -1 or 1
    local suelo = e.suelo
    if suelo then e.vx = e.face * 26 end
    if Nivel.moverX(e, e.vx * dt) and suelo then e.vy = -150 end
    tocaSuelo(e, dt)
    V3.dentro(e)
end
function V3.DIB.pedrusco(e, x, y) spr((floor(e.t * 4) % 2 == 0) and "pedrusco1" or "pedrusco2", x, y, e.face < 0) end

-- ---------------------------------------------------------------- COFRES
G.V4.COFRES = {
    {mon = 15, cha = 1, txt = "COFRE DE MADERA! +15 Y CHATARRA", col = C.amarillo},
    {mon = 30, cha = 3, txt = "COFRE DE HIERRO! +30 Y CHATARRA", col = C.cian},
    {mon = 60, cha = 5, txt = "COFRE DE ORO! +60 Y UNA CAPSULA", col = C.amarillo},
    {mon = 25, cha = 4, txt = "COFRE DOOMSITA! +DOOMSITA", col = C.rosa, ds = true},
}
G.V4.CAPS_ORO = {"A", "R", "B", "L", "O", "G", "S", "C", "E", "V"}
function G.V4.tipoCofre()
    local r = rnd()
    if V3.dd.fase then return (r < 0.5) and 4 or 3 end
    if r < 0.08 then return 3 end
    if r < 0.3 then return 2 end
    return 1
end
function G.V4.factorCofre() return G.V4.FJ.tiene("amuleto") and 2 or 1 end
function G.V4.sprCofre(it)
    local k = it.tipo:byte(2) - 48
    if k < 1 or k > 4 then k = 1 end
    if k == 4 then lg.setColor(0.8, 0.2, 1, 0.15 + 0.08 * sin(tiempo * 6)); rect(it.x - 2, it.y - 1, 16, 13) end
    lg.setColor(1, 1, 1)
    spr(it.spr, it.x, it.y + 1)
    local b = floor(tiempo * 4 + it.x * 0.37) % 10   -- un brillito que recorre la tapa
    if b < 4 then rect(it.x + 2 + b * 2, it.y + 2, 1, 1) end
end
function G.V4.abrirCofre(k, x, y)
    local V4 = G.V4
    if k < 1 or k > 4 then k = 1 end
    local c = V4.COFRES[k]
    V3.sumarMonedas(c.mon)
    V4.FJ.agregar("chatarra", c.cha)
    if k == 3 then Item.crear(V4.CAPS_ORO[rnd(1, #V4.CAPS_ORO)], x - 5, y - 8) end
    if c.ds then
        local n = rnd(3, 5)
        save.doomsita = save.doomsita + n
        popup(x - 14, y - 14, "+" .. n .. " DOOMSITA", C.rosa)
        if G.LG then G.LG.ganar("cofre_ds") end
    end
    chispas(x, y, (k == 4) and C.morado or C.amarillo, 16)
    aviso(c.txt, c.col, 2)
    sonar(SFX.rescate)
    -- la animacion: la tapa se levanta, sale luz y brincan monedas (4 a la vez como mucho; se reusan)
    local A, slot = V4.anims, nil
    for n = 1, 4 do
        local a = A[n]
        if not a then a = {t = 9}; A[n] = a end
        if a.t >= 1 then slot = a; break end
    end
    slot = slot or A[1]
    slot.t, slot.x, slot.y, slot.k = 0, floor(x - 6), floor(y - 2), k
    V4.FJ.guardar()
end
G.V4.COL_ORO = {C.amarillo, C.naranja, C.blanco}
G.V4.COL_DS = {{0.7, 0.2, 1}, {1, 0.15, 0.3}, {1, 0.7, 1}}
G.V4.NOM_T = {"cofT1", "cofT2", "cofT3", "cofT4"}
G.V4.NOM_C = {"cofC1", "cofC2", "cofC3", "cofC4"}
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
            spr(V4.NOM_C[a.k], x, y + 4)
            lg.draw(ATL, ART.q[V4.NOM_T[a.k]], x, y + 4, -min(1, p * 3) * 1.9, 1, 1, 0, 4)
            local cols = ds and V4.COL_DS or V4.COL_ORO
            for s = 0, 5 do
                local ang = s * 1.05 + p * 4
                local rr = 3 + p * 16
                local c = cols[s % 3 + 1]
                lg.setColor(c[1], c[2], c[3], 1 - p)
                rect(floor(x + 6 + cos(ang) * rr), floor(y + 3 + sin(ang) * rr * 0.7), 1, 1)
            end
            local c = ds and V4.COL_DS[1] or C.amarillo
            for s = -1, 1 do   -- monedas (o cristales) que brincan
                local h = p * 1.6
                lg.setColor(c[1], c[2], c[3], fin)
                rect(floor(x + 5 + s * 4 * p * 2), floor(y + 2 - (h - h * h) * 26), 2, 2)
            end
        end
    end
    lg.setColor(1, 1, 1)
end

-- ---------------------------------------------------------------- premios: CHATARRA, COFRES y PEDRUSCOS
G.V4.CHATARRA = {caja = 0.5, megabot = 1, reyfin = 1, pedrusco = 1, jaula = 0}
G.V4.CHATARRA_N = {megabot = 5, reyfin = 10, pedrusco = 2}
G.V4.morirBase = Ene.morir
function Ene.morir(e, premio, ...)
    local on = e and e.on
    local r = G.V4.morirBase(e, premio, ...)
    if premio and on then G.V4.alMorir(e) end
    return r
end
function G.V4.alMorir(e)
    local V4 = G.V4
    local t = e.tipo
    if t == "jaula" then return end
    local cx, cy = e.x + e.w / 2, e.y
    if rnd() < (V4.CHATARRA[t] or 0.2) then
        local n = V4.CHATARRA_N[t] or 1
        V4.FJ.agregar("chatarra", n)
        popup(e.x - 8, e.y - 12, (n > 1) and ("+" .. n .. " CHATARRA") or "+1 CHATARRA", C.gris)
    end
    if t == "pedrusco" then
        if rnd() < 0.5 then Item.crear("Q", cx - 3, cy) end
        if G.LG then G.LG.sumar("pedrusco", 1) end
    end
    local f = V4.factorCofre()
    if t == "megabot" then Item.crear("K3", cx - 6, cy)
    elseif t == "reyfin" then Item.crear("K4", cx - 14, cy + 10); Item.crear("K4", cx + 2, cy + 10)
    elseif t == "caja" then
        if rnd() < 0.25 * f then Item.crear("K" .. V4.tipoCofre(), cx - 6, cy - 2) end
    elseif rnd() < 0.03 * f then Item.crear("K" .. V4.tipoCofre(), cx - 6, cy - 2) end
end
G.V4.tomarBase = Item.tomar
function Item.tomar(tipo, ...)
    if type(tipo) == "string" and tipo:byte(1) == 75 then   -- "K1".."K4": un COFRE
        G.V4.abrirCofre(tonumber(tipo:sub(2)) or 1, J.x + J.w / 2, J.y)
        return
    end
    return G.V4.tomarBase(tipo, ...)
end

-- ---------------------------------------------------------------- MAXI con lo de la FORJA
G.V4.balaBase = Jug.bala
function Jug.bala(x, y, vx, vy, a)
    local b = G.V4.balaBase(x, y, vx, vy, a)
    if b and G.V4.dmgX ~= 1 then b.dmg = b.dmg * G.V4.dmgX end   -- CANON: balas mas fuertes
    return b
end
G.V4.dispararBase = Jug.disparar
function Jug.disparar()
    G.V4.dispararBase()
    if G.V4.FJ.tiene("canon_ds") then J.cd = J.cd * 0.85 end   -- CANON DOOMSITA: dispara mas rapido
end
G.V4.reiniciarBase = Jug.reiniciar
function Jug.reiniciar()
    G.V4.reiniciarBase()
    if G.V4.FJ.tiene("casco") then J.escudo = J.escudo + 1 end   -- CASCO DE CHATARRA
end
G.V4.reaparecerBase = Flujo.reaparecer
function Flujo.reaparecer()
    G.V4.reaparecerBase()
    if not J.muerto and G.estado == "juego" and G.V4.FJ.tiene("casco") then J.escudo = J.escudo + 1 end
end
G.V4.nuevaBase = Jug.nuevaPartida
function Jug.nuevaPartida()
    G.V4.nuevaBase()
    if G.V4.FJ.tiene("armadura_ds") then J.hpMax = J.hpMax + 1 end   -- ARMADURA DOOMSITA: +1 corazon
end
G.V4.maxiBase = Dib.maxi
function Dib.maxi()
    G.V4.maxiBase()
    -- VISOR DOOMSITA: una franja morada que brilla en los ojos de MAXI
    if G.V4.FJ.tiene("visor") and not J.muerto and not (J.inv > 0 and G.estado == "juego" and floor(J.inv * 16) % 2 == 0) then
        local x, y = floor(J.x), floor(J.y)
        local sy = J.moto and (y - 3) or (J.agach and (y - 4) or (y - 2))
        local vx = (J.face > 0) and (x + 3) or x
        lg.setColor(0.62, 0.2, 0.95); rect(vx, sy + 5, 6, 2)
        lg.setColor(1, 0.45, 1, 0.6 + 0.4 * sin(tiempo * 8)); rect(vx + ((J.face > 0) and 4 or 1), sy + 5, 1, 1)
        lg.setColor(1, 1, 1)
    end
end
G.V4.cargarBase = Flujo.cargarNivel
function Flujo.cargarNivel(...)
    G.V4.cargarBase(...)
    local V4 = G.V4
    for k = 1, #V4.torretas do V4.torretas[k].t = 0 end
    for k = 1, #V4.anims do V4.anims[k].t = 9 end
    V4.pedT, V4.lluT = 6, 0
    V4.EV.limpiarLluvia()
    if V4.FJ.tiene("dron_ds") then V2.llamarDron(25) end   -- DRON DOOMSITA: te acompana al empezar
end
G.V4.danarBase = Jug.danar
function Jug.danar()
    G.V4.danarBase()
    -- BOTIQUIN: si te queda 1 corazon se usa solo
    if J.hp == 1 and not J.muerto and J.hpMax > 1 and G.V4.FJ.cantidad("botiquin") > 0 then
        G.V4.FJ.usar("botiquin", 1)
        J.hp = 2
        popup(J.x - 14, J.y - 14, "BOTIQUIN! +1", C.rosa)
        sonar(SFX.capsula)
    end
end

-- ---------------------------------------------------------------- ABAJO + X: GRANADA DOOMSITA, BARRICADA y TORRETA
G.V4.USABLES = {"granada_ds", "barricada", "torreta"}
G.V4.NOMBRE_USO = {granada_ds = "GRANADA DS", barricada = "BARRICADA", torreta = "TORRETA"}
function G.V4.hayUsables()
    local F = G.V4.FJ
    return F.cantidad("granada_ds") > 0 or F.cantidad("barricada") > 0 or F.cantidad("torreta") > 0
end
function G.V4.elegido()
    local V4 = G.V4
    for k = 0, 2 do
        local i = (V4.sel + k - 1) % 3 + 1
        if V4.FJ.cantidad(V4.USABLES[i]) > 0 then V4.sel = i; return V4.USABLES[i] end
    end
    return nil
end
function G.V4.cambiar()
    local V4 = G.V4
    V4.sel = V4.sel % 3 + 1
    V4.elegido()
    sonar(SFX.menu)
end
function G.V4.usar()
    local V4 = G.V4
    local id = V4.elegido()
    if not id or J.muerto then return end
    local ok
    if id == "granada_ds" then ok = V4.granada()
    elseif id == "barricada" then ok = V4.barricada()
    else ok = V4.ponerTorreta() end
    if ok then
        V4.FJ.usar(id, 1)
        if id ~= "granada_ds" and G.LG then G.LG.sumar("bloques", 1) end
        V4.elegido()
    end
end
function G.V4.granada()
    V3.megaBomba()   -- la MEGA BOMBA del juego, pero morada
    local cx, cy = J.x + J.w / 2, J.y + 6
    for k = 1, 3 do chispas(cx + (k - 2) * 20, cy - 10, C.morado, 10) end
    popup(J.x - 16, J.y - 14, "GRANADA DOOMSITA!", C.rosa)
    return true
end
-- BARRICADA: un muro de 2 cuadros enfrente de MAXI (como un bloque de construccion)
function G.V4.barricada()
    if LV.moto then aviso("EN LA MOTO NO SE PUEDE", C.gris, 1.2); sonar(SFX.no); return false end
    local c = floor((J.x + J.w / 2 + J.face * 11) / TS) + 1
    local r = floor((J.y + J.h - 1) / TS) + 1
    if Nivel.tile(c, r) ~= 0 or Nivel.tile(c, r - 1) ~= 0 or r < 3 or r > LV.h then
        aviso("AQUI NO CABE LA BARRICADA", C.gris, 1.2); sonar(SFX.no); return false
    end
    LV.t[(r - 1) * LV.w + c] = 1
    LV.t[(r - 2) * LV.w + c] = 1
    Nivel.construirLotes()   -- (una vez al ponerla; no en cada cuadro)
    chispas((c - 0.5) * TS, (r - 1) * TS, C.amarillo, 12)
    sonar(SFX.compra)
    return true
end
-- TORRETA: 20 segundos le dispara al robot mas cercano (y al jefe)
function G.V4.ponerTorreta()
    local V4 = G.V4
    local slot
    for k = 1, 3 do
        local t = V4.torretas[k]
        if not t then t = {t = 0}; V4.torretas[k] = t end
        if t.t <= 0 then slot = t; break end
    end
    if not slot then aviso("YA HAY 3 TORRETAS", C.gris, 1.2); sonar(SFX.no); return false end
    slot.t, slot.cd = 20, 0.4
    slot.x = floor(J.x + J.w / 2 + J.face * 9)
    slot.y = floor(J.y + J.h)
    slot.ax, slot.ay = J.face, 0
    chispas(slot.x, slot.y - 4, C.cian, 10)
    sonar(SFX.compra)
    return true
end
function G.V4.actualizarTorretas(dt)
    local V4 = G.V4
    local a = ARMAS[1]
    for k = 1, #V4.torretas do
        local t = V4.torretas[k]
        if t.t > 0 then
            t.t = t.t - dt
            t.cd = t.cd - dt
            if t.cd <= 0 then
                t.cd = 0.45
                local tx, ty = t.x, t.y - 8
                local mejor, md, bx, by = nil, 110 * 110, 0, 0
                for i = 1, ENE.n do
                    local e = ENE[i]
                    if e.on and not e.d.inofensivo and not e.oculto and e.tipo ~= "jaula" and e.tipo ~= "caja" and enPantalla(e) then
                        local ex, ey = e.x + e.w / 2, e.y + e.h / 2
                        local dx, dy = ex - tx, ey - ty
                        local d = dx * dx + dy * dy
                        if d < md then md, mejor, bx, by = d, e, ex, ey end
                    end
                end
                if not mejor and B.on and B.entrando <= 0 and not B.muriendo then
                    local dx, dy = B.x + B.w / 2 - tx, B.y + B.h / 2 - ty
                    if dx * dx + dy * dy < 140 * 140 then mejor, bx, by = B, B.x + B.w / 2, B.y + B.h / 2 end
                end
                if mejor then
                    local dx, dy = bx - tx, by - ty
                    local dd = max(1, sqrt(dx * dx + dy * dy))
                    t.ax, t.ay = dx / dd, dy / dd
                    Jug.bala(tx + t.ax * 5, ty + t.ay * 5, t.ax * a.vel, t.ay * a.vel, a)
                    sonar(SFX.disparo)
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
            color(PAL.k); rect(x - 5, y - 4, 10, 4)
            color(PAL.h); rect(x - 4, y - 3, 8, 3)
            color(PAL.g); rect(x - 3, y - 10, 6, 6)
            color(PAL.s); rect(x - 3, y - 10, 6, 1)
            color(PAL.k); rect(floor(x - 1 + t.ax * 4), floor(y - 8 + t.ay * 4), 3, 3)
            lg.setColor(0.75, 0.3, 1, 0.6 + 0.4 * sin(tiempo * 9)); rect(x - 1, y - 8, 2, 2)
        end
    end
    lg.setColor(1, 1, 1)
end
-- lo nuevo se dibuja en el mundo (con la camara), justo despues del DRON AMIGO
G.V4.dronDibBase = V2.dibujarDron
function V2.dibujarDron()
    G.V4.dronDibBase()
    G.V4.dibujarTorretas()
    G.V4.dibujarAnims()
end
-- en el marcador: que tienes listo para ABAJO + X
G.V4.hudBase = Dib.hud
function Dib.hud()
    G.V4.hudBase()
    local V4 = G.V4
    local id = V4.hayUsables() and V4.elegido()
    if id then
        local n = V4.FJ.cantidad(id)
        local k = V4.sel * 100 + n
        if k ~= V4.hudK then V4.hudK = k; V4.hudS = "ABAJO+X: " .. V4.NOMBRE_USO[id] .. " " .. n end
        textoSombra(V4.hudS, 2, 37, C.rosa)   -- debajo del COMBO
    end
end
-- en el menu de un boton: ABAJO + X usa, ABAJO + L1 cambia (sin cosas de la FORJA, X sigue cambiando el arma)
G.V4.botonBase = Menu.boton
function Menu.boton(id)
    if G.estado == "juego" and (id == "x" or id == "l1") and IN.boton("abajo") and G.V4.hayUsables() then
        if id == "x" then G.V4.usar() else G.V4.cambiar() end
        return
    end
    return G.V4.botonBase(id)
end

-- ---------------------------------------------------------------- DOOMSDAY 2: el choque de planetas
G.V4.forzarBase = V3.forzarDoomsday
function V3.forzarDoomsday()
    if not G.V4.EV.activo() then return end   -- (4.0) el evento termino el 28 de febrero de 2027
    G.V4.forzarBase()
    G.V4.pedT = 6
end
G.V4.escenaBase = V3.escena
function V3.escena(l1, l2, dur)
    if l1 == "NOOO! PERDI!" then G.V4.modoCine = "derrota"
    elseif l1 == "ME VOY... POR" then G.V4.modoCine = "risa"
    else G.V4.modoCine = "furia" end
    return G.V4.escenaBase(l1, l2, dur)
end
-- EL REY DEL FIN ahora es el de evento.lua (TRAJE AZUL, CAPA y MASCARA DE METAL)
G.V4.reyViejo = V3.dibujarRey   -- (antes) el REY de rectangulos con corona de la 3.0
function V3.dibujarRey(x, y, s, flash, a)
    if (a or 1) < 0.15 then return end
    local V4 = G.V4
    local d = V3.dd
    local modo
    if V3.cine.t > 0 then modo = V4.modoCine or "parado"
    elseif d.fase == "aviso" then modo = "risa"
    elseif d.fase == "rey" and d.t < 10 then modo = "furia"
    else modo = "parado" end
    V4.EV.dibujarVillano(x, y - 21 * s, s * 0.9, tiempo, modo, flash)
    lg.setColor(1, 1, 1)
end
G.V4.dibHudBase = V3.dibujarHUD
function V3.dibujarHUD()
    local V4 = G.V4
    local d = V3.dd
    local f = d.fase
    if V4.lluT > 0 then   -- pedazos de planeta que caen (debajo del marcador)
        lg.push(); lg.translate(0, 11); V4.EV.dibujarLluvia(W, H - 11); lg.pop()
        lg.setColor(1, 1, 1)
    end
    if f == "aviso" and d.t > 2 then   -- la escena de cine: los planetas chocan detras del REY DEL FIN
        local tc = (V3.DD_AVISO - d.t) * 1.45
        V4.EV.dibujarChoque(tc, 0, 0, W, H, 1)
        lg.setColor(1, 1, 1)
        if tc > 2.2 then V4.vioChoque = true; if G.LG then G.LG.ganar("choque") end end
    end
    V4.dibHudBase()
end
G.V4.actBase = V3.actualizar
function V3.actualizar(dt)
    G.V4.actBase(dt)
    if LV then G.V4.actualizar(dt) end
end
function G.V4.actualizar(dt)
    local V4 = G.V4
    local d = V3.dd
    local f = d.fase
    for k = 1, #V4.anims do local a = V4.anims[k]; if a.t < 1 then a.t = a.t + dt end end
    local llueve = f == "activo" or f == "rey" or f == "fin"
    if llueve then V4.lluT = 3 end
    if V4.lluT > 0 then V4.lluT = V4.lluT - dt; V4.EV.lluvia(dt, llueve and 25 or 0) end   -- (sin DOOMSDAY no se mueve nada)
    if G.estado ~= "juego" then return end
    V4.actualizarTorretas(dt)
    -- PEDRUSCOS: pedazos del planeta que bajan en la INVASION y con el REY
    if (f == "activo" or f == "rey") and not LV.vertical then
        V4.pedT = V4.pedT - dt
        if V4.pedT <= 0 then
            V4.pedT = 6 + rnd() * 3
            if V3.contarDD() < 12 then
                local x = cam.x + 20 + rnd() * (W - 40)
                local e = Ene.crear("pedrusco", x, cam.y - 12)
                if e then e.dd = true; chispas(x + 5, cam.y + 14, C.naranja, 8) end
            end
        end
    end
end

-- ---------------------------------------------------------------- menus
table.insert(TITULO_OPS, #TITULO_OPS, "FORJA")   -- antes de SALIR
table.insert(PAUSA_OPS, #PAUSA_OPS, "FORJA")     -- antes de SALIR
MENU3.clave, MENU3.pclave = nil, nil
function G.V4.etiqueta()
    local V4 = G.V4
    local t = V4.FJ.textoMenu()
    if t ~= V4.etT then V4.etT = t; V4.etX = floor((W - textoAncho(t)) / 2) end
    return t, V4.etX
end

-- ---------------------------------------------------------------- LOGROS de la 4.0 (los revisa G.LGX.revisar)
function G.V4.revisarLogros(LG)
    local F = G.V4.FJ
    if not F then return end
    LG.progreso("forja_1", F.fabricadas or 0, 1)
    LG.progreso("forja_10", F.fabricadas or 0)
    if F.tiene("canon_ds") then LG.ganar("canon_ds") end
end

-- ---------------------------------------------------------------- LA FORJA: iconos y recetas
G.V4.ICONO = {}
do
    local g = love.graphics
    local I = G.V4.ICONO
    local CH, DS, DS2 = {0.62, 0.64, 0.72}, {0.62, 0.2, 0.9}, {1, 0.2, 0.35}
    local function canon(x, y, c1, c2)
        g.setColor(0.2, 0.2, 0.26); g.rectangle("fill", x + 1, y + 8, 6, 6)
        g.setColor(c1[1], c1[2], c1[3]); g.rectangle("fill", x + 2, y + 5, 12, 5)
        g.setColor(c2[1], c2[2], c2[3]); g.rectangle("fill", x + 12, y + 4, 3, 7)
        g.setColor(1, 1, 1, 0.5); g.rectangle("fill", x + 3, y + 5, 8, 1)
    end
    local function peto(x, y, c1, c2)
        g.setColor(c1[1] * 0.6, c1[2] * 0.6, c1[3] * 0.6); g.rectangle("fill", x + 1, y + 2, 4, 4); g.rectangle("fill", x + 11, y + 2, 4, 4)
        g.setColor(c1[1], c1[2], c1[3]); g.polygon("fill", x + 3, y + 2, x + 13, y + 2, x + 13, y + 11, x + 8, y + 15, x + 3, y + 11)
        g.setColor(c2[1], c2[2], c2[3]); g.rectangle("fill", x + 7, y + 4, 2, 8)
        g.setColor(1, 1, 1, 0.45); g.rectangle("fill", x + 4, y + 3, 2, 6)
    end
    I.canon = function(x, y) canon(x, y, CH, {1, 0.9, 0.25}) end
    I.canon_ds = function(x, y)
        g.setColor(0.8, 0.2, 1, 0.3 + 0.15 * math.sin(tiempo * 5)); g.circle("fill", x + 8, y + 8, 8, 12)
        canon(x, y, DS, DS2)
    end
    I.casco = function(x, y)
        g.setColor(CH[1], CH[2], CH[3]); g.arc("fill", x + 8, y + 10, 7, math.pi, 2 * math.pi, 12); g.rectangle("fill", x + 1, y + 10, 14, 2)
        g.setColor(0.4, 0.95, 1); g.rectangle("fill", x + 4, y + 7, 8, 2)
        g.setColor(1, 1, 1, 0.5); g.rectangle("fill", x + 4, y + 4, 2, 2)
    end
    I.armadura_ds = function(x, y) peto(x, y, DS, DS2) end
    I.granada_ds = function(x, y)
        g.setColor(0.3, 0.3, 0.36); g.rectangle("fill", x + 6, y + 1, 4, 3)
        g.setColor(DS[1], DS[2], DS[3]); g.circle("fill", x + 8, y + 10, 5.5, 12)
        g.setColor(1, 0.6, 1); g.rectangle("fill", x + 5, y + 7, 2, 2)
        g.setColor(1, 0.85, 0.3); g.rectangle("fill", x + 10, y + 1, 3, 1)
    end
    I.botiquin = function(x, y)
        g.setColor(1, 1, 1); g.rectangle("fill", x + 2, y + 4, 12, 10)
        g.setColor(0.95, 0.27, 0.3); g.rectangle("fill", x + 7, y + 5, 2, 8); g.rectangle("fill", x + 4, y + 8, 8, 2)
        g.setColor(0.6, 0.6, 0.65); g.rectangle("fill", x + 6, y + 2, 4, 2)
    end
    I.barricada = function(x, y)
        g.setColor(0.45, 0.47, 0.55); g.rectangle("fill", x + 3, y + 1, 10, 14)
        g.setColor(0.25, 0.26, 0.32)
        g.rectangle("fill", x + 3, y + 5, 10, 1); g.rectangle("fill", x + 3, y + 10, 10, 1)
        g.rectangle("fill", x + 8, y + 1, 1, 4); g.rectangle("fill", x + 5, y + 6, 1, 4); g.rectangle("fill", x + 10, y + 11, 1, 4)
        g.setColor(1, 0.85, 0.3); g.rectangle("fill", x + 3, y + 1, 10, 1)
    end
    I.torreta = function(x, y)
        g.setColor(0.2, 0.2, 0.26); g.rectangle("fill", x + 3, y + 12, 10, 3)
        g.setColor(0.45, 0.48, 0.58); g.rectangle("fill", x + 4, y + 5, 8, 7)
        g.setColor(0.75, 0.3, 1); g.rectangle("fill", x + 7, y + 7, 2, 2)
        g.setColor(0.2, 0.2, 0.26); g.rectangle("fill", x + 11, y + 6, 4, 2)
    end
    I.dron_ds = function(x, y)
        g.setColor(0.3, 0.3, 0.36); g.rectangle("fill", x + 1, y + 3, 14, 2)
        g.setColor(DS[1], DS[2], DS[3]); g.rectangle("fill", x + 4, y + 6, 8, 6)
        g.setColor(1, 0.3, 0.4); g.rectangle("fill", x + 7, y + 8, 2, 2)
        g.setColor(0.3, 0.3, 0.36); g.rectangle("fill", x + 5, y + 12, 1, 2); g.rectangle("fill", x + 10, y + 12, 1, 2)
    end
    I.amuleto = function(x, y)
        g.setColor(1, 0.85, 0.3); g.line(x + 4, y + 1, x + 8, y + 6, x + 12, y + 1)
        g.setColor(DS[1], DS[2], DS[3]); g.polygon("fill", x + 8, y + 5, x + 13, y + 10, x + 8, y + 15, x + 3, y + 10)
        g.setColor(1, 0.7, 1); g.rectangle("fill", x + 7, y + 8, 2, 2)
    end
    I.visor = function(x, y)
        g.setColor(0.25, 0.55, 1); g.rectangle("fill", x + 3, y + 3, 10, 11)
        g.setColor(DS[1], DS[2], DS[3]); g.rectangle("fill", x + 2, y + 6, 12, 3)
        g.setColor(1, 0.6, 1); g.rectangle("fill", x + 10, y + 6, 2, 1)
    end
    I.vender = function(x, y)
        g.setColor(1, 0.85, 0.25); g.circle("fill", x + 10, y + 10, 5, 12)
        g.setColor(1, 0.95, 0.55); g.rectangle("fill", x + 9, y + 7, 2, 6)
        g.setColor(CH[1], CH[2], CH[3]); g.rectangle("fill", x + 1, y + 2, 7, 5)
        g.setColor(0.3, 0.3, 0.36); g.rectangle("fill", x + 3, y + 3, 2, 2)
    end
end
G.V4.RECETAS = {
    {id = "canon", nombre = "CANON DE CHATARRA", cat = "ARMAS", txt = "TUS BALAS PEGAN 25% MAS",
     costo = {chatarra = 6, monedas = 120}},
    {id = "canon_ds", nombre = "CANON DOOMSITA", cat = "ARMAS", txt = "BALAS +50% Y MAS RAPIDAS",
     costo = {doomsita = 30, chatarra = 12}, requiere = "canon"},
    {id = "casco", nombre = "CASCO DE CHATARRA", cat = "ARMADURAS", txt = "+1 ESCUDO EN CADA VIDA",
     costo = {chatarra = 5, monedas = 80}},
    {id = "armadura_ds", nombre = "ARMADURA DOOMSITA", cat = "ARMADURAS", txt = "+1 CORAZON EN CADA MISION",
     costo = {doomsita = 25, chatarra = 10}, requiere = "casco"},
    {id = "granada_ds", nombre = "GRANADA DOOMSITA", cat = "MUNICION", txt = "ABAJO+X: EXPLOTA LA PANTALLA",
     costo = {doomsita = 10, chatarra = 2}, cuantos = 3, max = 9},
    {id = "botiquin", nombre = "BOTIQUIN", cat = "MUNICION", txt = "+1 CORAZON SI TE QUEDA 1",
     costo = {chatarra = 3, monedas = 40}, cuantos = 2, max = 4},
    {id = "barricada", nombre = "BARRICADA", cat = "BLOQUES", txt = "ABAJO+X: PON UN MURO ENFRENTE",
     costo = {chatarra = 2, monedas = 20}, cuantos = 4, max = 12},
    {id = "torreta", nombre = "TORRETA", cat = "BLOQUES", txt = "ABAJO+X: DISPARA SOLA 20 SEG",
     costo = {chatarra = 8, monedas = 60}, cuantos = 2, max = 6},
    {id = "dron_ds", nombre = "DRON DOOMSITA", cat = "OBJETOS", txt = "UN DRON TE AYUDA AL EMPEZAR",
     costo = {doomsita = 15, chatarra = 6}},
    {id = "amuleto", nombre = "AMULETO DE COFRES", cat = "OBJETOS", txt = "SALEN EL DOBLE DE COFRES",
     costo = {doomsita = 15, chatarra = 5}},
    {id = "visor", nombre = "VISOR DOOMSITA", cat = "OBJETOS", txt = "UN VISOR MORADO PARA MAXI",
     costo = {doomsita = 20, chatarra = 6}},
    {id = "vender", nombre = "VENDER 5 CHATARRAS", cat = "OBJETOS", txt = "TE PAGAN 40 MONEDAS",
     costo = {chatarra = 5}, repetir = true},
}
for _, r in ipairs(G.V4.RECETAS) do r.icono = G.V4.ICONO[r.id] end
function G.V4.calcular()
    local F = G.V4.FJ
    G.V4.dmgX = F.tiene("canon_ds") and 1.5 or (F.tiene("canon") and 1.25 or 1)
end
function G.V4.alFabricar(id)
    local V4 = G.V4
    if id == "vender" then save.monedas = save.monedas + 40 end
    for k, u in ipairs(V4.USABLES) do if u == id then V4.sel = k end end   -- lo que acabas de hacer queda listo
    V4.calcular()
    guardar()
end
G.V4.FJ = require("forja")
G.V4.FJ.iniciar({
    juego = "comandomaximot", ancho = W, alto = H,
    materiales = {
        {id = "doomsita", nombre = "DOOMSITA", corto = "DOOMSITA", col = C.rosa,
         tener = function() return save and save.doomsita or 0 end,
         gastar = function(n) save.doomsita = max(0, (save.doomsita or 0) - n) end},
        {id = "chatarra", nombre = "CHATARRA", corto = "CHATARRA", col = {0.62, 0.64, 0.72}},   -- la guarda la FORJA
        {id = "monedas", nombre = "MONEDAS", corto = "MONEDAS", col = C.amarillo,
         tener = function() return save and save.monedas or 0 end,
         gastar = function(n) save.monedas = max(0, save.monedas - n) end},
    },
    recetas = G.V4.RECETAS,
    sonarMenu = function() sonar(SFX.menu) end,
    alFabricar = G.V4.alFabricar,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.oscuro, fondo = C.fondo},
})
G.V4.FJ.enganchar()
G.V4.calcular()
-- (4.0) fin

-- MaximotOS: MENU RAPIDO (SELECT en la consola, F1 en la PC): seguir, guardar, cargar, brillo, volumen, salir, apagar
require("menurapido").poner({nombre = "COMANDO MAXIMOT", guardar = function() guardar() end})
