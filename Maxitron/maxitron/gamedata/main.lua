-- =====================================================================
-- MAXITRON  -  juego original de Maximoto Games para MaximotOS (LOVE 11.5)
-- =====================================================================
-- Accion y plataformas. Eres MAXITRON, un robot naranja y verde con visor
-- y un canon en el hombro. El PROFESOR TORNILLO construyo 8 robots jefes.
-- Elige en que orden visitarlos, vence a cada jefe y gana su arma: cada
-- jefe es debil al arma de otro. Con los 8 vencidos se abre la FORTALEZA
-- de TORNILLO (3 niveles, los 8 jefes otra vez y el jefe final).
-- MUNDO ESTELAR (contenido nuevo): con 3 jefes vencidos se abre un mundo
-- extra de 4 niveles (SELVA METALICA, DESIERTO SOLAR, FABRICA DE JUGUETES,
-- ESTACION LUNAR) con 6 enemigos nuevos, 4 jefes nuevos (el ultimo es el
-- REY COMETA) y 4 armas nuevas: MISIL GUIA, ESCUDO HOJA, BOMBA SOLAR y
-- ONDA SISMICA.
--
-- Consola: cruceta/stick mover y subir escaleras, A saltar,
--          abajo + A deslizar, B disparar (mantener = carga),
--          X/Y usar BATERIA, L1/R1 cambiar arma, START pausa y armas,
--          SELECT + START salir.
-- PC:      flechas/WASD, Z saltar, X disparar, C bateria, Q/E armas,
--          Enter pausa, Esc atras.
-- Todo el arte, la musica y los sonidos se dibujan/generan con codigo.
-- =====================================================================
local W, H = 200, 200
local T = 8
local FILAS = 25
local PASO = 1 / 60
local floor, min, max, abs, sin, cos, sqrt, atan2 = math.floor, math.min, math.max, math.abs, math.sin, math.cos, math.sqrt, math.atan2
local PI = math.pi
local rnd = love.math.random
local lg = love.graphics

local G = {estado = "titulo", t = 0, acum = 0, temblor = 0, flash = 0, forzar = nil, dios = false, menu = {}}
local U, F, SND, MUS, S, ART, SPR, Lz = {}, {}, {}, {}, {}, {}, {}, {}
local N, HE, P, EN, BL, JF, IN, M, DIB = {}, {}, {}, {}, {}, {}, {}, {}, {}
local save
local canvas
local escala, offX, offY = 3, 0, 0

-- ------------------------------------------------------------------ colores
local C = {
    negro = {0, 0, 0}, blanco = {1, 1, 1}, fondo = {0.04, 0.04, 0.08},
    panel = {0.09, 0.09, 0.16}, panel2 = {0.16, 0.16, 0.27}, panel3 = {0.24, 0.24, 0.38},
    gris = {0.62, 0.64, 0.72}, grisC = {0.82, 0.84, 0.9}, grisO = {0.34, 0.35, 0.45}, oscuro = {0.07, 0.05, 0.1},
    rojo = {1, 0.25, 0.22}, rojoO = {0.55, 0.08, 0.1},
    naranja = {1, 0.56, 0.12}, naranjaC = {1, 0.8, 0.42}, naranjaO = {0.7, 0.3, 0.06},
    amarillo = {1, 0.9, 0.25}, dorado = {1, 0.78, 0.2},
    verde = {0.25, 0.82, 0.33}, verdeC = {0.62, 1, 0.52}, verdeO = {0.07, 0.44, 0.2},
    azul = {0.25, 0.5, 1}, azulO = {0.1, 0.2, 0.55}, cian = {0.4, 0.92, 1}, morado = {0.62, 0.38, 1}, moradoO = {0.3, 0.15, 0.5},
    rosa = {1, 0.45, 0.75}, cafe = {0.55, 0.35, 0.2}, cafeO = {0.32, 0.2, 0.12}, piel = {1, 0.82, 0.68},
}
local function color(c, a) lg.setColor(c[1], c[2], c[3], a or 1) end

-- cadenas de numeros ya hechas (sin basura cada cuadro)
local NUM = setmetatable({}, {__index = function(t, k) local s = tostring(k); t[k] = s; return s end})

-- ------------------------------------------------------------------ utilidades
function U.clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
function U.acercar(v, meta, d) if v < meta then return min(meta, v + d) else return max(meta, v - d) end end
function U.choca(a, b) return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h end
function U.chocaR(a, x, y, w, h) return a.x < x + w and x < a.x + a.w and a.y < y + h and y < a.y + a.h end
function U.signo(v) if v < 0 then return -1 end return 1 end

-- ------------------------------------------------------------------ fuente pixel 3x5 (la de los juegos Maximoto, con Ñ)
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
    ["Ñ"]={"1111","0000","1101","1011","1001"},
    ["0"]={"111","101","101","101","111"}, ["1"]={"010","110","010","010","111"}, ["2"]={"110","001","010","100","111"},
    ["3"]={"110","001","010","001","110"}, ["4"]={"101","101","111","001","001"}, ["5"]={"111","100","110","001","110"},
    ["6"]={"011","100","111","101","111"}, ["7"]={"111","001","010","010","010"}, ["8"]={"111","101","111","101","111"},
    ["9"]={"111","101","111","001","110"}, ["."]={"000","000","000","000","010"}, ["!"]={"010","010","010","000","010"},
    ["-"]={"000","000","111","000","000"}, [":"]={"000","010","000","010","000"}, ["x"]={"000","101","010","101","000"},
    ["+"]={"000","010","111","010","000"}, ["/"]={"001","001","010","100","100"}, ["%"]={"101","001","010","100","101"},
    [","]={"000","000","000","010","100"}, ["?"]={"110","001","010","000","010"}, [">"]={"100","010","001","010","100"},
    ["<"]={"001","010","100","010","001"}, [" "]={"000","000","000","000","000"},
    ["("]={"01","10","10","10","01"}, [")"]={"10","01","01","01","10"}, ["'"]={"1","1","0","0","0"},
    ["="]={"000","111","000","111","000"},
}
local function glifo(ch) return GLIFOS[ch] or GLIFOS[ch:upper()] or GLIFOS[" "] end

function F.crear()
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
    F.fuente = lg.newImageFont(id, table.concat(chars), 1)
    F.fuente:setFilter("nearest", "nearest")
    lg.setFont(F.fuente)
end

function F.ancho(s) return F.fuente:getWidth(s) - 1 end
local function revisar(s, x, y, w, h)
    if G.revisarTexto and (x < 0 or y < 0 or x + w > W or y + h > H) then
        G.textoMal = (G.textoMal or "") .. "[" .. s .. " @" .. floor(x) .. "," .. floor(y) .. "]"
    end
end
function F.texto(s, x, y, c, a)
    if c then color(c, a) end
    lg.print(s, x, y)
    if G.revisarTexto then revisar(s, x, y, F.ancho(s), 5) end
end
function F.centro(s, y, c, a) F.texto(s, floor((W - F.ancho(s)) / 2), y, c, a) end
function F.sombra(s, x, y, c)
    color(C.oscuro); lg.print(s, x + 1, y + 1)
    F.texto(s, x, y, c)
end
function F.centroS(s, y, c) F.sombra(s, floor((W - F.ancho(s)) / 2), y, c) end
function F.grande(s, x, y, e, c, sombra)
    if sombra then color(C.oscuro); lg.print(s, x + e, y + e, 0, e, e) end
    color(c); lg.print(s, x, y, 0, e, e)
    if G.revisarTexto then revisar(s, x, y, F.ancho(s) * e, 5 * e) end
end
function F.lineas(txt, ancho)
    local lineas, actual = {}, ""
    for palabra in txt:gmatch("%S+") do
        local prueba = (actual == "") and palabra or (actual .. " " .. palabra)
        if F.ancho(prueba) > ancho and actual ~= "" then lineas[#lineas + 1] = actual; actual = palabra
        else actual = prueba end
    end
    if actual ~= "" then lineas[#lineas + 1] = actual end
    return lineas
end

-- ------------------------------------------------------------------ sonidos generados (originales)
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
local function cuadrada(f, t) return (sin(2 * PI * f * t) >= 0) and 1 or -1 end
local function triangulo(f, t) local p = (f * t) % 1; return 4 * abs(p - 0.5) - 1 end
local function ruido() return love.math.random() * 2 - 1 end

function SND.cargar()
    SFX.salto   = generar(0.12, function(t, p) return cuadrada(330 + 500 * p, t) end, 0.07)
    SFX.aterriza = generar(0.05, function(t, p) return ruido() * 0.5 + cuadrada(90, t) * 0.4 end, 0.06)
    SFX.disparo = generar(0.07, function(t, p) return cuadrada(980 - 500 * p, t) * 0.7 + triangulo(1960, t) * 0.3 end, 0.05)
    SFX.carga   = generar(0.15, function(t, p) return triangulo(400 + 900 * p, t) end, 0.05)
    SFX.cargaG  = generar(0.25, function(t, p) return cuadrada(180 - 80 * p, t) * 0.6 + ruido() * 0.3 end, 0.12)
    SFX.golpe   = generar(0.06, function(t, p) return cuadrada(260 - 120 * p, t) end, 0.08)
    SFX.inmune  = generar(0.05, function(t, p) return cuadrada(1500, t) end, 0.05)
    SFX.boom    = generar(0.35, function(t, p) return ruido() * (1 - p) + cuadrada(70 - 30 * p, t) * 0.4 end, 0.18)
    SFX.boomG   = generar(0.9, function(t, p) return ruido() * (1 - p * 0.7) + cuadrada(50, t) * 0.5 end, 0.28)
    SFX.danio   = generar(0.22, function(t, p) return cuadrada(520 - 300 * p, t) * ((floor(p * 12) % 2 == 0) and 1 or 0.3) end, 0.12)
    SFX.item    = generar(0.12, function(t, p) return cuadrada((p < 0.4) and 880 or 1320, t) end, 0.06)
    SFX.tornillo = generar(0.08, function(t, p) return triangulo((p < 0.5) and 1568 or 2093, t) end, 0.08)
    SFX.llenar  = generar(0.05, function(t, p) return cuadrada(1046, t) end, 0.04)
    SFX.vida    = generar(0.7, function(t, p)
        local notas = {523, 659, 784, 1046, 784, 1046, 1318, 1318}
        return cuadrada(notas[min(8, floor(p * 8) + 1)], t)
    end, 0.1)
    SFX.menu    = generar(0.04, function(t) return cuadrada(740, t) end, 0.07)
    SFX.no      = generar(0.18, function(t, p) return cuadrada((p < 0.5) and 220 or 160, t) end, 0.1)
    SFX.compra  = generar(0.35, function(t, p) return cuadrada((p < 0.3) and 988 or 1480, t) end, 0.09)
    SFX.puerta  = generar(0.5, function(t, p) return cuadrada(60 + 40 * sin(p * 40), t) * 0.6 + ruido() * 0.3 end, 0.1)
    SFX.alarma  = generar(0.9, function(t, p) return cuadrada((floor(p * 6) % 2 == 0) and 660 or 440, t) end, 0.08)
    SFX.muerte  = generar(0.9, function(t, p) return cuadrada(600 * (1 - p) + 60, t) * 0.6 + ruido() * 0.3 * p end, 0.14)
    SFX.arma    = generar(1.1, function(t, p)
        local notas = {392, 523, 659, 784, 659, 784, 1046, 1046, 1046}
        return cuadrada(notas[min(9, floor(p * 9) + 1)], t) * 0.7 + triangulo(notas[min(9, floor(p * 9) + 1)] / 2, t) * 0.3
    end, 0.11)
    SFX.fuego   = generar(0.15, function(t, p) return ruido() * 0.6 + cuadrada(200 - 100 * p, t) * 0.4 end, 0.08)
    SFX.rayo    = generar(0.15, function(t, p) return cuadrada(1200 + 800 * sin(p * 60), t) end, 0.05)
    SFX.hielo   = generar(0.12, function(t, p) return triangulo(2000 - 800 * p, t) end, 0.07)
    SFX.viento  = generar(0.3, function(t, p) return ruido() * 0.7 * sin(p * PI) end, 0.1)
    SFX.taladro = generar(0.15, function(t, p) return cuadrada(140 + 60 * ((floor(p * 30)) % 2), t) end, 0.07)
    SFX.laser   = generar(0.18, function(t, p) return cuadrada(2400 - 1800 * p, t) end, 0.05)
    SFX.shuri   = generar(0.1, function(t, p) return triangulo(900 + 300 * sin(p * 20), t) end, 0.06)
    SFX.burbuja = generar(0.12, function(t, p) return triangulo(500 + 700 * p, t) end, 0.08)
    SFX.pausa   = generar(0.12, function(t, p) return cuadrada((p < 0.5) and 523 or 784, t) end, 0.07)
    SFX.check   = generar(0.4, function(t, p) return triangulo((p < 0.33) and 784 or ((p < 0.66) and 988 or 1318), t) end, 0.12)
end

local voces = {}
function SND.tocar(nombre)
    local s = SFX[nombre]
    if not s or not save or not save.sonido then return end
    local p = voces[s]
    if not p then p = {i = 0}; voces[s] = p end
    p.i = p.i % 3 + 1
    local v = p[p.i]
    if not v then v = s:clone(); p[p.i] = v end
    v:stop(); v:play()
end

-- ------------------------------------------------------------------ musica chiptune original (se genera la primera vez que suena)
local function componer(bpm, mel, baseMel, bajo, baseBajo, bateria)
    local sr = 22050
    local paso = 60 / bpm / 4
    local porPaso = floor(paso * sr)
    local sd = love.sound.newSoundData(porPaso * #mel, sr, 16, 1)
    local fase1, fase2, semilla = 0, 0, 7
    for s = 1, #mel do
        local fm = mel[s] and baseMel * 2 ^ (mel[s] / 12)
        local nb = bajo[(s - 1) % #bajo + 1]
        local fb = nb and baseBajo * 2 ^ (nb / 12)
        for i = 0, porPaso - 1 do
            local p = i / porPaso
            local v = 0
            if fm then
                fase1 = fase1 + fm / sr
                local ciclo = (s % 8 < 4) and 0.25 or 0.5
                v = v + ((fase1 % 1 < ciclo) and 0.07 or -0.07) * (1 - p * 0.5)
            end
            if fb then
                fase2 = fase2 + fb / sr
                v = v + (4 * abs(fase2 % 1 - 0.5) - 1) * 0.15 * (1 - p * 0.3)
            end
            if bateria and p < 0.3 and (s % 4 == 1 or (bateria == 2 and s % 2 == 1)) then
                semilla = (semilla * 1103515245 + 12345) % 2147483648
                v = v + (semilla / 2147483648 - 0.5) * ((s % 8 == 5) and 0.12 or 0.06) * (1 - p * 3.3)
            end
            sd:setSample((s - 1) * porPaso + i, max(-1, min(1, v)))
        end
    end
    local src = love.audio.newSource(sd, "static")
    src:setLooping(true)
    return src
end
local function patronBajo(raices, estilo)
    local t = {}
    for _, r in ipairs(raices) do
        for k = 0, 15 do
            if estilo == 2 then t[#t + 1] = (k % 2 == 0) and r or ((k % 4 == 1) and r + 12 or false)
            elseif k % 4 == 0 then t[#t + 1] = r
            elseif k % 4 == 2 then t[#t + 1] = r + 7
            else t[#t + 1] = false end
        end
    end
    return t
end
local _ = false
MUS.def = {
    titulo = {132, {0,_,7,_,12,_,7,_, 10,_,_,9,_,7,_,_, 5,_,9,_,12,_,14,_, 12,_,_,_,_,_,7,_,
                    0,_,7,_,12,_,15,_, 14,_,12,_,10,_,12,_, 7,_,5,_,3,_,2,_, 0,_,_,_,_,_,_,_}, 330, {0, -2, -4, -5}, 82, 1},
    menu   = {112, {0,_,4,_,9,_,4,_, 7,_,_,_,5,_,4,_, 2,_,5,_,9,_,5,_, 7,_,_,_,_,_,_,_,
                    0,_,4,_,9,_,12,_, 11,_,9,_,7,_,9,_, 5,_,4,_,2,_,4,_, 0,_,_,_,_,_,_,_}, 392, {0, -3, 5, 7}, 98, false},
    nivelA = {150, {0,0,_,3,_,5,_,7, _,10,_,7,5,_,3,_, 0,0,_,3,_,5,_,8, _,7,_,5,3,_,2,_,
                    0,0,_,3,_,5,_,7, _,10,_,12,10,_,7,_, 8,_,7,_,5,_,3,_, 2,_,_,_,3,_,_,_}, 330, {0, 0, -4, -2}, 82, 2},
    nivelB = {144, {7,_,5,7,_,10,_,7, 5,_,3,_,0,_,_,_, 3,_,5,_,7,_,10,_, 12,_,10,_,7,_,_,_,
                    7,_,5,7,_,10,_,12, 14,_,12,_,10,_,_,_, 15,_,14,_,12,_,10,_, 7,_,_,_,_,_,_,_}, 294, {0, 3, -2, -5}, 73, 2},
    nivelC = {138, {0,_,_,5,_,_,9,_, 7,_,5,_,4,_,2,_, 0,_,_,5,_,_,9,_, 12,_,_,_,11,_,_,_,
                    9,_,_,7,_,_,5,_, 4,_,5,_,7,_,9,_, 7,_,5,_,4,_,2,_, 0,_,_,_,_,_,_,_}, 349, {0, 5, -3, -5}, 87, 1},
    fortaleza = {128, {0,_,1,_,0,_,_,7, 6,_,_,_,5,_,_,_, 0,_,1,_,0,_,_,8, 7,_,_,_,6,_,_,_,
                    3,_,4,_,3,_,_,10, 9,_,_,_,8,_,7,_, 6,_,5,_,4,_,1,_, 0,_,_,_,_,_,_,_}, 262, {0, 0, 1, -1}, 65, 2},
    jefe   = {164, {0,_,0,12,_,0,_,10, 0,_,0,8,_,7,_,6, 0,_,0,12,_,0,_,10, 15,_,14,_,12,_,10,_,
                    0,_,0,12,_,0,_,10, 0,_,0,8,_,7,_,6, 5,_,6,_,7,_,8,_, 10,_,11,_,12,_,_,_}, 247, {0, 0, -2, -1}, 62, 2},
    final  = {172, {0,3,7,3,0,3,7,3, 1,4,8,4,1,4,8,4, 0,3,7,3,0,3,7,3, 11,8,7,5,3,2,1,_,
                    0,3,7,12,7,3,0,_, 1,4,8,13,8,4,1,_, 3,7,10,15,10,7,3,_, 2,_,1,_,0,_,_,_}, 233, {0, 1, 0, -1}, 58, 2},
}
MUS.cache = {}
MUS.actual = nil
MUS.nombre = nil
function MUS.tocar(nombre)
    if nombre == MUS.nombre and (not save or save.musica) then return end
    MUS.nombre = nombre
    if MUS.actual then MUS.actual:stop(); MUS.actual = nil end
    if not nombre or not save or not save.musica then return end
    local m = MUS.cache[nombre]
    if not m then
        local d = MUS.def[nombre]
        if not d then return end
        m = componer(d[1], d[2], d[3], patronBajo(d[4], (d[6] == 2) and 2 or 1), d[5], d[6])
        MUS.cache[nombre] = m
    end
    MUS.actual = m
    m:setVolume(0.5); m:play()
end

-- ------------------------------------------------------------------ datos del juego
-- armas: 0 es el canon del hombro; 1..8 las de los jefes
local ARMAS = {
    [0] = {nombre = "MAXI CAÑON", corto = "CAÑON", col = {0.45, 1, 0.7}, costo = 0},
    {nombre = "LLAMARADA",   corto = "FUEGO",   col = {1, 0.42, 0.15}, costo = 2, jefe = 1, sonido = "fuego"},
    {nombre = "RAYO CHISPA", corto = "RAYO",    col = {1, 0.95, 0.3},  costo = 2, jefe = 2, sonido = "rayo"},
    {nombre = "ESCARCHA",    corto = "HIELO",   col = {0.55, 0.9, 1},  costo = 2, jefe = 3, sonido = "hielo"},
    {nombre = "TORNADO",     corto = "VIENTO",  col = {0.86, 0.8, 1},  costo = 3, jefe = 4, sonido = "viento"},
    {nombre = "TALADRO",     corto = "TALADRO", col = {0.92, 0.64, 0.3}, costo = 2, jefe = 5, sonido = "taladro"},
    {nombre = "LASER",       corto = "LASER",   col = {1, 0.35, 0.7},  costo = 3, jefe = 6, sonido = "laser"},
    {nombre = "SHURIKEN",    corto = "SHURI",   col = {0.68, 0.48, 1}, costo = 1, jefe = 7, sonido = "shuri"},
    {nombre = "BURBUJA",     corto = "BURBUJA", col = {0.3, 0.62, 1},  costo = 1, jefe = 8, sonido = "burbuja"},
    -- armas nuevas del MUNDO ESTELAR (se ganan al pasar cada nivel extra)
    {nombre = "MISIL GUIA",   corto = "MISIL",  col = {0.5, 1, 0.35},  costo = 2, jefe = 13, sonido = "taladro"},
    {nombre = "ESCUDO HOJA",  corto = "HOJAS",  col = {0.3, 0.85, 0.3}, costo = 3, jefe = 14, sonido = "viento"},
    {nombre = "BOMBA SOLAR",  corto = "BOMBA",  col = {1, 0.72, 0.1},  costo = 2, jefe = 15, sonido = "fuego"},
    {nombre = "ONDA SISMICA", corto = "ONDA",   col = {0.85, 0.55, 0.3}, costo = 2, jefe = 16, sonido = "taladro"},
}
local NARMAS = 12
local ENERGIA_MAX = 28

-- jefes: 1..8 los de las zonas; 9..12 los de la fortaleza. debil = arma que les pega fuerte
-- ciclo: BURBUJA>VOLCAN, LLAMARADA>GOLEM, ESCARCHA>TOPO, TALADRO>SIRENA, RAYO>ARAÑA, LASER>SAMURAI, SHURIKEN>HALCON, TORNADO>PULPO
local JEFES = {
    {nombre = "TITAN VOLCAN",     zona = "VOLCAN ROJO",      debil = 8, arma = 1, w = 22, h = 26, vuela = false,
     patron = {{"saltar"}, {"disparar", "fuego", 3, 0.3}, {"esperar", 0.4}, {"pisoton"}, {"esperar", 0.5}, {"disparar", "arco", 2, 0.4}}},
    {nombre = "SIRENA ELECTRICA", zona = "PLANTA VOLTIO",    debil = 5, arma = 2, w = 20, h = 24, vuela = true,
     patron = {{"volar"}, {"disparar", "rayo", 2, 0.5}, {"pilar", 2}, {"picada"}, {"volar"}, {"disparar", "rayo", 3, 0.35}}},
    {nombre = "GOLEM DE HIELO",   zona = "GLACIAR AZUL",     debil = 1, arma = 3, w = 24, h = 24, vuela = false,
     patron = {{"correr"}, {"disparar", "hielo3", 1, 0.3}, {"esperar", 0.4}, {"lluvia", "carambano", 4}, {"saltar"}, {"disparar", "hielo3", 2, 0.6}}},
    {nombre = "HALCON TORNADO",   zona = "TORRES DEL CIELO", debil = 7, arma = 4, w = 24, h = 20, vuela = true,
     patron = {{"volar"}, {"disparar", "tornado", 1, 0.5}, {"viento", 1.6}, {"picada"}, {"volar"}, {"disparar", "pluma", 3, 0.3}}},
    {nombre = "TOPO TALADRO",     zona = "MINA PROFUNDA",    debil = 3, arma = 5, w = 22, h = 22, vuela = false,
     patron = {{"excavar"}, {"esperar", 0.3}, {"disparar", "taladro", 2, 0.5}, {"lluvia", "roca", 3}, {"saltar"}, {"disparar", "taladro", 1, 0.4}}},
    {nombre = "ARAÑA LASER",      zona = "LABORATORIO X",    debil = 2, arma = 6, w = 24, h = 18, vuela = true,
     patron = {{"colgar"}, {"disparar", "laser", 1, 0.2}, {"invocar", "aranita", 2}, {"caer"}, {"disparar", "bola3", 2, 0.5}, {"colgar"}, {"disparar", "laser", 2, 0.9}}},
    {nombre = "SAMURAI SOMBRA",   zona = "CASTILLO NOCHE",   debil = 6, arma = 7, w = 18, h = 26, vuela = false,
     patron = {{"teleport"}, {"disparar", "shuriken", 1, 0.3}, {"esperar", 0.3}, {"correr"}, {"saltar"}, {"disparar", "shuriken", 2, 0.6}}},
    {nombre = "PULPO BURBUJA",    zona = "ARRECIFE HONDO",   debil = 4, arma = 8, w = 24, h = 24, vuela = false,
     patron = {{"saltar"}, {"disparar", "burbuja", 3, 0.35}, {"esperar", 0.3}, {"volar"}, {"disparar", "tinta", 3, 0.3}, {"caer"}}},
    {nombre = "GUARDIAN TUERCA",  zona = "FORTALEZA 1",      debil = 5, w = 26, h = 26, vuela = true,
     patron = {{"rebotar", 3.5}, {"disparar", "anillo", 1, 0.2}, {"rebotar", 2.5}, {"disparar", "bola3", 2, 0.4}}},
    {nombre = "TORNILLO MECA",    zona = "FORTALEZA 3",      debil = 4, w = 44, h = 40, vuela = false,
     patron = {{"caminar", 1.2}, {"disparar", "arco", 3, 0.35}, {"pisoton"}, {"misiles", 2}, {"caminar", 1.0}, {"disparar", "bola3", 2, 0.4}}},
    {nombre = "PLATILLO TORNILLO", zona = "FORTALEZA 3",     debil = 2, w = 36, h = 22, vuela = true,
     patron = {{"volar"}, {"bombas", 4}, {"disparar", "bola3", 2, 0.4}, {"picada"}, {"volar"}, {"misiles", 3}}},
    {nombre = "NUCLEO TORNILLO",  zona = "FORTALEZA 3",      debil = 6, w = 24, h = 24, vuela = true,
     patron = {{"orbita", 2.5}, {"disparar", "anillo", 1, 0.2}, {"orbita", 1.5}, {"lluvia", "tornillo", 5}, {"disparar", "anillo", 2, 0.7}}},
    -- 13..16: jefes del MUNDO ESTELAR (debiles a las armas nuevas)
    {nombre = "MONO GIGA",        zona = "SELVA METALICA",   debil = 12, w = 24, h = 26, vuela = false,
     patron = {{"saltar"}, {"disparar", "coco", 3, 0.35}, {"liana", 2.6}, {"pisoton"}, {"esperar", 0.4}, {"disparar", "shuriken", 1, 0.3}, {"esperar", 0.5}}},
    {nombre = "ESCORPION SOLAR",  zona = "DESIERTO SOLAR",   debil = 9, w = 30, h = 20, vuela = false,
     patron = {{"correr"}, {"disparar", "aguijon", 3, 0.3}, {"excavar"}, {"esperar", 0.3}, {"disparar", "anillo", 1, 0.2}, {"saltar"}, {"disparar", "aguijon", 2, 0.4}}},
    {nombre = "PAYASO RESORTE",   zona = "FABRICA JUGUETES", debil = 10, w = 22, h = 30, vuela = false,
     patron = {{"rebotar", 3}, {"disparar", "globo", 3, 0.45}, {"teleport"}, {"disparar", "bola3", 1, 0.3}, {"invocar", "escudero", 1}, {"saltar"}, {"esperar", 0.4}}},
    {nombre = "REY COMETA",       zona = "ESTACION LUNAR",   debil = 11, w = 30, h = 28, vuela = true,
     patron = {{"volar"}, {"meteoros", 6}, {"disparar", "bola3", 2, 0.4}, {"cometa"}, {"volar"}, {"disparar", "anillo", 2, 0.6}, {"picada"}}},
}

-- dificultad
local DIFS = {
    {nombre = "FACIL",   col = C.verde,    vida = 36, dano = 0.5, vidas = 5, jefeHp = 0.75, txt = "MAS VIDA. PINCHOS Y HOYOS SOLO LASTIMAN"},
    {nombre = "NORMAL",  col = C.amarillo, vida = 28, dano = 1,   vidas = 3, jefeHp = 1,    txt = "LA AVENTURA COMO SE PENSO"},
    {nombre = "DIFICIL", col = C.rojo,     vida = 28, dano = 1.5, vidas = 2, jefeHp = 1.15, txt = "LOS ENEMIGOS PEGAN MAS FUERTE"},
}

local MEDALLAS = {
    {id = "jefe1",    nombre = "PRIMER JEFE VENCIDO"},
    {id = "jefe4",    nombre = "CUATRO JEFES VENCIDOS"},
    {id = "jefe8",    nombre = "LOS OCHO JEFES"},
    {id = "debil",    nombre = "USASTE SU DEBILIDAD"},
    {id = "sindano",  nombre = "JEFE SIN RECIBIR DAÑO"},
    {id = "engrane",  nombre = "PRIMER ENGRANE DORADO"},
    {id = "engranes", nombre = "TODOS LOS ENGRANES"},
    {id = "rico",     nombre = "300 TORNILLOS JUNTADOS"},
    {id = "compras",  nombre = "5 COMPRAS EN LA TIENDA"},
    {id = "fuerte1",  nombre = "ENTRASTE A LA FORTALEZA"},
    {id = "campeon",  nombre = "VENCISTE A TORNILLO"},
    {id = "dificil",  nombre = "JEFE EN DIFICIL"},
    {id = "estrellas", nombre = "30 ESTRELLAS"},
    {id = "cazador",  nombre = "200 ENEMIGOS VENCIDOS"},
    {id = "estelar",  nombre = "MUNDO ESTELAR COMPLETO"},
    {id = "armas12",  nombre = "LAS 12 ARMAS"},
}

local TIENDA = {
    {id = "baterias",     nombre = "BATERIA",          txt = "LLENA TU VIDA CUANDO QUIERAS (X)", precio = {20}, max = 4},
    {id = "bateriasArma", nombre = "BATERIA DE ARMAS", txt = "LLENA LA ENERGIA DE TODAS LAS ARMAS", precio = {25}, max = 3},
    {id = "vidas",        nombre = "VIDA EXTRA",       txt = "UNA OPORTUNIDAD MAS", precio = {15}, max = 9},
    {id = "blindaje",     nombre = "BLINDAJE",         txt = "+4 DE VIDA MAXIMA", precio = {60, 120}, max = 2, mejora = true},
    {id = "cargaRapida",  nombre = "CARGA RAPIDA",     txt = "EL DISPARO CARGADO SE LLENA MAS RAPIDO", precio = {50}, max = 1, mejora = true},
    {id = "ahorro",       nombre = "AHORRO",           txt = "LAS ARMAS GASTAN LA MITAD", precio = {70}, max = 1, mejora = true},
    {id = "iman",         nombre = "IMAN",             txt = "LOS TORNILLOS VUELAN HACIA TI", precio = {40}, max = 1, mejora = true},
    {id = "botas",        nombre = "BOTAS ANTIPINCHO", txt = "LOS PINCHOS SOLO LASTIMAN", precio = {90}, max = 1, mejora = true},
    {id = "helice",       nombre = "HELICE RESCATE",   txt = "SI CAES A UN HOYO TE SALVA UNA VEZ POR VIDA", precio = {80}, max = 1, mejora = true},
}

-- ------------------------------------------------------------------ guardado (con copia y carga tolerante)
-- local NIVELES = 11   -- 8 zonas + 3 de fortaleza (antes)
local NIVELES = 15   -- 8 zonas + 3 de fortaleza + 4 del MUNDO ESTELAR
function S.porDefecto()
    return {dif = 2, vidas = 3, tornillos = 0, total = 0, jefes = {}, estrellas = {}, fortaleza = 0, final = false,
        baterias = 1, bateriasArma = 0, blindaje = 0, cargaRapida = 0, ahorro = 0, iman = 0, botas = 0, helice = 0,
        medallas = {}, sonido = true, musica = true, compras = 0, vencidos = 0, muertes = 0, sel = 1,
        extra = 0}  -- extra: niveles del MUNDO ESTELAR pasados (0..4), campo nuevo
end
local function entero(v, a, b, def)
    if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return def end
    return max(a, min(b, floor(v)))
end
local function bits(t, n) local r = {} for i = 1, n do r[i] = t[i] and "1" or "0" end return table.concat(r) end
local function leerBits(s, n) local t = {} if type(s) == "string" then for i = 1, n do t[i] = s:sub(i, i) == "1" end end return t end

function S.texto()
    local s = save
    local p = {"return {"}
    local function poner(k, v)
        if type(v) == "string" then p[#p + 1] = k .. "=" .. string.format("%q", v) .. ","
        else p[#p + 1] = k .. "=" .. tostring(v) .. "," end
    end
    for _, k in ipairs({"dif", "vidas", "tornillos", "total", "fortaleza", "final", "baterias", "bateriasArma", "blindaje",
        -- "cargaRapida", "ahorro", "iman", "botas", "helice", "sonido", "musica", "compras", "vencidos", "muertes", "sel", "extra"}) do poner(k, s[k]) end   (antes)
        "cargaRapida", "ahorro", "iman", "botas", "helice", "sonido", "musica", "compras", "vencidos", "muertes", "sel", "extra",
        "dobleSalto", "escudoIni", "mejorCombo"}) do poner(k, s[k]) end   -- (2.0) campos nuevos
    poner("jefes", bits(s.jefes, 8))
    poner("estrellas", bits(s.estrellas, NIVELES * 3))
    poner("medallas", bits(s.medallas, #MEDALLAS))
    p[#p + 1] = "}"
    return table.concat(p)
end
function S.guardar()
    if not save then return end
    local txt = S.texto()
    love.filesystem.write("partida.lua", txt)
    love.filesystem.write("partida.bak", txt)
end
function S.leer(nombre)
    if not love.filesystem.getInfo(nombre) then return nil end
    local ok, d = pcall(function()
        local f = love.filesystem.load(nombre)
        setfenv(f, {})
        return f()
    end)
    if ok and type(d) == "table" then return d end
    return nil
end
function S.cargar()
    save = S.porDefecto()
    local d = S.leer("partida.lua") or S.leer("partida.bak")
    if not d then return false end
    save.dif = entero(d.dif, 1, 3, 2)
    save.vidas = entero(d.vidas, 0, 9, 3)
    save.tornillos = entero(d.tornillos, 0, 9999, 0)
    save.total = entero(d.total, 0, 9999999, 0)
    save.fortaleza = entero(d.fortaleza, 0, 3, 0)
    save.final = d.final == true
    for _, it in ipairs(TIENDA) do
        if it.id ~= "vidas" then save[it.id] = entero(d[it.id], 0, it.max, save[it.id]) end
    end
    for _, k in ipairs({"sonido", "musica"}) do if type(d[k]) == "boolean" then save[k] = d[k] end end
    save.compras = entero(d.compras, 0, 999999, 0)
    save.vencidos = entero(d.vencidos, 0, 9999999, 0)
    save.muertes = entero(d.muertes, 0, 9999999, 0)
    save.sel = entero(d.sel, 1, 12, 1)
    save.extra = entero(d.extra, 0, 4, 0)
    save.jefes = leerBits(d.jefes, 8)
    save.estrellas = leerBits(d.estrellas, NIVELES * 3)
    save.medallas = leerBits(d.medallas, #MEDALLAS)
    local n = 0
    for i = 1, 8 do if save.jefes[i] then n = n + 1 end end
    if n < 8 then save.fortaleza = 0 end
    if save.fortaleza < 3 then save.final = false end
    return true
end
function S.numJefes() local n = 0 for i = 1, 8 do if save.jefes[i] then n = n + 1 end end return n end
function S.numEstrellas() local n = 0 for i = 1, NIVELES * 3 do if save.estrellas[i] then n = n + 1 end end return n end
-- function S.tieneArma(i) return i == 0 or (save.jefes[i] == true) end (antes)
function S.tieneArma(i)
    if i >= 9 then return save.extra >= i - 8 end
    return i == 0 or (save.jefes[i] == true)
end

local function avisar(txt, col, t) G.aviso = {txt = txt, col = col or C.amarillo, t = t or 2} end
local function medalla(id)
    for i, m in ipairs(MEDALLAS) do
        if m.id == id and not save.medallas[i] then
            save.medallas[i] = true
            -- avisar("MEDALLA: " .. m.nombre, C.amarillo, 3)   (antes)
            -- SND.tocar("vida")   (antes)
            -- (logros) ahora cada medalla tambien es un LOGRO: sale su cartel con PUNTOS MAXIMOT (sin aviso doble)
            if G.LG and G.LG.porId[id] then G.LG.ganar(id)
            else avisar("MEDALLA: " .. m.nombre, C.amarillo, 3); SND.tocar("vida") end
        end
    end
end


-- =====================================================================
-- ARTE: todo se dibuja con codigo en un lienzo de pixeles y se empaca
-- en una sola textura (atlas). Cada sprite tiene su version blanca
-- (para el destello al recibir un golpe).
-- =====================================================================
function Lz.nuevo(w, h) local g = {w = w, h = h} for i = 1, w * h do g[i] = false end return g end
function Lz.p(g, x, y, c) x, y = floor(x), floor(y); if x >= 0 and y >= 0 and x < g.w and y < g.h then g[y * g.w + x + 1] = c end end
function Lz.r(g, x, y, w, h, c) for yy = y, y + h - 1 do for xx = x, x + w - 1 do Lz.p(g, xx, yy, c) end end end
function Lz.e(g, cx, cy, rx, ry, c)
    for yy = floor(cy - ry) - 1, floor(cy + ry) + 1 do for xx = floor(cx - rx) - 1, floor(cx + rx) + 1 do
        local dx, dy = (xx + 0.5 - cx) / rx, (yy + 0.5 - cy) / ry
        if dx * dx + dy * dy <= 1 then Lz.p(g, xx, yy, c) end
    end end
end
function Lz.l(g, x0, y0, x1, y1, c)
    local n = max(abs(x1 - x0), abs(y1 - y0))
    for i = 0, n do
        local t = (n == 0) and 0 or i / n
        Lz.p(g, floor(x0 + (x1 - x0) * t + 0.5), floor(y0 + (y1 - y0) * t + 0.5), c)
    end
end
local function ladoTri(px, py, qx, qy, rx, ry) return (px - rx) * (qy - ry) - (qx - rx) * (py - ry) end
function Lz.tri(g, ax, ay, bx, by, cx, cy, c)
    for y = floor(min(ay, by, cy)), floor(max(ay, by, cy)) do
        for x = floor(min(ax, bx, cx)), floor(max(ax, bx, cx)) do
            local px, py = x + 0.5, y + 0.5
            local d1, d2, d3 = ladoTri(px, py, ax, ay, bx, by), ladoTri(px, py, bx, by, cx, cy), ladoTri(px, py, cx, cy, ax, ay)
            local neg = d1 < 0 or d2 < 0 or d3 < 0
            local pos = d1 > 0 or d2 > 0 or d3 > 0
            if not (neg and pos) then Lz.p(g, x, y, c) end
        end
    end
end
function Lz.espejo(g)
    for y = 0, g.h - 1 do for x = 0, floor(g.w / 2) - 1 do g[y * g.w + (g.w - 1 - x) + 1] = g[y * g.w + x + 1] end end
end
function Lz.borde(g, c)
    if ART.TEX and ART.TEX.on then ART.TEX.sombrear(g) end   -- (texturas) luz arriba a la izquierda y sombra abajo a la derecha (personajes)
    c = c or C.oscuro
    local w, h, marcar = g.w, g.h, {}
    for y = 0, h - 1 do for x = 0, w - 1 do
        if not g[y * w + x + 1] then
            if (x > 0 and g[y * w + x]) or (x < w - 1 and g[y * w + x + 2]) or (y > 0 and g[(y - 1) * w + x + 1]) or (y < h - 1 and g[(y + 1) * w + x + 1]) then
                marcar[#marcar + 1] = y * w + x + 1
            end
        end
    end end
    for _, i in ipairs(marcar) do g[i] = c end
end
local function osc(c, f) f = f or 0.6; return {c[1] * f, c[2] * f, c[3] * f} end
local function cla(c, f) f = f or 0.45; return {c[1] + (1 - c[1]) * f, c[2] + (1 - c[2]) * f, c[3] + (1 - c[3]) * f} end
local function ojo(g, x, y, pupila) Lz.r(g, x, y, 2, 2, C.blanco); Lz.p(g, x + 1, y + 1, pupila or C.oscuro) end

-- ------------------------------------------------------------------ atlas
ART.AW, ART.AH = 1024, 512
function ART.reservar(w, h)
    if ART.px + w + 1 > ART.AW then ART.px = 1; ART.py = ART.py + ART.fila + 1; ART.fila = 0 end
    local x, y = ART.px, ART.py
    ART.px = ART.px + w + 1
    if h > ART.fila then ART.fila = h end
    assert(ART.py + h <= ART.AH, "atlas lleno")
    return x, y
end
function ART.poner(nombre, g, conBlanco)
    local x, y = ART.reservar(g.w, g.h)
    for yy = 0, g.h - 1 do for xx = 0, g.w - 1 do
        local c = g[yy * g.w + xx + 1]
        if c then ART.img:setPixel(x + xx, y + yy, c[1], c[2], c[3], c[4] or 1) end
    end end
    local s = {w = g.w, h = g.h, q = lg.newQuad(x, y, g.w, g.h, ART.AW, ART.AH)}
    s.qb = s.q
    if conBlanco then
        local x2, y2 = ART.reservar(g.w, g.h)
        for yy = 0, g.h - 1 do for xx = 0, g.w - 1 do
            if g[yy * g.w + xx + 1] then ART.img:setPixel(x2 + xx, y2 + yy, 1, 1, 1, 1) end
        end end
        s.qb = lg.newQuad(x2, y2, g.w, g.h, ART.AW, ART.AH)
    end
    SPR[nombre] = s
    return s
end

-- ------------------------------------------------------------------ MAXITRON (naranja y verde, visor, canon en el hombro)
ART.heroeF = {}
function ART.heroe(vis, idx)
    local O, Oc, Oo = C.naranja, C.naranjaC, C.naranjaO
    local V, Vc, Vo = C.verde, C.verdeC, C.verdeO
    local Mt, Mc, Mo = C.gris, C.grisC, C.grisO
    local vc = cla(vis, 0.6)
    local function cabeza(g, dx, dy, espalda)
        Lz.l(g, 6 + dx, 3 + dy, 5 + dx, 1 + dy, Mo); Lz.p(g, 5 + dx, 1 + dy, C.amarillo)
        Lz.e(g, 8 + dx, 7.5 + dy, 4.6, 4.3, O)
        Lz.r(g, 5 + dx, 4 + dy, 4, 1, Oc); Lz.p(g, 4 + dx, 5 + dy, Oc)
        if espalda then
            Lz.r(g, 4 + dx, 7 + dy, 9, 1, Oo)
            Lz.r(g, 6 + dx, 9 + dy, 5, 2, V)
        else
            Lz.r(g, 6 + dx, 6 + dy, 7, 2, vis)
            Lz.p(g, 10 + dx, 6 + dy, vc); Lz.p(g, 11 + dx, 6 + dy, vc)
            Lz.r(g, 7 + dx, 9 + dy, 5, 2, V); Lz.r(g, 8 + dx, 10 + dy, 3, 1, Vo)
            Lz.p(g, 4 + dx, 7 + dy, Oo); Lz.p(g, 4 + dx, 8 + dy, Oo)
        end
    end
    local function torso(g, dx, dy)
        Lz.r(g, 5 + dx, 11 + dy, 7, 5, V); Lz.r(g, 5 + dx, 11 + dy, 7, 1, Vc)
        Lz.r(g, 6 + dx, 12 + dy, 4, 3, O); Lz.p(g, 6 + dx, 12 + dy, Oc)
        Lz.p(g, 8 + dx, 13 + dy, vis)
        Lz.r(g, 5 + dx, 16 + dy, 7, 1, Mo)
    end
    local function canon(g, dx, dy)
        Lz.r(g, 8 + dx, 10 + dy, 6, 3, Mt); Lz.r(g, 8 + dx, 10 + dy, 6, 1, Mc)
        Lz.r(g, 11 + dx, 10 + dy, 1, 3, Vo); Lz.p(g, 14 + dx, 11 + dy, Mo)
    end
    local function brazo(g, x, y, largo, col) Lz.r(g, x, y, 2, largo, col or V); Lz.r(g, x, y + largo, 2, 1, Oo) end
    local function bota(g, x, y, ancho) Lz.r(g, x, y, ancho or 3, 1, O); Lz.p(g, x, y, Oo) end
    local F = {}
    local function fin(nombre, g) Lz.borde(g); F[nombre] = ART.poner("h" .. idx .. nombre, g, true) end
    local g
    -- parado
    g = Lz.nuevo(16, 20)
    brazo(g, 3, 12, 3); torso(g, 0, 0); Lz.r(g, 5, 17, 2, 1, V); Lz.r(g, 9, 17, 2, 1, V); bota(g, 4, 18); bota(g, 9, 18)
    cabeza(g, 0, 0); brazo(g, 10, 13, 2, Vc); canon(g, 0, 0); fin("parado", g)
    -- correr 1 (zancada)
    g = Lz.nuevo(16, 20)
    brazo(g, 4, 11, 3); torso(g, 0, 0); Lz.r(g, 4, 17, 2, 1, V); bota(g, 2, 18); Lz.r(g, 10, 17, 2, 1, V); bota(g, 11, 18)
    cabeza(g, 0, 0); brazo(g, 9, 13, 2, Vc); canon(g, 0, 0); fin("corre1", g)
    -- correr 2 (paso)
    g = Lz.nuevo(16, 20)
    brazo(g, 3, 11, 3); torso(g, 0, -1); Lz.r(g, 6, 16, 2, 2, V); bota(g, 6, 18); Lz.r(g, 9, 16, 2, 1, V); bota(g, 10, 17, 2)
    cabeza(g, 0, -1); brazo(g, 10, 12, 2, Vc); canon(g, 0, -1); fin("corre2", g)
    -- correr 3
    g = Lz.nuevo(16, 20)
    brazo(g, 3, 12, 3); torso(g, 0, 0); Lz.r(g, 5, 17, 2, 1, V); bota(g, 3, 18); Lz.r(g, 9, 17, 2, 1, V); bota(g, 10, 18)
    cabeza(g, 0, 0); brazo(g, 11, 13, 2, Vc); canon(g, 0, 0); fin("corre3", g)
    -- salto
    g = Lz.nuevo(16, 20)
    Lz.r(g, 3, 8, 2, 4, V); Lz.r(g, 3, 7, 2, 1, Oo); torso(g, 0, -1)
    Lz.r(g, 5, 16, 2, 2, V); bota(g, 4, 18); Lz.r(g, 9, 16, 3, 1, V); Lz.r(g, 11, 17, 2, 1, O)
    cabeza(g, 0, -1); brazo(g, 10, 12, 2, Vc); canon(g, 0, -1); fin("salto", g)
    -- deslizar
    g = Lz.nuevo(16, 20)
    Lz.r(g, 3, 14, 6, 3, V); Lz.r(g, 3, 14, 6, 1, Vc); Lz.r(g, 4, 15, 3, 1, O); Lz.r(g, 2, 17, 6, 1, Mo)
    Lz.r(g, 1, 17, 2, 1, V); bota(g, 1, 18); Lz.r(g, 9, 18, 4, 1, O)
    Lz.r(g, 4, 12, 5, 2, Mt); Lz.r(g, 4, 12, 5, 1, Mc)
    cabeza(g, 2, 6); fin("desliza", g)
    -- escalera (de espaldas)
    g = Lz.nuevo(16, 20)
    Lz.r(g, 5, 11, 7, 5, V); Lz.r(g, 6, 12, 5, 3, Oo); Lz.p(g, 7, 13, O); Lz.p(g, 9, 13, O); Lz.r(g, 5, 16, 7, 1, Mo)
    Lz.r(g, 3, 7, 2, 6, V); Lz.r(g, 3, 6, 2, 1, Oo); Lz.r(g, 12, 12, 2, 3, V); Lz.r(g, 12, 15, 2, 1, Oo)
    Lz.r(g, 5, 17, 2, 1, V); bota(g, 5, 18, 2); Lz.r(g, 9, 16, 2, 1, V); bota(g, 9, 17, 2)
    cabeza(g, 0, 0, true); Lz.r(g, 10, 9, 3, 3, Mt); Lz.r(g, 10, 9, 3, 1, Mc); fin("escala", g)
    -- herido
    g = Lz.nuevo(16, 20)
    Lz.r(g, 1, 10, 3, 2, V); Lz.p(g, 1, 9, Oo); torso(g, 0, 0); Lz.r(g, 12, 9, 3, 2, V); Lz.p(g, 14, 8, Oo)
    Lz.r(g, 4, 17, 2, 1, V); bota(g, 3, 18); Lz.r(g, 10, 17, 2, 1, V); bota(g, 10, 18)
    cabeza(g, 0, 1); canon(g, 0, 0); fin("herido", g)
    ART.heroeF[idx] = F
end

-- ------------------------------------------------------------------ balas, objetos y efectos
function ART.cosas()
    local function S(nombre, w, h, fn, blanco) local g = Lz.nuevo(w, h); fn(g); ART.poner(nombre, g, blanco) end
    local function S2(nombre, w, h, fn) for f = 1, 2 do local g = Lz.nuevo(w, h); fn(g, f); ART.poner(nombre .. f, g) end end
    -- pixel blanco para rectangulos dentro del lote
    S("pix", 3, 3, function(g) Lz.r(g, 0, 0, 3, 3, C.blanco) end)
    SPR.pix.q = lg.newQuad(select(1, SPR.pix.q:getViewport()) + 1, select(2, SPR.pix.q:getViewport()) + 1, 1, 1, ART.AW, ART.AH)
    -- disparos de MAXITRON
    S("b_bala", 6, 6, function(g) Lz.e(g, 3, 3, 2.2, 2.2, C.amarillo); Lz.p(g, 2, 2, C.blanco); Lz.borde(g, C.naranjaO) end)
    S("b_cargaM", 10, 8, function(g) Lz.e(g, 5, 4, 3.8, 2.8, C.verdeC); Lz.e(g, 5.5, 4, 2, 1.4, C.blanco); Lz.borde(g, C.verdeO) end)
    S2("b_cargaG", 18, 12, function(g, f)
        Lz.e(g, 5, 6, 4, (f == 1) and 2.5 or 3.2, C.verde); Lz.e(g, 10, 6, 6.5, 5, C.verde); Lz.e(g, 11, 6, 4.5, 3.5, C.verdeC)
        Lz.e(g, 12, 6, 2.2, 2, C.blanco); Lz.p(g, 2, (f == 1) and 4 or 7, C.verdeC); Lz.borde(g, C.verdeO) end)
    S2("b_fuego", 10, 10, function(g, f)
        Lz.e(g, 5, 5.5, 3.8, 3.5, C.rojo); Lz.e(g, 5.5, 5.5, 2.6, 2.4, C.naranja); Lz.e(g, 6, 5.5, 1.3, 1.3, C.amarillo)
        if f == 1 then Lz.p(g, 1, 3, C.naranja); Lz.p(g, 2, 8, C.rojo) else Lz.p(g, 1, 6, C.naranja); Lz.p(g, 2, 2, C.rojo) end end)
    S2("b_rayo", 10, 10, function(g, f)
        local c1, c2 = C.amarillo, C.blanco
        if f == 2 then c1, c2 = C.blanco, C.amarillo end
        Lz.l(g, 1, 5, 3, 2, c1); Lz.l(g, 3, 2, 5, 7, c1); Lz.l(g, 5, 7, 7, 2, c1); Lz.l(g, 7, 2, 8, 5, c1)
        Lz.p(g, 4, 4, c2); Lz.p(g, 6, 5, c2); Lz.borde(g, {0.6, 0.4, 0}) end)
    S("b_hielo", 8, 6, function(g) Lz.tri(g, 0.5, 3, 7.5, 1, 7.5, 5, C.cian); Lz.l(g, 3, 3, 6, 2, C.blanco); Lz.borde(g, C.azulO) end)
    S2("b_tornado", 14, 18, function(g, f)
        local c = ARMAS[4].col
        for k = 0, 5 do
            local y = 2 + k * 2.6
            local rx = 6 - k * 0.8
            local dx = ((k + f) % 2 == 0) and 1 or -1
            Lz.e(g, 7 + dx, y + 1, rx, 1.6, (k % 2 == 0) and c or C.blanco)
        end
        Lz.borde(g, C.moradoO) end)
    S2("b_taladro", 12, 8, function(g, f)
        Lz.r(g, 1, 2, 4, 4, C.naranjaO); Lz.tri(g, 5, 1, 5, 7, 11, 4, C.gris)
        for k = 0, 2 do Lz.l(g, 6 + k * 2 + ((f == 1) and 0 or 1), 2, 6 + k * 2 + ((f == 1) and 0 or 1), 6, C.grisO) end
        Lz.borde(g) end)
    S2("b_shuri", 10, 10, function(g, f)
        if f == 1 then
            Lz.tri(g, 5, 0.5, 3.5, 5, 6.5, 5, C.grisC); Lz.tri(g, 5, 9.5, 3.5, 5, 6.5, 5, C.grisC)
            Lz.tri(g, 0.5, 5, 5, 3.5, 5, 6.5, C.grisC); Lz.tri(g, 9.5, 5, 5, 3.5, 5, 6.5, C.grisC)
        else
            Lz.tri(g, 1.5, 1.5, 4, 6, 6, 4, C.grisC); Lz.tri(g, 8.5, 8.5, 4, 6, 6, 4, C.grisC)
            Lz.tri(g, 8.5, 1.5, 4, 4, 6, 6, C.grisC); Lz.tri(g, 1.5, 8.5, 4, 4, 6, 6, C.grisC)
        end
        Lz.e(g, 5, 5, 1.3, 1.3, ARMAS[7].col); Lz.borde(g) end)
    S("b_burbuja", 10, 10, function(g)
        Lz.e(g, 5, 5, 4, 4, {0.45, 0.7, 1, 0.75}); Lz.e(g, 5, 5, 2.8, 2.8, {0.7, 0.88, 1, 0.45})
        Lz.p(g, 3, 3, C.blanco); Lz.p(g, 4, 3, C.blanco); Lz.borde(g, C.azul) end)
    -- disparos enemigos
    S("b_e", 6, 6, function(g) Lz.e(g, 3, 3, 2.2, 2.2, C.rojo); Lz.p(g, 2, 2, C.naranjaC); Lz.borde(g, C.rojoO) end)
    S("b_eG", 8, 8, function(g) Lz.e(g, 4, 4, 3, 3, C.rosa); Lz.e(g, 4, 4, 1.5, 1.5, C.blanco); Lz.borde(g, C.moradoO) end)
    S("b_arco", 8, 8, function(g) Lz.e(g, 4, 4, 3.2, 3, C.naranjaO); Lz.p(g, 3, 3, C.amarillo); Lz.p(g, 5, 4, C.naranja); Lz.borde(g) end)
    S("b_bomba", 8, 9, function(g) Lz.e(g, 4, 5, 3.2, 3.2, C.grisO); Lz.p(g, 3, 4, C.gris); Lz.r(g, 4, 1, 1, 2, C.cafe); Lz.p(g, 4, 0, C.amarillo); Lz.borde(g) end)
    S("b_roca", 10, 10, function(g) Lz.e(g, 5, 5, 4, 3.6, {0.5, 0.42, 0.36}); Lz.p(g, 3, 3, {0.7, 0.62, 0.55}); Lz.p(g, 6, 6, {0.35, 0.3, 0.26}); Lz.borde(g) end)
    S("b_carambano", 6, 12, function(g) Lz.tri(g, 0.5, 0.5, 5.5, 0.5, 3, 11.5, {0.7, 0.92, 1}); Lz.l(g, 2, 1, 3, 8, C.blanco); Lz.borde(g, C.azulO) end)
    S("b_pluma", 10, 6, function(g) Lz.tri(g, 0.5, 3, 9.5, 1, 9.5, 5, C.grisC); Lz.l(g, 1, 3, 9, 3, C.gris); Lz.borde(g) end)
    S("b_tinta", 8, 8, function(g) Lz.e(g, 4, 4, 3.2, 3.2, {0.25, 0.1, 0.35}); Lz.p(g, 3, 3, C.morado); Lz.borde(g, C.negro) end)
    S("b_tornillo", 6, 10, function(g) Lz.r(g, 1, 0, 4, 2, C.gris); Lz.r(g, 2, 2, 2, 7, C.grisC); for y = 3, 7, 2 do Lz.p(g, 1, y, C.gris); Lz.p(g, 4, y + 1, C.gris) end; Lz.borde(g) end)
    S("b_misil", 12, 8, function(g) Lz.r(g, 2, 2, 6, 4, C.grisC); Lz.tri(g, 8, 1.5, 8, 6.5, 11.5, 4, C.rojo); Lz.r(g, 0, 3, 2, 2, C.naranja); for x = 3, 7, 2 do Lz.p(g, x, 2, C.gris) end; Lz.borde(g) end)
    S2("b_onda", 12, 12, function(g, f)
        Lz.tri(g, 1, 11.5, 11, 11.5, 6 + ((f == 1) and -1 or 1), 1, C.naranja); Lz.tri(g, 3, 11.5, 9, 11.5, 6, 5, C.amarillo); Lz.borde(g, C.rojoO) end)
    -- objetos
    S("i_vidaC", 8, 8, function(g) Lz.e(g, 4, 4, 3, 3, C.verde); Lz.r(g, 2, 3, 4, 2, C.blanco); Lz.r(g, 3, 2, 2, 4, C.blanco); Lz.borde(g, C.verdeO) end, true)
    S("i_vidaG", 12, 12, function(g) Lz.e(g, 6, 6, 5, 5, C.verde); Lz.e(g, 5, 5, 3, 3, C.verdeC); Lz.r(g, 3, 5, 6, 2, C.blanco); Lz.r(g, 5, 3, 2, 6, C.blanco); Lz.borde(g, C.verdeO) end, true)
    S("i_armaC", 8, 8, function(g) Lz.r(g, 1, 1, 6, 6, C.morado); Lz.r(g, 2, 2, 4, 4, C.cian); Lz.p(g, 2, 2, C.blanco); Lz.borde(g, C.moradoO) end, true)
    S("i_armaG", 12, 12, function(g) Lz.r(g, 1, 1, 10, 10, C.morado); Lz.r(g, 3, 3, 6, 6, C.cian); Lz.r(g, 3, 3, 2, 2, C.blanco); Lz.r(g, 1, 5, 10, 2, C.moradoO); Lz.borde(g, C.moradoO) end, true)
    S("i_uno", 12, 12, function(g)
        Lz.e(g, 6, 6.5, 4.6, 4.3, C.naranja); Lz.r(g, 4, 5, 7, 2, ARMAS[0].col); Lz.r(g, 5, 8, 5, 2, C.verde); Lz.p(g, 4, 2, C.amarillo); Lz.borde(g) end, true)
    S("i_bateria", 10, 12, function(g)
        Lz.r(g, 1, 2, 8, 9, C.grisO); Lz.r(g, 3, 0, 4, 2, C.gris); Lz.r(g, 2, 3, 6, 7, C.verde)
        Lz.l(g, 5, 3, 3, 6, C.amarillo); Lz.l(g, 3, 6, 6, 6, C.amarillo); Lz.l(g, 6, 6, 4, 9, C.amarillo); Lz.borde(g) end, true)
    S("i_tornillo", 8, 8, function(g) Lz.r(g, 1, 1, 6, 2, C.grisC); Lz.r(g, 3, 3, 2, 4, C.gris); Lz.p(g, 2, 4, C.grisC); Lz.p(g, 5, 5, C.grisC); Lz.p(g, 4, 1, C.grisO); Lz.borde(g) end, true)
    S("i_tornilloG", 12, 12, function(g)
        Lz.r(g, 2, 1, 8, 4, C.dorado); Lz.r(g, 1, 2, 10, 2, C.dorado); Lz.r(g, 5, 1, 2, 4, C.naranjaO)
        Lz.r(g, 4, 5, 4, 6, C.amarillo); for y = 6, 10, 2 do Lz.p(g, 3, y, C.dorado); Lz.p(g, 8, y + 1, C.dorado) end; Lz.borde(g) end, true)
    S("i_engrane", 14, 14, function(g)
        for k = 0, 7 do local a = k * PI / 4; Lz.e(g, 7 + cos(a) * 5, 7 + sin(a) * 5, 1.6, 1.6, C.dorado) end
        Lz.e(g, 7, 7, 4.5, 4.5, C.dorado); Lz.e(g, 7, 7, 3, 3, C.amarillo); Lz.e(g, 7, 7, 1.5, 1.5, C.naranjaO); Lz.p(g, 5, 5, C.blanco); Lz.borde(g) end, true)
    S2("i_check", 8, 16, function(g, f)
        Lz.r(g, 3, 4, 2, 12, C.grisO); Lz.r(g, 1, 13, 6, 3, C.gris)
        Lz.e(g, 4, 3, 2.6, 2.6, (f == 1) and C.grisC or C.verdeC); Lz.p(g, 3, 2, C.blanco); Lz.borde(g) end)
    local ESTRELLA = {"...#...", "..###..", "#######", ".#####.", "..###..", ".##.##.", ".#...#."}
    local function estrella(g, c, c2)
        for y = 1, 7 do for x = 1, 7 do if ESTRELLA[y]:sub(x, x) == "#" then Lz.p(g, x - 1, y - 1, c) end end end
        Lz.p(g, 3, 1, c2); Lz.p(g, 2, 2, c2)
    end
    S("estrella", 7, 7, function(g) estrella(g, C.dorado, C.blanco) end)
    S("estrellaV", 7, 7, function(g) estrella(g, C.grisO, C.gris) end)
    -- efectos
    for f = 1, 3 do
        local g = Lz.nuevo(16, 16)
        local r = 3 + f * 1.7
        Lz.e(g, 8, 8, r, r, (f == 3) and C.grisO or C.naranja); Lz.e(g, 8, 8, r - 1.8, r - 1.8, (f == 3) and C.gris or C.amarillo)
        if f > 1 then Lz.e(g, 8, 8, r - 3.4, r - 3.4, (f == 3) and false or C.blanco) end
        ART.poner("x_boom" .. f, g)
    end
    S("x_fogon", 6, 6, function(g) Lz.e(g, 3, 3, 2.5, 2.5, C.amarillo); Lz.e(g, 3, 3, 1.3, 1.3, C.blanco) end)
    S("x_teleport", 6, 24, function(g) Lz.r(g, 1, 0, 4, 24, ARMAS[0].col); Lz.r(g, 2, 0, 2, 24, C.blanco) end)
end

-- ------------------------------------------------------------------ enemigos (cada zona tiene los suyos)
function ART.enemigos()
    local function E(id, w, h, fn) for f = 1, 2 do local g = Lz.nuevo(w, h); fn(g, f); Lz.borde(g); ART.poner("e_" .. id .. f, g, true) end end
    local magma, rocaC = {0.45, 0.12, 0.08}, {0.5, 0.45, 0.42}
    -- VOLCAN
    E("brasa", 16, 13, function(g, f)
        for i = 0, 2 do Lz.l(g, 4 + i * 4, 9, 3 + i * 4 + ((f + i) % 2) * 2, 11, C.grisO) end
        Lz.e(g, 8, 7, 6.2, 4.6, magma); Lz.r(g, 2, 9, 12, 2, false); Lz.r(g, 3, 8, 10, 1, osc(magma))
        Lz.l(g, 5, 4, 7, 7, C.naranja); Lz.l(g, 10, 3, 9, 6, C.naranja); Lz.p(g, 8, 3, C.amarillo)
        Lz.p(g, 12, 6, C.amarillo); Lz.p(g, 13, 6, (f == 1) and C.amarillo or C.naranja) end)
    E("bolaLava", 12, 12, function(g, f)
        Lz.e(g, 6, 7, 4.5, 4.3, C.naranja); Lz.e(g, 6, 7.5, 2.8, 2.6, C.amarillo)
        if f == 1 then Lz.tri(g, 2.5, 5, 5, 1, 6, 5, C.naranja); Lz.tri(g, 6, 5, 8.5, 1.5, 9.5, 5, C.rojo)
        else Lz.tri(g, 2.5, 5, 3.5, 1.5, 6, 5, C.rojo); Lz.tri(g, 6, 5, 7, 1, 9.5, 5, C.naranja) end
        Lz.p(g, 5, 7, C.oscuro); Lz.p(g, 8, 7, C.oscuro) end)
    E("horno", 16, 16, function(g, f)
        Lz.r(g, 4, 2, 3, 5, C.grisO); Lz.r(g, 4, 2, 3, 1, C.gris)
        Lz.r(g, 2, 6, 12, 9, C.grisO); Lz.r(g, 2, 6, 12, 1, C.gris); Lz.r(g, 7, 9, 6, 4, {0.2, 0.05, 0.05})
        Lz.r(g, 8, 11, 4, 2, (f == 1) and C.naranja or C.amarillo); Lz.r(g, 7, 9, 6, 1, C.gris)
        Lz.p(g, 3, 8, C.grisC); Lz.p(g, 3, 13, C.grisC) end)
    -- SIRENA ELECTRICA
    E("medusa", 14, 14, function(g, f)
        Lz.e(g, 7, 6, 5.5, 4.2, C.rosa); Lz.r(g, 1, 7, 12, 3, false); Lz.r(g, 2, 6, 10, 1, osc(C.rosa, 0.75)); Lz.p(g, 5, 3, C.blanco)
        for i = 0, 3 do Lz.l(g, 3 + i * 2.6, 7, 3 + i * 2.6 + (((i + f) % 2 == 0) and 1 or -1), 12, C.cian) end
        Lz.p(g, 7, 4, C.amarillo) end)
    E("bobina", 14, 16, function(g, f)
        Lz.r(g, 3, 12, 8, 3, C.grisO); Lz.r(g, 6, 5, 2, 7, C.grisO)
        for y = 6, 11, 2 do Lz.r(g, 4, y, 6, 1, {0.85, 0.5, 0.2}) end
        Lz.e(g, 7, 4, 3, 3, C.cian); Lz.p(g, 6, 3, C.blanco)
        if f == 2 then Lz.p(g, 2, 2, C.amarillo); Lz.p(g, 11, 1, C.amarillo); Lz.p(g, 12, 5, C.amarillo) end end)
    E("anguila", 16, 10, function(g, f)
        Lz.e(g, 8, 5, 6.5, 3, {0.75, 0.85, 0.2}); Lz.r(g, 3, 6, 10, 1, C.amarillo); Lz.p(g, 12, 4, C.oscuro)
        Lz.tri(g, 1, 2 + f, 3, 5, 1, 8 - f, {0.6, 0.7, 0.15}); Lz.p(g, 6 + f * 2, 2, C.blanco) end)
    -- GOLEM DE HIELO
    E("pingu", 14, 14, function(g, f)
        Lz.e(g, 7, 7.5, 5, 5.5, {0.15, 0.15, 0.27}); Lz.e(g, 8, 8.5, 3, 4, C.blanco); ojo(g, 8, 4)
        Lz.tri(g, 11, 5.5, 13.4, 6.5, 11, 7.5, C.naranja); Lz.r(g, 4, 12, 2, 1, C.naranja); Lz.r(g, 8, 12, 2, 1, C.naranja)
        if f == 2 then Lz.r(g, 1, 8, 2, 2, {0.15, 0.15, 0.27}) end end)
    E("carambano", 10, 14, function(g, f)
        Lz.tri(g, 1, 1, 9, 1, 5, 13 - f, {0.7, 0.92, 1}); Lz.l(g, 3, 2, 5, 10, C.blanco)
        Lz.p(g, 3, 4, C.azulO); Lz.p(g, 6, 4, C.azulO) end)
    E("copo", 12, 12, function(g, f)
        local c = C.blanco
        if f == 1 then Lz.l(g, 6, 1, 6, 10, c); Lz.l(g, 1, 6, 10, 6, c); Lz.l(g, 3, 3, 9, 9, C.cian); Lz.l(g, 9, 3, 3, 9, C.cian)
        else Lz.l(g, 2, 2, 10, 10, c); Lz.l(g, 10, 2, 2, 10, c); Lz.l(g, 6, 1, 6, 10, C.cian); Lz.l(g, 1, 6, 10, 6, C.cian) end
        Lz.e(g, 6, 6, 2, 2, C.cian); Lz.p(g, 6, 6, C.rojo) end)
    -- HALCON TORNADO
    E("gaviota", 16, 12, function(g, f)
        Lz.r(g, 2, 7, 3, 1, C.gris); Lz.e(g, 8, 7, 5, 2.5, C.blanco); Lz.e(g, 12, 6, 2.6, 2.2, C.blanco)
        Lz.r(g, 14, 6, 1, 1, C.naranja); Lz.p(g, 12, 5, C.oscuro)
        if f == 1 then Lz.tri(g, 4, 6, 10, 6, 6, 1, C.grisC) else Lz.tri(g, 4, 7, 10, 7, 6, 11, C.grisC) end end)
    E("helice", 14, 14, function(g, f)
        Lz.r(g, 6, 3, 2, 3, C.grisO); Lz.r(g, (f == 1) and 1 or 4, 2, (f == 1) and 12 or 6, 1, C.gris)
        Lz.e(g, 7, 8.5, 4.8, 3.8, {0.2, 0.6, 0.7}); Lz.e(g, 8.5, 8.5, 1.8, 1.8, C.rojo); Lz.p(g, 8, 8, C.blanco)
        Lz.r(g, 4, 12, 1, 1, C.grisO); Lz.r(g, 9, 12, 1, 1, C.grisO) end)
    E("nubecita", 16, 12, function(g, f)
        Lz.e(g, 5, 7, 3.6, 3, C.grisC); Lz.e(g, 9, 5.5, 4.2, 3.6, C.grisC); Lz.e(g, 12, 7.5, 2.8, 2.5, C.grisC)
        Lz.r(g, 2, 9, 12, 1, C.gris); Lz.l(g, 7, 5, 8, 6, C.oscuro); Lz.l(g, 11, 5, 10, 6, C.oscuro)
        if f == 2 then Lz.p(g, 9, 10, C.amarillo); Lz.p(g, 8, 11, C.amarillo) end end)
    -- TOPO TALADRO
    E("escarabajo", 16, 12, function(g, f)
        for i = 0, 2 do Lz.l(g, 4 + i * 3, 9, 3 + i * 3 + ((f + i) % 2) * 2, 11, C.oscuro) end
        Lz.e(g, 7.5, 6.5, 6, 4, C.cafe); Lz.l(g, 7, 3, 7, 9, C.cafeO); Lz.p(g, 5, 4, {0.75, 0.55, 0.35})
        Lz.e(g, 12.5, 7, 2, 2, C.cafeO); Lz.tri(g, 12, 6, 14.5, 2, 13.5, 6, C.grisC); Lz.p(g, 13, 7, C.amarillo) end)
    E("roca", 12, 12, function(g, f)
        Lz.e(g, 6, 6, 5, 4.6, rocaC); Lz.p(g, 3, 3, {0.7, 0.62, 0.55}); Lz.p(g, 8, 8, {0.36, 0.32, 0.3})
        Lz.l(g, 3, 5, 5, 6, C.oscuro); Lz.l(g, 9, 5, 7, 6, C.oscuro); Lz.p(g, 4, 6, (f == 1) and C.rojo or C.amarillo); Lz.p(g, 8, 6, (f == 1) and C.rojo or C.amarillo) end)
    E("taladrin", 12, 14, function(g, f)
        Lz.tri(g, 2.5, 6, 9.5, 6, 6, 0.5, C.gris)
        for k = 0, 1 do Lz.l(g, 4 + k * 2 + f - 1, 5, 5 + k * 2 + f - 1, 2, C.grisO) end
        Lz.r(g, 2, 6, 8, 5, C.amarillo); Lz.r(g, 2, 6, 8, 1, C.naranja); ojo(g, 6, 7)
        Lz.r(g, 2 + f, 11, 2, 2, C.grisO); Lz.r(g, 7 - f, 11, 2, 2, C.grisO) end)
    -- ARAÑA LASER
    E("aranita", 12, 10, function(g, f)
        for k = 0, 2 do
            local yy = 3 + k * 2
            Lz.l(g, 3, yy, 0.5, yy + ((k + f) % 2 == 0 and -2 or 2), C.oscuro); Lz.l(g, 8, yy, 11, yy + ((k + f) % 2 == 0 and 2 or -2), C.oscuro)
        end
        Lz.e(g, 6, 5, 3.5, 3, C.morado); Lz.p(g, 7, 4, C.rojo); Lz.p(g, 5, 4, C.rojo); Lz.p(g, 4, 3, cla(C.morado)) end)
    E("camara", 14, 14, function(g, f)
        Lz.r(g, 1, 1, 3, 4, C.grisO); Lz.l(g, 3, 3, 5, 5, C.grisO)
        Lz.r(g, 4, 4, 8, 6, C.gris); Lz.r(g, 4, 4, 8, 1, C.grisC); Lz.e(g, 11, 7, 2.2, 2.2, C.oscuro)
        Lz.e(g, 11, 7, 1.3, 1.3, (f == 1) and C.rojo or C.amarillo) end)
    E("dron", 14, 10, function(g, f)
        Lz.e(g, 7, 5, 5, 3, {0.8, 0.2, 0.6}); Lz.r(g, 3, 5, 8, 1, osc({0.8, 0.2, 0.6})); ojo(g, 8, 3, C.rojo)
        Lz.r(g, 1, (f == 1) and 7 or 8, 3, 1, C.cian); Lz.r(g, 10, (f == 1) and 8 or 7, 3, 1, C.cian) end)
    -- SAMURAI SOMBRA
    E("ninja", 14, 16, function(g, f)
        local cuerpo = {0.2, 0.12, 0.3}
        Lz.r(g, 4 + (f - 1), 12, 2, 3, cuerpo); Lz.r(g, 8 - (f - 1), 12, 2, 3, cuerpo)
        Lz.r(g, 4, 7, 6, 6, cuerpo); Lz.e(g, 7, 5, 3.6, 3.6, {0.14, 0.08, 0.22})
        Lz.r(g, 6, 4, 4, 1, C.blanco); Lz.p(g, 9, 4, C.rojo)
        Lz.r(g, 1, 7, 4, 1, C.rojo); Lz.p(g, 1, (f == 1) and 8 or 6, C.rojo) end)
    E("farol", 12, 14, function(g, f)
        Lz.e(g, 6, 7, 4.6, 5, {1, 0.45, 0.2}); Lz.r(g, 2, 4, 8, 1, C.rojoO); Lz.r(g, 2, 10, 8, 1, C.rojoO)
        Lz.r(g, 4, 1, 4, 2, C.oscuro); Lz.r(g, 4, 12, 4, 1, C.oscuro)
        Lz.p(g, 4, 6, C.amarillo); Lz.p(g, 7, 6, C.amarillo); Lz.r(g, 5, 8, 2, 1, (f == 1) and C.rojoO or C.amarillo) end)
    E("tambor", 16, 14, function(g, f)
        Lz.r(g, 2, 12, 12, 1, C.cafeO); Lz.e(g, 7, 7, 5.5, 5, {0.6, 0.2, 0.15}); Lz.e(g, 10, 7, 2.5, 4.5, C.piel)
        Lz.l(g, 3, 3, 9, 11, C.dorado); Lz.l(g, 3, 11, 9, 3, C.dorado); Lz.r(g, 12, 6, 3, 2, C.grisO)
        if f == 2 then Lz.p(g, 14, 5, C.amarillo) end end)
    -- PULPO BURBUJA
    E("pez", 16, 12, function(g, f)
        Lz.tri(g, 1, 2 + f, 5, 6, 1, 10 - f, C.azul); Lz.e(g, 9, 6, 5.5, 4, C.azul); Lz.e(g, 9, 8, 4, 1.6, C.cian)
        Lz.e(g, 12, 5, 1.6, 1.6, C.blanco); Lz.p(g, 12, 5, C.oscuro); Lz.tri(g, 7, 2, 10, 2, 8, 0.5, C.cian) end)
    E("cangrejo", 16, 12, function(g, f)
        for i = 0, 2 do Lz.l(g, 4 + i * 3, 9, 3 + i * 3 + ((f + i) % 2) * 2, 11, C.rojoO) end
        Lz.e(g, 8, 7, 5, 3, C.rojo); Lz.e(g, 2.5, 4.5 + (f - 1), 2, 2, C.rojo); Lz.e(g, 13.5, 4.5 - (f - 1) + 1, 2, 2, C.rojo)
        Lz.r(g, 6, 3, 1, 2, C.rojoO); Lz.r(g, 9, 3, 1, 2, C.rojoO); Lz.p(g, 6, 2, C.blanco); Lz.p(g, 9, 2, C.blanco) end)
    E("erizo", 12, 12, function(g, f)
        for k = 0, 7 do
            local a = k * PI / 4 + ((f == 2) and PI / 8 or 0)
            Lz.l(g, 6 + cos(a) * 2, 6 + sin(a) * 2, 6 + cos(a) * 5, 6 + sin(a) * 5, C.moradoO)
        end
        Lz.e(g, 6, 6, 3.4, 3.4, C.morado); Lz.p(g, 5, 5, C.amarillo); Lz.p(g, 7, 5, C.amarillo) end)
    -- FORTALEZA DE TORNILLO
    E("tuerca", 14, 14, function(g, f)
        Lz.r(g, 3 + (f - 1), 11, 2, 2, C.grisO); Lz.r(g, 9 - (f - 1), 11, 2, 2, C.grisO)
        Lz.r(g, 3, 2, 8, 9, C.gris); Lz.tri(g, 3, 2, 3, 11, 0.5, 6.5, C.gris); Lz.tri(g, 11, 2, 11, 11, 13.5, 6.5, C.gris)
        Lz.r(g, 3, 2, 8, 1, C.grisC); Lz.e(g, 7, 6.5, 2.4, 2.4, C.oscuro); Lz.p(g, 7, 6, C.rojo) end)
    E("guardia", 14, 16, function(g, f)
        Lz.r(g, 2, 10, 10, 5, C.grisO); Lz.r(g, 2, 10, 10, 1, C.gris)
        Lz.e(g, 7, 8, 5, 4, {0.35, 0.3, 0.5}); Lz.r(g, 9, 7, 4, 2, C.gris); Lz.p(g, 6, 6, (f == 1) and C.rojo or C.amarillo)
        Lz.p(g, 4, 6, cla({0.35, 0.3, 0.5})) end)
    E("dronT", 14, 12, function(g, f)
        Lz.r(g, (f == 1) and 1 or 4, 1, (f == 1) and 12 or 6, 1, C.gris); Lz.r(g, 6, 1, 2, 2, C.grisO)
        Lz.e(g, 7, 5, 4.5, 2.4, C.gris); Lz.r(g, 4, 5, 6, 1, C.grisO)
        Lz.r(g, 6, 7, 2, 4, C.grisC); Lz.p(g, 5, 8, C.gris); Lz.p(g, 8, 9, C.gris); Lz.p(g, 9, 4, C.rojo) end)
end

-- ------------------------------------------------------------------ mini jefes (uno por zona) y jefes
function ART.minis()
    local function E(id, w, h, fn) for f = 1, 2 do local g = Lz.nuevo(w, h); fn(g, f); Lz.borde(g); ART.poner("m_" .. id .. f, g, true) end end
    local magma = {0.45, 0.12, 0.08}
    E("cangrejoM", 32, 26, function(g, f)
        for i = 0, 3 do Lz.l(g, 9 + i * 4, 18, 7 + i * 4 + ((i + f) % 2) * 3, 24, C.grisO) end
        Lz.e(g, 16, 14, 11, 6.5, magma); Lz.r(g, 6, 19, 20, 2, osc(magma))
        Lz.l(g, 9, 11, 13, 15, C.naranja); Lz.l(g, 20, 10, 18, 15, C.naranja); Lz.e(g, 16, 13, 2, 1.5, C.amarillo)
        local cy = (f == 1) and 8 or 5
        Lz.e(g, 4, cy, 3.5, 3, magma); Lz.e(g, 28, cy, 3.5, 3, magma); Lz.l(g, 4, cy + 3, 7, 13, magma); Lz.l(g, 28, cy + 3, 25, 13, magma)
        Lz.p(g, 3, cy - 1, C.naranja); Lz.p(g, 27, cy - 1, C.naranja)
        Lz.r(g, 12, 5, 1, 4, magma); Lz.r(g, 19, 5, 1, 4, magma); ojo(g, 11, 3, C.rojo); ojo(g, 19, 3, C.rojo) end)
    E("anguilaM", 30, 30, function(g, f)
        local c1 = {0.75, 0.85, 0.2}
        Lz.e(g, 12, 24, 10, 4.5, osc(c1, 0.8)); Lz.e(g, 12, 23, 7, 2.5, c1)
        Lz.r(g, 13, 12, 6, 11, c1); Lz.e(g, 17, 10, 9, 7, c1); Lz.r(g, 9, 13, 17, 2, C.amarillo)
        Lz.r(g, 18, (f == 1) and 13 or 14, 9, (f == 1) and 1 or 3, C.oscuro); ojo(g, 19, 6, C.rojo)
        for k = 0, 2 do Lz.l(g, 10 + k * 5, 3, 12 + k * 5, 0, C.amarillo) end
        if f == 2 then Lz.l(g, 3, 8, 6, 12, C.cian); Lz.l(g, 27, 20, 25, 25, C.cian) end end)
    E("osoM", 32, 28, function(g, f)
        local bl, ar = {0.86, 0.93, 1}, C.gris
        Lz.r(g, 6, 21, 5, 5, ar); Lz.r(g, 20, 21, 5, 5, ar); Lz.e(g, 15, 16, 11, 8, bl); Lz.r(g, 8, 13, 14, 3, ar)
        Lz.e(g, 24, 9, 6, 5.5, bl); Lz.e(g, 21, 4, 2, 2, bl); Lz.e(g, 27, 4, 2, 2, bl)
        Lz.r(g, 25, 11, 5, 2, C.grisC); Lz.p(g, 29, 11, C.oscuro); ojo(g, 24, 7, C.azulO)
        Lz.r(g, (f == 1) and 24 or 26, 15, 6, 3, bl); Lz.p(g, 4, 14, C.cian) end)
    E("globoM", 30, 30, function(g, f)
        Lz.e(g, 15, 11, 11, 9.5, {0.85, 0.85, 0.9}); Lz.e(g, 12, 8, 4, 3, C.blanco); Lz.l(g, 15, 2, 15, 20, C.gris)
        Lz.l(g, 9, 4, 11, 19, C.gris); Lz.l(g, 21, 4, 19, 19, C.gris)
        Lz.l(g, 10, 20, 11, 24, C.grisO); Lz.l(g, 20, 20, 19, 24, C.grisO)
        Lz.r(g, 9, 24, 12, 5, C.cafe); Lz.r(g, 9, 24, 12, 1, {0.75, 0.55, 0.35}); ojo(g, 11, 12, C.rojo); ojo(g, 17, 12, C.rojo)
        if f == 2 then Lz.r(g, 13, 28, 4, 1, C.oscuro) end end)
    E("gusanoM", 26, 32, function(g, f)
        local c1 = {0.6, 0.45, 0.4}
        for k = 0, 2 do Lz.e(g, 13 + ((k + f) % 2) * 2 - 1, 27 - k * 5, 7 - k * 0.5, 4, (k % 2 == 0) and c1 or osc(c1, 0.8)) end
        Lz.e(g, 13, 9, 9, 8, c1); Lz.e(g, 13, 11, 6, (f == 1) and 3 or 5, C.rojoO)
        for k = 0, 3 do Lz.p(g, 9 + k * 3, 9, C.blanco) end
        ojo(g, 7, 3, C.amarillo); ojo(g, 17, 3, C.amarillo) end)
    E("ojoM", 30, 30, function(g, f)
        Lz.e(g, 15, 15, 12, 12, C.grisO); Lz.e(g, 15, 15, 10.5, 10.5, C.grisC)
        local px = (f == 1) and 18 or 16
        Lz.e(g, px, 15, 5.5, 5.5, C.rojo); Lz.e(g, px, 15, 2.6, 2.6, C.oscuro); Lz.p(g, px - 2, 12, C.blanco)
        Lz.r(g, 14, 1, 2, 3, C.grisO); Lz.p(g, 14, 0, C.rojo)
        for k = 0, 3 do local a = k * PI / 2 + PI / 4; Lz.e(g, 15 + cos(a) * 12, 15 + sin(a) * 12, 1.5, 1.5, C.gris) end end)
    E("farolM", 28, 32, function(g, f)
        local c1 = {1, 0.45, 0.2}
        Lz.e(g, 14, 15, 11, 12, c1); for y = 8, 22, 7 do Lz.r(g, 4, y, 20, 1, C.rojoO) end
        Lz.r(g, 9, 1, 10, 3, C.oscuro); Lz.r(g, 10, 27, 8, 3, C.oscuro)
        Lz.e(g, 9, 12, 2.5, 2, C.amarillo); Lz.e(g, 19, 12, 2.5, 2, C.amarillo); Lz.p(g, 9, 12, C.oscuro); Lz.p(g, 19, 12, C.oscuro)
        Lz.e(g, 14, 19, 5, (f == 1) and 2 or 3.5, C.rojoO); Lz.r(g, 13, 19, 3, (f == 1) and 4 or 7, C.rosa) end)
    E("pezM", 32, 30, function(g, f)
        local c1 = {0.95, 0.8, 0.3}
        local r = (f == 1) and 9 or 12
        if f == 2 then for k = 0, 11 do local a = k * PI / 6; Lz.l(g, 15 + cos(a) * 9, 15 + sin(a) * 9, 15 + cos(a) * 14.5, 15 + sin(a) * 14.5, C.cafe) end end
        Lz.tri(g, 1, 9, 6, 15, 1, 21, c1); Lz.e(g, 16, 15, r, r * 0.9, c1); Lz.e(g, 16, 18, r * 0.7, r * 0.4, C.blanco)
        Lz.e(g, 21, 11, 2.5, 2.5, C.blanco); Lz.e(g, 21.5, 11, 1.2, 1.2, C.oscuro); Lz.r(g, 23, 16, 3, 2, C.rojoO) end)
    E("tanqueM", 34, 26, function(g, f)
        Lz.e(g, 17, 22, 14, 3.5, C.grisO); for k = 0, 4 do Lz.e(g, 6 + k * 5.5, 22, 1.8, 1.8, C.gris) end
        Lz.r(g, 5, 12, 24, 7, {0.35, 0.3, 0.5}); Lz.r(g, 5, 12, 24, 1, cla({0.35, 0.3, 0.5}))
        Lz.e(g, 15, 10, 6, 4, {0.45, 0.4, 0.62}); Lz.r(g, 20, (f == 1) and 8 or 7, 13, 3, C.gris)
        Lz.r(g, 30, (f == 1) and 7 or 6, 3, 5, C.grisC); Lz.p(g, 14, 9, C.rojo) end)
end

function ART.jefes()
    local function E(id, w, h, fn) for f = 1, 2 do local g = Lz.nuevo(w, h); fn(g, f); Lz.borde(g); ART.poner("j_" .. id .. f, g, true) end end
    -- 1 TITAN VOLCAN
    E(1, 32, 32, function(g, f)
        local roca, rocaO = {0.5, 0.17, 0.09}, {0.32, 0.1, 0.06}
        Lz.r(g, 9, 24, 5, 6, rocaO); Lz.r(g, 18, 24, 5, 6, rocaO); Lz.r(g, 8, 29, 7, 2, C.grisO); Lz.r(g, 17, 29, 7, 2, C.grisO)
        Lz.e(g, 16, 18, 10, 8, roca); Lz.e(g, 16, 18, 4.5, 3.5, C.naranja); Lz.e(g, 16, 18, 2.4, 1.8, C.amarillo)
        Lz.l(g, 9, 14, 12, 20, C.naranjaO); Lz.l(g, 23, 13, 21, 21, C.naranjaO)
        Lz.tri(g, 10, 13, 22, 13, 19, 4, rocaO); Lz.tri(g, 10, 13, 13, 4, 19, 4, rocaO); Lz.r(g, 13, 3, 6, 2, C.naranja); Lz.r(g, 14, 2, 4, 1, C.amarillo)
        Lz.r(g, 12, 9, 3, 1, C.amarillo); Lz.r(g, 17, 9, 3, 1, C.amarillo)
        local fy = (f == 1) and 20 or 11
        Lz.e(g, 4.5, fy, 3.5, 4, rocaO); Lz.e(g, 27.5, fy, 3.5, 4, rocaO); Lz.p(g, 4, fy - 2, C.naranja); Lz.p(g, 27, fy - 2, C.naranja)
        Lz.l(g, 7, 15, 5, fy, roca); Lz.l(g, 25, 15, 27, fy, roca) end)
    -- 2 SIRENA ELECTRICA
    E(2, 32, 32, function(g, f)
        local cola, cuerpo, cara = {0.15, 0.65, 0.65}, {0.8, 0.25, 0.6}, {0.45, 0.85, 0.85}
        Lz.e(g, 15, 25, 7, 4, cola); Lz.tri(g, 20, 26, 30, 21, 30, 30.5, cola); Lz.l(g, 22, 26, 29, 23, cla(cola)); Lz.e(g, 14, 24, 4, 1.5, cla(cola))
        Lz.e(g, 15, 17, 6, 6, cuerpo); Lz.e(g, 15, 16, 2, 2, C.amarillo)
        Lz.tri(g, 9, 3, 13, 6, 6, 11, C.amarillo); Lz.tri(g, 21, 3, 17, 6, 24, 11, C.amarillo); Lz.tri(g, 13, 1, 17, 1, 15, 5, C.amarillo)
        Lz.e(g, 15, 8, 5, 5, cara); ojo(g, 13, 7, C.morado); ojo(g, 17, 7, C.morado); Lz.r(g, 14, 11, 3, 1, cuerpo)
        if f == 1 then Lz.l(g, 9, 15, 5, 20, cara); Lz.l(g, 21, 15, 25, 20, cara)
        else Lz.l(g, 9, 14, 4, 8, cara); Lz.l(g, 21, 14, 26, 8, cara); Lz.p(g, 3, 6, C.amarillo); Lz.p(g, 27, 6, C.amarillo); Lz.p(g, 2, 7, C.blanco) end end)
    -- 3 GOLEM DE HIELO
    E(3, 32, 32, function(g, f)
        local hie, hieO, hieC = {0.55, 0.8, 0.95}, {0.3, 0.5, 0.75}, {0.85, 0.96, 1}
        Lz.r(g, 8, 25, 6, 6, hieO); Lz.r(g, 18, 25, 6, 6, hieO)
        Lz.r(g, 6, 12, 20, 14, hie); Lz.r(g, 6, 12, 20, 1, hieC); Lz.l(g, 9, 15, 13, 22, hieC); Lz.r(g, 6, 24, 20, 2, hieO)
        Lz.tri(g, 3, 13, 8, 13, 4, 6, hieC); Lz.tri(g, 24, 13, 29, 13, 28, 6, hieC)
        Lz.r(g, 10, 3, 12, 10, hie); Lz.r(g, 10, 3, 12, 1, hieC); Lz.r(g, 12, 7, 3, 2, C.azul); Lz.r(g, 17, 7, 3, 2, C.azul)
        Lz.p(g, 12, 7, C.blanco); Lz.p(g, 17, 7, C.blanco); Lz.r(g, 13, 11, 6, 1, hieO)
        if f == 1 then Lz.r(g, 2, 15, 4, 9, hieO); Lz.r(g, 26, 15, 4, 9, hieO)
        else Lz.r(g, 25, 13, 6, 4, hieO); Lz.r(g, 1, 13, 6, 4, hieO) end end)
    -- 4 HALCON TORNADO
    E(4, 32, 32, function(g, f)
        local ala, ala2 = C.grisC, C.gris
        if f == 1 then Lz.tri(g, 1, 13, 13, 11, 8, 23, ala); Lz.tri(g, 31, 13, 19, 11, 24, 23, ala); Lz.l(g, 3, 14, 9, 20, ala2); Lz.l(g, 29, 14, 23, 20, ala2)
        else Lz.tri(g, 1, 3, 13, 12, 10, 18, ala); Lz.tri(g, 31, 3, 19, 12, 22, 18, ala); Lz.l(g, 3, 5, 10, 13, ala2); Lz.l(g, 29, 5, 22, 13, ala2) end
        Lz.tri(g, 12, 24, 20, 24, 16, 31, ala2); Lz.e(g, 16, 17, 6, 8, C.blanco); Lz.e(g, 16, 19, 3.5, 4.5, cla(C.verde, 0.6))
        Lz.e(g, 16, 8, 5, 4.6, C.blanco); Lz.tri(g, 19, 7, 25, 9.5, 19, 11, C.naranja); ojo(g, 16, 6, C.verdeO)
        Lz.r(g, 13, 25, 2, 3, C.naranjaO); Lz.r(g, 18, 25, 2, 3, C.naranjaO) end)
    -- 5 TOPO TALADRO
    E(5, 32, 32, function(g, f)
        local piel, pielC = {0.45, 0.32, 0.24}, {0.7, 0.55, 0.42}
        Lz.e(g, 14, 19, 10, 9, piel); Lz.e(g, 14, 22, 6, 5, pielC)
        Lz.tri(g, 3, 26, 9, 24, 2, 31, C.grisC); Lz.tri(g, 25, 26, 19, 24, 26, 31, C.grisC)
        Lz.e(g, 18, 11, 7, 6, piel); Lz.r(g, 13, 8, 11, 3, C.grisO); Lz.e(g, 16, 9, 2, 2, C.cian); Lz.e(g, 21, 9, 2, 2, C.cian)
        Lz.tri(g, 24, 9, 31, 12, 24, 15, C.gris)
        for k = 0, 2 do local x = 25 + k * 2 + ((f == 1) and 0 or 1); Lz.l(g, x, 10, x, 14 - k, C.grisO) end
        Lz.p(g, 7, 13, pielC); Lz.p(g, 4, 18, pielC) end)
    -- 6 ARAÑA LASER
    E(6, 32, 32, function(g, f)
        local cu, cuO = C.morado, {0.4, 0.2, 0.6}
        for k = 0, 3 do
            local by = 10 + k * 3
            local up = ((k + f) % 2 == 0) and -4 or 3
            Lz.l(g, 10, by, 4, by + up, C.oscuro); Lz.l(g, 4, by + up, 1, by + up + 6, C.oscuro)
            Lz.l(g, 22, by, 28, by + up, C.oscuro); Lz.l(g, 28, by + up, 31, by + up + 6, C.oscuro)
        end
        Lz.e(g, 16, 11, 9, 7, cu); Lz.e(g, 13, 8, 3, 2, cla(cu)); Lz.l(g, 16, 5, 16, 16, cuO)
        Lz.e(g, 16, 20, 5.5, 4, cuO); Lz.e(g, 16, 20, 1.8, 1.8, C.rojo); Lz.p(g, 13, 19, C.rojo); Lz.p(g, 19, 19, C.rojo)
        Lz.p(g, 14, 22, C.rojo); Lz.p(g, 18, 22, C.rojo); Lz.l(g, 16, 0, 16, 4, C.grisC) end)
    -- 7 SAMURAI SOMBRA
    E(7, 32, 32, function(g, f)
        local ar, arO = {0.2, 0.15, 0.32}, {0.12, 0.08, 0.2}
        Lz.r(g, 11, 23, 4, 7, arO); Lz.r(g, 17, 23, 4, 7, arO)
        Lz.r(g, 10, 12, 12, 12, ar); Lz.r(g, 11, 13, 10, 2, C.rojoO); Lz.r(g, 11, 17, 10, 1, C.rojoO); Lz.r(g, 11, 20, 10, 1, C.rojoO)
        Lz.r(g, 5, 11, 6, 5, C.rojo); Lz.r(g, 21, 11, 6, 5, C.rojo)
        Lz.e(g, 16, 8, 6, 5, arO); Lz.r(g, 12, 8, 8, 1, C.rojo); Lz.p(g, 18, 8, C.amarillo)
        Lz.l(g, 10, 4, 7, 0, C.dorado); Lz.l(g, 22, 4, 25, 0, C.dorado); Lz.r(g, 15, 2, 2, 2, C.dorado)
        if f == 1 then Lz.r(g, 23, 16, 3, 3, ar); Lz.l(g, 25, 18, 31, 30, C.grisC)
        else Lz.r(g, 23, 10, 3, 3, ar); Lz.l(g, 25, 10, 30, 0, C.grisC) end
        Lz.r(g, 6, 16, 3, 5, ar) end)
    -- 8 PULPO BURBUJA
    E(8, 32, 32, function(g, f)
        local pi, piC = {0.95, 0.42, 0.55}, {1, 0.7, 0.78}
        for k = 0, 4 do
            local x = 6 + k * 5
            local dx = ((k + f) % 2 == 0) and -2 or 2
            Lz.l(g, x, 18, x + dx, 24, pi); Lz.l(g, x + dx, 24, x, 30, pi); Lz.l(g, x + 1, 18, x + dx + 1, 24, pi)
        end
        Lz.e(g, 16, 12, 11, 9, pi); Lz.e(g, 12, 7, 3, 2, piC); Lz.p(g, 20, 6, piC); Lz.p(g, 23, 10, piC)
        Lz.e(g, 11, 13, 3, 3, C.cian); Lz.e(g, 21, 13, 3, 3, C.cian); Lz.r(g, 13, 13, 6, 1, C.grisO)
        Lz.p(g, 11, 13, C.oscuro); Lz.p(g, 21, 13, C.oscuro); Lz.e(g, 16, 18, 2, 1, C.rojoO)
        if f == 2 then Lz.e(g, 27, 4, 2.5, 2.5, {0.6, 0.85, 1}); Lz.p(g, 26, 3, C.blanco) end end)
    -- 9 GUARDIAN TUERCA
    E(9, 32, 32, function(g, f)
        Lz.r(g, 9, 3, 14, 26, C.gris); Lz.tri(g, 9, 3, 9, 29, 2, 16, C.gris); Lz.tri(g, 23, 3, 23, 29, 30, 16, C.gris)
        Lz.r(g, 9, 3, 14, 2, C.grisC); Lz.l(g, 9, 3, 2, 16, C.grisC); Lz.r(g, 9, 27, 14, 2, C.grisO)
        Lz.e(g, 16, 16, 7, 7, C.oscuro); Lz.e(g, 16, 16, (f == 1) and 3.5 or 4.5, (f == 1) and 3.5 or 4.5, C.rojo); Lz.e(g, 15, 15, 1.4, 1.4, C.amarillo)
        for k = 0, 5 do local a = k * PI / 3; Lz.p(g, 16 + cos(a) * 11, 16 + sin(a) * 11, C.grisO) end end)
end

-- PROFESOR TORNILLO y sus maquinas
function ART.final()
    local function cara(g, dx, dy)
        Lz.r(g, 7 + dx, 0 + dy, 2, 2, C.gris); Lz.r(g, 6 + dx, 0 + dy, 4, 1, C.grisC)
        Lz.e(g, 8 + dx, 6 + dy, 5, 4.6, C.piel); Lz.e(g, 6 + dx, 4 + dy, 1.5, 1, cla(C.piel))
        Lz.e(g, 6 + dx, 6 + dy, 1.6, 1.6, C.blanco); Lz.e(g, 10 + dx, 6 + dy, 1.6, 1.6, C.blanco)
        Lz.p(g, 6 + dx, 6 + dy, C.oscuro); Lz.p(g, 10 + dx, 6 + dy, C.oscuro); Lz.r(g, 5 + dx, 9 + dy, 7, 1, C.grisC); Lz.p(g, 4 + dx, 10 + dy, C.grisC); Lz.p(g, 12 + dx, 10 + dy, C.grisC)
    end
    local g = Lz.nuevo(24, 24)
    -- bata de laboratorio con hombros redondos, solapas y bolsillo
    Lz.e(g, 12, 22, 9, 6, {0.86, 0.88, 0.92}); Lz.r(g, 3, 22, 18, 2, {0.86, 0.88, 0.92})
    Lz.r(g, 4, 21, 2, 3, {0.7, 0.72, 0.8}); Lz.r(g, 18, 21, 2, 3, {0.7, 0.72, 0.8})
    Lz.tri(g, 9, 16, 15, 16, 12, 23, C.moradoO); Lz.r(g, 11, 17, 2, 6, C.morado); Lz.p(g, 11, 17, C.rojo); Lz.p(g, 12, 17, C.rojo)
    Lz.l(g, 9, 16, 11, 23, {0.7, 0.72, 0.8}); Lz.l(g, 15, 16, 13, 23, {0.7, 0.72, 0.8})
    Lz.r(g, 15, 20, 3, 2, {0.7, 0.72, 0.8}); Lz.p(g, 16, 19, C.amarillo)
    cara(g, 4, 3); Lz.borde(g); ART.poner("tornillo_cara", g)
    local function E(id, w, h, fn) for f = 1, 2 do local gg = Lz.nuevo(w, h); fn(gg, f); Lz.borde(gg); ART.poner("j_" .. id .. f, gg, true) end end
    -- 10 TORNILLO MECA
    E(10, 56, 48, function(g, f)
        local mo, moC = {0.35, 0.28, 0.5}, {0.5, 0.42, 0.68}
        local p1, p2 = (f == 1) and 0 or 2, (f == 1) and 2 or 0
        Lz.r(g, 12, 30 - p1, 7, 14, C.grisO); Lz.r(g, 9, 43 - p1, 13, 4, C.gris)
        Lz.r(g, 36, 30 - p2, 7, 14, C.grisO); Lz.r(g, 33, 43 - p2, 13, 4, C.gris)
        Lz.r(g, 6, 18, 44, 14, mo); Lz.r(g, 6, 18, 44, 2, moC); Lz.r(g, 6, 30, 44, 2, osc(mo))
        for k = 0, 3 do Lz.e(g, 12 + k * 10, 25, 2, 2, C.amarillo) end
        Lz.r(g, 0, 21, 8, 5, C.gris); Lz.r(g, 48, 21, 8, 5, C.gris); Lz.r(g, 50, 22, 6, 3, C.grisO)
        Lz.e(g, 28, 13, 12, 10, {0.55, 0.85, 1, 0.9}); Lz.r(g, 16, 17, 25, 6, false)
        Lz.e(g, 28, 13, 12, 10, false)
        Lz.e(g, 28, 12, 11, 9, {0.6, 0.88, 1}); Lz.r(g, 16, 17, 25, 4, mo)
        cara(g, 20, 3); Lz.p(g, 21, 5, C.blanco); Lz.p(g, 22, 4, C.blanco) end)
    -- 11 PLATILLO TORNILLO
    E(11, 44, 30, function(g, f)
        local mo = {0.4, 0.32, 0.58}
        Lz.e(g, 22, 10, 9, 8, {0.6, 0.88, 1}); cara(g, 14, 2)
        Lz.e(g, 22, 17, 20, 5, mo); Lz.e(g, 22, 16, 18, 2.5, cla(mo))
        for k = 0, 4 do Lz.e(g, 8 + k * 7, 18, 1.4, 1.4, ((k + f) % 2 == 0) and C.amarillo or C.rojo) end
        Lz.tri(g, 17, 21, 27, 21, 22, 29, C.grisC); Lz.l(g, 19, 23 + f, 25, 23 + f, C.grisO); Lz.l(g, 20, 26 - f, 24, 26 - f, C.grisO) end)
    -- 12 NUCLEO TORNILLO (cabeza de tornillo gigante)
    E(12, 30, 30, function(g, f)
        Lz.e(g, 15, 15, 13, 13, C.grisO); Lz.e(g, 15, 15, 11.5, 11.5, C.gris); Lz.e(g, 12, 11, 5, 4, C.grisC)
        Lz.r(g, 13, 4, 4, 22, C.oscuro); Lz.r(g, 4, 13, 22, 4, C.oscuro)
        Lz.e(g, 15, 15, (f == 1) and 4 or 5, (f == 1) and 4 or 5, C.rojo); Lz.e(g, 15, 15, 2, 2, C.amarillo) end)
    local gg = Lz.nuevo(10, 10)
    Lz.r(gg, 1, 1, 8, 8, C.morado); Lz.r(gg, 2, 2, 6, 6, cla(C.morado)); Lz.p(gg, 3, 3, C.blanco); Lz.borde(gg)
    ART.poner("escudo", gg, true)
    -- MAXITRON grande para el titulo (cara)
end

-- ------------------------------------------------------------------ MUNDO ESTELAR: balas, enemigos y jefes nuevos
function ART.extra()
    local function S(nombre, w, h, fn) local g = Lz.nuevo(w, h); fn(g); ART.poner(nombre, g) end
    local function S2(nombre, w, h, fn) for f = 1, 2 do local g = Lz.nuevo(w, h); fn(g, f); ART.poner(nombre .. f, g) end end
    -- armas nuevas de MAXITRON
    S("b_misilA", 12, 8, function(g)
        Lz.r(g, 2, 2, 6, 4, ARMAS[9].col); Lz.r(g, 2, 2, 6, 1, C.verdeC); Lz.tri(g, 8, 1.5, 8, 6.5, 11.5, 4, C.blanco)
        Lz.r(g, 0, 3, 2, 2, C.amarillo); Lz.p(g, 3, 1, C.verdeO); Lz.p(g, 3, 6, C.verdeO); Lz.borde(g, C.verdeO) end)
    S2("b_hoja", 8, 8, function(g, f)
        if f == 1 then Lz.e(g, 4, 4, 3.4, 2, ARMAS[10].col); Lz.l(g, 1, 4, 7, 4, C.verdeO)
        else Lz.e(g, 4, 4, 2, 3.4, ARMAS[10].col); Lz.l(g, 4, 1, 4, 7, C.verdeO) end
        Lz.p(g, 3, 3, C.verdeC); Lz.borde(g, C.verdeO) end)
    S2("b_sol", 10, 10, function(g, f)
        for k = 0, 7 do local a = k * PI / 4 + ((f == 2) and PI / 8 or 0); Lz.p(g, 5 + cos(a) * 4.4, 5 + sin(a) * 4.4, C.naranja) end
        Lz.e(g, 5, 5, 3, 3, ARMAS[11].col); Lz.e(g, 5, 5, 1.6, 1.6, C.amarillo); Lz.p(g, 4, 4, C.blanco); Lz.borde(g, C.naranjaO) end)
    S2("b_ondaA", 12, 12, function(g, f)
        local c = ARMAS[12].col
        Lz.tri(g, 1, 11.5, 11, 11.5, 6 + ((f == 1) and -1 or 1), 2, c); Lz.tri(g, 3, 11.5, 9, 11.5, 6, 6, C.naranjaC)
        Lz.p(g, 2, 9, C.cafe); Lz.p(g, 9, 10, C.cafe); Lz.borde(g, C.cafeO) end)
    -- disparos de enemigos y jefes nuevos
    S("b_pua", 6, 6, function(g) Lz.e(g, 3, 3, 2, 2, C.verdeC); Lz.p(g, 2, 2, C.blanco); Lz.borde(g, C.verdeO) end)
    S("b_coco", 8, 8, function(g) Lz.e(g, 4, 4, 3.2, 3.2, C.cafe); Lz.p(g, 3, 3, C.naranjaC); Lz.p(g, 5, 3, C.cafeO); Lz.p(g, 4, 5, C.cafeO); Lz.borde(g) end)
    S("b_globo", 10, 13, function(g)
        Lz.e(g, 5, 5, 4, 4.4, C.rosa); Lz.e(g, 4, 3.5, 1.3, 1.6, C.blanco); Lz.p(g, 5, 10, C.rojoO)
        Lz.l(g, 5, 10, 4, 12, C.grisC); Lz.borde(g, C.rojoO) end)
    S("b_meteoro", 12, 10, function(g)
        Lz.tri(g, 0.5, 2, 0.5, 8, 7, 5, C.naranja); Lz.tri(g, 2, 3.5, 2, 6.5, 7, 5, C.amarillo)
        Lz.e(g, 8, 5, 3.4, 3.4, {0.55, 0.45, 0.4}); Lz.p(g, 7, 4, {0.75, 0.65, 0.6}); Lz.p(g, 9, 6, {0.35, 0.28, 0.25}); Lz.borde(g) end)
    -- enemigos nuevos
    local function E(id, w, h, fn) for f = 1, 2 do local g = Lz.nuevo(w, h); fn(g, f); Lz.borde(g); ART.poner("e_" .. id .. f, g, true) end end
    local azulR = {0.3, 0.4, 0.72}
    E("escudero", 14, 16, function(g, f)
        Lz.r(g, 3, 12, 2, 3, C.grisO); Lz.r(g, 7, 12, 2, 3, C.grisO)
        Lz.r(g, 2, 5, 7, 7, azulR); Lz.r(g, 2, 5, 7, 1, cla(azulR)); Lz.e(g, 5.5, 3.5, 3, 2.6, cla(azulR, 0.2)); Lz.r(g, 5, 3, 3, 1, C.cian)
        if f == 1 then Lz.r(g, 9, 1, 4, 13, C.dorado); Lz.r(g, 9, 1, 1, 13, C.amarillo); Lz.e(g, 11, 7, 1, 1.5, C.rojo)
        else Lz.r(g, 8, 7, 6, 2, C.gris); Lz.p(g, 13, 7, C.grisC); Lz.r(g, 9, 11, 4, 5, C.dorado); Lz.r(g, 9, 11, 4, 1, C.amarillo) end end)
    local cac = {0.3, 0.7, 0.3}
    E("cactus", 12, 16, function(g, f)
        Lz.r(g, 3, 13, 6, 3, C.naranjaO); Lz.r(g, 3, 13, 6, 1, C.naranja)
        Lz.r(g, 4, 2, 4, 11, cac); Lz.r(g, 4, 2, 1, 11, cla(cac)); Lz.e(g, 6, 2, 2, 1.5, cac)
        Lz.r(g, 1, 6, 2, 4, cac); Lz.r(g, 1, 9, 3, 1, cac); Lz.r(g, 9, 4, 2, 4, cac); Lz.r(g, 8, 7, 3, 1, cac)
        Lz.p(g, 5, 5, C.oscuro); Lz.p(g, 7, 5, C.oscuro); Lz.r(g, 5, 8, 3, 1, osc(cac))
        if f == 1 then for y = 4, 11, 3 do Lz.p(g, 4, y, C.blanco); Lz.p(g, 7, y + 1, C.blanco) end
        else Lz.p(g, 0, 5, C.blanco); Lz.p(g, 11, 3, C.blanco); Lz.p(g, 3, 1, C.blanco); Lz.p(g, 8, 0, C.blanco); Lz.p(g, 0, 10, C.blanco); Lz.p(g, 11, 9, C.blanco); Lz.p(g, 6, 0, C.amarillo) end end)
    local are = {0.85, 0.65, 0.35}
    E("gusano", 16, 12, function(g, f)
        Lz.e(g, 3, 9, 2.6, 2.4, osc(are, 0.8)); Lz.e(g, 6.5, 8, 3, 3, are); Lz.e(g, 10.5, 6.5, 4.5, 4.5, cla(are, 0.1))
        Lz.r(g, 5, 9, 3, 1, osc(are)); ojo(g, 9, 3, C.rojo)
        if f == 1 then Lz.r(g, 12, 6, 4, 2, C.oscuro); Lz.p(g, 13, 6, C.blanco); Lz.p(g, 15, 6, C.blanco)
        else Lz.r(g, 12, 5, 4, 4, C.oscuro); Lz.p(g, 13, 5, C.blanco); Lz.p(g, 15, 5, C.blanco); Lz.p(g, 14, 8, C.blanco) end end)
    E("mono", 16, 14, function(g, f)
        Lz.r(g, 7, 1, 2, 2, C.grisO); Lz.r(g, (f == 1) and 2 or 5, 0, (f == 1) and 12 or 6, 1, C.gris)
        Lz.e(g, 3, 7, 2, 2, C.cafe); Lz.e(g, 13, 7, 2, 2, C.cafe)
        Lz.e(g, 8, 7, 5, 4.5, C.cafe); Lz.e(g, 8, 8.5, 3.5, 3, C.piel); ojo(g, 6, 6); ojo(g, 9, 6); Lz.r(g, 7, 10, 3, 1, C.cafeO)
        Lz.r(g, 5, 12, 6, 2, C.grisO); Lz.p(g, 8, 13, C.amarillo) end)
    E("ovni", 16, 10, function(g, f)
        Lz.e(g, 8, 3.5, 3.5, 3, C.cian); Lz.p(g, 7, 2, C.blanco); Lz.p(g, 8, 3, C.verdeC)
        Lz.e(g, 8, 6, 7.5, 2.4, C.gris); Lz.r(g, 1, 6, 14, 1, C.grisO)
        for k = 0, 3 do Lz.p(g, 3 + k * 3, 7, ((k + f) % 2 == 0) and C.amarillo or C.rojo) end
        Lz.r(g, 6, 8, 4, 1, C.verde) end)
    E("aplasta", 16, 16, function(g, f)
        Lz.r(g, 1, 1, 14, 11, C.grisO); Lz.r(g, 2, 2, 12, 9, C.gris); Lz.r(g, 2, 2, 12, 1, C.grisC)
        for k = 0, 3 do Lz.tri(g, 1 + k * 3.6, 12, 4.4 + k * 3.6, 12, 2.7 + k * 3.6, (f == 1) and 14.5 or 15.5, C.grisC) end
        local oc = (f == 1) and C.amarillo or C.rojo
        Lz.r(g, 4, 5, 3, 2, oc); Lz.r(g, 9, 5, 3, 2, oc); Lz.l(g, 3, 3, 7, 5, C.oscuro); Lz.l(g, 12, 3, 9, 5, C.oscuro)
        Lz.r(g, 5, 9, 6, 1, C.oscuro) end)
    -- jefes nuevos
    local function J(id, fn) for f = 1, 2 do local g = Lz.nuevo(32, 32); fn(g, f); Lz.borde(g); ART.poner("j_" .. id .. f, g, true) end end
    -- 13 MONO GIGA
    J(13, function(g, f)
        local pe, peO = {0.42, 0.26, 0.16}, {0.28, 0.16, 0.1}
        Lz.r(g, 9, 25, 5, 6, peO); Lz.r(g, 18, 25, 5, 6, peO); Lz.r(g, 8, 30, 7, 2, C.grisO); Lz.r(g, 17, 30, 7, 2, C.grisO)
        Lz.e(g, 16, 19, 10, 8, pe); Lz.r(g, 11, 15, 10, 8, C.gris); Lz.r(g, 11, 15, 10, 1, C.grisC); Lz.e(g, 16, 19, 2, 2, C.verde)
        local ay = (f == 1) and 22 or 6
        Lz.l(g, 7, 15, 3, ay, pe); Lz.l(g, 8, 15, 4, ay, pe); Lz.l(g, 25, 15, 29, ay, pe); Lz.l(g, 24, 15, 28, ay, pe)
        Lz.e(g, 3.5, ay, 3, 3, peO); Lz.e(g, 28.5, ay, 3, 3, peO)
        Lz.e(g, 16, 8, 7, 6, pe); Lz.e(g, 9, 7, 2.2, 2.2, pe); Lz.e(g, 23, 7, 2.2, 2.2, pe)
        Lz.e(g, 16, 10, 5, 3.6, C.piel); ojo(g, 12, 6, C.rojo); ojo(g, 18, 6, C.rojo); Lz.r(g, 11, 5, 10, 1, peO)
        Lz.r(g, 14, 12, 4, 1, C.cafeO); if f == 2 then Lz.r(g, 13, 11, 6, 2, C.oscuro); Lz.p(g, 14, 11, C.blanco); Lz.p(g, 17, 11, C.blanco) end end)
    -- 14 ESCORPION SOLAR
    J(14, function(g, f)
        local oro, oroO = {0.95, 0.72, 0.25}, {0.6, 0.4, 0.1}
        for i = 0, 2 do Lz.l(g, 9 + i * 5, 26, 7 + i * 5 + ((i + f) % 2) * 2, 31, oroO) end
        Lz.e(g, 15, 23, 10, 5, oro); Lz.r(g, 8, 22, 14, 1, oroO); Lz.r(g, 12, 20, 1, 7, oroO); Lz.r(g, 18, 20, 1, 7, oroO)
        local ty = (f == 1) and 0 or 3
        Lz.e(g, 6, 18, 3, 3, oro); Lz.e(g, 4, 12, 3, 3, oro); Lz.e(g, 6, 6 + ty, 3, 3, oro); Lz.e(g, 12, 3 + ty * 2, 3, 2.5, oro)
        Lz.tri(g, 14, 2 + ty * 2, 14, 7 + ty * 2, 19, 5 + ty * 2, C.rojo); Lz.p(g, 15, 4 + ty * 2, C.amarillo)
        Lz.e(g, 26, 21, 4, 4, oro); ojo(g, 24, 19, C.rojo); ojo(g, 27, 19, C.rojo)
        local py = (f == 1) and 16 or 18
        Lz.e(g, 29, py, 2.6, 2.4, oroO); Lz.tri(g, 29, py - 3, 31.5, py - 4, 31, py, oro); Lz.tri(g, 29, py + 3, 31.5, py + 4, 31, py, oro)
        Lz.p(g, 10, 21, C.blanco) end)
    -- 15 PAYASO RESORTE
    J(15, function(g, f)
        local sy = (f == 1) and 0 or 4
        Lz.r(g, 9, 28, 14, 4, C.azul); Lz.r(g, 9, 28, 14, 1, cla(C.azul))
        for k = 0, 4 - ((f == 2) and 1 or 0) do Lz.e(g, 16, 26 - k * (3 - sy * 0.2) , 5, 1.3, (k % 2 == 0) and C.grisC or C.gris) end
        Lz.e(g, 16, 12 + sy, 8, 7.5, C.blanco); Lz.e(g, 16, 12 + sy, 6.5, 6, {1, 0.95, 0.9})
        Lz.e(g, 7, 12 + sy, 2.6, 3.4, C.naranja); Lz.e(g, 25, 12 + sy, 2.6, 3.4, C.naranja)
        Lz.tri(g, 10, 6 + sy, 22, 6 + sy, 16, -2 + sy, C.verde); Lz.e(g, 16, -1 + sy, 1.8, 1.8, C.amarillo); Lz.r(g, 10, 5 + sy, 12, 2, C.morado)
        Lz.e(g, 12.5, 10 + sy, 1.7, 2, C.azulO); Lz.e(g, 19.5, 10 + sy, 1.7, 2, C.azulO); Lz.p(g, 12, 9 + sy, C.blanco); Lz.p(g, 19, 9 + sy, C.blanco)
        Lz.e(g, 16, 13.5 + sy, 2, 2, C.rojo); Lz.l(g, 12, 17 + sy, 20, 17 + sy, C.rojoO); Lz.p(g, 11, 16 + sy, C.rojoO); Lz.p(g, 21, 16 + sy, C.rojoO) end)
    -- 16 REY COMETA
    J(16, function(g, f)
        local d = (f == 1) and 0 or 1
        Lz.tri(g, 0, 10 + d, 0, 26 - d, 16, 18, C.rojo); Lz.tri(g, 3, 12 - d, 3, 24 + d, 17, 18, C.naranja); Lz.tri(g, 7, 14, 7, 22, 18, 18, C.amarillo)
        Lz.e(g, 20, 18, 10, 10, {0.55, 0.45, 0.65}); Lz.e(g, 19, 17, 8.5, 8.5, {0.7, 0.6, 0.82}); Lz.e(g, 16, 14, 2.5, 2, C.blanco)
        Lz.e(g, 24, 23, 1.8, 1.6, {0.45, 0.35, 0.55}); Lz.e(g, 13, 21, 1.5, 1.3, {0.45, 0.35, 0.55})
        Lz.r(g, 13, 3, 14, 4, C.dorado); Lz.tri(g, 13, 3, 15, -1, 17, 3, C.dorado); Lz.tri(g, 18, 3, 20, -1, 22, 3, C.dorado); Lz.tri(g, 23, 3, 25, -1, 27, 3, C.dorado)
        Lz.p(g, 20, 4, C.rojo); Lz.p(g, 15, 4, C.cian); Lz.p(g, 25, 4, C.cian)
        Lz.e(g, 18, 16, 2, 2, C.blanco); Lz.e(g, 24, 16, 2, 2, C.blanco); Lz.p(g, 18 + d, 16, C.oscuro); Lz.p(g, 24 + d, 16, C.oscuro)
        Lz.r(g, 19, 21, 5, 1, C.moradoO); Lz.p(g, 18, 20, C.moradoO); Lz.p(g, 24, 20, C.moradoO) end)
end

-- ------------------------------------------------------------------ cuadros (tiles) por tema
function ART.tiles(i, tm)
    local cl, me, os, ac = tm.pal[1], tm.pal[2], tm.pal[3], tm.pal[4]
    local function h(x, y, k) return (x * 7 + y * 13 + k * 5 + i * 3) % 11 end
    local function base(g, k)
        Lz.r(g, 0, 0, 8, 8, me)
        local e = tm.estilo
        if e == "roca" or e == "tierra" then
            for y = 0, 7 do for x = 0, 7 do
                local v = h(x, y, k)
                if v == 0 then Lz.p(g, x, y, os) elseif v == 5 then Lz.p(g, x, y, cla(me, 0.2)) end
            end end
            if e == "tierra" then Lz.e(g, 2 + k % 3, 5, 1.5, 1, os) end
        elseif e == "metal" then
            Lz.r(g, 0, 7, 8, 1, os); Lz.r(g, 7, 0, 1, 8, os); Lz.r(g, 0, 0, 7, 1, cla(me, 0.25)); Lz.p(g, 1, 1, cl); Lz.p(g, 5, 5, os)
        elseif e == "hielo" then
            Lz.l(g, 0, 6, 6, 0, cla(me, 0.35)); Lz.l(g, 3, 7, 7, 3, cla(me, 0.2)); Lz.p(g, 6, 6, os)
        elseif e == "nube" then
            Lz.r(g, 0, 0, 8, 8, cl); Lz.e(g, 2, 6, 2, 1.5, me); Lz.e(g, 6, 3, 1.5, 1.2, me)
        elseif e == "circuito" then
            Lz.r(g, 0, 7, 8, 1, os); Lz.l(g, 1, 2, 4, 2, ac); Lz.l(g, 4, 2, 4, 5, ac); Lz.p(g, 6, 5, ac); Lz.r(g, 0, 0, 8, 1, cla(me, 0.2))
        elseif e == "madera" then
            Lz.r(g, 0, 3, 8, 1, os); Lz.r(g, 0, 7, 8, 1, os); Lz.p(g, (k * 3) % 8, 1, cla(me, 0.2)); Lz.p(g, 3, 3, me); Lz.p(g, 6, 5, cla(me, 0.2))
        elseif e == "coral" then
            Lz.e(g, 2, 2, 1.5, 1.5, cl); Lz.e(g, 6, 5, 1.6, 1.6, os); Lz.p(g, 4, 7, cl)
        elseif e == "hoja" then -- selva metalica: metal con lianas y hojas
            Lz.r(g, 0, 7, 8, 1, os); Lz.l(g, (k * 3) % 8, 0, (k * 3 + 2) % 8, 7, os)
            Lz.e(g, 2, 3, 1.5, 1, cl); Lz.e(g, 6, 5, 1.2, 0.8, cla(me, 0.3))
        elseif e == "arena" then -- desierto: arena con ondas
            for y = 0, 7 do for x = 0, 7 do
                local v = h(x, y, k)
                if v == 0 then Lz.p(g, x, y, os) elseif v == 3 then Lz.p(g, x, y, cla(me, 0.25)) end
            end end
            Lz.l(g, 0, 5, 3, 4, cla(me, 0.15)); Lz.l(g, 4, 4, 7, 5, cla(me, 0.15))
        elseif e == "juguete" then -- fabrica: bloques de juguete de colores
            local cs = {me, ac, {0.35, 0.8, 0.4}, {1, 0.8, 0.25}}
            local c = cs[(k + i) % 4 + 1]
            Lz.r(g, 0, 0, 8, 8, c); Lz.r(g, 0, 7, 8, 1, osc(c, 0.6)); Lz.r(g, 7, 0, 1, 8, osc(c, 0.7))
            Lz.e(g, 2.5, 2.5, 1, 1, cla(c, 0.35)); Lz.e(g, 5.5, 2.5, 1, 1, cla(c, 0.35))
        elseif e == "luna" then -- estacion lunar: roca gris con crateres
            Lz.e(g, 2 + k % 3, 3, 1.6, 1.2, os); Lz.p(g, 2 + k % 3, 2, cla(me, 0.3))
            Lz.p(g, 6, 6, os); Lz.p(g, 5, 1, cla(me, 0.2)); Lz.p(g, 1, 6, cla(me, 0.2))
        else -- ladrillo (fortaleza)
            Lz.r(g, 0, 3, 8, 1, os); Lz.r(g, 0, 7, 8, 1, os); Lz.r(g, 3, 0, 1, 3, os); Lz.r(g, 6, 4, 1, 3, os); Lz.p(g, 1, 1, cla(me, 0.25))
        end
        if ART.TEX then ART.TEX.base(g, k, i, tm) end   -- (texturas) motitas, piedritas, grietas y bisel en cada cuadro
    end
    local pre = "t" .. i .. "_"
    local g = Lz.nuevo(8, 8); base(g, 0); ART.poner(pre .. "fill", g)
    g = Lz.nuevo(8, 8); base(g, 1); Lz.r(g, 0, 0, 8, 2, cl); Lz.r(g, 0, 2, 8, 1, os); Lz.p(g, 2, 2, cl); Lz.p(g, 6, 2, cl)
    if ART.TEX then ART.TEX.top(g, 0, tm) end   -- (texturas) la orilla de arriba con brillo y bordecito irregular
    ART.poner(pre .. "top", g)
    -- g = Lz.nuevo(8, 8); base(g, 1); Lz.r(g, 0, 0, 8, 2, cl); Lz.r(g, 0, 2, 8, 1, os); Lz.p(g, 2, 2, cl); Lz.p(g, 6, 2, cl); ART.poner(pre .. "top", g)   (antes)
    -- (texturas) 2 dibujos mas de relleno y de orilla: cada cuadro escoge uno con una semilla fija (no parpadea)
    if ART.TEX then
        for v = 2, 3 do
            local kb = (tm.estilo == "juguete") and 0 or (v + 1)   -- (el juguete escoge su color con k: se queda igual)
            ART.TEX.deco = v - 1
            g = Lz.nuevo(8, 8); base(g, kb); ART.poner(pre .. "fill" .. v, g)
            g = Lz.nuevo(8, 8); base(g, (tm.estilo == "juguete") and 1 or (v + 3)); Lz.r(g, 0, 0, 8, 2, cl); Lz.r(g, 0, 2, 8, 1, os); Lz.p(g, 2, 2, cl); Lz.p(g, 6, 2, cl)
            ART.TEX.top(g, v - 1, tm); ART.poner(pre .. "top" .. v, g)
            ART.TEX.deco = nil
        end
    end
    g = Lz.nuevo(8, 8); Lz.r(g, 0, 0, 8, 3, cl); Lz.r(g, 0, 3, 8, 1, os); Lz.r(g, 1, 4, 1, 2, os); Lz.r(g, 6, 4, 1, 2, os); Lz.p(g, 3, 1, C.blanco); ART.poner(pre .. "plat", g)
    g = Lz.nuevo(8, 8); Lz.r(g, 1, 0, 1, 8, ac); Lz.r(g, 6, 0, 1, 8, ac); Lz.r(g, 1, 1, 6, 1, cla(ac, 0.3)); Lz.r(g, 1, 5, 6, 1, cla(ac, 0.3)); Lz.r(g, 2, 2, 4, 1, osc(ac)); Lz.r(g, 2, 6, 4, 1, osc(ac)); ART.poner(pre .. "esc", g)
    g = Lz.nuevo(8, 8); Lz.r(g, 0, 6, 8, 2, C.grisO)
    Lz.tri(g, 0, 6.5, 3.99, 6.5, 2, 0.2, C.grisC); Lz.tri(g, 4, 6.5, 7.99, 6.5, 6, 0.2, C.grisC); Lz.l(g, 2, 1, 2, 5, C.blanco); Lz.l(g, 3, 4, 3, 6, C.gris); Lz.l(g, 7, 4, 7, 6, C.gris); Lz.l(g, 6, 1, 6, 5, C.blanco)
    ART.poner(pre .. "pin", g)
    for f = 1, 4 do
        g = Lz.nuevo(8, 8); Lz.r(g, 0, 0, 8, 8, C.grisO); Lz.r(g, 0, 0, 8, 3, {0.18, 0.18, 0.24}); Lz.r(g, 0, 7, 8, 1, C.oscuro)
        for k = 0, 1 do local x = (k * 4 + f - 1) % 8; Lz.p(g, x, 1, C.amarillo); Lz.p(g, (x + 1) % 8, 0, C.amarillo); Lz.p(g, (x + 1) % 8, 2, C.amarillo) end
        Lz.e(g, 4, 5, 1.5, 1.5, C.gris); Lz.p(g, 3 + (f % 2), 5, C.grisC)
        ART.poner(pre .. "banda" .. f, g)
    end
    for f = 1, 2 do
        g = Lz.nuevo(8, 8); Lz.r(g, 0, 0, 8, 8, tm.liq); Lz.r(g, 0, 0, 8, 1, cla(tm.liq, 0.5))
        Lz.p(g, (f == 1) and 2 or 5, 1, C.blanco); Lz.p(g, (f == 1) and 5 or 1, 4, cla(tm.liq, 0.4)); Lz.p(g, (f == 1) and 1 or 6, 6, osc(tm.liq, 0.7))
        ART.poner(pre .. "liq" .. f, g)
    end
    g = Lz.nuevo(8, 8); base(g, 2); Lz.r(g, 0, 0, 8, 1, cla(me, 0.3)); Lz.r(g, 0, 7, 8, 1, os); Lz.l(g, 1, 1, 4, 4, os); Lz.l(g, 4, 4, 2, 7, os); Lz.l(g, 4, 4, 7, 3, os); ART.poner(pre .. "rompe", g)
    g = Lz.nuevo(8, 8); Lz.r(g, 0, 0, 8, 8, ac); Lz.r(g, 0, 0, 8, 1, cla(ac, 0.5)); Lz.r(g, 0, 7, 8, 1, osc(ac, 0.5)); Lz.r(g, 2, 2, 4, 3, cla(ac, 0.25)); ART.poner(pre .. "apar", g)
    g = Lz.nuevo(8, 8); for y = 0, 7 do Lz.r(g, 0, y, 8, 1, (y % 2 == 0) and C.gris or C.grisO) end; Lz.r(g, 0, 0, 1, 8, C.oscuro); Lz.r(g, 7, 0, 1, 8, C.oscuro); Lz.p(g, 3, 2, C.amarillo); Lz.p(g, 4, 6, C.amarillo); ART.poner(pre .. "puerta", g)
    g = Lz.nuevo(8, 8); Lz.r(g, 0, 0, 8, 8, {0.62, 0.86, 1}); Lz.r(g, 0, 0, 8, 2, {0.9, 0.98, 1}); Lz.l(g, 1, 6, 5, 2, C.blanco); Lz.r(g, 0, 7, 8, 1, {0.35, 0.6, 0.85}); ART.poner(pre .. "hielo", g)
end

-- ------------------------------------------------------------------ fondos (se dibujan una vez al entrar a un nivel)
function ART.fondo(tm)
    if not ART.fondoCanvas then ART.fondoCanvas = lg.newCanvas(256, 200); ART.fondoCanvas:setFilter("nearest", "nearest") end
    local r = love.math.newRandomGenerator(tm.semilla or 7)
    lg.push("all")
    lg.setCanvas(ART.fondoCanvas)
    lg.origin()
    local a, b = tm.cielo[1], tm.cielo[2]
    for y = 0, 199, 4 do
        local t = y / 199
        lg.setColor(a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, 1)
        lg.rectangle("fill", 0, y, 256, 4)
    end
    if ART.TEX then ART.TEX.cielo(tm) end   -- (texturas) el cielo con tramado entre franjas (sin escalones)
    local d = tm.deco
    local function siluetas(y0, alto, col, n, picos)
        lg.setColor(col)
        for k = 0, n - 1 do
            local x = k * 256 / n + r:random(-10, 10)
            local hh = alto * (0.5 + r:random() * 0.5)
            local ww = 20 + r:random(0, 16)
            for dx = -256, 256, 256 do
                if picos then lg.polygon("fill", x + dx - 30, y0, x + dx, y0 - hh, x + dx + 30, y0)
                else lg.rectangle("fill", x + dx - 10, y0 - hh, ww, hh) end
            end
        end
        lg.rectangle("fill", 0, y0, 256, 200 - y0)
    end
    if d == "volcanes" then
        siluetas(150, 70, {0.3, 0.08, 0.08}, 4, true)
        for k = 0, 5 do lg.setColor(1, 0.35, 0.08, 0.05 + k * 0.03); lg.rectangle("fill", 0, 140 + k * 10, 256, 60 - k * 10) end
        siluetas(175, 40, {0.18, 0.05, 0.05}, 6, true)
        for k = 1, 40 do lg.setColor(1, 0.6 + r:random() * 0.3, 0.2, 0.8); lg.rectangle("fill", r:random(0, 255), r:random(0, 170), 1, 1) end
    elseif d == "torres" then
        for k = 1, 60 do lg.setColor(1, 1, 0.8, r:random() * 0.7); lg.rectangle("fill", r:random(0, 255), r:random(0, 120), 1, 1) end
        siluetas(160, 90, {0.08, 0.1, 0.22}, 7, false)
        lg.setColor(1, 0.9, 0.3, 0.8)
        for k = 1, 50 do lg.rectangle("fill", r:random(0, 255), r:random(90, 170), 1, 2) end
        lg.setColor(0.5, 0.9, 1, 0.5); lg.setLineWidth(1); lg.line(0, 70, 80, 90, 160, 70, 256, 88)
    elseif d == "picos" then
        siluetas(140, 80, {0.55, 0.7, 0.9}, 4, true)
        lg.setColor(1, 1, 1, 0.9); for k = 0, 3 do local x = k * 64 + 32; lg.polygon("fill", x - 8, 72, x, 62, x + 8, 72) end
        siluetas(170, 40, {0.35, 0.5, 0.75}, 6, true)
        for k = 1, 50 do lg.setColor(1, 1, 1, 0.8); lg.rectangle("fill", r:random(0, 255), r:random(0, 190), 1, 1) end
    elseif d == "nubes" then
        for k = 1, 9 do
            local x, y = r:random(0, 255), r:random(30, 170)
            local v = 0.78 + r:random() * 0.2
            lg.setColor(v, v + (1 - v) * 0.5, 1, 1)
            for dx = -256, 256, 256 do
                local xx = x + dx
                lg.ellipse("fill", xx, y, 22, 9); lg.ellipse("fill", xx + 14, y - 5, 14, 9); lg.ellipse("fill", xx - 14, y + 2, 12, 6)
            end
        end
        lg.setColor(0.45, 0.6, 0.8, 0.8); for k = 0, 2 do lg.rectangle("fill", k * 90 + 20, 120, 12, 80); lg.rectangle("fill", k * 90 + 14, 116, 24, 6) end
    elseif d == "cueva" then
        lg.setColor(0.16, 0.1, 0.07)
        for k = 0, 11 do local x = k * 22; lg.polygon("fill", x, 0, x + 11, r:random(18, 46), x + 22, 0) end
        siluetas(175, 60, {0.2, 0.13, 0.09}, 5, false)
        for k = 1, 14 do lg.setColor(0.4, 0.9, 1, 0.8); local x, y = r:random(0, 250), r:random(40, 160); lg.polygon("fill", x, y, x + 2, y - 5, x + 4, y) end
    elseif d == "lab" then
        lg.setColor(0.2, 0.15, 0.3, 0.8)
        for x = 0, 255, 32 do lg.rectangle("fill", x, 0, 1, 200) end
        for y = 0, 199, 32 do lg.rectangle("fill", 0, y, 256, 1) end
        for k = 0, 3 do
            local x, y = k * 64 + 10, 40 + (k % 2) * 50
            lg.setColor(0.1, 0.1, 0.15); lg.rectangle("fill", x, y, 40, 26)
            lg.setColor(0.3, 1, 0.5, 0.8); for j = 0, 5 do lg.rectangle("fill", x + 4, y + 4 + j * 3, r:random(8, 30), 1) end
        end
        lg.setColor(0.3, 0.25, 0.4); lg.rectangle("fill", 0, 150, 256, 6); lg.rectangle("fill", 0, 170, 256, 4)
    elseif d == "pagoda" then
        for k = 1, 60 do lg.setColor(1, 1, 1, r:random() * 0.8); lg.rectangle("fill", r:random(0, 255), r:random(0, 110), 1, 1) end
        lg.setColor(1, 0.95, 0.8); lg.circle("fill", 190, 40, 18); lg.setColor(a); lg.circle("fill", 198, 36, 15)
        lg.setColor(0.1, 0.05, 0.15)
        for k = 0, 1 do
            local x = k * 128 + 40
            for j = 0, 3 do local w = 50 - j * 9; local y = 160 - j * 22; lg.rectangle("fill", x - w / 2 + 6, y, w - 12, 22); lg.polygon("fill", x - w / 2 - 4, y, x + w / 2 + 4, y, x, y - 8) end
        end
        lg.rectangle("fill", 0, 160, 256, 40)
        lg.setColor(0.08, 0.2, 0.12); for k = 1, 10 do local x = r:random(0, 255); lg.rectangle("fill", x, 100, 3, 100) end
    elseif d == "arrecife" then
        for k = 0, 5 do lg.setColor(0.6, 0.9, 1, 0.08); lg.polygon("fill", k * 50, 0, k * 50 + 20, 0, k * 50 - 20, 200, k * 50 - 40, 200) end
        for k = 1, 14 do
            local x = r:random(0, 255)
            lg.setColor(0.1, 0.4, 0.3); for j = 0, 8 do lg.rectangle("fill", x + sin(j * 0.9) * 3, 200 - j * 9 - 9, 3, 9) end
        end
        siluetas(185, 30, {0.08, 0.2, 0.35}, 8, true)
        for k = 1, 25 do lg.setColor(0.8, 0.95, 1, 0.6); lg.circle("line", r:random(0, 255), r:random(0, 190), 1 + r:random(0, 2)) end
    elseif d == "selva" then
        lg.setColor(0.05, 0.22, 0.12)
        for k = 0, 7 do local x = k * 32 + r:random(0, 12); lg.rectangle("fill", x, 40, 6, 160); lg.circle("fill", x + 3, 40, 20) end
        lg.setColor(0.08, 0.32, 0.16)
        for k = 0, 9 do local x = k * 26 + r:random(0, 10); lg.circle("fill", x, 18 + r:random(0, 16), 16) end
        lg.setColor(0.2, 0.5, 0.25, 0.8); lg.setLineWidth(1)
        for k = 0, 9 do local x = r:random(0, 255); lg.line(x, 0, x + 3, 40, x - 2, 80, x + 2, 110 + r:random(0, 40)) end
        siluetas(180, 40, {0.03, 0.14, 0.08}, 7, false)
        for k = 1, 30 do lg.setColor(0.8, 1, 0.4, r:random() * 0.8); lg.rectangle("fill", r:random(0, 255), r:random(50, 170), 1, 1) end
    elseif d == "desierto" then
        lg.setColor(1, 0.95, 0.6); lg.circle("fill", 200, 45, 20); lg.setColor(1, 0.85, 0.4, 0.4); lg.circle("fill", 200, 45, 28)
        lg.setColor(0.85, 0.55, 0.3); for k = 0, 2 do local x = k * 96 + 30; lg.polygon("fill", x - 34, 150, x, 105, x + 34, 150) end
        lg.setColor(0.7, 0.42, 0.22); for k = 0, 2 do local x = k * 96 + 30; lg.polygon("fill", x, 105, x + 34, 150, x + 8, 150) end
        for k = 0, 3 do
            lg.setColor(0.95 - k * 0.06, 0.72 - k * 0.06, 0.4 - k * 0.05)
            for dx = -256, 256, 256 do lg.ellipse("fill", k * 70 + 20 + dx, 175 + k * 5, 70, 22) end
        end
        lg.rectangle("fill", 0, 185, 256, 15)
    elseif d == "fabrica" then
        lg.setColor(0.35, 0.2, 0.45, 0.7)
        for k = 0, 3 do
            local x, y, rr = k * 70 + 25, 50 + (k % 2) * 60, 16 + (k % 2) * 6
            lg.circle("fill", x, y, rr)
            for j = 0, 7 do local an = j * PI / 4; lg.rectangle("fill", x + cos(an) * rr - 4, y + sin(an) * rr - 4, 8, 8) end
        end
        local cols = {{0.9, 0.35, 0.4}, {0.35, 0.6, 1}, {1, 0.8, 0.3}, {0.4, 0.8, 0.45}}
        for k = 0, 13 do
            local c = cols[k % 4 + 1]
            lg.setColor(c[1] * 0.6, c[2] * 0.6, c[3] * 0.6)
            local x, y = r:random(0, 240), r:random(120, 176)
            lg.rectangle("fill", x, y, 14, 10); lg.rectangle("fill", x + 2, y - 2, 3, 2); lg.rectangle("fill", x + 9, y - 2, 3, 2)
        end
        lg.setColor(0.25, 0.15, 0.3); lg.rectangle("fill", 0, 178, 256, 22)
        lg.setColor(1, 0.85, 0.3, 0.7); for x = 0, 255, 12 do lg.rectangle("fill", x, 180, 6, 2) end
    elseif d == "luna" then
        for k = 1, 80 do lg.setColor(1, 1, 1, 0.3 + r:random() * 0.7); lg.rectangle("fill", r:random(0, 255), r:random(0, 160), 1, 1) end
        lg.setColor(0.3, 0.55, 0.95); lg.circle("fill", 60, 50, 22)
        lg.setColor(0.3, 0.8, 0.45); lg.circle("fill", 54, 44, 8); lg.circle("fill", 68, 58, 6)
        lg.setColor(1, 0.75, 0.4); lg.circle("fill", 190, 70, 12)
        lg.setColor(1, 0.9, 0.6); lg.setLineWidth(1); lg.ellipse("line", 190, 70, 22, 5)
        siluetas(170, 30, {0.3, 0.3, 0.38}, 6, true)
        lg.setColor(0.22, 0.22, 0.3); for k = 0, 5 do lg.ellipse("fill", k * 46 + 20, 185, 12, 3) end
    else -- fortaleza
        lg.setColor(0.2, 0.12, 0.28)
        for k = 0, 2 do
            local x, y, rr = k * 90 + 40, 60 + (k % 2) * 70, 26
            lg.circle("fill", x, y, rr)
            for j = 0, 7 do local an = j * PI / 4; lg.rectangle("fill", x + cos(an) * rr - 5, y + sin(an) * rr - 5, 10, 10) end
        end
        lg.setColor(0.1, 0.06, 0.14); for k = 0, 2 do lg.circle("fill", k * 90 + 40, 60 + (k % 2) * 70, 10) end
        lg.setColor(0.25, 0.18, 0.32); lg.rectangle("fill", 0, 110, 256, 5); lg.rectangle("fill", 120, 0, 6, 200)
        for k = 1, 30 do lg.setColor(1, 0.3, 0.3, r:random() * 0.6); lg.rectangle("fill", r:random(0, 255), r:random(0, 199), 1, 1) end
    end
    if ART.TEX then ART.TEX.fondo(tm) end   -- (texturas) neblina abajo y sombra arriba (da profundidad al fondo)
    lg.pop()
end

-- ------------------------------------------------------------------ crear todo una vez
function ART.crear(TEMAS)
    ART.img = love.image.newImageData(ART.AW, ART.AH)
    ART.px, ART.py, ART.fila = 1, 1, 0
    ART.cosas()
    -- for i = 0, 8 do ART.heroe(ARMAS[i].col, i) end (antes)
    for i = 0, NARMAS do ART.heroe(ARMAS[i].col, i) end
    ART.enemigos()
    ART.minis()
    ART.jefes()
    ART.final()
    ART.extra()
    for i, tm in ipairs(TEMAS) do ART.tiles(i, tm) end
    ART.atlas = lg.newImage(ART.img)
    ART.atlas:setFilter("nearest", "nearest")
    ART.lote = lg.newSpriteBatch(ART.atlas, 1200, "stream")
    ART.loteAnim = lg.newSpriteBatch(ART.atlas, 700, "stream")
    ART.usoAtlas = ART.py + ART.fila
end


-- =====================================================================
-- NIVELES: temas, enemigos y el constructor de mapas
-- =====================================================================
local TEMAS = {
    {estilo = "roca", pal = {{0.85, 0.45, 0.25}, {0.45, 0.2, 0.15}, {0.25, 0.1, 0.08}, {0.9, 0.75, 0.3}}, liq = {1, 0.45, 0.1},
     cielo = {{0.25, 0.05, 0.08}, {0.7, 0.25, 0.1}}, deco = "volcanes", mus = "nivelA", semilla = 11},
    {estilo = "metal", pal = {{0.55, 0.85, 0.9}, {0.2, 0.35, 0.5}, {0.1, 0.15, 0.25}, {1, 0.85, 0.25}}, liq = {0.4, 1, 0.6},
     cielo = {{0.02, 0.03, 0.12}, {0.12, 0.15, 0.35}}, deco = "torres", mus = "nivelB", semilla = 22},
    {estilo = "hielo", pal = {{0.92, 0.98, 1}, {0.5, 0.72, 0.92}, {0.28, 0.45, 0.7}, {0.75, 0.55, 0.35}}, liq = {0.3, 0.6, 1},
     cielo = {{0.4, 0.6, 0.85}, {0.85, 0.92, 1}}, deco = "picos", mus = "nivelC", semilla = 33},
    {estilo = "nube", pal = {{1, 1, 1}, {0.78, 0.84, 0.94}, {0.5, 0.55, 0.72}, {0.85, 0.7, 0.4}}, liq = {0.5, 0.7, 1},
     cielo = {{0.3, 0.55, 0.95}, {0.75, 0.88, 1}}, deco = "nubes", mus = "nivelB", semilla = 44},
    {estilo = "tierra", pal = {{0.7, 0.55, 0.35}, {0.45, 0.32, 0.2}, {0.28, 0.18, 0.1}, {0.75, 0.6, 0.3}}, liq = {0.5, 0.3, 0.15},
     cielo = {{0.08, 0.05, 0.04}, {0.22, 0.15, 0.1}}, deco = "cueva", mus = "nivelA", semilla = 55},
    {estilo = "circuito", pal = {{0.7, 0.6, 0.9}, {0.25, 0.2, 0.35}, {0.12, 0.1, 0.18}, {0.3, 1, 0.5}}, liq = {0.5, 1, 0.3},
     cielo = {{0.05, 0.04, 0.1}, {0.15, 0.1, 0.22}}, deco = "lab", mus = "nivelC", semilla = 66},
    {estilo = "madera", pal = {{0.75, 0.45, 0.3}, {0.45, 0.22, 0.15}, {0.25, 0.1, 0.08}, {0.95, 0.8, 0.4}}, liq = {0.6, 0.2, 0.8},
     cielo = {{0.05, 0.02, 0.12}, {0.3, 0.12, 0.35}}, deco = "pagoda", mus = "nivelA", semilla = 77},
    {estilo = "coral", pal = {{1, 0.6, 0.55}, {0.55, 0.35, 0.5}, {0.3, 0.15, 0.3}, {0.4, 0.9, 0.8}}, liq = {0.2, 0.4, 0.9},
     cielo = {{0.05, 0.25, 0.45}, {0.02, 0.08, 0.2}}, deco = "arrecife", mus = "nivelB", semilla = 88},
    {estilo = "ladrillo", pal = {{0.6, 0.5, 0.75}, {0.32, 0.25, 0.42}, {0.17, 0.12, 0.24}, {1, 0.75, 0.25}}, liq = {0.9, 0.2, 0.4},
     cielo = {{0.05, 0.02, 0.08}, {0.2, 0.06, 0.15}}, deco = "fortaleza", mus = "fortaleza", semilla = 99},
    {estilo = "metal", pal = {{0.7, 0.55, 0.8}, {0.3, 0.2, 0.38}, {0.15, 0.08, 0.2}, {1, 0.75, 0.25}}, liq = {0.9, 0.2, 0.4},
     cielo = {{0.08, 0.02, 0.06}, {0.25, 0.05, 0.12}}, deco = "fortaleza", mus = "fortaleza", semilla = 101},
    {estilo = "ladrillo", pal = {{0.8, 0.45, 0.5}, {0.42, 0.18, 0.25}, {0.22, 0.08, 0.12}, {1, 0.8, 0.3}}, liq = {0.9, 0.2, 0.4},
     cielo = {{0.1, 0.0, 0.05}, {0.35, 0.05, 0.1}}, deco = "fortaleza", mus = "fortaleza", semilla = 103},
    -- MUNDO ESTELAR
    {estilo = "hoja", pal = {{0.55, 0.9, 0.4}, {0.22, 0.42, 0.28}, {0.08, 0.2, 0.12}, {0.95, 0.75, 0.3}}, liq = {0.35, 0.8, 0.3},
     cielo = {{0.02, 0.12, 0.08}, {0.15, 0.4, 0.25}}, deco = "selva", mus = "nivelA", semilla = 121},
    {estilo = "arena", pal = {{1, 0.9, 0.6}, {0.85, 0.62, 0.32}, {0.55, 0.36, 0.15}, {0.45, 0.8, 0.4}}, liq = {0.95, 0.55, 0.15},
     cielo = {{0.3, 0.55, 0.95}, {1, 0.8, 0.5}}, deco = "desierto", mus = "nivelB", semilla = 131},
    {estilo = "juguete", pal = {{1, 0.85, 0.3}, {0.85, 0.3, 0.35}, {0.45, 0.12, 0.2}, {0.3, 0.6, 1}}, liq = {0.9, 0.3, 0.8},
     cielo = {{0.25, 0.15, 0.4}, {0.9, 0.55, 0.7}}, deco = "fabrica", mus = "nivelC", semilla = 141},
    {estilo = "luna", pal = {{0.88, 0.9, 0.95}, {0.5, 0.52, 0.6}, {0.25, 0.26, 0.34}, {0.4, 0.9, 1}}, liq = {0.4, 1, 0.9},
     cielo = {{0.0, 0.0, 0.03}, {0.06, 0.04, 0.16}}, deco = "luna", mus = "fortaleza", semilla = 151, lunar = true},
}
local NOMBRE_NIVEL = {"VOLCAN ROJO", "PLANTA VOLTIO", "GLACIAR AZUL", "TORRES DEL CIELO", "MINA PROFUNDA", "LABORATORIO X",
    "CASTILLO NOCHE", "ARRECIFE HONDO", "FORTALEZA 1", "FORTALEZA 2", "FORTALEZA 3",
    "SELVA METALICA", "DESIERTO SOLAR", "FABRICA DE JUGUETES", "ESTACION LUNAR"}

-- enemigos comunes: comp = como se mueven
local ENE = {
    brasa      = {comp = "camina", hp = 3, dano = 3, w = 14, h = 10, vel = 24},
    bolaLava   = {comp = "brinca", hp = 2, dano = 3, w = 10, h = 10},
    horno      = {comp = "lanza", hp = 5, dano = 3, w = 14, h = 14, periodo = 2.4},
    medusa     = {comp = "vuela", hp = 2, dano = 2, w = 12, h = 12, vel = 22},
    bobina     = {comp = "torreta", hp = 4, dano = 3, w = 10, h = 14, periodo = 2.2},
    anguila    = {comp = "rueda", hp = 2, dano = 3, w = 14, h = 8, vel = 55},
    pingu      = {comp = "rueda", hp = 3, dano = 3, w = 12, h = 12, vel = 65},
    carambano  = {comp = "cae", hp = 1, dano = 4, w = 8, h = 12, rompe = true},
    copo       = {comp = "vuela", hp = 2, dano = 2, w = 10, h = 10, vel = 28},
    gaviota    = {comp = "picada", hp = 2, dano = 3, w = 14, h = 10},
    helice     = {comp = "vuela", hp = 2, dano = 2, w = 12, h = 12, vel = 30},
    nubecita   = {comp = "bombardea", hp = 3, dano = 2, w = 14, h = 10, periodo = 1.8},
    escarabajo = {comp = "camina", hp = 4, dano = 3, w = 14, h = 10, vel = 20},
    roca       = {comp = "cae", hp = 3, dano = 4, w = 10, h = 10, rompe = true},
    taladrin   = {comp = "salta", hp = 3, dano = 3, w = 10, h = 12},
    aranita    = {comp = "cae", hp = 2, dano = 2, w = 10, h = 8, luego = "camina", vel = 35},
    camara     = {comp = "torreta", hp = 3, dano = 3, w = 12, h = 12, periodo = 1.9, flota = true},
    dron       = {comp = "picada", hp = 2, dano = 3, w = 12, h = 8},
    ninja      = {comp = "salta", hp = 3, dano = 3, w = 12, h = 14, lanza = true},
    farol      = {comp = "vuela", hp = 2, dano = 2, w = 10, h = 12, vel = 20},
    tambor     = {comp = "torreta", hp = 5, dano = 3, w = 14, h = 12, periodo = 2.5, tres = true},
    pez        = {comp = "vuela", hp = 2, dano = 2, w = 14, h = 10, vel = 32},
    cangrejo   = {comp = "camina", hp = 3, dano = 3, w = 14, h = 10, vel = 30},
    erizo      = {comp = "rueda", hp = 4, dano = 4, w = 10, h = 10, vel = 38},
    tuerca     = {comp = "camina", hp = 4, dano = 3, w = 12, h = 12, vel = 30},
    guardia    = {comp = "torreta", hp = 6, dano = 4, w = 12, h = 14, periodo = 1.7, tres = true},
    dronT      = {comp = "picada", hp = 3, dano = 3, w = 12, h = 10},
    -- MUNDO ESTELAR (porEstado: el dibujo cambia segun lo que hace)
    escudero   = {comp = "escudo", hp = 4, dano = 3, w = 12, h = 14, vel = 20, escudo = true, porEstado = true},
    cactus     = {comp = "radial", hp = 4, dano = 3, w = 10, h = 14, periodo = 2.6, porEstado = true},
    gusano     = {comp = "acecha", hp = 3, dano = 3, w = 14, h = 10},
    mono       = {comp = "bumeran", hp = 3, dano = 2, w = 14, h = 12},
    ovni       = {comp = "ovni", hp = 2, dano = 3, w = 14, h = 8},
    aplasta    = {comp = "aplasta", hp = 6, dano = 4, w = 14, h = 14, porEstado = true},
}
local MINIS = {
    cangrejoM = {nombre = "CANGREJO MAGMA", hp = 16, w = 28, h = 18, mov = "salta", ataque = "arco"},
    anguilaM  = {nombre = "ANGUILA VOLTIO", hp = 16, w = 22, h = 26, mov = "asoma", ataque = "apuntado"},
    osoM      = {nombre = "OSO POLAR MECA", hp = 18, w = 26, h = 22, mov = "carga", ataque = "hielo"},
    globoM    = {nombre = "GLOBO NUBE",     hp = 14, w = 22, h = 26, mov = "flota", ataque = "bomba"},
    gusanoM   = {nombre = "GUSANO DE ROCA", hp = 16, w = 20, h = 28, mov = "asoma", ataque = "arco"},
    ojoM      = {nombre = "OJO VIGIA",      hp = 16, w = 24, h = 24, mov = "flota", ataque = "laser"},
    farolM    = {nombre = "GRAN FAROL",     hp = 16, w = 22, h = 26, mov = "flota", ataque = "abanico"},
    pezM      = {nombre = "PEZ GLOBO MECA", hp = 16, w = 22, h = 22, mov = "salta", ataque = "abanico"},
    tanqueM   = {nombre = "TANQUE TUERCA",  hp = 20, w = 30, h = 20, mov = "carga", ataque = "apuntado"},
}

-- ------------------------------------------------------------------ recetas de los niveles
-- s=suelo u=subir d=bajar hoyo pin(pinchos) lava plat(plataformas) movil(plataforma que se mueve)
-- lift(elevador) apar(bloques que aparecen) esc(escalera) tunel(deslizar) banda(banda) hielo rompe
-- e=enemigo i=objeto cp=punto de control mini=mini jefe jefe=cuarto del jefe
-- geiser barrera laserH sierra viento agua: peligros y zonas de cada tema
local RECETAS = {
    { -- 1 VOLCAN ROJO
        {"s", 12}, {"e", "brasa", -4}, {"i", "tornillo", -8},
        {"u", 2}, {"s", 7}, {"e", "horno", -2},
        {"lava", 3, "bolaLava"}, {"s", 6}, {"e", "brasa", -2},
        {"esc", 5}, {"s", 9}, {"e", "horno", -2}, {"i", "tornilloG", -6},
        {"d", 5}, {"s", 5}, {"geiser", -3}, {"s", 5}, {"geiser", -3}, {"s", 3},
        {"banda", 10, 1}, {"e", "brasa", -4},
        {"lava", 2}, {"s", 4},
        {"plat", 3, 0}, {"s", 5}, {"cp"}, {"s", 3},
        {"mini", "cangrejoM"},
        {"s", 3}, {"cp"},
        {"movil", 9}, {"s", 5}, {"e", "horno", -2}, {"i", "armaC", -4},
        {"apar", 4}, {"s", 5}, {"i", "vidaG", -3},
        {"u", 3}, {"s", 4}, {"lava", 3, "bolaLava"}, {"s", 4}, {"i", "engrane", -2, 4},
        {"tunel", 5}, {"s", 5},
        {"pin", 3}, {"s", 6}, {"e", "brasa", -3},
        {"banda", 8, -1}, {"geiser", -4},
        {"s", 4}, {"cp"}, {"s", 3},
        {"jefe", "jefe", 1},
    },
    { -- 2 PLANTA VOLTIO
        {"s", 12}, {"e", "medusa", -3, 3},
        {"banda", 8, 1}, {"e", "bobina", -2},
        {"hoyo", 3}, {"s", 6}, {"barrera", -3}, {"s", 4},
        {"lift", 6}, {"s", 8}, {"e", "anguila", -2}, {"i", "tornilloG", -6},
        {"barrera", -4}, {"s", 4}, {"pin", 3}, {"s", 5}, {"e", "bobina", -2},
        {"d", 6}, {"s", 4}, {"apar", 4}, {"s", 4}, {"e", "medusa", -2, 3},
        {"banda", 10, -1}, {"barrera", -5}, {"s", 4}, {"cp"}, {"s", 3},
        {"mini", "anguilaM"},
        {"s", 3}, {"cp"},
        {"esc", 6}, {"s", 6}, {"e", "anguila", -2}, {"i", "vidaG", -4},
        {"movil", 9}, {"s", 4}, {"e", "bobina", -2},
        {"d", 3}, {"s", 4}, {"barrera", -2}, {"s", 4}, {"i", "engrane", -2, 4}, {"barrera", -4},
        {"pin", 3}, {"s", 4}, {"tunel", 6}, {"s", 4}, {"e", "medusa", -2, 3},
        {"banda", 8, 1}, {"e", "anguila", -3},
        {"s", 4}, {"cp"}, {"s", 3},
        {"jefe", "jefe", 2},
    },
    { -- 3 GLACIAR AZUL
        {"hielo", 12}, {"e", "pingu", -2}, {"i", "tornillo", -8},
        {"u", 2}, {"hielo", 8}, {"e", "carambano", -3}, {"e", "carambano", -6},
        {"hoyo", 3}, {"hielo", 6}, {"e", "copo", -2, 3},
        {"esc", 5}, {"s", 6}, {"e", "pingu", -1},
        {"plat", 3, 1}, {"hielo", 5}, {"e", "carambano", -2},
        {"d", 5}, {"banda", 8, 1}, {"e", "copo", -3, 4},
        {"hielo", 6}, {"pin", 2}, {"hielo", 4}, {"cp"}, {"s", 3},
        {"mini", "osoM"},
        {"s", 3}, {"cp"},
        {"lift", 7}, {"hielo", 6}, {"e", "pingu", -2}, {"i", "vidaG", -5},
        {"apar", 4}, {"hielo", 6}, {"e", "carambano", -3}, {"i", "engrane", -5, 4},
        {"d", 4}, {"s", 4}, {"pin", 3}, {"hielo", 6}, {"e", "copo", -2, 3},
        {"movil", 8}, {"s", 4},
        {"tunel", 5}, {"s", 4}, {"banda", 6, -1}, {"e", "pingu", -1},
        {"s", 4}, {"cp"}, {"s", 3},
        {"jefe", "jefe", 3},
    },
    { -- 4 TORRES DEL CIELO
        {"s", 10}, {"e", "helice", -2, 3},
        {"viento", 30, -18}, {"s", 6}, {"hoyo", 3}, {"s", 5}, {"e", "gaviota", -2, 6}, {"hoyo", 3}, {"s", 6}, {"e", "nubecita", -3, 7},
        {"plat", 3, 2}, {"s", 5}, {"i", "tornilloG", -3},
        {"esc", 6}, {"s", 6}, {"e", "helice", -2, 3},
        {"movil", 10}, {"s", 4}, {"e", "gaviota", -2, 6},
        {"banda", 8, 1}, {"cp"}, {"s", 3},
        {"mini", "globoM"},
        {"s", 3}, {"cp"},
        {"viento", 34, 20}, {"plat", 4, 0}, {"s", 5}, {"e", "nubecita", -3, 7}, {"i", "engrane", -3, 5},
        {"apar", 5}, {"s", 4}, {"i", "vidaG", -3},
        {"d", 4}, {"s", 4}, {"pin", 3}, {"s", 4}, {"e", "helice", -2, 3},
        {"lift", 5}, {"s", 5}, {"movil", 8}, {"s", 4}, {"e", "gaviota", -2, 6},
        {"banda", 6, -1}, {"s", 4}, {"cp"}, {"s", 3},
        {"jefe", "jefe", 4},
    },
    { -- 5 MINA PROFUNDA
        {"s", 10}, {"e", "escarabajo", -3}, {"e", "roca", -6},
        {"tunel", 5}, {"s", 4}, {"rompe", 3}, {"s", 5}, {"e", "taladrin", -2},
        {"esc", 6}, {"s", 6}, {"e", "roca", -2}, {"e", "roca", -5}, {"i", "tornilloG", -4},
        {"banda", 10, -1}, {"e", "escarabajo", -3},
        {"d", 6}, {"s", 4}, {"pin", 3}, {"s", 5}, {"e", "taladrin", -2},
        {"movil", 8}, {"s", 4}, {"cp"}, {"s", 3},
        {"mini", "gusanoM"},
        {"s", 3}, {"cp"},
        {"rompe", 2}, {"s", 4}, {"apar", 4}, {"s", 4}, {"e", "escarabajo", -2},
        {"lift", 6}, {"s", 6}, {"e", "roca", -3}, {"i", "vidaG", -5},
        {"tunel", 6}, {"s", 4}, {"i", "engrane", -2, 4},
        {"d", 3}, {"banda", 8, 1}, {"e", "taladrin", -3}, {"pin", 2}, {"s", 4},
        {"s", 4}, {"cp"}, {"s", 3},
        {"jefe", "jefe", 5},
    },
    { -- 6 LABORATORIO X
        {"s", 10}, {"e", "camara", -3, 6}, {"e", "aranita", -6},
        {"banda", 8, 1}, {"laserH", -6, 1, 6}, {"s", 4},
        {"apar", 4}, {"s", 5}, {"e", "dron", -2, 5},
        {"esc", 5}, {"s", 8}, {"laserH", -7, 1, 5}, {"e", "aranita", -2}, {"i", "tornilloG", -6},
        {"pin", 3}, {"s", 4}, {"e", "camara", -2, 6},
        {"d", 5}, {"banda", 8, -1}, {"e", "dron", -3, 5}, {"s", 4}, {"cp"}, {"s", 3},
        {"mini", "ojoM"},
        {"s", 3}, {"cp"},
        {"movil", 9}, {"s", 4}, {"laserH", -4, 0, 4}, {"s", 4}, {"e", "aranita", -2},
        {"lift", 6}, {"s", 6}, {"e", "camara", -2, 6}, {"i", "vidaG", -5},
        {"apar", 4}, {"s", 5}, {"i", "engrane", -3, 4},
        {"tunel", 5}, {"s", 4}, {"e", "dron", -2, 5},
        {"d", 4}, {"s", 4}, {"laserH", -4, 1, 4}, {"pin", 3}, {"s", 4},
        {"s", 4}, {"cp"}, {"s", 3},
        {"jefe", "jefe", 6},
    },
    { -- 7 CASTILLO NOCHE
        {"s", 12}, {"e", "ninja", -3}, {"e", "farol", -8, 4},
        {"sierra", 8}, {"s", 4}, {"e", "tambor", -2},
        {"apar", 5}, {"s", 5}, {"e", "farol", -2, 4},
        {"esc", 5}, {"s", 8}, {"sierra", 6}, {"e", "ninja", -2}, {"i", "tornilloG", -7},
        {"pin", 3}, {"s", 4}, {"banda", 8, -1}, {"e", "tambor", -1},
        {"d", 5}, {"s", 4}, {"cp"}, {"s", 3},
        {"mini", "farolM"},
        {"s", 3}, {"cp"},
        {"apar", 4}, {"s", 4}, {"e", "ninja", -2},
        {"movil", 9}, {"s", 5}, {"i", "vidaG", -3},
        {"lift", 6}, {"s", 8}, {"sierra", 7}, {"e", "farol", -3, 4}, {"i", "engrane", -4, 4},
        {"tunel", 5}, {"s", 4}, {"banda", 6, 1}, {"e", "tambor", -2},
        {"d", 4}, {"s", 4}, {"pin", 3}, {"s", 4}, {"e", "ninja", -2},
        {"s", 4}, {"cp"}, {"s", 3},
        {"jefe", "jefe", 7},
    },
    { -- 8 ARRECIFE HONDO
        {"s", 10}, {"e", "cangrejo", -3},
        {"agua", 60, 9}, {"s", 6}, {"e", "pez", -2, 4}, {"pin", 3}, {"s", 5}, {"e", "erizo", -2},
        {"u", 3}, {"s", 6}, {"hoyo", 4}, {"s", 6}, {"e", "pez", -2, 5}, {"i", "tornilloG", -4},
        {"banda", 8, -1}, {"e", "cangrejo", -2}, {"pin", 2}, {"s", 5},
        {"esc", 5}, {"s", 4}, {"cp"}, {"s", 3},
        {"mini", "pezM"},
        {"s", 3}, {"cp"},
        {"plat", 3, 0}, {"s", 5}, {"e", "erizo", -2},
        {"d", 5}, {"agua", 50, 8}, {"s", 6}, {"e", "pez", -2, 4}, {"apar", 4}, {"s", 5}, {"i", "engrane", -2, 6},
        {"movil", 9}, {"s", 5}, {"e", "cangrejo", -2}, {"i", "vidaG", -4},
        {"banda", 8, 1}, {"pin", 3}, {"s", 4}, {"e", "pez", -2, 5},
        {"s", 4}, {"cp"}, {"s", 3},
        {"jefe", "jefe", 8},
    },
    { -- 9 FORTALEZA 1
        {"s", 10}, {"e", "tuerca", -3},
        {"banda", 8, 1}, {"e", "guardia", -2}, {"geiser", -5},
        {"apar", 4}, {"s", 5}, {"e", "dronT", -2, 5},
        {"esc", 6}, {"s", 6}, {"barrera", -3}, {"s", 4}, {"e", "tuerca", -2},
        {"movil", 9}, {"s", 4}, {"laserH", -4, 1, 4}, {"s", 4}, {"i", "tornilloG", -3},
        {"d", 6}, {"hielo", 8}, {"e", "pingu", -2}, {"pin", 3}, {"s", 4}, {"cp"}, {"s", 3},
        {"mini", "tanqueM"},
        {"s", 3}, {"cp"},
        {"lift", 6}, {"s", 5}, {"sierra", 5}, {"e", "guardia", -1},
        {"tunel", 5}, {"s", 4}, {"e", "dronT", -2, 5}, {"i", "vidaG", -3},
        {"apar", 5}, {"s", 5}, {"i", "engrane", -3, 4},
        {"d", 4}, {"banda", 8, -1}, {"e", "tuerca", -3}, {"lava", 3}, {"s", 4},
        {"s", 4}, {"cp"}, {"s", 3},
        {"jefe", "jefe", 9},
    },
    { -- 10 FORTALEZA 2 (los 8 jefes otra vez)
        {"s", 10}, {"e", "guardia", -2},
        {"movil", 9}, {"s", 5}, {"e", "dronT", -2, 5},
        {"esc", 5}, {"s", 6}, {"barrera", -3}, {"s", 4}, {"e", "tuerca", -2},
        {"apar", 4}, {"s", 5}, {"i", "engrane", -2, 4},
        {"d", 5}, {"banda", 8, 1}, {"e", "guardia", -1}, {"pin", 3}, {"s", 4},
        {"lift", 5}, {"s", 5}, {"i", "vidaG", -3}, {"cp"}, {"s", 3},
        {"jefe", "rush"},
    },
    { -- 11 FORTALEZA 3 (jefe final)
        {"s", 10}, {"e", "tuerca", -3},
        {"esc", 6}, {"s", 6}, {"e", "dronT", -2, 5},
        {"apar", 4}, {"s", 5}, {"e", "guardia", -2},
        {"movil", 8}, {"s", 4}, {"i", "engrane", -2, 4},
        {"d", 6}, {"s", 4}, {"sierra", 4}, {"pin", 3}, {"s", 5},
        {"banda", 8, -1}, {"e", "tuerca", -2}, {"i", "vidaG", -3}, {"cp"}, {"s", 3},
        {"jefe", "final"},
    },
    { -- 12 SELVA METALICA
        {"s", 12}, {"e", "mono", -3, 4}, {"i", "tornillo", -8},
        {"u", 2}, {"s", 8}, {"e", "escudero", -3},
        {"hoyo", 3}, {"s", 6}, {"e", "aplasta", -3, 4},
        {"esc", 5}, {"s", 8}, {"e", "mono", -2, 3}, {"i", "tornilloG", -6},
        {"plat", 3, 1}, {"s", 5}, {"e", "escudero", -2},
        {"d", 5}, {"s", 4}, {"pin", 3}, {"s", 5}, {"e", "aplasta", -3, 4},
        {"banda", 8, 1}, {"s", 4}, {"cp"}, {"s", 3},
        {"mini", "globoM"},
        {"s", 3}, {"cp"},
        {"movil", 9}, {"s", 5}, {"e", "mono", -2, 3}, {"i", "vidaG", -4},
        {"apar", 4}, {"s", 5}, {"e", "escudero", -2}, {"i", "engrane", -3, 4},
        {"lift", 6}, {"s", 6}, {"e", "aplasta", -3, 4},
        {"tunel", 5}, {"s", 4},
        {"d", 4}, {"s", 4}, {"pin", 2}, {"s", 5}, {"e", "mono", -2, 3},
        {"s", 4}, {"cp"}, {"s", 3},
        {"jefe", "jefe", 13},
    },
    { -- 13 DESIERTO SOLAR
        {"s", 12}, {"e", "cactus", -4}, {"e", "gusano", -9},
        {"hoyo", 3}, {"s", 8}, {"e", "ovni", -3, 5},
        {"u", 3}, {"s", 8}, {"e", "gusano", -4}, {"i", "tornilloG", -7},
        {"viento", 30, -16}, {"s", 6}, {"hoyo", 3}, {"s", 6}, {"e", "cactus", -2}, {"hoyo", 3}, {"s", 6},
        {"lava", 3}, {"s", 6}, {"e", "escarabajo", -3},
        {"esc", 5}, {"s", 6}, {"e", "ovni", -2, 4},
        {"s", 4}, {"cp"}, {"s", 3},
        {"mini", "gusanoM"},
        {"s", 3}, {"cp"},
        {"s", 6}, {"geiser", -3}, {"s", 4}, {"e", "cactus", -2},
        {"plat", 3, 0}, {"s", 5}, {"e", "gusano", -3}, {"i", "vidaG", -4},
        {"d", 5}, {"s", 6}, {"e", "ovni", -2, 5}, {"i", "engrane", -3, 4},
        {"movil", 9}, {"s", 5}, {"e", "cactus", -2},
        {"apar", 4}, {"s", 5}, {"e", "gusano", -3},
        {"s", 4}, {"cp"}, {"s", 3},
        {"jefe", "jefe", 14},
    },
    { -- 14 FABRICA DE JUGUETES
        {"s", 10}, {"e", "escudero", -3},
        {"banda", 8, 1}, {"e", "aplasta", -4, 4},
        {"apar", 4}, {"s", 5}, {"e", "ovni", -2, 4},
        {"sierra", 8}, {"s", 4}, {"e", "escudero", -2}, {"i", "tornilloG", -4},
        {"esc", 6}, {"s", 6}, {"laserH", -5, 1, 4}, {"s", 4}, {"e", "mono", -2, 3},
        {"banda", 10, -1}, {"e", "aplasta", -5, 4},
        {"d", 6}, {"s", 4}, {"pin", 3}, {"s", 4}, {"cp"}, {"s", 3},
        {"mini", "tanqueM"},
        {"s", 3}, {"cp"},
        {"lift", 6}, {"s", 6}, {"e", "escudero", -2}, {"i", "vidaG", -4},
        {"rompe", 3}, {"s", 5}, {"e", "ovni", -2, 4}, {"i", "engrane", -2, 4},
        {"movil", 9}, {"s", 4}, {"e", "aplasta", -2, 4},
        {"tunel", 5}, {"s", 4}, {"sierra", 6}, {"e", "mono", -3, 3},
        {"d", 4}, {"banda", 6, 1}, {"s", 4}, {"cp"}, {"s", 3},
        {"jefe", "jefe", 15},
    },
    { -- 15 ESTACION LUNAR (poca gravedad: saltas mas alto)
        {"s", 12}, {"e", "ovni", -4, 5},
        {"hoyo", 4}, {"s", 6}, {"e", "aplasta", -3, 5},
        {"u", 3}, {"s", 6}, {"hoyo", 4}, {"s", 6}, {"e", "mono", -2, 4}, {"i", "tornilloG", -4, 5},
        {"plat", 4, 2}, {"s", 5}, {"e", "escudero", -2},
        {"apar", 5}, {"s", 5}, {"e", "ovni", -2, 5},
        {"d", 5}, {"s", 4}, {"pin", 3}, {"s", 3}, {"pin", 3}, {"s", 5}, {"e", "dronT", -2, 5},
        {"s", 4}, {"cp"}, {"s", 3},
        {"mini", "ojoM"},
        {"s", 3}, {"cp"},
        {"movil", 10}, {"s", 5}, {"e", "aplasta", -2, 5}, {"i", "vidaG", -4},
        {"lift", 6}, {"s", 6}, {"e", "ovni", -2, 5}, {"i", "engrane", -3, 6},
        {"hoyo", 4}, {"s", 5}, {"e", "escudero", -2},
        {"s", 6}, {"laserH", -5, 1, 4},
        {"d", 4}, {"s", 4}, {"e", "mono", -2, 4},
        {"s", 4}, {"cp"}, {"s", 3},
        {"jefe", "jefe", 16},
    },
}

-- ------------------------------------------------------------------ constructor
local TL = {VACIO = 0, SOL = 1, PIN = 2, ESC = 3, PLAT = 4, BIZ = 5, BDE = 6, LIQ = 7, HIE = 8, ROM = 9, APA = 10, PUE = 11}
local SOLIDO = {[1] = true, [2] = true, [5] = true, [6] = true, [7] = true, [8] = true, [9] = true}
local B = {}
function N.nuevaCol()
    local col = {}
    for r = 1, FILAS do col[r] = 0 end
    N.t[#N.t + 1] = col
    return col
end
function N.suelo(col, h, top)
    for r = h, FILAS do col[r] = 1 end
    if top then col[h] = top end
end
function N.error(txt) N.errores[#N.errores + 1] = "col " .. #N.t .. ": " .. txt end
-- fila de la superficie del bloque de abajo (nil si es hoyo)
function N.superficie(c)
    local col = N.t[c]
    if not col or not SOLIDO[col[FILAS]] then return nil end
    local r = FILAS
    while r > 1 and SOLIDO[col[r - 1]] do r = r - 1 end
    return r
end
local OP = {}
function OP.s(o) for i = 1, o[2] do N.suelo(N.nuevaCol(), B.h, o[3]) end end
function OP.hielo(o) for i = 1, o[2] do N.suelo(N.nuevaCol(), B.h, TL.HIE) end end
function OP.banda(o) for i = 1, o[2] do N.suelo(N.nuevaCol(), B.h, (o[3] < 0) and TL.BIZ or TL.BDE) end end
function OP.u(o) if o[2] > 3 then N.error("subida de " .. o[2]) end; B.h = B.h - o[2] end
function OP.d(o) B.h = min(22, B.h + o[2]) end
function OP.hoyo(o)
    if o[2] > 4 then N.error("hoyo de " .. o[2]) end
    for i = 1, o[2] do N.nuevaCol() end
end
local function peligroSuelo(o, tile)
    if o[2] > 3 then N.error("pinchos/lava de " .. o[2]) end
    local c0 = #N.t + 1
    for i = 1, o[2] do local col = N.nuevaCol(); N.suelo(col, B.h); col[B.h] = tile end
    if o[3] then N.spawns[#N.spawns + 1] = {id = o[3], c = c0 + floor(o[2] / 2), dy = 0} end
end
function OP.pin(o) peligroSuelo(o, TL.PIN) end
function OP.lava(o) peligroSuelo(o, TL.LIQ) end
function OP.plat(o)
    local fila = B.h - (o[3] or 0)
    for i = 1, o[2] do
        N.nuevaCol(); N.nuevaCol()
        for k = 1, 3 do N.nuevaCol()[fila] = TL.PLAT end
    end
    N.nuevaCol(); N.nuevaCol()
end
function OP.movil(o)
    local c0 = #N.t + 1
    for i = 1, o[2] do N.nuevaCol() end
    local y = (B.h - 1) * T
    N.plats[#N.plats + 1] = {x0 = (c0 - 1) * T, x1 = (c0 - 1 + o[2] - 3) * T, y0 = y, y1 = y, w = 24, h = 6, vel = 30}
end
function OP.lift(o)
    local k = o[2]
    if B.h - k < 5 then N.error("elevador muy alto") end
    local c0 = #N.t + 1
    for i = 1, 3 do N.suelo(N.nuevaCol(), B.h) end
    N.plats[#N.plats + 1] = {x0 = (c0 - 1) * T, x1 = (c0 - 1) * T, y0 = (B.h - 1) * T - 6, y1 = (B.h - k - 1) * T, w = 24, h = 6, vel = 30}
    B.h = B.h - k
end
function OP.apar(o)
    local n = o[2]
    local c0 = #N.t + 1
    for i = 1, n * 3 + 1 do N.nuevaCol() end
    local periodo = 3.0
    for i = 1, n do
        local c = c0 + 1 + (i - 1) * 3
        local r = B.h - ((i % 2 == 0) and 1 or 0)
        N.bloques[#N.bloques + 1] = {c = c, r = r, fase = ((i - 1) * 0.9) % periodo, periodo = periodo, on = false}
    end
end
function OP.esc(o)
    local k = o[2]
    if B.h - k < 5 then N.error("escalera muy alta") end
    local col = N.nuevaCol(); N.suelo(col, B.h)
    for r = B.h - k, B.h - 1 do col[r] = TL.ESC end
    B.h = B.h - k
end
function OP.tunel(o)
    for i = 1, o[2] do
        local col = N.nuevaCol(); N.suelo(col, B.h)
        for r = 1, B.h - 2 do col[r] = TL.SOL end
    end
end
function OP.rompe(o)
    if o[2] > 3 then N.error("muro rompible de " .. o[2]) end
    for i = 1, 2 do
        local col = N.nuevaCol(); N.suelo(col, B.h)
        for r = B.h - o[2], B.h - 1 do col[r] = TL.ROM end
    end
end
function OP.e(o) N.spawns[#N.spawns + 1] = {id = o[2], c = #N.t + (o[3] or -2), dy = o[4] or 0} end
function OP.i(o) N.itemsFijos[#N.itemsFijos + 1] = {id = o[2], c = #N.t + (o[3] or -2), dy = o[4] or 0} end
function OP.cp() N.checks[#N.checks + 1] = {c = #N.t - 1} end
function OP.geiser(o) N.peligros[#N.peligros + 1] = {tipo = "geiser", c = #N.t + (o[2] or -2)} end
function OP.barrera(o) N.peligros[#N.peligros + 1] = {tipo = "barrera", c = #N.t + (o[2] or -2)} end
function OP.laserH(o) N.peligros[#N.peligros + 1] = {tipo = "laserH", c = #N.t + (o[2] or -4), dy = o[3] or 1, largo = o[4] or 4} end
function OP.sierra(o)
    local c0 = #N.t + 1
    for i = 1, o[2] do N.suelo(N.nuevaCol(), B.h) end
    N.peligros[#N.peligros + 1] = {tipo = "sierra", c = c0, largo = o[2]}
end
function OP.viento(o) N.zonas[#N.zonas + 1] = {tipo = "viento", x0 = #N.t * T, x1 = (#N.t + o[2]) * T, f = o[3]} end
function OP.agua(o) N.zonas[#N.zonas + 1] = {tipo = "agua", x0 = #N.t * T, x1 = (#N.t + o[2]) * T, y = (o[3] - 1) * T} end
function OP.mini(o)
    local c0 = #N.t + 1
    for i = 1, 25 do N.suelo(N.nuevaCol(), B.h) end
    N.arenas[#N.arenas + 1] = {c0 = c0, id = o[2], x = (c0 - 1) * T, hecho = false}
end
function OP.jefe(o)
    local function colPuerta()
        local col = N.nuevaCol(); N.suelo(col, B.h)
        for r = 1, B.h - 4 do col[r] = TL.SOL end
        for r = B.h - 3, B.h - 1 do col[r] = TL.PUE end
        return #N.t
    end
    local p1 = colPuerta()
    for i = 1, 23 do local col = N.nuevaCol(); N.suelo(col, B.h); col[1] = TL.SOL; col[2] = TL.SOL end
    local p2 = colPuerta()
    for i = 1, 23 do local col = N.nuevaCol(); N.suelo(col, B.h); col[1] = TL.SOL; col[2] = TL.SOL end
    local col = N.nuevaCol(); for r = 1, FILAS do col[r] = TL.SOL end
    N.puertas = {{c = p1, r0 = B.h - 3, r1 = B.h - 1, estado = "cerrada", abierta = 0},
                 {c = p2, r0 = B.h - 3, r1 = B.h - 1, estado = "cerrada", abierta = 0}}
    N.cuarto = {x = (p2 - 1) * T, suelo = B.h, tipo = o[2] or "jefe", id = o[3]}
    N.pasillo = {x = (p1 - 1) * T}
    N.camMaxBase = p1 * T - W
end

function N.construir(nivel)
    N.nivel = nivel
    N.tema = TEMAS[nivel]
    N.temaI = nivel
    N.t, N.spawns, N.itemsFijos, N.checks, N.peligros, N.plats, N.bloques, N.zonas, N.arenas, N.errores = {}, {}, {}, {}, {}, {}, {}, {}, {}, {}
    N.puertas, N.cuarto, N.camMaxBase, N.pasillo = {}, nil, nil, nil
    B.h = 21
    for _, o in ipairs(RECETAS[nivel]) do
        local f = OP[o[1]]
        if f then f(o) else N.error("op desconocida " .. tostring(o[1])) end
    end
    N.ancho = #N.t
    N.largo = N.ancho * T
    if not N.camMaxBase then N.camMaxBase = N.largo - W end
end

function N.tile(c, r)
    if c < 1 or c > N.ancho then return TL.SOL end
    if r < 1 then return TL.VACIO end
    if r > FILAS then return TL.VACIO end
    return N.t[c][r]
end
-- solido para chocar (bloques que aparecen y puertas segun su estado)
function N.solido(c, r)
    local t = N.tile(c, r)
    if SOLIDO[t] then return true end
    if t == TL.APA then return N.bloqueOn(c, r) end
    if t == TL.PUE then return N.puertaCerrada(c) end
    return false
end
function N.bloqueOn(c, r)
    local m = N.mapaBloques[c * 100 + r]
    return m and m.on or false
end
function N.puertaCerrada(c)
    for _, p in ipairs(N.puertas) do if p.c == c then return p.estado ~= "abierta" end end
    return true
end
function N.enPx(x, y) return N.tile(floor(x / T) + 1, floor(y / T) + 1) end
function N.zona(tipo, x, y)
    for _, z in ipairs(N.zonas) do
        if z.tipo == tipo and x >= z.x0 and x < z.x1 and (not z.y or y >= z.y) then return z end
    end
    return nil
end


-- =====================================================================
-- JUEGO: entrada, heroe, balas, enemigos, objetos, peligros
-- =====================================================================
local VEL, GRAV, SALTO, MAXCAE = 72, 780, -250, 300

-- ------------------------------------------------------------------ entrada continua (lee control Y teclado)
IN.joys = {}
function IN.refrescar() IN.joys = love.joystick.getJoysticks() end
function IN.leer()
    local kb = love.keyboard.isDown
    local izq, der, arr, aba = kb("left", "a"), kb("right", "d"), kb("up", "w"), kb("down", "s")
    local a, b = kb("z", "space", "j"), kb("x", "k", "backspace")
    for i = 1, #IN.joys do
        local js = IN.joys[i]
        if js:isGamepad() then
            local ax, ay = js:getGamepadAxis("leftx"), js:getGamepadAxis("lefty")
            izq = izq or js:isGamepadDown("dpleft") or ax < -0.45
            der = der or js:isGamepadDown("dpright") or ax > 0.45
            arr = arr or js:isGamepadDown("dpup") or ay < -0.5
            aba = aba or js:isGamepadDown("dpdown") or ay > 0.5
            a = a or js:isGamepadDown("a")
            b = b or js:isGamepadDown("b")
        end
    end
    local f = G.forzar
    if f then
        izq = izq or f.izq; der = der or f.der; arr = arr or f.arr; aba = aba or f.aba
        a = a or f.a; b = b or f.b
    end
    if izq and der then der = false end
    IN.izq, IN.der, IN.arr, IN.aba, IN.a, IN.b = izq, der, arr, aba, a, b
end

-- ------------------------------------------------------------------ movimiento con cuadros
function U.moverX(o, dx)
    if dx == 0 then return false end
    o.x = o.x + dx
    local r0, r1 = floor(o.y / T) + 1, floor((o.y + o.h - 0.01) / T) + 1
    if dx > 0 then
        local c = floor((o.x + o.w - 0.01) / T) + 1
        for r = r0, r1 do if N.solido(c, r) then o.x = (c - 1) * T - o.w; return true end end
    else
        local c = floor(o.x / T) + 1
        for r = r0, r1 do if N.solido(c, r) then o.x = c * T; return true end end
    end
    return false
end
function U.moverY(o, dy, plataformas)
    if dy == 0 then return nil end
    local pieAntes = o.y + o.h
    o.y = o.y + dy
    local c0, c1 = floor(o.x / T) + 1, floor((o.x + o.w - 0.01) / T) + 1
    if dy > 0 then
        local r = floor((o.y + o.h - 0.01) / T) + 1
        for c = c0, c1 do
            local t = N.tile(c, r)
            local sol = N.solido(c, r)
            if not sol and plataformas and (t == 4 or (t == 3 and N.tile(c, r - 1) ~= 3)) and pieAntes <= (r - 1) * T + 0.5 then sol = true end
            if sol then o.y = (r - 1) * T - o.h; return "suelo", t end
        end
    else
        local r = floor(o.y / T) + 1
        for c = c0, c1 do if N.solido(c, r) then o.y = r * T; return "techo" end end
    end
    return nil
end
local function libre(pool) for i = 1, #pool do if not pool[i].activo then return pool[i] end end return nil end

-- ------------------------------------------------------------------ particulas (lista fija, sin basura)
P.parts = {}
for i = 1, 220 do P.parts[i] = {activo = false} end
P.top = 0   -- (3.0) optimizado: hasta que lugar de la lista hay particulas vivas (antes se revisaban las 220 siempre)
function P.part(x, y, vx, vy, vida, col, tam, grav)
    -- local p = libre(P.parts)   (antes)
    -- if not p then return end   (antes)
    local p, k = nil, 0   -- (3.0) el mismo primer lugar libre de antes, pero recordando su numero
    for i = 1, #P.parts do if not P.parts[i].activo then p, k = P.parts[i], i; break end end
    if not p then return end
    if k > P.top then P.top = k end
    p.activo = true; p.x, p.y, p.vx, p.vy, p.vida, p.vida0, p.col, p.tam, p.grav = x, y, vx, vy, vida, vida, col, tam or 1, grav or 0
end
function P.chispas(x, y, n, col, v)
    for i = 1, n do
        local a = rnd() * PI * 2
        local s = (v or 60) * (0.4 + rnd() * 0.6)
        P.part(x, y, cos(a) * s, sin(a) * s, 0.25 + rnd() * 0.35, col, 1 + floor(rnd() * 2), 120)
    end
end
P.explos = {}
for i = 1, 16 do P.explos[i] = {activo = false} end
function P.explo(x, y, retraso)
    local e = libre(P.explos)
    if not e then return end
    e.activo = true; e.x, e.y, e.t = x, y, -(retraso or 0)
end
function P.actualizar(dt)
    -- for i = 1, #P.parts do   (antes)
    for i = 1, P.top do   -- (3.0) solo hasta la ultima viva
        local p = P.parts[i]
        if p.activo then
            p.vida = p.vida - dt
            if p.vida <= 0 then p.activo = false
            else p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt; p.vy = p.vy + p.grav * dt end
        end
    end
    while P.top > 0 and not P.parts[P.top].activo do P.top = P.top - 1 end   -- (3.0)
    for i = 1, #P.explos do
        local e = P.explos[i]
        if e.activo then e.t = e.t + dt; if e.t > 0.36 then e.activo = false end end
    end
end
function P.limpiar()
    for i = 1, #P.parts do P.parts[i].activo = false end
    P.top = 0   -- (3.0)
    for i = 1, #P.explos do P.explos[i].activo = false end
end

-- ------------------------------------------------------------------ objetos
P.items = {}
for i = 1, 40 do P.items[i] = {activo = false} end
local ITEM_SPR = {vidaC = "i_vidaC", vidaG = "i_vidaG", armaC = "i_armaC", armaG = "i_armaG", uno = "i_uno", bateria = "i_bateria",
    tornillo = "i_tornillo", tornilloG = "i_tornilloG", engrane = "i_engrane"}
function P.item(id, x, y, fijo, idx)
    local it = libre(P.items)
    if not it then return nil end
    local s = SPR[ITEM_SPR[id]]
    it.activo = true; it.id = id; it.w, it.h = s.w, s.h; it.x, it.y = x - s.w / 2, y - s.h
    it.vx, it.vy = 0, fijo and 0 or -120; it.fijo = fijo; it.idx = idx; it.vida = fijo and 1e9 or 7; it.t = 0
    return it
end
function P.soltar(x, y)
    local r = rnd()
    local id
    if r < 0.24 then id = "tornillo" elseif r < 0.32 then id = "vidaC" elseif r < 0.39 then id = "armaC"
    elseif r < 0.42 then id = "vidaG" elseif r < 0.44 then id = "armaG" elseif r < 0.445 then id = "uno" end
    if id then P.item(id, x, y, false) end
end

-- ------------------------------------------------------------------ heroe
HE.w, HE.h = 10, 16
HE.energia = {}
function HE.cargaT() return (save.cargaRapida > 0) and 0.3 or 0.5, (save.cargaRapida > 0) and 0.8 or 1.3 end
function HE.vidaMax() return DIFS[save.dif].vida + 4 * save.blindaje end
function HE.reset(x, y)
    HE.x, HE.y, HE.vx, HE.vy = x, y, 0, 0
    HE.h = 16; HE.dir = 1; HE.enSuelo = false; HE.esc = false; HE.desl = 0; HE.herido = 0; HE.inv = 0
    HE.bufSalto = 0; HE.coyote = 0; HE.carga = 0; HE.bAntes = false; HE.dispT = 0; HE.anim = 0; HE.plat = nil
    HE.muerto = nil; HE.auto = nil; HE.ext = 0; HE.sueloT = 0; HE.saltando = false; HE.llenar = 0; HE.helice = save.helice > 0
    HE.seguroX, HE.seguroY = x, y
    HE.entrando = 0.6
    HE.hpMax = HE.vidaMax()
    HE.hp = HE.hpMax
    -- for i = 1, 8 do HE.energia[i] = ENERGIA_MAX end (antes)
    for i = 1, NARMAS do HE.energia[i] = ENERGIA_MAX end
    if not S.tieneArma(HE.arma or 0) then HE.arma = 0 end
end
function HE.centro() return HE.x + HE.w / 2, HE.y + HE.h / 2 end
function HE.puedeParar()
    -- hay espacio para pararse (despues de deslizar)
    local c0, c1 = floor(HE.x / T) + 1, floor((HE.x + HE.w - 0.01) / T) + 1
    local yTop = HE.y + HE.h - 16
    local r0, r1 = floor(yTop / T) + 1, floor((HE.y - 0.01) / T) + 1
    for c = c0, c1 do for r = r0, r1 do if N.solido(c, r) then return false end end end
    return true
end
function HE.terminarDesliz()
    if HE.desl > 0 or HE.h ~= 16 then
        if HE.h ~= 16 then HE.y = HE.y + HE.h - 16; HE.h = 16 end
        HE.desl = 0
    end
end
function HE.pedirSalto()
    if HE.muerto or HE.auto or G.bloqueo then return end
    if IN.aba and HE.enSuelo and not HE.esc and HE.desl <= 0 then
        HE.desl = 0.38; HE.y = HE.y + HE.h - 7; HE.h = 7
        P.chispas(HE.x + HE.w / 2, HE.y + HE.h, 4, C.grisC, 40)
        return
    end
    HE.bufSalto = 0.12
end
function HE.danar(n)
    if HE.inv > 0 or HE.muerto or G.dios or HE.entrando > 0 or G.victoria then return end
    local d = DIFS[save.dif].dano
    n = max(1, floor(n * d + 0.5))
    HE.hp = HE.hp - n
    N.danado = true
    if JF.b.activo and JF.b.tipo ~= "mini" then N.danoJefe = true end
    SND.tocar("danio")
    if HE.hp <= 0 then HE.hp = 0; HE.morir(); return end
    HE.inv = (save.dif == 1) and 1.6 or 1.2
    HE.herido = 0.3
    HE.vx = -HE.dir * 40
    if HE.esc then HE.esc = false end
    if HE.desl > 0 and HE.puedeParar() then HE.terminarDesliz() end
    HE.carga = 0
end
function HE.morir()
    if HE.muerto then return end
    HE.muerto = 0
    N.vidaPerdida = true
    save.muertes = save.muertes + 1
    SND.tocar("muerte")
    local cx, cy = HE.centro()
    for k = 0, 11 do
        local a = k * PI / 6
        P.part(cx, cy, cos(a) * 70, sin(a) * 70, 1.2, (k % 2 == 0) and C.naranja or C.verde, 2, 0)
        P.part(cx, cy, cos(a) * 35, sin(a) * 35 - 30, 1.0, C.gris, 2, 160)
    end
end
function HE.rescatar(dano)
    HE.x, HE.y, HE.vx, HE.vy = HE.seguroX, HE.seguroY, 0, 0
    HE.terminarDesliz(); HE.esc = false; HE.plat = nil
    HE.inv = 1.5
    if dano then
        local hp = HE.hp - max(1, floor(dano * DIFS[save.dif].dano + 0.5))
        if hp <= 0 then HE.hp = 0; HE.morir() return end
        HE.hp = hp
    end
    P.chispas(HE.x + 5, HE.y + 8, 10, C.verdeC, 60)
    SND.tocar("item")
end
function HE.tocarPeligro()
    -- pinchos y lava: en NORMAL/DIFICIL vencen; en FACIL o con botas solo lastiman
    if G.dios then HE.vy = -230; HE.enSuelo = false; return end
    if save.dif == 1 or save.botas > 0 then
        if HE.inv <= 0 then HE.danar(6) end
        HE.vy = -230; HE.enSuelo = false; HE.terminarDesliz()
    elseif HE.inv <= 0 then
        HE.hp = 0; HE.morir()
    else
        HE.vy = -200; HE.enSuelo = false
    end
end
function HE.cambiarArma(d)
    local a = HE.arma or 0
    -- for k = 1, 9 do a = (a + d) % 9 ... (antes)
    for k = 1, NARMAS + 1 do
        a = (a + d) % (NARMAS + 1)
        if S.tieneArma(a) then break end
    end
    if a ~= HE.arma then HE.arma = a; HE.carga = 0; SND.tocar("menu"); HE.nombreT = 1.2 end
end
function HE.usarBateria()
    if save.baterias <= 0 or HE.muerto then SND.tocar("no"); return false end
    if HE.hp >= HE.hpMax and HE.llenar <= 0 then SND.tocar("no"); avisar("TU VIDA YA ESTA LLENA", C.verde, 1.2); return false end
    save.baterias = save.baterias - 1
    HE.llenar = HE.hpMax
    SND.tocar("vida")
    S.guardar()
    return true
end
function HE.usarBateriaArma()
    if save.bateriasArma <= 0 then SND.tocar("no"); return false end
    save.bateriasArma = save.bateriasArma - 1
    -- for i = 1, 8 do HE.energia[i] = ENERGIA_MAX end (antes)
    for i = 1, NARMAS do HE.energia[i] = ENERGIA_MAX end
    SND.tocar("vida")
    S.guardar()
    return true
end

function HE.escaleraEn(px, py)
    return N.enPx(px, py) == 3
end
function HE.actualizar(dt)
    if HE.muerto then
        HE.muerto = HE.muerto + dt
        if HE.muerto > 2.0 then N.trasMuerte() end
        return
    end
    if HE.entrando > 0 then HE.entrando = HE.entrando - dt; return end
    HE.inv = max(0, HE.inv - dt)
    HE.herido = max(0, HE.herido - dt)
    HE.bufSalto = max(0, HE.bufSalto - dt)
    HE.coyote = max(0, HE.coyote - dt)
    HE.dispT = max(0, HE.dispT - dt)
    if HE.nombreT then HE.nombreT = HE.nombreT - dt; if HE.nombreT <= 0 then HE.nombreT = nil end end
    if HE.llenar > 0 then
        HE.llenarT = (HE.llenarT or 0) + dt
        if HE.llenarT > 0.035 then
            HE.llenarT = 0
            if HE.hp < HE.hpMax then HE.hp = HE.hp + 1; SND.tocar("llenar") end
            HE.llenar = HE.llenar - 1
            if HE.hp >= HE.hpMax then HE.llenar = 0 end
        end
    end
    local bloqueado = G.bloqueo or G.victoria
    local mx = 0
    if HE.auto then mx = HE.auto
    elseif HE.herido <= 0 and not bloqueado then
        if IN.izq then mx = -1 elseif IN.der then mx = 1 end
    end
    local cx = HE.x + HE.w / 2
    local agua = N.zona("agua", cx, HE.y + HE.h / 2)
    local grav = agua and GRAV * 0.45 or GRAV
    local maxcae = agua and 120 or MAXCAE
    if N.tema.lunar and not agua then grav = GRAV * 0.6; maxcae = 220 end -- ESTACION LUNAR: poca gravedad
    -- ---------- escalera
    if not HE.esc and not bloqueado and not HE.auto and HE.herido <= 0 and HE.desl <= 0 then
        if IN.arr and (HE.escaleraEn(cx, HE.y + HE.h / 2) or HE.escaleraEn(cx, HE.y + HE.h - 2)) then
            HE.esc = true
        elseif IN.aba and HE.enSuelo and HE.escaleraEn(cx, HE.y + HE.h + 2) then
            HE.esc = true; HE.y = HE.y + 4
        end
        if HE.esc then
            HE.x = floor(cx / T) * T + T / 2 - HE.w / 2
            HE.vx, HE.vy, HE.plat = 0, 0, nil
            HE.bufSalto = 0
        end
    end
    if HE.esc then
        if HE.bufSalto > 0 then HE.esc = false; HE.bufSalto = 0
        else
            local vy = 0
            if not bloqueado and HE.dispT <= 0 then
                if IN.arr then vy = -50 elseif IN.aba then vy = 50 end
                if IN.izq then HE.dir = -1 elseif IN.der then HE.dir = 1 end
            end
            if vy ~= 0 then HE.anim = HE.anim + dt end
            local res = U.moverY(HE, vy * dt, false)
            cx = HE.x + HE.w / 2
            -- arriba de la escalera: pararse
            local cTile = floor(cx / T) + 1
            local rPie = floor((HE.y + HE.h - 1) / T) + 1
            if vy < 0 and N.tile(cTile, rPie) ~= 3 then
                -- salio por arriba: buscar el tope
                local rTop = rPie + 1
                if N.tile(cTile, rTop) == 3 then HE.y = (rTop - 1) * T - HE.h end
                HE.esc = false; HE.enSuelo = true; HE.vy = 0
            elseif res == "suelo" then
                HE.esc = false; HE.enSuelo = true
            elseif not HE.escaleraEn(cx, HE.y + HE.h / 2) and not HE.escaleraEn(cx, HE.y + HE.h - 1) then
                HE.esc = false
            end
            HE.vx = 0
            HE.disparos(dt)
            return
        end
    end
    -- ---------- deslizar
    if HE.desl > 0 then
        HE.desl = HE.desl - dt
        if not bloqueado and HE.herido <= 0 then
            if IN.izq then HE.dir = -1 elseif IN.der then HE.dir = 1 end
        end
        HE.vx = HE.dir * 140
        if HE.bufSalto > 0 and HE.puedeParar() then
            HE.terminarDesliz()
        elseif HE.desl <= 0 or not HE.enSuelo then
            if HE.puedeParar() then HE.terminarDesliz() else HE.desl = 0.05 end
        end
    else
        local hielo = HE.enSuelo and HE.sueloT == 8
        -- local meta = mx * VEL   (antes)
        local meta = mx * VEL * G.V4.velX()   -- (4.0) BOTAS COHETE de la FORJA
        if HE.herido > 0 then meta = HE.vx end
        if HE.auto then meta = mx * 40 end
        if hielo and not HE.auto then HE.vx = U.acercar(HE.vx, meta, ((mx ~= 0) and 170 or 75) * dt)
        else HE.vx = meta end
        if mx ~= 0 and HE.herido <= 0 then HE.dir = mx end
    end
    -- ---------- salto
    if HE.bufSalto > 0 and (HE.enSuelo or HE.coyote > 0) and HE.desl <= 0 and not bloqueado then
        HE.vy = agua and -235 or SALTO
        HE.enSuelo = false; HE.plat = nil; HE.bufSalto = 0; HE.coyote = 0; HE.saltando = true
        SND.tocar("salto")
    end
    if HE.saltando and not IN.a and HE.vy < -100 then HE.vy = -100 end
    if HE.vy >= 0 then HE.saltando = false end
    HE.vy = min(maxcae, HE.vy + grav * dt)
    -- ---------- empujes externos
    local ext = 0
    if HE.enSuelo then
        if HE.sueloT == 5 then ext = -32 elseif HE.sueloT == 6 then ext = 32 end
    end
    local zv = N.zona("viento", cx, 0)
    if zv then ext = ext + zv.f end
    if HE.ext ~= 0 then ext = ext + HE.ext end
    -- ---------- mover
    U.moverX(HE, (HE.vx + ext) * dt)
    local estabaSuelo = HE.enSuelo
    local pieAntes = HE.y + HE.h
    local res, t = U.moverY(HE, HE.vy * dt, true)
    HE.enSuelo = false
    if res == "suelo" then
        if not estabaSuelo and HE.vy > 120 then SND.tocar("aterriza") end
        HE.vy = 0; HE.enSuelo = true; HE.sueloT = t; HE.plat = nil
    elseif res == "techo" then
        HE.vy = 0
    end
    -- plataformas que se mueven
    if HE.vy >= 0 and not HE.enSuelo then
        for _, p in ipairs(N.plats) do
            if HE.x + HE.w > p.x + 1 and HE.x < p.x + p.w - 1 and pieAntes <= p.y + max(0, p.dy) + 1 and HE.y + HE.h >= p.y then
                HE.y = p.y - HE.h; HE.vy = 0; HE.enSuelo = true; HE.plat = p; HE.sueloT = 4
                break
            end
        end
    end
    if HE.enSuelo then HE.coyote = 0.08 elseif estabaSuelo and HE.vy >= 0 then HE.coyote = 0.08 end
    if not HE.enSuelo then HE.plat = nil end
    -- lugar seguro (para el rescate)
    if HE.enSuelo and not HE.plat and (HE.sueloT == 1 or HE.sueloT == 8 or HE.sueloT == 5 or HE.sueloT == 6) and not N.lock then
        local c = floor((HE.x + HE.w / 2) / T) + 1
        if N.superficie(c) and N.superficie(c - 1) and N.superficie(c + 1) then HE.seguroX, HE.seguroY = HE.x, HE.y + HE.h - 16 end
    end
    -- limites de la camara
    local izqLim, derLim = G.cam, G.cam + W - HE.w
    if not N.camPaneo then
        if HE.x < izqLim then HE.x = izqLim end
        if HE.x > derLim then HE.x = derLim end
    end
    if HE.x < 0 then HE.x = 0 end
    -- peligros del piso
    local hx0, hx1 = floor((HE.x - 1) / T) + 1, floor((HE.x + HE.w) / T) + 1
    local hy0, hy1 = floor((HE.y + 1) / T) + 1, floor((HE.y + HE.h + 1) / T) + 1
    local tocado = false
    for c = hx0, hx1 do for r = hy0, hy1 do
        local tt = N.tile(c, r)
        if tt == 2 or tt == 7 then tocado = true end
    end end
    if tocado then HE.tocarPeligro() end
    -- hoyo
    if HE.y > FILAS * T + 8 and not HE.muerto then
        if G.dios then HE.rescatar(nil)
        elseif save.dif == 1 then HE.rescatar(6)
        elseif HE.helice then HE.helice = false; avisar("LA HELICE TE RESCATO!", C.cian, 1.5); HE.rescatar(4)
            if G.LG then G.LG.ganar("helice") end   -- (logros) secreto: la HELICE te salvo
        else HE.hp = 0; HE.morir() end
    end
    -- animacion
    if HE.enSuelo and abs(HE.vx) > 1 then HE.anim = HE.anim + dt else if HE.enSuelo then HE.anim = 0 end end
    HE.disparos(dt)
end
function HE.disparos(dt)
    if G.bloqueo or G.victoria or HE.auto or HE.muerto then HE.bAntes = IN.b; return end
    if HE.desl > 0 then HE.carga = 0; HE.bAntes = IN.b; return end
    local t1, t2 = HE.cargaT()
    if (HE.arma or 0) == 0 then
        if IN.b then
            local antes = HE.carga
            HE.carga = HE.carga + dt
            if antes < t1 and HE.carga >= t1 then SND.tocar("carga") end
            if antes < t2 and HE.carga >= t2 then SND.tocar("carga") end
        elseif HE.bAntes then
            if HE.carga >= t2 then BL.dispararHeroe("cargaG")
            elseif HE.carga >= t1 then BL.dispararHeroe("cargaM") end
            HE.carga = 0
        else HE.carga = 0 end
    else HE.carga = 0 end
    HE.bAntes = IN.b
end
function HE.pedirDisparo()
    if HE.muerto or HE.auto or G.bloqueo or G.victoria or HE.entrando > 0 or HE.desl > 0 then return end
    local a = HE.arma or 0
    if a == 0 then BL.dispararHeroe("bala")
    else BL.dispararArma(a) end
end

-- ------------------------------------------------------------------ balas
P.balas = {}
for i = 1, 90 do P.balas[i] = {activo = false, hit = {}} end
local BSPR = {bala = "b_bala", cargaM = "b_cargaM", cargaG = "b_cargaG", fuego = "b_fuego", rayo = "b_rayo", hielo = "b_hielo",
    tornado = "b_tornado", taladro = "b_taladro", shuriken = "b_shuri", burbuja = "b_burbuja", e = "b_e", eG = "b_eG", arco = "b_arco",
    bomba = "b_bomba", roca = "b_roca", carambano = "b_carambano", pluma = "b_pluma", tinta = "b_tinta", tornillo = "b_tornillo",
    misil = "b_misil", onda = "b_onda",
    misilA = "b_misilA", hoja = "b_hoja", bombaS = "b_sol", ondaA = "b_ondaA", pua = "b_pua", coco = "b_coco", globo = "b_globo", meteoro = "b_meteoro"}
local BANIM = {cargaG = true, fuego = true, rayo = true, tornado = true, taladro = true, shuriken = true, onda = true,
    hoja = true, bombaS = true, ondaA = true}
function BL.nueva(tipo, amigo, x, y, vx, vy)
    local b = libre(P.balas)
    if not b then return nil end
    b.activo = true; b.tipo = tipo; b.amigo = amigo; b.vx, b.vy = vx or 0, vy or 0
    b.t = 0; b.vida = 3; b.dano = 1; b.perfora = false; b.arma = nil; b.congela = false; b.rompe = false
    b.grav = 0; b.estado = 0; b.dueno = nil; b.disparable = false; b.pared = true; b.dir = U.signo(vx or 1)
    for k in pairs(b.hit) do b.hit[k] = nil end
    local nombre = BSPR[tipo]
    if nombre then
        local s = SPR[nombre .. (BANIM[tipo] and "1" or "")]
        b.spr = nombre; b.w, b.h = s.w - 2, s.h - 2
    else b.spr = nil; b.w, b.h = 4, 4 end
    b.x, b.y = x - b.w / 2, y - b.h / 2
    return b
end
function BL.contar(tipo)
    local n = 0
    for i = 1, #P.balas do local b = P.balas[i]; if b.activo and b.amigo and (not tipo or b.tipo == tipo or b.grupo == tipo) then n = n + 1 end end
    return n
end
function BL.boca()
    local x = (HE.dir > 0) and (HE.x + HE.w + 2) or (HE.x - 2)
    return x, HE.y + 8
end
function BL.dispararHeroe(tipo)
    local x, y = BL.boca()
    if tipo == "bala" then
        if BL.contar("bala") >= 3 then return end
        local b = BL.nueva("bala", true, x, y, HE.dir * 230, 0)
        if b then b.dano = 1; b.arma = 0; b.grupo = "bala" end
        SND.tocar("disparo")
    elseif tipo == "cargaM" then
        local b = BL.nueva("cargaM", true, x, y, HE.dir * 240, 0)
        if b then b.dano = 2; b.arma = 0; b.cargado = 2; b.grupo = "carga" end
        SND.tocar("disparo")
    else
        local b = BL.nueva("cargaG", true, x, y, HE.dir * 250, 0)
        if b then b.dano = 4; b.arma = 0; b.perfora = true; b.rompe = true; b.cargado = 3; b.grupo = "carga" end
        SND.tocar("cargaG")
    end
    HE.dispT = 0.18
    if G.LGX then G.LGX.disparo() end   -- (logros) cuenta los disparos del MAXI CANON
end
-- local MAXARMA = {2, 2, 1, 1, 2, 1, 1, 3} (antes)
local MAXARMA = {2, 2, 1, 1, 2, 1, 1, 3, 2, 4, 1, 2}
function BL.dispararArma(a)
    local costo = ARMAS[a].costo * ((save.ahorro > 0) and 0.5 or 1)
    if HE.energia[a] < costo - 0.001 then SND.tocar("no"); return end
    if a == 12 and not HE.enSuelo then SND.tocar("no"); return end -- la ONDA SISMICA sale del piso
    if BL.contar("arma" .. a) >= MAXARMA[a] then return end
    HE.energia[a] = HE.energia[a] - costo
    local x, y = BL.boca()
    local d = HE.dir
    local function nueva(tipo, vx, vy)
        local b = BL.nueva(tipo, true, x, y, vx, vy)
        if b then b.arma = a; b.grupo = "arma" .. a; b.dano = 2 end
        return b
    end
    if a == 1 then local b = nueva("fuego", d * 170, 0); if b then b.dano = 3 end
    elseif a == 2 then nueva("rayo", d * 180, 0)
    elseif a == 3 then
        for k = -1, 1 do local b = nueva("hielo", d * 185 * cos(k * 0.28), 185 * sin(k * 0.28)); if b then b.congela = true; b.dano = 1; b.grupo = "arma3" end end
    elseif a == 4 then local b = nueva("tornado", d * 95, -40); if b then b.perfora = true; b.dano = 3; b.pared = false; b.vida = 2.2 end
    elseif a == 5 then local b = nueva("taladro", d * 60, 0); if b then b.perfora = true; b.rompe = true end
    elseif a == 6 then
        local b = nueva("laser", 0, 0)
        if b then b.vida = 0.16; b.perfora = true; b.pared = false; b.h = 3; b.dir = d end
    elseif a == 7 then local b = nueva("shuriken", d * 220, 0); if b then b.perfora = true; b.pared = false; b.vida = 3 end
    elseif a == 8 then local b = nueva("burbuja", d * 100, 20); if b then b.grav = 300; b.vida = 3 end
    elseif a == 9 then local b = nueva("misilA", d * 150, 0); if b then b.vida = 2.5 end
    elseif a == 10 then
        for k = 0, 3 do
            local b = nueva("hoja", 0, 0)
            if b then b.ang = k * PI / 2; b.vida = 4; b.perfora = true; b.pared = false; b.dano = 1; b.hitT = 0 end
        end
    elseif a == 11 then local b = nueva("bombaS", d * 110, -170); if b then b.grav = 420; b.dano = 3; b.vida = 2 end
    elseif a == 12 then
        for k = -1, 1, 2 do
            local b = BL.nueva("ondaA", true, HE.x + HE.w / 2 + k * 6, HE.y + HE.h - 5, k * 150, 0)
            if b then b.arma = a; b.grupo = "arma" .. a; b.dano = 3; b.perfora = true; b.pared = false; b.vida = 1.6; G.temblor = 0.1 end
        end
    end
    SND.tocar(ARMAS[a].sonido)
    HE.dispT = 0.18
end
function BL.enemiga(tipo, x, y, vx, vy, dano)
    local b = BL.nueva(tipo, false, x, y, vx, vy)
    if b then b.dano = dano or 3; b.vida = 6 end
    return b
end
function BL.apuntar(x, y, vel)
    local hx, hy = HE.centro()
    local dx, dy = hx - x, hy - y
    local d = max(1, sqrt(dx * dx + dy * dy))
    return dx / d * vel, dy / d * vel
end
-- el objetivo mas cercano para el MISIL GUIA (enemigo en pantalla o jefe)
function BL.objetivo(x, y)
    local mejor, md = nil, 1e9
    for i = 1, #P.ene do
        local e = P.ene[i]
        if e.activo and e.visible and e.x + e.w > G.cam and e.x < G.cam + W and not (e.d.escudo and e.estado == 0) then
            local dx, dy = e.x + e.w / 2 - x, e.y + e.h / 2 - y
            local dd = dx * dx + dy * dy
            if dd < md then md, mejor = dd, e end
        end
    end
    local j = JF.b
    if j.activo and not j.muerto and not j.oculto and not j.intro then
        local dx, dy = j.x + j.w / 2 - x, j.y + j.h / 2 - y
        if dx * dx + dy * dy < md then mejor = j end
    end
    return mejor
end
-- la BOMBA SOLAR explota y lastima todo lo que esta cerca
function BL.solar(b)
    if not b.activo then return end
    b.activo = false
    local cx, cy = b.x + b.w / 2, b.y + b.h / 2
    P.explo(cx - 8, cy - 8); P.explo(cx - 16, cy - 12, 0.06); P.explo(cx, cy - 12, 0.1)
    P.chispas(cx, cy, 10, C.amarillo, 90); SND.tocar("boom"); G.temblor = 0.12
    local R = 24
    b.perfora = true
    for i = 1, #P.ene do
        local e = P.ene[i]
        if e.activo and e.visible and U.chocaR(e, cx - R, cy - R, 2 * R, 2 * R) then EN.golpear(e, b) end
    end
    local j = JF.b
    if j.activo and not j.muerto and U.chocaR(j, cx - R, cy - R, 2 * R, 2 * R) then JF.golpear(j, b) end
    local c0, r0 = floor(cx / T) + 1, floor(cy / T) + 1
    for c = c0 - 2, c0 + 2 do for r = r0 - 2, r0 + 2 do if N.tile(c, r) == 9 then BL.romper(c, r) end end end
end
function BL.romper(c, r)
    if N.tile(c, r) == 9 then
        N.t[c][r] = 0
        N.rehacerLote(c)
        P.chispas((c - 0.5) * T, (r - 0.5) * T, 8, N.tema.pal[2], 60)
        SND.tocar("boom")
        return true
    end
    return false
end
function BL.actualizar(dt)
    local cam = G.cam
    local hx, hy = HE.centro()
    for i = 1, #P.balas do
        local b = P.balas[i]
        if b.activo then
            b.t = b.t + dt
            local tp = b.tipo
            if tp == "laser" then
                -- rayo instantaneo del heroe: sigue al canon
                local x, y = BL.boca()
                if b.dir > 0 then b.x = x; b.w = cam + W - x else b.x = cam; b.w = x - cam end
                b.y = y - 1
                b.vida = b.vida - dt
                if b.vida <= 0 or HE.muerto then b.activo = false end
            elseif tp == "rayo" and b.amigo and b.estado == 0 and b.t > 0.22 then
                b.estado = 1
                local b2 = BL.nueva("rayo", true, b.x + b.w / 2, b.y + b.h / 2, b.vx * 0.8, -110)
                if b2 then b2.arma = 2; b2.grupo = "arma2"; b2.dano = 2; b2.estado = 1 end
                b.vx = b.vx * 0.8; b.vy = 110
            elseif tp == "taladro" then
                b.vx = U.clamp(b.vx + b.dir * 520 * dt, -330, 330)
            elseif tp == "shuriken" then
                if b.estado == 0 then
                    b.vx = b.vx - b.dir * 430 * dt
                    if b.vx * b.dir <= 0 or b.t > 0.6 then b.estado = 1 end
                else
                    local tx, ty
                    if b.amigo then tx, ty = hx, hy
                    elseif b.dueno and b.dueno.activo then tx, ty = b.dueno.x + b.dueno.w / 2, b.dueno.y + b.dueno.h / 2
                    else tx, ty = b.x - b.dir * 100, b.y end
                    local dx, dy = tx - (b.x + b.w / 2), ty - (b.y + b.h / 2)
                    local d = max(1, sqrt(dx * dx + dy * dy))
                    b.vx, b.vy = dx / d * 230, dy / d * 230
                    if d < 8 and b.t > 0.3 then b.activo = false end
                end
            elseif tp == "homing" then
                local dx, dy = hx - (b.x + b.w / 2), hy - (b.y + b.h / 2)
                local d = max(1, sqrt(dx * dx + dy * dy))
                b.vx = b.vx + (dx / d * 75 - b.vx) * min(1, 1.5 * dt)
                b.vy = b.vy + (dy / d * 75 - b.vy) * min(1, 1.5 * dt)
            elseif tp == "pilar" or tp == "laserE" then
                if b.t > b.vida then b.activo = false end
            elseif tp == "misilA" then
                local o = BL.objetivo(b.x + b.w / 2, b.y + b.h / 2)
                if o then
                    local dx, dy = o.x + o.w / 2 - (b.x + b.w / 2), o.y + o.h / 2 - (b.y + b.h / 2)
                    local d = max(1, sqrt(dx * dx + dy * dy))
                    b.vx = b.vx + (dx / d * 190 - b.vx) * min(1, 5 * dt)
                    b.vy = b.vy + (dy / d * 190 - b.vy) * min(1, 5 * dt)
                end
            elseif tp == "hoja" then
                -- ESCUDO HOJA: gira alrededor de MAXITRON y frena disparos
                b.ang = b.ang + dt * 5
                b.x = hx + cos(b.ang) * 17 - b.w / 2; b.y = hy + sin(b.ang) * 17 - b.h / 2
                b.vida = b.vida - dt
                if b.vida <= 0 or HE.muerto then b.activo = false end
                b.hitT = b.hitT + dt
                if b.hitT > 0.4 then b.hitT = 0; for k in pairs(b.hit) do b.hit[k] = nil end end
                for j = 1, #P.balas do
                    local o = P.balas[j]
                    if o.activo and not o.amigo and o.tipo ~= "pilar" and o.tipo ~= "laserE" and o.tipo ~= "onda" and U.choca(b, o) then
                        o.activo = false; P.chispas(o.x + o.w / 2, o.y + o.h / 2, 3, C.verdeC, 40)
                    end
                end
            elseif tp == "globo" then
                local dx, dy = hx - (b.x + b.w / 2), hy - (b.y + b.h / 2)
                local d = max(1, sqrt(dx * dx + dy * dy))
                b.vx = b.vx + (dx / d * 42 - b.vx) * min(1, 1.2 * dt)
                b.vy = b.vy + (dy / d * 42 - b.vy) * min(1, 1.2 * dt)
            end
            -- if b.activo and tp ~= "laser" and tp ~= "pilar" and tp ~= "laserE" then (antes)
            if b.activo and tp ~= "laser" and tp ~= "pilar" and tp ~= "laserE" and tp ~= "hoja" then
                b.vy = b.vy + b.grav * dt
                b.x = b.x + b.vx * dt
                b.y = b.y + b.vy * dt
                local cx, cy = b.x + b.w / 2, b.y + b.h / 2
                local c, r = floor(cx / T) + 1, floor(cy / T) + 1
                if tp == "burbuja" then
                    local rb = floor((b.y + b.h) / T) + 1
                    if b.vy > 0 and N.solido(c, rb) then b.y = (rb - 1) * T - b.h; b.vy = -70 end
                    if N.solido(floor((b.dir > 0 and b.x + b.w or b.x) / T) + 1, r) then b.activo = false; P.chispas(cx, cy, 4, C.cian, 30) end
                -- elseif tp == "onda" then (antes)
                elseif tp == "onda" or tp == "ondaA" then
                    if N.solido(floor((b.dir > 0 and b.x + b.w or b.x) / T) + 1, r) then b.activo = false end
                    if tp == "ondaA" then
                        local rf = floor((b.y + b.h + 2) / T) + 1
                        if not N.solido(c, rf) and N.tile(c, rf) ~= 4 then b.activo = false end
                    end
                elseif b.pared and N.solido(c, r) then
                    if tp == "bombaS" then BL.solar(b)
                    elseif b.rompe and N.tile(c, r) == 9 then
                        BL.romper(c, r)
                        if not b.perfora then b.activo = false end
                    else
                        if b.grav > 0 and b.vy > 0 then
                            -- cayo al piso: se rompe
                            P.chispas(cx, cy, 5, C.naranja, 40)
                            if tp == "bomba" then P.explo(cx - 8, cy - 12); SND.tocar("boom") end
                        else P.chispas(cx, cy, 3, C.grisC, 30) end
                        b.activo = false
                    end
                end
                if b.amigo and b.cargado and b.rompe then
                    -- el disparo cargado rompe bloques al pasar
                    if N.tile(c, r) == 9 then BL.romper(c, r) end
                end
                b.vida = b.vida - dt
                if tp == "bombaS" and b.vida <= 0 then BL.solar(b) end
                if b.vida <= 0 or b.x > cam + W + 24 or b.x + b.w < cam - 24 or b.y > H + 24 or b.y < -40 then b.activo = false end
            end
            -- choques
            if b.activo then
                if b.amigo then BL.chocarAmiga(b)
                else BL.chocarEnemiga(b) end
            end
        end
    end
end
function BL.activaPeligro(b)
    if b.tipo == "pilar" then return b.t > 0.6 end
    if b.tipo == "laserE" then return b.t > 0.55 end
    return true
end
function BL.chocarEnemiga(b)
    if not BL.activaPeligro(b) then return end
    if U.choca(b, HE) and not HE.muerto then
        HE.danar(b.dano)
        if b.tipo ~= "pilar" and b.tipo ~= "laserE" and b.tipo ~= "onda" then b.activo = false end
    end
end
function BL.chocarAmiga(b)
    if b.tipo == "bombaS" then
        for i = 1, #P.ene do
            local e = P.ene[i]
            if e.activo and e.visible and U.choca(b, e) then BL.solar(b); return end
        end
        local j = JF.b
        if j.activo and not j.muerto and not j.oculto and U.choca(b, j) then BL.solar(b) end
        return
    end
    -- contra disparos que se pueden romper (misiles)
    for i = 1, #P.balas do
        local o = P.balas[i]
        if o.activo and not o.amigo and o.disparable and U.choca(b, o) then
            o.activo = false; P.explo(o.x + o.w / 2 - 8, o.y + o.h / 2 - 8); SND.tocar("boom")
            if not b.perfora then b.activo = false; return end
        end
    end
    -- enemigos
    for i = 1, #P.ene do
        local e = P.ene[i]
        if e.activo and e.visible and U.choca(b, e) and not b.hit[e] then
            EN.golpear(e, b)
            if b.perfora then b.hit[e] = true else b.activo = false; return end
        end
    end
    -- jefe
    local j = JF.b
    if j.activo and not j.muerto then
        if j.escudos and JF.bloqueaEscudo(b) then
            if not b.perfora then b.activo = false end
            return
        end
        if U.choca(b, j) and not b.hit[j] then
            JF.golpear(j, b)
            if b.perfora then b.hit[j] = true else b.activo = false end
        end
    end
end

-- ------------------------------------------------------------------ enemigos
P.ene = {}
for i = 1, 26 do P.ene[i] = {activo = false} end
-- local VUELAN = {vuela = true, picada = true, bombardea = true, cae = true, brinca = true} (antes)
local VUELAN = {vuela = true, picada = true, bombardea = true, cae = true, brinca = true, bumeran = true, ovni = true, aplasta = true}
function EN.crear(id, x, sueloY, dy, sp)
    local d = ENE[id]
    local e = libre(P.ene)
    if not e then return nil end
    e.activo = true; e.id = id; e.d = d; e.sp = sp; e.w, e.h = d.w, d.h; e.comp = d.comp
    e.hp = d.hp; e.t = rnd() * 0.5; e.vx, e.vy = 0, 0; e.golpe = 0; e.helado = 0; e.estado = 0; e.suelo = false; e.visible = true
    e.dir = (HE.x < x) and -1 or 1
    e.x = x - e.w / 2
    local c = e.comp
    if c == "brinca" then e.y = sueloY + 2; e.visible = false; e.t = -0.5 - rnd()
    elseif c == "vuela" then e.y = sueloY - e.h - 24 - dy * T
    elseif c == "picada" or c == "bombardea" then e.y = sueloY - e.h - max(3, dy) * T
    elseif c == "cae" then e.y = max(20, sueloY - 11 * T)
    elseif c == "torreta" and d.flota then e.y = sueloY - e.h - dy * T
    elseif c == "bumeran" or c == "ovni" then e.y = sueloY - e.h - 24 - dy * T
    elseif c == "aplasta" then e.y = sueloY - e.h - max(4, dy) * T
    elseif c == "acecha" then e.y = sueloY + 2; e.visible = false; e.t = -rnd()
    else e.y = sueloY - e.h - dy * T end
    e.y0 = e.y; e.x0 = e.x; e.sueloY = sueloY; e.bum = nil; e.disparo = false
    return e
end
function EN.quitar(e) e.activo = false end
function EN.golpear(e, b)
    if not e.visible then return end
    -- ROBOT ESCUDO: de frente y con el escudo arriba no le pasa nada (el disparo cargado si lo rompe)
    if e.d.escudo and e.estado == 0 and b.tipo ~= "bombaS" and not (b.cargado and b.cargado >= 3) then
        local bd = (b.vx ~= 0) and U.signo(b.vx) or (b.dir or 1)
        if b.tipo == "hoja" then bd = (b.x + b.w / 2 < e.x + e.w / 2) and 1 or -1 end
        if bd == -e.dir then
            SND.tocar("inmune"); P.chispas(e.x + e.w / 2 + e.dir * 6, e.y + e.h / 2, 3, C.amarillo, 40)
            return
        end
    end
    local d = b.dano
    e.hp = e.hp - d
    e.golpe = 0.08
    if b.congela then e.helado = 2.5 end
    if e.hp <= 0 then EN.morir(e) else SND.tocar("golpe") end
end
function EN.morir(e)
    e.activo = false
    if e.sp then e.sp.estado = "muerto" end
    P.explo(e.x + e.w / 2 - 8, e.y + e.h / 2 - 8)
    P.chispas(e.x + e.w / 2, e.y + e.h / 2, 6, C.naranja, 70)
    SND.tocar("boom")
    save.vencidos = save.vencidos + 1
    if not e.sinPremio then P.soltar(e.x + e.w / 2, e.y + e.h) end
end
function EN.spawns()
    local cam = G.cam
    for _, sp in ipairs(N.spawns) do
        local dentro = sp.x > cam - 20 and sp.x < cam + W + 20
        local lejos = sp.x < cam - 56 or sp.x > cam + W + 56
        if sp.estado == "listo" and dentro and not N.lock then
            local e = EN.crear(sp.id, sp.x, sp.sueloY, sp.dy, sp)
            if e then sp.estado = "vivo"; sp.e = e end
        elseif sp.estado == "vivo" then
            if not sp.e.activo or sp.e.sp ~= sp then sp.estado = "muerto"
            elseif lejos then sp.e.activo = false; sp.estado = "listo" end
        elseif sp.estado == "muerto" and lejos then sp.estado = "listo" end
    end
end
local COMP = {}
function COMP.camina(e, d, dt)
    e.vy = min(MAXCAE, e.vy + GRAV * dt)
    if U.moverX(e, e.dir * (d.vel or 24) * dt) then e.dir = -e.dir end
    local res = U.moverY(e, e.vy * dt, true)
    e.suelo = res == "suelo"
    if e.suelo then
        e.vy = 0
        local cx = (e.dir > 0) and (e.x + e.w + 1) or (e.x - 1)
        local c, r = floor(cx / T) + 1, floor((e.y + e.h + 2) / T) + 1
        local t = N.tile(c, r)
        if not N.solido(c, r) and t ~= 4 then e.dir = -e.dir end
    end
    if e.y > FILAS * T + 10 then e.activo = false end
end
function COMP.rueda(e, d, dt)
    e.vy = min(MAXCAE, e.vy + GRAV * dt)
    if U.moverX(e, e.dir * (d.vel or 50) * dt) then e.dir = -e.dir end
    if U.moverY(e, e.vy * dt, true) == "suelo" then e.vy = 0 end
    if e.y > FILAS * T + 10 then e.activo = false end
end
function COMP.salta(e, d, dt)
    e.vy = min(MAXCAE, e.vy + GRAV * dt)
    if e.suelo then
        e.vx = 0
        e.dir = (HE.x + HE.w / 2 < e.x + e.w / 2) and -1 or 1
        if e.t > 1.1 then
            e.t = 0; e.vy = -240; e.vx = e.dir * 55; e.suelo = false
            if d.lanza then
                local vx, vy = BL.apuntar(e.x + e.w / 2, e.y + 4, 110)
                local b = BL.enemiga("shuriken", e.x + e.w / 2, e.y + 4, vx, vy, 2)
                if b then b.estado = 2; b.pared = true end
            end
        end
    end
    if U.moverX(e, e.vx * dt) then e.vx = -e.vx end
    local res = U.moverY(e, e.vy * dt, true)
    if res == "suelo" then e.vy = 0; e.suelo = true elseif res then e.vy = 0 end
    if e.y > FILAS * T + 10 then e.activo = false end
end
function COMP.vuela(e, d, dt)
    local hx = HE.x + HE.w / 2
    local dir = (hx < e.x + e.w / 2) and -1 or 1
    e.dir = dir
    e.x = e.x + dir * (d.vel or 25) * dt
    e.y = e.y0 + sin(e.t * 2.4) * 14
end
function COMP.picada(e, d, dt)
    local hx, hy = HE.centro()
    if e.estado == 0 then
        e.y = e.y0 + sin(e.t * 3) * 4
        e.dir = (hx < e.x + e.w / 2) and -1 or 1
        if abs(hx - (e.x + e.w / 2)) < 64 and e.t > 0.8 then
            e.estado = 1; e.t = 0
            e.vx, e.vy = BL.apuntar(e.x + e.w / 2, e.y + e.h / 2, 125)
        end
    elseif e.estado == 1 then
        e.x = e.x + e.vx * dt; e.y = e.y + e.vy * dt
        if e.t > 0.9 or N.solido(floor((e.x + e.w / 2) / T) + 1, floor((e.y + e.h) / T) + 1) then e.estado = 2; e.t = 0 end
    else
        e.y = e.y - 70 * dt
        e.x = e.x + e.dir * 20 * dt
        if e.y <= e.y0 then e.y = e.y0; e.estado = 0; e.t = 0 end
    end
end
function COMP.bombardea(e, d, dt)
    local hx = HE.x + HE.w / 2
    local dx = hx - (e.x + e.w / 2)
    e.dir = (dx < 0) and -1 or 1
    if abs(dx) > 6 then e.x = e.x + e.dir * 34 * dt end
    e.y = e.y0 + sin(e.t * 2) * 3
    if e.t > (d.periodo or 1.8) and abs(dx) < 20 then
        e.t = 0
        local b = BL.enemiga("bomba", e.x + e.w / 2, e.y + e.h, 0, 20, d.dano)
        if b then b.grav = 500 end
    end
end
function COMP.torreta(e, d, dt)
    if not d.flota then
        e.vy = min(MAXCAE, e.vy + GRAV * dt)
        if U.moverY(e, e.vy * dt, true) == "suelo" then e.vy = 0 end
    end
    local hx = HE.x + HE.w / 2
    e.dir = (hx < e.x + e.w / 2) and -1 or 1
    if e.t > (d.periodo or 2) and abs(hx - (e.x + e.w / 2)) < 140 then
        e.t = 0
        local x, y = e.x + e.w / 2 + e.dir * 6, e.y + e.h / 2 - 1
        local vx, vy = BL.apuntar(x, y, 95)
        if d.tres then
            local a = atan2(vy, vx)
            for k = -1, 1 do BL.enemiga("e", x, y, cos(a + k * 0.3) * 95, sin(a + k * 0.3) * 95, d.dano) end
        else BL.enemiga("e", x, y, vx, vy, d.dano) end
        e.pose = 0.2
    end
end
function COMP.lanza(e, d, dt)
    e.vy = min(MAXCAE, e.vy + GRAV * dt)
    if U.moverY(e, e.vy * dt, true) == "suelo" then e.vy = 0 end
    local hx = HE.x + HE.w / 2
    e.dir = (hx < e.x + e.w / 2) and -1 or 1
    if e.t > (d.periodo or 2.2) and abs(hx - (e.x + e.w / 2)) < 150 then
        e.t = 0
        local b = BL.enemiga("arco", e.x + e.w / 2, e.y + 2, U.clamp((hx - e.x) / 1.1, -110, 110), -230, d.dano)
        if b then b.grav = 420 end
        e.pose = 0.2
    end
end
function COMP.cae(e, d, dt)
    if e.estado == 0 then
        local hx = HE.x + HE.w / 2
        if abs(hx - (e.x + e.w / 2)) < 22 and HE.y > e.y then e.estado = 1; e.vy = 0 end
        e.x = e.x0 + ((e.t % 1 < 0.5) and 0 or 0)
    elseif e.estado == 1 then
        e.vy = min(MAXCAE, e.vy + GRAV * 0.8 * dt)
        local res = U.moverY(e, e.vy * dt, true)
        if res == "suelo" then
            if d.rompe then
                e.activo = false
                if e.sp then e.sp.estado = "muerto" end
                P.chispas(e.x + e.w / 2, e.y + e.h, 8, (e.id == "carambano") and C.cian or C.grisC, 60)
                SND.tocar("golpe")
            else e.estado = 2; e.comp = d.luego or "camina"; e.vy = 0 end
        end
        if e.y > FILAS * T + 10 then e.activo = false end
    end
end
function COMP.brinca(e, d, dt)
    if e.estado == 0 then
        e.visible = false
        if e.t > 1.6 then e.estado = 1; e.vy = -330; e.visible = true end
    else
        e.vy = e.vy + GRAV * 0.7 * dt
        e.y = e.y + e.vy * dt
        if e.vy > 0 and e.y >= e.y0 then e.y = e.y0; e.estado = 0; e.t = 0; e.visible = false end
    end
end
-- ------------------------------------------------------------------ comportamientos nuevos (MUNDO ESTELAR)
-- ROBOT ESCUDO: camina hacia ti con el escudo arriba; lo baja un momento para disparar
function COMP.escudo(e, d, dt)
    e.vy = min(MAXCAE, e.vy + GRAV * dt)
    local hx = HE.x + HE.w / 2
    local dx = hx - (e.x + e.w / 2)
    if e.estado == 0 then
        e.dir = (dx < 0) and -1 or 1
        if abs(dx) > 14 and e.suelo then
            local cx = (e.dir > 0) and (e.x + e.w + 1) or (e.x - 1)
            local c, r = floor(cx / T) + 1, floor((e.y + e.h + 2) / T) + 1
            if N.solido(c, r) or N.tile(c, r) == 4 then U.moverX(e, e.dir * (d.vel or 20) * dt) end
        end
        if e.t > 2.4 and abs(dx) < 130 then e.estado = 1; e.t = 0; e.disparo = false end
    else
        if not e.disparo and e.t > 0.3 then
            e.disparo = true
            BL.enemiga("e", e.x + e.w / 2 + e.dir * 8, e.y + 7, e.dir * 120, 0, d.dano)
        end
        if e.t > 0.9 then e.estado = 0; e.t = 0 end
    end
    local res = U.moverY(e, e.vy * dt, true)
    e.suelo = res == "suelo"
    if e.suelo then e.vy = 0 end
    if e.y > FILAS * T + 10 then e.activo = false end
end
-- CACTUS PUAS: no se mueve; cada rato lanza puas hacia arriba y a los lados
function COMP.radial(e, d, dt)
    e.vy = min(MAXCAE, e.vy + GRAV * dt)
    if U.moverY(e, e.vy * dt, true) == "suelo" then e.vy = 0 end
    local hx = HE.x + HE.w / 2
    e.dir = (hx < e.x + e.w / 2) and -1 or 1
    if e.estado == 1 and e.t > 0.4 then e.estado = 0 end
    if e.t > (d.periodo or 2.6) and abs(hx - (e.x + e.w / 2)) < 140 then
        e.t = 0; e.estado = 1
        local x, y = e.x + e.w / 2, e.y + 3
        for k = 0, 4 do
            local a = PI + k * PI / 4
            BL.enemiga("pua", x, y, cos(a) * 85, sin(a) * 85, d.dano)
        end
        SND.tocar("shuri")
    end
end
-- GUSANO DE ARENA: nada bajo el piso siguiendote y salta de golpe
function COMP.acecha(e, d, dt)
    if e.estado == 0 then
        e.visible = false
        local hx = HE.x + HE.w / 2
        local dx = hx - (e.x + e.w / 2)
        if abs(dx) > 3 then
            local dir = (dx < 0) and -1 or 1
            e.dir = dir
            local nx = e.x + dir * 42 * dt
            local c = floor((nx + e.w / 2 + dir * e.w / 2) / T) + 1
            local sf = N.superficie(c)
            if sf and (sf - 1) * T == e.sueloY then e.x = nx end
        end
        e.y = e.sueloY + 2
        e.pt = (e.pt or 0) - dt
        if e.pt <= 0 and e.x > G.cam - 10 and e.x < G.cam + W then
            e.pt = 0.12
            P.part(e.x + e.w / 2 + (rnd() - 0.5) * 8, e.sueloY - 1, (rnd() - 0.5) * 40, -40, 0.35, N.tema.pal[1], 1, 200)
        end
        if abs(dx) < 10 and e.t > 1.0 then
            e.estado = 1; e.vy = -290; e.visible = true; e.y = e.sueloY - e.h
            P.chispas(e.x + e.w / 2, e.sueloY, 8, N.tema.pal[1], 70); SND.tocar("golpe")
        end
    else
        e.vy = e.vy + GRAV * 0.8 * dt
        e.y = e.y + e.vy * dt
        if e.vy > 0 and e.y >= e.sueloY - e.h + 4 then e.estado = 0; e.t = 0; e.visible = false end
    end
end
-- MONO BUMERAN: vuela a tu lado y te lanza un bumeran que regresa a su mano
function COMP.bumeran(e, d, dt)
    local hx = HE.x + HE.w / 2
    local lado = (e.x + e.w / 2 < hx) and -1 or 1
    local tx = hx + lado * 70 - e.w / 2
    e.x = U.acercar(e.x, U.clamp(tx, G.cam, G.cam + W - e.w), 35 * dt)
    e.y = e.y0 + sin(e.t * 2.2) * 8
    e.dir = (hx < e.x + e.w / 2) and -1 or 1
    local vivo = e.bum and e.bum.activo and e.bum.dueno == e
    if not vivo and e.t > 2.4 then
        e.t = 0; e.pose = 0.25
        local b = BL.enemiga("shuriken", e.x + e.w / 2, e.y + e.h / 2, e.dir * 170, 0, d.dano)
        if b then b.dueno = e; b.pared = false; b.vida = 4; e.bum = b end
        SND.tocar("shuri")
    end
end
-- MINI OVNI: desaparece y aparece junto a ti para disparar
function COMP.ovni(e, d, dt)
    local hx, hy = HE.centro()
    if e.estado == 0 then
        e.visible = true
        e.y = e.y0 + sin(e.t * 3) * 3
        e.x = e.x + ((hx < e.x + e.w / 2) and -1 or 1) * 18 * dt
        if e.t > 1.8 then e.estado = 1; e.t = 0; P.chispas(e.x + e.w / 2, e.y + e.h / 2, 5, C.cian, 50) end
    elseif e.estado == 1 then
        e.visible = false
        if e.t > 0.35 then
            local lado = (rnd() < 0.5) and -1 or 1
            e.x = U.clamp(hx + lado * 50 - e.w / 2, G.cam + 4, G.cam + W - e.w - 4)
            e.y0 = U.clamp(hy - 46, 18, FILAS * T - 60); e.y = e.y0
            e.estado = 2; e.t = 0; e.visible = true
            P.chispas(e.x + e.w / 2, e.y + e.h / 2, 5, C.cian, 50)
        end
    else
        e.dir = (hx < e.x + e.w / 2) and -1 or 1
        if e.t > 0.35 then
            local x, y = e.x + e.w / 2, e.y + e.h
            local vx, vy = BL.apuntar(x, y, 110)
            BL.enemiga("e", x, y, vx, vy, d.dano)
            e.estado = 0; e.t = 0
        end
    end
end
-- BLOQUE APLASTA: espera arriba, tiembla y cae cuando pasas debajo
function COMP.aplasta(e, d, dt)
    local hx = HE.x + HE.w / 2
    local cx = e.x + e.w / 2
    if e.estado == 0 then
        e.y = e.y0
        e.x = U.clamp(U.acercar(e.x, hx - e.w / 2, 16 * dt), e.x0 - 40, e.x0 + 40)
        if abs(hx - cx) < 14 and HE.y > e.y and e.t > 0.5 then e.estado = 1; e.t = 0; e.xb = e.x end
    elseif e.estado == 1 then
        e.x = e.xb + ((floor(e.t * 30) % 2 == 0) and -1 or 1)
        if e.t > 0.35 then e.x = e.xb; e.estado = 2; e.t = 0; e.vy = 0 end
    elseif e.estado == 2 then
        e.vy = min(MAXCAE, e.vy + GRAV * 1.2 * dt)
        if U.moverY(e, e.vy * dt, true) == "suelo" then
            e.estado = 3; e.t = 0; e.vy = 0
            if e.x > G.cam - 16 and e.x < G.cam + W then G.temblor = 0.15; SND.tocar("golpe") end
            P.chispas(cx, e.y + e.h, 6, C.grisC, 60)
        end
        if e.y > FILAS * T + 10 then e.activo = false end
    elseif e.estado == 3 then
        if e.t > 0.8 then e.estado = 4; e.t = 0 end
    else
        e.y = e.y - 40 * dt
        if e.y <= e.y0 then e.y = e.y0; e.estado = 0; e.t = 0 end
    end
end
EN.COMP = COMP
function EN.actualizar(dt)
    for i = 1, #P.ene do
        local e = P.ene[i]
        if e.activo then
            e.golpe = max(0, e.golpe - dt)
            if e.pose then e.pose = e.pose - dt; if e.pose <= 0 then e.pose = nil end end
            if e.helado > 0 then e.helado = e.helado - dt
            else
                e.t = e.t + dt
                local f = COMP[e.comp]
                if f then f(e, e.d, dt) end
            end
            if e.activo and e.visible and not HE.muerto and U.choca(e, HE) then HE.danar(e.d.dano) end
            if e.activo and (e.x < G.cam - 120 or e.x > G.cam + W + 120) and not e.sp then e.activo = false end
        end
    end
end
function EN.limpiar() for i = 1, #P.ene do P.ene[i].activo = false end end

-- ------------------------------------------------------------------ objetos: recoger
function P.actualizarItems(dt)
    local hx, hy = HE.centro()
    for i = 1, #P.items do
        local it = P.items[i]
        if it.activo then
            it.t = it.t + dt
            if not it.fijo then
                it.vida = it.vida - dt
                if it.vida <= 0 then it.activo = false end
                it.vy = min(MAXCAE, it.vy + GRAV * dt)
                if U.moverY(it, it.vy * dt, true) == "suelo" then it.vy = 0 end
                if it.y > FILAS * T + 10 then it.activo = false end
            end
            if save.iman > 0 and (it.id == "tornillo" or it.id == "tornilloG") then
                local dx, dy = hx - (it.x + it.w / 2), hy - (it.y + it.h / 2)
                if dx * dx + dy * dy < 60 * 60 then it.x = it.x + U.signo(dx) * 90 * dt; it.y = it.y + U.signo(dy) * 90 * dt; it.vy = 0 end
            end
            if it.activo and not HE.muerto and U.choca(it, HE) then P.recoger(it) end
        end
    end
end
function P.recoger(it)
    it.activo = false
    if it.fijo and it.idx then N.recogidos[it.idx] = true end
    local id = it.id
    if id == "vidaC" or id == "vidaG" then
        HE.llenar = max(HE.llenar, (id == "vidaC") and 4 or 12); HE.llenarT = 0; SND.tocar("item")
    elseif id == "armaC" or id == "armaG" then
        local n = (id == "armaC") and 4 or 12
        local a = HE.arma or 0
        if a == 0 then
            local menor, cual = 99, nil
            -- for k = 1, 8 do ... (antes)
            for k = 1, NARMAS do if S.tieneArma(k) and HE.energia[k] < menor then menor, cual = HE.energia[k], k end end
            a = cual
        end
        if a then HE.energia[a] = min(ENERGIA_MAX, HE.energia[a] + n) end
        SND.tocar("item")
    elseif id == "uno" then
        save.vidas = min(9, save.vidas + 1); SND.tocar("vida"); avisar("VIDA EXTRA!", C.verde, 1.2)
    elseif id == "bateria" then
        if save.baterias < 4 then save.baterias = save.baterias + 1 else save.tornillos = min(9999, save.tornillos + 10) end
        SND.tocar("vida")
    elseif id == "tornillo" or id == "tornilloG" then
        local n = (id == "tornillo") and 1 or 5
        save.tornillos = min(9999, save.tornillos + n); save.total = save.total + n
        SND.tocar("tornillo")
        if save.total >= 300 then medalla("rico") end
    elseif id == "engrane" then
        N.engrane = true; SND.tocar("vida"); avisar("ENGRANE DORADO!", C.dorado, 1.8)
        medalla("engrane")
    end
end
function P.limpiarItems() for i = 1, #P.items do P.items[i].activo = false end end
function BL.limpiar(soloEnemigas)
    for i = 1, #P.balas do local b = P.balas[i]; if not soloEnemigas or not b.amigo then b.activo = false end end
end

-- ------------------------------------------------------------------ peligros del tema
function N.peligroActivo(p)
    local t = (N.tNivel + p.fase) % p.ciclo
    return t >= p.off, t >= p.off - 0.35
end
function N.actualizarPeligros(dt)
    local cam = G.cam
    for _, p in ipairs(N.peligros) do
        if p.x + p.w > cam - 30 and p.x < cam + W + 30 then
            if p.tipo == "sierra" then
                p.x = p.x + p.vx * dt
                if p.x < p.xa then p.x = p.xa; p.vx = -p.vx elseif p.x > p.xb then p.x = p.xb; p.vx = -p.vx end
                p.on = true
            else
                local on, aviso = N.peligroActivo(p)
                if on and not p.on and p.x > cam - 8 and p.x < cam + W then SND.tocar((p.tipo == "geiser") and "fuego" or "rayo") end
                p.on = on; p.aviso = aviso and not on
            end
            if p.on and not HE.muerto and U.chocaR(HE, p.x, p.y, p.w, p.h) then HE.danar(p.dano) end
        end
    end
end


-- =====================================================================
-- JEFES y MINI JEFES
-- =====================================================================
JF.b = {activo = false}
local ACC = {}
JF.ACC = ACC
function JF.mirar(b) b.dir = (HE.x + HE.w / 2 < b.x + b.w / 2) and -1 or 1 end
-- fisica simple dentro del cuarto; devuelve true si choco con una pared
function JF.fis(b, dt, vuela)
    local choco = false
    if not vuela then b.vy = min(300, b.vy + 780 * dt) end
    b.x = b.x + b.vx * dt
    if b.x < JF.x0 then b.x = JF.x0; choco = true elseif b.x > JF.x1 - b.w then b.x = JF.x1 - b.w; choco = true end
    b.y = b.y + b.vy * dt
    b.suelo = false
    if b.y + b.h >= JF.piso then b.y = JF.piso - b.h; b.vy = 0; b.suelo = true end
    if b.y < JF.techo then b.y = JF.techo; if b.vy < 0 then b.vy = 0 end end
    return choco
end
function JF.iniciar(tipo, id, x0, x1, piso)
    local b = JF.b
    for k in pairs(b) do b[k] = nil end
    b.activo = true; b.tipo = tipo; b.id = id
    local def
    if tipo == "mini" then def = MINIS[id]; b.spr = "m_" .. id; b.hpMax = def.hp; b.nombre = def.nombre
    else def = JEFES[id]; b.spr = "j_" .. id; b.hpMax = floor(28 * DIFS[save.dif].jefeHp + 0.5); b.nombre = def.nombre end
    b.def = def; b.w, b.h = def.w, def.h
    JF.x0, JF.x1, JF.piso, JF.techo = x0, x1, piso, 18
    b.x = (tipo == "mini") and (x1 - b.w - 30) or (x1 - b.w - 22)
    b.y = JF.techo
    b.hp = 0; b.intro = 0; b.dir = -1; b.vx, b.vy = 0, 0; b.ai = 1; b.at = 0; b.ini = true; b.estado = 0
    b.inv = 0; b.golpe = 0; b.aturdido = 0; b.pose = 0; b.oculto = false; b.alfa = 1; b.mt = 0; b.suelo = false
    b.vuelaBase = def.vuela or def.mov == "flota"
    if id == 12 and tipo ~= "mini" then b.escudos = true; b.angE = 0; b.rE = 18 end
    G.bloqueo = true
    SND.tocar("alarma")
    -- if tipo ~= "mini" then MUS.tocar((id >= 10) and "final" or "jefe") end (antes)
    if tipo ~= "mini" then MUS.tocar(((id >= 10 and id <= 12) or id == 16) and "final" or "jefe") end
end
function JF.golpear(b, bala)
    if b.inv > 0 or b.oculto or b.intro or b.muerto then
        SND.tocar("inmune")
        if not bala.perfora then
            local nb = BL.nueva("bala", true, bala.x, bala.y, -bala.vx * 0.5, -150)
            if nb then nb.vida = 0.3; nb.dano = 0 ; nb.grupo = "rebote" end
        end
        return
    end
    local d, debil = JF.calcDano(b, bala)
    b.hp = b.hp - d
    b.golpe = 0.1
    b.inv = (b.tipo == "mini") and 0.12 or 0.5
    if debil then
        b.aturdido = 0.45; N.usoDebil = true; medalla("debil")
        P.chispas(b.x + b.w / 2, b.y + b.h / 2, 10, ARMAS[bala.arma].col, 90)
    end
    SND.tocar("golpe")
    if b.hp <= 0 then JF.morir(b) end
end
function JF.calcDano(b, bala)
    if b.tipo == "mini" then return min(bala.dano, 4), false end
    if bala.arma and bala.arma > 0 then
        if bala.arma == b.def.debil then return 4, true end
        return 1, false
    end
    return max(1, min(bala.dano, 3)), false
end
function JF.morir(b)
    b.muerto = 0; b.hp = 0; b.sigExp = 0
    BL.limpiar(true)
    for i = 1, #P.ene do local e = P.ene[i]; if e.activo and not e.sp then e.activo = false end end
    HE.ext = 0
    SND.tocar("boomG")
    G.flash = 0.15
end
function JF.bloqueaEscudo(bala)
    local b = JF.b
    for k = 0, 3 do
        local a = b.angE + k * PI / 2
        local sx, sy = b.x + b.w / 2 + cos(a) * b.rE - 5, b.y + b.h / 2 + sin(a) * b.rE - 5
        if U.chocaR(bala, sx, sy, 10, 10) then
            P.chispas(sx + 5, sy + 5, 3, C.morado, 40); SND.tocar("inmune")
            return true
        end
    end
    return false
end
function JF.disparo(b, kind)
    local bx, by = b.x + b.w / 2 + b.dir * b.w * 0.4, b.y + b.h * 0.45
    local hx, hy = HE.centro()
    if kind == "fuego" then local vx, vy = BL.apuntar(bx, by, 120); BL.enemiga("fuego", bx, by, vx, vy, 3)
    elseif kind == "arco" then local o = BL.enemiga("arco", bx, by, U.clamp((hx - bx) / 1.0, -150, 150), -260, 3); if o then o.grav = 480 end
    elseif kind == "rayo" then local vx, vy = BL.apuntar(bx, by, 115); BL.enemiga("rayo", bx, by, vx, vy, 3)
    elseif kind == "hielo3" then
        local vx, vy = BL.apuntar(bx, by, 130); local a = atan2(vy, vx)
        for k = -1, 1 do BL.enemiga("hielo", bx, by, cos(a + k * 0.25) * 130, sin(a + k * 0.25) * 130, 3) end
    elseif kind == "tornado" then local o = BL.enemiga("tornado", bx, JF.piso - 9, b.dir * 75, 0, 3); if o then o.pared = false; o.vida = 4 end
    elseif kind == "pluma" then
        local vx, vy = BL.apuntar(bx, by, 140); local a = atan2(vy, vx)
        for k = -1, 1 do BL.enemiga("pluma", bx, by, cos(a + k * 0.22) * 140, sin(a + k * 0.22) * 140, 2) end
    elseif kind == "taladro" then BL.enemiga("taladro", bx, min(hy, JF.piso - 10), b.dir * 40, 0, 3)
    elseif kind == "laser" then
        local l = BL.enemiga("laserE", bx, by, 0, 0, 4)
        if l then l.x = JF.x0; l.w = JF.x1 - JF.x0; l.y = by - 2; l.h = 4; l.vida = 0.95; l.pared = false; SND.tocar("laser") end
    elseif kind == "bola3" then
        local vx, vy = BL.apuntar(bx, by, 100); local a = atan2(vy, vx)
        for k = -1, 1 do BL.enemiga("eG", bx, by, cos(a + k * 0.3) * 100, sin(a + k * 0.3) * 100, 3) end
    elseif kind == "shuriken" then
        local o = BL.enemiga("shuriken", bx, by, b.dir * 170, (hy - by) * 0.6, 3)
        if o then o.dueno = b; o.pared = false; o.vida = 4 end
    elseif kind == "burbuja" then local o = BL.enemiga("burbuja", bx, by, b.dir * (70 + rnd() * 40), -60, 3); if o then o.grav = 300; o.vida = 4 end
    elseif kind == "tinta" then local vx, vy = BL.apuntar(bx, by, 120); BL.enemiga("tinta", bx, by, vx, vy, 3)
    elseif kind == "anillo" then
        b.giro = (b.giro or 0) + 0.39
        for k = 0, 7 do local a = k * PI / 4 + b.giro; BL.enemiga("e", b.x + b.w / 2, b.y + b.h / 2, cos(a) * 85, sin(a) * 85, 3) end
    -- disparos de los jefes del MUNDO ESTELAR
    elseif kind == "coco" then local o = BL.enemiga("coco", bx, by, U.clamp((hx - bx) / 0.9, -160, 160), -240, 3); if o then o.grav = 480 end
    elseif kind == "aguijon" then
        local vx, vy = BL.apuntar(bx, by, 165); local a = atan2(vy, vx)
        for k = -1, 1, 2 do BL.enemiga("pua", bx, by, cos(a + k * 0.12) * 165, sin(a + k * 0.12) * 165, 3) end
    elseif kind == "globo" then
        local o = BL.enemiga("globo", bx, by, b.dir * 40, -40, 3)
        if o then o.disparable = true; o.vida = 5; o.pared = false end
    end
end

-- ------------------------------------------------------------------ acciones de los jefes
function ACC.esperar(b, a, dt) JF.fis(b, dt, b.vuelaAhora); return b.at >= a[2] end
function ACC.saltar(b, a, dt)
    if b.ini then
        b.ini = false; JF.mirar(b); b.vuelaAhora = false
        b.vy = -285; b.vx = U.clamp((HE.x + HE.w / 2 - (b.x + b.w / 2)) / 0.73, -130, 130); b.suelo = false; b.pose = 0.3
    end
    JF.fis(b, dt)
    if b.suelo and b.at > 0.15 then b.vx = 0; return true end
end
function ACC.pisoton(b, a, dt)
    if b.ini then b.ini = false; b.vuelaAhora = false; b.vy = -320; b.vx = 0; b.suelo = false; b.pose = 0.5 end
    JF.fis(b, dt)
    if b.suelo and b.at > 0.15 then
        for d = -1, 1, 2 do
            local o = BL.enemiga("onda", b.x + b.w / 2 + d * (b.w / 2), JF.piso - 6, d * 105, 0, 4)
            if o then o.pared = false end
        end
        G.temblor = 0.3; SND.tocar("boom")
        return true
    end
end
function ACC.disparar(b, a, dt)
    if b.ini then b.ini = false; b.cont = 0; b.sig = 0.15; JF.mirar(b) end
    JF.fis(b, dt, b.vuelaAhora)
    b.sig = b.sig - dt
    if b.sig <= 0 and b.cont < a[3] then
        b.cont = b.cont + 1
        b.sig = a[4] * ((b.hp < b.hpMax * 0.4) and 0.75 or 1)
        JF.mirar(b); JF.disparo(b, a[2]); b.pose = 0.25
    end
    return b.cont >= a[3] and b.sig <= 0
end
function ACC.volar(b, a, dt)
    if b.ini then
        b.ini = false; b.vuelaAhora = true; b.vy = 0; b.vx = 0
        local mitad = (JF.x0 + JF.x1) / 2
        b.tx = (HE.x < mitad) and (JF.x1 - b.w - 12 - rnd() * 40) or (JF.x0 + 12 + rnd() * 40)
        b.ty = max(JF.techo + 4, JF.piso - b.h - 26 - rnd() * 18)
    end
    local dx, dy = b.tx - b.x, b.ty - b.y
    local d = sqrt(dx * dx + dy * dy)
    JF.mirar(b)
    if d < 3 or b.at > 2.2 then return true end
    b.x = b.x + dx / d * 115 * dt; b.y = b.y + dy / d * 115 * dt
end
function ACC.picada(b, a, dt)
    if b.ini then
        b.ini = false; b.vuelaAhora = true
        local vx, vy = BL.apuntar(b.x + b.w / 2, b.y + b.h / 2, 190)
        b.vx, b.vy = vx, max(70, vy); b.pose = 0.6
    end
    b.x = U.clamp(b.x + b.vx * dt, JF.x0, JF.x1 - b.w); b.y = b.y + b.vy * dt
    if b.y + b.h >= JF.piso then b.y = JF.piso - b.h; G.temblor = 0.1; return true end
    return b.at > 1.4
end
function ACC.caer(b, a, dt)
    if b.ini then b.ini = false; b.vy = 0; b.vx = 0; b.vuelaAhora = false; b.hilo = false end
    JF.fis(b, dt)
    if b.suelo then G.temblor = 0.15; return true end
end
function ACC.correr(b, a, dt)
    if b.ini then b.ini = false; b.vuelaAhora = false; JF.mirar(b); b.vx = b.dir * 150; b.pose = 0.4 end
    local choco = JF.fis(b, dt)
    if b.id == 3 and rnd() < 0.5 then P.part(b.x + b.w / 2, JF.piso - 2, -b.dir * 30, -20, 0.4, C.cian, 1, 60) end
    if choco or b.at > 2.5 then b.vx = 0; return true end
end
function ACC.lluvia(b, a, dt)
    if b.ini then b.ini = false; b.cont = 0; b.sig = 0.1; b.pose = 0.4 end
    JF.fis(b, dt, b.vuelaAhora)
    b.sig = b.sig - dt
    if b.sig <= 0 and b.cont < a[3] then
        b.cont = b.cont + 1; b.sig = 0.32
        local x = U.clamp(HE.x + HE.w / 2 + (rnd() - 0.5) * 100, JF.x0 + 8, JF.x1 - 8)
        local o = BL.enemiga(a[2], x, JF.techo + 4, 0, 30, 3)
        if o then o.grav = 380; o.disparable = (a[2] == "tornillo") end
    end
    return b.cont >= a[3] and b.sig <= -0.3
end
function ACC.pilar(b, a, dt)
    if b.ini then
        b.ini = false
        for k = 1, a[2] do
            local x = U.clamp(HE.x + HE.w / 2 + (k - 1) * 48 * ((k % 2 == 0) and 1 or -1), JF.x0 + 6, JF.x1 - 6)
            local p = BL.enemiga("pilar", x, 0, 0, 0, 4)
            if p then p.x = x - 4; p.w = 8; p.y = JF.techo; p.h = JF.piso - JF.techo; p.vida = 1.1; p.pared = false end
        end
        b.pose = 0.5; SND.tocar("rayo")
    end
    JF.fis(b, dt, b.vuelaAhora)
    return b.at > 1.25
end
function ACC.viento(b, a, dt)
    JF.fis(b, dt, b.vuelaAhora)
    local dir = (HE.x > b.x) and 1 or -1
    HE.ext = dir * 55
    b.pose = 0.1
    if rnd() < 0.6 then P.part(G.cam + rnd() * W, 20 + rnd() * 170, dir * 180, 0, 0.5, C.blanco, 1, 0) end
    if b.at >= a[2] then HE.ext = 0; return true end
end
function ACC.excavar(b, a, dt)
    if b.ini then b.ini = false; b.estado = 0; b.vuelaAhora = false end
    if b.estado == 0 then
        b.oculto = true; b.y = b.y + 60 * dt
        if rnd() < 0.5 then P.part(b.x + b.w / 2, JF.piso - 1, (rnd() - 0.5) * 80, -60, 0.4, C.cafe, 2, 300) end
        if b.at > 0.4 then b.estado = 1 end
    elseif b.estado == 1 then
        local tx = HE.x + HE.w / 2 - b.w / 2
        b.x = U.clamp(U.acercar(b.x, tx, 130 * dt), JF.x0, JF.x1 - b.w)
        if rnd() < 0.5 then P.part(b.x + b.w / 2, JF.piso - 1, (rnd() - 0.5) * 60, -50, 0.35, C.cafe, 2, 300) end
        if b.at > 1.5 then
            b.estado = 2; b.y = JF.piso - b.h; b.vy = -330; b.oculto = false; b.suelo = false; b.pose = 0.4
            P.chispas(b.x + b.w / 2, JF.piso, 12, C.cafe, 90); SND.tocar("golpe")
        end
    else
        JF.fis(b, dt)
        if b.suelo then return true end
    end
end
function ACC.colgar(b, a, dt)
    if b.ini then b.ini = false; b.estado = 0; b.vuelaAhora = true; b.tx = JF.x0 + 16 + rnd() * (JF.x1 - JF.x0 - 32 - b.w); b.vx, b.vy = 0, 0 end
    b.hilo = true
    if b.estado == 0 then
        b.y = U.acercar(b.y, JF.techo, 130 * dt); b.x = U.acercar(b.x, b.tx, 100 * dt)
        if b.y <= JF.techo + 0.5 and abs(b.x - b.tx) < 1 then b.estado = 1 end
    else
        local meta = JF.piso - b.h - 3
        b.y = U.acercar(b.y, meta, 75 * dt)
        JF.mirar(b)
        if b.y >= meta then return true end
    end
end
function ACC.invocar(b, a, dt)
    if b.ini then
        b.ini = false
        for k = 1, a[3] do
            local e = EN.crear(a[2], U.clamp(b.x + b.w / 2 + (k - 1.5) * 30, JF.x0 + 8, JF.x1 - 8), JF.piso, 0, nil)
            if e then e.y = b.y + b.h; e.estado = 1; e.vy = 0; e.sinPremio = true end
        end
    end
    JF.fis(b, dt, b.vuelaAhora)
    return b.at > 0.6
end
function ACC.teleport(b, a, dt)
    if b.ini then b.ini = false; b.estado = 0; b.vuelaAhora = false end
    if b.estado == 0 then
        b.oculto = true; b.alfa = max(0, 1 - b.at / 0.35)
        if b.at > 0.35 then
            b.estado = 1
            local lado = (rnd() < 0.5) and -1 or 1
            local x = HE.x + lado * 64
            if x < JF.x0 + 4 or x > JF.x1 - b.w - 4 then x = HE.x - lado * 64 end
            b.x = U.clamp(x, JF.x0 + 4, JF.x1 - b.w - 4); b.y = JF.piso - b.h; b.vx, b.vy = 0, 0
            JF.mirar(b)
        end
    else
        b.alfa = min(1, (b.at - 0.35) / 0.3)
        if b.at > 0.65 then b.oculto = false; b.alfa = 1; return true end
    end
end
function ACC.rebotar(b, a, dt)
    if b.ini then b.ini = false; b.vuelaAhora = true; b.vx = ((HE.x > b.x) and 1 or -1) * 95; b.vy = 80 end
    b.x = b.x + b.vx * dt; b.y = b.y + b.vy * dt
    if b.x < JF.x0 then b.x = JF.x0; b.vx = abs(b.vx) elseif b.x > JF.x1 - b.w then b.x = JF.x1 - b.w; b.vx = -abs(b.vx) end
    if b.y < JF.techo then b.y = JF.techo; b.vy = abs(b.vy) elseif b.y > JF.piso - b.h then b.y = JF.piso - b.h; b.vy = -abs(b.vy); G.temblor = 0.08 end
    if b.at >= a[2] then b.vx, b.vy = 0, 0; return true end
end
function ACC.caminar(b, a, dt)
    if b.ini then b.ini = false; b.vuelaAhora = false end
    JF.mirar(b)
    b.vx = b.dir * 28
    JF.fis(b, dt)
    b.pose = ((b.at * 3) % 1 < 0.5) and 0.05 or 0
    if b.at >= a[2] then b.vx = 0; return true end
end
function ACC.misiles(b, a, dt)
    if b.ini then b.ini = false; b.cont = 0; b.sig = 0 end
    JF.fis(b, dt, b.vuelaAhora)
    b.sig = b.sig - dt
    if b.sig <= 0 and b.cont < a[2] then
        b.cont = b.cont + 1; b.sig = 0.45; b.pose = 0.3
        local o = BL.enemiga("homing", b.x + b.w / 2, b.y + 4, (rnd() - 0.5) * 80, -90, 3)
        if o then o.disparable = true; o.vida = 3.6; o.pared = false end
        SND.tocar("taladro")
    end
    return b.cont >= a[2] and b.sig <= 0
end
function ACC.bombas(b, a, dt)
    if b.ini then
        b.ini = false; b.vuelaAhora = true; b.cont = 0
        b.tx = (b.x + b.w / 2 < (JF.x0 + JF.x1) / 2) and (JF.x1 - b.w - 6) or (JF.x0 + 6)
        b.paso = abs(b.tx - b.x) / (a[2] + 1); b.prox = b.paso
    end
    b.y = U.acercar(b.y, JF.techo + 4, 80 * dt)
    local antes = b.x
    b.x = U.acercar(b.x, b.tx, 85 * dt)
    b.prox = b.prox - abs(b.x - antes)
    if b.prox <= 0 and b.cont < a[2] then
        b.prox = b.paso; b.cont = b.cont + 1
        local o = BL.enemiga("bomba", b.x + b.w / 2, b.y + b.h, 0, 30, 3)
        if o then o.grav = 450 end
    end
    return abs(b.x - b.tx) < 1
end
function ACC.orbita(b, a, dt)
    if b.ini then b.ini = false; b.vuelaAhora = true end
    b.ang = (b.ang or 0) + dt * 1.3
    local cx, cy = (JF.x0 + JF.x1) / 2, JF.piso - 50
    b.x = U.acercar(b.x, cx + cos(b.ang) * 55 - b.w / 2, 90 * dt)
    b.y = U.acercar(b.y, cy + sin(b.ang) * 16 - b.h / 2, 90 * dt)
    return b.at >= a[2]
end

-- MONO GIGA se cuelga de una liana, se columpia y suelta cocos
function ACC.liana(b, a, dt)
    if b.ini then b.ini = false; b.vuelaAhora = true; b.vx, b.vy = 0, 0; b.sig = 0.5 end
    b.hilo = true
    local cx = (JF.x0 + JF.x1) / 2
    b.x = U.clamp(cx + sin(b.at * 2.0) * ((JF.x1 - JF.x0) / 2 - 24) - b.w / 2, JF.x0, JF.x1 - b.w)
    b.y = U.acercar(b.y, JF.techo + 22, 120 * dt)
    JF.mirar(b)
    b.sig = b.sig - dt
    if b.sig <= 0 then
        b.sig = 0.55; b.pose = 0.2
        local o = BL.enemiga("coco", b.x + b.w / 2, b.y + b.h, 0, 10, 3)
        if o then o.grav = 400 end
    end
    if b.at >= a[2] then b.hilo = false; b.vuelaAhora = false; return true end
end
-- REY COMETA: lluvia de meteoros en diagonal
function ACC.meteoros(b, a, dt)
    if b.ini then b.ini = false; b.cont = 0; b.sig = 0.1; b.pose = 0.4 end
    JF.fis(b, dt, b.vuelaAhora)
    b.sig = b.sig - dt
    if b.sig <= 0 and b.cont < a[2] then
        b.cont = b.cont + 1; b.sig = 0.3
        local lado = (b.cont % 2 == 0) and 1 or -1
        local x = U.clamp(HE.x + HE.w / 2 - lado * (40 + rnd() * 50), JF.x0 + 6, JF.x1 - 6)
        local o = BL.enemiga("meteoro", x, JF.techo + 4, lado * 60, 70, 3)
        if o then o.grav = 150 end
    end
    return b.cont >= a[2] and b.sig <= -0.3
end
-- REY COMETA: se pone a tu altura y cruza el cuarto como cometa
function ACC.cometa(b, a, dt)
    if b.ini then
        b.ini = false; b.vuelaAhora = true; b.estado = 0
        b.lado = (HE.x + HE.w / 2 < (JF.x0 + JF.x1) / 2) and 1 or -1
        b.tx = (b.lado > 0) and (JF.x1 - b.w - 4) or (JF.x0 + 4)
        b.ty = U.clamp(HE.y + HE.h - b.h, JF.techo, JF.piso - b.h)
    end
    if b.estado == 0 then
        local dx, dy = b.tx - b.x, b.ty - b.y
        local d = sqrt(dx * dx + dy * dy)
        if d < 3 or b.at > 1.6 then b.estado = 1; b.vx = -b.lado * 230; b.pose = 1.5; b.dir = -b.lado; SND.tocar("viento")
        else b.x = b.x + dx / d * 140 * dt; b.y = b.y + dy / d * 140 * dt end
    else
        b.x = b.x + b.vx * dt
        if rnd() < 0.7 then P.part(b.x + b.w / 2 - b.dir * 12, b.y + 6 + rnd() * (b.h - 12), -b.dir * 40, 0, 0.4, (rnd() < 0.5) and C.naranja or C.amarillo, 2, 0) end
        if b.x <= JF.x0 or b.x >= JF.x1 - b.w or b.at > 4 then
            b.x = U.clamp(b.x, JF.x0, JF.x1 - b.w); b.vx = 0; G.temblor = 0.15
            return true
        end
    end
end

-- ------------------------------------------------------------------ mini jefes
function JF.miniAtaque(b)
    local d = b.def
    JF.mirar(b)
    b.pose = 0.3
    if d.ataque == "arco" then for k = 0, 1 do JF.disparo(b, "arco") end
    elseif d.ataque == "apuntado" then JF.disparo(b, "bola3")
    elseif d.ataque == "hielo" then JF.disparo(b, "hielo3")
    elseif d.ataque == "bomba" then local o = BL.enemiga("bomba", b.x + b.w / 2, b.y + b.h, 0, 20, 3); if o then o.grav = 450 end
    elseif d.ataque == "laser" then
        local bx, by = b.x + b.w / 2, b.y + b.h / 2
        for k = 0, 2 do local vx, vy = BL.apuntar(bx, by, 120 + k * 25); BL.enemiga("eG", bx, by, vx, vy, 3) end
    else
        local bx, by = b.x + b.w / 2, b.y + b.h / 2
        local vx, vy = BL.apuntar(bx, by, 90); local a = atan2(vy, vx)
        for k = -2, 2 do BL.enemiga("e", bx, by, cos(a + k * 0.3) * 90, sin(a + k * 0.3) * 90, 3) end
    end
end
function JF.mini(b, dt)
    local d = b.def
    b.mt = b.mt + dt
    local hx = HE.x + HE.w / 2
    if d.mov == "salta" then
        JF.fis(b, dt)
        if b.suelo then
            b.vx = 0
            if b.mt > 1.2 then
                b.mt = 0; JF.mirar(b); b.vy = -260; b.vx = U.clamp((hx - (b.x + b.w / 2)) / 0.7, -90, 90); b.suelo = false
                JF.miniAtaque(b)
            end
        end
    elseif d.mov == "carga" then
        local choco = JF.fis(b, dt)
        if b.estado == 0 then
            if b.mt > 1.1 then b.estado = 1; JF.mirar(b); b.vx = b.dir * 115; b.mt = 0; b.pose = 0.4 end
        elseif choco or b.mt > 1.8 then b.vx = 0; b.estado = 0; b.mt = 0; JF.miniAtaque(b) end
    elseif d.mov == "flota" then
        local tx = U.clamp(hx - b.w / 2 + sin(b.mt * 0.9) * 40, JF.x0, JF.x1 - b.w)
        b.x = U.acercar(b.x, tx, 45 * dt)
        b.y = max(JF.techo, JF.piso - b.h - 26 + sin(b.mt * 2) * 8)
        b.sig = (b.sig or 1.5) - dt
        if b.sig <= 0 then b.sig = 1.7; JF.miniAtaque(b) end
    else -- asoma
        if b.estado == 0 then
            b.oculto = true; b.y = JF.piso + 2
            b.x = U.clamp(U.acercar(b.x, hx - b.w / 2 + 30, 90 * dt), JF.x0, JF.x1 - b.w)
            if rnd() < 0.4 then P.part(b.x + b.w / 2, JF.piso - 1, (rnd() - 0.5) * 60, -50, 0.35, N.tema.pal[1], 2, 300) end
            if b.mt > 1.0 then b.estado = 1; b.mt = 0; b.oculto = false end
        elseif b.estado == 1 then
            b.y = U.acercar(b.y, JF.piso - b.h, 160 * dt)
            if b.y <= JF.piso - b.h then b.estado = 2; b.mt = 0; b.sig = 0.3 end
        elseif b.estado == 2 then
            b.sig = b.sig - dt
            if b.sig <= 0 then b.sig = 1.0; JF.miniAtaque(b) end
            if b.mt > 2.4 then b.estado = 3; b.mt = 0 end
        else
            b.y = b.y + 120 * dt
            if b.y > JF.piso then b.estado = 0; b.mt = 0 end
        end
    end
end

function JF.actualizar(dt)
    local b = JF.b
    if not b.activo then return end
    b.golpe = max(0, b.golpe - dt); b.inv = max(0, b.inv - dt); b.pose = max(0, b.pose - dt)
    if b.escudos then
        b.angE = b.angE + dt * 1.6
        local abierto = (b.at % 4) > 2.6 or b.aturdido > 0
        b.rE = U.acercar(b.rE, abierto and 32 or 18, 40 * dt)
    end
    if b.muerto then
        b.muerto = b.muerto + dt
        b.sigExp = b.sigExp - dt
        if b.sigExp <= 0 and b.muerto < 1.5 then
            b.sigExp = 0.1
            P.explo(b.x + rnd() * b.w - 8, b.y + rnd() * b.h - 8)
            SND.tocar("boom")
        end
        if b.muerto > ((b.tipo == "mini") and 1.0 or 1.8) then JF.fin(b) end
        return
    end
    if b.intro then
        b.intro = b.intro + dt
        local meta = b.vuelaBase and (JF.piso - b.h - 30) or (JF.piso - b.h)
        b.y = min(meta, b.y + 150 * dt)
        local dur = (b.tipo == "mini") and 0.4 or 0.6
        if b.intro > dur then
            local antes = b.hp
            b.hp = min(b.hpMax, b.hp + b.hpMax * dt / 0.7)
            if floor(antes / 2) ~= floor(b.hp / 2) then SND.tocar("llenar") end
        end
        if b.hp >= b.hpMax and b.y >= meta then b.intro = nil; G.bloqueo = false; b.vuelaAhora = b.vuelaBase; b.y = meta end
        return
    end
    if b.aturdido > 0 then
        b.aturdido = b.aturdido - dt
        if not b.vuelaAhora then JF.fis(b, dt) end
    elseif b.tipo == "mini" then
        JF.mini(b, dt)
    else
        local pat = b.def.patron
        local acc = pat[b.ai]
        b.at = b.at + dt
        local f = ACC[acc[1]]
        local fin = (not f) or f(b, acc, dt)
        if fin then b.ai = b.ai % #pat + 1; b.at = 0; b.ini = true end
    end
    if not b.oculto and not HE.muerto and U.choca(b, HE) then HE.danar(4) end
end
function JF.fin(b)
    b.activo = false
    if b.tipo == "mini" then
        N.arenaActiva.hecho = true
        N.arenaActiva = nil
        N.lock = nil; N.camPaneo = true
        P.item("vidaG", b.x + b.w / 2, b.y + b.h, false)
        P.item("tornilloG", b.x + b.w / 2 + 12, b.y + b.h, false)
        MUS.tocar(N.tema.mus)
        return
    end
    local c = N.cuarto
    if c.tipo == "rush" and N.rushIdx < 8 then
        N.rushIdx = N.rushIdx + 1
        N.rushEspera = 1.6
        P.item((save.dif == 1) and "vidaG" or "vidaC", HE.x + HE.w / 2 + ((HE.x > (JF.x0 + JF.x1) / 2) and -30 or 30), JF.piso, false)
        return
    end
    if c.tipo == "final" and b.id < 12 then
        N.rushEspera = 2.0
        N.finalSig = b.id + 1
        avisar((b.id == 10) and "TORNILLO ESCAPA EN SU PLATILLO!" or "EL NUCLEO DEL PROFESOR!", C.rojo, 2)
        return
    end
    N.ganar()
end


-- =====================================================================
-- FLUJO DEL NIVEL
-- =====================================================================
local SOLIDO_T = {[1] = true, [2] = true, [5] = true, [6] = true, [7] = true, [8] = true, [9] = true}
function N.superficieCerca(c)
    for d = 1, 6 do
        local s = N.superficie(c - d) or N.superficie(c + d)
        if s then return s end
    end
    return 21
end
function N.iniciar(nivel)
    N.construir(nivel)
    N.mapaBloques = {}
    for _, bq in ipairs(N.bloques) do
        for k = 0, 1 do N.t[bq.c + k][bq.r] = 10; N.mapaBloques[(bq.c + k) * 100 + bq.r] = bq end
        bq.on = false; bq.t0 = 0
    end
    for _, p in ipairs(N.plats) do p.x, p.y = p.x0, p.y0; p.dir = 1; p.espera = 0.3; p.dx, p.dy = 0, 0 end
    for i, p in ipairs(N.peligros) do
        local surf = N.superficie(p.c) or N.superficieCerca(p.c)
        local base = (surf - 1) * T
        p.base = base
        if p.tipo == "geiser" then p.x = (p.c - 1) * T + 1; p.w = 6; p.y = base - 44; p.h = 44; p.ciclo = 3.0; p.off = 2.1; p.dano = 4
        elseif p.tipo == "barrera" then p.x = (p.c - 1) * T + 2; p.w = 4; p.y = base - 48; p.h = 48; p.ciclo = 2.8; p.off = 1.6; p.dano = 4
        elseif p.tipo == "laserH" then p.x = (p.c - 1) * T; p.w = p.largo * T; p.y = base - 6 - p.dy * 7; p.h = 3; p.ciclo = 2.6; p.off = 1.6; p.dano = 4
        else p.xa = (p.c - 1) * T; p.xb = (p.c - 1 + p.largo) * T - 12; p.x = p.xa; p.y = base - 9; p.w = 12; p.h = 9; p.vx = 50; p.dano = 4; p.ciclo = 1; p.off = 0 end
        p.fase = (i * 0.7) % p.ciclo
        p.on = false
    end
    for _, sp in ipairs(N.spawns) do
        sp.x = (sp.c - 1) * T + T / 2
        sp.sueloY = ((N.superficie(sp.c) or N.superficieCerca(sp.c)) - 1) * T
        sp.estado = "listo"
    end
    for _, ck in ipairs(N.checks) do ck.x = (ck.c - 1) * T; ck.y = ((N.superficie(ck.c) or N.superficieCerca(ck.c)) - 1) * T end
    -- cuadros animados por columna
    N.anim = {}
    for c = 1, N.ancho do
        for r = 1, FILAS do
            local t = N.t[c][r]
            if t == 5 or t == 6 or t == 7 then N.anim[c] = N.anim[c] or {}; N.anim[c][#N.anim[c] + 1] = r end
        end
    end
    local pre = "t" .. nivel .. "_"
    N.q = {banda = {}, liq = {SPR[pre .. "liq1"].q, SPR[pre .. "liq2"].q}, apar = SPR[pre .. "apar"].q, puerta = SPR[pre .. "puerta"].q, plat = SPR[pre .. "plat"].q}
    for f = 1, 4 do N.q.banda[f] = SPR[pre .. "banda" .. f].q end
    N.pre = pre
    N.recogidos = {}
    N.checkActual = 0
    N.engrane, N.vidaPerdida, N.danado, N.danoJefe, N.usoDebil = false, false, false, false, false
    N.rushIdx = 0
    for _, a in ipairs(N.arenas) do a.hecho = false end
    N.crearLotes()
    ART.fondo(N.tema)
    N.reiniciar()
end
function N.crearLotes()
    if N.lotes then for _, l in ipairs(N.lotes) do l:release() end end
    N.lotes = {}
    for k = 1, math.ceil(N.ancho / 16) do N.rehacerChunk(k) end
end
function N.rehacerChunk(k)
    local l = N.lotes[k]
    if not l then l = lg.newSpriteBatch(ART.atlas, 16 * FILAS, "static"); N.lotes[k] = l else l:clear() end
    local pre = "t" .. N.temaI .. "_"
    local qTop, qFill, qPin, qEsc, qPlat, qHie, qRom = SPR[pre .. "top"].q, SPR[pre .. "fill"].q, SPR[pre .. "pin"].q, SPR[pre .. "esc"].q, SPR[pre .. "plat"].q, SPR[pre .. "hielo"].q, SPR[pre .. "rompe"].q
    for c = (k - 1) * 16 + 1, min(N.ancho, k * 16) do
        local col = N.t[c]
        for r = 1, FILAS do
            local t = col[r]
            local q
            -- if t == 1 then q = (r == 1 or SOLIDO_T[col[r - 1]] or col[r - 1] == 11) and qFill or qTop   (antes)
            if t == 1 then
                q = (r == 1 or SOLIDO_T[col[r - 1]] or col[r - 1] == 11) and qFill or qTop
                if ART.TEX and ART.TEX.listo then q = ART.TEX.variante(pre, q == qFill, c, r) or q end   -- (texturas) cada cuadro su dibujo (semilla fija)
            elseif t == 2 then q = qPin elseif t == 3 then q = qEsc elseif t == 4 then q = qPlat
            elseif t == 8 then q = qHie elseif t == 9 then q = qRom end
            if q then l:add(q, (c - 1) * T, (r - 1) * T) end
        end
    end
end
function N.rehacerLote(c) N.rehacerChunk(floor((c - 1) / 16) + 1) end
function N.reiniciar()
    EN.limpiar(); BL.limpiar(); P.limpiar(); P.limpiarItems()
    JF.b.activo = false; G.bloqueo = false; G.victoria = nil
    N.lock = nil; N.camPaneo = false; N.arenaActiva = nil; N.puertaActiva = nil; N.rushEspera = nil; N.finalSig = nil
    N.camMin, N.camMax = 0, N.camMaxBase
    for _, pu in ipairs(N.puertas) do pu.estado = "cerrada"; pu.usada = false; pu.abierta = 0 end
    for _, sp in ipairs(N.spawns) do sp.estado = "listo"; sp.e = nil end
    for i, it in ipairs(N.itemsFijos) do
        if not N.recogidos[i] then
            local surf = N.superficie(it.c) or N.superficieCerca(it.c)
            P.item(it.id, (it.c - 0.5) * T, (surf - 1) * T - it.dy * T - 1, true, i)
        end
    end
    local x, yS
    if N.checkActual > 0 then local ck = N.checks[N.checkActual]; x, yS = ck.x, ck.y
    else x = 2 * T; yS = ((N.superficie(3) or 21) - 1) * T end
    HE.reset(x, yS - 16)
    G.cam = U.clamp(x + 5 - W / 2, 0, N.camMax)
    N.tNivel = 0
    HE.ext = 0
    MUS.tocar(N.tema.mus)
    G.listo = 1.3
end
function N.trasMuerte()
    if save.vidas > 0 then
        save.vidas = save.vidas - 1
        N.reiniciar()
    else
        G.estado = "gameover"; G.menu.go = 1
        MUS.tocar(nil)
    end
    S.guardar()
end
function N.entrarCuarto()
    local c = N.cuarto
    local x0, x1, piso = c.x + T, c.x + 24 * T, (c.suelo - 1) * T
    N.danoJefe = false
    if c.tipo == "rush" then N.rushIdx = 1; JF.iniciar("jefe", 1, x0, x1, piso)
    elseif c.tipo == "final" then JF.iniciar("jefe", 10, x0, x1, piso)
    else JF.iniciar("jefe", c.id, x0, x1, piso) end
end
function N.puertasAct(dt)
    local pa = N.puertaActiva
    if pa then
        local px = (pa.c - 1) * T
        if pa.estado == "abriendo" then
            pa.t = pa.t + dt; pa.abierta = min(3, pa.t / 0.15)
            if pa.t >= 0.5 then pa.estado = "abierta" end
        elseif pa.estado == "abierta" then
            HE.auto = 1
            if HE.x > px + T + 2 and not N.camPaneo then pa.estado = "cerrando"; pa.t = 0; HE.auto = 0; SND.tocar("puerta") end
        else
            pa.t = pa.t + dt; pa.abierta = max(0, 3 - pa.t / 0.15); HE.auto = 0
            if pa.t >= 0.5 then
                pa.estado = "cerrada"; pa.usada = true; N.puertaActiva = nil; HE.auto = nil
                if pa == N.puertas[2] then N.entrarCuarto() end
            end
        end
        return
    end
    if HE.muerto or HE.esc then return end
    for i, pu in ipairs(N.puertas) do
        local px = (pu.c - 1) * T
        if pu.estado == "cerrada" and not pu.usada and HE.x + HE.w >= px - 0.6 and HE.x < px and HE.y + HE.h > (pu.r0 - 1) * T and IN.der then
            pu.estado = "abriendo"; pu.t = 0; N.puertaActiva = pu; HE.auto = 0; HE.terminarDesliz(); HE.carga = 0
            N.lock = px; N.camPaneo = true
            SND.tocar("puerta")
            BL.limpiar(true)
            break
        end
    end
end
function N.arenasAct()
    if N.arenaActiva or JF.b.activo then return end
    for _, a in ipairs(N.arenas) do
        if not a.hecho and HE.x > a.x + 6 * T and HE.x < a.x + 20 * T and not HE.muerto then
            N.arenaActiva = a; N.lock = a.x; N.camPaneo = true
            local surf = N.superficie(a.c0 + 3) or 21
            for i = 1, #P.ene do if P.ene[i].activo then P.ene[i].activo = false; if P.ene[i].sp then P.ene[i].sp.estado = "listo" end end end
            JF.iniciar("mini", a.id, a.x + 2, a.x + 25 * T - 2, (surf - 1) * T)
            MUS.tocar("jefe")
            break
        end
    end
end
function N.checksAct()
    for i, ck in ipairs(N.checks) do
        if i > N.checkActual and HE.x >= ck.x - 4 and not HE.muerto then
            N.checkActual = i
            SND.tocar("check")
            P.chispas(ck.x + 4, ck.y - 14, 8, C.verdeC, 50)
        end
    end
end
function N.camara(dt)
    local meta
    if N.lock then meta = N.lock else meta = U.clamp(HE.x + HE.w / 2 - W / 2, N.camMin, N.camMax) end
    if N.camPaneo then
        G.cam = U.acercar(G.cam, meta, 220 * dt)
        if abs(G.cam - meta) < 0.5 then G.cam = meta; N.camPaneo = false end
    else G.cam = meta end
end
function N.ganar()
    G.victoria = {t = 0}
    MUS.tocar(nil)
    SND.tocar("arma")
    BL.limpiar(true); EN.limpiar()
    HE.ext = 0
end
function N.completar()
    local nv = N.nivel
    local base = (nv - 1) * 3
    save.estrellas[base + 1] = true
    if not N.vidaPerdida then save.estrellas[base + 2] = true end
    if N.engrane then save.estrellas[base + 3] = true end
    if save.dif == 3 then medalla("dificil") end
    if not N.danoJefe then medalla("sindano") end
    save.tornillos = min(9999, save.tornillos + 20); save.total = save.total + 20
    G.victoria = nil
    if nv <= 8 then
        local nuevo = not save.jefes[nv]
        save.jefes[nv] = true
        local n = S.numJefes()
        if n >= 1 then medalla("jefe1") end
        if n >= 4 then medalla("jefe4") end
        if n >= 8 then medalla("jefe8") end
        if n >= 8 and save.extra >= 4 then medalla("armas12") end
        G.estado = "armaNueva"; G.armaNueva = nv; G.armaT = 0; G.armaRepetida = not nuevo
        HE.arma = nv
        MUS.tocar("menu")
    elseif nv == 9 then save.fortaleza = max(save.fortaleza, 1); medalla("fuerte1"); M.irSeleccion("FORTALEZA 1 SUPERADA!")
    elseif nv == 10 then save.fortaleza = max(save.fortaleza, 2); M.irSeleccion("FORTALEZA 2 SUPERADA!")
    -- else (antes)
    elseif nv == 11 then
        save.fortaleza = 3; save.final = true; medalla("campeon")
        G.estado = "final"; G.finT = 0; G.finPag = 1
        MUS.tocar("titulo")
    else
        -- MUNDO ESTELAR: cada nivel da un arma nueva
        local k = nv - 11
        local nuevo = save.extra < k
        save.extra = max(save.extra, k)
        if save.extra >= 4 then medalla("estelar") end
        if save.extra >= 4 and S.numJefes() >= 8 then medalla("armas12") end
        G.extraSel = min(save.extra + 1, 4)
        local a = 8 + k
        G.estado = "armaNueva"; G.armaNueva = a; G.armaT = 0; G.armaRepetida = not nuevo
        HE.arma = a
        MUS.tocar("menu")
    end
    if S.numEstrellas() >= 30 then medalla("estrellas") end
    local todos = true
    for i = 1, NIVELES do if not save.estrellas[(i - 1) * 3 + 3] then todos = false end end
    if todos then medalla("engranes") end
    if save.vencidos >= 200 then medalla("cazador") end
    S.guardar()
end
function N.actualizar(dt)
    IN.leer()
    N.tNivel = N.tNivel + dt
    if G.listo then G.listo = G.listo - dt; if G.listo <= 0 then G.listo = nil end end
    for _, bq in ipairs(N.bloques) do
        local on = ((N.tNivel - bq.fase) % bq.periodo) < 1.8
        if on and not bq.on then
            if U.chocaR(HE, (bq.c - 1) * T, (bq.r - 1) * T, 2 * T, T) then on = false
            else bq.t0 = N.tNivel; if (bq.c - 1) * T > G.cam - 16 and (bq.c - 1) * T < G.cam + W then SND.tocar("menu") end end
        end
        bq.on = on
    end
    for _, p in ipairs(N.plats) do
        local ox, oy = p.x, p.y
        if p.espera > 0 then p.espera = p.espera - dt
        elseif p.x0 ~= p.x1 then
            p.x = p.x + p.dir * p.vel * dt
            if p.x >= p.x1 then p.x = p.x1; p.dir = -1; p.espera = 0.5 elseif p.x <= p.x0 then p.x = p.x0; p.dir = 1; p.espera = 0.5 end
        else
            p.y = p.y - p.dir * p.vel * dt
            if p.y <= p.y1 then p.y = p.y1; p.dir = -1; p.espera = 0.9 elseif p.y >= p.y0 then p.y = p.y0; p.dir = 1; p.espera = 0.9 end
        end
        p.dx, p.dy = p.x - ox, p.y - oy
        if HE.plat == p and HE.enSuelo and not HE.muerto then U.moverX(HE, p.dx); HE.y = p.y - HE.h end
    end
    HE.actualizar(dt)
    N.puertasAct(dt)
    N.arenasAct()
    N.checksAct()
    EN.spawns()
    EN.actualizar(dt)
    JF.actualizar(dt)
    if N.rushEspera then
        N.rushEspera = N.rushEspera - dt
        if N.rushEspera <= 0 then
            N.rushEspera = nil
            local c = N.cuarto
            local id = N.finalSig or N.rushIdx
            N.finalSig = nil
            JF.iniciar("jefe", id, c.x + T, c.x + 24 * T, (c.suelo - 1) * T)
        end
    end
    BL.actualizar(dt)
    P.actualizarItems(dt)
    N.actualizarPeligros(dt)
    P.actualizar(dt)
    N.camara(dt)
    if G.victoria then
        local v = G.victoria
        v.t = v.t + dt
        if v.t > 2.8 then N.completar() end
    end
end

-- =====================================================================
-- DIBUJO
-- =====================================================================
local BQ = {}
function DIB.preparar()
    for tipo, nombre in pairs(BSPR) do
        if BANIM[tipo] then BQ[tipo] = {SPR[nombre .. "1"], SPR[nombre .. "2"]}
        else BQ[tipo] = {SPR[nombre], SPR[nombre]} end
    end
    BQ.homing = {SPR.b_misil, SPR.b_misil}
    for id, d in pairs(ENE) do d.sprs = {SPR["e_" .. id .. "1"], SPR["e_" .. id .. "2"]} end
    -- (3.0) optimizado: los dibujos que antes se buscaban armando su nombre en cada cuadro, ya quedan listos aqui
    DIB.qBoom = {SPR.x_boom1.q, SPR.x_boom2.q, SPR.x_boom3.q}
    DIB.qCheck = {SPR.i_check1.q, SPR.i_check2.q}
    DIB.sShuri = {SPR.b_shuri1, SPR.b_shuri2}
    DIB.estrellasFondo = {}
    local r = love.math.newRandomGenerator(5)
    for i = 1, 60 do DIB.estrellasFondo[i] = {r:random(0, 199), r:random(0, 199), r:random(1, 3)} end
end
local function rect(l, x, y, w, h, c, a)
    l:setColor(c[1], c[2], c[3], a or 1)
    l:add(SPR.pix.q, x, y, 0, w, h)
end
function DIB.llenarAnim(cam)
    -- local l = ART.loteAnim   (antes)
    local l = ART.lote   -- (2.0) optimizado: lo animado y los objetos van en el MISMO lote (una llamada menos a la tarjeta de video)
    l:clear()
    l:setColor(1, 1, 1, 1)
    local c0, c1 = floor(cam / T) + 1, floor((cam + W) / T) + 1
    local f4 = floor(N.tNivel * 12) % 4 + 1
    local f2 = floor(N.tNivel * 4) % 2 + 1
    for c = c0, c1 do
        local lst = N.anim[c]
        if lst then
            for i = 1, #lst do
                local r = lst[i]
                local t = N.t[c][r]
                local q
                if t == 5 then q = N.q.banda[5 - f4] elseif t == 6 then q = N.q.banda[f4] else q = N.q.liq[f2] end
                l:add(q, (c - 1) * T, (r - 1) * T)
            end
        end
    end
    for _, bq in ipairs(N.bloques) do
        local x = (bq.c - 1) * T
        if bq.on and x > cam - 16 and x < cam + W then
            local resta = 1.8 - (N.tNivel - bq.t0)
            if resta > 0.45 or floor(resta * 16) % 2 == 0 then
                l:setColor(1, 1, 1, 1)
                l:add(N.q.apar, x, (bq.r - 1) * T); l:add(N.q.apar, x + T, (bq.r - 1) * T)
            end
        end
    end
    l:setColor(1, 1, 1, 1)
    for _, pu in ipairs(N.puertas) do
        local x = (pu.c - 1) * T
        if x > cam - 8 and x < cam + W then
            for r = pu.r0, pu.r1 do if r - pu.r0 >= pu.abierta then l:add(N.q.puerta, x, (r - 1) * T) end end
        end
    end
    for _, p in ipairs(N.plats) do
        if p.x + p.w > cam and p.x < cam + W then
            for k = 0, 2 do l:add(N.q.plat, floor(p.x) + k * T, floor(p.y)) end
            if p.x0 == p.x1 then rect(l, floor(p.x) + 3, floor(p.y) + 6, 2, 2, C.grisO); rect(l, floor(p.x) + 19, floor(p.y) + 6, 2, 2, C.grisO); l:setColor(1, 1, 1, 1) end
        end
    end
    for _, p in ipairs(N.peligros) do
        if p.x + p.w > cam - 8 and p.x < cam + W + 8 then
            if p.tipo == "geiser" then
                rect(l, p.x - 1, p.base - 3, 8, 3, C.grisO)
                if p.on then
                    local f = floor(N.tNivel * 15) % 2
                    rect(l, p.x, p.y + f * 2, p.w, p.h - f * 2, C.naranja, 0.95)
                    rect(l, p.x + 1, p.y + 4 + f * 2, p.w - 2, p.h - 6, C.amarillo, 0.95)
                    rect(l, p.x + 2, p.y + 10, 2, p.h - 14, C.blanco, 0.8)
                elseif p.aviso then
                    rect(l, p.x + 1 + floor(N.tNivel * 20) % 4, p.base - 6, 1, 2, C.amarillo)
                end
            elseif p.tipo == "barrera" then
                rect(l, p.x - 2, p.y - 3, 8, 3, C.gris); rect(l, p.x - 2, p.base - 3, 8, 3, C.gris)
                if p.on then
                    rect(l, p.x, p.y, p.w, p.h, (floor(N.tNivel * 20) % 2 == 0) and C.amarillo or C.cian, 0.9)
                    rect(l, p.x + 1, p.y, 2, p.h, C.blanco, 0.9)
                elseif p.aviso and floor(N.tNivel * 16) % 2 == 0 then rect(l, p.x + 1, p.y, 1, p.h, C.amarillo, 0.5) end
            elseif p.tipo == "laserH" then
                rect(l, p.x - 3, p.y - 2, 3, 7, C.gris); rect(l, p.x + p.w, p.y - 2, 3, 7, C.gris)
                if p.on then
                    rect(l, p.x, p.y, p.w, p.h, C.rosa, 0.95); rect(l, p.x, p.y + 1, p.w, 1, C.blanco, 0.95)
                elseif p.aviso and floor(N.tNivel * 16) % 2 == 0 then rect(l, p.x, p.y + 1, p.w, 1, C.rosa, 0.5) end
            else
                -- local s = SPR["b_shuri" .. (floor(N.tNivel * 12) % 2 + 1)]   (antes)
                local s = DIB.sShuri[floor(N.tNivel * 12) % 2 + 1]   -- (3.0)
                l:setColor(0.85, 0.85, 0.95, 1)
                l:add(s.q, floor(p.x + p.w / 2), floor(p.y + 5), floor(N.tNivel * 10) % 4 * PI / 8, 1.3, 1.3, 5, 5)
            end
            l:setColor(1, 1, 1, 1)
        end
    end
    local fc = floor(G.t * 4) % 2 + 1
    for i, ck in ipairs(N.checks) do
        if ck.x > cam - 8 and ck.x < cam + W then
            -- l:add(SPR["i_check" .. ((i <= N.checkActual) and 2 or 1)].q, ck.x, ck.y - 16)   (antes)
            l:add(DIB.qCheck[(i <= N.checkActual) and 2 or 1], ck.x, ck.y - 16)   -- (3.0)
        end
    end
end
local function ponerSpr(l, s, x, y, flip, blanco)
    local q = blanco and s.qb or s.q
    if flip then l:add(q, floor(x) + s.w, floor(y), 0, -1, 1) else l:add(q, floor(x), floor(y)) end
end
function DIB.heroeSpr()
    local F = ART.heroeF[HE.arma or 0]
    if HE.desl > 0 or HE.h < 16 then return F.desliza end
    if HE.esc then return F.escala end
    if HE.herido > 0 then return F.herido end
    if not HE.enSuelo then return F.salto end
    if abs(HE.vx) > 1 then
        local k = floor(HE.anim * 9) % 4
        if k == 0 then return F.corre1 elseif k == 2 then return F.corre3 else return F.corre2 end
    end
    return F.parado
end
function DIB.llenarLote(cam)
    local l = ART.lote
    -- l:clear()   (antes) (2.0): ahora sigue llenando el lote que empezo DIB.llenarAnim
    l:setColor(1, 1, 1, 1)
    local f = floor(G.t * 6) % 2 + 1
    -- objetos
    for i = 1, #P.items do
        local it = P.items[i]
        if it.activo and it.x + it.w > cam and it.x < cam + W then
            if it.fijo or it.vida > 2 or floor(it.vida * 10) % 2 == 0 then
                local bob = it.fijo and floor(sin(it.t * 3) * 1.5 + 0.5) or 0
                l:add(SPR[ITEM_SPR[it.id]].q, floor(it.x), floor(it.y) + bob)
            end
        end
    end
    -- enemigos
    for i = 1, #P.ene do
        local e = P.ene[i]
        if e.activo and e.visible then
            -- local s = e.d.sprs[(e.pose or e.helado > 0) and 1 or f] (antes)
            local s
            if e.d.porEstado then s = e.d.sprs[(e.estado == 0 or e.estado == 4) and 1 or 2]
            else s = e.d.sprs[(e.pose or e.helado > 0) and 1 or f] end
            local sx = e.x + e.w / 2 - s.w / 2
            local sy = VUELAN[e.comp] and (e.y + e.h / 2 - s.h / 2) or (e.y + e.h - s.h)
            if e.helado > 0 then l:setColor(0.55, 0.85, 1, 1) end
            ponerSpr(l, s, sx, sy, e.dir < 0 and e.comp ~= "cae", e.golpe > 0)
            if e.helado > 0 then l:setColor(1, 1, 1, 1) end
        end
    end
    -- jefe
    local b = JF.b
    if b.activo then
        if b.hilo then rect(l, floor(b.x + b.w / 2), JF.techo, 1, floor(b.y - JF.techo) + 2, C.grisC, 0.8); l:setColor(1, 1, 1, 1) end
        if not b.oculto or b.alfa < 1 then
            local s = SPR[b.spr .. (((b.pose > 0) or (b.muerto and floor(b.muerto * 10) % 2 == 0)) and "2" or "1")]
            local sx = b.x + b.w / 2 - s.w / 2
            local sy = b.y + b.h - s.h
            if b.def.vuela or b.vuelaAhora then sy = b.y + b.h / 2 - s.h / 2 end
            l:setColor(1, 1, 1, b.alfa or 1)
            if not (b.oculto and b.alfa >= 1) then ponerSpr(l, s, sx, sy, b.dir < 0, b.golpe > 0 or (b.aturdido > 0 and f == 1)) end
            l:setColor(1, 1, 1, 1)
        end
        if b.escudos and not b.muerto then
            for k = 0, 3 do
                local a = b.angE + k * PI / 2
                l:add(SPR.escudo.q, floor(b.x + b.w / 2 + cos(a) * b.rE - 5), floor(b.y + b.h / 2 + sin(a) * b.rE - 5))
            end
        end
    end
    -- heroe
    if not HE.muerto then
        if HE.entrando > 0 then
            local s = SPR.x_teleport
            local y = HE.y + HE.h - 24 - HE.entrando * 260
            l:add(s.q, floor(HE.x + HE.w / 2 - 3), floor(max(-24, y)))
        elseif G.victoria and G.victoria.t > 1.6 then
            local s = SPR.x_teleport
            l:add(s.q, floor(HE.x + HE.w / 2 - 3), floor(HE.y + HE.h - 24 - (G.victoria.t - 1.6) * 260))
        elseif not (HE.inv > 0 and floor(HE.inv * 20) % 2 == 0) then
            local s = DIB.heroeSpr()
            local t1, t2 = HE.cargaT()
            local blanco = false
            if HE.carga >= t2 then blanco = floor(G.t * 16) % 2 == 0
            elseif HE.carga >= t1 then if floor(G.t * 10) % 2 == 0 then l:setColor(0.6, 1, 0.6, 1) end end
            ponerSpr(l, s, HE.x + HE.w / 2 - 8, HE.y + HE.h - 19, HE.dir < 0 and not HE.esc or (HE.esc and floor(HE.anim * 6) % 2 == 1), blanco)
            l:setColor(1, 1, 1, 1)
            if HE.dispT > 0.1 and not HE.esc then
                local bx, by = BL.boca()
                l:add(SPR.x_fogon.q, floor(bx - 3), floor(by - 3))
            end
        end
    end
    -- balas
    for i = 1, #P.balas do
        local o = P.balas[i]
        if o.activo then
            local tp = o.tipo
            if tp == "laser" then
                local c = ARMAS[6].col
                rect(l, floor(o.x), floor(o.y), floor(o.w), 3, c, 0.9); rect(l, floor(o.x), floor(o.y) + 1, floor(o.w), 1, C.blanco)
            elseif tp == "laserE" then
                if o.t < 0.55 then if floor(o.t * 20) % 2 == 0 then rect(l, floor(o.x), floor(o.y) + 1, floor(o.w), 1, C.rojo, 0.6) end
                else rect(l, floor(o.x), floor(o.y), floor(o.w), o.h, C.rojo, 0.95); rect(l, floor(o.x), floor(o.y) + 1, floor(o.w), 2, C.blanco) end
            elseif tp == "pilar" then
                if o.t < 0.6 then if floor(o.t * 20) % 2 == 0 then rect(l, floor(o.x) + 3, floor(o.y), 2, floor(o.h), C.amarillo, 0.5) end
                else rect(l, floor(o.x), floor(o.y), o.w, floor(o.h), C.amarillo, 0.9); rect(l, floor(o.x) + 2, floor(o.y), 4, floor(o.h), C.blanco, 0.9) end
            else
                local par = BQ[tp]
                if par then
                    local s = par[f]
                    if tp == "homing" or tp == "misilA" then
                        l:add(s.q, floor(o.x + o.w / 2), floor(o.y + o.h / 2), atan2(o.vy, o.vx), 1, 1, s.w / 2, s.h / 2)
                    else
                        ponerSpr(l, s, o.x + o.w / 2 - s.w / 2, o.y + o.h / 2 - s.h / 2, o.vx < 0 and tp ~= "carambano", false)
                    end
                end
            end
            l:setColor(1, 1, 1, 1)
        end
    end
    -- explosiones y particulas
    for i = 1, #P.explos do
        local e = P.explos[i]
        -- if e.activo and e.t >= 0 then l:add(SPR["x_boom" .. min(3, floor(e.t / 0.12) + 1)].q, floor(e.x), floor(e.y)) end   (antes)
        if e.activo and e.t >= 0 then l:add(DIB.qBoom[min(3, floor(e.t / 0.12) + 1)], floor(e.x), floor(e.y)) end   -- (3.0)
    end
    -- for i = 1, #P.parts do   (antes)
    for i = 1, P.top do   -- (3.0) solo hasta la ultima particula viva
        local p = P.parts[i]
        if p.activo then rect(l, floor(p.x), floor(p.y), p.tam, p.tam, p.col, min(1, p.vida / p.vida0 * 2)) end
    end
    l:setColor(1, 1, 1, 1)
end
function DIB.mundo()
    local cam = floor(G.cam + 0.5)
    local sx, sy = 0, 0
    if G.temblor > 0 then sx = floor((rnd() - 0.5) * 4); sy = floor((rnd() - 0.5) * 3) end
    lg.setColor(1, 1, 1, 1)
    local fx = (-floor(cam * 0.4)) % 256
    lg.draw(ART.fondoCanvas, fx - 256, 0); lg.draw(ART.fondoCanvas, fx, 0)
    lg.push()
    lg.translate(-cam + sx, sy)
    local k0, k1 = floor(cam / (16 * T)) + 1, floor((cam + W) / (16 * T)) + 1
    for k = k0, k1 do local l = N.lotes[k]; if l then lg.draw(l) end end
    DIB.llenarAnim(cam)
    -- lg.draw(ART.loteAnim)   (antes)
    DIB.llenarLote(cam)
    lg.draw(ART.lote)
    lg.pop()
    for _, z in ipairs(N.zonas) do
        if z.tipo == "agua" and z.x1 > cam and z.x0 < cam + W then
            lg.setColor(0.2, 0.45, 0.9, 0.28)
            local x0 = max(0, z.x0 - cam)
            lg.rectangle("fill", x0, z.y, min(W, z.x1 - cam) - x0, H - z.y)
        end
    end
    if G.flash > 0 then lg.setColor(1, 1, 1, G.flash * 3); lg.rectangle("fill", 0, 0, W, H) end
end
local function barra(x, y, w, h, v, maxv, c)
    color(C.oscuro); lg.rectangle("fill", x, y, w + 2, h + 2)
    color(c); lg.rectangle("fill", x + 1, y + 1, floor(w * v / maxv + 0.5), h)
end
--[[ (antes) HUD: cada barra, dibujo y texto se alternaban (rectangulo, atlas, letras...) y cada cambio era otra llamada a la tarjeta de video
function DIB.hud()
    lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", 0, 0, W, 12)
    lg.setColor(1, 1, 1, 1)
    lg.draw(ART.atlas, SPR.i_vidaC.q, 2, 2)
    barra(12, 2, HE.hpMax, 3, HE.hp, HE.hpMax, C.verde)
    local a = HE.arma or 0
    if a > 0 then
        barra(12, 7, ENERGIA_MAX, 2, floor(HE.energia[a]), ENERGIA_MAX, ARMAS[a].col)
        F.texto(ARMAS[a].corto, 16 + HE.hpMax, 4, ARMAS[a].col)
    end
    lg.setColor(1, 1, 1, 1)
    lg.draw(ART.atlas, SPR.i_bateria.q, 104, 0)
    F.texto(NUM[save.baterias], 115, 4, C.verdeC)
    lg.setColor(1, 1, 1, 1)
    lg.draw(ART.atlas, SPR.i_tornillo.q, 130, 2)
    F.texto(NUM[save.tornillos], 140, 4, C.grisC)
    lg.setColor(1, 1, 1, 1)
    lg.draw(ART.atlas, SPR.i_uno.q, 172, 0)
    F.texto("x" .. NUM[save.vidas], 185, 4, C.blanco)
    local b = JF.b
    if b.activo then
        local w = floor(b.hpMax * 2)
        local x = W - 5 - w
        lg.setColor(0, 0, 0, 0.55); lg.rectangle("fill", min(x, W - 6 - F.ancho(b.nombre)) - 2, 13, W - min(x, W - 6 - F.ancho(b.nombre)) + 2, 13)
        F.texto(b.nombre, W - 4 - F.ancho(b.nombre), 14, C.blanco)
        barra(x - 1, 20, w, 3, max(0, b.hp), b.hpMax, C.rojo)
    end
    if HE.nombreT and a >= 0 then F.centroS(ARMAS[a].nombre, 30, ARMAS[a].col) end
    if G.listo and floor(G.listo * 4) % 2 == 0 then F.grande("LISTO!", floor((W - F.ancho("LISTO!") * 2) / 2), 80, 2, C.amarillo, true) end
end
]]
-- (2.0) optimizado: se ve igual, pero primero van todos los cuadros y dibujos (del atlas) y al final todas las letras
local function cuadroA(x, y, w, h) lg.draw(ART.atlas, SPR.pix.q, x, y, 0, w, h) end
local function barraA(x, y, w, h, v, maxv, c)
    color(C.oscuro); cuadroA(x, y, w + 2, h + 2)
    color(c); cuadroA(x + 1, y + 1, floor(w * v / maxv + 0.5), h)
end
function DIB.hud()
    local A = ART.atlas
    lg.setColor(0, 0, 0, 0.6); cuadroA(0, 0, W, 12)
    lg.setColor(1, 1, 1, 1)
    lg.draw(A, SPR.i_vidaC.q, 2, 2)
    barraA(12, 2, HE.hpMax, 3, HE.hp, HE.hpMax, C.verde)
    local a = HE.arma or 0
    if a > 0 then barraA(12, 7, ENERGIA_MAX, 2, floor(HE.energia[a]), ENERGIA_MAX, ARMAS[a].col) end
    lg.setColor(1, 1, 1, 1)
    lg.draw(A, SPR.i_bateria.q, 104, 0)
    lg.draw(A, SPR.i_tornillo.q, 130, 2)
    lg.draw(A, SPR.i_uno.q, 172, 0)
    local b = JF.b
    local bx
    if b.activo then
        local w = floor(b.hpMax * 2)
        bx = W - 5 - w
        local x0 = min(bx, W - 6 - F.ancho(b.nombre))
        lg.setColor(0, 0, 0, 0.55); cuadroA(x0 - 2, 13, W - x0 + 2, 13)
        barraA(bx - 1, 20, w, 3, max(0, b.hp), b.hpMax, C.rojo)
    end
    -- letras
    if a > 0 then F.texto(ARMAS[a].corto, 16 + HE.hpMax, 4, ARMAS[a].col) end
    F.texto(NUM[save.baterias], 115, 4, C.verdeC)
    F.texto(NUM[save.tornillos], 140, 4, C.grisC)
    F.texto("x" .. NUM[save.vidas], 185, 4, C.blanco)
    if b.activo then F.texto(b.nombre, W - 4 - F.ancho(b.nombre), 14, C.blanco) end
    if HE.nombreT and a >= 0 then F.centroS(ARMAS[a].nombre, 30, ARMAS[a].col) end
    if G.listo and floor(G.listo * 4) % 2 == 0 then F.grande("LISTO!", floor((W - F.ancho("LISTO!") * 2) / 2), 80, 2, C.amarillo, true) end
end
function DIB.aviso(y)
    if G.aviso then
        y = y or 40
        local a = G.aviso
        local w = F.ancho(a.txt)
        lg.setColor(0, 0, 0, 0.7); lg.rectangle("fill", floor((W - w) / 2) - 4, y, w + 8, 11)
        F.centro(a.txt, y + 3, a.col)
    end
end


-- =====================================================================
-- MENUS Y PANTALLAS
-- =====================================================================
local CORTOS = {"VOLCAN", "SIRENA", "GOLEM", "HALCON", "TOPO", "ARAÑA", "SAMURAI", "PULPO"}
M.TABS = {"MISIONES", "TIENDA", "MEDALLAS", "AJUSTES"}
M.AJUSTES = {"DIFICULTAD", "SONIDO", "MUSICA", "CONTROLES", "BORRAR PARTIDA", "PANTALLA DE TITULO", "SALIR DEL JUEGO"}
G.tab, G.tsel, G.asel, G.psel, G.dsel = 1, 1, 1, 1, 2

function M.irSeleccion(aviso)
    G.estado = "seleccion"
    G.confirmar = nil
    MUS.tocar("menu")
    if aviso then avisar(aviso, C.amarillo, 2.5) end
    S.guardar()
end
function M.extraMax() return min(save.extra + 1, 4) end
function M.empezar(nivel)
    -- save.sel = (nivel <= 8) and nivel or 9 (antes)
    save.sel = (nivel <= 8) and nivel or ((nivel >= 12) and 10 or 9)
    if nivel >= 12 then G.extraSel = nivel - 11 end
    N.iniciar(nivel)
    G.estado = "intro"; G.introT = 0
    S.guardar()
end
-- quien es debil al arma a
-- function M.victimaDe(a) for i = 1, 8 do if JEFES[i].debil == a then return i end end return nil end (antes)
function M.victimaDe(a) for i = 1, #JEFES do if JEFES[i].debil == a then return i end end return nil end
function M.opcionesPausa()
    local ops = G.pausaOps or {}
    for k in pairs(ops) do ops[k] = nil end
    -- for a = 0, 8 do ... (antes)
    for a = 0, NARMAS do if S.tieneArma(a) then ops[#ops + 1] = a end end
    ops[#ops + 1] = "bateria"; ops[#ops + 1] = "bateriaArma"; ops[#ops + 1] = "salir"
    G.pausaOps = ops
    return ops
end
function M.comprar(i)
    local it = TIENDA[i]
    local tiene = save[it.id]
    if tiene >= it.max then SND.tocar("no"); avisar("YA TIENES EL MAXIMO", C.gris, 1.2); return false end
    local precio = it.precio[min(#it.precio, tiene + 1)]
    if save.tornillos < precio then SND.tocar("no"); avisar("TE FALTAN " .. (precio - save.tornillos) .. " TORNILLOS", C.rojo, 1.5); return false end
    save.tornillos = save.tornillos - precio
    save[it.id] = tiene + 1
    save.compras = save.compras + 1
    if save.compras >= 5 then medalla("compras") end
    SND.tocar("compra")
    avisar("COMPRASTE: " .. it.nombre, C.verde, 1.2)
    S.guardar()
    return true
end
function M.borrar()
    local son, mus = save.sonido, save.musica
    save = S.porDefecto()
    save.sonido, save.musica = son, mus
    S.guardar()
    HE.arma = 0
    G.primera = true
    G.extraSel = 1
    G.estado = "dificultad"; G.dsel = 2
end

function M.accion(a)
    local e = G.estado
    if e == "titulo" then
        if a == "a" or a == "start" then
            SND.tocar("menu")
            if G.primera then G.estado = "dificultad"; G.dsel = save.dif else M.irSeleccion() end
        elseif a == "back" or a == "b" then -- nada
        end
    elseif e == "dificultad" then
        if a == "arriba" then G.dsel = (G.dsel - 2) % 3 + 1; SND.tocar("menu")
        elseif a == "abajo" then G.dsel = G.dsel % 3 + 1; SND.tocar("menu")
        elseif a == "a" or a == "start" then
            save.dif = G.dsel; save.vidas = DIFS[G.dsel].vidas; G.primera = false
            SND.tocar("compra"); M.irSeleccion("DIFICULTAD: " .. DIFS[G.dsel].nombre)
        elseif a == "b" or a == "back" then G.estado = "titulo" end
    elseif e == "seleccion" then M.accionSel(a)
    elseif e == "intro" then
        if (a == "a" or a == "start") and G.introT > 0.5 then G.estado = "juego" end
    elseif e == "juego" then
        if a == "a" then HE.pedirSalto()
        elseif a == "b" then HE.pedirDisparo()
        elseif a == "x" then HE.usarBateria()
        elseif a == "l1" then HE.cambiarArma(-1)
        elseif a == "r1" then HE.cambiarArma(1)
        elseif (a == "start" or a == "back") and not G.victoria and not HE.muerto then
            G.estado = "pausa"; SND.tocar("pausa")
            local ops = M.opcionesPausa()
            G.psel = 1
            for i, o in ipairs(ops) do if o == HE.arma then G.psel = i end end
        end
    elseif e == "pausa" then
        local ops = G.pausaOps
        if a == "arriba" then G.psel = (G.psel - 2) % #ops + 1; SND.tocar("menu")
        elseif a == "abajo" then G.psel = G.psel % #ops + 1; SND.tocar("menu")
        elseif a == "start" or a == "b" or a == "back" then G.estado = "juego"; SND.tocar("pausa")
        elseif a == "x" then HE.usarBateria()
        elseif a == "a" then
            local o = ops[G.psel]
            if type(o) == "number" then HE.arma = o; HE.carga = 0; HE.nombreT = 1.2; G.estado = "juego"; SND.tocar("menu")
            elseif o == "bateria" then if HE.usarBateria() then G.estado = "juego" end
            elseif o == "bateriaArma" then if HE.usarBateriaArma() then G.estado = "juego" end
            else
                if G.confirmar == "salir" then G.confirmar = nil; M.irSeleccion() else G.confirmar = "salir"; SND.tocar("menu") end
            end
        end
        if a ~= "a" then G.confirmar = nil end
    elseif e == "armaNueva" then
        if (a == "a" or a == "start") and G.armaT > 1.0 then M.irSeleccion() end
    elseif e == "gameover" then
        if a == "arriba" or a == "abajo" then G.menu.go = 3 - G.menu.go; SND.tocar("menu")
        elseif a == "a" or a == "start" then
            save.vidas = DIFS[save.dif].vidas
            if G.menu.go == 1 then N.reiniciar(); G.estado = "juego" else M.irSeleccion() end
            S.guardar()
        end
    elseif e == "final" then
        if (a == "a" or a == "start") and G.finT > 1.0 then
            G.finPag = G.finPag + 1; G.finT = 0
            if G.finPag > 3 then M.irSeleccion("ERES UN HEROE!") end
        end
    elseif e == "ayuda" then
        if a == "a" or a == "b" or a == "start" or a == "back" then G.estado = "seleccion" end
    end
end
function M.accionSel(a)
    if a == "l1" then G.tab = (G.tab - 2) % 4 + 1; G.confirmar = nil; SND.tocar("menu"); return end
    if a == "r1" then G.tab = G.tab % 4 + 1; G.confirmar = nil; SND.tocar("menu"); return end
    if (a == "b" or a == "back") then
        if G.confirmar then G.confirmar = nil else G.estado = "titulo"; MUS.tocar("titulo") end
        return
    end
    local tab = M.TABS[G.tab]
    if tab == "MISIONES" then
        local s = save.sel
        local mx = M.extraMax()
        G.extraSel = U.clamp(G.extraSel or mx, 1, mx)
        if a == "izq" then
            if s <= 8 then s = (s - 1) % 4 == 0 and s + 3 or s - 1
            elseif s == 10 and mx > 1 then G.extraSel = (G.extraSel - 2) % mx + 1; SND.tocar("menu") end
        elseif a == "der" then
            if s <= 8 then s = (s % 4 == 0) and s - 3 or s + 1
            elseif s == 10 and mx > 1 then G.extraSel = G.extraSel % mx + 1; SND.tocar("menu") end
        elseif a == "arriba" then
            -- if s == 9 then s = 5 + min(3, (G.ultCol or 0)) elseif s > 4 then s = s - 4 else s = 9 end (antes)
            if s == 10 then s = 9 elseif s == 9 then s = 5 + min(3, (G.ultCol or 0)) elseif s > 4 then s = s - 4 else s = 10 end
        elseif a == "abajo" then
            -- if s == 9 then s = 1 + min(3, (G.ultCol or 0)) elseif s <= 4 then s = s + 4 else s = 9 end (antes)
            if s == 9 then s = 10 elseif s == 10 then s = 1 + min(3, (G.ultCol or 0)) elseif s <= 4 then s = s + 4 else s = 9 end
        elseif a == "a" or a == "start" then
            if s <= 8 then SND.tocar("compra"); M.empezar(s)
            elseif s == 10 then
                if S.numJefes() >= 3 then SND.tocar("compra"); M.empezar(11 + G.extraSel)
                else SND.tocar("no"); avisar("VENCE A 3 JEFES PRIMERO", C.rojo, 1.6) end
            elseif S.numJefes() >= 8 then SND.tocar("compra"); M.empezar(9 + min(save.fortaleza, 2))
            else SND.tocar("no"); avisar("VENCE A LOS 8 JEFES PRIMERO", C.rojo, 1.6) end
            return
        end
        if s ~= save.sel then
            if s <= 8 then G.ultCol = (s - 1) % 4 end
            save.sel = s; SND.tocar("menu")
        end
    elseif tab == "TIENDA" then
        if a == "arriba" then G.tsel = (G.tsel - 2) % #TIENDA + 1; SND.tocar("menu")
        elseif a == "abajo" then G.tsel = G.tsel % #TIENDA + 1; SND.tocar("menu")
        elseif a == "izq" then G.tab = 1; SND.tocar("menu")
        elseif a == "der" then G.tab = 3; SND.tocar("menu")
        elseif a == "a" then M.comprar(G.tsel) end
    elseif tab == "MEDALLAS" then
        if a == "izq" then G.tab = 2; SND.tocar("menu") elseif a == "der" then G.tab = 4; SND.tocar("menu") end
    else
        local op = M.AJUSTES[G.asel]
        if a == "arriba" then G.asel = (G.asel - 2) % #M.AJUSTES + 1; G.confirmar = nil; SND.tocar("menu")
        elseif a == "abajo" then G.asel = G.asel % #M.AJUSTES + 1; G.confirmar = nil; SND.tocar("menu")
        elseif op == "DIFICULTAD" and (a == "izq" or a == "der" or a == "a") then
            save.dif = (a == "izq") and ((save.dif - 2) % 3 + 1) or (save.dif % 3 + 1)
            SND.tocar("menu"); S.guardar()
        elseif a == "izq" and op ~= "DIFICULTAD" then G.tab = 3; SND.tocar("menu")
        elseif a == "a" then
            if op == "SONIDO" then save.sonido = not save.sonido; SND.tocar("menu")
            elseif op == "MUSICA" then save.musica = not save.musica; local n = MUS.nombre; MUS.nombre = nil; MUS.tocar(n)
            elseif op == "CONTROLES" then G.estado = "ayuda"
            elseif op == "BORRAR PARTIDA" then
                if G.confirmar == "borrar" then G.confirmar = nil; M.borrar() else G.confirmar = "borrar"; SND.tocar("alarma") end
            elseif op == "PANTALLA DE TITULO" then G.estado = "titulo"; MUS.tocar("titulo")
            else S.guardar(); love.event.quit() end
            S.guardar()
        end
    end
end

-- ------------------------------------------------------------------ dibujar pantallas
local function panel(x, y, w, h, c, borde)
    color(c or C.panel, 0.94); lg.rectangle("fill", x, y, w, h)
    if borde then color(borde); lg.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1) end
end
local function sprite(nombre, x, y, e, flip)
    local s = SPR[nombre]
    e = e or 1
    if flip then lg.draw(ART.atlas, s.q, floor(x) + s.w * e, floor(y), 0, -e, e)
    else lg.draw(ART.atlas, s.q, floor(x), floor(y), 0, e, e) end
end
local function estrellas(x, y, nivel)
    for k = 1, 3 do
        local on = save.estrellas[(nivel - 1) * 3 + k]
        lg.setColor(1, 1, 1, 1)
        sprite(on and "estrella" or "estrellaV", x + (k - 1) * 8, y)
    end
end
function DIB.fondoMenu(c1, c2)
    for y = 0, H - 1, 8 do
        local t = y / H
        lg.setColor(c1[1] + (c2[1] - c1[1]) * t, c1[2] + (c2[2] - c1[2]) * t, c1[3] + (c2[3] - c1[3]) * t, 1)
        lg.rectangle("fill", 0, y, W, 8)
    end
    for i, s in ipairs(DIB.estrellasFondo) do
        lg.setColor(1, 1, 1, 0.25 + 0.2 * s[3])
        lg.rectangle("fill", (s[1] - G.t * s[3] * 3) % W, s[2], 1, 1)
    end
end
function DIB.titulo()   -- (antes) este titulo ya no se usa: el nuevo esta al final, en (menu)
    DIB.fondoMenu({0.06, 0.03, 0.14}, {0.25, 0.08, 0.12})
    -- engranes del fondo
    lg.setColor(0.35, 0.15, 0.3, 0.5)
    for k = 0, 1 do
        local x, y = (k == 0) and 30 or 172, (k == 0) and 150 or 60
        lg.circle("fill", x, y, 22)
        for j = 0, 7 do local a = j * PI / 4 + G.t * ((k == 0) and 0.4 or -0.4); lg.rectangle("fill", x + cos(a) * 22 - 4, y + sin(a) * 22 - 4, 8, 8) end
    end
    local titulo = "MAXITRON"
    local e = 4
    local x = floor((W - F.ancho(titulo) * e) / 2)
    F.grande(titulo, x + 2, 18, e, C.verdeO)
    F.grande(titulo, x, 16, e, C.naranja)
    F.centroS("CONTRA EL PROFESOR TORNILLO", 42, C.verdeC)
    lg.setColor(1, 1, 1, 1)
    local hs = ART.heroeF[0].parado
    local bob = floor(sin(G.t * 2) * 2)
    lg.setColor(0, 0, 0, 0.35); lg.ellipse("fill", 100, 150, 26, 5)
    lg.setColor(1, 1, 1, 1)
    lg.draw(ART.atlas, hs.q, 100 - 8 * 4, 70 + bob, 0, 4, 4)
    sprite("tornillo_cara", 160, 92, 1.5)
    F.texto("?", 154, 96, C.amarillo)
    if floor(G.t * 2) % 2 == 0 then F.centroS("PRESIONA A", 164, C.amarillo) end
    F.centro("MAXIMOTO GAMES", 188, C.gris)
    -- F.texto("V2.0", W - 4 - F.ancho("V2.0"), 3, C.cian)   -- (2.0) (antes)
    F.texto("V3.0", W - 4 - F.ancho("V3.0"), 3, C.cian)   -- (3.0)
    if save and (save.doomsday or 0) > 0 then local t = "DOOMSDAY x" .. NUM[save.doomsday]; F.texto(t, W - 4 - F.ancho(t), 10, C.rojo) end   -- (3.0)
end
function DIB.dificultad()
    DIB.fondoMenu({0.05, 0.05, 0.12}, {0.1, 0.12, 0.25})
    F.centroS("ELIGE LA DIFICULTAD", 20, C.amarillo)
    for i, d in ipairs(DIFS) do
        local y = 44 + (i - 1) * 42
        panel(20, y, 160, 36, (i == G.dsel) and C.panel3 or C.panel, (i == G.dsel) and d.col or nil)
        F.grande(d.nombre, 30, y + 5, 2, d.col, true)
        local ls = F.lineas(d.txt, 140)
        for k, ln in ipairs(ls) do F.texto(ln, 30, y + 18 + (k - 1) * 7, C.grisC) end
    end
    F.centro("PUEDES CAMBIARLA DESPUES EN AJUSTES", 178, C.gris)
    F.centro("A ACEPTAR", 188, C.blanco)
end
function DIB.tabs()
    lg.setColor(0, 0, 0, 0.5); lg.rectangle("fill", 0, 0, W, 12)
    local x = 6
    for i, t in ipairs(M.TABS) do
        local w = F.ancho(t) + 8
        if i == G.tab then panel(x, 1, w, 10, C.panel3, C.naranja) end
        F.texto(t, x + 4, 3, (i == G.tab) and C.amarillo or C.gris)
        x = x + w + 4
    end
    F.texto("L1/R1", W - 23, 3, C.grisO)
end
function DIB.seleccion()
    DIB.fondoMenu({0.04, 0.05, 0.12}, {0.12, 0.08, 0.2})
    DIB.tabs()
    local tab = M.TABS[G.tab]
    if tab == "MISIONES" then DIB.misiones()
    elseif tab == "TIENDA" then DIB.tienda()
    elseif tab == "MEDALLAS" then DIB.medallas()
    else DIB.ajustes() end
    DIB.aviso()
end
-- DIB.misiones de antes (con la fila del MUNDO ESTELAR se acomodo todo un poco mas junto)
--[==[ (antes)
function DIB.misiones()
    for i = 1, 8 do
        local col, fila = (i - 1) % 4, floor((i - 1) / 4)
        local x, y = 6 + col * 48, 16 + fila * 58
        local sel = save.sel == i
        panel(x, y, 44, 40, sel and C.panel3 or C.panel2, sel and ((floor(G.t * 4) % 2 == 0) and C.amarillo or C.naranja) or C.grisO)
        if save.jefes[i] then lg.setColor(0.45, 0.45, 0.55, 1) else lg.setColor(1, 1, 1, 1) end
        local s = SPR["j_" .. i .. ((sel and floor(G.t * 2) % 2 == 0) and "2" or "1")]
        lg.draw(ART.atlas, s.q, x + 6, y + 4)
        if save.jefes[i] then
            color(ARMAS[i].col); lg.rectangle("fill", x + 33, y + 3, 8, 8)
            color(C.oscuro); lg.rectangle("line", x + 33.5, y + 3.5, 7, 7)
        end
        local nm = CORTOS[i]
        F.texto(nm, x + floor((44 - F.ancho(nm)) / 2), y + 43, sel and C.amarillo or C.blanco)
        estrellas(x + 11, y + 50, i)
    end
    local lista = S.numJefes() >= 8
    local sel9 = save.sel == 9
    panel(6, 134, 188, 14, sel9 and C.panel3 or C.panel2, sel9 and C.amarillo or C.grisO)
    lg.setColor(1, 1, 1, lista and 1 or 0.4)
    sprite("tornillo_cara", 9, 129, 0.75)
    if lista then
        local fz = min(save.fortaleza, 2) + 1
        F.texto("FORTALEZA DE TORNILLO - NIVEL " .. fz, 30, 139, sel9 and C.amarillo or C.blanco)
    else F.texto("FORTALEZA BLOQUEADA (" .. S.numJefes() .. "/8 JEFES)", 30, 139, C.gris) end
    -- informacion
    panel(4, 152, 192, 45, C.panel, C.grisO)
    if save.sel <= 8 then
        local j = JEFES[save.sel]
        F.texto(j.nombre, 9, 156, C.amarillo)
        F.texto("ZONA: " .. j.zona, 9, 164, C.grisC)
        if save.jefes[save.sel] then
            F.texto("ARMA: " .. ARMAS[save.sel].nombre, 9, 172, ARMAS[save.sel].col)
            F.texto("VENCIDO", 156, 156, C.verde)
        else
            F.texto("PREMIO: " .. ARMAS[save.sel].nombre, 9, 172, C.gris)
        end
        if S.tieneArma(j.debil) then F.texto("DEBIL A: " .. ARMAS[j.debil].nombre, 9, 180, ARMAS[j.debil].col)
        else F.texto("DEBIL A: ???", 9, 180, C.grisO) end
    else
        F.texto("FORTALEZA DEL PROFESOR TORNILLO", 9, 156, C.amarillo)
        F.texto("3 NIVELES, LOS 8 JEFES Y EL JEFE FINAL", 9, 164, C.grisC)
        for k = 9, 11 do F.texto("F" .. (k - 8), 9 + (k - 9) * 44, 175, C.grisC); estrellas(17 + (k - 9) * 44, 174, k) end
    end
    F.texto("ESTRELLAS " .. S.numEstrellas() .. "/" .. NIVELES * 3, 9, 189, C.dorado)
    F.texto("A JUGAR", 160, 189, C.blanco)
end
]==]
function DIB.misiones()
    for i = 1, 8 do
        local col, fila = (i - 1) % 4, floor((i - 1) / 4)
        local x, y = 6 + col * 48, 15 + fila * 54
        local sel = save.sel == i
        panel(x, y, 44, 40, sel and C.panel3 or C.panel2, sel and ((floor(G.t * 4) % 2 == 0) and C.amarillo or C.naranja) or C.grisO)
        if save.jefes[i] then lg.setColor(0.45, 0.45, 0.55, 1) else lg.setColor(1, 1, 1, 1) end
        local s = SPR["j_" .. i .. ((sel and floor(G.t * 2) % 2 == 0) and "2" or "1")]
        lg.draw(ART.atlas, s.q, x + 6, y + 4)
        if save.jefes[i] then
            color(ARMAS[i].col); lg.rectangle("fill", x + 33, y + 3, 8, 8)
            color(C.oscuro); lg.rectangle("line", x + 33.5, y + 3.5, 7, 7)
        end
        local nm = CORTOS[i]
        F.texto(nm, x + floor((44 - F.ancho(nm)) / 2), y + 42, sel and C.amarillo or C.blanco)
        estrellas(x + 11, y + 48, i)
    end
    -- fortaleza
    local lista = S.numJefes() >= 8
    local sel9 = save.sel == 9
    panel(6, 127, 188, 14, sel9 and C.panel3 or C.panel2, sel9 and C.amarillo or C.grisO)
    lg.setColor(1, 1, 1, lista and 1 or 0.4)
    sprite("tornillo_cara", 9, 128, 0.5)
    if lista then
        local fz = min(save.fortaleza, 2) + 1
        F.texto("FORTALEZA DE TORNILLO - NIVEL " .. fz, 26, 132, sel9 and C.amarillo or C.blanco)
    else F.texto("FORTALEZA BLOQUEADA (" .. S.numJefes() .. "/8 JEFES)", 26, 132, C.gris) end
    -- MUNDO ESTELAR
    local abierto = S.numJefes() >= 3
    local sel10 = save.sel == 10
    local mx = M.extraMax()
    local ke = U.clamp(G.extraSel or mx, 1, mx)
    panel(6, 142, 188, 14, sel10 and C.panel3 or C.panel2, sel10 and C.cian or C.grisO)
    lg.setColor(1, 1, 1, abierto and 1 or 0.4)
    sprite("j_16" .. ((sel10 and floor(G.t * 2) % 2 == 0) and "2" or "1"), 10, 143, 0.375)
    if abierto then F.texto("MUNDO ESTELAR: " .. NOMBRE_NIVEL[11 + ke], 26, 147, sel10 and C.cian or C.blanco)
    else F.texto("MUNDO ESTELAR (" .. S.numJefes() .. "/3 JEFES)", 26, 147, C.gris) end
    -- informacion
    panel(4, 158, 192, 41, C.panel, C.grisO)
    if save.sel <= 8 then
        local j = JEFES[save.sel]
        F.texto(j.nombre, 9, 161, C.amarillo)
        F.texto("ZONA: " .. j.zona, 9, 169, C.grisC)
        if save.jefes[save.sel] then
            F.texto("ARMA: " .. ARMAS[save.sel].nombre, 9, 177, ARMAS[save.sel].col)
            F.texto("VENCIDO", 162, 161, C.verde)
        else
            F.texto("PREMIO: " .. ARMAS[save.sel].nombre, 9, 177, C.gris)
        end
        if S.tieneArma(j.debil) then F.texto("DEBIL A: " .. ARMAS[j.debil].nombre, 9, 185, ARMAS[j.debil].col)
        else F.texto("DEBIL A: ???", 9, 185, C.grisO) end
    elseif save.sel == 9 then
        F.texto("FORTALEZA DEL PROFESOR TORNILLO", 9, 161, C.amarillo)
        F.texto("3 NIVELES, LOS 8 JEFES Y EL JEFE FINAL", 9, 169, C.grisC)
        for k = 9, 11 do F.texto("F" .. (k - 8), 9 + (k - 9) * 44, 180, C.grisC); estrellas(17 + (k - 9) * 44, 179, k) end
    elseif abierto then
        local jf = JEFES[12 + ke]
        F.texto(NOMBRE_NIVEL[11 + ke], 9, 161, C.cian)
        if mx > 1 then F.texto("< " .. ke .. "/4 >", 165, 161, (floor(G.t * 3) % 2 == 0) and C.amarillo or C.blanco)
        else F.texto(ke .. "/4", 175, 161, C.grisC) end
        F.texto("JEFE: " .. jf.nombre, 9, 169, C.grisC)
        if S.tieneArma(8 + ke) then F.texto("ARMA: " .. ARMAS[8 + ke].nombre, 9, 177, ARMAS[8 + ke].col)
        else F.texto("PREMIO: " .. ARMAS[8 + ke].nombre, 9, 177, C.gris) end
        for k = 1, 4 do
            local x = 9 + (k - 1) * 46
            F.texto("E" .. k, x, 185, (k == ke) and C.cian or C.grisO)
            if k <= mx then estrellas(x + 8, 184, 11 + k) end
        end
    else
        F.texto("MUNDO ESTELAR BLOQUEADO", 9, 161, C.cian)
        F.texto("VENCE A 3 JEFES PARA ENTRAR", 9, 169, C.grisC)
        F.texto("4 NIVELES, 4 JEFES Y 4 ARMAS NUEVAS", 9, 177, C.grisC)
    end
    F.texto("ESTRELLAS " .. S.numEstrellas() .. "/" .. NIVELES * 3, 9, 193, C.dorado)
    F.texto("A JUGAR", 164, 193, C.blanco)
end
function DIB.tienda()
    lg.setColor(1, 1, 1, 1)
    sprite("i_tornillo", 132, 15)
    F.texto(NUM[save.tornillos], 142, 17, C.grisC)
    F.texto("TALLER", 8, 17, C.naranja)
    -- local paso = (#TIENDA > 9) and 10.8 or 13   -- (2.0) caben 11 cosas (antes)
    -- local paso = (#TIENDA > 11) and 9.2 or ((#TIENDA > 9) and 10.8 or 13)   -- (3.0) caben 13 cosas (antes)
    local paso = (#TIENDA > 13) and 8 or ((#TIENDA > 11) and 9.2 or ((#TIENDA > 9) and 10.8 or 13))   -- (3.0) caben 15 cosas
    if save.doomsitas then sprite("i_doomsita", 92, 14); F.texto(NUM[save.doomsitas], 102, 17, {1, 0.45, 0.7}) end   -- (3.0) DOOMSITAS
    for i, it in ipairs(TIENDA) do
        -- local y = 27 + (i - 1) * 13   (antes)
        -- local y = floor(27 + (i - 1) * paso)   (antes)
        local y = floor(((paso < 9) and 24 or 27) + (i - 1) * paso)   -- (3.0) con 15 cosas empieza un poco mas arriba
        -- local d = (paso < 13) and -1 or 0   -- (2.0) todo un pixel mas arriba si estan juntitos   (antes)
        local d = (paso < 9) and -2 or ((paso < 13) and -1 or 0)   -- (4.0) con 15 cosas la letra se salia del cuadro
        local sel = i == G.tsel
        -- panel(4, y, 192, 12, sel and C.panel3 or C.panel, sel and C.amarillo or nil)   (antes)
        -- panel(4, y, 192, 12 + d * 2, sel and C.panel3 or C.panel, sel and C.amarillo or nil)   (antes)
        -- panel(4, y, 192, (paso < 10) and 9 or (12 + d * 2), sel and C.panel3 or C.panel, sel and C.amarillo or nil)   -- (3.0) renglones de 9 (antes)
        panel(4, y, 192, (paso < 9) and 8 or ((paso < 10) and 9 or (12 + d * 2)), sel and C.panel3 or C.panel, sel and C.amarillo or (it.doomsita and C.rosa) or nil)   -- (3.0) renglones de 8; lo de DOOMSITA con borde rosa
        local tiene = save[it.id]
        -- F.texto(it.nombre, 8, y + 4, sel and C.amarillo or C.blanco)   (antes)
        y = y + d   -- (2.0)
        F.texto(it.nombre, 8, y + 4, sel and C.amarillo or C.blanco)
        local estado
        if it.mejora then estado = (tiene >= it.max) and "LISTO" or (tiene .. "/" .. it.max) else estado = "x" .. tiene end
        F.texto(estado, 118, y + 4, (tiene >= it.max) and C.verde or C.grisC)
        -- (antes) if tiene < it.max then ... precio siempre en tornillos
        if tiene < it.max and it.doomsita then   -- (3.0) se paga con DOOMSITA
            local precio = it.precio[1]
            F.texto(NUM[precio], 160, y + 4, (save.doomsitas >= precio) and {1, 0.45, 0.7} or C.rojo)
            lg.setColor(1, 1, 1, 1); sprite("i_doomsita", 183, y + 1)
        elseif tiene < it.max then
            local precio = it.precio[min(#it.precio, tiene + 1)]
            F.texto(NUM[precio], 160, y + 4, (save.tornillos >= precio) and C.amarillo or C.rojo)
            lg.setColor(1, 1, 1, 1); sprite("i_tornillo", 182, y + 2)
        end
    end
    panel(4, 147, 192, 34, C.panel, C.grisO)
    local ls = F.lineas(TIENDA[G.tsel].txt, 180)
    for k, ln in ipairs(ls) do F.texto(ln, 9, 152 + (k - 1) * 8, C.grisC) end
    -- F.texto("A COMPRAR   B SALIR", 9, 171, C.blanco)   (antes)
    F.texto("A COMPRAR  B SALIR  X FORJA", 9, 171, C.blanco)   -- (4.0)
end
function DIB.medallas()
    local n = 0
    for i, m in ipairs(MEDALLAS) do
        -- local y = 16 + (i - 1) * 11 (antes)
        -- local y = 15 + (i - 1) * 10   (antes)
        -- local y = ((#MEDALLAS > 19) and 13 or 15) + (i - 1) * ((#MEDALLAS > 16) and 8 or 10)   -- (3.0) caben 20 medallas (antes)
        local y = ((#MEDALLAS > 19) and 13 or 15) + (i - 1) * ((#MEDALLAS > 20) and 7 or ((#MEDALLAS > 16) and 8 or 10))   -- (3.0) caben 22 medallas
        local tiene = save.medallas[i]
        if tiene then n = n + 1 end
        lg.setColor(1, 1, 1, tiene and 1 or 0.25)
        sprite(tiene and "estrella" or "estrellaV", 8, y + 1)
        F.texto(m.nombre, 18, y + 1, tiene and C.amarillo or C.grisO)
    end
    F.texto("MEDALLAS " .. n .. "/" .. #MEDALLAS, 8, 175, C.blanco)
    F.texto("ENEMIGOS VENCIDOS: " .. save.vencidos, 8, 184, C.grisC)
    F.texto("TORNILLOS JUNTADOS: " .. save.total, 8, 192, C.grisC)
end
function DIB.ajustes()
    for i, op in ipairs(M.AJUSTES) do
        -- local y = 20 + (i - 1) * 17   (antes)
        -- local y = 20 + (i - 1) * ((#M.AJUSTES > 7) and 15 or 17)   -- (3.0) una opcion mas: TRAJE   (antes)
        local paso = (#M.AJUSTES > 8) and 13 or ((#M.AJUSTES > 7) and 15 or 17)   -- (logros) una opcion mas: LOGROS
        local y = 20 + (i - 1) * paso
        local sel = i == G.asel
        -- panel(10, y, 180, 14, sel and C.panel3 or C.panel, sel and C.amarillo or nil)   (antes)
        panel(10, y, 180, min(14, paso - 1), sel and C.panel3 or C.panel, sel and C.amarillo or nil)   -- (logros)
        local txt = op
        if op == "DIFICULTAD" then txt = "DIFICULTAD: < " .. DIFS[save.dif].nombre .. " >"
        elseif op == "SONIDO" then txt = "SONIDO: " .. (save.sonido and "SI" or "NO")
        elseif op == "MUSICA" then txt = "MUSICA: " .. (save.musica and "SI" or "NO")
        elseif op == "TRAJE" then txt = (save.doomsday > 0) and ("TRAJE: " .. ((save.trajeOn == 1) and "DOOMSDAY" or "NORMAL")) or "TRAJE DOOMSDAY: BLOQUEADO"   -- (3.0)
        elseif op == "BORRAR PARTIDA" and G.confirmar == "borrar" then txt = "SEGURO? A OTRA VEZ PARA BORRAR"
        elseif op == "LOGROS" then txt = G.LG.textoMenu() end   -- (logros) "LOGROS  120 PM"
        -- F.texto(txt, 16, y + 5, sel and C.amarillo or C.blanco)   (antes)
        F.texto(txt, 16, y + floor((min(14, paso - 1) - 5) / 2) + 1, sel and C.amarillo or C.blanco)   -- (logros)
    end
    if M.AJUSTES[G.asel] == "DIFICULTAD" then
        local ls = F.lineas(DIFS[save.dif].txt, 180)
        for k, ln in ipairs(ls) do F.texto(ln, 10, 142 + (k - 1) * 7, DIFS[save.dif].col) end
    end
    F.centro("LA PARTIDA SE GUARDA SOLA", 190, C.gris)
end
function DIB.ayuda()
    DIB.fondoMenu({0.04, 0.05, 0.12}, {0.1, 0.1, 0.2})
    F.centroS("CONTROLES", 10, C.amarillo)
    local L = {
        {"CRUCETA", "CAMINAR Y SUBIR ESCALERAS"}, {"A", "SALTAR"}, {"ABAJO + A", "DESLIZARSE"},
        {"B", "DISPARAR"}, {"MANTENER B", "DISPARO CARGADO"}, {"X / Y", "USAR BATERIA (LLENA VIDA)"},
        {"L1 / R1", "CAMBIAR DE ARMA"}, {"START", "PAUSA Y MENU DE ARMAS"}, {"SELECT+START", "SALIR DEL JUEGO"},
    }
    for i, l in ipairs(L) do
        local y = 26 + (i - 1) * 15
        panel(6, y, 188, 13, C.panel)
        F.texto(l[1], 10, y + 4, C.naranja)
        F.texto(l[2], 66, y + 4, C.blanco)
    end
    F.centro("CADA JEFE ES DEBIL AL ARMA DE OTRO JEFE", 166, C.verdeC)
    F.centro("CON 3 JEFES SE ABRE EL MUNDO ESTELAR", 175, C.cian)
    F.centro("A REGRESAR", 186, C.gris)
end
function DIB.intro()
    local nv = N.nivel
    DIB.fondoMenu({0.03, 0.03, 0.08}, N.tema.cielo[2])
    for k = 0, 4 do
        lg.setColor(1, 1, 1, 0.06)
        lg.rectangle("fill", (k * 60 + G.introT * 140) % 260 - 40, 0, 20, H)
    end
    panel(0, 62, W, 76, C.panel, C.naranja)
    lg.setColor(1, 1, 1, 1)
    local nombre, zona
    if nv <= 8 then
        local s = SPR["j_" .. nv .. ((floor(G.introT * 3) % 2 == 0) and "1" or "2")]
        lg.draw(ART.atlas, s.q, 14, 68, 0, 2, 2)
        nombre, zona = JEFES[nv].nombre, JEFES[nv].zona
    elseif nv >= 12 then
        local s = SPR["j_" .. (nv + 1) .. ((floor(G.introT * 3) % 2 == 0) and "1" or "2")]
        lg.draw(ART.atlas, s.q, 14, 68, 0, 2, 2)
        nombre, zona = JEFES[nv + 1].nombre, NOMBRE_NIVEL[nv]
    else
        sprite("tornillo_cara", 22, 70, 2.5)
        nombre, zona = (nv == 10) and "LOS 8 JEFES" or ((nv == 11) and "PROFESOR TORNILLO" or "GUARDIAN TUERCA"), NOMBRE_NIVEL[nv]
    end
    local x = 86
    local ls = F.lineas(nombre, 110 / 2)
    for k, ln in ipairs(ls) do F.grande(ln, x, 74 + (k - 1) * 13, 2, C.amarillo, true) end
    F.texto("ZONA: " .. zona, x, 112, C.grisC)
    -- F.texto("MISION " .. nv, x, 122, C.naranja) (antes)
    F.texto((nv >= 12) and ("MUNDO ESTELAR " .. (nv - 11)) or ("MISION " .. nv), x, 122, C.naranja)
    if N.tema.lunar then F.centro("POCA GRAVEDAD: SALTAS MAS ALTO!", 146, C.cian) end
    F.centroS("PREPARATE!", 160, C.blanco)
    if G.introT > 0.5 then F.centro("A EMPEZAR", 184, C.gris) end
end
function DIB.pausa()
    lg.setColor(0, 0, 0, 0.72); lg.rectangle("fill", 0, 0, W, H)
    panel(14, 14, 172, 172, C.panel, C.naranja)
    F.centroS("PAUSA - ARMAS", 20, C.amarillo)
    local ops = G.pausaOps
    -- local paso = (#ops > 12) and 9 or 12   (antes)
    local paso = (#ops > 16) and 8 or ((#ops > 12) and 9 or 12)   -- (logros) con LOGROS caben 17 opciones
    for i, o in ipairs(ops) do
        -- local y = 30 + (i - 1) * 12 (antes)
        local y = 29 + (i - 1) * paso
        local sel = i == G.psel
        -- if sel then color(C.panel3); lg.rectangle("fill", 18, y - 1, 164, 11) end (antes)
        -- if sel then color(C.panel3); lg.rectangle("fill", 18, y - 1, 164, paso - 1) end   (antes) tapaba la letra
        if sel then color(C.panel3); lg.rectangle("fill", 18, (paso < 9) and y or (y - 1), 164, paso - 1) end   -- (4.0)
        if type(o) == "number" then
            color(ARMAS[o].col); lg.rectangle("fill", 22, y + 1, 6, 6)
            F.texto(ARMAS[o].nombre, 32, y + 2, sel and C.amarillo or C.blanco)
            if o > 0 then barra(120, y + 2, ENERGIA_MAX * 2, 3, floor(HE.energia[o]), ENERGIA_MAX, ARMAS[o].col) end
            if o == HE.arma then F.texto(">", 16, y + 2, C.amarillo) end
        else
            local txt
            if o == "bateria" then txt = "USAR BATERIA (" .. save.baterias .. ")"
            elseif o == "bateriaArma" then txt = "BATERIA DE ARMAS (" .. save.bateriasArma .. ")"
            elseif o == "logros" then txt = G.LG.textoMenu()   -- (logros) "LOGROS  120 PM"
            elseif o == "forja" then txt = G.V4.FJ.textoMenu()   -- (4.0) "FORJA" o "FORJA !"
            else txt = (G.confirmar == "salir") and "SEGURO? A PARA SALIR" or "SALIR DEL NIVEL" end
            F.texto(txt, 32, y + 2, sel and C.amarillo or C.grisC)
        end
    end
    -- barra(22, 172, ...) (antes)
    barra(22, 176, HE.hpMax * 2, 3, HE.hp, HE.hpMax, C.verde)
    F.texto("VIDA", 22 + HE.hpMax * 2 + 6, 176, C.verde)
end
function DIB.armaNueva()
    local a = G.armaNueva
    DIB.fondoMenu({0.04, 0.04, 0.1}, osc(ARMAS[a].col, 0.35))
    F.centroS(G.armaRepetida and "JEFE VENCIDO OTRA VEZ!" or "ARMA NUEVA!", 16, C.amarillo)
    local nm = ARMAS[a].nombre
    F.grande(nm, floor((W - F.ancho(nm) * 2) / 2), 30, 2, ARMAS[a].col, true)
    lg.setColor(1, 1, 1, 1)
    local hs = ART.heroeF[a].parado
    lg.draw(ART.atlas, hs.q, 30, 58, 0, 3, 3)
    -- demostracion del arma
    local t = (G.armaT % 1.6)
    -- local par = BQ[({"fuego", "rayo", "hielo", "tornado", "taladro", nil, "shuriken", "burbuja"})[a]] (antes)
    local par = BQ[({"fuego", "rayo", "hielo", "tornado", "taladro", nil, "shuriken", "burbuja", "misilA", "hoja", "bombaS", "ondaA"})[a]]
    if a == 6 then
        if t < 0.5 then color(ARMAS[6].col); lg.rectangle("fill", 74, 89, 120, 3); color(C.blanco); lg.rectangle("fill", 74, 90, 120, 1) end
    elseif par then
        local s = par[floor(G.t * 6) % 2 + 1]
        lg.setColor(1, 1, 1, 1)
        lg.draw(ART.atlas, s.q, 76 + t * 80, 86 - ((a == 4) and t * 20 or 0) - s.h / 2, 0, 2, 2)
    end
    local v = M.victimaDe(a)
    panel(8, 130, 184, 34, C.panel, C.grisO)
    -- F.texto("VENCISTE A " .. JEFES[a].nombre, 14, 135, C.blanco) (antes)
    F.texto("VENCISTE A " .. JEFES[ARMAS[a].jefe].nombre, 14, 135, C.blanco)
    if v then F.texto("USALA CONTRA " .. JEFES[v].nombre .. "!", 14, 145, ARMAS[a].col) end
    F.texto("CAMBIA DE ARMA CON L1 Y R1", 14, 155, C.grisC)
    lg.setColor(1, 1, 1, 1)
    -- estrellas(88, 170, a) (antes)
    estrellas(88, 170, (a <= 8) and a or (a + 3))
    if G.armaT > 1.0 then F.centro("A CONTINUAR", 186, C.gris) end
end
function DIB.gameover()
    DIB.fondoMenu({0.1, 0.02, 0.04}, {0.02, 0.0, 0.02})
    F.grande("SIN VIDAS", floor((W - F.ancho("SIN VIDAS") * 3) / 2), 50, 3, C.rojo, true)
    local ops = {"CONTINUAR AQUI", "SALIR A MISIONES"}
    for i, o in ipairs(ops) do
        local y = 100 + (i - 1) * 20
        panel(40, y, 120, 15, (i == G.menu.go) and C.panel3 or C.panel, (i == G.menu.go) and C.amarillo or nil)
        F.centro(o, y + 5, (i == G.menu.go) and C.amarillo or C.blanco)
    end
    F.centro("TUS TORNILLOS Y ARMAS SE QUEDAN", 160, C.gris)
end
function DIB.final()
    DIB.fondoMenu({0.08, 0.12, 0.3}, {0.9, 0.55, 0.3})
    lg.setColor(1, 1, 1, 1)
    local pag = G.finPag
    if pag == 1 then
        F.centroS("EL NUCLEO DE TORNILLO EXPLOTO!", 30, C.amarillo)
        local t = min(G.finT, 2.2)
        lg.setColor(1, 1, 1, 1)
        lg.draw(ART.atlas, SPR.tornillo_cara.q, 100 + t * 30, 100 - t * 22, t * 4, 1 - t * 0.3, 1 - t * 0.3, 12, 12)
        for k = 0, 5 do
            local a = k * PI / 3 + G.t
            lg.setColor(1, 0.8, 0.3, max(0, 1 - G.finT))
            lg.rectangle("fill", 100 + cos(a) * G.finT * 40, 100 + sin(a) * G.finT * 40, 2, 2)
        end
        F.centro("EL PROFESOR SALIO VOLANDO", 120, C.blanco)
        F.centro("MUY, MUY LEJOS...", 130, C.blanco)
    elseif pag == 2 then
        F.centroS("LA CIUDAD ESTA A SALVO", 30, C.verdeC)
        lg.setColor(1, 1, 1, 1)
        lg.draw(ART.atlas, ART.heroeF[0].parado.q, 100 - 24, 60, 0, 3, 3)
        for i = 1, 8 do lg.draw(ART.atlas, SPR["j_" .. i .. "1"].q, 4 + (i - 1) * 24, 140, 0, 0.75, 0.75) end
        F.centro("LOS 8 ROBOTS AHORA SON TUS AMIGOS", 172, C.blanco)
    else
        F.grande("GRACIAS", floor((W - F.ancho("GRACIAS") * 3) / 2), 40, 3, C.amarillo, true)
        F.grande("POR JUGAR!", floor((W - F.ancho("POR JUGAR!") * 2) / 2), 64, 2, C.naranja, true)
        F.centro("MAXITRON", 100, C.verdeC)
        F.centro("UN JUEGO DE MAXIMOTO GAMES", 112, C.blanco)
        F.centro("ESTRELLAS: " .. S.numEstrellas() .. "/" .. NIVELES * 3, 130, C.dorado)
    end
    if G.finT > 1.0 then F.centro("A CONTINUAR", 188, C.gris) end
end

-- ------------------------------------------------------------------ entrada: eventos con filtro de eco
-- En la consola cada boton llega dos veces (como control Y como tecla por el .gptk).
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
M.esEco = esEco
local function accion(a) M.accion(a) end
M.accionBoton = accion
local function salir() S.guardar(); love.event.quit() end
function love.keypressed(k)
    local id = TECLA_BOTON[k]
    if k == "f11" then love.window.setFullscreen(not love.window.getFullscreen()); return end
    if not id then return end
    if esEco(id, "tecla") then return end
    if id == "start" and love.keyboard.isDown("escape") then salir(); return end
    accion(id)
end
function love.gamepadpressed(js, b)
    local id = PAD_BOTON[b]
    if not id then return end
    if esEco(id, "control") then return end
    if id == "start" and js:isGamepadDown("back") then salir(); return end
    accion(id)
end
function love.joystickadded() IN.refrescar() end
function love.joystickremoved() IN.refrescar() end

-- direcciones en los menus (con repeticion al mantener)
local rep = {dir = nil, t = 0}
local MENUS = {titulo = true, dificultad = true, seleccion = true, pausa = true, gameover = true, ayuda = true}
function M.repetir(dt)
    if not MENUS[G.estado] then rep.dir = nil; return end
    local d = nil
    if IN.arr then d = "arriba" elseif IN.aba then d = "abajo" elseif IN.izq then d = "izq" elseif IN.der then d = "der" end
    if d ~= rep.dir then
        rep.dir = d; rep.t = 0.35
        if d then accion(d) end
        return
    end
    if not d then return end
    rep.t = rep.t - dt
    if rep.t <= 0 then rep.t = 0.12; accion(d) end
end

-- ===================================================================== (2.0) ACTUALIZACION 2.0
-- DOBLE SALTO (en el TALLER), ESCUDO BURBUJA (objeto nuevo que a veces sueltan los enemigos),
-- ESCUDO DE INICIO (en el TALLER) y COMBOS (vence enemigos seguidos y ganas tornillos extra).
local V2 = {combo = 0, comboT = -99, comboVer = 0, bonus = 0}
do
    -- taller: 2 mejoras nuevas
    TIENDA[#TIENDA + 1] = {id = "dobleSalto", nombre = "DOBLE SALTO", txt = "EN EL AIRE APRIETA A OTRA VEZ Y SALTAS MAS ALTO", precio = {100}, max = 1, mejora = true}
    TIENDA[#TIENDA + 1] = {id = "escudoIni", nombre = "ESCUDO DE INICIO", txt = "EMPIEZAS CADA VIDA CON UN ESCUDO BURBUJA", precio = {120}, max = 1, mejora = true}
    V2.defBase = S.porDefecto
    S.porDefecto = function()
        local d = V2.defBase()
        d.dobleSalto, d.escudoIni, d.mejorCombo = 0, 0, 0   -- partidas viejas: empiezan en 0
        return d
    end
    V2.cargarBase = S.cargar
    S.cargar = function()
        local ok = V2.cargarBase()
        local d = ok and (S.leer("partida.lua") or S.leer("partida.bak"))
        save.mejorCombo = entero(d and d.mejorCombo, 0, 999, 0)
        return ok
    end

    -- dibujos nuevos (van al atlas junto con los demas)
    V2.extraBase = ART.extra
    ART.extra = function()
        V2.extraBase()
        local cia, bla = {0.45, 0.95, 1}, C.blanco
        local g = Lz.nuevo(10, 10)
        Lz.e(g, 5, 5, 4.6, 4.6, cia); Lz.e(g, 5, 5, 3.4, 3.4, {0.75, 1, 1}); Lz.r(g, 3, 2, 2, 1, bla); Lz.p(g, 2, 3, bla); Lz.borde(g, {0.1, 0.35, 0.6})
        ART.poner("i_escudoB", g)
        g = Lz.nuevo(22, 26)
        Lz.e(g, 11, 13, 10.6, 12.6, {0.5, 0.95, 1, 0.95}); Lz.e(g, 11, 13, 9.6, 11.6, {0.55, 0.95, 1, 0.18})
        Lz.r(g, 5, 5, 3, 1, {1, 1, 1, 0.9}); Lz.r(g, 4, 6, 1, 3, {1, 1, 1, 0.9})
        ART.poner("x_burbuja", g)
    end
    ITEM_SPR.escudoB = "i_escudoB"

    -- DOBLE SALTO
    V2.actBase = HE.actualizar
    HE.actualizar = function(dt)
        if save.dobleSalto > 0 and HE.bufSalto > 0 and not HE.enSuelo and HE.coyote <= 0 and not HE.dobleUsado
            and not HE.muerto and HE.entrando <= 0 and not HE.esc and HE.desl <= 0 and HE.herido <= 0
            and not (G.bloqueo or G.victoria or HE.auto) then
            HE.vy = SALTO * 0.88
            HE.bufSalto = 0; HE.saltando = true; HE.dobleUsado = true
            SND.tocar("salto")
            P.chispas(HE.x + HE.w / 2, HE.y + HE.h, 6, C.verdeC, 50)
        end
        V2.actBase(dt)
        if HE.enSuelo or HE.esc then HE.dobleUsado = false end
    end

    -- ESCUDO BURBUJA: te salva de un golpe (y de los pinchos)
    V2.resetBase = HE.reset
    HE.reset = function(x, y)
        V2.resetBase(x, y)
        HE.burbuja = save.escudoIni > 0
        HE.dobleUsado = false
    end
    function V2.romperBurbuja()
        HE.burbuja = false
        HE.inv = 1.0
        SND.tocar("inmune")
        local cx, cy = HE.centro()
        for k = 0, 9 do
            local a = k * PI / 5
            P.part(cx, cy, cos(a) * 60, sin(a) * 60, 0.5, (k % 2 == 0) and C.cian or C.blanco, 2, 0)
        end
        avisar("EL ESCUDO TE SALVO!", C.cian, 1.2)
    end
    V2.danarBase = HE.danar
    HE.danar = function(n)
        if HE.burbuja and not (HE.inv > 0 or HE.muerto or G.dios or HE.entrando > 0 or G.victoria) then V2.romperBurbuja(); return end
        V2.danarBase(n)
    end
    V2.peligroBase = HE.tocarPeligro
    HE.tocarPeligro = function()
        if HE.burbuja and HE.inv <= 0 and not G.dios then
            V2.romperBurbuja()
            HE.vy = -230; HE.enSuelo = false; HE.terminarDesliz()
            return
        end
        V2.peligroBase()
    end
    V2.soltarBase = P.soltar
    P.soltar = function(x, y)
        if not HE.burbuja and rnd() < 0.03 then P.item("escudoB", x, y, false); return end
        V2.soltarBase(x, y)
    end
    V2.recogerBase = P.recoger
    P.recoger = function(it)
        if it.id == "escudoB" then
            it.activo = false
            HE.burbuja = true
            SND.tocar("vida")
            avisar("ESCUDO BURBUJA!", C.cian, 1.4)
            return
        end
        V2.recogerBase(it)
    end
    V2.loteBase = DIB.llenarLote
    DIB.llenarLote = function(cam)
        V2.loteBase(cam)
        if HE.burbuja and not HE.muerto and HE.entrando <= 0 then
            local l = ART.lote
            l:setColor(1, 1, 1, 0.65 + 0.3 * sin(G.t * 8))
            l:add(SPR.x_burbuja.q, floor(HE.x + HE.w / 2 - 11), floor(HE.y + HE.h - 23))
            l:setColor(1, 1, 1, 1)
        end
    end

    -- COMBOS: vence enemigos seguiditos (menos de 1.6 segundos entre uno y otro)
    V2.morirBase = EN.morir
    EN.morir = function(e)
        V2.morirBase(e)
        local t = G.t
        if t - V2.comboT < 1.6 then V2.combo = V2.combo + 1 else V2.combo = 1 end
        V2.comboT = t
        if V2.combo >= 2 then
            V2.comboVer = 1.5
            V2.bonus = 0
            if V2.combo >= 3 then
                V2.bonus = min(5, V2.combo - 2)
                save.tornillos = min(9999, save.tornillos + V2.bonus); save.total = save.total + V2.bonus
                SND.tocar("tornillo")
            end
            if V2.combo > save.mejorCombo then save.mejorCombo = V2.combo end
        end
    end
    V2.nActBase = N.actualizar
    N.actualizar = function(dt)
        V2.nActBase(dt)
        if V2.comboVer > 0 then V2.comboVer = V2.comboVer - dt end
    end
    V2.COLS = {C.amarillo, C.naranja, C.cian, C.verdeC}
    V2.hudBase = DIB.hud
    DIB.hud = function()
        V2.hudBase()
        if V2.comboVer > 0 and V2.combo >= 2 and G.estado ~= "pausa" then
            local c = V2.COLS[floor(G.t * 8) % 4 + 1]
            F.sombra("COMBO x" .. NUM[V2.combo], 4, 15, c)
            if V2.bonus > 0 then F.sombra("+" .. NUM[V2.bonus], 4, 23, C.grisC) end
        end
    end
    -- en MEDALLAS sale tu mejor combo
    V2.medBase = DIB.medallas
    DIB.medallas = function()
        V2.medBase()
        F.texto("MEJOR COMBO: x" .. NUM[save.mejorCombo or 0], 120, 175, C.amarillo)
    end
end

-- ===================================================================== (3.0) ACTUALIZACION 3.0 DOOMSDAY
-- DOOMSDAY "SOBRECARGA DEL SISTEMA": a veces, en medio de un nivel, suena la sirena, la pantalla se pone roja
-- con fallas, aparece EL REY DEL FIN (villano original), la camara se BLOQUEA y llegan muchos VIRUSITOS; a media cuenta
-- baja el VIRUS GIGANTE. Si aguantas la cuenta SOBREVIVES (tornillos y el TRAJE DOOMSDAY, exclusivo, en AJUSTES) y
-- luego baja EL REY DEL FIN como JEFE FINAL: si lo vences, el premio mas grande.
-- Tambien: LLUVIA DE TORNILLOS, TORNILLO ARCOIRIS, 2 mejoras nuevas en el TALLER y 3 medallas nuevas.
local V3 = {sinDoom = 0, txt = {}}
do
    V3.DUR = 50          -- segundos de DOOMSDAY
    V3.VIRUS_EN = 32     -- el VIRUS GIGANTE baja cuando quedan estos segundos
    V3.ROJO2 = {1, 0.15, 0.1}

    -- ------------------------------------------------ enemigos nuevos (solo salen en el DOOMSDAY)
    ENE.virusito = {comp = "virusito", hp = 2, dano = 2, w = 10, h = 10, vel = 30}
    ENE.virusG = {comp = "virusG", hp = 40, dano = 4, w = 34, h = 30}
    VUELAN.virusito, VUELAN.virusG = true, true
    -- EL REY DEL FIN (villano original): robot rey gigante, JEFE FINAL del DOOMSDAY
    ENE.rey = {comp = "rey", hp = 60, dano = 4, w = 30, h = 34}
    VUELAN.rey = true
    function COMP.rey(e, d, dt)
        local meta = 40 + sin(e.t * 1.3) * 7
        if e.y < meta - 1 then e.y = min(meta, e.y + 35 * dt) else e.y = meta end
        local cx = G.cam + W / 2 + sin(e.t * 0.55) * 62
        e.x = U.acercar(e.x, cx - e.w / 2, 45 * dt)
        e.dir = (HE.x + HE.w / 2 < e.x + e.w / 2) and -1 or 1
        if V3.cine then return end
        e.sig = (e.sig or 2.5) - dt
        if e.sig <= 0 and e.y >= meta - 2 then
            e.sig = 1.9
            e.ataque = (e.ataque or 0) % 3 + 1
            e.pose = 0.35
            local bx, by = e.x + e.w / 2, e.y + e.h / 2
            if e.ataque == 1 then
                -- abanico de 5 rayos hacia ti
                local vx, vy = BL.apuntar(bx, by, 85)
                local a0 = atan2(vy, vx)
                for k = -2, 2 do local a = a0 + k * 0.28; BL.enemiga("eG", bx, by, cos(a) * 85, sin(a) * 85, 3) end
            elseif e.ataque == 2 then
                -- lluvia de coronitas: caen desde arriba, con huecos para esquivar
                local hueco = floor(rnd() * 6)
                for k = 0, 6 do if k ~= hueco and k ~= hueco + 1 then BL.enemiga("e", G.cam + 14 + k * 28, 14, 0, 70, 3) end end
            else
                for k = -1, 1, 2 do V3.virusito(bx + k * 18, by) end
            end
            SND.tocar("rayo")
        end
    end
    -- el virusito vuela directo hacia ti (despacito, con un bailecito)
    function COMP.virusito(e, d, dt)
        if V3.cine then return end
        local hx, hy = HE.centro()
        local dx, dy = hx - (e.x + e.w / 2), hy - (e.y + e.h / 2)
        local l = max(1, sqrt(dx * dx + dy * dy))
        e.dir = (dx < 0) and -1 or 1
        e.x = e.x + dx / l * d.vel * dt
        e.y = e.y + dy / l * d.vel * dt + sin(e.t * 5) * 14 * dt
    end
    -- el VIRUS GIGANTE flota arriba, dispara en estrella, apunta y llama virusitos
    function COMP.virusG(e, d, dt)
        local meta = 34 + sin(e.t * 1.6) * 6
        if e.y < meta - 1 then e.y = min(meta, e.y + 40 * dt) else e.y = meta end
        local cx = G.cam + W / 2 + sin(e.t * 0.7) * 58
        e.x = U.acercar(e.x, cx - e.w / 2, 50 * dt)
        e.dir = (HE.x + HE.w / 2 < e.x + e.w / 2) and -1 or 1
        e.sig = (e.sig or 2) - dt
        if e.sig <= 0 and e.y >= meta - 2 then
            e.sig = 1.7
            e.ataque = (e.ataque or 0) % 3 + 1
            e.pose = 0.3
            local bx, by = e.x + e.w / 2, e.y + e.h / 2
            if e.ataque == 1 then
                for k = 0, 7 do local a = k * PI / 4 + e.t; BL.enemiga("e", bx, by, cos(a) * 70, sin(a) * 70, 3) end
            elseif e.ataque == 2 then
                for k = 0, 2 do local vx, vy = BL.apuntar(bx, by, 95 + k * 25); BL.enemiga("eG", bx, by, vx, vy, 3) end
            else
                for k = -1, 1, 2 do V3.virusito(bx + k * 16, by) end
            end
            SND.tocar("rayo")
        end
    end
    function V3.contarVirus()
        local n = 0
        for i = 1, #P.ene do local e = P.ene[i]; if e.activo and e.id == "virusito" then n = n + 1 end end
        return n
    end
    function V3.virusito(x, y)
        local e = EN.crear("virusito", x, y + 10, 0)
        if e then e.x, e.y = x - e.w / 2, y - e.h / 2 end
        return e
    end

    -- ------------------------------------------------ dibujos nuevos (al atlas, junto con los demas)
    V3.extraBase = ART.extra
    ART.extra = function()
        V3.extraBase()
        local rojo, rojoO, mor, morO, bla = {0.95, 0.18, 0.25}, {0.45, 0.04, 0.1}, {0.6, 0.2, 0.85}, {0.28, 0.06, 0.4}, C.blanco
        -- VIRUSITO (2 cuadros: las puntas se mueven)
        for f = 1, 2 do
            local g = Lz.nuevo(14, 14)
            for k = 0, 7 do
                local a = k * PI / 4 + ((f == 2) and PI / 8 or 0)
                Lz.l(g, 7, 7, 7 + cos(a) * 6, 7 + sin(a) * 6, morO)
                Lz.p(g, 7 + cos(a) * 6, 7 + sin(a) * 6, C.verdeC)
            end
            Lz.e(g, 7, 7, 4.2, 4.2, mor); Lz.e(g, 7, 7, 2.6, 2.6, rojo)
            Lz.r(g, 6, 5, 3, 3, bla); Lz.p(g, 7, 6, C.oscuro)
            Lz.borde(g)
            ART.poner("e_virusito" .. f, g, true)
        end
        -- VIRUS GIGANTE (2 cuadros: puntas que laten y la boca)
        for f = 1, 2 do
            local g = Lz.nuevo(40, 36)
            local L = (f == 1) and 18 or 16
            for k = 0, 11 do
                local a = k * PI / 6 + ((f == 2) and PI / 12 or 0)
                Lz.l(g, 20, 18, 20 + cos(a) * L, 18 + sin(a) * (L - 2), morO)
                Lz.e(g, 20 + cos(a) * L, 18 + sin(a) * (L - 2), 1.6, 1.6, C.verdeC)
            end
            Lz.e(g, 20, 18, 13, 12, morO); Lz.e(g, 20, 18, 12, 11, mor); Lz.e(g, 20, 19, 9, 8, rojoO)
            Lz.e(g, 20, 15, 6, 5, bla); Lz.e(g, 20, 15, 3, 3, rojo); Lz.p(g, 20, 15, C.oscuro)
            Lz.r(g, 13, 23, 15, (f == 1) and 2 or 4, C.oscuro)
            for k = 0, 3 do Lz.p(g, 14 + k * 4, 23, bla) end
            Lz.r(g, 8, 10, 4, 1, C.verdeC); Lz.r(g, 29, 25, 5, 1, C.cian)   -- fallas (glitch)
            Lz.borde(g)
            ART.poner("e_virusG" .. f, g, true)
        end
        -- EL REY DEL FIN: armadura AZUL con detalles de metal, corona dorada de picos y ojos rojos (2 cuadros: ojos y propulsores)
        local negro, metal, metalC, oro, oroO, ojo = {0.04, 0.07, 0.18}, {0.14, 0.3, 0.8}, {0.42, 0.64, 1}, C.dorado, {0.6, 0.42, 0.08}, {1, 0.12, 0.1}
        for f = 1, 2 do
            local g = Lz.nuevo(40, 44)
            -- corona de picos
            for k = 0, 4 do local h = (k == 2) and 7 or ((k == 1 or k == 3) and 5 or 4); Lz.r(g, 10 + k * 4, 7 - h, 3, h + 1, oro); Lz.p(g, 11 + k * 4, 7 - h, C.blanco) end
            Lz.r(g, 9, 6, 22, 4, oro); Lz.r(g, 9, 9, 22, 1, oroO); Lz.p(g, 19, 7, ojo); Lz.p(g, 20, 7, ojo)
            -- cabeza
            Lz.r(g, 11, 10, 18, 11, metal); Lz.r(g, 12, 11, 16, 2, metalC); Lz.r(g, 11, 20, 18, 1, negro)
            Lz.r(g, 13, 14, 5, 3, negro); Lz.r(g, 22, 14, 5, 3, negro)
            Lz.r(g, 14, 15, 3, 1, (f == 1) and ojo or {1, 0.6, 0.3}); Lz.r(g, 23, 15, 3, 1, (f == 1) and ojo or {1, 0.6, 0.3})
            Lz.r(g, 16, 18, 8, 1, negro)
            -- cuerpo y hombros
            Lz.r(g, 5, 21, 30, 4, C.grisC); Lz.r(g, 5, 24, 30, 1, C.gris); Lz.r(g, 8, 25, 24, 11, metal); Lz.r(g, 8, 33, 24, 2, C.gris); Lz.r(g, 8, 35, 24, 1, negro)
            Lz.p(g, 11, 22, C.grisO); Lz.p(g, 28, 22, C.grisO); Lz.r(g, 11, 12, 1, 6, C.grisC); Lz.r(g, 28, 12, 1, 6, C.grisC)
            Lz.e(g, 20, 29, 3.4, 3.4, oro); Lz.e(g, 20, 29, 1.6, 1.6, ojo)
            -- brazos
            Lz.r(g, 2, 25, 5, 9, metal); Lz.r(g, 33, 25, 5, 9, metal); Lz.r(g, 2, 33, 5, 2, oro); Lz.r(g, 33, 33, 5, 2, oro)
            -- propulsores
            Lz.r(g, 12, 36, 5, 3, negro); Lz.r(g, 23, 36, 5, 3, negro)
            local fl = (f == 1) and 4 or 2
            Lz.r(g, 13, 39, 3, fl, C.naranja); Lz.r(g, 24, 39, 3, fl, C.naranja); Lz.p(g, 14, 39, C.amarillo); Lz.p(g, 25, 39, C.amarillo)
            Lz.borde(g)
            ART.poner("e_rey" .. f, g, true)
        end
        -- DOOMSITA: cristal rojo y morado que brilla (moneda exclusiva del DOOMSDAY)
        do
            local g = Lz.nuevo(8, 11)
            Lz.r(g, 3, 0, 2, 11, {0.6, 0.1, 0.55}); Lz.r(g, 2, 2, 4, 7, {0.85, 0.1, 0.25}); Lz.r(g, 1, 4, 6, 3, {0.55, 0.12, 0.75})
            Lz.r(g, 3, 1, 1, 4, {1, 0.6, 0.7}); Lz.p(g, 2, 3, C.blanco); Lz.p(g, 5, 7, {1, 0.4, 0.5})
            Lz.borde(g, C.moradoO)
            ART.poner("i_doomsita", g, true)
        end
        -- TORNILLO ARCOIRIS
        local g = Lz.nuevo(10, 10)
        Lz.e(g, 5, 5, 4.4, 4.4, C.dorado); Lz.e(g, 5, 5, 3, 3, C.cian); Lz.e(g, 5, 5, 1.6, 1.6, C.rosa)
        Lz.r(g, 2, 2, 2, 1, bla); Lz.borde(g, C.moradoO)
        ART.poner("i_tornilloA", g, true)
        -- TRAJE DOOMSDAY: el mismo MAXITRON pero negro y rojo con visor de lava
        local guard = {}
        for _, k in ipairs({"naranja", "naranjaC", "naranjaO", "verde", "verdeC", "verdeO"}) do guard[k] = C[k] end
        C.naranja, C.naranjaC, C.naranjaO = {0.2, 0.18, 0.24}, {0.38, 0.35, 0.42}, {0.08, 0.07, 0.1}
        C.verde, C.verdeC, C.verdeO = {0.86, 0.12, 0.14}, {1, 0.5, 0.3}, {0.42, 0.03, 0.06}
        ART.heroe({1, 0.45, 0.05}, "D")
        for k, v in pairs(guard) do C[k] = v end
        V3.traje = {}
        for nombre, s in pairs(ART.heroeF[0]) do V3.traje[s] = ART.heroeF.D[nombre] end
    end
    ITEM_SPR.tornilloA = "i_tornilloA"
    ITEM_SPR.doomsita = "i_doomsita"
    function V3.soltarDoomsitas(x, y, n)
        for k = 1, n do
            local it = P.item("doomsita", x + (k - (n + 1) / 2) * 9, y, false)
            if it then it.vida = 12 end
        end
    end
    V3.sprBase = DIB.heroeSpr
    DIB.heroeSpr = function()
        local s = V3.sprBase()
        if save.trajeOn == 1 and (HE.arma or 0) == 0 and V3.traje then return V3.traje[s] or s end
        return s
    end

    -- ------------------------------------------------ sonidos nuevos: SIRENA y FALLA
    V3.sndBase = SND.cargar
    SND.cargar = function()
        V3.sndBase()
        SFX.sirena = generar(1.6, function(t, p)
            local f = (floor(p * 4) % 2 == 0) and 700 or 520
            return triangulo(f, t) * 0.7 + cuadrada(f, t) * 0.3
        end, 0.13)
        SFX.falla = generar(0.3, function(t, p) return ((floor(p * 18) % 2 == 0) and ruido() or cuadrada(90 + 400 * p, t)) end, 0.08)
    end

    -- ------------------------------------------------ TALLER: 2 mejoras nuevas
    TIENDA[#TIENDA + 1] = {id = "tornDoble", nombre = "TORNILLO DOBLE", txt = "CADA TORNILLO QUE RECOGES VALE DOBLE", precio = {150}, max = 1, mejora = true}
    TIENDA[#TIENDA + 1] = {id = "coronaReal", nombre = "CORONA REAL", txt = "EXCLUSIVO DOOMSDAY: UNA CORONA DORADA PARA MAXITRON. SE PAGA CON DOOMSITA", precio = {5}, max = 1, mejora = true, doomsita = true}
    TIENDA[#TIENDA + 1] = {id = "escudoDoom", nombre = "ESCUDO DOOMSITA", txt = "EXCLUSIVO DOOMSDAY: CADA DOOMSDAY EMPIEZA CON UN ESCUDO QUE AGUANTA UN GOLPE. SE PAGA CON DOOMSITA", precio = {6}, max = 1, mejora = true, doomsita = true}
    TIENDA[#TIENDA + 1] = {id = "segunda", nombre = "SEGUNDA OPORTUNIDAD", txt = "UNA VEZ POR NIVEL, EL GOLPE QUE TE IBA A VENCER TE DEJA CON 8 DE VIDA", precio = {140}, max = 1, mejora = true}
    -- medallas nuevas
    MEDALLAS[#MEDALLAS + 1] = {id = "doomsday", nombre = "SOBREVIVISTE AL DOOMSDAY"}
    MEDALLAS[#MEDALLAS + 1] = {id = "antivirus", nombre = "VENCISTE AL VIRUS GIGANTE"}
    MEDALLAS[#MEDALLAS + 1] = {id = "lluvia", nombre = "15 TORNILLOS DE LA LLUVIA"}
    MEDALLAS[#MEDALLAS + 1] = {id = "reyfin", nombre = "DERROTASTE AL REY DEL FIN"}
    -- AJUSTES: el TRAJE DOOMSDAY se pone y se quita aqui
    table.insert(M.AJUSTES, 5, "TRAJE")

    -- ------------------------------------------------ guardado: campos nuevos (las partidas viejas empiezan en 0)
    V3.defBase = S.porDefecto
    S.porDefecto = function()
        local d = V3.defBase()
        d.tornDoble, d.segunda, d.doomsday, d.virus, d.trajeOn, d.reyes = 0, 0, 0, 0, 0, 0
        d.doomsitas, d.coronaReal, d.escudoDoom = 0, 0, 0
        return d
    end
    V3.textoBase = S.texto
    S.texto = function()
        local s = V3.textoBase()
        local x = "tornDoble=" .. save.tornDoble .. ",segunda=" .. save.segunda .. ",doomsday=" .. save.doomsday .. ",virus=" .. save.virus .. ",trajeOn=" .. save.trajeOn .. ",reyes=" .. save.reyes .. ",doomsitas=" .. save.doomsitas .. ",coronaReal=" .. save.coronaReal .. ",escudoDoom=" .. save.escudoDoom .. ","
        return s:sub(1, -2) .. x .. "}"
    end
    V3.cargarBase = S.cargar
    S.cargar = function()
        local ok = V3.cargarBase()
        local d = ok and (S.leer("partida.lua") or S.leer("partida.bak"))
        save.doomsday = entero(d and d.doomsday, 0, 9999, 0)
        save.virus = entero(d and d.virus, 0, 9999, 0)
        save.reyes = entero(d and d.reyes, 0, 9999, 0)
        save.doomsitas = entero(d and d.doomsitas, 0, 999, 0)
        save.trajeOn = (save.doomsday > 0) and entero(d and d.trajeOn, 0, 1, 0) or 0
        return ok
    end

    V3.comprarBase = M.comprar
    M.comprar = function(i)
        local it = TIENDA[i]
        if not it.doomsita then return V3.comprarBase(i) end
        local tiene = save[it.id]
        if tiene >= it.max then SND.tocar("no"); avisar("YA LO TIENES", C.gris, 1.2); return false end
        local precio = it.precio[1]
        if save.doomsitas < precio then SND.tocar("no"); avisar("TE FALTAN " .. (precio - save.doomsitas) .. " DOOMSITAS", C.rojo, 1.6); return false end
        save.doomsitas = save.doomsitas - precio
        save[it.id] = tiene + 1
        SND.tocar("compra")
        avisar("EXCLUSIVO DOOMSDAY: " .. it.nombre, {1, 0.35, 0.6}, 1.6)
        S.guardar()
        return true
    end
    -- CORONA REAL encima del casco de MAXITRON
    V3.loteBase = DIB.llenarLote
    DIB.llenarLote = function(cam)
        V3.loteBase(cam)
        if save.coronaReal > 0 and not HE.muerto and HE.entrando <= 0 and not (G.victoria and G.victoria.t > 1.6)
            and not (HE.inv > 0 and floor(HE.inv * 20) % 2 == 0) then
            local l = ART.lote
            local x, y = floor(HE.x + HE.w / 2 - 4), floor(HE.y + HE.h - 18)
            rect(l, x, y + 1, 8, 2, C.dorado); rect(l, x, y - 1, 1, 2, C.dorado); rect(l, x + 3, y - 2, 2, 3, C.dorado); rect(l, x + 7, y - 1, 1, 2, C.dorado)
            rect(l, x + 3, y + 1, 2, 1, C.rojo); rect(l, x + 3, y - 2, 1, 1, C.blanco)
            l:setColor(1, 1, 1, 1)
        end
    end

    -- ------------------------------------------------ TORNILLO DOBLE, TORNILLO ARCOIRIS y la lluvia
    V3.soltarBase = P.soltar
    P.soltar = function(x, y)
        if rnd() < 0.015 then P.item("tornilloA", x, y, false); return end
        V3.soltarBase(x, y)
    end
    V3.recogerBase = P.recoger
    P.recoger = function(it)
        local id = it.id
        if id == "doomsita" then
            it.activo = false
            save.doomsitas = min(999, save.doomsitas + 1)
            SND.tocar("check"); P.chispas(it.x + 4, it.y + 5, 5, {1, 0.3, 0.6}, 50)
            avisar("DOOMSITA! TIENES " .. save.doomsitas, {1, 0.35, 0.6}, 1.2)
            return
        end
        if id == "tornilloA" then
            it.activo = false
            local n = (save.tornDoble > 0) and 50 or 25
            save.tornillos = min(9999, save.tornillos + n); save.total = save.total + n
            SND.tocar("vida"); avisar("TORNILLO ARCOIRIS! +" .. n, C.cian, 1.4)
            if G.LG then G.LG.ganar("arcoiris") end   -- (logros) secreto: TORNILLO ARCOIRIS
            return
        end
        V3.recogerBase(it)
        if id == "tornillo" or id == "tornilloG" then
            if save.tornDoble > 0 then
                local n = (id == "tornillo") and 1 or 5
                save.tornillos = min(9999, save.tornillos + n); save.total = save.total + n
            end
            if V3.lluvia then
                V3.lluviaN = (V3.lluviaN or 0) + 1
                if V3.lluviaN >= 15 then medalla("lluvia") end
            end
        end
    end

    -- ------------------------------------------------ SEGUNDA OPORTUNIDAD
    V3.danarBase = HE.danar
    HE.danar = function(n)
        if save.segunda > 0 and not N.segundaUsada and not HE.burbuja and not (HE.inv > 0 or HE.muerto or G.dios or HE.entrando > 0 or G.victoria) then
            local n2 = max(1, floor(n * DIFS[save.dif].dano + 0.5))
            if HE.hp - n2 <= 0 then
                N.segundaUsada = true
                HE.hp = n2 + 8
                V3.danarBase(n)
                avisar("SEGUNDA OPORTUNIDAD!", C.verdeC, 1.6)
                SND.tocar("inmune")
                return
            end
        end
        V3.danarBase(n)
    end

    -- ------------------------------------------------ cada nivel: se decide si habra DOOMSDAY o LLUVIA DE TORNILLOS
    V3.iniBase = N.iniciar
    N.iniciar = function(nivel)
        V3.doom, V3.doomEn, V3.lluviaEn, V3.lluvia, V3.banner = nil, nil, nil, nil, nil
        V3.cine, V3.bannerRey = nil, nil
        N.segundaUsada = false
        V3.iniBase(nivel)
        local puede = nivel <= 8 or nivel >= 12   -- (en la FORTALEZA no)
        if not puede then V3.forzar = nil; return end
        local prob = min(0.4, 0.12 + 0.05 * V3.sinDoom)
        if save.doomsday == 0 and V3.sinDoom >= 3 then prob = 1 end   -- el primero llega pronto
        if V3.forzar or rnd() < prob then
            V3.forzar = nil
            V3.sinDoom = 0
            V3.doomEn = V3.forzarEn or (25 + rnd() * 35)
        else
            V3.sinDoom = V3.sinDoom + 1
            if rnd() < 0.3 then V3.lluviaEn = 12 + rnd() * 30 end
        end
    end
    -- si te vencen en el DOOMSDAY se pierde como siempre (y ya no vuelve en este intento)
    V3.reiBase = N.reiniciar
    N.reiniciar = function()
        V3.doom, V3.banner, V3.lluvia = nil, nil, nil
        V3.cine, V3.bannerRey = nil, nil
        V3.reiBase()
    end
    V3.arenasBase = N.arenasAct
    N.arenasAct = function() if V3.doom then return end; V3.arenasBase() end

    function V3.puedeEmpezar()
        if N.lock or JF.b.activo or G.bloqueo or G.victoria or HE.muerto or HE.entrando > 0 or N.camPaneo then return false end
        if not HE.enSuelo or HE.plat or HE.esc then return false end
        if N.pasillo and G.cam + W > N.pasillo.x - 2 * T then return false end
        for _, a in ipairs(N.arenas) do
            if not a.hecho and a.x < G.cam + W + 40 and a.x + 25 * T > G.cam - 40 then return false end
        end
        return true
    end
    -- ESCENAS DE CINE: barras negras arriba y abajo, el REY DEL FIN habla y la camara tiembla
    function V3.empezarCine(tipo, dur)
        V3.cine = {tipo = tipo, t = dur, dur = dur}
        G.bloqueo = true
        BL.limpiar(true)
    end
    V3.danarCine = HE.danar
    HE.danar = function(n) if V3.cine then return end; V3.danarCine(n) end
    function V3.empezar()
        V3.doom = {t = V3.DUR, spawnT = 1.2, virus = nil}
        V3.doomEn = nil
        N.lock = G.cam; N.camPaneo = false
        V3.banner = nil
        V3.empezarCine("inicio", 4.6)
        V3.doom.spawnT = 1.5
        if save.escudoDoom > 0 then HE.burbuja = true end   -- ESCUDO DOOMSITA
        G.temblor = 0.4
        SND.tocar("sirena")
        MUS.tocar("jefe")
    end
    -- limpia virusitos, virus gigante y balas enemigas
    function V3.limpiarVirus()
        for i = 1, #P.ene do
            local e = P.ene[i]
            if e.activo and (e.id == "virusito" or e.id == "virusG") then
                P.explo(e.x + e.w / 2 - 8, e.y + e.h / 2 - 8)
                e.activo = false
            end
        end
        BL.limpiar(true)
    end
    function V3.premio(n)
        save.tornillos = min(9999, save.tornillos + n); save.total = save.total + n
        if save.total >= 300 then medalla("rico") end
    end
    -- se acabo la cuenta: SOBREVIVISTE (premio) ... y baja EL REY DEL FIN como JEFE FINAL
    function V3.sobrevivir()
        local d = V3.doom
        d.rey = true; d.reyEn = 3.2
        V3.limpiarVirus()
        V3.premio(150)
        save.doomsday = min(9999, save.doomsday + 1)
        local traje = save.doomsday == 1
        if traje then save.trajeOn = 1 end   -- la primera vez ya te lo pones
        V3.banner = {tipo = "ganaste", t = 3.2, premio = 150, traje = traje}
        medalla("doomsday")
        SND.tocar("arma")
        G.flash = 0.2
        S.guardar()
    end
    -- venciste al VIRUS GIGANTE a media cuenta: premio extra (el DOOMSDAY sigue)
    function V3.virusVencido()
        save.virus = min(9999, save.virus + 1)
        V3.premio(100)
        medalla("antivirus")
        avisar("VENCISTE AL VIRUS GIGANTE! +100", C.verdeC, 2)
        S.guardar()
    end
    -- DERROTASTE AL REY DEL FIN: el premio mas grande y se acaba el DOOMSDAY
    function V3.ganarRey(e)
        V3.doom = nil
        V3.empezarCine("fin", 4.2)
        if e then V3.cine.x, V3.cine.y = e.x + e.w / 2 - G.cam, e.y + e.h / 2 end
        V3.limpiarVirus()
        N.lock = nil; N.camPaneo = true
        V3.premio(400)
        save.reyes = min(9999, save.reyes + 1)
        if save.vidas < 9 then save.vidas = save.vidas + 1 end
        V3.bannerRey = {tipo = "rey", t = 5, premio = 400}   -- sale cuando acaba la escena final
        medalla("reyfin")
        SND.tocar("arma")
        G.flash = 0.3; G.temblor = 0.6
        MUS.tocar(N.tema.mus)
        S.guardar()
    end
    V3.morirBase = EN.morir
    EN.morir = function(e)
        V3.morirBase(e)
        if not V3.doom then return end
        local x, y = e.x + e.w / 2, e.y + e.h / 2
        if e.id == "virusito" then if rnd() < 0.35 then V3.soltarDoomsitas(x, y, 1) end
        elseif e.id == "virusG" then V3.virusVencido(); V3.soltarDoomsitas(x, y, 3)
        elseif e.id == "rey" then V3.soltarDoomsitas(x, y, 5); V3.ganarRey(e) end
    end

    V3.nActBase = N.actualizar
    N.actualizar = function(dt)
        V3.nActBase(dt)
        if G.estado ~= "juego" then return end
        if V3.banner then V3.banner.t = V3.banner.t - dt; if V3.banner.t <= 0 then V3.banner = nil end end
        -- LLUVIA DE TORNILLOS (8 segundos)
        if V3.lluviaEn and N.tNivel >= V3.lluviaEn and not N.lock and not JF.b.activo and not G.victoria then
            V3.lluviaEn = nil; V3.lluvia = 8; V3.lluviaT = 0; V3.lluviaN = 0
            avisar("LLUVIA DE TORNILLOS!", C.dorado, 2); SND.tocar("vida")
        end
        if V3.lluvia then
            V3.lluvia = V3.lluvia - dt
            V3.lluviaT = V3.lluviaT - dt
            if V3.lluviaT <= 0 then
                V3.lluviaT = 0.28
                P.item((rnd() < 0.12) and "tornilloG" or "tornillo", G.cam + 12 + rnd() * (W - 24), 16, false)
            end
            if V3.lluvia <= 0 then V3.lluvia = nil end
        end
        -- escena de cine en curso: todo espera, la camara tiembla
        local c = V3.cine
        if c then
            c.t = c.t - dt
            G.temblor = max(G.temblor, 0.12)
            if c.tipo == "fin" then
                c.boom = (c.boom or 0) - dt
                if c.boom <= 0 and c.t > 1.2 then
                    c.boom = 0.3
                    P.explo(G.cam + (c.x or W / 2) - 8 + (rnd() - 0.5) * 30, (c.y or 50) + (c.dur - c.t) * 30 - 8 + (rnd() - 0.5) * 24)
                    SND.tocar("boom")
                end
            end
            if c.t <= 0 then
                V3.cine = nil; G.bloqueo = false
                if c.tipo == "fin" then V3.banner = V3.bannerRey; V3.bannerRey = nil; SND.tocar("vida") end
            end
            return
        end
        -- DOOMSDAY
        if V3.doomEn and not V3.doom and N.tNivel >= V3.doomEn and V3.puedeEmpezar() then V3.empezar() end
        local d = V3.doom
        if not d or HE.muerto then return end
        if not d.rey then d.t = d.t - dt end
        if d.rey then
            -- JEFE FINAL: EL REY DEL FIN
            if d.reyEn then
                d.reyEn = d.reyEn - dt
                if d.reyEn <= 0 then
                    d.reyEn = nil
                    local e = EN.crear("rey", G.cam + W / 2, 40, 0)
                    if e then
                        e.hp = floor(ENE.rey.hp * DIFS[save.dif].jefeHp + 0.5)
                        V3.reyMax = e.hp
                        e.x, e.y = G.cam + W / 2 - e.w / 2, -e.h - 6
                        e.sinPremio = true
                        V3.reyE = e
                    end
                    V3.empezarCine("llega", 2.8)
                    SND.tocar("alarma"); SND.tocar("sirena")
                    G.temblor = 0.7
                end
            end
            d.tiembla = (d.tiembla or 3) - dt
            if d.tiembla <= 0 then d.tiembla = 3 + rnd() * 2; G.temblor = max(G.temblor, 0.2) end
            return
        end
        if d.t <= 0 then V3.sobrevivir(); return end
        if d.t <= 10 and not d.sirena then d.sirena = true; SND.tocar("sirena") end
        if d.t <= V3.VIRUS_EN and not d.virus then
            d.virus = true
            local e = EN.crear("virusG", G.cam + W / 2, 40, 0)
            if e then
                e.hp = floor(ENE.virusG.hp * DIFS[save.dif].jefeHp + 0.5)
                V3.virusMax = e.hp
                e.x, e.y = G.cam + W / 2 - e.w / 2, -e.h
                V3.virusE = e
            end
            avisar("VIRUS GIGANTE!", C.rojo, 2)
            SND.tocar("alarma")
            G.temblor = 0.5
        end
        -- llegan virusitos por los lados (menos cuando ya esta el gigante)
        d.spawnT = d.spawnT - dt
        if d.spawnT <= 0 then
            d.spawnT = d.virus and 3.2 or 1.5
            if V3.contarVirus() < (d.virus and 3 or 6) then
                local izq = rnd() < 0.5
                V3.virusito(izq and (G.cam + 6) or (G.cam + W - 6), 40 + rnd() * 90)
                SND.tocar("falla")
            end
        end
        -- la pantalla tiembla de a ratitos
        d.tiembla = (d.tiembla or 3) - dt
        if d.tiembla <= 0 then d.tiembla = 2.5 + rnd() * 2; G.temblor = max(G.temblor, 0.2) end
    end

    -- ------------------------------------------------ dibujo: pantalla roja con fallas, cuenta, barra del virus y letreros
    V3.mundoBase = DIB.mundo
    DIB.mundo = function()
        V3.mundoBase()
        local d = V3.doom
        if d then
            local a = 0.12 + 0.06 * sin(G.t * 6) + ((d.t <= 10) and 0.06 or 0)
            lg.setColor(1, 0.02, 0.06, a); lg.rectangle("fill", 0, 0, W, H)
            -- fallas: rayas que saltan de lugar (cambian 12 veces por segundo, sin tablas nuevas)
            local s = floor(G.t * 12)
            for k = 1, 6 do
                local h = (s * 7919 + k * 104729) % 997
                if h % 3 ~= 0 then
                    local par = k % 2 == 0
                    lg.setColor(par and 0.2 or 1, par and 1 or 0.1, par and 1 or 0.2, 0.3)
                    lg.rectangle("fill", (h % 23) - 11, h % H, W, 1 + h % 4)
                end
            end
            lg.setColor(1, 0.1, 0.1, 0.55 + 0.25 * sin(G.t * 8))
            lg.rectangle("fill", 0, 0, W, 2); lg.rectangle("fill", 0, H - 2, W, 2)
            lg.rectangle("fill", 0, 2, 2, H - 4); lg.rectangle("fill", W - 2, 2, 2, H - 4)
        end
    end
    function V3.glitchTxt(s, y, c)
        local x = floor((W - F.ancho(s)) / 2)
        local o = (floor(G.t * 10) % 3 == 0) and 1 or 0
        F.texto(s, x - 1 - o, y, C.cian, 0.7)
        F.texto(s, x + 1 + o, y, V3.ROJO2, 0.7)
        F.sombra(s, x, y, c)
    end
    function V3.barraJefe(nombre, e, maxHp, col)
        lg.setColor(0, 0, 0, 0.55); lg.rectangle("fill", W - 58, 13, 56, 14)
        F.texto(nombre, W - 4 - F.ancho(nombre), 15, col)
        color(C.oscuro); lg.rectangle("fill", W - 55, 21, 52, 4)
        color(C.rojo); lg.rectangle("fill", W - 54, 22, floor(50 * max(0, e.hp) / (maxHp or 40) + 0.5), 2)
    end
    -- dibujo de las escenas de cine
    function V3.habla(txt, y, c)
        F.grande(txt, floor((W - F.ancho(txt) * 2) / 2), y, 2, c or C.blanco, true)
    end
    function V3.dibCine(c)
        local paso = c.dur - c.t
        local entra = min(1, paso * 3, c.t * 3)
        local bh = floor(30 * entra)
        if c.tipo == "inicio" then
            lg.setColor(0.08, 0, 0.03, 0.55 * entra); lg.rectangle("fill", 0, 0, W, H)
            local s = SPR["e_rey" .. ((floor(G.t * 4) % 2) + 1)]
            local tx = (floor(G.t * 20) % 3) - 1
            local sx = floor(W / 2 - s.w) + tx
            lg.setColor(1, 0.15, 0.1, 0.35 * entra); lg.draw(ART.atlas, s.q, sx + 2, 40, 0, 2, 2)
            lg.setColor(1, 1, 1, entra); lg.draw(ART.atlas, s.q, sx, 38, 0, 2, 2)
            if paso > 2.2 then
                local x = floor((W - F.ancho("DOOMSDAY") * 3) / 2)
                F.grande("DOOMSDAY", x + 1, 130, 3, C.cian)
                F.grande("DOOMSDAY", x, 130, 3, (floor(G.t * 6) % 2 == 0) and C.rojo or C.amarillo, true)
            end
        elseif c.tipo == "fin" then
            local s = SPR.e_rey2
            local y = floor((c.y or 50) - s.h / 2 + paso * 30)
            local x = floor((c.x or W / 2) - s.w / 2 + ((floor(G.t * 24) % 3) - 1) * 2)
            if floor(G.t * 12) % 2 == 0 then lg.setColor(1, 1, 1, min(1, c.t)) else lg.setColor(1, 0.4, 0.4, min(1, c.t)) end
            lg.draw(ART.atlas, s.q, x, y)
        end
        -- barras negras de cine
        lg.setColor(0, 0, 0, 1); lg.rectangle("fill", 0, 0, W, bh); lg.rectangle("fill", 0, H - bh, W, bh)
        if entra < 1 then return end
        F.texto("EL REY DEL FIN:", 6, H - 28, C.dorado)
        if c.tipo == "inicio" then
            if paso < 2.2 then V3.habla("SOY EL REY DEL FIN!", H - 19, C.rojo) else V3.habla("HA LLEGADO EL DOOMSDAY!", H - 19, C.rojo) end
            F.centroS("SOBRECARGA DEL SISTEMA", 10, C.rosa)
        elseif c.tipo == "llega" then
            V3.habla("AHORA PELEARAS CONMIGO!", H - 19, C.rojo)
            F.centroS("JEFE FINAL", 10, C.dorado)
        else
            if paso < 2 then V3.habla("NOOO! VOLVERE...", H - 19, C.rojo) else V3.habla("EN OTRO DOOMSDAY!", H - 19, C.rojo) end
            F.centroS("EL REY DEL FIN CAE...", 10, C.verdeC)
        end
    end
    V3.hudBase = DIB.hud
    DIB.hud = function()
        V3.hudBase()
        local d = V3.doom
        local b = V3.banner
        if d and G.estado ~= "pausa" and not V3.cine then
            V3.glitchTxt("!! DOOMSDAY !!", 15, (floor(G.t * 4) % 2 == 0) and C.rojo or C.amarillo)
            if d.rey then
                F.centroS("!! JEFE FINAL !!", 23, (floor(G.t * 3) % 2 == 0) and C.rojo or C.dorado)
            else
                local n = max(0, math.ceil(d.t))
                local s = V3.txt[n]
                if not s then s = "QUEDAN " .. n; V3.txt[n] = s end
                F.centroS(s, 23, (n <= 10) and C.rojo or C.blanco)
            end
            local e = V3.virusE
            local r = V3.reyE
            if d.rey and r and r.activo and r.id == "rey" then V3.barraJefe("REY DEL FIN", r, V3.reyMax, C.dorado)
            elseif d.virus and e and e.activo and e.id == "virusG" then V3.barraJefe("VIRUS GIGANTE", e, V3.virusMax, C.rosa) end
        end
        if V3.cine and G.estado ~= "pausa" then V3.dibCine(V3.cine) end
        if b and G.estado ~= "pausa" and not V3.cine then
            if b.tipo == "inicio" then
                -- EL REY DEL FIN aparece grande: HA LLEGADO EL DOOMSDAY
                local a = min(1, b.t * 2)
                lg.setColor(0.05, 0, 0.04, 0.7 * a); lg.rectangle("fill", 0, 14, W, 150)
                local s = SPR["e_rey" .. ((floor(G.t * 4) % 2) + 1)]
                local sx = floor(W / 2 - s.w) + ((floor(G.t * 10) % 5 == 0) and 1 or 0)
                lg.setColor(1, 0.15, 0.1, 0.35 * a); lg.draw(ART.atlas, s.q, sx + 2, 22, 0, 2, 2)
                lg.setColor(1, 1, 1, a); lg.draw(ART.atlas, s.q, sx, 20, 0, 2, 2)
                local t1 = "HA LLEGADO EL"
                F.grande(t1, floor((W - F.ancho(t1) * 2) / 2), 112, 2, C.blanco, true)
                local x = floor((W - F.ancho("DOOMSDAY") * 3) / 2)
                F.grande("DOOMSDAY", x + 1, 126, 3, C.cian)
                F.grande("DOOMSDAY", x, 126, 3, (floor(G.t * 6) % 2 == 0) and C.rojo or C.amarillo, true)
                F.centroS("EL REY DEL FIN TRAE LA SOBRECARGA!", 148, C.dorado)
                F.centroS("AGUANTA LA CUENTA Y VENCELO", 157, C.naranja)
            elseif b.tipo == "rey" then
                lg.setColor(0, 0, 0, 0.65); lg.rectangle("fill", 0, 50, W, 58)
                local t1, t2 = "DERROTASTE AL", "REY DEL FIN"
                F.grande(t1, floor((W - F.ancho(t1) * 2) / 2), 54, 2, C.verdeC, true)
                F.grande(t2, floor((W - F.ancho(t2) * 2) / 2), 67, 2, C.dorado, true)
                F.centroS("+" .. b.premio .. " TORNILLOS Y UNA VIDA!", 84, C.dorado)
                F.centroS("REYES DERROTADOS: " .. save.reyes, 94, C.naranja)
            else
                lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", 0, 52, W, 54)
                local x = floor((W - F.ancho("SOBREVIVISTE") * 2) / 2)
                F.grande("SOBREVIVISTE", x, 56, 2, C.verdeC, true)
                x = floor((W - F.ancho("AL DOOMSDAY") * 2) / 2)
                F.grande("AL DOOMSDAY", x, 69, 2, C.rojo, true)
                F.centroS("+" .. b.premio .. " TORNILLOS", 85, C.dorado)
                F.centroS(b.traje and "TRAJE DOOMSDAY! (EN AJUSTES)" or "CUIDADO: VIENE EL REY DEL FIN!", 95, C.naranja)
            end
        end
    end

    -- ------------------------------------------------ AJUSTES: TRAJE
    V3.selBase = M.accionSel
    M.accionSel = function(a)
        if M.TABS[G.tab] == "AJUSTES" and M.AJUSTES[G.asel] == "TRAJE" and a == "a" then
            if save.doomsday > 0 then
                save.trajeOn = 1 - save.trajeOn; SND.tocar("compra"); S.guardar()
            else
                SND.tocar("no"); avisar("SOBREVIVE A UN DOOMSDAY PRIMERO", C.rojo, 1.6)
            end
            return
        end
        V3.selBase(a)
    end
    -- MEDALLAS: cuantos DOOMSDAY y virus
    V3.medBase = DIB.medallas
    DIB.medallas = function()
        V3.medBase()
        F.texto("DOOMSDAY: " .. NUM[save.doomsday], 120, 184, C.rojo)
        F.texto("VIRUS: " .. NUM[save.virus], 120, 192, C.rosa)
        F.texto("REY: " .. NUM[save.reyes], 162, 192, C.dorado)
    end
end

-- ===================================================================== (3.0) MAS COSAS DE LA 3.0
-- ROBO-LADRON, ESTRELLA MAXI, polvito al correr y caer, numeritos "+N" al juntar tornillos y 2 medallas nuevas.
local V3B = {flot = {}, txtMas = {}, ladronT = 50}
do
    for i = 1, 8 do V3B.flot[i] = {t = 0} end   -- numeritos flotantes: lista fija de 8 (sin basura)
    function V3B.mas(n)   -- texto "+N" guardado para no armarlo cada cuadro
        local s = V3B.txtMas[n]
        if not s then s = "+" .. n; V3B.txtMas[n] = s end
        return s
    end

    -- ------------------------------------------------ ROBO-LADRON: cruza la pantalla con una bolsa de tornillos
    ENE.ladron = {comp = "ladron", hp = 3, dano = 2, w = 16, h = 12}
    VUELAN.ladron = true
    function COMP.ladron(e, d, dt)
        e.x = e.x + e.dir * 48 * dt
        e.y = e.y0 + sin(e.t * 3) * 6
        e.chis = (e.chis or 0) - dt
        if e.chis <= 0 then e.chis = 0.12; P.part(e.x + e.w / 2 - e.dir * 8, e.y + 9, -e.dir * 20, 10, 0.3, C.cian, 1, 0) end
    end
    V3B.extraBase = ART.extra
    ART.extra = function()
        V3B.extraBase()
        for f = 1, 2 do
            local g = Lz.nuevo(18, 15)
            Lz.e(g, 9, 9, 8, 3, C.gris); Lz.e(g, 9, 8, 8, 2, C.grisC)
            Lz.e(g, 9, 5, 4, 3.5, {0.5, 0.85, 1}); Lz.p(g, 8, 4, C.blanco)
            Lz.r(g, 6, 5, 2, 1, C.oscuro); Lz.r(g, 10, 5, 2, 1, C.oscuro); Lz.r(g, 6, 4, 6, 1, C.oscuro)   -- antifaz de ladron
            for k = 0, 2 do Lz.p(g, 4 + k * 5, 10, ((k + f) % 2 == 0) and C.amarillo or C.rojo) end
            Lz.e(g, 15, 12, 2.5, 2.5, {0.75, 0.6, 0.35}); Lz.p(g, 15, 10, C.dorado)   -- la bolsa
            Lz.borde(g)
            ART.poner("e_ladron" .. f, g, true)
        end
        -- ESTRELLA MAXI
        local g = Lz.nuevo(11, 11)
        Lz.r(g, 5, 0, 1, 11, C.amarillo); Lz.r(g, 0, 4, 11, 2, C.amarillo); Lz.r(g, 3, 2, 5, 6, C.amarillo)
        Lz.r(g, 2, 7, 2, 3, C.amarillo); Lz.r(g, 7, 7, 2, 3, C.amarillo); Lz.r(g, 4, 3, 3, 3, C.blanco)
        Lz.borde(g, C.naranja)
        ART.poner("i_estrella", g, true)
    end
    ITEM_SPR.estrella = "i_estrella"
    function V3B.puedeEvento()
        return not (V3.doom or V3.cine or N.lock or JF.b.activo or G.bloqueo or G.victoria or HE.muerto or N.camPaneo)
    end
    V3B.morirBase = EN.morir
    EN.morir = function(e)
        if e.id == "ladron" then e.sinPremio = true end
        V3B.morirBase(e)
        if e.id == "ladron" then
            local x, y = e.x + e.w / 2, e.y + e.h
            for k = -2, 2 do P.item("tornillo", x + k * 6, y, false) end
            P.item("tornilloG", x, y - 4, false)
            save.ladrones = min(9999, save.ladrones + 1)
            avisar("ATRAPASTE AL ROBO-LADRON!", C.verdeC, 1.4)
            if save.ladrones >= 5 then medalla("ladron5") end
        end
    end

    -- ------------------------------------------------ ESTRELLA MAXI: 8 segundos sin que nada te lastime; tumbas enemigos al tocarlos
    V3B.soltarBase = P.soltar
    P.soltar = function(x, y)
        if rnd() < 0.006 then P.item("estrella", x, y, false); return end
        V3B.soltarBase(x, y)
    end
    V3B.recogerBase = P.recoger
    P.recoger = function(it)
        local id = it.id
        local x, y = it.x + it.w / 2, it.y
        if id == "estrella" then
            it.activo = false
            V3B.estrella = 8
            SND.tocar("vida"); avisar("ESTRELLA MAXI!", C.amarillo, 1.4)
            medalla("estrellaMaxi")
            return
        end
        local t0 = save.tornillos
        V3B.recogerBase(it)
        local n = save.tornillos - t0
        if n > 0 then   -- numerito "+N" que sube
            for i = 1, 8 do
                local f = V3B.flot[i]
                if f.t <= 0 then f.t, f.x, f.y, f.s = 0.8, x, y, V3B.mas(n); break end
            end
        end
    end
    V3B.danarBase = HE.danar
    HE.danar = function(n) if (V3B.estrella or 0) > 0 then return end; V3B.danarBase(n) end

    -- ------------------------------------------------ cada cuadro: ladron, estrella, polvito y numeritos
    V3B.nActBase = N.actualizar
    N.actualizar = function(dt)
        V3B.nActBase(dt)
        for i = 1, 8 do local f = V3B.flot[i]; if f.t > 0 then f.t = f.t - dt; f.y = f.y - 18 * dt end end
        if G.estado ~= "juego" then return end
        -- ROBO-LADRON cada 45 a 75 segundos
        if V3B.puedeEvento() then
            V3B.ladronT = V3B.ladronT - dt
            if V3B.ladronT <= 0 then
                V3B.ladronT = 45 + rnd() * 30
                local izq = rnd() < 0.5
                local e = EN.crear("ladron", izq and (G.cam - 10) or (G.cam + W + 10), 60, 0)
                if e then
                    e.dir = izq and 1 or -1
                    e.y0 = 24 + rnd() * 30; e.y = e.y0
                    e.x = izq and (G.cam - 16) or (G.cam + W)
                    avisar("UN ROBO-LADRON! DISPARALE!", C.cian, 1.6)
                    SND.tocar("alarma")
                end
            end
        end
        -- ESTRELLA MAXI
        if (V3B.estrella or 0) > 0 and not HE.muerto then
            V3B.estrella = V3B.estrella - dt
            V3B.chis = (V3B.chis or 0) - dt
            if V3B.chis <= 0 then
                V3B.chis = 0.05
                local a = rnd() * PI * 2
                local c = (floor(G.t * 10) % 3 == 0) and C.amarillo or ((floor(G.t * 10) % 3 == 1) and C.cian or C.rosa)
                P.part(HE.x + HE.w / 2 + cos(a) * 8, HE.y + HE.h / 2 + sin(a) * 10, 0, -20, 0.35, c, 1, 0)
            end
            for i = 1, #P.ene do
                local e = P.ene[i]
                if e.activo and e.visible and e.id ~= "rey" and e.id ~= "virusG" and U.choca(e, HE) then e.hp = 0; EN.morir(e) end
            end
        end
        -- polvito al caer y al correr
        local suelo = HE.enSuelo and not HE.muerto
        if suelo and V3B.antes == false then
            for k = 1, 4 do P.part(HE.x + HE.w / 2 + (k - 2.5) * 3, HE.y + HE.h - 1, (k - 2.5) * 18, -12, 0.3, C.grisC, 1, 40) end
        elseif suelo and abs(HE.vx) > 1 then
            V3B.polvo = (V3B.polvo or 0) - dt
            if V3B.polvo <= 0 then V3B.polvo = 0.16; P.part(HE.x + HE.w / 2 - HE.dir * 5, HE.y + HE.h - 1, -HE.dir * 15, -8, 0.25, C.gris, 1, 30) end
        end
        V3B.antes = suelo
    end
    V3B.reiBase = N.reiniciar
    N.reiniciar = function() V3B.estrella = 0; V3B.reiBase() end

    -- ------------------------------------------------ dibujo: numeritos y tiempo de la estrella
    V3B.hudBase = DIB.hud
    DIB.hud = function()
        V3B.hudBase()
        if G.estado == "pausa" or V3.cine then return end
        local cam = floor(G.cam + 0.5)
        for i = 1, 8 do
            local f = V3B.flot[i]
            if f.t > 0 then F.sombra(f.s, floor(f.x - cam - F.ancho(f.s) / 2), floor(f.y), C.dorado) end
        end
        if (V3B.estrella or 0) > 0 then
            local n = math.ceil(V3B.estrella)
            F.sombra("ESTRELLA MAXI", 4, 24, (floor(G.t * 8) % 2 == 0) and C.amarillo or C.naranja)
            F.sombra(NUM[n], 60, 24, C.blanco)
        end
    end

    -- ------------------------------------------------ medallas y guardado
    MEDALLAS[#MEDALLAS + 1] = {id = "ladron5", nombre = "5 ROBO-LADRONES ATRAPADOS"}
    MEDALLAS[#MEDALLAS + 1] = {id = "estrellaMaxi", nombre = "USASTE LA ESTRELLA MAXI"}
    V3B.defBase = S.porDefecto
    S.porDefecto = function() local d = V3B.defBase(); d.ladrones = 0; return d end
    V3B.textoBase = S.texto
    S.texto = function() local s = V3B.textoBase(); return s:sub(1, -2) .. "ladrones=" .. save.ladrones .. ",}" end
    V3B.cargarBase = S.cargar
    S.cargar = function()
        local ok = V3B.cargarBase()
        local d = ok and (S.leer("partida.lua") or S.leer("partida.bak"))
        save.ladrones = entero(d and d.ladrones, 0, 9999, 0)
        return ok
    end
end

-- ------------------------------------------------------------------ LOVE
local function paso(dt)
    G.t = G.t + dt
    local e = G.estado
    if e == "juego" then N.actualizar(dt)
    else
        IN.leer()
        M.repetir(dt)
        if e == "intro" then G.introT = G.introT + dt; if G.introT > 2.6 then G.estado = "juego" end
        elseif e == "armaNueva" then G.armaT = G.armaT + dt
        elseif e == "final" then G.finT = G.finT + dt end
    end
    if G.aviso then G.aviso.t = G.aviso.t - dt; if G.aviso.t <= 0 then G.aviso = nil end end
    G.temblor = max(0, G.temblor - dt)
    G.flash = max(0, G.flash - dt)
end
M.paso = paso
function love.load()
    lg.setDefaultFilter("nearest", "nearest")
    lg.setLineStyle("rough")
    love.mouse.setVisible(false)
    canvas = lg.newCanvas(W, H)
    F.crear()
    G.primera = not S.cargar()
    G.extraSel = M.extraMax()
    SND.cargar()
    ART.crear(TEMAS)
    DIB.preparar()
    IN.refrescar()
    HE.arma = 0
    G.estado = "titulo"
    MUS.tocar("titulo")
    love.resize(lg.getDimensions())
end
function love.resize(w, h)
    escala = min(w / W, h / H)
    if escala >= 1 then escala = max(1, floor(escala * 100) / 100) end
    offX = floor((w - W * escala) / 2)
    offY = floor((h - H * escala) / 2)
end
function love.update(dt)
    G.acum = min(G.acum + dt, 4 * PASO + 0.001)
    local n = 0
    while G.acum >= PASO - 0.0005 and n < 4 do
        G.acum = G.acum - PASO
        n = n + 1
        paso(PASO)
    end
    if G.acum < 0 then G.acum = 0 end
end
function love.draw()
    lg.setCanvas(canvas)
    lg.clear(0, 0, 0, 1)
    local e = G.estado
    if e == "juego" or e == "pausa" or e == "gameover" and false then
        DIB.mundo(); DIB.hud(); DIB.aviso()
        if e == "pausa" then DIB.pausa() end
    elseif e == "titulo" then DIB.titulo()
    elseif e == "dificultad" then DIB.dificultad()
    elseif e == "seleccion" then DIB.seleccion()
    elseif e == "intro" then DIB.intro()
    elseif e == "armaNueva" then DIB.armaNueva()
    elseif e == "gameover" then DIB.gameover()
    elseif e == "final" then DIB.final()
    elseif e == "ayuda" then DIB.ayuda() end
    if e == "armaNueva" then DIB.aviso(117) elseif e ~= "seleccion" and e ~= "juego" and e ~= "pausa" and e ~= "final" then DIB.aviso() end
    lg.setCanvas()
    lg.clear(0, 0, 0, 1)
    lg.setColor(1, 1, 1, 1)
    lg.draw(canvas, offX, offY, 0, escala, escala)
end
function love.quit()
    if save then S.guardar() end
end


-- ===================================================================== (menu) MENUS COMO EL DE EXCAVABOT
-- Titulo: MAXITRON dispara a robots que llegan caminando y explotan, logo con letras que suben y bajan
-- y un brillo que las recorre, subtitulo en una franja, "PRESIONA A" en un panel con flechas,
-- barra de jefes, estrellas y tornillos, y ayuda de botones.
-- Dificultad, ajustes, pausa y "sin vidas": la opcion elegida tiene flechas que se mueven.
-- Optimizado: no se crean tablas ni textos nuevos en cada cuadro (la barra se arma solo si cambia).
DIB.M3 = DIB.M3 or {}
do
    local M3 = DIB.M3
    M3.LOGO = {"M", "A", "X", "I", "T", "R", "O", "N"}   -- (menu)
    M3.ENEMIGOS = {"brasa", "pingu", "anguila", "brasa"}   -- (menu) robots que caminan hacia MAXITRON
    -- (menu) flechas que se mueven a los lados de la opcion elegida
    function M3.flechas(x, y, w, h)
        local b = floor(G.t * 4) % 2
        local ty = y + floor((h - 5) / 2)
        F.texto(">", x - 6 + b, ty, C.amarillo)
        F.texto("<", x + w + 3 - b, ty, C.amarillo)
    end
    -- (menu) un boton de ayuda: cuadrito de color con la letra y su texto
    function M3.boton(letra, txt, y)
        local wl = F.ancho(letra) + 4
        local total = wl + 3 + F.ancho(txt)
        local x = floor((W - total) / 2)
        color(C.verde); lg.rectangle("fill", x, y - 1, wl, 7)
        F.texto(letra, x + 2, y, C.oscuro)
        F.sombra(txt, x + wl + 3, y, C.blanco)
    end
    -- (menu) barra de abajo (el texto se arma solo si cambia)
    function M3.txtBarra()
        local j, e, t = S.numJefes(), S.numEstrellas(), save.tornillos or 0
        if j ~= M3.bJ or e ~= M3.bE or t ~= M3.bT or not M3.barra then
            M3.bJ, M3.bE, M3.bT = j, e, t
            M3.barra = "JEFES " .. j .. "/8   ESTRELLAS " .. e .. "/" .. (NIVELES * 3) .. "   TORNILLOS " .. t
        end
        return M3.barra
    end
    -- (antes) DIB.titulo de arriba (se queda como estaba, ya no se usa)
    M3.tituloAntes = DIB.titulo
    function DIB.titulo()
        DIB.fondoMenu({0.06, 0.03, 0.14}, {0.25, 0.08, 0.12})
        local t = G.t
        -- engranes del fondo (como antes)
        lg.setColor(0.35, 0.15, 0.3, 0.5)
        for k = 0, 1 do
            local x, y = (k == 0) and 30 or 172, (k == 0) and 100 or 62
            lg.circle("fill", x, y, 22)
            for j = 0, 7 do local a = j * PI / 4 + t * ((k == 0) and 0.4 or -0.4); lg.rectangle("fill", x + cos(a) * 22 - 4, y + sin(a) * 22 - 4, 8, 8) end
        end
        -- logo: letras que suben y bajan con sombra y un brillo que las recorre
        if not M3.logoX then
            M3.logoX = {}
            local x = 0
            for i = 1, #M3.LOGO do M3.logoX[i] = x; x = x + F.fuente:getWidth(M3.LOGO[i]) * 4 end
            M3.logoW = x - 4
        end
        local x0 = floor((W - M3.logoW) / 2)
        local brillo = floor(t * 8) % (#M3.LOGO + 8)
        for i = 1, #M3.LOGO do
            local dy = floor(sin(t * 3 + i * 0.8) * 2 + 0.5)
            local x = x0 + M3.logoX[i]
            local ch = M3.LOGO[i]
            F.grande(ch, x + 2, 19 + dy + 2, 4, C.verdeO)
            F.grande(ch, x, 19 + dy, 4, (i == brillo) and C.amarillo or ((i == brillo - 1) and C.naranjaC or C.naranja))
        end
        -- subtitulo en una franja oscura
        lg.setColor(0, 0, 0, 0.5); lg.rectangle("fill", 34, 44, 132, 9)
        F.centroS("CONTRA EL PROFESOR TORNILLO", 46, C.verdeC)
        -- el profesor mirando desde arriba (como antes)
        lg.setColor(1, 1, 1, 1)
        sprite("tornillo_cara", 162, 60, 1.5)
        F.texto("?", 156, 64, C.amarillo)
        -- piso de metal
        color(C.panel2); lg.rectangle("fill", 0, 128, W, 10)
        color(C.grisO); lg.rectangle("fill", 0, 128, W, 1)
        color(C.panel); for k = 0, 12 do lg.rectangle("fill", (k * 16 - floor(t * 20) % 16), 131, 1, 7) end
        -- un robot llega caminando y MAXITRON le dispara hasta que explota
        local P = 2.6
        local ciclo = floor(t / P)
        local f = (t % P) / P
        local id = M3.ENEMIGOS[ciclo % #M3.ENEMIGOS + 1]
        local d = ENE[id]
        local ex = floor(205 - min(f, 0.75) * 100)
        local ey = 128 - d.h * 2
        lg.setColor(1, 1, 1, 1)
        if f < 0.75 then
            local s = d.sprs[floor(t * 6) % 2 + 1]
            lg.draw(ART.atlas, s.q, ex, ey, 0, 2, 2)
        else
            local k = min(3, floor((f - 0.75) / 0.25 * 4) + 1)
            lg.draw(ART.atlas, DIB.qBoom[k], ex, ey - 4, 0, 2, 2)
        end
        -- balas (salen del canon cada 0.4 s y se acaban al llegar al robot)
        local hx, hy = 24, 68 + floor(sin(t * 2) * 1.5)
        if f < 0.75 then
            for k = 0, 3 do
                local bx = 70 + ((t + k * 0.4) % 1.6) * 110
                if bx < ex then lg.draw(ART.atlas, SPR.b_bala.q, floor(bx), 92 + hy - 68, 0, 1.5, 1.5) end
            end
        end
        -- sombra y MAXITRON
        lg.setColor(0, 0, 0, 0.35); lg.ellipse("fill", hx + 24, 128, 22, 3)
        lg.setColor(1, 1, 1, 1)
        local hs = ART.heroeF[0].parado
        lg.draw(ART.atlas, hs.q, hx, hy, 0, 3, 3)
        -- "PRESIONA A" en su panel con flechas
        local bord = (floor(t * 4) % 2 == 0) and C.amarillo or C.naranja
        panel(45, 142, 110, 14, C.panel3, bord)
        M3.flechas(45, 142, 110, 14)
        F.centroS("PRESIONA A", 147, C.amarillo)
        -- barra de jefes, estrellas y tornillos
        if save then
            lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", 0, 160, W, 10)
            F.centro(M3.txtBarra(), 163, C.dorado)
        end
        M3.boton("A", "EMPEZAR", 176)
        F.centro("MAXIMOTO GAMES", 190, C.gris)
        -- F.texto("V3.0", W - 4 - F.ancho("V3.0"), 3, C.cian)   -- (3.0)   (antes)
        F.texto("V4.0", W - 4 - F.ancho("V4.0"), 3, C.cian)   -- (4.0)
        if save and (save.doomsday or 0) > 0 then local tx = "DOOMSDAY x" .. NUM[save.doomsday]; F.texto(tx, W - 4 - F.ancho(tx), 10, C.rojo) end   -- (3.0)
    end
    -- (menu) dificultad: flechas en la elegida
    M3.difBase = DIB.dificultad
    function DIB.dificultad()
        M3.difBase()
        M3.flechas(20, 44 + (G.dsel - 1) * 42, 160, 36)
    end
    -- (menu) ajustes: flechas en la elegida
    M3.ajuBase = DIB.ajustes
    function DIB.ajustes()
        M3.ajuBase()
        -- M3.flechas(10, 20 + (G.asel - 1) * ((#M.AJUSTES > 7) and 15 or 17), 180, 14)   (antes)
        local paso = (#M.AJUSTES > 8) and 13 or ((#M.AJUSTES > 7) and 15 or 17)   -- (logros)
        M3.flechas(10, 20 + (G.asel - 1) * paso, 180, min(14, paso - 1))
    end
    -- (menu) sin vidas: flechas en la elegida
    M3.goBase = DIB.gameover
    function DIB.gameover()
        M3.goBase()
        M3.flechas(40, 100 + (G.menu.go - 1) * 20, 120, 15)
    end
    -- (menu) pausa: la opcion elegida tiene borde que parpadea y flecha
    M3.pausaBase = DIB.pausa
    function DIB.pausa()
        M3.pausaBase()
        local ops = G.pausaOps
        if not ops then return end
        -- local paso = (#ops > 12) and 9 or 12   (antes)
        local paso = (#ops > 16) and 8 or ((#ops > 12) and 9 or 12)   -- (logros)
        local y = 29 + (G.psel - 1) * paso
        local b = floor(G.t * 4) % 2
        color((b == 0) and C.amarillo or C.naranja)
        -- lg.rectangle("line", 19.5, y - 0.5, 162, paso - 2)   (antes) cortaba la letra con 17 opciones
        lg.rectangle("line", 19.5, (paso < 9) and (y + 0.5) or (y - 0.5), 162, (paso < 9) and 8 or (paso - 2))   -- (4.0)
        F.texto("<", 189 - b, y + 2, C.amarillo)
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
-- ---- lo de este juego (Maxitron) ----
DMus.TONO, DMus.PULSO = 1, 0.2
DMus.BPM_DOOM, DMus.BPM_JEFE = 152, 178
DMus.ORDEN_DOOM, DMus.ORDEN_JEFE = {1, 2, 4, 3}, {3, 2, 1, 4}
DMus.CAMBIOS_DOOM, DMus.CAMBIOS_JEFE = {}, {}
-- el Doomsday vive en V3.doom; al sobrevivir la cuenta se pone V3.doom.rey y baja EL REY DEL FIN.
-- Al ganarle se borra el Doomsday pero sigue su escena final (V3.cine "fin"): esa tambien es del jefe
function DMus.quiere()
    local d = V3.doom
    if not d then
        if V3.cine and V3.cine.tipo == "fin" then return DMus.jefe end
        return nil
    end
    if d.rey then return DMus.jefe end
    return DMus.doom
end
-- la musica de siempre es MUS.actual (la pone MUS.tocar)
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
--   Todo se pinta UNA VEZ al cargar en el atlas (o en el fondo del nivel): no cuesta nada por cuadro.
--   * suelos y paredes: motitas claras y oscuras, piedritas con luz y sombra, grietas con su orilla
--     clara, bisel y remaches en el metal, y 3 dibujos de relleno y de orilla que cada cuadro escoge
--     con una semilla fija (no parpadea ni hace diagonales repetidas)
--   * fondos: el cielo con tramado entre franjas, sombra arriba y neblina abajo
--   * MAXITRON, enemigos y jefes: luz arriba a la izquierda y sombra abajo a la derecha
--   Vive en ART.TEX (no gasta locales de arriba).
-- =====================================================================
ART.TEX = {on = false, listo = true, deco = nil, cache = {}}
do
    local X = ART.TEX
    local function mul(c, f)
        if not c then return c end
        return {min(1, c[1] * f), min(1, c[2] * f), min(1, c[3] * f), c[4]}
    end
    local function get(g, x, y) if x < 0 or y < 0 or x >= g.w or y >= g.h then return nil end return g[y * g.w + x + 1] end
    local function put(g, x, y, c) if x >= 0 and y >= 0 and x < g.w and y < g.h then g[y * g.w + x + 1] = c end end
    local function cambiar(g, x, y, f) local c = get(g, x, y); if c then put(g, x, y, mul(c, f)) end end
    local function hash(x, y, s) return (x * 92821 + y * 68917 + ((x * y) % 13) * 7919 + s * 131) % 997 end
    X.NATURAL = {roca = true, tierra = true, arena = true, luna = true, coral = true, hoja = true}
    X.DECO = {[0] = 0, 0, -1, 1, 2, 1, 2}   -- k de cada dibujo -> su detalle (0 nada, 1 piedrita/remache, 2 grieta/raya)
    -- el detalle de cada cuadro (se llama al final de base() en ART.tiles)
    function X.base(g, k, i, tm)
        local deco = X.deco or X.DECO[k] or 0
        local e = tm.estilo
        local s = i * 17 + k * 5
        if X.NATURAL[e] then
            for y = 0, 7 do for x = 0, 7 do
                local v = hash(x, y, s) % 23
                if v == 0 then cambiar(g, x, y, 1.14) elseif v == 1 or v == 2 then cambiar(g, x, y, 0.8) end
            end end
            if deco == 1 then   -- piedrita: luz arriba a la izquierda, sombra abajo a la derecha
                local px, py = 1 + hash(1, 2, s) % 4, 1 + hash(3, 1, s) % 4
                cambiar(g, px, py, 1.3); cambiar(g, px + 1, py, 1.12); cambiar(g, px, py + 1, 1.05)
                cambiar(g, px + 1, py + 1, 0.72); cambiar(g, px + 2, py + 1, 0.62); cambiar(g, px + 1, py + 2, 0.62)
            elseif deco == 2 then   -- grieta: raya oscura con su orilla clara justo abajo
                local x0 = 1 + hash(2, 5, s) % 3
                local pts = {{x0, 1}, {x0 + 1, 2}, {x0 + 1, 3}, {x0 + 2, 4}, {x0 + 3, 5}}
                for _, p in ipairs(pts) do cambiar(g, p[1], p[2] + 1, 1.18) end
                for _, p in ipairs(pts) do cambiar(g, p[1], p[2], 0.55) end
            end
        elseif e == "hielo" or e == "nube" then
            for x = 0, 7 do cambiar(g, x, 6, 0.94); cambiar(g, x, 7, 0.88) end
            if deco == 1 then   -- destello
                local px, py = 2 + hash(4, 4, s) % 4, 2 + hash(5, 2, s) % 3
                put(g, px, py, C.blanco); cambiar(g, px - 1, py, 1.25); cambiar(g, px + 1, py, 1.25); cambiar(g, px, py - 1, 1.25); cambiar(g, px, py + 1, 1.25)
            elseif deco == 2 and e == "hielo" then   -- grieta del hielo
                local x0 = 1 + hash(6, 1, s) % 3
                for d = 0, 3 do cambiar(g, x0 + d, 2 + d, 0.7); cambiar(g, x0 + d, 3 + d, 1.2) end
            end
        else   -- metal, circuito, madera, ladrillo, juguete: bisel, desgaste y remaches
            for x = 0, 7 do cambiar(g, x, 1, 1.06); cambiar(g, x, 6, 0.9) end
            for y = 1, 6 do cambiar(g, 0, y, 1.05) end
            for y = 0, 7 do for x = 0, 7 do if hash(x, y, s) % 41 == 0 then cambiar(g, x, y, 0.84) end end end
            if deco == 1 then   -- remache con brillo y sombra
                local px, py = (e == "ladrillo") and 4 or 5, (e == "ladrillo") and 1 or 3
                cambiar(g, px, py, 1.4); cambiar(g, px + 1, py + 1, 0.62); cambiar(g, px + 1, py, 0.85); cambiar(g, px, py + 1, 0.85)
            elseif deco == 2 then   -- rayon brillante
                local py = 2 + hash(7, 3, s) % 3
                for d = 0, 2 do cambiar(g, 1 + d, py + ((d == 2) and 1 or 0), 1.22) end
            end
        end
    end
    -- la orilla de arriba (pasto, nieve, borde de metal...): brillo arriba y bordecito irregular
    function X.top(g, v, tm)
        for x = 0, 7 do cambiar(g, x, 0, 1.1); cambiar(g, x, 1, 0.94) end
        local px = 1 + (v * 3 + 2) % 6
        cambiar(g, px, 0, 1.25)
        if v == 1 then put(g, 4, 2, get(g, 4, 1)); put(g, 4, 3, mul(get(g, 4, 1), 0.85)); cambiar(g, 4, 4, 0.7)
        elseif v == 2 then cambiar(g, 1, 1, 0.75); cambiar(g, 5, 1, 0.75); put(g, 3, 2, get(g, 3, 1)) end
    end
    -- cada cuadro de suelo escoge uno de 3 dibujos con una semilla fija por lugar
    function X.variante(pre, esFill, c, r)
        local v = ((c * 92821 + r * 68917 + ((c * r) % 13) * 7919) % 997) % 3
        if v == 0 then return nil end
        local ca = X.cache[pre]
        if not ca then
            ca = {fill = {}, top = {}}
            for k = 2, 3 do
                local a, b = SPR[pre .. "fill" .. k], SPR[pre .. "top" .. k]
                ca.fill[k] = a and a.q; ca.top[k] = b and b.q
            end
            X.cache[pre] = ca
        end
        return (esFill and ca.fill or ca.top)[v + 1]
    end
    -- cielo: tramado de cuadritos entre una franja y la siguiente (se quitan los escalones)
    function X.cielo(tm)
        local a, b = tm.cielo[1], tm.cielo[2]
        if not X.pts then
            X.pts = {{}, {}}
            for x = 0, 255, 2 do
                local p1, p2 = X.pts[1], X.pts[2]
                p1[#p1 + 1] = x + 0.5; p1[#p1 + 1] = 0.5
                p2[#p2 + 1] = x + 1.5; p2[#p2 + 1] = 0.5
            end
        end
        for y = 4, 199, 4 do
            local t = y / 199
            lg.setColor(a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, 1)
            lg.push(); lg.translate(0, y - 2); lg.points(X.pts[1]); lg.pop()
            lg.push(); lg.translate(0, y - 1); lg.points(X.pts[2]); lg.points(X.pts[1]); lg.pop()
        end
    end
    -- sombra arriba y neblina abajo (con el color del horizonte)
    function X.fondo(tm)
        local b = tm.cielo[2]
        for y = 0, 23, 2 do lg.setColor(0, 0, 0, 0.22 * (1 - y / 24)); lg.rectangle("fill", 0, y, 256, 2) end
        for y = 150, 199, 2 do lg.setColor(b[1], b[2], b[3], 0.16 * ((y - 150) / 50)); lg.rectangle("fill", 0, y, 256, 2) end
    end
    -- personajes: antes de poner su borde, luz en las orillas de arriba e izquierda y sombra abajo y a la derecha
    function X.sombrear(g)
        local w, h = g.w, g.h
        local o = {}
        for i = 1, w * h do o[i] = g[i] end
        for y = 0, h - 1 do for x = 0, w - 1 do
            local c = o[y * w + x + 1]
            if c then
                local f = 1
                if y == 0 or not o[(y - 1) * w + x + 1] then f = f * 1.2 elseif x == 0 or not o[y * w + x] then f = f * 1.1 end
                if y == h - 1 or not o[(y + 1) * w + x + 1] then f = f * 0.74 elseif x == w - 1 or not o[y * w + x + 2] then f = f * 0.84 end
                if f ~= 1 then g[y * w + x + 1] = mul(c, f) end
            end
        end end
    end
    -- solo a los personajes (MAXITRON, enemigos, mini jefes y jefes)
    for _, n in ipairs({"heroe", "enemigos", "minis", "jefes", "final", "extra"}) do
        local base = ART[n]
        ART[n] = function(...) X.on = true; base(...); X.on = false end
    end
end
-- (texturas) fin

-- =====================================================================
-- (logros) (idea de Maximo) LOGROS: GANA PUNTOS MAXIMOT
--   El modulo comun es logros.lua (el mismo en todos los juegos). Aqui esta la lista de
--   Maxitron y donde se ganan. Las 22 MEDALLAS siguen igual y ahora tambien son logros
--   nuevos con su cartel (sin el aviso viejo). Todo vive en G.LG y G.LGX.
-- =====================================================================
G.LGX = {}
G.LGX.LISTA = {
    -- disparar
    {id = "primer_disparo", nombre = "PRIMER DISPARO",     txt = "DISPARA TU MAXI CANON",           pts = 10,  cuenta = "disparos", meta = 1},
    {id = "disparos_1000",  nombre = "GATILLO RAPIDO",     txt = "DISPARA 1000 VECES",              pts = 25,  cuenta = "disparos", meta = 1000},
    {id = "disparos_10000", nombre = "LLUVIA DE BALAS",    txt = "DISPARA 10000 VECES",             pts = 50,  cuenta = "disparos", meta = 10000},
    -- enemigos
    {id = "ene_1",          nombre = "PRIMER ROBOT",       txt = "VENCE A TU PRIMER ENEMIGO",       pts = 10,  meta = 1},
    {id = "cazador",        nombre = "CAZADOR",            txt = "VENCE A 200 ENEMIGOS",            pts = 25,  meta = 200},
    {id = "ene_1000",       nombre = "CHATARRERO",         txt = "VENCE A 1000 ENEMIGOS",           pts = 50,  meta = 1000},
    -- jefes
    {id = "jefe1",          nombre = "PRIMER JEFE",        txt = "VENCE A TU PRIMER JEFE",          pts = 10,  meta = 1},
    {id = "jefe4",          nombre = "MEDIO CAMINO",       txt = "VENCE A 4 JEFES",                 pts = 25,  meta = 4},
    {id = "jefe8",          nombre = "LOS OCHO JEFES",     txt = "VENCE A LOS 8 JEFES",             pts = 50,  meta = 8},
    {id = "debil",          nombre = "PUNTO DEBIL",        txt = "USA EL ARMA DEBIL DE UN JEFE",    pts = 10},
    {id = "sindano",        nombre = "SIN UN RASGUNO",     txt = "VENCE UN JEFE SIN RECIBIR DANO",  pts = 50},
    {id = "dificil",        nombre = "VALIENTE",           txt = "PASA UN NIVEL EN DIFICIL",        pts = 50},
    {id = "armas12",        nombre = "ARSENAL COMPLETO",   txt = "CONSIGUE LAS 12 ARMAS",           pts = 50},
    -- avance
    {id = "fuerte1",        nombre = "A LA FORTALEZA",     txt = "SUPERA LA FORTALEZA 1",           pts = 25},
    {id = "campeon",        nombre = "ADIOS TORNILLO",     txt = "VENCE AL PROFESOR TORNILLO",      pts = 100},
    {id = "estelar",        nombre = "MUNDO ESTELAR",      txt = "VENCE AL REY COMETA",             pts = 100},
    {id = "engrane",        nombre = "ENGRANE DORADO",     txt = "ENCUENTRA UN ENGRANE DORADO",     pts = 10},
    {id = "estrellas",      nombre = "30 ESTRELLAS",       txt = "JUNTA 30 ESTRELLAS",              pts = 50,  meta = 30},
    {id = "engranes",       nombre = "RELOJERO",           txt = "JUNTA TODOS LOS ENGRANES",        pts = 100},
    -- tornillos y tienda
    {id = "rico",           nombre = "AHORRADOR",          txt = "JUNTA 300 TORNILLOS",             pts = 25,  meta = 300},
    {id = "total_5000",     nombre = "REY DE LOS TORNILLOS", txt = "JUNTA 5000 TORNILLOS EN TOTAL", pts = 50,  meta = 5000},
    {id = "compra_1",       nombre = "PRIMERA COMPRA",     txt = "COMPRA ALGO EN LA TIENDA",        pts = 10,  meta = 1},
    {id = "compras",        nombre = "CLIENTE FIEL",       txt = "HAZ 5 COMPRAS EN LA TIENDA",      pts = 25,  meta = 5},
    {id = "combo_10",       nombre = "COMBO X10",          txt = "HAZ UN COMBO DE 10",              pts = 25,  meta = 10},
    {id = "ladron5",        nombre = "ATRAPALADRONES",     txt = "ATRAPA 5 ROBO-LADRONES",          pts = 25,  meta = 5},
    -- DOOMSDAY
    {id = "doomsday",       nombre = "SOBREVIVIENTE",      txt = "SOBREVIVE A UN DOOMSDAY",         pts = 25},
    {id = "antivirus",      nombre = "ANTIVIRUS",          txt = "VENCE AL VIRUS GIGANTE",          pts = 50},
    {id = "reyfin",         nombre = "ADIOS REY DEL FIN",  txt = "VENCE AL REY DEL FIN",            pts = 50},
    {id = "rey_3",          nombre = "REY DESTRONADO",     txt = "VENCE AL REY DEL FIN 3 VECES",    pts = 100, meta = 3},
    {id = "lluvia",         nombre = "LLUVIA DORADA",      txt = "JUNTA 15 TORNILLOS DE LA LLUVIA", pts = 25},
    {id = "corona",         nombre = "CORONA REAL",        txt = "COMPRA LA CORONA CON DOOMSITA",   pts = 25},
    -- secretos (salen como ??? hasta que los ganas)
    {id = "estrellaMaxi",   nombre = "ESTRELLA MAXI",      txt = "USA LA ESTRELLA MAXI",            pts = 25,  secreto = true},
    {id = "helice",         nombre = "AL RESCATE",         txt = "LA HELICE TE SALVO DE UN HOYO",   pts = 10,  secreto = true},
    {id = "arcoiris",       nombre = "ARCOIRIS",           txt = "ATRAPA UN TORNILLO ARCOIRIS",     pts = 25,  secreto = true},
    -- (4.0) CHOQUE DE PLANETAS, FORJA y COFRES
    {id = "choque",         nombre = "CHOQUE DE PLANETAS", txt = "VE CHOCAR LOS PLANETAS",          pts = 25},
    {id = "forja_1",        nombre = "PRIMERA FORJA",      txt = "FABRICA ALGO EN LA FORJA",        pts = 10},
    {id = "forja_10",       nombre = "HERRERO ROBOT",      txt = "FABRICA 10 COSAS EN LA FORJA",    pts = 50,  meta = 10},
    {id = "canon_ds",       nombre = "CANON DEL FIN",      txt = "FORJA EL CANON DOOMSITA",         pts = 100},
    {id = "meteoros",       nombre = "CAZAMETEOROS",       txt = "JUNTA 25 PEDAZOS DE PLANETA",     pts = 25,  meta = 25},
    {id = "cofre_ds",       nombre = "COFRE DEL FIN",      txt = "ABRE UN COFRE DOOMSITA",          pts = 50,  secreto = true},
    {id = "constructor",    nombre = "CONSTRUCTOR",        txt = "PON 10 BLOQUES EN UN NIVEL",      pts = 50,  secreto = true},
}
-- cada disparo del MAXI CANON (lo llama BL.dispararHeroe)
function G.LGX.disparo() if G.LG then G.LG.sumar("disparos", 1) end end
-- cada medio segundo: los contadores y medallas que el juego ya guarda
function G.LGX.revisar()
    local LG = G.LG
    if not save or not save.medallas then return end
    for i, m in ipairs(MEDALLAS) do if save.medallas[i] and LG.porId[m.id] then LG.ganar(m.id) end end   -- partidas viejas
    local v = save.vencidos or 0
    LG.progreso("ene_1", v); LG.progreso("cazador", v); LG.progreso("ene_1000", v)
    local nj = S.numJefes()
    LG.progreso("jefe1", nj); LG.progreso("jefe4", nj); LG.progreso("jefe8", nj)
    LG.progreso("estrellas", S.numEstrellas())
    LG.progreso("rico", save.total or 0); LG.progreso("total_5000", save.total or 0)
    LG.progreso("compra_1", save.compras or 0); LG.progreso("compras", save.compras or 0)
    LG.progreso("combo_10", save.mejorCombo or 0)
    LG.progreso("ladron5", save.ladrones or 0)
    if (save.fortaleza or 0) >= 1 then LG.ganar("fuerte1") end
    if save.final then LG.ganar("campeon") end
    if (save.extra or 0) >= 4 then LG.ganar("estelar") end
    if (save.doomsday or 0) >= 1 then LG.ganar("doomsday") end
    if (save.virus or 0) >= 1 then LG.ganar("antivirus") end
    if (save.reyes or 0) >= 1 then LG.ganar("reyfin") end
    LG.progreso("rey_3", save.reyes or 0)
    if (save.coronaReal or 0) >= 1 then LG.ganar("corona") end
    if G.V4 then G.V4.revisarLogros(LG) end   -- (4.0) FORJA y PEDAZOS DE PLANETA
end
-- el fondo de la pantalla de LOGROS: el del titulo (degradado, estrellas y engranes girando)
function G.LGX.fondo()
    DIB.fondoMenu({0.06, 0.03, 0.14}, {0.25, 0.08, 0.12})
    local t = G.t
    lg.setColor(0.35, 0.15, 0.3, 0.5)
    for k = 0, 1 do
        local x, y = (k == 0) and 30 or 172, (k == 0) and 100 or 62
        lg.circle("fill", x, y, 22)
        for j = 0, 7 do local a = j * PI / 4 + t * ((k == 0) and 0.4 or -0.4); lg.rectangle("fill", x + cos(a) * 22 - 4, y + sin(a) * 22 - 4, 8, 8) end
    end
end
G.LG = require("logros")
G.LG.iniciar({
    juego = "maxitron", ancho = W, alto = H,
    lista = G.LGX.LISTA,
    fondo = G.LGX.fondo,
    actualizarFondo = function(dt) G.t = G.t + dt end,   -- los engranes del fondo siguen girando
    revisar = G.LGX.revisar,
    sonarMenu = function() SND.tocar("menu") end,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.panel3, fondo = C.fondo},
})
G.LG.enganchar()
-- la opcion LOGROS: en AJUSTES (antes de SALIR DEL JUEGO), con A en MEDALLAS y en la PAUSA (antes de SALIR DEL NIVEL)
table.insert(M.AJUSTES, #M.AJUSTES, "LOGROS")
G.LGX.opsBase = M.opcionesPausa
M.opcionesPausa = function()
    local ops = G.LGX.opsBase()
    table.insert(ops, #ops, "logros")
    return ops
end
G.LGX.accionBase = M.accion
M.accion = function(a)
    if G.estado == "pausa" and a == "a" and G.pausaOps and G.pausaOps[G.psel] == "logros" then
        G.confirmar = nil; G.LG.pantalla(); return
    end
    return G.LGX.accionBase(a)
end
G.LGX.selBase = M.accionSel
M.accionSel = function(a)
    local tab = M.TABS[G.tab]
    if a == "a" and ((tab == "AJUSTES" and M.AJUSTES[G.asel] == "LOGROS") or tab == "MEDALLAS") then
        G.confirmar = nil; G.LG.pantalla(); return
    end
    return G.LGX.selBase(a)
end
G.LGX.medBase = DIB.medallas
DIB.medallas = function()
    G.LGX.medBase()
    local s = G.LG.textoMenu()
    if s ~= G.LGX.ultMenu then G.LGX.ultMenu = s; G.LGX.txtMed = "A: " .. s end
    F.texto(G.LGX.txtMed, 120, 167, C.cian)
end
-- (logros) fin

-- =====================================================================
-- (4.0) ACTUALIZACION 4.0 "DOOMSDAY: CHOQUE DE PLANETAS"  (ideas de Maximo)
--   * DOOMSDAY 2: la SOBRECARGA empieza con la escena de DOS PLANETAS QUE CHOCAN y el REY DEL FIN
--     con su MASCARA DE METAL y TRAJE AZUL (evento.lua, el mismo en todos los juegos). En el
--     DOOMSDAY caen PEDAZOS DE PLANETA (primero sale su sombra) y llegan METEORINES.
--   * Evento por TIEMPO LIMITADO: hasta el 28 de febrero de 2027. Despues ya no llega el DOOMSDAY.
--   * LA FORJA (forja.lua): con DOOMSITA, PEDAZOS DE PLANETA y TORNILLOS se fabrican canones,
--     el TALADRO DOOMSITA, ARMADURAS, MUNICION, BLOQUES (Y los pone, como en Minecraft) y OBJETOS.
--     Se abre en la PAUSA (START) y en el TALLER (X).
--   * COFRES (nuevos en MAXITRON): de MADERA, HIERRO y ORO en los niveles, y de DOOMSITA al
--     sobrevivir el DOOMSDAY y al vencer al REY DEL FIN. Se abren tocandolos o disparandoles.
--   * LLUVIA DE PLANETA: mientras dura el evento, a veces en un nivel caen pedazos de planeta.
--   Todo vive en G.V4 (el archivo ya tiene casi 200 variables locales).
-- =====================================================================
G.V4 = {
    cofres = {},        -- cofres del nivel
    objetos = {},       -- TORRETAS y RESORTES puestos
    puestos = {},       -- BLOQUES DE PLANETA puestos en el mapa {c, r}
    impactos = {},      -- pedazos de planeta que van a caer (sombra en el suelo)
    dsBalas = {},       -- MISILES DOOMSITA en el aire
    BLOQUES = {"bloque", "torreta", "resorte"},
    NOMBRE_BLOQUE = {bloque = "BLOQUE", torreta = "TORRETA", resorte = "RESORTE"},
    SPR_BLOQUE = {bloque = "v4_bloque", torreta = "v4_torreta", resorte = "v4_resorte"},
    bloque = 1, puestosNivel = 0, impT = 3, meteoT = 5,
    METEORO = {1, 0.5, 0.2},
    ROSA = {1, 0.35, 0.6},
    NOVEDAD = {"NUEVO 4.0: CHOQUE DE PLANETAS!", "NUEVO 4.0: FORJA COFRES Y BLOQUES!"},
    txtCache = {},
}
G.V4.EV = require("evento")
TECLA_BOTON.g = "bloque"   -- (4.0) en la PC la tecla G pone el bloque (en la consola es el boton Y)

-- ---------------------------------------------------------------- dibujos nuevos (al atlas, una sola vez)
G.V4.PAL_COFRE = {
    madera   = {W = {0.62, 0.38, 0.18}, L = {0.8, 0.54, 0.28}, D = {0.4, 0.22, 0.1}, M = {0.5, 0.52, 0.6}, H = {0.88, 0.9, 0.95}, K = {0.98, 0.8, 0.22}, Y = {1, 1, 0.75}},
    hierro   = {W = {0.46, 0.5, 0.58}, L = {0.66, 0.7, 0.8}, D = {0.3, 0.32, 0.4}, M = {0.22, 0.24, 0.3}, H = {0.92, 0.94, 1}, K = {0.45, 0.85, 1}, Y = {1, 1, 1}},
    oro      = {W = {0.96, 0.72, 0.16}, L = {1, 0.9, 0.42}, D = {0.7, 0.46, 0.06}, M = {0.78, 0.18, 0.2}, H = {1, 1, 0.8}, K = {0.85, 0.12, 0.2}, Y = {1, 0.65, 0.65}},
    doomsita = {W = {0.46, 0.14, 0.62}, L = {0.68, 0.32, 0.9}, D = {0.26, 0.05, 0.38}, M = {0.92, 0.14, 0.3}, H = {1, 0.62, 0.82}, K = {1, 0.3, 0.5}, Y = {1, 1, 1}},
}
-- un cofre de 16x14: tapa con brillo, veta de madera, flejes con remaches, candado con brillo y cerradura
function G.V4.dibCofre(p, abierto)
    local g = Lz.nuevo(16, 14)
    if abierto then
        Lz.r(g, 2, 1, 12, 1, p.D); Lz.r(g, 1, 2, 14, 2, p.W); Lz.r(g, 3, 2, 3, 1, p.D); Lz.r(g, 9, 3, 4, 1, p.D)
        Lz.r(g, 1, 4, 14, 2, C.oscuro)
        for k = 0, 4 do Lz.p(g, 3 + k * 2 + (k % 2), 4 + (k % 2), (k % 2 == 0) and p.K or p.Y) end   -- el tesoro que brilla
        Lz.p(g, 7, 4, C.blanco)
    else
        Lz.r(g, 2, 1, 12, 1, p.L); Lz.r(g, 1, 2, 14, 3, p.W)
        Lz.r(g, 2, 2, 1, 3, p.L); Lz.r(g, 4, 3, 3, 1, p.D); Lz.r(g, 9, 2, 3, 1, p.D); Lz.r(g, 10, 4, 3, 1, p.D)
        Lz.r(g, 1, 5, 14, 1, p.D)
    end
    Lz.r(g, 1, 6, 14, 6, p.W)
    Lz.r(g, 2, 7, 3, 1, p.D); Lz.r(g, 9, 8, 4, 1, p.D); Lz.r(g, 4, 10, 3, 1, p.D); Lz.r(g, 10, 11, 2, 1, p.D)
    Lz.r(g, 1, 12, 14, 1, p.D)
    for _, x in ipairs({3, 12}) do   -- flejes de metal con remaches
        Lz.r(g, x, abierto and 1 or 1, 1, 12, p.M)
        Lz.p(g, x, 2, p.H); Lz.p(g, x, 7, p.H); Lz.p(g, x, 11, p.H)
    end
    if abierto then Lz.r(g, 6, 6, 4, 3, p.K); Lz.p(g, 6, 6, p.Y)
    else Lz.r(g, 6, 4, 4, 4, p.K); Lz.p(g, 6, 4, p.Y); Lz.p(g, 7, 6, C.oscuro); Lz.p(g, 8, 6, C.oscuro); Lz.p(g, 7, 7, C.oscuro) end
    Lz.borde(g, C.oscuro)
    return g
end
function G.V4.recorte(g, y0, h)
    local n = Lz.nuevo(g.w, h)
    for y = 0, h - 1 do for x = 0, g.w - 1 do n[y * g.w + x + 1] = g[(y0 + y) * g.w + x + 1] end end
    return n
end
G.V4.extraBase = ART.extra
ART.extra = function()
    G.V4.extraBase()
    local V4 = G.V4
    for tipo, p in pairs(V4.PAL_COFRE) do
        local c, a = V4.dibCofre(p, false), V4.dibCofre(p, true)
        ART.poner("v4c_" .. tipo .. "_cerrado", c, true)
        ART.poner("v4c_" .. tipo .. "_abierto", a)
        ART.poner("v4c_" .. tipo .. "_tapa", V4.recorte(c, 0, 6))
        ART.poner("v4c_" .. tipo .. "_cuerpo", V4.recorte(a, 4, 10))
    end
    local roca, rocaO, lava, lavaC = {0.42, 0.26, 0.2}, {0.25, 0.14, 0.12}, {1, 0.5, 0.12}, {1, 0.86, 0.32}
    -- PEDAZO DE PLANETA (objeto que se junta)
    local g = Lz.nuevo(10, 10)
    Lz.e(g, 5, 5, 4, 3.6, roca); Lz.e(g, 6, 6, 2.6, 2.2, rocaO)
    Lz.l(g, 2, 4, 5, 6, lava); Lz.l(g, 5, 6, 7, 3, lava); Lz.p(g, 5, 6, lavaC); Lz.p(g, 3, 3, {0.7, 0.5, 0.4})
    Lz.borde(g, C.oscuro)
    ART.poner("v4_meteoro", g)
    -- METEORIN (enemigo nuevo): roca ardiente con ojos enojados (2 cuadros: la llama se mueve)
    for f = 1, 2 do
        g = Lz.nuevo(14, 14)
        for k = 0, 4 do local h = ((k + f) % 2 == 0) and 4 or 2; Lz.r(g, 3 + k * 2, 4 - h, 2, h + 1, (k % 2 == 0) and lava or lavaC) end
        Lz.e(g, 7, 8, 5.2, 4.8, roca); Lz.e(g, 8, 9, 3.4, 3, rocaO)
        Lz.l(g, 3, 7, 6, 11, lava); Lz.l(g, 10, 6, 11, 10, lava)
        Lz.r(g, 4, 6, 2, 2, C.blanco); Lz.r(g, 8, 6, 2, 2, C.blanco); Lz.p(g, 5, 7, C.oscuro); Lz.p(g, 9, 7, C.oscuro)
        Lz.l(g, 4, 5, 6, 6, C.oscuro); Lz.l(g, 10, 5, 8, 6, C.oscuro)
        Lz.borde(g)
        ART.poner("e_meteorin" .. f, g, true)
    end
    -- BLOQUE DE PLANETA (icono), TORRETA DE CRISTAL y RESORTE
    g = Lz.nuevo(10, 10)
    Lz.r(g, 1, 1, 8, 8, roca); Lz.r(g, 1, 1, 8, 1, {0.62, 0.42, 0.34}); Lz.r(g, 1, 8, 8, 1, rocaO)
    Lz.l(g, 3, 2, 5, 5, lava); Lz.l(g, 5, 5, 7, 4, lava); Lz.p(g, 5, 5, lavaC)
    Lz.borde(g, C.oscuro)
    ART.poner("v4_bloque", g)
    g = Lz.nuevo(12, 14)
    Lz.r(g, 2, 10, 8, 3, C.grisO); Lz.r(g, 2, 10, 8, 1, C.gris); Lz.r(g, 4, 7, 4, 3, C.gris)
    Lz.e(g, 6, 5, 3.6, 3.4, C.cian); Lz.p(g, 5, 4, C.blanco); Lz.r(g, 8, 4, 3, 2, C.grisC)
    Lz.borde(g)
    ART.poner("v4_torreta", g)
    g = Lz.nuevo(12, 8)
    Lz.r(g, 1, 1, 10, 2, C.rojo); Lz.r(g, 1, 1, 10, 1, {1, 0.6, 0.55})
    for k = 0, 1 do Lz.l(g, 2, 3 + k * 2, 9, 4 + k * 2, C.grisC) end
    Lz.r(g, 1, 6, 10, 1, C.grisO)
    Lz.borde(g)
    ART.poner("v4_resorte", g)
    g = Lz.nuevo(1, 1)
    ART.poner("v4_nada", g)
end
ITEM_SPR.meteoro = "v4_meteoro"
-- el REY DEL FIN ya no usa su dibujo viejo (robot con corona): se dibuja con evento.lua
ENE.meteorin = {comp = "meteorin", hp = 3, dano = 3, w = 10, h = 10}
VUELAN.meteorin = true
G.V4.prepBase = DIB.preparar
DIB.preparar = function()
    G.V4.prepBase()
    ENE.rey.sprs = {SPR.v4_nada, SPR.v4_nada}   -- (antes) {SPR.e_rey1, SPR.e_rey2}
end
-- METEORIN: rebota por la pantalla dejando chispas
function COMP.meteorin(e, d, dt)
    if V3.cine then return end
    if not e.mx then e.mx, e.my = (rnd() < 0.5) and -1 or 1, (rnd() < 0.5) and -1 or 1 end
    e.x = e.x + e.mx * 42 * dt
    e.y = e.y + e.my * 36 * dt
    if e.x < G.cam + 2 then e.x = G.cam + 2; e.mx = 1 elseif e.x + e.w > G.cam + W - 2 then e.x = G.cam + W - 2 - e.w; e.mx = -1 end
    if e.y < 18 then e.y = 18; e.my = 1 elseif e.y + e.h > FILAS * T - 34 then e.y = FILAS * T - 34 - e.h; e.my = -1 end
    e.dir = e.mx
    e.chis = (e.chis or 0) - dt
    if e.chis <= 0 then e.chis = 0.1; P.part(e.x + e.w / 2, e.y + 2, -e.mx * 10, -20, 0.35, (rnd() < 0.5) and C.naranja or C.amarillo, 1, 0) end
end

-- ---------------------------------------------------------------- textos guardados (no se arman en cada cuadro)
function G.V4.txt(clave, v, armar)
    local c = G.V4.txtCache[clave]
    if not c then c = {}; G.V4.txtCache[clave] = c end
    if c.v ~= v then c.v = v; c.s = armar(v) end
    return c.s
end

-- ---------------------------------------------------------------- DOOMSDAY 2: tiempo limitado
G.V4.empezarBase = V3.empezar
function V3.empezar()
    local V4 = G.V4
    if not V4.EV.activo() then V3.doomEn = nil; return end   -- (4.0) despues del 28 de febrero ya no llega
    V4.EV.limpiarLluvia()
    V4.limpiarImpactos()
    V4.impT, V4.meteoT = 3, 5
    V4.empezarBase()
end
G.V4.iniciarBase = N.iniciar
N.iniciar = function(nivel)
    local V4 = G.V4
    for k = #V4.puestos, 1, -1 do V4.puestos[k] = nil end   -- el mapa se arma de nuevo
    V4.iniciarBase(nivel)
    if not V4.EV.activo() then V3.doomEn = nil end
    V4.lluviaEn, V4.lluviaT = nil, nil
    if V4.EV.activo() and not V3.doomEn and nivel ~= 11 and rnd() < 0.3 then V4.lluviaEn = 14 + rnd() * 30 end
    V4.ponerCofres()
end
G.V4.reiBase = N.reiniciar
N.reiniciar = function()
    local V4 = G.V4
    -- los BLOQUES que pusiste se quitan al empezar otra vez
    for k = #V4.puestos, 1, -1 do
        local p = V4.puestos[k]
        if N.t[p[1]] and N.t[p[1]][p[2]] == 9 then N.t[p[1]][p[2]] = 0; N.rehacerLote(p[1]) end
        V4.puestos[k] = nil
    end
    V4.puestosNivel = 0
    for k = #V4.objetos, 1, -1 do V4.objetos[k] = nil end
    for k = #V4.dsBalas, 1, -1 do V4.dsBalas[k] = nil end
    V4.limpiarImpactos()
    V4.EV.limpiarLluvia()
    V4.reiBase()
    for _, k in ipairs(V4.cofres) do if k.doom then k.quitar = true end end   -- el de DOOMSITA se va si no lo abriste
    for i = #V4.cofres, 1, -1 do if V4.cofres[i].quitar then table.remove(V4.cofres, i) end end
end
function G.V4.limpiarImpactos() for k = #G.V4.impactos, 1, -1 do G.V4.impactos[k] = nil end end
-- (antes) V3.dibCine: el REY robot con corona sobre la pantalla oscura
G.V4.dibCineViejo = V3.dibCine
function V3.dibCine(c)
    local EV = G.V4.EV
    local paso = c.dur - c.t
    local entra = min(1, paso * 3, c.t * 3)
    local bh = floor(30 * entra)
    local tx = (floor(G.t * 20) % 3) - 1
    if c.tipo == "inicio" then
        EV.dibujarChoque(paso, 0, 0, W, H, 1)              -- dos planetas se acercan y CHOCAN
        if paso > 2 and G.LG then G.LG.ganar("choque") end
        local y = 40 - max(0, 1 - paso * 1.5) * 70
        EV.dibujarVillano(48 + tx, y, 1.7, G.t, (paso > 1.6) and "risa" or "parado", false)
        if paso > 2.2 then
            local x = floor((W - F.ancho("DOOMSDAY") * 3) / 2)
            F.grande("DOOMSDAY", x + 1, 130, 3, C.cian)
            F.grande("DOOMSDAY", x, 130, 3, (floor(G.t * 6) % 2 == 0) and C.rojo or C.amarillo, true)
        end
    elseif c.tipo == "llega" then
        EV.dibujarChoque(paso + 3.2, 0, 0, W, H, 0.7)     -- el planeta sigue ardiendo atras
        lg.setColor(0, 0, 0, 0.35 * entra); lg.rectangle("fill", 0, 0, W, H)
        EV.dibujarVillano(W / 2 + tx, 46, 2, G.t, "furia", false)
    else
        EV.dibujarChoque(paso + 3.2, 0, 0, W, H, 0.5)
        lg.setColor(0, 0, 0, 0.4 * entra); lg.rectangle("fill", 0, 0, W, H)
        local x = (c.x or W / 2) + ((floor(G.t * 24) % 3) - 1) * 2
        EV.dibujarVillano(x, (c.y or 50) - 24 + paso * 26, 1.6, G.t, "derrota", floor(G.t * 12) % 2 == 0)
    end
    lg.setColor(0, 0, 0, 1); lg.rectangle("fill", 0, 0, W, bh); lg.rectangle("fill", 0, H - bh, W, bh)
    if entra < 1 then return end
    F.texto("EL REY DEL FIN:", 6, H - 28, C.dorado)
    if c.tipo == "inicio" then
        if paso < 2.2 then V3.habla("SOY EL REY DEL FIN!", H - 19, C.rojo) else V3.habla("HA LLEGADO EL DOOMSDAY!", H - 19, C.rojo) end
        F.centroS("LOS PLANETAS CHOCARON!", 10, C.rosa)
    elseif c.tipo == "llega" then
        V3.habla("AHORA PELEARAS CONMIGO!", H - 19, C.rojo)
        F.centroS("JEFE FINAL", 10, C.dorado)
    else
        if paso < 2 then V3.habla("NOOO! VOLVERE...", H - 19, C.rojo) else V3.habla("EN OTRO DOOMSDAY!", H - 19, C.rojo) end
        F.centroS("EL REY DEL FIN CAE...", 10, C.verdeC)
    end
end
-- al sobrevivir y al vencer al REY aparece un COFRE DOOMSITA
G.V4.sobrevivirBase = V3.sobrevivir
function V3.sobrevivir()
    G.V4.sobrevivirBase()
    G.V4.EV.limpiarLluvia(); G.V4.limpiarImpactos()
    G.V4.cofreDoom()
end
G.V4.ganarReyBase = V3.ganarRey
function V3.ganarRey(e)
    G.V4.ganarReyBase(e)
    G.V4.EV.limpiarLluvia(); G.V4.limpiarImpactos()
    G.V4.cofreDoom()
end

-- ---------------------------------------------------------------- COFRES
-- busca un lugar plano (2 cuadros de suelo y aire arriba) en la columna c
function G.V4.lugarPlano(c)
    local a, b = N.t[c], N.t[c + 1]
    if not a or not b then return nil end
    local r = N.superficie(c)
    if not r or N.superficie(c + 1) ~= r or r < 4 then return nil end
    if a[r] ~= 1 or b[r] ~= 1 then return nil end
    for k = 1, 2 do if a[r - k] ~= 0 or b[r - k] ~= 0 then return nil end end
    return (r - 1) * T
end
function G.V4.ponerCofres()
    local V4 = G.V4
    for k = #V4.cofres, 1, -1 do V4.cofres[k] = nil end
    local hasta = min(N.ancho - 34, floor((N.camMaxBase + W - 40) / T))   -- donde llega la camara (antes del cuarto del jefe)
    if hasta < 30 then return end
    local n = (rnd() < 0.5) and 2 or 1
    for k = 1, n do
        for intento = 1, 25 do
            local c = floor(14 + rnd() * (hasta - 14))
            local y = V4.lugarPlano(c)
            local libre = y ~= nil
            for _, o in ipairs(V4.cofres) do if abs(o.c - c) < 20 then libre = false end end
            for _, p in ipairs(N.peligros) do if abs(p.c - c) < 4 then libre = false end end
            if libre then
                local r = rnd()
                V4.cofres[#V4.cofres + 1] = {c = c, x = (c - 1) * T, y = y - 14, tipo = (r < 0.12) and "oro" or ((r < 0.45) and "hierro" or "madera"), t = 9}
                break
            end
        end
    end
end
function G.V4.cofreDoom()
    local V4 = G.V4
    local c0 = floor((HE.x + HE.w / 2) / T) + 1
    for d = 3, 12 do
        for s = -1, 1, 2 do
            local c = c0 + s * d * HE.dir
            local y = V4.lugarPlano(c)
            if y and (c - 1) * T > G.cam and c * T < G.cam + W then
                V4.cofres[#V4.cofres + 1] = {c = c, x = (c - 1) * T, y = y - 14, tipo = "doomsita", t = 9, doom = true, cae = 40}
                avisar("UN COFRE DOOMSITA!", V4.ROSA, 2)
                return
            end
        end
    end
end
function G.V4.abrirCofre(k)
    local V4 = G.V4
    local F = V4.FJ
    k.abierto = true; k.t = 0
    local cx, cy = k.x + 8, k.y + 4
    SND.tocar("vida")
    P.chispas(cx, cy, 10, (k.tipo == "doomsita") and V4.ROSA or C.amarillo, 70)
    local function soltar(id, n) for i = 1, n do P.item(id, cx + (i - (n + 1) / 2) * 7, cy, false) end end
    if k.tipo == "madera" then soltar("tornillo", 3); soltar("meteoro", 1)
    elseif k.tipo == "hierro" then soltar("tornilloG", 2); soltar("meteoro", 2); if rnd() < 0.35 then soltar("bateria", 1) end
    elseif k.tipo == "oro" then soltar("tornilloG", 3); soltar("meteoro", 3); soltar((rnd() < 0.5) and "uno" or "vidaG", 1)
    else
        local n = 3 + floor(rnd() * 3)
        save.doomsitas = min(999, save.doomsitas + n)
        soltar("meteoro", 3)
        avisar("COFRE DOOMSITA: +" .. n .. " DOOMSITAS!", V4.ROSA, 2)
        if G.LG then G.LG.ganar("cofre_ds") end
        S.guardar()
    end
end

-- ---------------------------------------------------------------- LA FORJA: lo que hace cada cosa
function G.V4.velX() return (G.V4.FJ and G.V4.FJ.tiene("botas_cohete")) and 1.15 or 1 end
-- las balas se reusan: se les quitan las marcas de la 4.0
G.V4.nuevaBase = BL.nueva
function BL.nueva(...)
    local b = G.V4.nuevaBase(...)
    if b then b.v4, b.v4ds, b.v4fuego, b.ultX, b.ultY = nil, nil, nil, nil, nil end
    return b
end
-- el MAXI CANON (normal, mediano y cargado)
G.V4.dispBase = BL.dispararHeroe
function BL.dispararHeroe(tipo)
    G.V4.dispBase(tipo)
    local F = G.V4.FJ
    for i = 1, #P.balas do
        local b = P.balas[i]
        if b.activo and b.amigo and b.arma == 0 and b.t == 0 and not b.v4 then
            b.v4 = true
            if F.tiene("canon_ds") then b.dano = b.dano + 2; b.perfora = true
            elseif F.tiene("canon_meteoro") then b.dano = b.dano + 1 end
            if F.tiene("taladro_ds") then b.rompe = true end
            if tipo == "bala" and F.usar("balas_fuego", 1) then b.dano = b.dano + 2; b.v4fuego = true end
            if tipo ~= "bala" and tipo ~= "cargaM" and F.usar("misil_ds", 1) then
                b.v4ds = true; b.dano = b.dano + 6
                G.V4.dsBalas[#G.V4.dsBalas + 1] = b
                SND.tocar("boom")
            end
        end
    end
end
-- las armas de los jefes tambien rompen bloques con el TALADRO DOOMSITA
G.V4.armaBase = BL.dispararArma
function BL.dispararArma(a)
    G.V4.armaBase(a)
    if not G.V4.FJ.tiene("taladro_ds") then return end
    for i = 1, #P.balas do
        local b = P.balas[i]
        if b.activo and b.amigo and b.t == 0 and not b.v4 then b.v4 = true; b.rompe = true end
    end
end
G.V4.calcBase = JF.calcDano
function JF.calcDano(b, bala)
    local d, debil = G.V4.calcBase(b, bala)
    if bala.amigo and b.tipo ~= "mini" and d > 0 and bala.grupo ~= "torreta" and G.V4.FJ.tiene("taladro_ds") then d = d + 2 end
    return d, debil
end
-- MISIL DOOMSITA: explota al tocar algo
function G.V4.explotarDS(x, y)
    P.explo(x - 8, y - 8); P.explo(x - 18, y - 12, 0.06); P.explo(x + 2, y - 14, 0.1)
    P.chispas(x, y, 14, G.V4.ROSA, 100)
    SND.tocar("boomG"); G.temblor = max(G.temblor, 0.25)
    local R = 30
    local bala = G.V4.balaDS
    if not bala then bala = {dano = 6, perfora = true, amigo = true, tipo = "bombaS", vx = 0, vy = 0, x = 0, y = 0, w = 1, h = 1, grupo = "ds"}; G.V4.balaDS = bala end
    for i = 1, #P.ene do
        local e = P.ene[i]
        if e.activo and e.visible and U.chocaR(e, x - R, y - R, 2 * R, 2 * R) then EN.golpear(e, bala) end
    end
    local j = JF.b
    if j.activo and not j.muerto and U.chocaR(j, x - R, y - R, 2 * R, 2 * R) then JF.golpear(j, bala) end
    local c0, r0 = floor(x / T) + 1, floor(y / T) + 1
    for c = c0 - 2, c0 + 2 do for r = r0 - 2, r0 + 2 do if N.tile(c, r) == 9 then BL.romper(c, r) end end end
end
-- ARMADURAS
G.V4.danarBase = HE.danar
HE.danar = function(n)
    local F = G.V4.FJ
    if F.tiene("armadura_ds") then n = max(1, floor(n / 2)) elseif F.tiene("armadura_meteoro") and n > 1 then n = n - 1 end
    G.V4.danarBase(n)
end
G.V4.resetBase = HE.reset
HE.reset = function(x, y)
    G.V4.resetBase(x, y)
    if G.V4.FJ.tiene("armadura_ds") then HE.burbuja = true end   -- empiezas cada vida con escudo
end
-- CELDA DE PLANETA: el golpe que te iba a vencer te deja con media vida (no sirve si caes a un hoyo)
G.V4.morirBase = HE.morir
HE.morir = function()
    if not HE.muerto and HE.y < FILAS * T and G.V4.FJ.usar("celda", 1) then
        HE.hp = max(1, floor(HE.hpMax / 2)); HE.inv = 1.6
        P.chispas(HE.x + 5, HE.y + 8, 12, G.V4.METEORO, 70)
        avisar("LA CELDA DE PLANETA TE SALVO!", G.V4.METEORO, 1.8)
        SND.tocar("vida")
        return
    end
    G.V4.morirBase()
end

-- ---------------------------------------------------------------- BLOQUES: BLOQUE DE PLANETA, TORRETA y RESORTE
function G.V4.hayBloques()
    local F = G.V4.FJ
    for _, id in ipairs(G.V4.BLOQUES) do if F.cantidad(id) > 0 then return true end end
    return false
end
function G.V4.yApretada()
    for i = 1, #IN.joys do local js = IN.joys[i]; if js:isGamepad() and js:isGamepadDown("y") then return true end end
    return false
end
function G.V4.ponerBloque()
    local V4 = G.V4
    local F = V4.FJ
    local L = V4.BLOQUES
    if HE.muerto or HE.entrando > 0 or G.bloqueo or G.victoria then return end
    if IN.arr then   -- ARRIBA + Y: cambiar de bloque
        for k = 1, #L do V4.bloque = V4.bloque % #L + 1; if F.cantidad(L[V4.bloque]) > 0 then break end end
        SND.tocar("menu")
        avisar("BLOQUE: " .. V4.NOMBRE_BLOQUE[L[V4.bloque]] .. " (" .. F.cantidad(L[V4.bloque]) .. ")", C.naranja, 1.2)
        return
    end
    if F.cantidad(L[V4.bloque]) <= 0 then
        for k = 1, #L do if F.cantidad(L[k]) > 0 then V4.bloque = k; break end end
    end
    local id = L[V4.bloque]
    local ok
    if id == "bloque" then ok = V4.ponerCubo() else ok = V4.ponerObjeto(id) end
    if not ok then SND.tocar("no"); avisar("AQUI NO SE PUEDE PONER", C.gris, 1); return end
    F.usar(id, 1)
    SND.tocar("check")
end
-- el BLOQUE DE PLANETA se pone en el mapa como un bloque que se rompe (abajo + Y: debajo de ti, para subir)
function G.V4.ponerCubo()
    local V4 = G.V4
    local c, r
    if IN.aba then
        if HE.enSuelo then return false end
        c, r = floor((HE.x + HE.w / 2) / T) + 1, floor((HE.y + HE.h - 0.01) / T) + 2   -- la fila que empieza debajo de tus pies
    else
        c = (HE.dir > 0) and (floor((HE.x + HE.w - 0.01) / T) + 2) or floor(HE.x / T)   -- la columna junto a MAXITRON
        r = floor((HE.y + HE.h - 1) / T) + 1
        if N.tile(c, r) ~= 0 then r = r - 1 end
    end
    if c < 1 or c > N.ancho or r < 2 or r > FILAS or N.tile(c, r) ~= 0 then return false end
    if N.cuarto and (c - 1) * T >= N.cuarto.x then return false end   -- no en el cuarto del jefe
    if U.chocaR(HE, (c - 1) * T, (r - 1) * T, T, T) then return false end
    N.t[c][r] = 9
    N.rehacerLote(c)
    V4.puestos[#V4.puestos + 1] = {c, r}
    P.chispas((c - 0.5) * T, (r - 0.5) * T, 6, V4.METEORO, 40)
    V4.puestosNivel = V4.puestosNivel + 1
    if V4.puestosNivel >= 10 and G.LG then G.LG.ganar("constructor") end
    return true
end
function G.V4.ponerObjeto(id)
    local V4 = G.V4
    if not HE.enSuelo or #V4.objetos >= 6 then return false end
    local x = HE.x + HE.w / 2 + HE.dir * 12
    local c, r = floor(x / T) + 1, floor((HE.y + HE.h) / T) + 1
    if not N.solido(c, r) or N.solido(c, r - 1) or N.solido(c, r - 2) then return false end
    local o = {tipo = id, x = x - 6, y = (r - 1) * T, t = 0, cd = 0.5}
    if id == "torreta" then o.y = o.y - 14; o.w, o.h, o.vida = 12, 14, 20 else o.y = o.y - 7; o.w, o.h, o.vida = 12, 7, 60 end
    V4.objetos[#V4.objetos + 1] = o
    P.chispas(x, o.y + o.h, 6, C.cian, 40)
    return true
end
G.V4.accionBase = M.accion
M.accion = function(a)
    local V4 = G.V4
    local e = G.estado
    if e == "juego" and (a == "bloque" or (a == "x" and V4.hayBloques() and V4.yApretada())) then
        if V4.hayBloques() then V4.ponerBloque() else SND.tocar("no"); avisar("FABRICA BLOQUES EN LA FORJA", C.gris, 1.2) end
        return
    end
    if e == "pausa" and a == "a" and G.pausaOps and G.pausaOps[G.psel] == "forja" then
        G.confirmar = nil; SND.tocar("menu"); V4.FJ.pantalla(); return
    end
    return V4.accionBase(a)
end
G.V4.selBase = M.accionSel
M.accionSel = function(a)
    if a == "x" and M.TABS[G.tab] == "TIENDA" then SND.tocar("menu"); G.V4.FJ.pantalla(); return end
    return G.V4.selBase(a)
end
G.V4.opsBase = M.opcionesPausa
M.opcionesPausa = function()
    local ops = G.V4.opsBase()
    table.insert(ops, #ops - 1, "forja")   -- antes de LOGROS y SALIR DEL NIVEL
    return ops
end

-- ---------------------------------------------------------------- cada paso del nivel
G.V4.nActBase = N.actualizar
N.actualizar = function(dt)
    G.V4.nActBase(dt)
    if G.estado == "juego" then G.V4.paso(dt) end
end
function G.V4.caeImpacto(x)
    local V4 = G.V4
    local c = floor(x / T) + 1
    local r = N.superficie(c)
    if not r or #V4.impactos >= 4 then return end
    V4.impactos[#V4.impactos + 1] = {x = x, y = (r - 1) * T, t = 1.2}
end
function G.V4.paso(dt)
    local V4 = G.V4
    local F = V4.FJ
    local d = V3.doom
    local cine = V3.cine ~= nil
    -- LLUVIA DE PLANETA (mientras dura el evento, a veces en un nivel normal)
    if V4.lluviaEn and N.tNivel >= V4.lluviaEn and not N.lock and not JF.b.activo and not G.victoria and not d then
        V4.lluviaEn = nil; V4.lluviaT = 10
        avisar("LLUVIA DE PLANETA!", V4.METEORO, 2); SND.tocar("alarma")
    end
    local llueve = (d and not d.rey) or (V4.lluviaT ~= nil)
    if V4.lluviaT then V4.lluviaT = V4.lluviaT - dt; if V4.lluviaT <= 0 then V4.lluviaT = nil end end
    V4.EV.lluvia(dt, (llueve and not cine) and 14 or 0)
    if llueve and not cine then
        V4.impT = V4.impT - dt
        if V4.impT <= 0 then
            V4.impT = d and (2.6 + rnd() * 2.4) or (0.9 + rnd() * 0.8)
            V4.caeImpacto(G.cam + 16 + rnd() * (W - 32))
        end
        if d then
            V4.meteoT = V4.meteoT - dt
            if V4.meteoT <= 0 then
                V4.meteoT = 7
                local n = 0
                for i = 1, #P.ene do if P.ene[i].activo and P.ene[i].id == "meteorin" then n = n + 1 end end
                if n < 2 then
                    local e = EN.crear("meteorin", G.cam + 20 + rnd() * (W - 40), 30, 0)
                    if e then e.y = 22; e.sinPremio = true end
                end
            end
        end
    end
    -- pedazos que caen: sombra, golpe, chispas y un PEDAZO DE PLANETA para juntar
    local I = V4.impactos
    for k = #I, 1, -1 do
        local m = I[k]
        m.t = m.t - dt
        if m.t <= 0 then
            table.remove(I, k)
            P.explo(m.x - 8, m.y - 14)
            P.chispas(m.x, m.y - 2, 10, V4.METEORO, 80)
            SND.tocar("boom"); G.temblor = max(G.temblor, 0.18)
            local hx, hy = HE.centro()
            if abs(hx - m.x) < 12 and abs(hy - (m.y - 8)) < 16 and not cine then HE.danar(3) end
            P.item("meteoro", m.x, m.y - 2, false)
        end
    end
    -- COFRES: se abren tocandolos o disparandoles
    local C2 = V4.cofres
    for i = 1, #C2 do
        local k = C2[i]
        k.t = k.t + dt
        if k.cae then k.cae = max(0, k.cae - 90 * dt); if k.cae <= 0 then k.cae = nil end end
        if not k.abierto and not k.cae and k.x + 16 > G.cam and k.x < G.cam + W then
            if U.chocaR(HE, k.x, k.y, 16, 14) then V4.abrirCofre(k)
            else
                for j = 1, #P.balas do
                    local b = P.balas[j]
                    if b.activo and b.amigo and U.chocaR(b, k.x, k.y, 16, 14) then V4.abrirCofre(k); if not b.perfora then b.activo = false end; break end
                end
            end
        end
    end
    -- TORRETAS y RESORTES
    local O = V4.objetos
    for k = #O, 1, -1 do
        local o = O[k]
        o.t = o.t + dt
        if o.tipo == "torreta" then
            o.cd = o.cd - dt
            if o.cd <= 0 and not cine then
                local ox, oy = o.x + 6, o.y + 5
                local obj = BL.objetivo(ox, oy)
                o.cd = 0.3
                if obj then
                    local dx, dy = obj.x + obj.w / 2 - ox, obj.y + obj.h / 2 - oy
                    local dd = sqrt(dx * dx + dy * dy)
                    if dd < 110 then
                        local b = BL.nueva("cargaM", true, ox, oy, dx / dd * 200, dy / dd * 200)
                        if b then b.dano = 1; b.grupo = "torreta"; b.v4 = true; b.vida = 0.8 end
                        SND.tocar("disparo")
                        o.cd = 0.8
                    end
                end
            end
        elseif o.tipo == "resorte" then
            if HE.vy >= 0 and not HE.muerto and U.chocaR(HE, o.x + 1, o.y, o.w - 2, o.h) then
                HE.vy = SALTO * 1.55; HE.enSuelo = false; HE.saltando = false; HE.plat = nil
                o.boing = 0.25
                SND.tocar("menu"); P.chispas(o.x + 6, o.y, 4, C.rojo, 40)
            end
            if o.boing then o.boing = o.boing - dt; if o.boing <= 0 then o.boing = nil end end
        end
        if o.t >= o.vida then table.remove(O, k); P.chispas(o.x + 6, o.y + 6, 6, C.gris, 50) end
    end
    -- MISILES DOOMSITA y BALAS DE FUEGO
    local DS = V4.dsBalas
    for k = #DS, 1, -1 do
        local b = DS[k]
        local cx, cy = b.x + b.w / 2, b.y + b.h / 2
        local boom = not b.activo or not b.v4ds
        if not boom then
            for i = 1, #P.ene do
                local e = P.ene[i]
                if e.activo and e.visible and U.chocaR(e, cx - 6, cy - 6, 12, 12) then boom = true; break end
            end
            local j = JF.b
            if j.activo and not j.muerto and U.chocaR(j, cx - 6, cy - 6, 12, 12) then boom = true end
            if rnd() < 0.7 then P.part(cx - b.dir * 6, cy, -b.dir * 30, (rnd() - 0.5) * 30, 0.3, (rnd() < 0.5) and V4.ROSA or C.morado, 2, 0) end
        end
        if boom then
            table.remove(DS, k)
            V4.explotarDS(b.ultX or cx, b.ultY or cy)
            if b.v4ds then b.v4ds = false; b.activo = false end   -- (si la bala ya se volvio a usar, no se toca)
        else b.ultX, b.ultY = cx, cy end
    end
    for i = 1, #P.balas do
        local b = P.balas[i]
        if b.activo and b.v4fuego and rnd() < 0.6 then P.part(b.x + b.w / 2, b.y + b.h / 2, 0, -10, 0.25, (rnd() < 0.5) and C.naranja or C.amarillo, 1, 0) end
    end
end
-- lo que sueltan los enemigos: PEDAZOS DE PLANETA
G.V4.enMorirBase = EN.morir
EN.morir = function(e)
    G.V4.enMorirBase(e)
    local p = (e.id == "meteorin") and 1 or ((e.id == "virusito") and 0.2 or 0.04)
    if rnd() < p then P.item("meteoro", e.x + e.w / 2, e.y + e.h, false) end
end
G.V4.recogerBase = P.recoger
P.recoger = function(it)
    if it.id == "meteoro" then
        it.activo = false
        local F = G.V4.FJ
        F.agregar("meteoro", 1); F.agregar("meteorototal", 1)
        SND.tocar("check"); P.chispas(it.x + 5, it.y + 5, 5, G.V4.METEORO, 50)
        avisar(G.V4.txt("met", F.material("meteoro"), G.V4.ARMAR_MET), G.V4.METEORO, 1.2)
        return
    end
    G.V4.recogerBase(it)
end
G.V4.ARMAR_MET = function(n) return "PEDAZO DE PLANETA! TIENES " .. n end

-- ---------------------------------------------------------------- dibujo
-- cofres, torretas, resortes y sombras de los pedazos: en el MISMO lote del mundo (atras de MAXITRON)
G.V4.animBase = DIB.llenarAnim
DIB.llenarAnim = function(cam)
    G.V4.animBase(cam)
    local V4 = G.V4
    local l = ART.lote
    for i = 1, #V4.cofres do
        local k = V4.cofres[i]
        if k.x + 16 > cam and k.x < cam + W then
            local pre = "v4c_" .. k.tipo
            local y = floor(k.y - (k.cae or 0))
            if k.abierto and k.t < 1 then
                local p = k.t
                local col = (k.tipo == "doomsita") and V4.ROSA or C.amarillo
                for s = 0, 3 do rect(l, floor(k.x + 6 - s), floor(y - 6 - s * 5), 4 + s * 2, 5, col, (1 - p) * 0.3) end   -- la luz que sale
                l:setColor(1, 1, 1, 1)
                l:add(SPR[pre .. "_cuerpo"].q, floor(k.x), y + 4)
                l:add(SPR[pre .. "_tapa"].q, floor(k.x), y + 5, -min(1, p * 4) * 1.9, 1, 1, 0, 5)
            else
                ponerSpr(l, SPR[pre .. (k.abierto and "_abierto" or "_cerrado")], k.x, y, false, false)
                if not k.abierto and floor(k.t * 2 + k.c) % 5 == 0 then rect(l, floor(k.x + 3 + (k.t * 24) % 10), y + 2, 1, 1, C.blanco, 0.9) end
            end
            l:setColor(1, 1, 1, 1)
        end
    end
    for i = 1, #V4.objetos do
        local o = V4.objetos[i]
        if not (o.vida - o.t < 2 and floor(o.t * 10) % 2 == 0) then
            if o.tipo == "torreta" then ponerSpr(l, SPR.v4_torreta, o.x, o.y, false, false)
            else ponerSpr(l, SPR.v4_resorte, o.x, o.y + (o.boing and 2 or 0), false, false) end
        end
    end
    for i = 1, #V4.impactos do
        local m = V4.impactos[i]
        local p = 1 - m.t / 1.2
        rect(l, floor(m.x - 3 - p * 5), floor(m.y - 2), floor(6 + p * 10), 2, C.oscuro, 0.3 + 0.4 * p)
        local yy = floor(m.y - 10 - m.t * 150)
        rect(l, floor(m.x) - 1, yy - 8, 2, 7, C.naranja, 0.7)
        l:setColor(1, 1, 1, 1)
        l:add(SPR.v4_meteoro.q, floor(m.x - 5), yy - 2)
    end
    l:setColor(1, 1, 1, 1)
end
-- encima del mundo: el REY DEL FIN (evento.lua) y la lluvia de pedazos de planeta
G.V4.mundoBase = DIB.mundo
DIB.mundo = function()
    G.V4.mundoBase()
    local V4 = G.V4
    local cam = floor(G.cam + 0.5)
    local r = V3.reyE
    if r and r.activo and r.id == "rey" then
        local modo = (r.pose and r.pose > 0) and "risa" or ((r.hp <= (V3.reyMax or 60) / 2) and "furia" or "parado")
        V4.EV.dibujarVillano(r.x + r.w / 2 - cam, r.y - 4 + floor(sin(G.t * 3) * 1.5), 1, G.t, modo, r.golpe > 0)
    end
    V4.EV.dibujarLluvia(W, H)
    lg.setColor(1, 1, 1, 1)
end
-- el bloque que traes (abajo a la izquierda)
G.V4.hudBase = DIB.hud
DIB.hud = function()
    G.V4.hudBase()
    local V4 = G.V4
    if G.estado ~= "juego" or V3.cine or not V4.hayBloques() then return end
    local id = V4.BLOQUES[V4.bloque]
    local n = V4.FJ.cantidad(id)
    lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", 1, H - 16, 30, 15)
    lg.setColor(1, 1, 1, (n > 0) and 1 or 0.35)
    local s = SPR[V4.SPR_BLOQUE[id]]
    lg.draw(ART.atlas, s.q, 3, H - 15 + floor((14 - s.h) / 2))
    F.texto(NUM[n], 17, H - 11, (n > 0) and C.blanco or C.gris)
end
-- la PAUSA: el aviso del evento abajo
G.V4.pausaBase = DIB.pausa
DIB.pausa = function()
    G.V4.pausaBase()
    local EV = G.V4.EV
    F.centroS(EV.textoAviso(), 190, EV.activo() and ((floor(G.t * 3) % 2 == 0) and C.rojo or C.amarillo) or C.gris)
end
-- el TITULO: la barra de abajo cambia cada 3 segundos (tu avance, el aviso del evento y lo NUEVO)
G.V4.tituloBase = DIB.titulo
DIB.titulo = function()
    G.V4.tituloBase()
    local V4 = G.V4
    local EV = V4.EV
    local fase = floor(G.t / 3) % 4
    if fase == 0 and save then return end
    local s, col
    if fase <= 1 then
        s = EV.textoAviso()
        col = EV.activo() and ((floor(G.t * 3) % 2 == 0) and C.rojo or C.amarillo) or C.gris
    else
        s = V4.NOVEDAD[fase - 1]
        col = (fase == 2) and C.naranja or C.cian
    end
    lg.setColor(0, 0, 0, 1); lg.rectangle("fill", 0, 160, W, 10)
    F.centro(s, 163, col)
end

-- ---------------------------------------------------------------- (4.0) OPTIMIZACION del TALLER y de la PAUSA
-- (antes) el TALLER partia el texto de la mejora en renglones (tablas nuevas) en cada cuadro
G.V4.lineasBase = F.lineas
G.V4.lineasCache = {}
F.lineas = function(txt, ancho)
    local k = txt .. "|" .. ancho
    local c = G.V4.lineasCache[k]
    if not c then c = G.V4.lineasBase(txt, ancho); G.V4.lineasCache[k] = c end
    return c
end

-- ---------------------------------------------------------------- LOGROS de la 4.0 (los revisa G.LGX.revisar)
function G.V4.revisarLogros(LG)
    local F = G.V4.FJ
    if not F then return end
    LG.progreso("forja_1", F.fabricadas or 0)
    LG.progreso("forja_10", F.fabricadas or 0)
    if F.tiene("canon_ds") then LG.ganar("canon_ds") end
    LG.progreso("meteoros", F.material("meteorototal"))
end

-- ---------------------------------------------------------------- LA FORJA: iconos y recetas
function G.V4.icono(nombre, x, y, e, col)
    local s = SPR[nombre]
    e = e or 1
    if col then lg.setColor(col[1], col[2], col[3], 1) else lg.setColor(1, 1, 1, 1) end
    lg.draw(ART.atlas, s.q, floor(x + 8 - s.w * e / 2), floor(y + 8 - s.h * e / 2), 0, e, e)
    lg.setColor(1, 1, 1, 1)
end
G.V4.ICONO = {
    canon_meteoro = function(x, y) G.V4.icono("b_cargaG1", x, y, 1, {1, 0.65, 0.35}) end,
    canon_ds = function(x, y) lg.setColor(1, 0.35, 0.6, 0.35 + 0.15 * sin(G.t * 5)); lg.circle("fill", x + 8, y + 8, 8); G.V4.icono("b_cargaG1", x, y, 1, {0.9, 0.45, 1}) end,
    taladro_ds = function(x, y) G.V4.icono("b_taladro1", x, y, 1.6, {0.9, 0.45, 1}) end,
    armadura_meteoro = function(x, y) G.V4.icono("escudo", x, y, 1.4, {1, 0.6, 0.3}) end,
    armadura_ds = function(x, y) G.V4.icono("escudo", x, y, 1.4, {0.85, 0.4, 1}) end,
    botas_cohete = function(x, y) G.V4.icono("x_fogon", x, y, 2, {1, 0.7, 0.3}) end,
    balas_fuego = function(x, y) G.V4.icono("b_fuego1", x, y, 1.2) end,
    misil_ds = function(x, y) G.V4.icono("b_misil", x, y, 1.6, {1, 0.4, 0.7}) end,
    celda = function(x, y) G.V4.icono("i_bateria", x, y, 1.2, {1, 0.65, 0.3}) end,
    bloque = function(x, y) G.V4.icono("v4_bloque", x, y, 1.4) end,
    torreta = function(x, y) G.V4.icono("v4_torreta", x, y, 1.1) end,
    resorte = function(x, y) G.V4.icono("v4_resorte", x, y, 1.3) end,
    vender_meteoro = function(x, y) G.V4.icono("v4_meteoro", x - 3, y - 2); G.V4.icono("i_tornillo", x + 3, y + 3) end,
    cristalizar = function(x, y) G.V4.icono("v4_meteoro", x - 3, y + 2); G.V4.icono("i_doomsita", x + 3, y - 2) end,
}
G.V4.RECETAS = {
    {id = "canon_meteoro", nombre = "CANON DE PLANETA", cat = "ARMAS", txt = "TU MAXI CANON PEGA +1", costo = {meteoro = 6, tornillos = 80}},
    {id = "canon_ds", nombre = "CANON DOOMSITA", cat = "ARMAS", txt = "+2 DE DANO Y ATRAVIESA ENEMIGOS", costo = {doomsita = 30, meteoro = 12}, requiere = "canon_meteoro"},
    {id = "taladro_ds", nombre = "TALADRO DOOMSITA", cat = "TALADROS", txt = "BALAS ROMPEN BLOQUES Y +2 A JEFES", costo = {doomsita = 15, meteoro = 6}},
    {id = "armadura_meteoro", nombre = "ARMADURA DE PLANETA", cat = "ARMADURAS", txt = "LOS GOLPES QUITAN 1 MENOS", costo = {meteoro = 8, tornillos = 100}, col = {1, 0.5, 0.2}},
    {id = "armadura_ds", nombre = "ARMADURA DOOMSITA", cat = "ARMADURAS", txt = "MITAD DE DANO Y ESCUDO CADA VIDA", costo = {doomsita = 25, meteoro = 10}, requiere = "armadura_meteoro", col = {0.7, 0.3, 1}},
    {id = "botas_cohete", nombre = "BOTAS COHETE", cat = "ARMADURAS", txt = "CORRES 15% MAS RAPIDO", costo = {meteoro = 5, tornillos = 60}},
    {id = "balas_fuego", nombre = "BALAS DE FUEGO", cat = "MUNICION", txt = "B: CADA BALA PEGA +2 CON FUEGO", costo = {meteoro = 1, tornillos = 30}, cuantos = 20, max = 60},
    {id = "misil_ds", nombre = "MISIL DOOMSITA", cat = "MUNICION", txt = "EL DISPARO CARGADO EXPLOTA", costo = {doomsita = 8, meteoro = 2}, cuantos = 3, max = 9},
    {id = "celda", nombre = "CELDA DE PLANETA", cat = "MUNICION", txt = "SI TE VENCEN, TE SALVA UNA VEZ", costo = {meteoro = 3, tornillos = 40}, cuantos = 1, max = 3},
    {id = "bloque", nombre = "BLOQUE DE PLANETA", cat = "BLOQUES", txt = "Y LO PONE. ABAJO+Y: PARA SUBIR", costo = {meteoro = 1, tornillos = 10}, cuantos = 6, max = 24},
    {id = "torreta", nombre = "TORRETA DE CRISTAL", cat = "BLOQUES", txt = "Y: DISPARA A LOS ENEMIGOS 20 S", costo = {meteoro = 3, tornillos = 50}, cuantos = 2, max = 6},
    {id = "resorte", nombre = "RESORTE", cat = "BLOQUES", txt = "Y: SALTAS MUY ALTO ENCIMA", costo = {meteoro = 1, tornillos = 20}, cuantos = 3, max = 9},
    {id = "vender_meteoro", nombre = "VENDER PEDAZO", cat = "OBJETOS", txt = "TE DAN 10 TORNILLOS POR CADA UNO", costo = {meteoro = 1}, repetir = true},
    {id = "cristalizar", nombre = "CRISTALIZAR DOOMSITA", cat = "OBJETOS", txt = "4 PEDAZOS: 1 DOOMSITA", costo = {meteoro = 4, tornillos = 100}, repetir = true},
}
for _, r in ipairs(G.V4.RECETAS) do r.icono = G.V4.ICONO[r.id] end
function G.V4.alFabricar(id, nivel)
    if not save then return end
    if id == "vender_meteoro" then save.tornillos = min(9999, save.tornillos + 10); save.total = save.total + 10
    elseif id == "cristalizar" then save.doomsitas = min(999, save.doomsitas + 1)
    else for k, b in ipairs(G.V4.BLOQUES) do if b == id then G.V4.bloque = k end end end
    if id == "armadura_ds" and G.estado == "pausa" then HE.burbuja = true end
    S.guardar()
end
G.V4.FJ = require("forja")
G.V4.FJ.iniciar({
    juego = "maxitron", ancho = W, alto = H,
    materiales = {
        {id = "doomsita", nombre = "DOOMSITA", corto = "DOOMSITA", col = {1, 0.35, 0.6},
         tener = function() return save and save.doomsitas or 0 end,
         gastar = function(n) if save then save.doomsitas = max(0, save.doomsitas - n) end end},
        {id = "meteoro", nombre = "PEDAZO DE PLANETA", corto = "PLANETA", col = G.V4.METEORO},   -- lo guarda la FORJA
        {id = "tornillos", nombre = "TORNILLOS", corto = "TORNILLOS", col = C.grisC,
         tener = function() return save and save.tornillos or 0 end,
         gastar = function(n) if save then save.tornillos = max(0, save.tornillos - n) end end},
    },
    recetas = G.V4.RECETAS,
    sonarMenu = function() SND.tocar("menu") end,
    alFabricar = G.V4.alFabricar,
    fondo = G.LGX.fondo,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.panel3, fondo = C.fondo},
})
G.V4.FJ.enganchar()
-- (4.0) fin

-- MaximotOS: MENU RAPIDO (SELECT en la consola, F1 en la PC): seguir, guardar, cargar, brillo, volumen, salir, apagar
require("menurapido").poner({nombre = "MAXITRON", guardar = function() if save then S.guardar() end end})
