-- =====================================================================
-- EXCAVABOT  -  juego original para MaximotOS (LOVE 11.x)
-- =====================================================================
-- EXCAVABOT es un robot minero. Cava hacia abajo, junta minerales,
-- vendelos en la TIENDA, carga gasolina en la GASOLINERA y mejora tu
-- robot para llegar cada vez mas hondo... hasta el CORAZON DE LA TIERRA.
--   * 5 zonas: TIERRA, ROCA, CUEVA DE CRISTAL, MAGMA y NUCLEO
--   * 8 minerales, 10 reliquias escondidas, bichos en las cuevas
--   * 6 mejoras (taladro, tanque, mochila, blindaje, helice, linterna)
--   * dinamita y teletransporte
--   * (12 PAISES: tambien PERU, CHINA, SUDAFRICA y RUSIA; boletos mas caros = minerales mas duros y caros)
--   * PAISES: desde el AEROPUERTO viajas a 8 paises (MEXICO, EGIPTO, BRASIL, CANADA,
--     JAPON, AUSTRALIA, ISLANDIA y ANTARTIDA), cada uno con sus zonas, minerales,
--     reliquias, enemigos y algo especial (arena que cae, agua, hielo, terremotos,
--     geodas, vapor...). Se desbloquean en orden: llega al NUCLEO del pais anterior.
--
--   * (3.0) DOOMSDAY: un terremoto gigante que llega de vez en cuando bajo tierra. Al final baja
--     EL REY DEL FIN (jefe final). Tambien: HORA DORADA, LLUVIA DE MONEDAS, ESTRELLA MINERA,
--     CASCO, TALADRO DOOMSDAY y SKINS del robot (se cambian en la PAUSA)
--   * (3.0) EL REY DEL FIN con TRAJE AZUL, DOOMSITA (cristal rojo y morado del DOOMSDAY que
--     compra el TALADRO DOOMSDAY) y ESCENAS DE CINE al empezar y al terminar el DOOMSDAY
--   * (3.0) METEORITO DE DOOMSITA, IMAN DOOMSITA (tienda), REY DEL FIN EN FURIA, 6 LOGROS con la
--     SKIN CRISTAL, BRASAS del DOOMSDAY; y el juego mas ligero para la consola (teclado y bichos)
--   * (logros) LOGROS: GANA PUNTOS MAXIMOT (PM). 34 logros con cartel, sonido y su pantalla (TITULO y PAUSA).
--     Viven en logros.lua (el mismo archivo para todos los juegos Maximot)
--   * (texturas) TEXTURAS NUEVAS: tierra, roca, minerales, fondo de las cuevas y el robot con mas detalle
-- Consola: cruceta/stick mover y cavar (abajo cava), ARRIBA o A vuela,
--          B dinamita, X/Y teletransporte, Start pausa, Select+Start salir
-- PC:      flechas/WASD, Z vuela, X dinamita, C teletransporte, Enter pausa
-- =====================================================================
local W, H = 200, 200
local T = 8                 -- tamano de un cuadro del mapa
local COLS = 25             -- 25 x 8 = 200: la mina cabe justo en la pantalla
local SUP = 10              -- fila de la superficie (arriba es cielo)
local FONDO_MINA = 400      -- metros hasta el corazon de la tierra
local PROF = SUP + FONDO_MINA + 6
local canvas
local escala, offX, offY = 4, 0, 0
local rnd = love.math.random
local tiempo = 0

-- ------------------------------------------------------------------ colores
local C = {
    fondo    = {0.07, 0.07, 0.12},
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
-- DINERO CON LETRAS (pedido de Maximo): 25000 -> 25K, 2500000 -> 2.5M, mil millones -> B, billones -> T
local DIN_MAX = 999000000000000   -- el tope de dinero (antes 99999999)
--[==[ (antes) creaba 5 tablas nuevas cada vez (el HUD la llama en cada cuadro)
local function din(n)
    n = math.floor(tonumber(n) or 0)
    local neg = n < 0
    if neg then n = -n end
    local s
    if n < 10000 then s = tostring(n)
    else
        local letras = {{1e12, "T"}, {1e9, "B"}, {1e6, "M"}, {1e3, "K"}}
        for _, l in ipairs(letras) do
            if n >= l[1] then
                local v = n / l[1]
                if v < 100 then
                    v = math.floor(v * 10) / 10
                    s = (v == math.floor(v)) and string.format("%d", v) or string.format("%.1f", v)
                else s = string.format("%d", math.floor(v)) end
                s = s .. l[2]
                break
            end
        end
    end
    return neg and ("-" .. s) or s
end
]==]
-- (2.0) lo mismo, pero las letras se hacen una sola vez y se recuerdan los ultimos textos (sin basura en cada cuadro)
local din = (function()
    local letras = {{1e12, "T"}, {1e9, "B"}, {1e6, "M"}, {1e3, "K"}}
    local memo, nMemo = {}, 0
    return function(n)
        n = math.floor(tonumber(n) or 0)
        local ya = memo[n]
        if ya then return ya end
        local neg = n < 0
        local a = neg and -n or n
        local s
        if a < 10000 then s = tostring(a)
        else
            for k = 1, #letras do
                local l = letras[k]
                if a >= l[1] then
                    local v = a / l[1]
                    if v < 100 then
                        v = math.floor(v * 10) / 10
                        s = (v == math.floor(v)) and string.format("%d", v) or string.format("%.1f", v)
                    else s = string.format("%d", math.floor(v)) end
                    s = s .. l[2]
                    break
                end
            end
        end
        s = neg and ("-" .. s) or s
        nMemo = nMemo + 1
        if nMemo > 300 then memo, nMemo = {}, 1 end   -- que no crezca sin fin
        memo[n] = s
        return s
    end
end)()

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

GLIFOS["^"] = {"010","101","000","000","000"}   -- flechita (antes no existia y salia en blanco)

local function glifo(ch) return GLIFOS[ch] or GLIFOS[ch:upper()] or GLIFOS[" "] end

--[[ antes: cada pixel de cada letra era un rectangulo (miles por cuadro: lento en la consola)
local function textoAncho(s, t)
    s = tostring(s)
    local w = 0
    for i = 1, #s do w = w + #glifo(s:sub(i, i))[1] + 1 end
    return math.max(0, w - 1) * (t or 1)
end

local function texto(s, x, y, t, col, a)
    t = t or 1
    if col then color(col, a) end
    s = tostring(s)
    x = math.floor(x); y = math.floor(y)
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
]]
-- ahora: la MISMA fuente se convierte una sola vez en una ImageFont de LOVE y cada texto es un solo dibujo
local FUENTE
local DEPURA = {fuera = {}, nFuera = 0}   -- textos que se salen de la pantalla (lo revisa la prueba)
local anchos, nAnchos = {}, 0
local function textoAncho(s, t)
    local w = anchos[s]
    if not w then
        local str = tostring(s)
        w = 0
        for i = 1, #str do w = w + #glifo(str:sub(i, i))[1] + 1 end
        w = math.max(0, w - 1)
        nAnchos = nAnchos + 1
        if nAnchos > 600 then anchos, nAnchos = {}, 0 end   -- que no crezca sin fin
        anchos[s] = w
    end
    return w * (t or 1)
end

local function crearFuente()
    local lista = {}
    for code = 32, 126 do lista[#lista + 1] = string.char(code) end
    local ancho = 1
    for _, ch in ipairs(lista) do ancho = ancho + #glifo(ch)[1] + 1 end
    local id = love.image.newImageData(ancho, 5)
    for y = 0, 4 do id:setPixel(0, y, 1, 0, 1, 1) end
    local x = 1
    for _, ch in ipairs(lista) do
        local g = glifo(ch)
        for f = 1, 5 do for c = 1, #g[1] do
            if g[f]:sub(c, c) == "1" then id:setPixel(x + c - 1, f - 1, 1, 1, 1, 1) end
        end end
        x = x + #g[1]
        for y = 0, 4 do id:setPixel(x, y, 1, 0, 1, 1) end
        x = x + 1
    end
    FUENTE = love.graphics.newImageFont(id, table.concat(lista), 1)
    FUENTE:setFilter("nearest", "nearest")
    love.graphics.setFont(FUENTE)
end

local function texto(s, x, y, t, col, a)
    t = t or 1
    if col then color(col, a) end
    x = math.floor(x); y = math.floor(y)
    if x < 0 or x + textoAncho(s, t) > W then   -- solo a lo ancho (lo vertical puede ser por la camara)
        if not DEPURA.fuera[s] then DEPURA.fuera[s] = x .. "," .. y; DEPURA.nFuera = DEPURA.nFuera + 1 end
    end
    love.graphics.print(s, x, y, 0, t, t)
end

local function textoCentro(s, y, t, col, a) texto(s, (W - textoAncho(s, t)) / 2, y, t, col, a) end
local function textoSombra(s, x, y, col) texto(s, x + 1, y + 1, 1, C.negro, 0.8); texto(s, x, y, 1, col) end
local function textoCentroSombra(s, y, col) textoSombra(s, (W - textoAncho(s, 1)) / 2, y, col) end

local function textoArcoiris(s, y, t, ondula)
    local x = math.floor((W - textoAncho(s, t)) / 2)
    for i = 1, #s do
        local dy = ondula and math.floor(math.sin(tiempo * 3 + i) * 2) or 0
        local ch = s:sub(i, i)
        texto(ch, x + t, y + dy + t, t, C.negro, 0.6)
        texto(ch, x, y + dy, t, ARCOIRIS[(i - 1) % 6 + 1])
        x = x + (#glifo(ch)[1] + 1) * t
    end
end

-- ------------------------------------------------------------------ sonidos generados
local SFX = {}

local function generar(dur, fn, vol)
    local sr = 22050
    local n = math.floor(dur * sr)
    local sd = love.sound.newSoundData(n, sr, 16, 1)
    for i = 0, n - 1 do
        local t = i / sr
        local env = 1 - i / n
        sd:setSample(i, math.max(-1, math.min(1, fn(t, i / n) * env * (vol or 0.3))))
    end
    return love.audio.newSource(sd, "static")
end

local function cuadrada(f, t) return (math.sin(2 * math.pi * f * t) >= 0) and 1 or -1 end
local function ruido() return love.math.random() * 2 - 1 end

local function cargarSonidos()
    SFX.disparo = generar(0.08, function(t, p) return cuadrada(1500 - 1000 * p, t) end, 0.05)   -- PISTOLA MAXI
    SFX.cavar   = generar(0.07, function(t, p) return ruido() * 0.6 + cuadrada(90 + 40 * p, t) * 0.4 end, 0.09)
    SFX.mineral = generar(0.18, function(t, p) return cuadrada((p < 0.4) and 1046 or 1568, t) end, 0.08)
    SFX.raro    = generar(0.5, function(t, p)
        local notas = {784, 988, 1175, 1568, 1976}
        return cuadrada(notas[math.min(5, math.floor(p * 5) + 1)], t)
    end, 0.11)
    SFX.golpe   = generar(0.08, function(t, p) return cuadrada(150 - 50 * p, t) end, 0.14)
    SFX.danio   = generar(0.25, function(t, p) return cuadrada(300 - 150 * p, t) * ((math.floor(p * 10) % 2 == 0) and 1 or 0.3) end, 0.14)
    SFX.boom    = generar(0.55, function(t, p) return ruido() * (1 - p) + cuadrada(55, t) * 0.5 end, 0.32)
    SFX.menu    = generar(0.04, function(t) return cuadrada(660, t) end, 0.08)
    SFX.compra  = generar(0.4, function(t, p) return cuadrada((p < 0.3) and 988 or 1318, t) end, 0.12)
    SFX.no      = generar(0.18, function(t, p) return cuadrada((p < 0.5) and 220 or 165, t) end, 0.12)
    SFX.gas     = generar(0.5, function(t, p) return ruido() * 0.3 + cuadrada(300 + 500 * p, t) * 0.4 end, 0.09)
    SFX.tele    = generar(0.6, function(t, p) return cuadrada(300 + 1500 * p, t) * ((math.floor(p * 24) % 2 == 0) and 1 or 0.4) end, 0.1)
    SFX.alarma  = generar(0.3, function(t, p) return cuadrada((math.floor(p * 4) % 2 == 0) and 880 or 660, t) end, 0.07)
    SFX.reliquia = generar(0.9, function(t, p)
        local notas = {523, 659, 784, 1046, 1318, 1568, 2093, 2093}
        return cuadrada(notas[math.min(8, math.floor(p * 8) + 1)], t)
    end, 0.12)
    SFX.mecha   = generar(0.1, function(t, p) return ruido() * 0.5 end, 0.06)
    -- motor de la helice: sonido corto que se repite mientras vuelas
    SFX.motor   = generar(0.12, function(t, p) return cuadrada(110 + 20 * math.sin(p * 20), t) * 0.5 + ruido() * 0.2 end, 0.05)
    -- monedita cuando se cuentan las ventas
    SFX.moneda  = generar(0.06, function(t, p) return cuadrada((p < 0.5) and 1760 or 2349, t) end, 0.05)
    -- MUNDO PERDIDO: el boing del HONGO SALTARIN
    SFX.boing   = generar(0.2, function(t, p) return cuadrada(180 + 700 * p, t) end, 0.09)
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
    local porPaso = math.floor(paso * sr)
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
                v = v + ((fase1 % 1 < 0.5) and 0.08 or -0.08) * (1 - p * 0.6)
            end
            if fb then
                fase2 = fase2 + fb / sr
                v = v + (4 * math.abs(fase2 % 1 - 0.5) - 1) * 0.16 * (1 - p * 0.3)
            end
            if bateria and s % 2 == 1 and p < 0.25 then
                semilla = (semilla * 1103515245 + 12345) % 2147483648
                v = v + (semilla / 2147483648 - 0.5) * 0.07 * (1 - p * 4)
            end
            sd:setSample((s - 1) * porPaso + i, math.max(-1, math.min(1, v)))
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
    MUS.titulo = componer(104,
        {0,_,_,7,_,_,5,_, 4,_,2,_,0,_,_,_, 2,_,_,9,_,_,7,_, 5,_,4,_,2,_,_,_,
         4,_,_,11,_,_,9,_, 7,_,5,_,4,_,2,_, 0,_,2,_,4,_,7,_, 12,_,_,_,_,_,_,_},
        392, patronBajo({0, 2, 4, 0}), 98, false)
    MUS.mina = componer(118,
        {0,_,3,_,5,_,7,_, 5,_,3,_,0,_,_,_, 3,_,5,_,7,_,10,_, 7,_,5,_,3,_,_,_,
         0,_,3,_,5,_,7,_, 10,_,12,_,10,_,7,_, 5,_,3,_,5,_,3,_, 0,_,_,_,_,_,_,_},
        330, patronBajo({0, 3, 5, 0}), 82, true)
    MUS.hondo = componer(92,
        {0,_,_,_,3,_,_,_, 2,_,_,_,_,_,_,_, -2,_,_,_,0,_,_,_, -5,_,_,_,_,_,_,_,
         0,_,_,_,3,_,_,_, 7,_,_,_,6,_,_,_, 3,_,_,_,2,_,_,_, 0,_,_,_,_,_,_,_},
        294, patronBajo({0, -2, -4, -5}), 73, true)
    MUS.tienda = componer(132,
        {0,_,4,_,7,_,4,_, 9,_,7,_,4,_,_,_, 2,_,5,_,9,_,5,_, 11,_,9,_,7,_,_,_,
         0,_,4,_,7,_,12,_, 11,_,9,_,7,_,4,_, 5,_,7,_,4,_,2,_, 0,_,_,_,_,_,_,_},
        440, patronBajo({0, 5, 7, 0}), 110, true)
end

local function tocarMusica(nombre)
    local m = MUS[nombre]
    if m == musicaActual then return end
    if musicaActual then musicaActual:stop() end
    musicaActual = m
    if m then m:setVolume(0.6); m:play() end
end

-- ------------------------------------------------------------------ datos del juego
local ZONAS = {
    {nombre = "TIERRA",           hasta = 70,  tierra = {0.56, 0.36, 0.2},  roca = {0.5, 0.45, 0.42}, hueco = {0.2, 0.12, 0.07}},
    {nombre = "ROCA",             hasta = 150, tierra = {0.47, 0.32, 0.24}, roca = {0.45, 0.42, 0.45}, hueco = {0.15, 0.1, 0.09}},
    {nombre = "CUEVA DE CRISTAL", hasta = 240, tierra = {0.36, 0.27, 0.45}, roca = {0.38, 0.35, 0.55}, hueco = {0.1, 0.07, 0.16}},
    {nombre = "MAGMA",            hasta = 340, tierra = {0.45, 0.2, 0.15},  roca = {0.35, 0.22, 0.2},  hueco = {0.16, 0.05, 0.03}},
    {nombre = "NUCLEO",           hasta = 9999, tierra = {0.2, 0.22, 0.3},  roca = {0.25, 0.25, 0.32}, hueco = {0.04, 0.04, 0.08}},
}
local function zonaDe(m)   -- m = metros bajo la superficie
    for i, z in ipairs(ZONAS) do if m < z.hasta then return i end end
    return #ZONAS
end
-- color de detalle de cada zona (raices, capas, cristales, brasas y venas del nucleo)
ZONAS[1].acento = {0.42, 0.68, 0.26}
ZONAS[2].acento = {0.68, 0.63, 0.55}
ZONAS[3].acento = {0.8, 0.6, 1}
ZONAS[4].acento = {1, 0.5, 0.1}
ZONAS[5].acento = {0.3, 0.9, 1}

-- minerales: la letra del mapa es el numero
local MIN = {
    {nombre = "COBRE",     val = 10,   desde = 2,   hasta = 150, peso = 10,  nec = 1, col = {0.9, 0.5, 0.25}},
    {nombre = "HIERRO",    val = 25,   desde = 15,  hasta = 210, peso = 8,   nec = 1, col = {0.78, 0.78, 0.85}},
    {nombre = "PLATA",     val = 50,   desde = 45,  hasta = 270, peso = 6,   nec = 2, col = {0.92, 0.97, 1}},
    {nombre = "ORO",       val = 100,  desde = 90,  hasta = 340, peso = 5,   nec = 2, col = {1, 0.85, 0.15}},
    {nombre = "ESMERALDA", val = 220,  desde = 140, hasta = 400, peso = 4,   nec = 3, col = {0.2, 0.95, 0.4}},
    {nombre = "RUBI",      val = 450,  desde = 200, hasta = 400, peso = 3,   nec = 3, col = {1, 0.15, 0.3}},
    {nombre = "DIAMANTE",  val = 900,  desde = 260, hasta = 400, peso = 2.5, nec = 4, col = {0.6, 0.97, 1}},
    {nombre = "MAXIMITA",  val = 2000, desde = 320, hasta = 400, peso = 2,   nec = 5, col = {0.85, 0.4, 1}},
}

-- lo que hace cada cuadro: dureza (que tan lento se cava) y nec (nivel de taladro que se necesita)
local CUADRO = {
    t = {dureza = 1, nec = 1},            -- tierra
    r = {dureza = 2, nec = 1},            -- roca
    p = {dureza = 4, nec = 3},            -- granito (necesita taladro 3)
    ["~"] = {dureza = 1, nec = 1},        -- lava: quema
    g = {dureza = 2, nec = 1},            -- roca con gas: explota
    c = {dureza = 1, nec = 1},            -- cofre con reliquia
    n = {dureza = 6, nec = 6},            -- el CORAZON DE LA TIERRA
    b = {dureza = 99, nec = 99, irrompible = true},   -- roca del fondo: no se rompe
    -- PISO DE METAL: debajo de la tienda, la gasolinera y las vagonetas (arriba y en los puestos).
    -- Nada lo rompe (ni dinamita ni puntas), asi esos lugares siempre funcionan.
    m = {dureza = 99, nec = 99, irrompible = true},
    -- cuadros de los otros paises
    a = {dureza = 1, nec = 1, cae = true},      -- arena: se cae si abajo esta hueco
    k = {dureza = 2, nec = 2},                  -- ladrillo de tumba
    o = {dureza = 1, nec = 1},                  -- vasija con tesoro (da monedas)
    w = {dureza = 1, nec = 1, liquido = true},  -- agua: se puede nadar, corre hacia abajo
    l = {dureza = 3, nec = 1},                  -- lodo: lento de cavar y de caminar
    i = {dureza = 2, nec = 1},                  -- hielo: resbala
    s = {dureza = 1, nec = 1, cae = true},      -- roca suelta: se cae con los terremotos
    v = {dureza = 3, nec = 2},                  -- respiradero: echa vapor caliente
    e = {dureza = 3, nec = 2},                  -- geoda: adentro trae varios minerales
    -- ZONAS ULTRA HONDAS (abajo del nucleo): "ultra" dice que se necesita para romperla
    --   1-3: PUNTA ARCOIRIS, PUNTA ECLIPSE o TALADRO nivel 7, 8 o 9      4: SOLO la PUNTA ECLIPSE
    x = {dureza = 5, nec = 99, ultra = 1},      -- roca del MANTO PROFUNDO
    y = {dureza = 5, nec = 99, ultra = 2},      -- roca del CORAZON DEL PLANETA
    z = {dureza = 6, nec = 99, ultra = 3},      -- roca de la ZONA ARCOIRIS
    u = {dureza = 6, nec = 99, ultra = 4},      -- roca de la ZONA ECLIPSE
    -- f = {dureza = 3, nec = 99, ultra = 4},      -- la otra cara del planeta: ahi sales!   (antes)
    -- ZONA MAXI (pedido de Maximo): abajo de la ZONA ECLIPSE. Solo la PUNTA MAXI rompe su roca,
    -- su mineral y la salida al otro lado del planeta. No hay puestos y hay muchos enemigos fuertes.
    f = {dureza = 3, nec = 99, ultra = 5},      -- la otra cara del planeta: ahi sales! (ahora solo con la PUNTA MAXI)
    q = {dureza = 8, nec = 99, ultra = 5},      -- roca de la ZONA MAXI (muy dura)
    h = {dureza = 2, nec = 99, ultra = 4},      -- cofre del tesoro eclipse
}
-- MUNDO PERDIDO: HONGO SALTARIN (ISLA DE HONGOS): si caes encima, rebotas para arriba
CUADRO.j = {dureza = 1, nec = 1, hongo = true}
-- cuadros por los que se puede pasar (el agua no es pared)
local PASA = {["."] = true, w = true}
for i, m in ipairs(MIN) do CUADRO[tostring(i)] = {dureza = math.min(4, 1 + math.floor((i - 1) / 2)), nec = m.nec, mineral = i} end

local RELIQUIAS = {
    {m = 22,  nombre = "FOSIL DE PEZ"},
    {m = 50,  nombre = "MONEDA ANTIGUA"},
    {m = 85,  nombre = "DIENTE DE DINO"},
    {m = 120, nombre = "ROBOT ANTIGUO"},
    {m = 160, nombre = "HUEVO DE PIEDRA"},
    {m = 200, nombre = "CORONA PERDIDA"},
    {m = 240, nombre = "MAPA ESTELAR"},
    {m = 285, nombre = "METEORITO"},
    {m = 325, nombre = "CRANEO DE T-REX"},
    {m = 370, nombre = "LLAVE DEL NUCLEO"},
}

-- ------------------------------------------------------------------ PAISES
-- Cada pais tiene su mina: zonas, minerales, reliquias, enemigos y una cosa especial.
-- MEXICO es la mina de siempre (la de las partidas viejas). Los demas son mas hondos y pagan mas.
-- Las tablas ZONAS, MIN, RELIQUIAS y PUESTOS se rellenan con las del pais donde estas.
local PAISES
local MUNDO = {pais = 1}   -- el pais actual y lo que se necesita para viajar
do
    local function copia(t) local r = {}; for k, v in ipairs(t) do r[k] = v end; return r end
    local function z(nombre, tierra, roca, hueco, acento, estilo)
        return {nombre = nombre, tierra = tierra, roca = roca, hueco = hueco, acento = acento, estilo = estilo}
    end
    -- lo que tienen igual todos los paises (proporciones de la mina de MEXICO: 400 m)
    local HASTA = {70, 150, 240, 340}
    local VAL = {10, 25, 50, 100, 220, 450, 900, 2000}
    local MIN_BASE = {}
    for k, mi in ipairs(MIN) do MIN_BASE[k] = mi end
    local REL_M = {22, 50, 85, 120, 160, 200, 240, 285, 325, 370}
    local function redondo(n) if n >= 1000 then return math.floor(n / 50 + 0.5) * 50 end return math.max(5, math.floor(n / 5 + 0.5) * 5) end
    local function pais(d, num)
        local esc = d.fondo / 400
        d.num = num
        d.esc = esc
        for k, zz in ipairs(d.zonas) do zz.hasta = HASTA[k] and math.floor(HASTA[k] * esc) or 9999 end
        local m = {}
        --[[ antes: con 8 paises
        for k, mn in ipairs(d.minerales) do
            local b = MIN_BASE[k]
            m[k] = {nombre = mn[1], col = mn[2], val = redondo(VAL[k] * d.paga),
                desde = math.max(2, math.floor(b.desde * esc)), hasta = math.floor(b.hasta * esc), peso = b.peso,
                nec = math.min(6, b.nec + ((k >= 5) and math.floor((num - 1) / 3) or 0))}
        end
        ]]
        -- 12 paises (pedido de Maximo): el mineral de hasta el fondo (el 8) vale MAS en los paises lejanos
        -- (MEXICO igual; ANTARTIDA el que mas). La dureza sube igual que antes con 8 paises.
        for k, mn in ipairs(d.minerales) do
            local b = MIN_BASE[k]
            local fondoExtra = (k == 8) and (1 + 0.25 * (num - 1)) or ((k == 7) and (1 + 0.1 * (num - 1)) or 1)
            m[k] = {nombre = mn[1], col = mn[2], val = redondo(VAL[k] * d.paga * fondoExtra),
                desde = math.max(2, math.floor(b.desde * esc)), hasta = math.floor(b.hasta * esc), peso = b.peso,
                -- (pedido de Maximo) entre mas caro el boleto, mas duros: desde el mineral 3 piden mejor taladro
                -- nec = math.min(6, b.nec + ((k >= 3) and math.floor((num - 1) / 3) or 0))}   (antes)
                -- MAXILANDIA: es como volver a empezar, pero cada mineral pide 6 niveles mas de taladro (hasta el 12)
                -- (EL ESPACIO: igual que MAXILANDIA)
                nec = (d.secreto or d.dificil or d.espacio) and math.min(12, b.nec + 6 + ((k >= 5) and 1 or 0)) or math.min(6, b.nec + ((k >= 3) and math.floor((num - 1) / 3) or 0))}
        end
        d.min = m
        local rel = {}
        for k, nombre in ipairs(d.rel) do rel[k] = {m = math.floor(REL_M[k] * esc), nombre = nombre} end
        d.reliquias = rel
        d.puestos = {math.floor(75 * esc), math.floor(155 * esc), math.floor(245 * esc), math.floor(345 * esc)}
        d.meta = d.zonas[4].hasta   -- llegar a la zona 5 (el nucleo) desbloquea el siguiente pais
        return d
    end
    -- 12 PAISES (pedido de Maximo): 4 nuevos (PERU, CHINA, SUDAFRICA y RUSIA) y boletos mucho mas caros.
    -- antes los boletos eran: EGIPTO 6000, BRASIL 16000, CANADA 35000, JAPON 60000, AUSTRALIA 100000,
    -- ISLANDIA 160000 y ANTARTIDA 250000 (y la ANTARTIDA pagaba 6.5).
    -- "sem" es el numero de siempre de cada pais: con el se guardan la partida, las minas y la semilla
    -- (los 8 de antes conservan su numero; asi las partidas viejas siguen igualitas).
    PAISES = {
        -- 1) MEXICO: la mina de siempre (no cambia nada)
        {id = "mexico", nombre = "MEXICO", fondo = 400, paga = 1, boleto = 0, lon = -102, lat = 23, sem = 1,
         zonas = copia(ZONAS), min = copia(MIN), reliquias = copia(RELIQUIAS), puestos = {75, 155, 245, 345},
         tesoro = {"EL CORAZON", "DE LA TIERRA"}, desc = {"LA MINA DE SIEMPRE", "5 ZONAS HASTA EL NUCLEO"},
         enemigos = {piso = {{"bicho", 1}}, aire = {{"murcielago", 1}}, lava = true, fantasmas = 16},
         lava = {desde = 245, n = 45}, pasto = {{0.3, 0.75, 0.3}, {0.45, 0.9, 0.35}, {0.2, 0.55, 0.22}}},
        -- 2) EGIPTO: arena que se cae, tumbas con tesoros
        pais({id = "egipto", nombre = "EGIPTO", fondo = 450, paga = 1.4, boleto = 10000, lon = 30, lat = 27, sem = 2,
         zonas = {z("DUNAS", {0.86, 0.68, 0.38}, {0.76, 0.6, 0.4}, {0.3, 0.2, 0.1}, {1, 0.9, 0.6}, 1),
                  z("ARENISCA", {0.8, 0.52, 0.3}, {0.72, 0.5, 0.34}, {0.25, 0.14, 0.08}, {0.95, 0.75, 0.45}, 2),
                  z("TUMBAS PERDIDAS", {0.5, 0.38, 0.25}, {0.55, 0.45, 0.32}, {0.12, 0.08, 0.05}, {1, 0.8, 0.2}, 3),
                  z("MAGMA", {0.5, 0.22, 0.12}, {0.38, 0.22, 0.16}, {0.16, 0.05, 0.03}, {1, 0.5, 0.1}, 4),
                  z("NUCLEO DORADO", {0.35, 0.28, 0.12}, {0.32, 0.28, 0.18}, {0.08, 0.06, 0.02}, {1, 0.85, 0.2}, 5)},
         minerales = {{"COBRE", {0.9, 0.5, 0.25}}, {"TURQUESA", {0.25, 0.85, 0.8}}, {"PLATA", {0.92, 0.97, 1}}, {"ORO", {1, 0.85, 0.15}},
                      {"LAPISLAZULI", {0.25, 0.4, 1}}, {"CORNALINA", {0.95, 0.35, 0.15}}, {"DIAMANTE", {0.6, 0.97, 1}}, {"PIEDRA DEL SOL", {1, 0.7, 0.1}}},
         rel = {"PAPIRO", "ESCARABAJO DE ORO", "VASIJA PINTADA", "MASCARA DORADA", "ESTATUA DE GATO",
                "AMULETO DEL NILO", "SARCOFAGO MINI", "CETRO DEL REY", "OJO DE PIEDRA", "CORONA DEL NILO"},
         tesoro = {"EL TESORO", "DEL FARAON"}, desc = {"ARENA QUE SE CAE SI CAVAS ABAJO", "TUMBAS CON VASIJAS DE TESORO"},
         enemigos = {piso = {{"escarabajo", 1}, {"momia", 3}}, aire = {{"murcielago", 2}}, lava = true, fantasmas = 16},
         lava = {desde = 0.62, n = 45}, arena = {0.93, 0.78, 0.48}, mec = {arena = true, tumbas = true},
         pasto = {{0.93, 0.8, 0.5}, {1, 0.9, 0.62}, {0.8, 0.62, 0.36}}}, 2),
        -- 3) BRASIL: selva, lodo y agua que corre
        pais({id = "brasil", nombre = "BRASIL", fondo = 500, paga = 1.9, boleto = 25000, lon = -52, lat = -10, sem = 3,
         zonas = {z("SELVA", {0.42, 0.3, 0.16}, {0.42, 0.45, 0.36}, {0.12, 0.1, 0.05}, {0.3, 0.8, 0.3}, 1),
                  z("LODO", {0.38, 0.28, 0.2}, {0.4, 0.38, 0.32}, {0.12, 0.09, 0.07}, {0.55, 0.7, 0.35}, 2),
                  z("RIO SUBTERRANEO", {0.25, 0.32, 0.35}, {0.3, 0.38, 0.42}, {0.04, 0.1, 0.14}, {0.3, 0.8, 1}, 3),
                  z("MAGMA", {0.45, 0.22, 0.12}, {0.33, 0.24, 0.2}, {0.15, 0.05, 0.03}, {1, 0.55, 0.15}, 4),
                  z("NUCLEO VERDE", {0.15, 0.28, 0.2}, {0.2, 0.3, 0.25}, {0.02, 0.07, 0.04}, {0.3, 1, 0.5}, 5)},
         minerales = {{"HIERRO", {0.78, 0.78, 0.85}}, {"CUARZO", {1, 0.85, 0.9}}, {"PLATA", {0.92, 0.97, 1}}, {"ORO", {1, 0.85, 0.15}},
                      {"TOPACIO", {1, 0.65, 0.2}}, {"AMATISTA", {0.7, 0.35, 1}}, {"ESMERALDA", {0.2, 0.95, 0.4}}, {"DIAMANTE AZUL", {0.35, 0.6, 1}}},
         rel = {"PLUMA DE GUACAMAYO", "TAMBOR ANTIGUO", "FOSIL DE TORTUGA", "MASCARA DE MADERA", "COLLAR DE SEMILLAS",
                "HUEVO DE DINO", "ESTATUA DE JAGUAR", "COFRE PIRATA", "MAPA DEL RIO", "CORONA DE LA SELVA"},
         tesoro = {"EL CORAZON", "DE LA SELVA"}, desc = {"AGUA QUE CORRE: PUEDES NADAR", "LODO QUE TE HACE IR LENTO"},
         enemigos = {piso = {{"rana", 1}, {"serpiente", 2}}, aire = {{"murcielago", 2}}, lava = true, fantasmas = 16},
         lava = {desde = 0.62, n = 40}, mec = {agua = true},
         pasto = {{0.15, 0.6, 0.2}, {0.3, 0.8, 0.25}, {0.1, 0.4, 0.15}}}, 3),
        -- 4) PERU (nuevo): montanas, temblores y minas de oro antiguas
        pais({id = "peru", nombre = "PERU", fondo = 525, paga = 2.2, boleto = 40000, lon = -76, lat = -10, sem = 9,
         zonas = {z("MONTANA", {0.55, 0.42, 0.3}, {0.5, 0.47, 0.44}, {0.16, 0.12, 0.09}, {0.6, 0.85, 0.4}, 1),
                  z("PIEDRA INCA", {0.6, 0.5, 0.38}, {0.62, 0.56, 0.48}, {0.18, 0.14, 0.1}, {1, 0.85, 0.4}, 2),
                  z("MINA DE ORO", {0.42, 0.33, 0.2}, {0.48, 0.4, 0.28}, {0.1, 0.07, 0.03}, {1, 0.85, 0.2}, 3),
                  z("MAGMA", {0.48, 0.2, 0.12}, {0.37, 0.22, 0.17}, {0.16, 0.05, 0.03}, {1, 0.5, 0.15}, 4),
                  z("NUCLEO DEL SOL", {0.45, 0.32, 0.08}, {0.4, 0.3, 0.12}, {0.12, 0.08, 0.02}, {1, 0.75, 0.1}, 5)},
         minerales = {{"COBRE", {0.9, 0.5, 0.25}}, {"ESTANO", {0.75, 0.78, 0.8}}, {"PLATA", {0.92, 0.97, 1}}, {"ORO", {1, 0.85, 0.15}},
                      {"CRISOCOLA", {0.2, 0.75, 0.85}}, {"RODOCROSITA", {1, 0.45, 0.6}}, {"ESMERALDA", {0.2, 0.95, 0.4}}, {"ORO DEL SOL", {1, 0.65, 0.05}}},
         rel = {"QUIPU DE NUDOS", "VASIJA INCA", "LLAMA DE PLATA", "FLAUTA ANTIGUA", "MASCARA DE ORO",
                "TUMI DORADO", "MOMIA MINI", "PIEDRA DE 12 LADOS", "MAPA DE NAZCA", "CORONA DEL INCA"},
         tesoro = {"EL SOL", "DE ORO INCA"}, desc = {"TEMBLORES: SE CAEN ROCAS SUELTAS", "MINAS DE ORO MUY ANTIGUAS"},
         enemigos = {piso = {{"escorpion", 1}, {"serpiente", 2}}, aire = {{"murcielago", 2}}, lava = true, fantasmas = 16},
         lava = {desde = 0.62, n = 40}, mec = {temblor = true},
         pasto = {{0.45, 0.65, 0.3}, {0.6, 0.78, 0.4}, {0.32, 0.48, 0.22}}}, 4),
        -- 5) CANADA: nieve y hielo que resbala
        pais({id = "canada", nombre = "CANADA", fondo = 550, paga = 2.5, boleto = 60000, lon = -100, lat = 58, sem = 4,
         zonas = {z("NIEVE", {0.8, 0.85, 0.92}, {0.55, 0.58, 0.62}, {0.18, 0.2, 0.26}, {0.95, 0.98, 1}, 1),
                  z("PERMAFROST", {0.45, 0.42, 0.42}, {0.5, 0.52, 0.56}, {0.12, 0.13, 0.17}, {0.75, 0.9, 1}, 2),
                  z("CUEVA DE HIELO", {0.45, 0.6, 0.75}, {0.5, 0.65, 0.8}, {0.06, 0.12, 0.2}, {0.8, 0.95, 1}, 3),
                  z("ROCA PROFUNDA", {0.35, 0.33, 0.38}, {0.3, 0.3, 0.36}, {0.08, 0.08, 0.12}, {0.6, 0.5, 1}, 4),
                  z("NUCLEO HELADO", {0.2, 0.3, 0.45}, {0.25, 0.32, 0.45}, {0.03, 0.05, 0.12}, {0.5, 0.9, 1}, 5)},
         minerales = {{"COBRE", {0.9, 0.5, 0.25}}, {"NIQUEL", {0.7, 0.75, 0.62}}, {"PLATA", {0.92, 0.97, 1}}, {"ORO", {1, 0.85, 0.15}},
                      {"AMMOLITA", {0.4, 1, 0.6}}, {"ZAFIRO", {0.2, 0.4, 1}}, {"DIAMANTE", {0.6, 0.97, 1}}, {"ESTRELLA POLAR", {0.9, 0.97, 1}}},
         rel = {"HOJA DE ARCE DE ORO", "MAMUT CONGELADO", "TOTEM MINI", "CANOA ANTIGUA", "COLMILLO DE MORSA",
                "BRUJULA VIEJA", "PICO DE MINERO", "PEPITA DEL NORTE", "HUEVO DE HIELO", "AURORA EN FRASCO"},
         tesoro = {"EL CORAZON", "DE HIELO"}, desc = {"HIELO QUE RESBALA: FRENA ANTES", "OSOS QUE TE PERSIGUEN"},
         enemigos = {piso = {{"bicho", 1}, {"oso", 2}}, aire = {{"murcielago", 2}}, lava = true, fantasmas = 18},
         lava = {desde = 0.85, n = 25}, mec = {hielo = true},
         pasto = {{0.92, 0.95, 1}, {1, 1, 1}, {0.75, 0.82, 0.92}}}, 5),
        -- 6) JAPON: terremotos que tiran rocas sueltas
        pais({id = "japon", nombre = "JAPON", fondo = 600, paga = 3.2, boleto = 100000, lon = 138, lat = 37, sem = 5,
         zonas = {z("BAMBU", {0.45, 0.33, 0.2}, {0.5, 0.48, 0.45}, {0.15, 0.1, 0.07}, {0.5, 0.8, 0.3}, 1),
                  z("ROCA VOLCANICA", {0.35, 0.3, 0.3}, {0.33, 0.3, 0.32}, {0.1, 0.08, 0.08}, {0.75, 0.4, 0.35}, 2),
                  z("CUEVA DE JADE", {0.22, 0.38, 0.3}, {0.28, 0.45, 0.38}, {0.04, 0.12, 0.08}, {0.4, 1, 0.7}, 3),
                  z("MAGMA", {0.45, 0.2, 0.18}, {0.35, 0.2, 0.22}, {0.16, 0.04, 0.05}, {1, 0.4, 0.2}, 4),
                  z("NUCLEO DEL DRAGON", {0.35, 0.12, 0.2}, {0.3, 0.15, 0.25}, {0.08, 0.02, 0.06}, {1, 0.4, 0.7}, 5)},
         minerales = {{"COBRE", {0.9, 0.5, 0.25}}, {"PLATA", {0.92, 0.97, 1}}, {"PERLA", {1, 0.9, 0.95}}, {"ORO", {1, 0.85, 0.15}},
                      {"JADE", {0.3, 0.85, 0.5}}, {"RUBI", {1, 0.15, 0.3}}, {"ZAFIRO", {0.2, 0.4, 1}}, {"CRISTAL DRAGON", {1, 0.4, 0.8}}},
         rel = {"ABANICO DE PAPEL", "FAROL DE PIEDRA", "TETERA ANTIGUA", "CAMPANA DE BRONCE", "MUNECO DARUMA",
                "ESPEJO SAGRADO", "PERGAMINO", "ORIGAMI DE ORO", "MASCARA DE ZORRO", "ESCAMA DE DRAGON"},
         tesoro = {"LA PERLA", "DEL DRAGON"}, desc = {"TERREMOTOS: SE CAEN ROCAS SUELTAS", "LAS ROCAS SUELTAS SE CAVAN ARRIBA"},
         enemigos = {piso = {{"cangrejo", 1}}, aire = {{"murcielago", 1}, {"dragon", 3}}, lava = true, fantasmas = 18},
         lava = {desde = 0.62, n = 45}, mec = {temblor = true},
         pasto = {{0.35, 0.7, 0.3}, {0.55, 0.85, 0.4}, {0.22, 0.5, 0.2}}}, 6),
        -- 7) CHINA (nuevo): rios bajo tierra y cuevas de jade
        pais({id = "china", nombre = "CHINA", fondo = 625, paga = 3.6, boleto = 150000, lon = 104, lat = 35, sem = 10,
         zonas = {z("ARROZALES", {0.4, 0.33, 0.22}, {0.45, 0.45, 0.4}, {0.12, 0.1, 0.07}, {0.45, 0.85, 0.35}, 1),
                  z("PIEDRA CALIZA", {0.6, 0.58, 0.52}, {0.55, 0.55, 0.52}, {0.16, 0.15, 0.13}, {0.85, 0.85, 0.75}, 2),
                  z("RIO ESCONDIDO", {0.25, 0.35, 0.32}, {0.3, 0.4, 0.38}, {0.04, 0.1, 0.1}, {0.35, 0.9, 0.8}, 3),
                  z("MAGMA", {0.48, 0.18, 0.14}, {0.38, 0.2, 0.2}, {0.16, 0.04, 0.04}, {1, 0.4, 0.15}, 4),
                  z("NUCLEO IMPERIAL", {0.4, 0.1, 0.1}, {0.38, 0.14, 0.12}, {0.1, 0.02, 0.02}, {1, 0.8, 0.2}, 5)},
         minerales = {{"CARBON", {0.3, 0.3, 0.32}}, {"COBRE", {0.9, 0.5, 0.25}}, {"PLATA", {0.92, 0.97, 1}}, {"ORO", {1, 0.85, 0.15}},
                      {"JADE", {0.3, 0.85, 0.5}}, {"CINABRIO", {0.95, 0.2, 0.2}}, {"PERLA NEGRA", {0.4, 0.35, 0.5}}, {"JADE IMPERIAL", {0.1, 1, 0.55}}},
         rel = {"DRAGON DE PAPEL", "FAROL ROJO", "MONEDA CON HOYO", "TAZA DE PORCELANA", "SOLDADO DE BARRO",
                "ABANICO DE SEDA", "CAMPANA ANTIGUA", "BRUJULA DE JADE", "SELLO DEL REY", "CORONA IMPERIAL"},
         tesoro = {"LA PERLA", "IMPERIAL"}, desc = {"RIOS BAJO TIERRA: PUEDES NADAR", "LODO QUE TE HACE IR LENTO"},
         enemigos = {piso = {{"cangrejo", 1}, {"serpiente", 2}}, aire = {{"murcielago", 1}, {"dragon", 3}}, lava = true, fantasmas = 18},
         lava = {desde = 0.62, n = 45}, mec = {agua = true},
         pasto = {{0.3, 0.68, 0.3}, {0.45, 0.82, 0.38}, {0.2, 0.48, 0.2}}}, 7),
        -- 8) AUSTRALIA: tierra roja, geodas de opalo
        pais({id = "australia", nombre = "AUSTRALIA", fondo = 650, paga = 4, boleto = 220000, lon = 134, lat = -25, sem = 6,
         zonas = {z("TIERRA ROJA", {0.75, 0.35, 0.18}, {0.65, 0.4, 0.3}, {0.22, 0.09, 0.05}, {0.95, 0.6, 0.3}, 1),
                  z("OCRE", {0.78, 0.55, 0.25}, {0.6, 0.45, 0.32}, {0.2, 0.12, 0.05}, {1, 0.8, 0.4}, 2),
                  z("CUEVA DE OPALO", {0.38, 0.3, 0.4}, {0.42, 0.36, 0.45}, {0.08, 0.06, 0.12}, {0.5, 1, 0.9}, 3),
                  z("MAGMA", {0.5, 0.2, 0.12}, {0.4, 0.2, 0.15}, {0.17, 0.05, 0.03}, {1, 0.5, 0.1}, 4),
                  z("NUCLEO ROJO", {0.35, 0.08, 0.08}, {0.3, 0.1, 0.12}, {0.1, 0.02, 0.02}, {1, 0.3, 0.3}, 5)},
         minerales = {{"HIERRO", {0.78, 0.78, 0.85}}, {"COBRE", {0.9, 0.5, 0.25}}, {"PLATA", {0.92, 0.97, 1}}, {"OPALO", {0.7, 0.95, 0.95}},
                      {"ORO", {1, 0.85, 0.15}}, {"OPALO NEGRO", {0.3, 0.5, 0.9}}, {"DIAMANTE ROSA", {1, 0.55, 0.75}}, {"ESTRELLA DEL SUR", {1, 1, 0.6}}},
         rel = {"BUMERAN ANTIGUO", "FOSIL DE CANGURO", "DIENTE DE TIBURON", "HUEVO DE EMU", "PINTURA RUPESTRE",
                "OPALO CON FOSIL", "CRANEO DE DINO", "PEPITA GIGANTE", "METEORITO ROJO", "PIEDRA DEL SUENO"},
         tesoro = {"EL OPALO", "GIGANTE"}, desc = {"GEODAS: ADENTRO TRAEN MINERALES", "ARANAS QUE BAJAN DEL TECHO"},
         enemigos = {piso = {{"escorpion", 1}}, aire = {{"murcielago", 2}}, techo = {{"arana", 2}}, lava = true, fantasmas = 18},
         lava = {desde = 0.62, n = 45}, arena = {0.88, 0.45, 0.22}, mec = {arena = true, geodas = true},
         pasto = {{0.85, 0.45, 0.2}, {0.95, 0.6, 0.3}, {0.65, 0.3, 0.15}}}, 8),
        -- 9) SUDAFRICA (nuevo): las minas de diamantes mas hondas, con geodas
        pais({id = "sudafrica", nombre = "SUDAFRICA", fondo = 675, paga = 4.5, boleto = 320000, lon = 25, lat = -29, sem = 11,
         zonas = {z("SABANA", {0.62, 0.48, 0.28}, {0.58, 0.5, 0.4}, {0.2, 0.14, 0.08}, {0.85, 0.75, 0.3}, 1),
                  z("ROCA AZUL", {0.35, 0.4, 0.5}, {0.4, 0.45, 0.55}, {0.08, 0.1, 0.15}, {0.5, 0.7, 1}, 2),
                  z("TUNEL DE DIAMANTES", {0.3, 0.32, 0.38}, {0.36, 0.38, 0.45}, {0.06, 0.06, 0.1}, {0.7, 0.97, 1}, 3),
                  z("MAGMA", {0.5, 0.2, 0.12}, {0.4, 0.22, 0.16}, {0.17, 0.05, 0.03}, {1, 0.5, 0.1}, 4),
                  z("NUCLEO BRILLANTE", {0.25, 0.3, 0.38}, {0.3, 0.35, 0.45}, {0.04, 0.06, 0.1}, {0.8, 1, 1}, 5)},
         minerales = {{"HIERRO", {0.78, 0.78, 0.85}}, {"MANGANESO", {0.6, 0.45, 0.55}}, {"PLATA", {0.92, 0.97, 1}}, {"ORO", {1, 0.85, 0.15}},
                      {"PLATINO", {0.85, 0.88, 0.92}}, {"TANZANITA", {0.45, 0.35, 1}}, {"DIAMANTE", {0.6, 0.97, 1}}, {"DIAMANTE ESTRELLA", {0.85, 1, 1}}},
         rel = {"HUELLA DE DINO", "COLLAR DE CUENTAS", "TAMBOR DE PIEL", "LANZA ANTIGUA", "CRANEO ANTIGUO",
                "RINOCERONTE DE ORO", "PEPITA GIGANTE", "LAMPARA DE MINERO", "DIAMANTE CRUDO", "CORONA DE LA SABANA"},
         tesoro = {"EL DIAMANTE", "MAS GRANDE"}, desc = {"GEODAS: ADENTRO TRAEN MINERALES", "ESCORPIONES Y ARANAS DEL TECHO"},
         enemigos = {piso = {{"escorpion", 1}, {"bicho", 2}}, aire = {{"murcielago", 2}}, techo = {{"arana", 2}}, lava = true, fantasmas = 18},
         lava = {desde = 0.62, n = 45}, mec = {geodas = true},
         pasto = {{0.75, 0.7, 0.3}, {0.85, 0.8, 0.4}, {0.55, 0.5, 0.2}}}, 9),
        -- 10) ISLANDIA: respiraderos de vapor, hielo y fuego
        pais({id = "islandia", nombre = "ISLANDIA", fondo = 700, paga = 5, boleto = 450000, lon = -19, lat = 65, sem = 7,
         zonas = {z("MUSGO", {0.35, 0.38, 0.25}, {0.3, 0.3, 0.32}, {0.1, 0.1, 0.08}, {0.5, 0.85, 0.4}, 1),
                  z("BASALTO", {0.25, 0.25, 0.28}, {0.24, 0.24, 0.28}, {0.06, 0.06, 0.08}, {0.5, 0.5, 0.6}, 2),
                  z("CUEVA DE HIELO", {0.45, 0.58, 0.7}, {0.5, 0.62, 0.78}, {0.05, 0.1, 0.18}, {0.8, 0.95, 1}, 3),
                  z("FUEGO Y HIELO", {0.4, 0.25, 0.3}, {0.3, 0.25, 0.35}, {0.12, 0.05, 0.08}, {1, 0.5, 0.2}, 4),
                  z("NUCLEO DE FUEGO", {0.45, 0.15, 0.08}, {0.35, 0.15, 0.1}, {0.14, 0.03, 0.02}, {1, 0.7, 0.2}, 5)},
         minerales = {{"AZUFRE", {1, 0.95, 0.3}}, {"OBSIDIANA", {0.45, 0.38, 0.6}}, {"PLATA", {0.92, 0.97, 1}}, {"ORO", {1, 0.85, 0.15}},
                      {"ESPATO", {0.85, 1, 0.95}}, {"ZAFIRO", {0.2, 0.4, 1}}, {"RUBI DE FUEGO", {1, 0.3, 0.1}}, {"CORAZON DE VOLCAN", {1, 0.55, 0.2}}},
         rel = {"CASCO VIKINGO", "RUNA DE PIEDRA", "BARCO MINI", "CUERNO ANTIGUO", "ESCUDO REDONDO",
                "HACHA DE HIELO", "MONEDA VIKINGA", "MAPA DE ISLAS", "HUEVO DE FUEGO", "CORONA DEL VOLCAN"},
         tesoro = {"EL CORAZON", "DEL VOLCAN"}, desc = {"VAPOR CALIENTE SALE DEL PISO", "HIELO ARRIBA Y MUCHA LAVA ABAJO"},
         enemigos = {piso = {{"bicho", 1}, {"troll", 2}}, aire = {{"murcielago", 1}}, lava = true, fantasmas = 18},
         lava = {desde = 0.4, n = 80}, mec = {vapor = true, hielo = true},
         pasto = {{0.35, 0.55, 0.3}, {0.5, 0.7, 0.4}, {0.22, 0.35, 0.2}}}, 10),
        -- 11) RUSIA (nuevo): Siberia helada y volcanes que echan vapor
        pais({id = "rusia", nombre = "RUSIA", fondo = 750, paga = 5.7, boleto = 650000, lon = 90, lat = 62, sem = 12,
         zonas = {z("TUNDRA", {0.7, 0.72, 0.75}, {0.5, 0.52, 0.55}, {0.16, 0.17, 0.2}, {0.85, 0.92, 1}, 1),
                  z("BOSQUE HELADO", {0.35, 0.38, 0.35}, {0.42, 0.45, 0.45}, {0.08, 0.1, 0.1}, {0.5, 0.8, 0.6}, 2),
                  z("CUEVA DE CRISTAL", {0.42, 0.5, 0.65}, {0.48, 0.55, 0.72}, {0.05, 0.08, 0.16}, {0.75, 0.9, 1}, 3),
                  z("VOLCAN DORMIDO", {0.42, 0.22, 0.2}, {0.35, 0.24, 0.26}, {0.14, 0.04, 0.04}, {1, 0.5, 0.2}, 4),
                  z("NUCLEO DEL NORTE", {0.3, 0.15, 0.35}, {0.32, 0.2, 0.4}, {0.07, 0.03, 0.1}, {0.85, 0.5, 1}, 5)},
         minerales = {{"NIQUEL", {0.7, 0.75, 0.62}}, {"COBRE", {0.9, 0.5, 0.25}}, {"PLATA", {0.92, 0.97, 1}}, {"ORO", {1, 0.85, 0.15}},
                      {"MALAQUITA", {0.15, 0.7, 0.45}}, {"ALEJANDRITA", {0.5, 0.25, 0.7}}, {"DIAMANTE", {0.6, 0.97, 1}}, {"HUEVO DE CRISTAL", {1, 0.8, 0.95}}},
         rel = {"MUNECA RUSA", "MAMUT BEBE", "GORRO DE PIEL", "SAMOVAR MINI", "COLMILLO DE MAMUT",
                "TREN DE JUGUETE", "HUEVO DE ORO", "CAMPANA GIGANTE", "COHETE ANTIGUO", "CORONA DEL ZAR"},
         tesoro = {"EL HUEVO", "DEL ZAR"}, desc = {"HIELO QUE RESBALA: FRENA ANTES", "VAPOR CALIENTE SALE DEL PISO"},
         enemigos = {piso = {{"oso", 1}, {"yeti", 3}}, aire = {{"murcielago", 2}}, lava = true, fantasmas = 20},
         lava = {desde = 0.62, n = 40}, mec = {hielo = true, vapor = true},
         pasto = {{0.85, 0.9, 0.95}, {0.95, 0.97, 1}, {0.65, 0.72, 0.8}}}, 11),
        -- 12) ANTARTIDA: la mas honda, avalanchas de hielo (y la que mas paga: antes 6.5, ahora 8)
        pais({id = "antartida", nombre = "ANTARTIDA", fondo = 800, paga = 8, boleto = 1000000, lon = 0, lat = -80, sem = 8,
         zonas = {z("NIEVE ETERNA", {0.86, 0.9, 0.96}, {0.62, 0.68, 0.75}, {0.2, 0.24, 0.32}, {1, 1, 1}, 1),
                  z("HIELO AZUL", {0.55, 0.72, 0.9}, {0.45, 0.6, 0.8}, {0.08, 0.14, 0.25}, {0.85, 0.95, 1}, 3),
                  z("GLACIAR HONDO", {0.35, 0.5, 0.7}, {0.3, 0.42, 0.62}, {0.04, 0.08, 0.18}, {0.6, 0.9, 1}, 2),
                  z("LAGO OCULTO", {0.2, 0.3, 0.4}, {0.25, 0.3, 0.4}, {0.03, 0.06, 0.1}, {0.4, 0.8, 1}, 4),
                  z("NUCLEO POLAR", {0.25, 0.15, 0.35}, {0.28, 0.2, 0.4}, {0.06, 0.02, 0.1}, {0.9, 0.5, 1}, 5)},
         minerales = {{"HIERRO", {0.78, 0.78, 0.85}}, {"PLATA", {0.92, 0.97, 1}}, {"ORO", {1, 0.85, 0.15}}, {"HIELO AZUL", {0.5, 0.8, 1}},
                      {"ZAFIRO", {0.2, 0.4, 1}}, {"DIAMANTE", {0.6, 0.97, 1}}, {"METEORITA", {0.75, 0.55, 0.4}}, {"CRISTAL ETERNO", {0.8, 0.6, 1}}},
         rel = {"PLUMA DE PINGUINO", "FOSIL DE PLANTA", "BANDERA VIEJA", "TRINEO MINI", "HUEVO DE HIELO",
                "BRUJULA POLAR", "CRISTAL ANTIGUO", "METEORITO DE MARTE", "LLAVE DE HIELO", "CORONA DEL POLO"},
         tesoro = {"EL CORAZON", "DEL POLO SUR"}, desc = {"LA MINA MAS HONDA DEL MUNDO", "HIELO QUE RESBALA Y AVALANCHAS"},
         enemigos = {piso = {{"pinguino", 1}, {"yeti", 3}}, aire = {{"murcielago", 2}}, lava = true, fantasmas = 24},
         lava = {desde = 0.85, n = 30}, mec = {hielo = true, temblor = true, avalancha = true},
         pasto = {{0.92, 0.95, 1}, {1, 1, 1}, {0.75, 0.82, 0.92}}}, 12),
        -- 13) MAXILANDIA: el PAIS SECRETO (pedido de Maximo). Una isla escondida en el oceano.
        -- Solo se abre con la PUNTA MAXI, TODAS las mejoras al maximo y despues de cruzar la ZONA MAXI.
        pais({id = "secreto", nombre = "MAXILANDIA", fondo = 850, paga = 12, boleto = 5000000, lon = -135, lat = -35, sem = 13, secreto = true,
         zonas = {z("ARENA DORADA", {0.85, 0.7, 0.3}, {0.7, 0.55, 0.25}, {0.3, 0.2, 0.06}, {1, 0.9, 0.4}, 1),
                  z("SELVA MAXI", {0.25, 0.4, 0.2}, {0.35, 0.3, 0.18}, {0.08, 0.12, 0.05}, {0.5, 1, 0.4}, 2),
                  z("CUEVA DE ORO", {0.55, 0.42, 0.12}, {0.6, 0.48, 0.15}, {0.16, 0.1, 0.02}, {1, 0.85, 0.2}, 3),
                  z("RIO DE LAVA", {0.5, 0.18, 0.1}, {0.42, 0.2, 0.14}, {0.17, 0.04, 0.02}, {1, 0.45, 0.1}, 4),
                  z("NUCLEO MAXI", {0.35, 0.2, 0.4}, {0.4, 0.28, 0.12}, {0.08, 0.04, 0.1}, {1, 0.8, 0.3}, 5)},
         minerales = {{"BRONCE", {0.8, 0.5, 0.25}}, {"PLATA", {0.92, 0.97, 1}}, {"ORO", {1, 0.85, 0.15}}, {"PLATINO", {0.85, 0.88, 0.92}},
                      {"ESMERALDA", {0.2, 0.9, 0.4}}, {"RUBI", {1, 0.2, 0.3}}, {"DIAMANTE", {0.6, 0.97, 1}}, {"MAXITA REAL", {1, 0.75, 0.1}}},
         rel = {"CONCHA DE ORO", "MAPA DEL TESORO", "BRUJULA SECRETA", "CALAVERA DE ORO", "COFRE PIRATA",
                "ESTATUA DE MAXI", "LLAVE SECRETA", "ROBOT ANTIGUO", "TALADRO DE ORO", "CORONA DE MAXILANDIA"},
         tesoro = {"EL TESORO", "SECRETO DE MAXI"}, desc = {"EL PAIS SECRETO: PAGA MUCHISIMO", "TEMBLORES, VAPOR Y MUCHOS ENEMIGOS"},
         enemigos = {piso = {{"escorpion", 1}, {"troll", 2}}, aire = {{"murcielago", 1}, {"dragon", 2}}, techo = {{"arana", 2}}, lava = true, fantasmas = 28},
         lava = {desde = 0.5, n = 70}, mec = {temblor = true, vapor = true},
         pasto = {{0.95, 0.8, 0.3}, {1, 0.9, 0.45}, {0.7, 0.55, 0.2}}}, 13),
        -- 14) MINA DIFICIL (pedido de Maximo): se abre al TERMINAR MAXILANDIA (cruzar todo su planeta).
        -- Como MAXILANDIA (la punta no da fuerza, minerales hasta taladro 12) pero con mas lava, temblores,
        -- avalanchas, hielo y muchisimos enemigos. Es la que mas paga.
        pais({id = "dificil", nombre = "MINA DIFICIL", fondo = 900, paga = 16, boleto = 10000000, lon = 165, lat = 5, sem = 14, dificil = true,
         zonas = {z("TIERRA MALDITA", {0.35, 0.15, 0.12}, {0.3, 0.2, 0.2}, {0.12, 0.04, 0.04}, {1, 0.3, 0.2}, 1),
                  z("HUESOS", {0.55, 0.5, 0.42}, {0.4, 0.36, 0.32}, {0.12, 0.1, 0.08}, {0.9, 0.85, 0.7}, 2),
                  z("CUEVA DE SANGRE", {0.45, 0.08, 0.1}, {0.5, 0.12, 0.15}, {0.15, 0.02, 0.03}, {1, 0.2, 0.3}, 3),
                  z("INFIERNO", {0.55, 0.15, 0.05}, {0.45, 0.18, 0.08}, {0.2, 0.03, 0.01}, {1, 0.55, 0.1}, 4),
                  z("NUCLEO OSCURO", {0.12, 0.06, 0.15}, {0.18, 0.1, 0.22}, {0.03, 0.01, 0.05}, {0.7, 0.2, 1}, 5)},
         minerales = {{"HIERRO NEGRO", {0.45, 0.45, 0.5}}, {"PLATA", {0.92, 0.97, 1}}, {"ORO", {1, 0.85, 0.15}}, {"OBSIDIANA", {0.45, 0.38, 0.6}},
                      {"RUBI", {1, 0.2, 0.3}}, {"GRANATE", {0.7, 0.05, 0.2}}, {"DIAMANTE NEGRO", {0.5, 0.45, 0.6}}, {"CORAZON OSCURO", {0.9, 0.1, 0.4}}},
         rel = {"CALAVERA", "HUESO GIGANTE", "CADENA ROTA", "ESPADA VIEJA", "CASCO DE HIERRO",
                "OJO DE PIEDRA", "VELA NEGRA", "CAMPANA ROTA", "LLAVE OSCURA", "CORONA DIFICIL"},
         tesoro = {"EL CORAZON", "OSCURO"}, desc = {"EL MODO DIFICIL: PAGA MAS QUE TODO", "LAVA, TEMBLORES Y MILES DE ENEMIGOS"},
         enemigos = {piso = {{"escorpion", 1}, {"troll", 1}, {"yeti", 2}}, aire = {{"murcielago", 1}, {"dragon", 1}}, techo = {{"arana", 1}}, lava = true, fantasmas = 36},
         lava = {desde = 0.3, n = 120}, mec = {temblor = true, vapor = true, avalancha = true, hielo = true},
         pasto = {{0.4, 0.15, 0.12}, {0.5, 0.2, 0.15}, {0.25, 0.08, 0.06}}}, 14),
        -- 15) CUEVA CORAZON (pedido de Maximo): lugar secreto que se abre con los corazones de los 14 paises.
        -- Llena de corazones (vasijas con monedas) y cofres, y abajo vive el REY CORAZON (un jefe gigante).
        pais({id = "cueva", nombre = "CUEVA CORAZON", fondo = 600, paga = 20, boleto = 0, lon = 0, lat = 0, sem = 15, cueva = true,
         zonas = {z("PETALOS", {0.85, 0.55, 0.65}, {0.7, 0.45, 0.55}, {0.3, 0.12, 0.18}, {1, 0.75, 0.85}, 1),
                  z("CUEVA ROSA", {0.7, 0.35, 0.5}, {0.6, 0.3, 0.45}, {0.22, 0.08, 0.15}, {1, 0.5, 0.7}, 2),
                  z("CRISTAL ROJO", {0.55, 0.15, 0.25}, {0.6, 0.2, 0.3}, {0.16, 0.03, 0.06}, {1, 0.3, 0.45}, 3),
                  z("SALON DEL REY", {0.45, 0.1, 0.2}, {0.5, 0.15, 0.25}, {0.14, 0.02, 0.05}, {1, 0.8, 0.3}, 4),
                  z("GRAN CORAZON", {0.6, 0.05, 0.15}, {0.5, 0.1, 0.2}, {0.2, 0.01, 0.04}, {1, 0.4, 0.6}, 5)},
         minerales = {{"CUARZO ROSA", {1, 0.7, 0.8}}, {"PLATA", {0.92, 0.97, 1}}, {"ORO", {1, 0.85, 0.15}}, {"RODOCROSITA", {0.95, 0.45, 0.6}},
                      {"RUBI", {1, 0.2, 0.3}}, {"GRANATE", {0.7, 0.05, 0.2}}, {"DIAMANTE ROSA", {1, 0.75, 0.9}}, {"CORAZON ETERNO", {1, 0.25, 0.5}}},
         rel = {"CARTA DE AMOR", "OSITO DE PELUCHE", "CAJITA MUSICAL", "LLAVE DE CORAZON", "ROSA DE CRISTAL",
                "ANILLO DE RUBI", "CORONA ROSA", "ESPEJO MAGICO", "CETRO DEL REY", "CORONA DEL REY CORAZON"},
         tesoro = {"EL GRAN CORAZON", "DEL PLANETA"}, desc = {"LLENA DE CORAZONES Y TESOROS", "CUIDADO: EL REY CORAZON"},
         enemigos = {piso = {{"bicho", 1}, {"troll", 2}}, aire = {{"murcielago", 1}, {"dragon", 3}}, lava = true, fantasmas = 18},
         lava = {desde = 0.65, n = 25}, mec = {tesoros = true, rey = true},
         pasto = {{1, 0.6, 0.75}, {1, 0.75, 0.85}, {0.8, 0.4, 0.55}}}, 15),
    }
    -- EL ESPACIO (idea de Maximo y su papa): con un COHETE (que se arma con materiales) viajas a la LUNA,
    -- a 7 planetas y al CENTRO DE LA GALAXIA, donde vive el jefe final: el AGUJERO NEGRO.
    -- Cada planeta tiene 2 regiones (como los paises de la Tierra), minas el DOBLE de anchas, su propia
    -- gravedad y pide SU herramienta para minar. Cada uno es mas hondo, paga mas y tiene mas enemigos.
    do
        local GRIS, ORO, PLATA, DIAM = {0.78, 0.78, 0.85}, {1, 0.85, 0.15}, {0.92, 0.97, 1}, {0.6, 0.97, 1}
        local CUERPOS = {
            {"LUNA", {"MAR TRANQUILO", "LADO OSCURO"}, {0.6, 0.6, 0.63}, {0.8, 0.9, 1}, 0.5,
             {"POLVO LUNAR", "CRATERES", "ROCA GRIS", "CUEVA DE HIELO", "NUCLEO LUNAR"},
             {{"POLVO DE ESTRELLA", {0.9, 0.9, 0.75}}, {"BASALTO", {0.45, 0.45, 0.5}}, {"PLATA", PLATA}, {"HELIO", {0.7, 0.9, 1}},
              {"ORO", ORO}, {"CUARZO LUNAR", {0.85, 0.85, 1}}, {"DIAMANTE", DIAM}, {"CRISTAL LUNAR", {0.75, 0.85, 1}}},
             {"BANDERA LUNAR", "HUELLA DE BOTA", "SONDA VIEJA", "ROCA QUE BRILLA", "CASCO ESPACIAL", "ANTENA ROTA", "PANEL SOLAR", "LLAVE LUNAR", "CAPSULA PERDIDA", "CORONA DE LA LUNA"},
             {piso = {{"alien", 1}, {"escarabajo", 1}, {"troll", 3}}, aire = {{"ovni", 2}, {"sombra", 4}}},
             {temblor = true}, {temblor = true, hielo = true},
             {"POCA GRAVEDAD: SALTAS ALTISIMO", "ALIENS Y TEMBLORES DE LUNA"}, {"EL LADO QUE NUNCA VE AL SOL", "HIELO QUE RESBALA Y OVNIS"}},
            {"MERCURIO", {"LADO DEL SOL", "CRATER GIGANTE"}, {0.55, 0.45, 0.38}, {1, 0.6, 0.2}, 0.6,
             {"ROCA QUEMADA", "CRATERES", "HIERRO CALIENTE", "CUEVA DE FUEGO", "NUCLEO DE HIERRO"},
             {{"HIERRO", GRIS}, {"COBRE", {0.85, 0.5, 0.3}}, {"ORO", ORO}, {"AZUFRE", {0.95, 0.9, 0.3}},
              {"TOPACIO", {1, 0.7, 0.3}}, {"RUBI", {1, 0.2, 0.3}}, {"DIAMANTE", DIAM}, {"PIEDRA SOLAR", {1, 0.55, 0.1}}},
             {"ESPEJO SOLAR", "ROCA DERRETIDA", "TORNILLO DE SONDA", "LENTES DE SOL", "CHISPA ETERNA", "ESCUDO TERMICO", "BRUJULA SOLAR", "LLAVE DE FUEGO", "CORAZON DE HIERRO", "CORONA DE MERCURIO"},
             {piso = {{"alien", 1}, {"escorpion", 1}, {"titan", 4}}, aire = {{"dragon", 1}, {"ovni", 2}}},
             {vapor = true}, {vapor = true, temblor = true},
             {"EL MAS CERCA DEL SOL", "VAPOR CALIENTE Y MUCHA LAVA"}, {"UN CRATER ENORME Y HONDO", "TEMBLORES Y VAPOR CALIENTE"}},
            {"VENUS", {"NUBES ACIDAS", "VOLCANES"}, {0.75, 0.6, 0.3}, {1, 0.9, 0.3}, 0.9,
             {"NUBE AMARILLA", "ROCA ACIDA", "VOLCANES", "RIO DE LAVA", "NUCLEO DE VENUS"},
             {{"AZUFRE", {0.95, 0.9, 0.3}}, {"COBRE", {0.85, 0.5, 0.3}}, {"ORO", ORO}, {"AMBAR", {1, 0.65, 0.15}},
              {"CITRINO", {1, 0.85, 0.3}}, {"ESMERALDA", {0.2, 0.9, 0.4}}, {"DIAMANTE", DIAM}, {"PERLA DE VENUS", {1, 0.95, 0.7}}},
             {"NUBE EN FRASCO", "ROCA VOLCANICA", "ROBOT DERRETIDO", "FLOR DE AZUFRE", "PLUMA DORADA", "ESPEJO DE VENUS", "CAMPANA DE LAVA", "LLAVE AMARILLA", "TRONO DE AMBAR", "CORONA DE VENUS"},
             {piso = {{"alien", 1}, {"serpiente", 1}, {"titan", 3}}, aire = {{"dragon", 1}, {"ovni", 2}, {"rayo", 4}}},
             {vapor = true}, {vapor = true, temblor = true},
             {"EL PLANETA MAS CALIENTE", "NUBES DE ACIDO Y VAPOR"}, {"VOLCANES POR TODOS LADOS", "LAVA, TEMBLORES Y DRAGONES"}},
            {"MARTE", {"DESIERTO ROJO", "MONTE GIGANTE"}, {0.7, 0.3, 0.18}, {1, 0.45, 0.25}, 0.4,
             {"ARENA ROJA", "CANONES", "ROCA OXIDADA", "HIELO ESCONDIDO", "NUCLEO ROJO"},
             {{"OXIDO", {0.7, 0.3, 0.15}}, {"HIERRO ROJO", {0.8, 0.35, 0.3}}, {"ORO", ORO}, {"JASPE", {0.85, 0.3, 0.25}},
              {"RUBI", {1, 0.2, 0.3}}, {"GRANATE", {0.7, 0.05, 0.2}}, {"DIAMANTE", DIAM}, {"ROCA MARCIANA", {1, 0.4, 0.2}}},
             {"RUEDA DE ROVER", "PIEDRA ROJA", "CASCO MARCIANO", "HUEVO ALIEN", "MAPA DE MARTE", "ANTENA ALIEN", "ROBOT EXPLORADOR", "LLAVE ROJA", "NAVE CHIQUITA", "CORONA DE MARTE"},
             {piso = {{"alien", 1}, {"escorpion", 1}, {"troll", 2}, {"titan", 3}}, aire = {{"ovni", 1}, {"rayo", 3}}},
             {temblor = true}, {temblor = true, avalancha = true},
             {"EL PLANETA ROJO: MUCHOS ALIENS", "POCA GRAVEDAD Y TEMBLORES"}, {"LA MONTANA MAS GRANDE", "AVALANCHAS Y TEMBLORES"}},
            {"JUPITER", {"GRAN MANCHA", "TORMENTAS"}, {0.75, 0.55, 0.4}, {1, 0.7, 0.45}, 1.4,
             {"NUBES DE COLORES", "GRAN MANCHA ROJA", "TORMENTA", "HIDROGENO", "NUCLEO GIGANTE"},
             {{"HIELO", {0.85, 0.95, 1}}, {"COBRE", {0.85, 0.5, 0.3}}, {"ORO", ORO}, {"AMATISTA", {0.7, 0.4, 0.9}},
              {"ZAFIRO", {0.2, 0.4, 1}}, {"OPALO", {0.9, 0.8, 1}}, {"DIAMANTE", DIAM}, {"TORMENTITA", {1, 0.5, 0.3}}},
             {"RAYO EN FRASCO", "NUBE DE COLORES", "SONDA GIGANTE", "LUNA CHIQUITA", "VIENTO ATRAPADO", "OJO DE TORMENTA", "ESCUDO GIGANTE", "LLAVE DE RAYO", "MARTILLO DE TRUENO", "CORONA DE JUPITER"},
             {piso = {{"alien", 1}, {"titan", 2}}, aire = {{"rayo", 1}, {"ovni", 1}, {"sombra", 3}}},
             {temblor = true, vapor = true}, {temblor = true, vapor = true, avalancha = true},
             {"EL MAS GRANDE: MUCHA GRAVEDAD", "TEMBLORES Y VAPOR"}, {"TORMENTAS QUE NO PARAN", "RAYOS, AVALANCHAS Y VAPOR"}},
            {"SATURNO", {"LOS ANILLOS", "POLO NORTE"}, {0.85, 0.75, 0.5}, {1, 0.9, 0.6}, 1.1,
             {"ANILLOS DE HIELO", "POLVO DORADO", "ROCA DE ANILLO", "TORMENTA HEXAGONO", "NUCLEO DE SATURNO"},
             {{"HIELO", {0.85, 0.95, 1}}, {"PLATA", PLATA}, {"ORO", ORO}, {"CUARZO", {0.95, 0.95, 1}},
              {"TOPACIO", {1, 0.7, 0.3}}, {"ZAFIRO", {0.2, 0.4, 1}}, {"DIAMANTE", DIAM}, {"ANILLITA", {1, 0.85, 0.5}}},
             {"PEDAZO DE ANILLO", "HIELO DORADO", "SONDA PERDIDA", "LUNA DE HIELO", "HEXAGONO DE ORO", "TROMPO ESPACIAL", "ESCUDO DE ANILLO", "LLAVE DORADA", "ANILLO MAGICO", "CORONA DE SATURNO"},
             {piso = {{"alien", 1}, {"yeti", 1}, {"titan", 2}}, aire = {{"ovni", 1}, {"rayo", 2}, {"sombra", 3}}},
             {hielo = true, temblor = true}, {hielo = true, avalancha = true, temblor = true},
             {"EL DE LOS ANILLOS DE HIELO", "HIELO QUE RESBALA Y TEMBLORES"}, {"UNA TORMENTA CON 6 LADOS", "HIELO, AVALANCHAS Y TEMBLORES"}},
            {"URANO", {"HIELO AZUL", "MAR DE DIAMANTES"}, {0.45, 0.75, 0.8}, {0.6, 1, 1}, 0.9,
             {"NIEVE AZUL", "HIELO VERDE", "GLACIAR", "MAR HELADO", "NUCLEO DE HIELO"},
             {{"HIELO AZUL", {0.5, 0.8, 1}}, {"PLATA", PLATA}, {"PLATINO", {0.85, 0.88, 0.92}}, {"AGUAMARINA", {0.4, 0.9, 0.9}},
              {"ZAFIRO", {0.2, 0.4, 1}}, {"TANZANITA", {0.45, 0.4, 1}}, {"DIAMANTE", DIAM}, {"DIAMANTE AZUL", {0.4, 0.7, 1}}},
             {"COPO GIGANTE", "PINGUINO ALIEN", "SONDA CONGELADA", "LLUVIA DE DIAMANTE", "CRISTAL VERDE", "TROMPO DE HIELO", "ESPEJO AZUL", "LLAVE DE CRISTAL", "TRONO DE HIELO", "CORONA DE URANO"},
             {piso = {{"alien", 1}, {"pinguino", 1}, {"yeti", 1}, {"titan", 2}}, aire = {{"ovni", 1}, {"rayo", 1}, {"sombra", 2}}},
             {hielo = true, avalancha = true}, {hielo = true, avalancha = true, temblor = true, vapor = true},
             {"EL PLANETA DE HIELO AZUL", "HIELO Y AVALANCHAS"}, {"AQUI LLUEVEN DIAMANTES", "HIELO, TEMBLORES Y VAPOR"}},
            {"NEPTUNO", {"VIENTOS", "OCEANO OSCURO"}, {0.25, 0.35, 0.75}, {0.4, 0.6, 1}, 1.1,
             {"VIENTO AZUL", "NUBES OSCURAS", "OCEANO HELADO", "MANTO OSCURO", "NUCLEO DE NEPTUNO"},
             {{"HIELO OSCURO", {0.4, 0.5, 0.7}}, {"PLATA", PLATA}, {"PLATINO", {0.85, 0.88, 0.92}}, {"LAPIZLAZULI", {0.15, 0.3, 0.85}},
              {"ZAFIRO", {0.2, 0.4, 1}}, {"OPALO NEGRO", {0.3, 0.25, 0.4}}, {"DIAMANTE", DIAM}, {"NEPTUNITA", {0.3, 0.5, 1}}},
             {"TRIDENTE ROTO", "VIENTO EN FRASCO", "SONDA LEJANA", "PERLA AZUL", "CONCHA ESPACIAL", "ESTRELLA DE MAR", "BRUJULA AZUL", "LLAVE DEL OCEANO", "TRONO AZUL", "CORONA DE NEPTUNO"},
             {piso = {{"alien", 1}, {"troll", 1}, {"titan", 1}}, aire = {{"ovni", 1}, {"rayo", 1}, {"sombra", 1}}},
             {hielo = true, temblor = true, avalancha = true}, {hielo = true, temblor = true, avalancha = true, vapor = true},
             {"EL PLANETA MAS LEJANO", "VIENTOS, HIELO Y AVALANCHAS"}, {"UN OCEANO OSCURO Y HELADO", "EL MAS DIFICIL DE LOS PLANETAS"}},
        }
        -- EL CENTRO DE LA GALAXIA (pedido de Maximo): 7 planetas mas (inventados) y al final el AGUJERO NEGRO
        local CENTRO = {
            {"AURORIA", {0.35, 0.75, 0.55}, {0.5, 1, 0.8}, 0.8, "AURORITA", {0.4, 1, 0.7}},
            {"NEBULON", {0.55, 0.3, 0.7}, {0.95, 0.55, 1}, 1, "NEBULITA", {0.9, 0.5, 1}},
            {"CRISTALIA", {0.6, 0.8, 0.9}, {0.8, 1, 1}, 0.9, "CRISTAL ESTELAR", {0.75, 1, 1}},
            {"MAGMARA", {0.6, 0.2, 0.1}, {1, 0.5, 0.15}, 1.2, "MAGMITA", {1, 0.4, 0.1}},
            {"TORMENTIA", {0.35, 0.4, 0.6}, {0.7, 0.8, 1}, 1.3, "RAYITA", {0.9, 0.95, 0.4}},
            {"SOMBRIA", {0.18, 0.12, 0.25}, {0.6, 0.3, 0.9}, 1.1, "SOMBRITA", {0.45, 0.2, 0.7}},
            {"ESTELARIA", {0.7, 0.6, 0.25}, {1, 0.95, 0.5}, 1.2, "ESTRELLITA REAL", {1, 0.95, 0.4}},
        }
        for _, c in ipairs(CENTRO) do
            local n = c[1]
            CUERPOS[#CUERPOS + 1] = {n, {""}, c[2], c[3], c[4],
                {"POLVO DE " .. n, "CUEVAS DE " .. n, "CRISTALES", "MAR DE FUEGO", "NUCLEO DE " .. n},
                {{"POLVO ESTELAR", {0.95, 0.9, 1}}, {"PLATINO", {0.85, 0.88, 0.92}}, {"ORO", ORO}, {"COMETA", {0.6, 0.95, 1}},
                 {"ESTRELLA ROJA", {1, 0.4, 0.4}}, {"QUASARITA", {1, 1, 0.6}}, {"DIAMANTE", DIAM}, {c[5], c[6]}},
                {"POLVO DE COMETA", "ESTRELLA DORMIDA", "NAVE ANTIGUA", "RELOJ DEL TIEMPO", "MAPA DE GALAXIAS",
                 "OJO DE NEBULOSA", "ESTRELLA FUGAZ", "LLAVE DE " .. n, "TRONO DE " .. n, "CORONA DE " .. n},
                {piso = {{"alien", 1}, {"titan", 1}}, aire = {{"rayo", 1}, {"sombra", 1}, {"ovni", 1}}},
                {temblor = true, vapor = true, avalancha = true}, nil,
                {"PLANETA DEL CENTRO DE LA GALAXIA", "MUY DIFICIL: MUCHOS ENEMIGOS"}, nil}
        end
        CUERPOS[#CUERPOS + 1] = {"AGUJERO NEGRO", {""}, {0.32, 0.16, 0.42}, {0.9, 0.5, 1}, 1.2,
             {"POLVO DE ESTRELLAS", "NEBULOSA", "ESTRELLAS MUERTAS", "HORIZONTE OSCURO", "EL AGUJERO"},
             {{"POLVO ESTELAR", {0.95, 0.9, 1}}, {"PLATINO", {0.85, 0.88, 0.92}}, {"ORO", ORO}, {"NEBULITA", {0.9, 0.5, 1}},
              {"ESTRELLA ROJA", {1, 0.4, 0.4}}, {"COMETA", {0.6, 0.95, 1}}, {"QUASARITA", {1, 1, 0.6}}, {"MATERIA OSCURA", {0.55, 0.25, 0.85}}},
             {"POLVO DE COMETA", "ESTRELLA DORMIDA", "NAVE ANTIGUA", "RELOJ DEL TIEMPO", "MAPA DE GALAXIAS", "OJO DE NEBULOSA", "ESTRELLA FUGAZ", "LLAVE DEL UNIVERSO", "TRONO DE ESTRELLAS", "CORONA DE LA GALAXIA"},
             {piso = {{"alien", 1}, {"titan", 1}}, aire = {{"rayo", 1}, {"sombra", 1}, {"ovni", 1}}},
             {temblor = true, vapor = true, avalancha = true, rey = true}, nil,
             {"EL FINAL: EL AGUJERO NEGRO", "EL JEFE FINAL TE ESPERA ABAJO"}, nil}
        local function mezcla(a, f, s) return {math.min(1, a[1] * f + s), math.min(1, a[2] * f + s), math.min(1, a[3] * f + s)} end
        for k, cu in ipairs(CUERPOS) do
            local nombre, regiones, base, acento, grav, zn, mins = cu[1], cu[2], cu[3], cu[4], cu[5], cu[6], cu[7]
            local rels, enem, mec1, mec2, desc1, desc2 = cu[8], cu[9], cu[10], cu[11], cu[12], cu[13]
            for r = 1, #regiones do
                local zonas = {}
                for q = 1, 5 do
                    local f = 1.05 - (q - 1) * 0.17
                    zonas[q] = z(zn[q], mezcla(base, f, 0), mezcla(base, f * 0.8, 0.04), mezcla(base, f * 0.2, 0.01), acento, q)
                end
                local n = #PAISES + 1
                local fin = (k == #CUERPOS)
                local cohete
                if r == 1 then
                    -- if k == 1 then cohete = {nombre = "MAXIUM", n = 15}
                    -- else cohete = {nombre = CUERPOS[k - 1][7][8][1], n = fin and 30 or (10 + 2 * k)} end   (antes)
                    -- (Maximo: "se me hace muy facil viajar") cada cohete pide el DOBLE de material
                    if k == 1 then cohete = {nombre = "MAXIUM", n = 30}
                    else cohete = {nombre = CUERPOS[k - 1][7][8][1], n = fin and 60 or (20 + 4 * k)} end
                end
                local e = {piso = enem.piso, aire = enem.aire, techo = (k >= 3) and {{"arana", 2}} or nil, lava = true, fantasmas = 20 + 3 * k}
                -- (los del centro de la galaxia tienen una sola region: solo su nombre)
                PAISES[n] = pais({id = "espacio", nombre = (regiones[r] == "") and nombre or (nombre .. ": " .. regiones[r]),
                    fondo = fin and 1200 or math.min(1120, 800 + 40 * k + 30 * (r - 1)), paga = fin and 45 or (12 + 2 * k + (r - 1)),
                    -- boleto = (r == 1) and 0 or 2000000 * k,   (antes)
                    -- (mas dificil: el boleto de las otras regiones 5 veces mas caro)
                    boleto = (r == 1) and 0 or 10000000 * k, lon = 0, lat = 88, sem = n,
                    espacio = k, region = r, colBase = base, colAcento = acento, ancho = 50, grav = grav, cohete = cohete, agujero = fin or nil, cuerpo = nombre,
                    zonas = zonas, minerales = mins, rel = rels,
                    tesoro = fin and {"EL CORAZON", "DE LA GALAXIA"} or {"EL CORAZON", "DE " .. nombre},
                    desc = (r == 1) and desc1 or desc2, enemigos = e,
                    lava = {desde = math.max(0.25, 0.6 - 0.04 * k), n = 60 + 12 * k}, mec = (r == 1) and mec1 or mec2,
                    pasto = {mezcla(acento, 0.8, 0), mezcla(acento, 1, 0.1), mezcla(base, 0.6, 0)}}, n)
            end
        end
    end
    -- ===== MUNDO PERDIDO (pedido de Maximo: "muchisimo contenido") =====
    -- 4 lugares nuevos de la Tierra con enemigos nuevos. Van al FINAL de la lista (numeros 40 a 43):
    -- asi las partidas de antes se leen igualitas. Se abren en orden: el primero al llegar al NUCLEO
    -- de la ANTARTIDA y cada uno al llegar al NUCLEO del anterior. En el ultimo vive el GUSANO REY.
    MUNDO.SIGUE = {}   -- MUNDO.SIGUE[lugar] = el lugar nuevo que se abre desde ahi
    do
        local antes = 12
        for i, P in ipairs(PAISES) do if P.id == "antartida" then antes = i end end
        local function nuevo(d)
            local n = #PAISES + 1
            d.sem, d.nuevo, d.desde, d.dano = n, true, antes, 11
            PAISES[n] = pais(d, 12)
            MUNDO.SIGUE[antes] = n
            antes = n
        end
        local PLATA, ORO, DIAM = {0.92, 0.97, 1}, {1, 0.85, 0.15}, {0.6, 0.97, 1}
        -- 1) ISLA DE HONGOS: hongos que te hacen saltar y topos que cavan hacia ti
        nuevo({id = "hongos", nombre = "ISLA DE HONGOS", fondo = 820, paga = 9, boleto = 2000000, lon = -38, lat = 32,
         zonas = {z("BOSQUE DE HONGOS", {0.42, 0.3, 0.38}, {0.45, 0.4, 0.42}, {0.14, 0.08, 0.12}, {1, 0.4, 0.5}, 1),
                  z("ESPORAS", {0.38, 0.32, 0.45}, {0.42, 0.38, 0.5}, {0.1, 0.08, 0.14}, {0.7, 1, 0.5}, 2),
                  z("CUEVA BRILLANTE", {0.25, 0.3, 0.42}, {0.3, 0.36, 0.5}, {0.04, 0.06, 0.12}, {0.4, 1, 0.9}, 3),
                  z("RAICES DE FUEGO", {0.45, 0.2, 0.15}, {0.36, 0.22, 0.2}, {0.15, 0.05, 0.03}, {1, 0.5, 0.15}, 4),
                  z("NUCLEO DE ESPORAS", {0.3, 0.15, 0.35}, {0.35, 0.2, 0.42}, {0.08, 0.03, 0.1}, {0.9, 0.5, 1}, 5)},
         minerales = {{"COBRE", {0.9, 0.5, 0.25}}, {"PLATA", PLATA}, {"ORO", ORO}, {"AMBAR", {1, 0.65, 0.15}},
                      {"ESMERALDA", {0.2, 0.95, 0.4}}, {"RUBI", {1, 0.15, 0.3}}, {"DIAMANTE", DIAM}, {"HONGUITA", {1, 0.45, 0.6}}},
         rel = {"HONGO DE ORO", "CARACOL ANTIGUO", "FLAUTA DE RAIZ", "SOMBRERO GIGANTE", "SEMILLA QUE BRILLA",
                "RANA DE PIEDRA", "MAPA DE LA ISLA", "BRUJULA VERDE", "CORONA DE HONGO", "CORAZON DEL BOSQUE"},
         tesoro = {"EL HONGO", "DE LA VIDA"}, desc = {"HONGOS QUE TE HACEN SALTAR", "TOPOS QUE CAVAN HACIA TI"},
         enemigos = {piso = {{"bicho", 1}, {"rana", 2}}, aire = {{"murcielago", 1}}, techo = {{"arana", 3}}, lava = true, fantasmas = 18, topos = 0.006},
         lava = {desde = 0.62, n = 40}, mec = {hongos = true, agua = true},
         pasto = {{0.75, 0.35, 0.45}, {1, 0.5, 0.6}, {0.5, 0.25, 0.3}}})
        -- 2) CIUDAD ROBOT: ruinas de una ciudad de robots, con drones que disparan y robots bomba
        nuevo({id = "robots", nombre = "CIUDAD ROBOT", fondo = 840, paga = 10, boleto = 3000000, lon = 75, lat = -20,
         zonas = {z("CHATARRA", {0.45, 0.4, 0.36}, {0.5, 0.5, 0.52}, {0.12, 0.11, 0.1}, {1, 0.6, 0.2}, 1),
                  z("TUBERIAS", {0.38, 0.36, 0.34}, {0.45, 0.47, 0.5}, {0.1, 0.1, 0.11}, {0.4, 0.8, 1}, 2),
                  z("FABRICA PERDIDA", {0.3, 0.32, 0.36}, {0.38, 0.4, 0.46}, {0.05, 0.06, 0.08}, {0.3, 1, 0.6}, 3),
                  z("HORNO VIEJO", {0.45, 0.22, 0.15}, {0.38, 0.25, 0.22}, {0.15, 0.05, 0.03}, {1, 0.5, 0.1}, 4),
                  z("NUCLEO ROBOT", {0.2, 0.25, 0.32}, {0.25, 0.3, 0.38}, {0.03, 0.05, 0.08}, {0.4, 0.9, 1}, 5)},
         minerales = {{"HIERRO", {0.78, 0.78, 0.85}}, {"COBRE", {0.9, 0.5, 0.25}}, {"PLATA", PLATA}, {"ORO", ORO},
                      {"TITANIO", {0.75, 0.8, 0.9}}, {"RUBI", {1, 0.15, 0.3}}, {"DIAMANTE", DIAM}, {"CHIP DORADO", {1, 0.8, 0.3}}},
         rel = {"TUERCA DE ORO", "ROBOT DE JUGUETE", "ENGRANE ANTIGUO", "PILA GIGANTE", "CASCO DE ROBOT",
                "BRAZO MECANICO", "RELOJ DE CUERDA", "CHIP MAESTRO", "LLAVE INGLESA", "CORONA DE ROBOT"},
         tesoro = {"EL CORAZON", "DE METAL"}, desc = {"RUINAS CON TESOROS ADENTRO", "DRONES Y ROBOTS BOMBA"},
         enemigos = {piso = {{"bombita", 1}, {"troll", 3}}, aire = {{"dron", 1}}, lava = true, fantasmas = 20},
         lava = {desde = 0.62, n = 45}, mec = {tumbas = true, geodas = true},
         pasto = {{0.5, 0.5, 0.55}, {0.65, 0.65, 0.7}, {0.35, 0.35, 0.4}}})
        -- 3) FOSA DEL OCEANO: casi todo es agua; peces linterna que muerden
        nuevo({id = "fosa", nombre = "FOSA DEL OCEANO", fondo = 860, paga = 11, boleto = 4000000, lon = 158, lat = 16,
         zonas = {z("PLAYA", {0.85, 0.78, 0.55}, {0.6, 0.58, 0.55}, {0.25, 0.22, 0.15}, {1, 0.95, 0.7}, 1),
                  z("ARRECIFE", {0.3, 0.45, 0.5}, {0.35, 0.5, 0.55}, {0.05, 0.12, 0.16}, {1, 0.5, 0.6}, 2),
                  z("MAR PROFUNDO", {0.2, 0.3, 0.45}, {0.25, 0.35, 0.5}, {0.02, 0.06, 0.14}, {0.3, 0.8, 1}, 3),
                  z("FOSA OSCURA", {0.12, 0.15, 0.28}, {0.16, 0.2, 0.32}, {0.01, 0.02, 0.07}, {0.5, 0.4, 1}, 4),
                  z("NUCLEO DEL MAR", {0.1, 0.25, 0.3}, {0.15, 0.3, 0.35}, {0.01, 0.05, 0.07}, {0.3, 1, 0.9}, 5)},
         minerales = {{"SAL", {0.95, 0.95, 0.95}}, {"PLATA", PLATA}, {"PERLA", {1, 0.9, 0.95}}, {"ORO", ORO},
                      {"CORAL", {1, 0.45, 0.45}}, {"AGUAMARINA", {0.4, 0.9, 0.9}}, {"ZAFIRO", {0.2, 0.4, 1}}, {"PERLA GIGANTE", {0.95, 0.85, 1}}},
         rel = {"CONCHA DE ORO", "ANCLA VIEJA", "BOTELLA CON MAPA", "TIMON PIRATA", "CASCO DE BUZO",
                "ESTRELLA DE MAR", "DIENTE GIGANTE", "COFRE HUNDIDO", "TRIDENTE", "CORONA DEL MAR"},
         tesoro = {"LA PERLA", "DEL OCEANO"}, desc = {"MUCHA AGUA: PUEDES NADAR", "PECES QUE MUERDEN EN EL AGUA"},
         enemigos = {piso = {{"cangrejo", 1}}, aire = {{"murcielago", 1}, {"dron", 3}}, lava = true, fantasmas = 20, peces = 0.05},
         lava = {desde = 0.75, n = 25}, mec = {agua = true, mar = true},
         pasto = {{0.92, 0.85, 0.6}, {1, 0.95, 0.7}, {0.75, 0.68, 0.45}}})
        -- 4) VOLCAN GIGANTE: lava, vapor, temblores... y el jefe: el GUSANO REY
        nuevo({id = "volcan", nombre = "VOLCAN GIGANTE", fondo = 880, paga = 12, boleto = 6000000, lon = -150, lat = 10, gusano = true,
         zonas = {z("CENIZA", {0.35, 0.3, 0.3}, {0.32, 0.28, 0.28}, {0.1, 0.08, 0.08}, {1, 0.5, 0.2}, 1),
                  z("ROCA NEGRA", {0.2, 0.18, 0.2}, {0.25, 0.22, 0.25}, {0.05, 0.04, 0.05}, {1, 0.35, 0.1}, 2),
                  z("TUNEL DE FUEGO", {0.45, 0.18, 0.1}, {0.4, 0.2, 0.15}, {0.16, 0.04, 0.02}, {1, 0.6, 0.1}, 3),
                  z("CAMARA DEL GUSANO", {0.5, 0.15, 0.08}, {0.42, 0.18, 0.12}, {0.18, 0.03, 0.01}, {1, 0.8, 0.2}, 4),
                  z("NUCLEO DE LAVA", {0.55, 0.25, 0.05}, {0.45, 0.25, 0.1}, {0.2, 0.06, 0.01}, {1, 0.9, 0.3}, 5)},
         minerales = {{"AZUFRE", {1, 0.95, 0.3}}, {"OBSIDIANA", {0.45, 0.38, 0.6}}, {"ORO", ORO}, {"TOPACIO", {1, 0.7, 0.3}},
                      {"RUBI DE FUEGO", {1, 0.3, 0.1}}, {"GRANATE", {0.7, 0.05, 0.2}}, {"DIAMANTE", DIAM}, {"LAVANITA", {1, 0.5, 0.1}}},
         rel = {"PIEDRA POMEZ", "HUEVO DE FUEGO", "DIENTE DE GUSANO", "CASCO DE BOMBERO", "ROCA QUE FLOTA",
                "ESCAMA ROJA", "LAMPARA DE LAVA", "MARTILLO DE FUEGO", "OJO DEL VOLCAN", "CORONA DEL GUSANO"},
         tesoro = {"EL CORAZON", "DEL VOLCAN GIGANTE"}, desc = {"LAVA, VAPOR Y TEMBLORES", "CUIDADO: EL GUSANO REY"},
         enemigos = {piso = {{"bombita", 1}, {"escorpion", 1}, {"titan", 4}}, aire = {{"dragon", 1}, {"dron", 2}}, lava = true, fantasmas = 22, topos = 0.006},
         lava = {desde = 0.35, n = 110}, mec = {vapor = true, temblor = true, rey = true},
         pasto = {{0.3, 0.25, 0.25}, {0.45, 0.35, 0.3}, {0.2, 0.15, 0.15}}})
    end
    -- el lugar de cada pais en la lista, por su numero de siempre ("sem")
    MUNDO.POS = {}
    for i, P in ipairs(PAISES) do MUNDO.POS[P.sem] = i end
    PAISES[1].num, PAISES[1].esc, PAISES[1].mec = 1, 1, {}
    PAISES[1].meta = 340
    -- ZONAS ULTRA HONDAS (pedido de Maximo): abajo del nucleo de CADA pais hay 4 zonas mas.
    -- 6, 7 y 8 solo se rompen con la PUNTA ARCOIRIS, la PUNTA ECLIPSE o el TALADRO nivel 7, 8 y 9.
    -- 9 es la ZONA ECLIPSE (secreta): solo la PUNTA ECLIPSE la abre. Hasta abajo sales al otro lado del planeta!
    MUNDO.ULTRA = {
        {nombre = "MANTO PROFUNDO", tierra = {0.45, 0.17, 0.1}, roca = {0.55, 0.22, 0.12}, hueco = {0.13, 0.03, 0.02}, acento = {1, 0.45, 0.1}, estilo = 4},
        {nombre = "CORAZON DEL PLANETA", tierra = {0.5, 0.33, 0.08}, roca = {0.62, 0.42, 0.1}, hueco = {0.15, 0.08, 0.01}, acento = {1, 0.9, 0.3}, estilo = 5},
        {nombre = "ZONA ARCOIRIS", tierra = {0.36, 0.3, 0.52}, roca = {0.48, 0.42, 0.66}, hueco = {0.08, 0.05, 0.15}, acento = {1, 0.55, 0.95}, estilo = 3},
        {nombre = "ZONA ECLIPSE", tierra = {0.07, 0.06, 0.1}, roca = {0.11, 0.09, 0.15}, hueco = {0.01, 0.01, 0.03}, acento = {0.75, 0.35, 1}, estilo = 5},
        -- 10: ZONA MAXI (pedido de Maximo): dorada y oscura, solo con la PUNTA MAXI
        {nombre = "ZONA MAXI", tierra = {0.3, 0.22, 0.05}, roca = {0.42, 0.32, 0.08}, hueco = {0.06, 0.04, 0.01}, acento = {1, 0.85, 0.2}, estilo = 4},
    }
    -- minerales mejores que la MAXIMITA (solo salen en las zonas ultra hondas)
    MUNDO.MIN_ULTRA = {
        {nombre = "ESTRELLITA", col = {1, 0.95, 0.45}, val = 5000,  desde = 0, hasta = 3, peso = 5},
        {nombre = "PRISMITA",   col = {0.45, 1, 0.95}, val = 9000,  desde = 1, hasta = 4, peso = 4},
        {nombre = "ARCOIRITA",  col = {1, 0.45, 0.8},  val = 16000, desde = 2, hasta = 4, peso = 3},
        -- {nombre = "ECLIPSITA", ... desde = 3, hasta = 4, peso = 4},   (antes; la ZONA ECLIPSE ahora mide 1.5)
        {nombre = "ECLIPSITA",  col = {0.8, 0.4, 1},   val = 30000, desde = 3, hasta = 4.5, peso = 4},
        -- ZONA MAXI: el mineral mas caro del juego (solo la PUNTA MAXI lo rompe)
        {nombre = "MAXIUM",     col = {1, 0.8, 0.15},  val = 60000, desde = 4.5, hasta = 5, peso = 4},
    }
    -- (pedido de Maximo) en cada planeta las zonas de abajo del nucleo son diferentes: su nombre, sus colores y
    -- sus 5 minerales (la Tierra se queda con MANTO PROFUNDO ... ZONA MAXI y ESTRELLITA ... MAXIUM)
    MUNDO.ULTRA_ESP = {
        {{"MANTO LUNAR", "CORAZON LUNAR", "CUEVA DE PLATA", "ZONA CRATER", "ZONA SELENE"}, {"LUNITA", "SELENITA", "PLATA LUNAR", "PERLA LUNAR", "LUNARIUM"}},
        {{"MANTO ARDIENTE", "CORAZON DE HIERRO", "ZONA ESPEJO", "ZONA SOLAR", "ZONA MERCURIA"}, {"SOLITA", "HIERRITA", "ESPEJITA", "FLAMITA", "MERCURIUM"}},
        {{"MANTO ACIDO", "CORAZON NUBLADO", "ZONA AMARILLA", "ZONA VOLCAN", "ZONA VENUSIA"}, {"AZUFRITA", "NUBITA", "ACIDITA", "VOLCANITA", "VENUSIUM"}},
        {{"MANTO ROJO", "CORAZON OXIDADO", "ZONA POLVO ROJO", "ZONA OLIMPO", "ZONA MARCIANA"}, {"OXIDITA", "ROJITA", "MARCIANITA", "OLIMPITA", "MARTIUM"}},
        {{"MANTO GASEOSO", "CORAZON GIGANTE", "ZONA REMOLINO", "ZONA MANCHA ROJA", "ZONA JOVIANA"}, {"GASITA", "REMOLITA", "TORMENTITA", "MANCHITA", "JUPITERIUM"}},
        {{"MANTO DE ANILLOS", "CORAZON DORADO", "ZONA DE HIELO", "ZONA ANILLADA", "ZONA SATURNIA"}, {"ANILLITA", "HIELITA", "DORADITA", "TITANITA", "SATURNIUM"}},
        {{"MANTO HELADO", "CORAZON TURQUESA", "ZONA DE VIENTO", "ZONA DE LADO", "ZONA URANIA"}, {"VIENTITA", "TURQUITA", "ESCARCHITA", "GIRITA", "URANIUM"}},
        {{"MANTO OCEANICO", "CORAZON AZUL", "ZONA PROFUNDA", "ZONA TRIDENTE", "ZONA NEPTUNIA"}, {"OCEANITA", "AZULITA", "TRIDENTITA", "ABISITA", "NEPTUNIUM"}},
        {{"MANTO AURORA", "CORAZON VERDE", "ZONA DE LUCES", "ZONA BOREAL", "ZONA AURORIA"}, {"LUCITA", "BOREALITA", "VERDITA", "DESTELLITA", "AURORIUM"}},
        {{"MANTO NEBULOSO", "CORAZON MORADO", "ZONA DE NIEBLA", "ZONA DE GAS", "ZONA NEBULON"}, {"NIEBLITA", "MORADITA", "BRUMITA", "NUBARRITA", "NEBULIUM"}},
        {{"MANTO CRISTAL", "CORAZON CLARO", "ZONA DE PRISMAS", "ZONA DE ESPEJOS", "ZONA CRISTALIA"}, {"CLARITA", "VIDRITA", "BRILLITA", "PRISMONITA", "CRISTALIUM"}},
        {{"MANTO DE MAGMA", "CORAZON DE FUEGO", "ZONA DE LAVA", "ZONA INFIERNO", "ZONA MAGMARA"}, {"BRASITA", "LAVITA", "FUEGUITA", "INFERNITA", "MAGMIUM"}},
        {{"MANTO ELECTRICO", "CORAZON DE RAYO", "ZONA DE TRUENOS", "ZONA DE CHISPAS", "ZONA TORMENTIA"}, {"CHISPITA", "TRUENITA", "VOLTITA", "RELAMPITA", "TORMENTIUM"}},
        {{"MANTO OSCURO", "CORAZON SOMBRIO", "ZONA DE SOMBRAS", "ZONA NOCHE", "ZONA SOMBRIA"}, {"OSCURITA", "NOCHITA", "PENUMBRITA", "TINIEBLITA", "SOMBRIUM"}},
        {{"MANTO ESTELAR", "CORAZON ESTELAR", "ZONA DORADA", "ZONA SUPERNOVA", "ZONA ESTELARIA"}, {"ASTRITA", "DORADA REAL", "SOLARITA", "NOVITA", "ESTELARIUM"}},
        {{"MANTO DEL VACIO", "CORAZON NEGRO", "ZONA GRAVEDAD", "ZONA SIN LUZ", "ZONA DEL ABISMO"}, {"VACITA", "GRAVITA", "HORIZONTITA", "ABISMITA", "AGUJERIUM"}},
    }
    -- arma las 5 zonas y los 5 minerales de un planeta con sus colores (mismas reglas que las de la Tierra)
    function MUNDO.ultraDe(P)
        local d = MUNDO.ULTRA_ESP[P.espacio]
        local base, ac = P.colBase or {0.5, 0.5, 0.5}, P.colAcento or {1, 1, 1}
        local function mz(a, f, s) return {math.min(1, a[1] * f + s), math.min(1, a[2] * f + s), math.min(1, a[3] * f + s)} end
        local function mix(a, b, t) return {a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t} end
        local OSC = {0.02, 0.02, 0.04}
        local zonas = {}
        local F = {0.62, 0.5, 0.42, 0.2, 0.34}            -- de mas claro a mas oscuro (la 4 es la "eclipse" del planeta)
        local AC = {mz(ac, 1, 0), mix(ac, {1, 0.9, 0.4}, 0.5), mix(ac, {1, 1, 1}, 0.45), mix(ac, {0.7, 0.3, 1}, 0.5), mix(ac, {1, 0.85, 0.2}, 0.6)}
        for q = 1, 5 do
            local U = MUNDO.ULTRA[q]
            local t = mix(base, ac, 0.12 * (q - 1))
            zonas[q] = {nombre = d[1][q], tierra = mz(t, F[q], 0), roca = mz(t, F[q] * 1.25, 0.03), hueco = mix(mz(t, F[q] * 0.25, 0), OSC, 0.4),
                acento = AC[q], estilo = U.estilo}
        end
        local COLS = {mix(ac, {1, 1, 1}, 0.55), mix(ac, {0.3, 1, 0.9}, 0.5), mix(ac, {1, 0.4, 0.8}, 0.5), mix(ac, {0.7, 0.35, 1}, 0.55), mix(ac, {1, 0.8, 0.15}, 0.65)}
        local mins = {}
        for q = 1, 5 do
            local U = MUNDO.MIN_ULTRA[q]
            mins[q] = {nombre = d[2][q], col = COLS[q], val = U.val, desde = U.desde, hasta = U.hasta, peso = U.peso}
        end
        return zonas, mins
    end
    -- MUNDO.REL_ULTRA = {... {"OJO DEL ECLIPSE", 3.75}}   (antes, sin la reliquia de la ZONA MAXI)
    MUNDO.REL_ULTRA = {{"PIEDRA QUE CANTA", 0.15}, {"RELOJ DEL PLANETA", 1.5}, {"PLUMA ARCOIRIS", 2.5}, {"CORONA ECLIPSE", 3.3}, {"OJO DEL ECLIPSE", 3.75},
        {"CORONA MAXI", 5.5}}   -- (antes 4.5)
    -- la letra del mapa de cada mineral (del 9 en adelante ya no hay numeros)
    -- MUNDO.LETRA = {"1", "2", "3", "4", "5", "6", "7", "8", "9", "A", "B", "C"}   (antes)
    MUNDO.LETRA = {"1", "2", "3", "4", "5", "6", "7", "8", "9", "A", "B", "C", "D"}
    MUNDO.MINDE = {}
    for k, l in ipairs(MUNDO.LETRA) do MUNDO.MINDE[l] = k end
    for _, P in ipairs(PAISES) do
        local b = P.fondo + 7                 -- metros donde empieza la zona 6 (abajo de la sala del corazon)
        local L = math.floor(40 * P.esc)      -- metros de cada zona ultra
        -- P.ultra = {desde = b, L = L, filas = 4 * L + 4}   (antes: 4 zonas ultra)
        -- P.ultra = {desde = b, L = L, filas = 5 * L + 4, filasViejas = 4 * L + 4}   -- + la ZONA MAXI   (antes)
        -- (pedido de Maximo) la ZONA MAXI es MUY larga: 3 veces lo que mide cada zona ultra
        -- P.ultra = {desde = b, L = L, LM = 3 * L, filas = 7 * L + 4, filasViejas = 4 * L + 4}   (antes: 3 veces)
        -- (pedido de Maximo) MAS HONDA: la ZONA MAXI mide 6 veces lo que cada zona ultra
        -- P.ultra = {desde = b, L = L, LM = 6 * L, filas = 10 * L + 4, filasViejas = 4 * L + 4}   (antes)
        -- (pedido de Maximo) la ZONA ECLIPSE un poco mas honda: termina en 4.5 zonas (antes en 4); E = donde acaba
        local E = math.floor(4.5 * L)
        P.ultra = {desde = b, L = L, E = E, LM = 6 * L, filas = E + 6 * L + 4, filasViejas = 4 * L + 4}
        P.zonas[5].hasta = b
        -- los planetas tienen sus propias zonas y minerales abajo del nucleo
        local UZ, UM = MUNDO.ULTRA, MUNDO.MIN_ULTRA
        if P.espacio and MUNDO.ULTRA_ESP[P.espacio] then UZ, UM = MUNDO.ultraDe(P) end
        -- for k, U in ipairs(MUNDO.ULTRA) do   (antes: todos igual que la Tierra)
        for k, U in ipairs(UZ) do
            P.zonas[5 + k] = {nombre = U.nombre, tierra = U.tierra, roca = U.roca, hueco = U.hueco, acento = U.acento, estilo = U.estilo,
                -- hasta = (k < 4) and (b + L * k) or 9999}   (antes)
                -- hasta = (k < #MUNDO.ULTRA) and (b + L * k) or 9999}   (antes)
                hasta = (k < #MUNDO.ULTRA) and (b + ((k == 4) and E or L * k)) or 9999}
        end
        -- for k, U in ipairs(MUNDO.MIN_ULTRA) do   (antes: todos igual que la Tierra)
        for k, U in ipairs(UM) do
            -- local v = U.val * P.paga   (antes)
            -- los ultra siguen valiendo mas que el mineral del fondo (que ahora sube en los paises lejanos)
            -- local v = U.val * P.paga * (1 + 0.25 * ((P.num or 1) - 1))   (asi daba millones muy rapido: Maximo dijo que estaba muy facil)
            -- ahora: lo de siempre, pero cada uno al menos 25% mas que el anterior (para seguir arriba del mineral del fondo)
            local v = math.max(U.val * P.paga, P.min[8 + k - 1].val * 1.25)
            if k == 5 then v = math.max(v, P.min[12].val * 2) end   -- el MAXIUM: al menos el doble que la ECLIPSITA
            P.min[8 + k] = {nombre = U.nombre, col = U.col, val = math.floor(v / 100 + 0.5) * 100, peso = U.peso, nec = 99,
                -- desde = b + L * U.desde, hasta = (U.hasta >= 4) and 9999 or (b + L * U.hasta)}   (antes)
                -- desde = b + L * U.desde, hasta = (U.hasta >= 5) and 9999 or (b + L * U.hasta)}   (antes)
                desde = b + math.floor(L * U.desde), hasta = (U.hasta >= 5) and 9999 or (b + math.floor(L * U.hasta))}
        end
        for k, R in ipairs(MUNDO.REL_ULTRA) do P.reliquias[10 + k] = {m = b + math.floor(L * R[2]), nombre = R[1]} end
        P.puestos[5] = b + math.floor(L * 0.5) + 4
    end
end

--[[ antes: todas las mejoras tenian 6 niveles
local MEJORAS = {
    {id = "taladro",  nombre = "TALADRO",  precios = {0, 200, 750, 2500, 7000, 18000},
     val = {1, 2, 3, 4, 5, 6}, txt = "CAVA MAS RAPIDO Y ROMPE ROCAS DURAS", fmt = "NIVEL %d"},
    {id = "tanque",   nombre = "TANQUE",   precios = {0, 150, 500, 1500, 4500, 12000},
     val = {12, 18, 26, 36, 50, 70}, txt = "MAS GASOLINA PARA BAJAR MAS", fmt = "%d LITROS"},
    {id = "mochila",  nombre = "MOCHILA",  precios = {0, 120, 450, 1400, 4000, 10000},
     val = {8, 12, 18, 26, 36, 50}, txt = "CARGA MAS MINERALES", fmt = "%d COSAS"},
    {id = "blindaje", nombre = "BLINDAJE", precios = {0, 180, 600, 2000, 6000, 15000},
     val = {30, 45, 65, 90, 120, 160}, txt = "AGUANTA MAS GOLPES Y LAVA", fmt = "%d DE VIDA"},
]]
local MEJORAS = {
    --[[ antes: el taladro llegaba al nivel 6
    {id = "taladro",  nombre = "TALADRO",  precios = {0, 200, 750, 2500, 7000, 18000},
     val = {1, 2, 3, 4, 5, 6}, txt = "CAVA MAS RAPIDO Y ROMPE ROCAS DURAS", fmt = "NIVEL %d"},
    ]]
    -- niveles 7, 8 y 9: rompen la roca ultra dura de las zonas de abajo del nucleo
    --[[ antes: hasta el nivel 9
    {id = "taladro",  nombre = "TALADRO",  precios = {0, 200, 750, 2500, 7000, 18000, 60000, 150000, 400000},
     val = {1, 2, 3, 4, 5, 6, 7, 8, 9}, txt = "CAVA MAS RAPIDO Y ROMPE ROCAS DURAS", fmt = "NIVEL %d"},
    ]]
    -- (pedido de Maximo) niveles 10, 11 y 12 para MAXILANDIA (el PAIS SECRETO): ahi todo pide mas taladro
    --[[ antes: hasta el nivel 12
    {id = "taladro",  nombre = "TALADRO",  precios = {0, 200, 750, 2500, 7000, 18000, 60000, 150000, 400000, 1000000, 3000000, 8000000},
     val = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12}, txt = "CAVA MAS RAPIDO Y ROMPE ROCAS DURAS", fmt = "NIVEL %d"},
    ]]
    -- (pedido de Maximo) 8 niveles mas (hasta el 20) para los planetas, que ahora son mas duros
    -- (pedido de Maximo) y 10 mas: hasta el 30. Para el PAIS SECRETO sigue contando el nivel 12 (secreto = 12)
    {id = "taladro",  nombre = "TALADRO",  precios = {0, 200, 750, 2500, 7000, 18000, 60000, 150000, 400000, 1000000, 3000000, 8000000,
                                                     20000000, 50000000, 120000000, 300000000, 700000000, 1500000000, 3000000000, 6000000000,
                                                     12000000000, 25000000000, 50000000000, 100000000000, 200000000000, 400000000000,
                                                     800000000000, 1600000000000, 3200000000000, 6400000000000},
     val = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30},
     txt = "CAVA MAS RAPIDO Y ROMPE ROCAS DURAS", fmt = "NIVEL %d", secreto = 12},
    {id = "tanque",   nombre = "TANQUE",   precios = {0, 150, 500, 1500, 4500, 12000, 25000, 45000},
     val = {12, 18, 26, 36, 50, 70, 95, 125}, txt = "MAS GASOLINA PARA BAJAR MAS", fmt = "%d LITROS"},
    -- 10 mochilas, cada una con su nombre
    --[[ antes: 10 mochilas (hasta 160)
    {id = "mochila",  nombre = "MOCHILA",  precios = {0, 120, 450, 1400, 4000, 10000, 20000, 35000, 60000, 100000},
     val = {8, 12, 18, 26, 36, 50, 70, 95, 125, 160}, txt = "CARGA MAS MINERALES", fmt = "%d COSAS",
     nombres = {"MOCHILITA", "MOCHILA", "MOCHILA GRANDE", "MOCHILON", "SUPER MOCHILA", "MOCHILA COHETE", "BAUL", "BOLSA MAGICA", "BAUL ESPACIAL", "AGUJERO NEGRO"}},
    ]]
    -- (pedido de Maximo) 3 mochilas mas grandes: la MOCHILA MAXI carga 1000 y cuesta $1,000,000
    {id = "mochila",  nombre = "MOCHILA",  precios = {0, 120, 450, 1400, 4000, 10000, 20000, 35000, 60000, 100000, 250000, 500000, 1000000},
     val = {8, 12, 18, 26, 36, 50, 70, 95, 125, 160, 300, 500, 1000}, txt = "CARGA MAS MINERALES", fmt = "%d COSAS",
     nombres = {"MOCHILITA", "MOCHILA", "MOCHILA GRANDE", "MOCHILON", "SUPER MOCHILA", "MOCHILA COHETE", "BAUL", "BOLSA MAGICA", "BAUL ESPACIAL", "AGUJERO NEGRO",
                "GALAXIA", "UNIVERSO", "MOCHILA MAXI"}},
    {id = "blindaje", nombre = "BLINDAJE", precios = {0, 180, 600, 2000, 6000, 15000, 30000, 55000},
     val = {30, 45, 65, 90, 120, 160, 200, 250}, txt = "AGUANTA MAS GOLPES Y LAVA", fmt = "%d DE VIDA"},
    {id = "helice",   nombre = "HELICE",   precios = {0, 150, 550, 1800, 5000, 13000},
     val = {60, 70, 82, 95, 110, 125}, txt = "VUELA MAS RAPIDO HACIA ARRIBA", fmt = "VELOCIDAD %d"},
    {id = "linterna", nombre = "LINTERNA", precios = {0, 100, 400, 1300, 3800, 9000},
     val = {36, 48, 62, 80, 104, 130}, txt = "VES MAS LEJOS EN LO OSCURO", fmt = "LUZ %d"},
    -- SUERTE (pedido de Maximo): solo funciona con la PUNTA DE ORO o la PUNTA ECLIPSE.
    -- val = % de sacar doble o mas; desde el nivel 4 una parte es TRIPLE; y bolsas de monedas.
    {id = "suerte",   nombre = "SUERTE",   precios = {0, 3000, 9000, 25000, 70000, 200000},
     val = {30, 38, 46, 55, 65, 75}, triple = {0, 0, 0, 8, 14, 20}, bolsa = {0, 2, 3, 4, 5, 6},
     txt = "MAS SUERTE PARA SACAR DOBLE O TRIPLE", fmt = "%d%%"},
    -- LASER (pedido de Maximo): tus picos y laseres del ESPACIO cavan mas rapido (no cuenta para el PAIS SECRETO)
    {id = "laseresp", nombre = "LASER",    precios = {0, 5000000, 15000000, 40000000, 100000000, 250000000, 600000000, 1500000000, 4000000000, 10000000000},
     val = {0, 10, 20, 30, 40, 50, 60, 70, 85, 100}, txt = "TUS PICOS DEL ESPACIO CAVAN MAS RAPIDO", fmt = "+%d%% DE RAPIDEZ", secreto = 1},
    -- (2.0) RADAR: una flechita junto al robot apunta al tesoro mas valioso que este cerca.
    -- secreto = 1: no se pide para abrir el PAIS SECRETO (las partidas que ya lo tenian siguen igual)
    {id = "radar",    nombre = "RADAR",    precios = {0, 3000, 25000, 200000},
     val = {0, 7, 11, 16}, txt = "UNA FLECHA TE ENSENA EL TESORO MAS CERCANO", fmt = "%d CUADROS", secreto = 1,
     nombres = {"SIN RADAR", "RADAR", "RADAR PRO", "SUPER RADAR"}},
}
local OBJETOS = {
    {id = "dinamita",  nombre = "DINAMITA",  precio = 60,  max = 9, txt = "B: EXPLOTA LO QUE ESTA ALREDEDOR"},
    {id = "teleporte", nombre = "TELEPORTE", precio = 120, max = 5, txt = "X: REGRESAS A LA SUPERFICIE"},
    {id = "botiquin",  nombre = "BOTIQUIN",  precio = 150, max = 5, txt = "L1: RECUPERAS TODA LA VIDA"},
    {id = "bidon",     nombre = "BIDON GAS", precio = 100, max = 5, txt = "R1: LLENA MEDIO TANQUE DE GASOLINA"},
    {id = "escudo",    nombre = "ESCUDO",    precio = 800, max = 3, txt = "TE PROTEGE SOLITO DE UN GOLPE"},
    -- MaximotOS (Maximo ya no tenia MAXIUM para el cohete): se puede comprar, va directo al cohete a la LUNA
    -- PISTOLA MAXI (pedido de Maximo: en la ZONA MAXI era muy enfadoso chocar con los enemigos)
    {id = "pistola",   nombre = "PISTOLA MAXI", precio = 99000000, max = 1, txt = "L2 O R2: DISPARA SOLA A LOS ENEMIGOS"},
    -- {id = "maxium", nombre = "MAXIUM", precio = 200000, max = 15, cohete = "MAXIUM", txt = "VA DIRECTO AL COHETE A LA LUNA"},   (antes; ahora esta en la pestana MINERALES)
}
local function maxNivel(m) return #m.val end

-- PUNTAS DE TALADRO: se compran una vez y se cambian en la tienda (solo una puesta a la vez)
local PUNTAS = {
    {id = "normal",   nombre = "PUNTA NORMAL",   precio = 0,     col = {0.75, 0.75, 0.8}, txt = "LA DE SIEMPRE"},
    -- {id = "diamante", nombre = "PUNTA DIAMANTE", precio = 2500,  col = {0.6, 0.97, 1},    txt = "CAVA 40% MAS RAPIDO"},   (antes)
    {id = "diamante", nombre = "PUNTA DIAMANTE", precio = 2500,  col = {0.6, 0.97, 1},    txt = "CAVA 40% MAS RAPIDO Y USA LA SUERTE"},
    {id = "fuego",    nombre = "PUNTA DE FUEGO", precio = 4000,  col = {1, 0.45, 0.1},    txt = "LA LAVA NO TE QUEMA AL CAVAR"},
    {id = "iman",     nombre = "PUNTA IMAN",     precio = 6000,  col = {1, 0.2, 0.3},     txt = "JALA LOS MINERALES DE AL LADO"},
    {id = "ancha",    nombre = "PUNTA ANCHA",    precio = 9000,  col = {1, 0.85, 0.15},   txt = "CAVA 3 CUADROS DE ANCHO HACIA ABAJO"},
    {id = "turbo",    nombre = "PUNTA TURBO",    precio = 7000,  col = {0.3, 1, 0.5},     txt = "GASTA LA MITAD DE GASOLINA AL CAVAR"},
    {id = "hielo",    nombre = "PUNTA DE HIELO", precio = 12000, col = {0.6, 0.85, 1},    txt = "CONGELA A LOS ENEMIGOS QUE TE TOCAN"},
    {id = "oro",      nombre = "PUNTA DE ORO",   precio = 15000, col = {1, 0.75, 0.1},    txt = "A VECES SACAS EL DOBLE DE MINERAL"},
    {id = "laser",    nombre = "PUNTA LASER",    precio = 25000, col = {0.85, 0.4, 1},    txt = "DOBLE DE RAPIDO Y +1 DE FUERZA"},
    {id = "arcoiris", nombre = "PUNTA ARCOIRIS", precio = 70000, col = {1, 1, 1}, arcoiris = true, txt = "DIVINA: TODOS LOS PODERES JUNTOS"},
    -- {id = "admin",    nombre = "PUNTA DEL ADMIN", ...}   (antes; Maximo le cambio el nombre: el id "admin" se queda para las partidas)
    -- (antes costaba 1000000; Maximo la subio a 10 millones: la mas cara de todas. Si ya la tenias, sigue siendo tuya)
    -- {id = "admin",    nombre = "PUNTA ECLIPSE", precio = 10000000, col = {0.06, 0.05, 0.08}, txt = "LA MAS PODEROSA: ABRE LA ZONA ECLIPSE"},
    -- (Maximo: con 10 millones estaba muy facil; ahora 50 millones. Si ya la tenias, sigue siendo tuya)
    {id = "admin",    nombre = "PUNTA ECLIPSE", precio = 50000000, col = {0.06, 0.05, 0.08}, txt = "ABRE LA ZONA ECLIPSE"},
    -- PUNTA MAXI (pedido de Maximo): la mejor de todas. Todo lo de la ECLIPSE, mas rapida y mas fuerte.
    -- Va al final de la lista para que las partidas guardadas no se muevan.
    {id = "maxi",     nombre = "PUNTA MAXI",    precio = 99000000, col = {1, 0.85, 0.25}, maxi = true, txt = "LA MEJOR: MAS RAPIDA Y FUERTE QUE TODAS"},
    -- SECRETA (pedido de Maximo): no se compra; es tuya al juntar los corazones de los 14 paises
    {id = "corazon",  nombre = "PUNTA CORAZON", precio = 0, col = {1, 0.35, 0.55}, secreta = true, txt = "SECRETA: ROMPE TODO EN TODOS LADOS"},
    -- HERRAMIENTAS DEL ESPACIO (pedido de Maximo): una por planeta. Tienen todo lo de la PUNTA MAXI y son
    -- las unicas que minan en el espacio: cada planeta pide SU herramienta (o una de un planeta mas lejos).
    -- Se compran en la tienda cuando ya llegaste a ese planeta. (Al final de la lista: las partidas no se mueven)
    {id = "h1", nombre = "LASER LUNAR",       precio = 2000000,  col = {0.8, 0.85, 1},     espacio = 1, txt = "MINA EN LA LUNA: ANCHA Y CON SUERTE"},
    {id = "h2", nombre = "TALADRO SOLAR",     precio = 4000000,  col = {1, 0.7, 0.2},      espacio = 2, txt = "MINA EN MERCURIO: ANCHA Y CON SUERTE"},
    {id = "h3", nombre = "PICO ACIDO",        precio = 7000000,  col = {0.85, 0.95, 0.3},  espacio = 3, txt = "MINA EN VENUS: ANCHA Y CON SUERTE"},
    {id = "h4", nombre = "TALADRO MARCIANO",  precio = 11000000, col = {1, 0.35, 0.2},     espacio = 4, txt = "MINA EN MARTE: ANCHA Y CON SUERTE"},
    {id = "h5", nombre = "RAYO DE TORMENTA",  precio = 16000000, col = {1, 0.65, 0.4},     espacio = 5, txt = "MINA EN JUPITER: ANCHA Y CON SUERTE"},
    {id = "h6", nombre = "SIERRA DE ANILLOS", precio = 22000000, col = {0.95, 0.85, 0.55}, espacio = 6, txt = "MINA EN SATURNO: ANCHA Y CON SUERTE"},
    {id = "h7", nombre = "PICO DE CRISTAL",   precio = 30000000, col = {0.5, 0.95, 1},     espacio = 7, txt = "MINA EN URANO: ANCHA Y CON SUERTE"},
    {id = "h8", nombre = "LASER NEPTUNO",     precio = 40000000, col = {0.3, 0.45, 1},     espacio = 8, txt = "MINA EN NEPTUNO: ANCHA Y CON SUERTE"},
    -- las del CENTRO DE LA GALAXIA (una por planeta; la ultima tambien sirve contra el AGUJERO NEGRO)
    {id = "h9",  nombre = "LASER AURORA",       precio = 50000000, col = {0.5, 1, 0.75},  espacio = 9,  txt = "MINA EN AURORIA: ANCHA Y CON SUERTE"},
    {id = "h10", nombre = "TALADRO NEBULOSA",   precio = 56000000, col = {0.9, 0.5, 1},   espacio = 10, txt = "MINA EN NEBULON: ANCHA Y CON SUERTE"},
    {id = "h11", nombre = "PICO DE ESTRELLA",   precio = 63000000, col = {0.8, 1, 1},     espacio = 11, txt = "MINA EN CRISTALIA: ANCHA Y CON SUERTE"},
    {id = "h12", nombre = "TALADRO DE MAGMA",   precio = 70000000, col = {1, 0.45, 0.1},  espacio = 12, txt = "MINA EN MAGMARA Y PODERES MAXI"},
    {id = "h13", nombre = "RAYO GALACTICO",     precio = 78000000, col = {0.95, 0.95, 0.4}, espacio = 13, txt = "MINA EN TORMENTIA Y PODERES MAXI"},
    {id = "h14", nombre = "LASER DE SOMBRA",    precio = 86000000, col = {0.55, 0.25, 0.85}, espacio = 14, txt = "MINA EN SOMBRIA Y PODERES MAXI"},
    {id = "h15", nombre = "TALADRO SUPERNOVA",  precio = 95000000, col = {1, 0.95, 0.6}, espacio = 15, txt = "ESTELARIA Y EL AGUJERO NEGRO"},
}
-- (Maximo: "aumentale el precio a todas las armas") todas las puntas y herramientas cuestan 10 veces mas
-- (los precios de arriba son los de antes; si ya tenias una, sigue siendo tuya)
for _, p in ipairs(PUNTAS) do p.precio = p.precio * 10 end
for _, o in ipairs(OBJETOS) do if o.id == "pistola" then o.precio = o.precio * 10 end end
-- ARMAS NUEVAS (pedido de Maximo: "armas"): carisimas, como la PISTOLA. Se compran una vez y se PONE una
-- (la que traes puesta dispara con L2 o R2). Se abren jugando en el MUNDO PERDIDO.
-- Van al final de la lista de objetos: las partidas de antes no se mueven.
for _, o in ipairs(OBJETOS) do if o.id == "pistola" then o.arma = true end end
OBJETOS[#OBJETOS + 1] = {id = "escopeta",   nombre = "ESCOPETA CHISPA", precio = 300000000,  max = 1, arma = true, abre = "hongos", txt = "L2 O R2: 3 CHISPAS AL FRENTE"}
OBJETOS[#OBJETOS + 1] = {id = "bumeran",    nombre = "BUMERAN SIERRA",  precio = 500000000,  max = 1, arma = true, abre = "robots", txt = "L2 O R2: VA, CORTA A TODOS Y REGRESA"}
OBJETOS[#OBJETOS + 1] = {id = "congelador", nombre = "RAYO CONGELADOR", precio = 700000000,  max = 1, arma = true, abre = "fosa",   txt = "L2 O R2: CONGELA A LOS DE ENFRENTE"}
OBJETOS[#OBJETOS + 1] = {id = "bazuca",     nombre = "BAZUCA",          precio = 1200000000, max = 1, arma = true, abre = "gusano", txt = "L2 O R2: UN COHETE QUE EXPLOTA"}
MUNDO.ARMAS = {pistola = true, escopeta = true, bumeran = true, congelador = true, bazuca = true}
function MUNDO.armaPista(o)   -- que hay que hacer para que se abra
    if o.abre == "gusano" then return "VENCE AL GUSANO REY DEL VOLCAN GIGANTE" end
    for _, P in ipairs(PAISES) do if P.id == o.abre then return "SE ABRE AL VISITAR " .. P.nombre end end
    return "TODAVIA NO"
end
-- dibujito de 8x8 de cada arma (tienda y HUD)
function MUNDO.iconoArma(id, x, y)
    local g = love.graphics
    if id == "pistola" then
        g.setColor(1, 0.8, 0.15); g.rectangle("fill", x, y + 1, 8, 3); g.rectangle("fill", x, y + 3, 3, 4)
        g.setColor(1, 1, 0.7); g.rectangle("fill", x + 1, y + 1, 6, 1)
    elseif id == "escopeta" then
        g.setColor(0.55, 0.35, 0.2); g.rectangle("fill", x, y + 3, 3, 4)
        g.setColor(0.7, 0.72, 0.78); g.rectangle("fill", x + 2, y + 2, 6, 2); g.rectangle("fill", x + 2, y + 4, 5, 1)
        g.setColor(1, 0.7, 0.1); g.rectangle("fill", x + 7, y, 1, 1); g.rectangle("fill", x + 7, y + 6, 1, 1)
    elseif id == "bumeran" then
        g.setColor(0.75, 0.8, 0.9); g.circle("fill", x + 4, y + 4, 3.5, 8)
        g.setColor(0.35, 0.4, 0.5); g.circle("fill", x + 4, y + 4, 1.5, 6)
        g.setColor(1, 1, 1); g.rectangle("fill", x + 4, y, 1, 1); g.rectangle("fill", x + 7, y + 4, 1, 1)
    elseif id == "congelador" then
        g.setColor(0.3, 0.5, 0.9); g.rectangle("fill", x, y + 2, 5, 4); g.rectangle("fill", x + 1, y + 5, 2, 3)
        g.setColor(0.5, 0.95, 1); g.rectangle("fill", x + 5, y + 3, 3, 2)
        g.setColor(1, 1, 1); g.rectangle("fill", x + 7, y + 1, 1, 1); g.rectangle("fill", x + 7, y + 6, 1, 1)
    elseif id == "bazuca" then
        g.setColor(0.4, 0.5, 0.3); g.rectangle("fill", x, y + 2, 8, 3)
        g.setColor(0.25, 0.3, 0.2); g.rectangle("fill", x + 2, y + 5, 2, 3)
        g.setColor(1, 0.3, 0.2); g.rectangle("fill", x + 7, y + 2, 1, 3)
    end
end
-- de que planeta es la herramienta que traes puesta (0 si no es del espacio)
MUNDO.HERR = {}
for _, p in ipairs(PUNTAS) do if p.espacio then MUNDO.HERR[p.id] = p.espacio end end
function MUNDO.herrDe(id) return MUNDO.HERR[id] or 0 end
MUNDO.CUERPOS = {"LA LUNA", "MERCURIO", "VENUS", "MARTE", "JUPITER", "SATURNO", "URANO", "NEPTUNO",
    "AURORIA", "NEBULON", "CRISTALIA", "MAGMARA", "TORMENTIA", "SOMBRIA", "ESTELARIA", "EL AGUJERO NEGRO"}
MUNDO.HERR_MAX = 15   -- la herramienta mas lejana (el AGUJERO NEGRO pide esa)
-- las puntas que abren la ZONA ECLIPSE y derrotan enemigos al tocarlos
MUNDO.ECLIPSE = {admin = true, maxi = true, corazon = true}
-- que poderes tiene cada punta (la arcoiris y la del admin tienen todos)
local PODERES = {
    fuego = {fuego = true, arcoiris = true, admin = true, maxi = true, corazon = true},
    iman  = {iman = true, arcoiris = true, admin = true, maxi = true, corazon = true},
    ancha = {ancha = true, arcoiris = true, admin = true, maxi = true, corazon = true},
    laser = {laser = true, arcoiris = true, admin = true, maxi = true, corazon = true},   -- derrota enemigos al cavar
    turbo = {turbo = true, arcoiris = true, admin = true, maxi = true, corazon = true},
    hielo = {hielo = true, arcoiris = true, admin = true, maxi = true, corazon = true},
    oro   = {oro = true, arcoiris = true, admin = true, maxi = true, corazon = true},
}
--[[ antes: todas las HERRAMIENTAS DEL ESPACIO tenian todos los poderes (como la PUNTA MAXI)
for id in pairs(MUNDO.HERR) do
    MUNDO.ECLIPSE[id] = true
    for _, t in pairs(PODERES) do t[id] = true end
end
]]
-- (Maximo: "estan muy chetados") las primeras 11 solo cavan ANCHO y tienen SUERTE;
-- las ultimas 4 (MAGMARA, TORMENTIA, SOMBRIA y ESTELARIA) si tienen todos los poderes
MUNDO.TODOS_DESDE = 12
for id, k in pairs(MUNDO.HERR) do
    if k >= MUNDO.TODOS_DESDE then
        MUNDO.ECLIPSE[id] = true
        for _, t in pairs(PODERES) do t[id] = true end
    else
        PODERES.ancha[id] = true
    end
end
local tienePoder   -- se define despues de "save"
local function puntaInfo(id) for i, p in ipairs(PUNTAS) do if p.id == id then return p, i end end return PUNTAS[1], 1 end

-- ------------------------------------------------------------------ guardado
local save
-- MUNDO PERDIDO: el arma ya se puede comprar? (va aqui, despues de "local save")
function MUNDO.armaAbierta(o)
    if not o.abre then return true end
    if o.abre == "gusano" then return save.gusano == true end
    for i, P in ipairs(PAISES) do if P.id == o.abre then return save.paises[i] and save.paises[i].visto end end
    return false
end
-- cuantos tienes de un objeto de la tienda (el MAXIUM se cuenta en los materiales del cohete)
local function tienesObj(o)
    if o.cohete then return (save.mat or {})[o.cohete] or 0 end
    return save[o.id] or 0
end
tienePoder = function(p) return PODERES[p][save.punta] == true end
local mapa = {}          -- mapa[fila][columna] = letra
local reliquiaEn = {}    -- "fila,col" -> numero de reliquia

local function porDefecto()
    local s = {dinero = 0, sonido = true, record = 0, corazones = 0, semilla = os.time() % 100000,
        dinamita = 1, teleporte = 0, reliquias = {}, total = 0, carga = {}, puntas = {normal = true}, punta = "normal", derrotados = 0, pistola = 0,
        botiquin = 0, bidon = 0, escudo = 0, puestos = 0, mat = {}}   -- mat: materiales guardados para los cohetes
    for _, m in ipairs(MEJORAS) do s[m.id] = 1 end
    s.doomsday, s.skin = 0, 1   -- (3.0) DOOMSDAY sobrevividos y la skin del robot
    s.doomsita = 0              -- (3.0) cristales DOOMSITA
    s.dsTotal, s.meteoros = 0, 0   -- (3.0) DOOMSITA juntadas en total y de METEORITO (para los LOGROS)
    s.cobreSem = ""             -- (4.0) en que minas ya se sembro el COBRE ESPECIAL ("|1|3|")
    -- PAISES: el pais donde estas, los boletos comprados y lo de cada pais (record, puestos, reliquias, si ya fuiste)
    s.pais = 1
    s.boletos = {true}
    s.paises = {}
    for i = 1, #PAISES do s.paises[i] = {record = 0, puestos = 0, rel = {}, visto = (i == 1), medalla = false} end
    s.reliquias = s.paises[1].rel
    s.medallas = 0     -- veces que atravesaste todo el planeta
    -- ARMAS NUEVAS (0 = no la tienes) y si ya venciste al GUSANO REY
    s.escopeta, s.bumeran, s.congelador, s.bazuca, s.gusano = 0, 0, 0, 0, false
    return s
end

-- local function valorDe(id) for _, m in ipairs(MEJORAS) do if m.id == id then return m.val[save[id]] end end end   (antes)
-- (2.0) se busca directo por su nombre (se llama muchas veces en cada cuadro)
MUNDO.MEJ = {}
for _, m in ipairs(MEJORAS) do MUNDO.MEJ[m.id] = m end
local function valorDe(id) local m = MUNDO.MEJ[id]; if m then return m.val[save[id]] end end

local function entero(v, min, max, def)
    if type(v) ~= "number" or v ~= v then return def end
    return math.max(min, math.min(max, math.floor(v)))
end

-- el dinero tiene tope (para que no se desborde ni se salga de la pantalla)
local function ganar(n)
    -- save.dinero = math.min(99999999, save.dinero + n)   (antes)
    save.dinero = math.min(DIN_MAX, save.dinero + n)
end

local function mapaTexto()
    local t = {}
    for r = 1, PROF do t[r] = table.concat(mapa[r]) end
    return table.concat(t)
end

local function guardar()
    local partes = {"return {"}
    local function poner(k, v)
        if type(v) == "string" then partes[#partes + 1] = k .. "=\"" .. v .. "\","
        else partes[#partes + 1] = k .. "=" .. tostring(v) .. "," end
    end
    for _, k in ipairs({"dinero", "sonido", "record", "corazones", "semilla", "dinamita", "teleporte", "total", "derrotados", "botiquin", "bidon", "escudo", "puestos", "medallas", "pistola"}) do poner(k, save[k]) end
    poner("cruceMaxi", save.cruceMaxi == true)   -- PAIS SECRETO: ya cruzaste la ZONA MAXI
    -- EL ESPACIO: ya venciste al AGUJERO NEGRO y los materiales guardados para los cohetes
    poner("agujero", save.agujero == true)
    -- MUNDO PERDIDO: las armas nuevas, la que traes puesta y si ya venciste al GUSANO REY
    for _, k in ipairs({"escopeta", "bumeran", "congelador", "bazuca"}) do poner(k, save[k] or 0) end
    poner("arma", save.arma or "")
    poner("gusano", save.gusano == true)
    poner("doomsday", save.doomsday or 0); poner("skin", save.skin or 1)   -- (3.0)
    poner("doomsita", save.doomsita or 0)   -- (3.0)
    poner("dsTotal", save.dsTotal or 0); poner("meteoros", save.meteoros or 0)   -- (3.0) LOGROS
    poner("cobreSem", save.cobreSem or "")   -- (4.0) minas que ya tienen COBRE ESPECIAL
    local mt = {}
    for nombre, n in pairs(save.mat or {}) do if n > 0 then mt[#mt + 1] = nombre .. "=" .. n end end
    table.sort(mt)
    poner("mat", table.concat(mt, "|"))
    -- TIENDA DE MINERALES: los que ya descubriste y cuantas veces compraste cada uno
    local ds, cp = {}, {}
    for nombre in pairs(save.desc or {}) do ds[#ds + 1] = nombre end
    for nombre, n in pairs(save.compras or {}) do if n > 0 then cp[#cp + 1] = nombre .. "=" .. n end end
    poner("desc", table.concat(ds, "|"))
    poner("compras", table.concat(cp, "|"))
    for _, m in ipairs(MEJORAS) do poner(m.id, save[m.id]) end
    local pt = {}
    for i, p in ipairs(PUNTAS) do pt[i] = save.puntas[p.id] and "1" or "0" end
    poner("puntas", table.concat(pt))
    local _, ip = puntaInfo(save.punta)
    poner("punta", ip)
    local rel = {}
    for i = 1, #RELIQUIAS do rel[i] = save.reliquias[i] and "1" or "0" end
    poner("reliquias", table.concat(rel))
    local cg = {}
    for i = 1, #MIN do cg[i] = tostring(save.carga[i] or 0) end
    poner("carga", table.concat(cg, ","))
    -- PAISES (las partidas viejas no los tienen: se cargan en MEXICO)
    MUNDO.guardarActual()
    --[[ antes: se guardaba por el lugar en la lista (con 12 paises el orden cambio)
    poner("pais", MUNDO.pais)
    local bo, ps = {}, {}
    for i, pp in ipairs(save.paises) do
    ]]
    -- ahora se guarda por el numero de siempre de cada pais ("sem"): las partidas viejas se leen igual
    poner("pais", PAISES[MUNDO.pais].sem)
    local bo, ps = {}, {}
    for s = 1, #PAISES do
        local i = MUNDO.POS[s]
        local pp = save.paises[i]
        bo[s] = save.boletos[i] and "1" or "0"
        local rb = {}
        for k = 1, #PAISES[i].reliquias do rb[k] = pp.rel[k] and "1" or "0" end
        -- ps[i] = pp.record .. ":" .. pp.puestos .. ":" .. table.concat(rb) .. ":" .. (pp.visto and "1" or "0")   (antes; ahora + medalla)
        ps[s] = pp.record .. ":" .. pp.puestos .. ":" .. table.concat(rb) .. ":" .. (pp.visto and "1" or "0") .. ":" .. (pp.medalla and "1" or "0") .. ":" .. (pp.corazon and "1" or "0")   -- + su corazon
    end
    poner("boletos", table.concat(bo))
    poner("paises", table.concat(ps, ";"))
    poner("mapa", mapaTexto())
    partes[#partes + 1] = "}"
    love.filesystem.write("partida.lua", table.concat(partes))
end


-- ------------------------------------------------------------------ la mina
local bichos = {}
local DIBUJO = {sucio = true}   -- el mapa cambio: hay que rehacer el dibujo de los cuadros

-- PUESTOS AVANZADOS: uno en cada zona honda, con tienda, gasolina (mas cara) y vagoneta a la superficie
local PUESTOS = {75, 155, 245, 345}   -- metros del piso de cada puesto
local function filaPuesto(i) return SUP + PUESTOS[i] end      -- fila del piso
--[[ antes: se revisaban los 4 puestos cada vez (se llama muchas veces por cuadro)
local function enCuartoPuesto(r)
    for i = 1, #PUESTOS do local f = filaPuesto(i); if r >= f - 4 and r <= f - 1 then return i end end
end
]]
local CUARTO = {}   -- CUARTO[fila] = numero de puesto si esa fila es parte del cuarto
for i = 1, #PUESTOS do for r = filaPuesto(i) - 4, filaPuesto(i) - 1 do CUARTO[r] = i end end
local function enCuartoPuesto(r) return CUARTO[r] end
-- columnas con PISO DE METAL (zonas de tienda, gas y vagoneta, con el ancho del robot de sobra)
--[[ antes: sin aeropuerto
local METAL = {sup = {2, 7, 14, 24},          -- arriba: tienda 2-7, vagoneta BAJAR y gasolinera 14-24
    puesto = {2, 7, 11, 15, 19, 24}}            -- en los puestos: tienda, vagoneta y gasolinera
]]
local METAL = {sup = {2, 7, 8, 10, 14, 24},   -- arriba: tienda 2-7, AEROPUERTO 8-10, vagoneta BAJAR y gasolinera 14-24
    puesto = {2, 7, 11, 15, 19, 24}}            -- en los puestos: tienda, vagoneta y gasolinera
local function ponerMetal(fila, rangos)
    for k = 1, #rangos, 2 do
        for c = rangos[k], rangos[k + 1] do
            for r = fila, fila + 2 do                   -- el piso y 2 filas abajo (para que no se hunda)
                if mapa[r][c] ~= "c" then mapa[r][c] = "m" end   -- un cofre nunca se borra
            end
        end
    end
end
--[[ antes: sin piso de metal
local function tallarPuestos()
    for i = 1, #PUESTOS do
        local f = filaPuesto(i)
        for r = f - 4, f - 1 do for c = 2, COLS - 1 do if mapa[r][c] ~= "c" then mapa[r][c] = "." end end end   -- los cofres se respetan
        for c = 2, COLS - 1 do if mapa[f][c] == "." or mapa[f][c] == "~" then mapa[f][c] = "r" end end
    end
end
]]
-- tambien repara las partidas guardadas a las que ya les habian roto el piso
local function tallarPuestos()
    for i = 1, #PUESTOS do
        local f = filaPuesto(i)
        for r = f - 4, f - 1 do for c = 2, COLS - 1 do if mapa[r][c] ~= "c" then mapa[r][c] = "." end end end   -- los cofres se respetan
        for c = 2, COLS - 1 do if mapa[f][c] == "." or mapa[f][c] == "~" then mapa[f][c] = "r" end end
        ponerMetal(f, METAL.puesto)
    end
    ponerMetal(SUP, METAL.sup)
    DIBUJO.sucio = true
end

local function generarMina(semilla)
    local g = love.math.newRandomGenerator(semilla)
    local function al(a, b) if a then return g:random(a, b) end return g:random() end
    -- ZONAS ULTRA: la mina de siempre llega hasta MUNDO.base (la sala del corazon); lo de abajo
    -- lo hace MUNDO.ponerUltra con otro generador (asi las minas de antes salen identicas)
    local PROF = MUNDO.base
    for r = 1, PROF do
        mapa[r] = {}
        for c = 1, COLS do
            local ch = "."
            if r >= SUP then
                local m = r - SUP
                local z = zonaDe(m)
                local x = al()
                if z == 1 then ch = (x < 0.12 and m > 4) and "r" or "t"
                elseif z == 2 then ch = (x < 0.42) and "r" or ((x < 0.47) and "p" or ((x < 0.49) and "g" or "t"))
                elseif z == 3 then ch = (x < 0.5) and "r" or ((x < 0.64) and "p" or ((x < 0.67) and "g" or "t"))
                elseif z == 4 then ch = (x < 0.45) and "r" or ((x < 0.8) and "p" or ((x < 0.83) and "g" or "t"))
                else ch = (x < 0.35) and "r" or ((x < 0.9) and "p" or "t") end
                -- minerales
                -- if m >= 2 and al() < 0.095 then   (antes: igual en todos los paises)
                -- (pedido de Maximo) mas minerales en los paises lejanos; MEXICO igual que siempre
                if m >= 2 and al() < 0.095 + 0.006 * (PAISES[MUNDO.pais].num - 1) then
                    local total, cand = 0, {}
                    for i, mi in ipairs(MIN) do
                        if m >= mi.desde and m <= mi.hasta then cand[#cand + 1] = i; total = total + mi.peso end
                    end
                    local tiro = al() * total
                    for _, i in ipairs(cand) do
                        tiro = tiro - MIN[i].peso
                        if tiro <= 0 then ch = MUNDO.LETRA[i]; break end   -- (antes: tostring(i))
                    end
                end
                if m < 3 then ch = "t" end   -- arriba siempre tierra facil
            end
            mapa[r][c] = ch
        end
    end
    local function mancha(r0, c0, rad, ch, respeta)
        for r = r0 - rad, r0 + rad do
            for c = c0 - rad, c0 + rad do
                if r > SUP + 3 and r < PROF - 7 and c >= 1 and c <= COLS and (r - r0) ^ 2 + (c - c0) ^ 2 <= rad * rad + 1 then
                    if not (respeta and MUNDO.MINDE[mapa[r][c]]) then mapa[r][c] = ch end   -- (antes: tonumber)
                end
            end
        end
    end
    -- cuevas (desde la zona de roca) y lava (magma y nucleo)
    --[[ antes: solo MEXICO (400 m)
    for k = 1, 70 do
        local m = al(80, FONDO_MINA - 12)
        mancha(SUP + m, al(2, COLS - 1), al(1, (m > 150) and 3 or 2), ".", true)
    end
    for k = 1, 45 do
        local m = al(245, FONDO_MINA - 10)
        mancha(SUP + m, al(1, COLS), al(0, 1), "~", false)
    end
    ]]
    -- ahora cada pais tiene su hondura (en MEXICO da exactamente lo mismo que antes)
    local PA = PAISES[MUNDO.pais]
    local esc = PA.esc
    local nCuevas = math.floor(70 * esc)
    for k = 1, nCuevas do
        local m = al(math.floor(80 * esc), FONDO_MINA - 12)
        mancha(SUP + m, al(2, COLS - 1), al(1, (m > 150 * esc) and 3 or 2), ".", true)
    end
    local lavaDesde = (PA.lava.desde >= 1) and PA.lava.desde or math.floor(PA.lava.desde * FONDO_MINA)
    for k = 1, PA.lava.n do
        local m = al(lavaDesde, FONDO_MINA - 10)
        mancha(SUP + m, al(1, COLS), al(0, 1), "~", false)
    end
    -- lo especial de cada pais (arena, tumbas, agua, hielo, rocas sueltas, vapor, geodas)
    if MUNDO.pais > 1 then MUNDO.generarExtra(al, mancha) end
    -- reliquias
    reliquiaEn = {}
    for i, rl in ipairs(RELIQUIAS) do
      if rl.m < FONDO_MINA then   -- las de las zonas ultra las pone MUNDO.ponerUltra
        local r, c = SUP + rl.m + al(0, 6), al(2, COLS - 1)
        -- que no caiga en el piso de metal de un puesto (se movia abajo del piso)
        for _, pm in ipairs(PUESTOS) do if r >= SUP + pm and r <= SUP + pm + 2 then r = SUP + pm + 3 end end
        mapa[r][c] = "c"
        reliquiaEn[r .. "," .. c] = i
      end
    end
    -- el fondo: roca que no se rompe y la sala del CORAZON
    for r = PROF - 6, PROF do for c = 1, COLS do mapa[r][c] = "b" end end
    local cc = math.ceil(COLS / 2)
    for r = PROF - 9, PROF - 4 do for c = cc - 4, cc + 4 do mapa[r][c] = "." end end
    for c = cc - 4, cc + 4 do mapa[PROF - 10][c] = "p" end
    mapa[PROF - 4][cc] = "n"
    for c = cc - 1, cc + 1, 2 do mapa[PROF - 4][c] = "p" end
    MUNDO.ponerUltra(semilla)   -- ZONAS ULTRA: abajo del corazon
    tallarPuestos()
end

-- en las partidas guardadas la reliquia se reconoce por su profundidad
local function buscarReliquias()
    reliquiaEn = {}
    for r = SUP, PROF do
        for c = 1, COLS do
            if mapa[r][c] == "c" then
                local m = r - SUP
                local mejor, dist = 1, 9999
                for i, rl in ipairs(RELIQUIAS) do
                    local d = math.abs(rl.m + 3 - m)
                    if d < dist then mejor, dist = i, d end
                end
                reliquiaEn[r .. "," .. c] = mejor
            end
        end
    end
end

-- ENEMIGOS: bicho (camina), murcielago (vuela en cuevas), fantasma de cristal (atraviesa paredes), gusano de lava (salta de la lava)
--[==[ antes: los mismos enemigos siempre (ahora cada pais tiene los suyos; MEXICO sigue igual)
local function soltarBichos()
    bichos = {}
    -- local function poner(b) if #bichos < 110 then bichos[#bichos + 1] = b end end   (antes; las minas del espacio son el doble de anchas)
    local function poner(b) if #bichos < (PA.ancho and 200 or 110) then bichos[#bichos + 1] = b end end
    for r = SUP + 80, PROF - 12 do
        for c = 2, COLS - 1 do
            local m = r - SUP
            if enCuartoPuesto(r) or enCuartoPuesto(r + 1) then
                -- en los puestos no hay enemigos
            elseif mapa[r][c] == "." and mapa[r][c - 1] == "." and rnd() < 0.05 then
                poner({tipo = "bicho", x = (c - 1) * T + 1, y = (r - 1) * T + 2, vx = (rnd() < 0.5 and -1 or 1) * (14 + rnd() * 14),
                    w = 6, h = 5, fase = rnd() * 6, zona = zonaDe(m)})
            elseif mapa[r][c] == "." and mapa[r - 1][c] == "." and rnd() < 0.03 then
                poner({tipo = "murcielago", x = (c - 1) * T + 1, y = (r - 1) * T, y0 = (r - 1) * T, vx = (rnd() < 0.5 and -1 or 1) * 20,
                    w = 7, h = 4, fase = rnd() * 6, zona = zonaDe(m)})
            elseif mapa[r][c] == "~" and mapa[r - 1][c] ~= "~" and mapa[r - 1][c] ~= "c" and mapa[r - 1][c] ~= "m" and rnd() < 0.18 then
                mapa[r - 1][c] = "."   -- su hoyito para salir a saltar
                poner({tipo = "lava", x = (c - 1) * T + 1, y = (r - 1) * T, y0 = (r - 1) * T, vy = 0, espera = 1 + rnd() * 3,
                    w = 6, h = 6, fase = rnd() * 6, zona = zonaDe(m)})
            end
        end
    end
    -- fantasmas de cristal: desde la cueva de cristal, flotan dentro de la roca
    for k = 1, 16 do
        local m = math.floor(150 + rnd() * (FONDO_MINA - 165))
        if enCuartoPuesto(SUP + m) or enCuartoPuesto(SUP + m + 1) then m = m + 8 end   -- nunca dentro de un puesto
        poner({tipo = "fantasma", x = 8 + rnd() * (COLS * T - 20), y = (SUP + m) * T, w = 6, h = 6, fase = rnd() * 6, zona = zonaDe(m), vx = 0})
    end
    DIBUJO.sucio = true
end
]==]
-- como se mueve cada enemigo nuevo (los 4 de siempre tienen su propio codigo)
--   camina: va y viene sin caerse de la orilla    salta: brinca hacia ti
--   persigue: si te ve en su piso corre hacia ti   embiste: se lanza cuando estas cerca
--   cuelga: baja del techo con su hilo             vuela: como el murcielago
MUNDO.BICHOS = {
    escarabajo = {mov = "salta", vel = 26, salto = 85, anda = true, premio = 20, mordida = "UN ESCARABAJO TE PICO!"},
    momia      = {mov = "persigue", vel = 7, vel2 = 17, premio = 45, vida = 2, mordida = "UNA MOMIA TE ATRAPO!"},
    rana       = {mov = "salta", vel = 34, salto = 115, premio = 20, mordida = "UNA RANA TE PATEO!"},
    serpiente  = {mov = "embiste", vel = 12, vel2 = 55, premio = 35, mordida = "UNA SERPIENTE TE MORDIO!"},
    oso        = {mov = "persigue", vel = 10, vel2 = 40, premio = 50, vida = 2, mordida = "UN OSO POLAR TE EMPUJO!"},
    cangrejo   = {mov = "camina", vel = 30, premio = 25, mordida = "UN CANGREJO TE PELLIZCO!"},
    dragon     = {mov = "vuela", premio = 60, mordida = "UN DRAGONCITO TE QUEMO!"},
    escorpion  = {mov = "embiste", vel = 14, vel2 = 50, premio = 35, mordida = "UN ESCORPION TE PICO!"},
    arana      = {mov = "cuelga", premio = 35, mordida = "UNA ARANA TE PICO!"},
    troll      = {mov = "persigue", vel = 8, vel2 = 22, premio = 70, vida = 2, mordida = "UN TROLL TE GOLPEO!"},
    pinguino   = {mov = "camina", vel = 42, premio = 30, mordida = "UN PINGUINO TE ATROPELLO!"},
    yeti       = {mov = "persigue", vel = 12, vel2 = 36, premio = 90, vida = 2, mordida = "UN YETI TE EMPUJO!"},
    -- ZONA ECLIPSE
    sombra     = {mov = "vuela", premio = 60, mordida = "UNA SOMBRA TE ASUSTO!"},
    guardian   = {mov = "persigue", vel = 9, vel2 = 24, premio = 700, vida = 6, mordida = "EL GUARDIAN ECLIPSE TE GOLPEO!"},
    -- ZONA MAXI: fuertes y rapidos
    rayo       = {mov = "vuela", premio = 400, vida = 2, mordida = "UN RAYO MAXI TE DIO TOQUE!"},
    titan      = {mov = "persigue", vel = 14, vel2 = 42, premio = 900, vida = 4, mordida = "UN TITAN DORADO TE APLASTO!"},
    -- CUEVA CORAZON: el jefe gigante
    reycorazon = {mov = "persigue", vel = 10, vel2 = 30, premio = 50000, vida = 20, mordida = "EL REY CORAZON TE GOLPEO!"},
    -- EL ESPACIO: aliens, ovnis y el jefe final: el AGUJERO NEGRO (40 golpes)
    alien      = {mov = "persigue", vel = 12, vel2 = 34, premio = 300, vida = 3, mordida = "UN ALIEN TE ATRAPO!"},
    ovni       = {mov = "vuela", premio = 350, mordida = "UN OVNI TE DIO UN RAYO!"},
    agujero    = {mov = "persigue", vel = 12, vel2 = 30, premio = 100000, vida = 40, mordida = "EL AGUJERO NEGRO TE JALO!"},
}
MUNDO.JEFES = {guardian = "GUARDIAN ECLIPSE", reycorazon = "REY CORAZON", agujero = "AGUJERO NEGRO"}
-- MUNDO PERDIDO: enemigos nuevos (cada uno se mueve diferente)
--   excava: el TOPO cava por la tierra hacia ti       explota: el ROBOT BOMBA corre y explota cerca de ti
--   dispara: el DRON flota a tu lado y te dispara      nada: el PEZ LINTERNA solo nada en el agua
--   gusano: el GUSANO REY (jefe) atraviesa la roca y escupe bolas de fuego (30 golpes)
MUNDO.BICHOS.topo      = {mov = "excava", vel = 14, premio = 120, vida = 2, mordida = "UN TOPO TE MORDIO!"}
MUNDO.BICHOS.bombita   = {mov = "explota", vel = 20, premio = 150, mordida = "UN ROBOT BOMBA TE PEGO!"}
MUNDO.BICHOS.dron      = {mov = "dispara", vel = 26, premio = 200, vida = 2, mordida = "UN DRON TE CHOCO!"}
MUNDO.BICHOS.pez       = {mov = "nada", vel = 20, vel2 = 38, premio = 130, mordida = "UN PEZ LINTERNA TE MORDIO!"}
MUNDO.BICHOS.gusanorey = {mov = "gusano", vel = 13, premio = 60000, vida = 30, mordida = "EL GUSANO REY TE APLASTO!"}
MUNDO.JEFES.gusanorey = "GUSANO REY"
local function soltarBichos()
    bichos = {}
    local PA = PAISES[MUNDO.pais]
    local EN = PA.enemigos
    local esc = PA.esc
    -- local function poner(b) if #bichos < 110 then bichos[#bichos + 1] = b end end   (antes; las minas del espacio son el doble de anchas)
    local function poner(b) if #bichos < (PA.ancho and 200 or 110) then bichos[#bichos + 1] = b end end
    -- uno de la lista que ya puede salir en esa zona
    local function elegir(lista, z)
        if not lista then return nil end
        local n, ultimo = 0, nil
        for _, e in ipairs(lista) do if z >= e[2] then n = n + 1; ultimo = e[1] end end
        if n <= 1 then return ultimo end
        local k = rnd(1, n)
        for _, e in ipairs(lista) do if z >= e[2] then k = k - 1; if k == 0 then return e[1] end end end
        return ultimo
    end
    local function nuevo(tipo, x, y, z)
        local d = MUNDO.BICHOS[tipo]
        local b = {tipo = tipo, x = x, y = y, w = 6, h = 6, fase = rnd() * 6, zona = z, vx = (rnd() < 0.5 and -1 or 1) * ((d and d.vel) or 20)}
        -- if d then b.mov = d.mov; b.vida = d.vida; b.espera = 0.5 + rnd() * 2 end   (antes; ahora tambien su vida total para la barra del jefe)
        if d then b.mov = d.mov; b.vida = d.vida; b.vidaMax = d.vida; b.espera = 0.5 + rnd() * 2 end
        return b
    end
    local extra = (MUNDO.pais > 1) and 0.012 or 0   -- los otros paises tienen un poquito mas
    for r = SUP + math.floor(80 * esc), PROF - 12 do
        for c = 2, COLS - 1 do
            local m = r - SUP
            local z = zonaDe(m)
            if enCuartoPuesto(r) or enCuartoPuesto(r + 1) or z >= 9 then
                -- en los puestos no hay enemigos (y la ZONA ECLIPSE tiene los suyos, abajo)
            elseif mapa[r][c] == "." and mapa[r][c - 1] == "." and rnd() < 0.05 + extra then
                local tipo = elegir(EN.piso, z)
                if tipo == "bicho" then
                    poner({tipo = "bicho", x = (c - 1) * T + 1, y = (r - 1) * T + 2, vx = (rnd() < 0.5 and -1 or 1) * (14 + rnd() * 14),
                        w = 6, h = 5, fase = rnd() * 6, zona = z})
                elseif tipo and not PASA[mapa[r + 1][c]] then   -- los nuevos caminan sobre piso
                    poner(nuevo(tipo, (c - 1) * T + 1, (r - 1) * T + 1, z))
                end
            elseif EN.techo and mapa[r][c] == "." and not PASA[mapa[r - 1][c]] and rnd() < 0.03 then
                local tipo = elegir(EN.techo, z)
                if tipo then local b = nuevo(tipo, (c - 1) * T + 1, (r - 1) * T, z); b.y0 = b.y; b.vx = 0; poner(b) end
            elseif mapa[r][c] == "." and mapa[r - 1][c] == "." and rnd() < 0.03 then
                local tipo = elegir(EN.aire, z) or "murcielago"
                local b = {tipo = tipo, x = (c - 1) * T + 1, y = (r - 1) * T, y0 = (r - 1) * T, vx = (rnd() < 0.5 and -1 or 1) * 20,
                    w = 7, h = 4, fase = rnd() * 6, zona = z}
                -- if tipo ~= "murcielago" then b.mov = "vuela"; b.w, b.h = 7, 5 end   (antes; el DRON se mueve a su modo)
                if tipo ~= "murcielago" then
                    local dm = MUNDO.BICHOS[tipo]
                    b.mov = (dm and dm.mov ~= "vuela" and dm.mov) or "vuela"; b.w, b.h = 7, 5
                    if b.mov ~= "vuela" then b.vida = dm.vida; b.espera = 1 + rnd() * 2 end
                end
                poner(b)
            elseif EN.lava and mapa[r][c] == "~" and mapa[r - 1][c] ~= "~" and mapa[r - 1][c] ~= "c" and mapa[r - 1][c] ~= "m" and rnd() < 0.18 then
                mapa[r - 1][c] = "."   -- su hoyito para salir a saltar
                poner({tipo = "lava", x = (c - 1) * T + 1, y = (r - 1) * T, y0 = (r - 1) * T, vy = 0, espera = 1 + rnd() * 3,
                    w = 6, h = 6, fase = rnd() * 6, zona = z})
            end
        end
    end
    -- fantasmas de cristal: desde la cueva de cristal, flotan dentro de la roca
    for k = 1, EN.fantasmas or 16 do
        local m = math.floor(150 * esc + rnd() * (FONDO_MINA - 165 * esc))
        if enCuartoPuesto(SUP + m) or enCuartoPuesto(SUP + m + 1) then m = m + 8 end   -- nunca dentro de un puesto
        poner({tipo = "fantasma", x = 8 + rnd() * (COLS * T - 20), y = (SUP + m) * T, w = 6, h = 6, fase = rnd() * 6, zona = zonaDe(m), vx = 0})
    end
    -- ZONA ECLIPSE: sombras que vuelan en las cuevas y el GUARDIAN en su salon (cerca de la salida)
    if ZONAS[9] then
        local r9 = SUP + ZONAS[8].hasta + 2
        -- for r = r9, PROF - 10 do   (antes; ahora abajo esta la ZONA MAXI con sus propios enemigos)
        for r = r9, MUNDO.filaSalon() - 5 do
            for c = 2, COLS - 1 do
                if mapa[r][c] == "." and mapa[r - 1][c] == "." and rnd() < 0.05 then
                    local b = nuevo("sombra", (c - 1) * T + 1, (r - 1) * T, 9)
                    b.y0, b.vx, b.w, b.h = b.y, (rnd() < 0.5 and -1 or 1) * 20, 7, 5
                    poner(b)
                end
            end
        end
        -- local rg = PROF - 9   (antes)
        local rg = MUNDO.filaSalon()              -- el salon (lo hace MUNDO.ponerUltra)
        local g = nuevo("guardian", math.floor(COLS / 2) * T - 4, (rg + 1) * T - 8, 9)
        g.jefe, g.w, g.h = true, 8, 8
        bichos[#bichos + 1] = g                   -- el guardian siempre sale (aunque ya haya muchos)
    end
    -- CUEVA CORAZON: el REY CORAZON en su salon (gigante, 20 golpes)
    if PAISES[MUNDO.pais].cueva then
        local rr = SUP + ZONAS[4].hasta - 3
        local g = nuevo("reycorazon", math.floor(COLS / 2) * T - 4, rr * T - 8, 4)
        g.jefe, g.w, g.h = true, 8, 8
        bichos[#bichos + 1] = g
    end
    -- EL CENTRO DE LA GALAXIA: el AGUJERO NEGRO, el jefe final, en su salon
    if PAISES[MUNDO.pais].agujero then
        local rr = SUP + ZONAS[4].hasta - 3
        local g = nuevo("agujero", math.floor(COLS / 2) * T - 4, rr * T - 8, 4)
        g.jefe, g.w, g.h = true, 8, 8
        bichos[#bichos + 1] = g
    end
    -- MUNDO PERDIDO: el GUSANO REY en su salon del VOLCAN GIGANTE (30 golpes)
    if PA.gusano then
        local rr = SUP + ZONAS[4].hasta - 3
        local g = nuevo("gusanorey", math.floor(COLS / 2) * T - 4, rr * T - 8, 4)
        g.jefe, g.w, g.h, g.espera = true, 8, 8, 2
        bichos[#bichos + 1] = g
    end
    -- MUNDO PERDIDO: topos escondidos en la tierra y peces linterna en el agua (siempre salen, hasta 60)
    if EN.topos or EN.peces then
        local n = 0
        for r = SUP + 12, MUNDO.base - 12 do
            if not CUARTO[r - 1] and not CUARTO[r] and not CUARTO[r + 1] then
                local z = zonaDe(r - SUP)
                for c = 2, COLS - 1 do
                    local ch = mapa[r][c]
                    if n < 60 and EN.topos and (ch == "t" or ch == "l") and rnd() < EN.topos then
                        mapa[r][c] = "."   -- su hoyito
                        bichos[#bichos + 1] = nuevo("topo", (c - 1) * T + 1, (r - 1) * T + 1, z); n = n + 1
                    elseif n < 60 and EN.peces and ch == "w" and rnd() < EN.peces then
                        bichos[#bichos + 1] = nuevo("pez", (c - 1) * T + 1, (r - 1) * T + 1, z); n = n + 1
                    end
                end
            end
        end
    end
    -- ZONA MAXI (pedido de Maximo): MUCHOS enemigos fuertes (rayos que vuelan y titanes que te persiguen)
    if ZONAS[10] then
        local r10 = SUP + ZONAS[9].hasta + 2
        local n = 0
        for r = r10, PROF - 5 do
            for c = 2, COLS - 1 do
                if mapa[r][c] == "." and mapa[r - 1][c] == "." and rnd() < 0.2 and n < 300 then
                    local b
                    if not PASA[mapa[r + 1][c]] and rnd() < 0.5 then
                        b = nuevo("titan", (c - 1) * T + 1, (r - 1) * T + 1, 10)
                    else
                        b = nuevo("rayo", (c - 1) * T + 1, (r - 1) * T, 10)
                        b.y0, b.vx, b.w, b.h = b.y, (rnd() < 0.5 and -1 or 1) * 34, 7, 5
                    end
                    bichos[#bichos + 1] = b; n = n + 1   -- (siempre salen, aunque ya haya muchos)
                end
            end
        end
    end
    DIBUJO.sucio = true
end
--[[ antes: local PREMIO_BICHO = {bicho = 15, murcielago = 25, lava = 40, fantasma = 60} ]]
local PREMIO_BICHO = {bicho = 15, murcielago = 25, lava = 40, fantasma = 60}
for tipo, d in pairs(MUNDO.BICHOS) do PREMIO_BICHO[tipo] = d.premio end

-- ------------------------------------------------------------------ PAISES: cambiar de pais
do   -- (en bloques do...end: el archivo ya casi llega al limite de 200 variables locales)
local function llenar(dest, src)
    for k in pairs(dest) do dest[k] = nil end
    for k, v in ipairs(src) do dest[k] = v end
end
-- pone las zonas, minerales, reliquias, puestos y hondura del pais i (las tablas se rellenan:
-- todo el juego las sigue usando igual)
function MUNDO.ponerPais(i)
    i = entero(i, 1, #PAISES, 1)
    local P = PAISES[i]
    MUNDO.pais = i
    -- EL ESPACIO: las minas de los planetas son el doble de anchas (la camara se mueve a los lados)
    -- y cada planeta tiene su gravedad (en la LUNA y MARTE caes despacito; en JUPITER rapidisimo)
    COLS = P.ancho or 25
    MUNDO.grav = P.grav or 1
    MUNDO.camX = 0
    FONDO_MINA = P.fondo
    -- PROF = SUP + FONDO_MINA + 6   (antes: la mina acababa en la sala del corazon)
    MUNDO.base = SUP + FONDO_MINA + 6            -- la ultima fila de la mina de siempre
    PROF = MUNDO.base + P.ultra.filas            -- + las 4 zonas ultra hondas y la salida
    llenar(ZONAS, P.zonas); llenar(MIN, P.min); llenar(RELIQUIAS, P.reliquias); llenar(PUESTOS, P.puestos)
    for k in pairs(CUARTO) do CUARTO[k] = nil end
    for p = 1, #PUESTOS do for r = filaPuesto(p) - 4, filaPuesto(p) - 1 do CUARTO[r] = p end end
    -- for k, m in ipairs(MIN) do CUADRO[tostring(k)] = {...} end   (antes: solo 8 minerales con numero)
    for k, m in ipairs(MIN) do
        -- CUADRO[MUNDO.LETRA[k]] = {dureza = math.min(4, 1 + math.floor((k - 1) / 2)), nec = m.nec, mineral = k}   (antes)
        -- (pedido de Maximo) en los paises con boleto mas caro los minerales tardan mas en romperse
        -- CUADRO[MUNDO.LETRA[k]] = {dureza = math.min(4, 1 + math.floor((k - 1) / 2)) + math.floor((P.num - 1) / 4), nec = m.nec, mineral = k}   (antes)
        -- (EL ESPACIO: cada planeta un poquito mas duro que el anterior)
        local extra = P.espacio and (1 + math.floor(P.espacio / 3)) or math.floor((P.num - 1) / 4)
        CUADRO[MUNDO.LETRA[k]] = {dureza = math.min(4, 1 + math.floor((k - 1) / 2)) + extra, nec = m.nec, mineral = k}
        -- if k > 8 then CUADRO[MUNDO.LETRA[k]].ultra = k - 8; CUADRO[MUNDO.LETRA[k]].dureza = 4 end   (antes)
        if k > 8 then CUADRO[MUNDO.LETRA[k]].ultra = k - 8; CUADRO[MUNDO.LETRA[k]].dureza = (k - 8 >= 5) and 9 or 4 end   -- el MAXIUM es durisimo
    end
    -- MAXILANDIA: la roca pide taladro 7 y el granito taladro 9 (en los demas paises: 1 y 3, como siempre)
    -- (MINA DIFICIL: roca 8 y granito 10)
    -- (EL ESPACIO: como MAXILANDIA)
    CUADRO.r.nec = P.dificil and 8 or ((P.secreto or P.espacio) and 7 or 1)
    CUADRO.p.nec = P.dificil and 10 or ((P.secreto or P.espacio) and 9 or 3)
    for r = PROF + 1, #mapa do mapa[r] = nil end
    MUNDO.mec = P.mec or {}
    MUNDO.temblorT, MUNDO.temblorDura, MUNDO.celdasT = 30 + rnd() * 20, 0, 0
end
end
-- MEXICO usa la semilla de siempre; los demas una derivada
-- function MUNDO.semillaDe(i) return (i == 1) and save.semilla or ((save.semilla * 7 + i * 7919) % 99999989) end   (antes)
-- (con el numero de siempre del pais: las minas de los 8 de antes salen igualitas)
function MUNDO.semillaDe(i)
    local s = PAISES[i].sem
    return (s == 1) and save.semilla or ((save.semilla * 7 + s * 7919) % 99999989)
end
-- lo del pais actual se guarda en su lugar de la lista de paises
function MUNDO.guardarActual()
    local pp = save.paises[MUNDO.pais]
    pp.record, pp.puestos, pp.rel, pp.visto = save.record, save.puestos, save.reliquias, true
end
-- carga un mapa guardado (texto) si esta completo y sin letras raras
function MUNDO.mapaDeTexto(s)
    -- (antes: "[^%.trp~gcnbm12345678]"; ahora tambien los cuadros de los otros paises)
    -- if type(s) ~= "string" or #s ~= COLS * PROF or s:find("[^%.trp~gcnbm12345678akowlisve]") then return false end
    -- ZONAS ULTRA: tambien se aceptan los mapas de antes (sin zonas ultra): se les agregan abajo
    -- if type(s) ~= "string" or (#s ~= COLS * PROF and #s ~= COLS * MUNDO.base) or s:find("[^%.trp~gcnbm123456789ABCakowlisvexyzufh]") then return false end   (antes)
    -- ZONA MAXI: los mapas de antes (con 4 zonas ultra) se quedan con la mina de siempre y se les rehacen las zonas ultra
    -- if type(s) ~= "string" or s:find("[^%.trp~gcnbm123456789ABCDakowlisvexyzufhq]") then return false end   (antes, sin el HONGO "j")
    -- if type(s) ~= "string" or s:find("[^%.trp~gcnbm123456789ABCDakowlisvexyzufhqj]") then return false end   (antes, sin los cuadros de la 4.0)
    -- (4.0) + E COBRE ESPECIAL, L ESCALERA, T ANTORCHA, S SOPORTE y Z COFRE DOOMSITA
    if type(s) ~= "string" or s:find("[^%.trp~gcnbm123456789ABCDakowlisvexyzufhqjELTSZ]") then return false end
    local vieja = MUNDO.base + PAISES[MUNDO.pais].ultra.filasViejas
    if #s == COLS * vieja then s = s:sub(1, COLS * MUNDO.base) end
    -- y los de las versiones de la ZONA MAXI mas corta: tambien se quedan con su mina y se rehacen las zonas ultra
    if #s > COLS * MUNDO.base and #s ~= COLS * PROF and #s % COLS == 0 then s = s:sub(1, COLS * MUNDO.base) end
    if #s ~= COLS * PROF and #s ~= COLS * MUNDO.base then return false end
    local filas = #s / COLS
    for r = 1, filas do
        mapa[r] = {}
        local fila = s:sub((r - 1) * COLS + 1, r * COLS)
        for c = 1, COLS do mapa[r][c] = fila:sub(c, c) end
    end
    for r = filas + 1, #mapa do mapa[r] = nil end
    if filas < PROF then MUNDO.ponerUltra(MUNDO.semillaDe(MUNDO.pais)) end
    return true
end
-- desbloquear: el pais 1 siempre; los demas cuando llegaste al NUCLEO (zona 5) del anterior
function MUNDO.recordDe(i) return (i == MUNDO.pais) and save.record or save.paises[i].record end
-- PAIS SECRETO: PUNTA MAXI + todas las mejoras al maximo + haber cruzado la ZONA MAXI
-- CORAZONES: cuantos paises ya te dieron su corazon (la CUEVA CORAZON no cuenta)
function MUNDO.cuentaCorazones()
    local n, t = 0, 0
    -- (EL ESPACIO no cuenta: son los 14 de la Tierra)
    -- for i, P in ipairs(PAISES) do if not P.cueva and not P.espacio then ... end end   (antes; el MUNDO PERDIDO tampoco cuenta: siguen siendo 14)
    for i, P in ipairs(PAISES) do if not P.cueva and not P.espacio and not P.nuevo then t = t + 1; if save.paises[i].corazon then n = n + 1 end end end
    return n, t
end
function MUNDO.todosCorazones() local n, t = MUNDO.cuentaCorazones(); return n == t end
-- (Maximo: en la LUNA decia "CORAZONES DE PAISES 14/14") en el espacio se cuentan los de los planetas
function MUNDO.cuentaCorazonesEspacio()
    local n, t = 0, 0
    for i, P in ipairs(PAISES) do if P.espacio then t = t + 1; if save.paises[i].corazon then n = n + 1 end end end
    return n, t
end
function MUNDO.secretoListo()
    if not (save.puntas.maxi and save.cruceMaxi) then return false end
    -- for _, m in ipairs(MEJORAS) do if (save[m.id] or 1) < maxNivel(m) then return false end end   (antes)
    -- (los niveles nuevos del taladro y la mejora LASER no se piden para el PAIS SECRETO)
    for _, m in ipairs(MEJORAS) do if (save[m.id] or 1) < (m.secreto or maxNivel(m)) then return false end end
    return true
end
function MUNDO.desbloqueado(i)
    if i <= 1 then return true end
    -- MUNDO PERDIDO: se abre al llegar al NUCLEO del lugar de antes (el primero: la ANTARTIDA)
    if PAISES[i] and PAISES[i].nuevo then local A = PAISES[i].desde; return save.paises[i].visto or save.boletos[i] or MUNDO.recordDe(A) >= PAISES[A].meta end
    if PAISES[i] and PAISES[i].cueva then return save.paises[i].visto or MUNDO.todosCorazones() end   -- CUEVA CORAZON
    if PAISES[i] and PAISES[i].espacio then return save.paises[i].visto or save.boletos[i] or MUNDO.abiertoEspacio(i) end   -- EL ESPACIO
    if PAISES[i] and PAISES[i].secreto then return save.paises[i].visto or save.boletos[i] or MUNDO.secretoListo() end
    -- MINA DIFICIL: se abre al TERMINAR MAXILANDIA (su medalla: cruzaste todo su planeta)
    if PAISES[i] and PAISES[i].dificil then return save.paises[i].visto or save.boletos[i] or save.paises[MUNDO.POS[13]].medalla == true end
    -- 12 PAISES: si ya fuiste o ya tenias el boleto, sigue abierto (aunque antes haya un pais nuevo)
    if i > #PAISES then return MUNDO.recordDe(i - 1) >= PAISES[i - 1].meta end   -- (despues del ultimo no hay pais)
    if save.paises[i].visto or save.boletos[i] then return true end
    return MUNDO.recordDe(i - 1) >= PAISES[i - 1].meta
end

-- EL ESPACIO: la LUNA se abre con la PUNTA MAXI; cada planeta al llegar al NUCLEO del anterior
-- (en cualquiera de sus 2 regiones); la region 2 al llegar al NUCLEO de la region 1
function MUNDO.abiertoEspacio(i)
    local P = PAISES[i]
    if P.region == 2 then return MUNDO.recordDe(i - 1) >= PAISES[i - 1].meta end
    if P.espacio == 1 then return save.puntas.maxi == true end
    for q = 1, #PAISES do
        local A = PAISES[q]
        if A.espacio == P.espacio - 1 and MUNDO.recordDe(q) >= A.meta then return true end
    end
    return false
end
-- la pista de como abrirlo (2 renglones)
function MUNDO.pistaEspacio(i)
    local P = PAISES[i]
    if P.region == 2 then
        local A = PAISES[i - 1]
        return "PARA IR: LLEGA A " .. A.zonas[5].nombre, "EN " .. A.nombre .. ": " .. A.meta .. " M"
    end
    -- if P.espacio == 1 then return "PARA IR A LA LUNA NECESITAS", "LA PUNTA MAXI Y 15 MAXIUM" end   (antes)
    if P.espacio == 1 then return "PARA IR A LA LUNA NECESITAS", "LA PUNTA MAXI Y " .. ((P.cohete and P.cohete.n) or 30) .. " MAXIUM" end
    if P.espacio <= 9 then return "PRIMERO LLEGA AL NUCLEO DE", MUNDO.CUERPOS[P.espacio - 1] .. ", EN UNA DE SUS REGIONES" end
    return "PRIMERO LLEGA AL NUCLEO DE", MUNDO.CUERPOS[P.espacio - 1]
end
function MUNDO.nTierra()
    local n = 0
    for _, P in ipairs(PAISES) do if not P.espacio then n = n + 1 end end
    return n
end
-- ya fuiste a ese planeta (a cualquiera de sus regiones)?
function MUNDO.cuerpoVisto(k)
    for i, P in ipairs(PAISES) do if P.espacio == k and save.paises[i].visto then return true end end
    return false
end
-- aqui falta la herramienta del espacio? (la de este planeta o una de mas lejos)
function MUNDO.faltaHerr()
    local P = PAISES[MUNDO.pais]
    return P ~= nil and P.espacio ~= nil and MUNDO.herrDe(save.punta) < math.min(MUNDO.HERR_MAX, P.espacio)
end
function MUNDO.herrNombre()
    local k = math.min(MUNDO.HERR_MAX, PAISES[MUNDO.pais].espacio or 1)
    for _, p in ipairs(PUNTAS) do if p.espacio == k then return p.nombre end end
    return "LA HERRAMIENTA"
end
-- ya tienes (aunque no la traigas puesta) una herramienta que sirve aqui?
function MUNDO.tienesHerr()
    local k = math.min(MUNDO.HERR_MAX, PAISES[MUNDO.pais].espacio or 1)
    for _, p in ipairs(PUNTAS) do if p.espacio and p.espacio >= k and save.puntas[p.id] then return true end end
    return false
end
-- cuantos materiales le faltan a los cohetes que no has comprado (para guardarlos al vender)
function MUNDO.faltaMat(nombre)
    local falta = 0
    for i, P in ipairs(PAISES) do
        if P.cohete and P.cohete.nombre == nombre and not save.boletos[i] then falta = falta + P.cohete.n end
    end
    return math.max(0, falta - ((save.mat or {})[nombre] or 0))
end

-- lo especial de cada pais, encima de la mina normal (usa el mismo generador: siempre sale igual)
function MUNDO.generarExtra(al, mancha)
    local P = PAISES[MUNDO.pais]
    local mec = P.mec
    local z4 = P.zonas[4].hasta
    -- CUEVA CORAZON: muchas vasijas de corazones (monedas) y cofres; y el salon del REY CORAZON
    if mec.tesoros then
        for r = SUP + 2, SUP + P.fondo do
            for c = 1, COLS do
                local x = al()
                if (mapa[r][c] == "t" or mapa[r][c] == "r") and not CUARTO[r] then
                    if x < 0.035 then mapa[r][c] = "o" elseif x < 0.039 then mapa[r][c] = "h" end
                end
            end
        end
    end
    if mec.rey then
        local rr = SUP + z4 - 3
        for r = rr - 4, rr do for c = 3, COLS - 2 do if mapa[r][c] ~= "m" and not CUARTO[r] then mapa[r][c] = "." end end end
        for c = 3, COLS - 2 do if mapa[rr + 1][c] == "." or mapa[rr + 1][c] == "~" then mapa[rr + 1][c] = "r" end end
    end
    local function cada(fn)
        -- for r = SUP + 3, PROF - 12 do   (antes; ahora la mina de siempre acaba en MUNDO.base)
        for r = SUP + 3, MUNDO.base - 12 do
            local m = r - SUP
            local z = zonaDe(m)
            local fila = mapa[r]
            for c = 1, COLS do fn(fila, c, r, m, z) end
        end
    end
    -- mas granito en los paises dificiles
    -- local duro = (P.num - 1) * 0.012   (antes, con 8 paises)
    local duro = (P.num - 1) * 0.0075
    cada(function(fila, c, r, m, z)
        local ch = fila[c]
        if z >= 2 and (ch == "t" or ch == "r") and al() < duro then fila[c] = "p" end
    end)
    if mec.arena then   -- arena arriba (se cae)
        cada(function(fila, c, r, m, z)
            if fila[c] == "t" and ((z == 1 and al() < 0.55) or (z == 2 and al() < 0.25)) then fila[c] = "a" end
        end)
    end
    if mec.tumbas then  -- tumbas: cuartos de ladrillo con vasijas de tesoro
        for k = 1, 9 do
            local m = al(25, z4 - 10)
            local r0, c0 = SUP + m, al(1, COLS - 10)
            for r = r0, r0 + 5 do for c = c0, c0 + 9 do
                local orilla = r == r0 or r == r0 + 5 or c == c0 or c == c0 + 9
                mapa[r][c] = orilla and "k" or "."
            end end
            mapa[r0 + 4][c0 + 5] = "o"
            for q = 1, al(1, 3) do mapa[r0 + 4][c0 + al(1, 8)] = "o" end
            if al() < 0.5 then mapa[r0 + 2][c0] = "." ; mapa[r0 + 3][c0] = "." end   -- puerta
        end
    end
    if mec.agua then    -- lodo y bolsas de agua
        cada(function(fila, c, r, m, z)
            local ch = fila[c]
            if z <= 3 and (ch == "t" or ch == "r") and al() < ((z == 2) and 0.3 or 0.1) then fila[c] = "l" end
        end)
        for k = 1, 40 do
            local m = al(15, z4)
            local r0, c0, rad = SUP + m, al(2, COLS - 1), al(1, 2)
            mancha(r0, c0, rad, ".", true)
            for r = r0, r0 + rad do for c = c0 - rad, c0 + rad do
                if mapa[r] and mapa[r][c] == "." and r > SUP + 3 then mapa[r][c] = "w" end
            end end
        end
    end
    if mec.hielo then   -- hielo que resbala
        cada(function(fila, c, r, m, z)
            local ch = fila[c]
            local p = (P.id == "antartida") and ((z <= 3) and 0.35 or 0.12) or ((z == 1) and 0.08 or ((z <= 3) and 0.25 or 0.05))
            if (ch == "t" or ch == "r") and al() < p then fila[c] = "i" end
        end)
    end
    if mec.temblor then -- rocas sueltas en los techos de las cuevas
        cada(function(fila, c, r, m, z)
            if (fila[c] == "r" or fila[c] == "t" or fila[c] == "i") and mapa[r + 1][c] == "." and al() < 0.45 then fila[c] = "s" end
        end)
    end
    if mec.vapor then   -- respiraderos en el piso de las cuevas
        cada(function(fila, c, r, m, z)
            if z >= 2 and fila[c] ~= "." and mapa[r - 1][c] == "." and al() < 0.12 then fila[c] = "v" end
        end)
    end
    if mec.geodas then  -- geodas escondidas
        cada(function(fila, c, r, m, z)
            if z >= 2 and (fila[c] == "r" or fila[c] == "p") and al() < 0.012 then fila[c] = "e" end
        end)
    end
    -- MUNDO PERDIDO: hongos saltarines en el piso de las cuevas (ISLA DE HONGOS)
    if mec.hongos then
        cada(function(fila, c, r, m, z)
            local ch = fila[c]
            if z <= 5 and (ch == "t" or ch == "r" or ch == "l" or ch == "p") and mapa[r - 1][c] == "." and al() < 0.5 then fila[c] = "j" end
        end)
    end
    -- MUNDO PERDIDO: muchisima agua, tambien en lo hondo (FOSA DEL OCEANO)
    if mec.mar then
        for k = 1, 90 do
            local m = al(10, P.fondo - 20)
            local r0, c0, rad = SUP + m, al(2, COLS - 1), al(1, 3)
            mancha(r0, c0, rad, ".", true)
            for r = r0, r0 + rad do for c = c0 - rad, c0 + rad do
                if mapa[r] and mapa[r][c] == "." and r > SUP + 3 and not CUARTO[r] then mapa[r][c] = "w" end
            end end
        end
    end
end

-- ZONAS ULTRA HONDAS: se hacen abajo de la sala del corazon (filas MUNDO.base+1 hasta PROF).
-- Tiene su propio generador: a las partidas de antes se les agregan igualitas.
-- la fila del salon del GUARDIAN ECLIPSE: al fondo de la ZONA ECLIPSE (arriba de la ZONA MAXI)
function MUNDO.filaSalon() return SUP + ZONAS[9].hasta - 6 end
function MUNDO.ponerUltra(semilla)
    local P = PAISES[MUNDO.pais]
    local g = love.math.newRandomGenerator((semilla or 1) + 4242)
    local function al(a, b) if a then return g:random(a, b) end return g:random() end
    local base = MUNDO.base
    -- la roca del fondo de antes ya no es "irrompible": es roca del MANTO PROFUNDO
    for r = base - 6, base do for c = 1, COLS do if mapa[r][c] == "b" then mapa[r][c] = "x" end end end
    -- local ROCA = {"x", "y", "z", "u"}   (antes, sin la ZONA MAXI)
    local ROCA = {"x", "y", "z", "u", "q"}
    local salida = PROF - 3   -- la fila de "la otra cara del planeta"
    for r = base + 1, PROF do
        mapa[r] = {}
        local m = r - SUP
        local z = zonaDe(m)
        -- local u = math.max(1, math.min(4, z - 5))   (antes)
        local u = math.max(1, math.min(5, z - 5))
        local eclipse = (u == 4)
        local maxi = (u == 5)
        for c = 1, COLS do
            local ch = ROCA[u]
            if r > salida then ch = "b"
            elseif r == salida then ch = "f"
            else
                -- minerales (en la ZONA ECLIPSE hay muchisimos) y algunos de los mejores del pais
                local x = al()
                -- if x < (eclipse and 0.2 or 0.085) then   (antes)
                if x < ((eclipse or maxi) and 0.2 or 0.085) then
                    local total, cand = 0, {}
                    for i = 7, #MIN do
                        local mi = MIN[i]
                        if m >= mi.desde and m <= mi.hasta then cand[#cand + 1] = i; total = total + mi.peso end
                    end
                    local tiro = al() * total
                    for _, i in ipairs(cand) do
                        tiro = tiro - MIN[i].peso
                        if tiro <= 0 then ch = MUNDO.LETRA[i]; break end
                    end
                elseif (eclipse or maxi) and x < 0.215 then ch = "h"   -- cofres del tesoro eclipse
                end
                -- la puerta de la ZONA ECLIPSE: 2 filas enteras que solo rompe la PUNTA ECLIPSE
                if eclipse and m < ZONAS[8].hasta + 2 then ch = "u" end
                -- la puerta de la ZONA MAXI: 2 filas enteras que solo rompe la PUNTA MAXI
                if maxi and m < ZONAS[9].hasta + 2 then ch = "q" end
            end
            mapa[r][c] = ch
        end
    end
    -- cuevas dentro de cada zona (nunca en las 2 filas de arriba de la ZONA ECLIPSE: es una puerta cerrada)
    local L = P.ultra.L
    local function hueco(r0, c0, rad, ch)
        local u0 = zonaDe(r0 - SUP)
        for r = r0 - rad, r0 + rad do for c = c0 - rad, c0 + rad do
            if r > base + 2 and r < salida - 1 and c >= 1 and c <= COLS and (r - r0) ^ 2 + (c - c0) ^ 2 <= rad * rad + 1
                and zonaDe(r - SUP) == u0 and not MUNDO.MINDE[mapa[r][c]] and mapa[r][c] ~= "h" then
                local zr = zonaDe(r - SUP)
                -- if not (zr == 9 and r - SUP < ZONAS[8].hasta + 2) then mapa[r][c] = ch end   (antes)
                if not (zr == 9 and r - SUP < ZONAS[8].hasta + 2) and not (zr == 10 and r - SUP < ZONAS[9].hasta + 2) then mapa[r][c] = ch end
            end
        end end
    end
    -- for k = 1, math.floor(36 * P.esc) do hueco(base + al(3, 4 * L - 4), ...)   (antes: 4 zonas)
    for k = 1, math.floor(45 * P.esc) do
        hueco(base + al(3, P.ultra.E - 4), al(2, COLS - 1), al(1, 3), ".")   -- (antes hasta 4 * L - 4)   -- (antes hasta 5 * L - 4)
    end
    for k = 1, math.floor(10 * P.esc) do   -- lava en el manto y el corazon del planeta
        hueco(base + al(3, 2 * L), al(1, COLS), al(0, 1), "~")
    end
    -- for k = 1, math.floor(22 * P.esc) do hueco(base + al(4 * L + 6, 5 * L - 2), ...)   (antes: la ZONA MAXI media L)
    for k = 1, math.floor(132 * P.esc) do   -- ZONA MAXI (antes 66): cuevas grandes (ahi viven sus muchos enemigos)
        hueco(base + al(P.ultra.E + 6, P.ultra.E + P.ultra.LM - 2), al(3, COLS - 2), al(2, 3), ".")
    end
    for k = 1, math.floor(72 * P.esc) do   -- ZONA MAXI: lava (antes 36) escondida (sin puestos para curarte)
        hueco(base + al(P.ultra.E + 4, P.ultra.E + P.ultra.LM - 2), al(1, COLS), al(0, 1), "~")
    end
    -- en la ZONA ECLIPSE: el salon del GUARDIAN (un hueco grande cerca del fondo)
    -- local rg = salida - 6   (antes; ahora la ZONA MAXI esta abajo: el salon queda al fondo de la ECLIPSE)
    local rg = MUNDO.filaSalon()
    for r = rg - 3, rg + 1 do for c = 6, COLS - 5 do mapa[r][c] = "." end end
    for c = 6, COLS - 5 do mapa[rg + 2][c] = "u" end
    MUNDO.salon = rg
    -- reliquias de las zonas ultra
    for i, rl in ipairs(RELIQUIAS) do
        if rl.m >= FONDO_MINA then
            local r, c = SUP + rl.m + al(0, 3), al(2, COLS - 1)
            for _, pm in ipairs(PUESTOS) do if r >= SUP + pm - 4 and r <= SUP + pm + 2 then r = SUP + pm + 3 end end
            r = math.min(r, salida - 2)
            mapa[r][c] = "c"
            reliquiaEn[r .. "," .. c] = i
        end
    end
    DIBUJO.sucio = true
end

local function cargarGuardado()
    save = porDefecto()
    MUNDO.todos = false
    MUNDO.ponerPais(1)
    local ok, d = false, nil
    if love.filesystem.getInfo("partida.lua") then
        ok, d = pcall(function() return love.filesystem.load("partida.lua")() end)
    end
    if ok and type(d) == "table" then
        -- PAISES: las partidas viejas no tienen "pais": son de MEXICO
        --[[ antes: por el lugar en la lista
        MUNDO.ponerPais(entero(d.pais, 1, #PAISES, 1))
        if type(d.boletos) == "string" then
            for i = 2, #PAISES do save.boletos[i] = d.boletos:sub(i, i) == "1" end
        end
        ]]
        -- 12 PAISES: la partida guarda el numero de siempre de cada pais ("sem")
        MUNDO.ponerPais(MUNDO.POS[entero(d.pais, 1, #PAISES, 1)])
        if type(d.boletos) == "string" then
            for s = 2, #PAISES do save.boletos[MUNDO.POS[s]] = d.boletos:sub(s, s) == "1" end
        end
        if type(d.paises) == "string" then
            local s = 0
            for parte in (d.paises .. ";"):gmatch("([^;]*);") do
                s = s + 1
                if s > #PAISES then break end
                local i = MUNDO.POS[s]
                -- local rec, pue, rel, vis = parte:match("^(%d+):(%d+):([01]*):([01])$")   (antes, sin medalla)
                -- local rec, pue, rel, vis, med = parte:match("^(%d+):(%d+):([01]*):([01]):?([01]?)$")   (antes, sin corazon)
                local rec, pue, rel, vis, med, cor = parte:match("^(%d+):(%d+):([01]*):([01]):?([01]?):?([01]?)$")
                if rec then
                    local pp = save.paises[i]
                    -- pp.record = entero(tonumber(rec), 0, PAISES[i].fondo, 0)   (antes: hasta el corazon)
                    pp.record = entero(tonumber(rec), 0, PAISES[i].fondo + 6 + PAISES[i].ultra.filas, 0)
                    -- pp.puestos = entero(tonumber(pue), 0, 4, 0)   (antes: 4 puestos)
                    pp.puestos = entero(tonumber(pue), 0, #PAISES[i].puestos, 0)
                    pp.medalla = (med == "1")
                    -- partidas de antes: si ya pasaste la sala del corazon, ese corazon ya era tuyo
                    if cor == "" then pp.corazon = pp.record > PAISES[i].fondo + 2 else pp.corazon = (cor == "1") end
                    for k = 1, #PAISES[i].reliquias do pp.rel[k] = rel:sub(k, k) == "1" end
                    pp.visto = (vis == "1") or i == 1
                end
            end
        end
        save.paises[MUNDO.pais].visto = true
        save.reliquias = save.paises[MUNDO.pais].rel
        -- save.dinero = entero(d.dinero, 0, 99999999, 0)   (antes)
        save.dinero = entero(d.dinero, 0, DIN_MAX, 0)
        -- save.record = entero(d.record, 0, FONDO_MINA, 0)   (antes: hasta el corazon)
        save.record = entero(d.record, 0, PROF - SUP, 0)
        save.corazones = entero(d.corazones, 0, 999, 0)
        save.semilla = entero(d.semilla, 0, 99999999, save.semilla)
        save.dinamita = entero(d.dinamita, 0, 9, 1)
        save.teleporte = entero(d.teleporte, 0, 5, 0)
        save.total = entero(d.total, 0, DIN_MAX, 0)
        if type(d.sonido) == "boolean" then save.sonido = d.sonido end
        -- for _, m in ipairs(MEJORAS) do save[m.id] = entero(d[m.id], 1, 6, 1) end   (antes: maximo 6 niveles)
        for _, m in ipairs(MEJORAS) do save[m.id] = entero(d[m.id], 1, maxNivel(m), 1) end
        save.derrotados = entero(d.derrotados, 0, 9999999, 0)
        save.botiquin = entero(d.botiquin, 0, 5, 0)
        save.bidon = entero(d.bidon, 0, 5, 0)
        save.escudo = entero(d.escudo, 0, 3, 0)
        save.pistola = entero(d.pistola, 0, 1, 0)
        -- MUNDO PERDIDO (las partidas de antes no lo tienen: todo en 0)
        for _, k in ipairs({"escopeta", "bumeran", "congelador", "bazuca"}) do save[k] = entero(d[k], 0, 1, 0) end
        if type(d.arma) == "string" and MUNDO.ARMAS[d.arma] then save.arma = d.arma end
        save.gusano = (d.gusano == true)
        -- (3.0) las partidas de antes no lo tienen: 0 DOOMSDAY y la skin CLASICA
        save.doomsday = entero(d.doomsday, 0, 9999, 0)
        save.skin = entero(d.skin, 1, 99, 1)
        save.doomsita = entero(d.doomsita, 0, 99999, 0)   -- (3.0) DOOMSITA (las viejas: 0)
        save.dsTotal = entero(d.dsTotal, 0, 9999999, 0)   -- (3.0) LOGROS
        save.meteoros = entero(d.meteoros, 0, 9999999, 0)
        -- (4.0) las partidas de antes no lo traen: sus minas reciben el COBRE ESPECIAL una vez
        save.cobreSem = (type(d.cobreSem) == "string" and d.cobreSem:match("^[%d|]*$")) and d.cobreSem or ""
        -- save.puestos = entero(d.puestos, 0, 4, 0)   (antes: 4 puestos; ahora hay uno en el MANTO PROFUNDO)
        save.puestos = entero(d.puestos, 0, #PUESTOS, 0)
        save.medallas = entero(d.medallas, 0, 999, 0)
        save.cruceMaxi = (d.cruceMaxi == true)
        save.agujero = (d.agujero == true)
        if type(d.mat) == "string" then
            for nombre, n in d.mat:gmatch("([^=|]+)=(%d+)") do save.mat[nombre] = entero(tonumber(n), 0, 9999, 0) end
        end
        save.desc, save.compras = {}, {}
        if type(d.desc) == "string" then for nombre in d.desc:gmatch("[^|]+") do save.desc[nombre] = true end end
        if type(d.compras) == "string" then
            for nombre, n in d.compras:gmatch("([^=|]+)=(%d+)") do save.compras[nombre] = entero(tonumber(n), 0, 9999, 0) end
        end
        MUNDO.todos = MUNDO.todosCorazones()   -- ROBOT DE CORAZONES y PUNTA CORAZON
        if MUNDO.todos then save.puntas.corazon = true end
        if type(d.puntas) == "string" then
            for i, p in ipairs(PUNTAS) do if d.puntas:sub(i, i) == "1" then save.puntas[p.id] = true end end
        end
        local ip = entero(d.punta, 1, #PUNTAS, 1)
        if save.puntas[PUNTAS[ip].id] then save.punta = PUNTAS[ip].id end
        if type(d.carga) == "string" then
            local i = 0
            -- for v in d.carga:gmatch("%d+") do i = i + 1; if i <= #MIN then save.carga[i] = entero(tonumber(v), 0, 99, 0) end end
            for v in d.carga:gmatch("%d+") do i = i + 1; if i <= #MIN then save.carga[i] = entero(tonumber(v), 0, 999, 0) end end
        end
        if type(d.reliquias) == "string" then
            for i = 1, #RELIQUIAS do save.reliquias[i] = d.reliquias:sub(i, i) == "1" end
        end
        -- el mapa se revisa letra por letra: si esta danado se hace una mina nueva
        -- if type(d.mapa) == "string" and #d.mapa == COLS * PROF and not d.mapa:find("[^%.trp~gcnb12345678]") then   (antes: sin metal "m")
        --[[ antes: el mapa se leia aqui mismo (ahora MUNDO.mapaDeTexto, que tambien conoce los cuadros de los paises)
        if type(d.mapa) == "string" and #d.mapa == COLS * PROF and not d.mapa:find("[^%.trp~gcnbm12345678]") then
            for r = 1, PROF do
                mapa[r] = {}
                local fila = d.mapa:sub((r - 1) * COLS + 1, r * COLS)
                for c = 1, COLS do mapa[r][c] = fila:sub(c, c) end
            end
        ]]
        save.paises[MUNDO.pais].record, save.paises[MUNDO.pais].puestos = save.record, save.puestos
        if MUNDO.mapaDeTexto(d.mapa) then
            tallarPuestos()   -- las minas guardadas antes tambien reciben sus puestos
            buscarReliquias()
            soltarBichos()
            return
        end
    end
    -- generarMina(save.semilla)   (antes: un solo pais)
    generarMina(MUNDO.semillaDe(MUNDO.pais))
    soltarBichos()
end

-- ------------------------------------------------------------------ dibujos de los cuadros (se hacen una vez al empezar)
local ATLAS, QUAD, lote
--[[ antes: las mismas texturas en todas las zonas (solo cambiaba el color)
local TIPOS = {"t", "r", "p", "~", "g", "c", "n", "b", "1", "2", "3", "4", "5", "6", "7", "8", "hueco"}

local function crearAtlas()
    local id = love.image.newImageData(#TIPOS * T, #ZONAS * 3 * T)
    local g = love.math.newRandomGenerator(7)
    local function px(x, y, c, k)
        k = k or 1
        id:setPixel(x, y, math.min(1, c[1] * k), math.min(1, c[2] * k), math.min(1, c[3] * k), 1)
    end
    QUAD = {}
    for ti, tipo in ipairs(TIPOS) do
        QUAD[tipo] = {}
        for z = 1, #ZONAS do
            QUAD[tipo][z] = {}
            local ZZ = ZONAS[z]
            for v = 1, 3 do
                local ox, oy = (ti - 1) * T, ((z - 1) * 3 + v - 1) * T
                local function base(c, varia)
                    for y = 0, T - 1 do for x = 0, T - 1 do px(ox + x, oy + y, c, 1 - varia / 2 + g:random() * varia) end end
                end
                if tipo == "t" or tonumber(tipo) or tipo == "c" then
                    base(ZZ.tierra, 0.18)
                    for k = 1, 3 do px(ox + g:random(0, 7), oy + g:random(0, 7), ZZ.tierra, 0.65) end
                    px(ox + g:random(0, 7), oy + g:random(0, 7), ZZ.tierra, 1.3)
                elseif tipo == "r" or tipo == "g" then
                    base(ZZ.roca, 0.12)
                    for x = 0, 7 do px(ox + x, oy + 7, ZZ.roca, 0.7); px(ox + 7, oy + x, ZZ.roca, 0.75) end
                    for x = 0, 6 do px(ox + x, oy, ZZ.roca, 1.25); px(ox, oy + x, ZZ.roca, 1.2) end
                    local cx = g:random(2, 5)
                    px(ox + cx, oy + 3, ZZ.roca, 0.6); px(ox + cx + 1, oy + 4, ZZ.roca, 0.6)
                elseif tipo == "p" then
                    base({0.32, 0.31, 0.36}, 0.1)
                    for k = 1, 6 do px(ox + g:random(1, 6), oy + g:random(1, 6), {0.62, 0.6, 0.68}) end
                    for x = 0, 7 do px(ox + x, oy + 7, {0.16, 0.15, 0.2}); px(ox + 7, oy + x, {0.16, 0.15, 0.2}) end
                    for x = 0, 6 do px(ox + x, oy, {0.45, 0.44, 0.5}) end
                elseif tipo == "~" then
                    for y = 0, 7 do for x = 0, 7 do
                        local o = math.sin((x + v * 3) * 0.9 + y * 0.5)
                        px(ox + x, oy + y, (o > 0.3) and {1, 0.75, 0.15} or {0.95, 0.35, 0.05}, 0.9 + g:random() * 0.15)
                    end end
                elseif tipo == "b" then
                    base({0.1, 0.08, 0.14}, 0.2)
                    for k = 1, 4 do px(ox + g:random(0, 7), oy + g:random(0, 7), {0.25, 0.15, 0.35}) end
                elseif tipo == "n" then
                    for y = 0, 7 do for x = 0, 7 do
                        local d = math.abs(x - 3.5) + math.abs(y - 3.5)
                        local cc = ARCOIRIS[(math.floor(x + y + v) % 6) + 1]
                        px(ox + x, oy + y, (d < 4.5) and cc or {0.25, 0.25, 0.32}, (d < 2) and 1.4 or 1)
                    end end
                elseif tipo == "hueco" then
                    base(ZZ.hueco, 0.25)
                end
                if tipo == "g" then   -- burbujas de gas verdes
                    for k = 1, 3 do
                        local x, y = g:random(1, 5), g:random(1, 5)
                        px(ox + x, oy + y, {0.45, 0.95, 0.3}); px(ox + x + 1, oy + y, {0.3, 0.7, 0.2})
                    end
                elseif tonumber(tipo) then   -- piedritas brillantes del mineral
                    local mc = MIN[tonumber(tipo)].col
                    local pos = {{1, 1}, {4, 2}, {2, 4}, {5, 5}}
                    for k = 1, 4 do
                        local x, y = pos[k][1] + ((v + k) % 2), pos[k][2]
                        px(ox + x, oy + y, mc, 0.75); px(ox + x + 1, oy + y, mc); px(ox + x, oy + y + 1, mc, 0.6)
                        px(ox + x + 1, oy + y + 1, mc, 0.85)
                    end
                    px(ox + pos[v][1] + 1, oy + pos[v][2], {1, 1, 1})
                elseif tipo == "c" then   -- cofre
                    for y = 2, 6 do for x = 1, 6 do px(ox + x, oy + y, {0.55, 0.32, 0.12}, (y == 2) and 1.3 or 1) end end
                    for x = 1, 6 do px(ox + x, oy + 4, {0.35, 0.2, 0.08}) end
                    px(ox + 3, oy + 4, {1, 0.85, 0.2}); px(ox + 4, oy + 4, {1, 0.85, 0.2}); px(ox + 3, oy + 5, {1, 0.85, 0.2})
                end
                QUAD[tipo][z][v] = love.graphics.newQuad(ox, oy, T, T, #TIPOS * T, #ZONAS * 3 * T)
            end
        end
    end
    ATLAS = love.graphics.newImage(id)
    ATLAS:setFilter("nearest", "nearest")
    lote = love.graphics.newSpriteBatch(ATLAS, 30 * COLS, "stream")
end
]]
-- AHORA: cada zona tiene su propia textura (tierra con piedritas y raices, roca en capas,
-- cristales, basalto con grietas de lava, nucleo con venas que brillan), cada mineral su forma,
-- piso de METAL reforzado y sombras en las orillas de los huecos (se dibujan una sola vez).
-- local TIPOS = {"t", "r", "p", "~", "g", "c", "n", "b", "1", "2", "3", "4", "5", "6", "7", "8", "hueco", "m"}   (antes: sin los cuadros de los paises)
-- El atlas se hace SOLO para el pais donde estas (al viajar se rehace): asi es chiquito.
--[[ antes: sin las zonas ultra hondas
local TIPOS = {"t", "r", "p", "~", "g", "c", "n", "b", "1", "2", "3", "4", "5", "6", "7", "8", "hueco", "m",
    "a", "k", "o", "w", "l", "i", "s", "v", "e"}
]]
--[[ antes: sin la ZONA MAXI
local TIPOS = {"t", "r", "p", "~", "g", "c", "n", "b", "1", "2", "3", "4", "5", "6", "7", "8", "hueco", "m",
    "a", "k", "o", "w", "l", "i", "s", "v", "e", "x", "y", "z", "u", "f", "h", "9", "A", "B", "C"}
]]
--[[ antes: sin el HONGO SALTARIN
local TIPOS = {"t", "r", "p", "~", "g", "c", "n", "b", "1", "2", "3", "4", "5", "6", "7", "8", "hueco", "m",
    "a", "k", "o", "w", "l", "i", "s", "v", "e", "x", "y", "z", "u", "f", "h", "9", "A", "B", "C", "q", "D"}
]]
local TIPOS = {"t", "r", "p", "~", "g", "c", "n", "b", "1", "2", "3", "4", "5", "6", "7", "8", "hueco", "m",
    "a", "k", "o", "w", "l", "i", "s", "v", "e", "x", "y", "z", "u", "f", "h", "9", "A", "B", "C", "q", "D", "j"}
local function crearAtlas()
-- formas de los minerales: o = orilla oscura, c = color, h = brillo, d = sombra
local FORMA = {
    pepita = {".oo.", "ohco", "ocdo", ".oo."},
    chica  = {"hc", "cd"},
    veta   = {"oh...", ".occ.", "..cdo"},
    prisma = {".o.", "ohc", "ocd", "ocd", ".o."},
    rombo  = {"..o..", ".ohc.", "ohccd", ".ocd.", "..o.."},
    brillo = {".ooooo.", "ohhcccd", ".ocdcd.", "..ocd..", "...o..."},
    estrella = {"...h...", "..ohc..", "hhcccdd", "..ocd..", ".o...o."},
    corazon  = {".hc.cc.", "hhccccd", "occcccd", ".occcd.", "..ocd..", "...d..."},
    anillo   = {".ohcc.", "oh..cd", "oc..cd", ".occd."},
}
local MIN_FORMAS = {
    {{"pepita", 0, 0}, {"pepita", 4, 4}, {"chica", 5, 0}},                    -- cobre: pepitas
    {{"veta", 0, 1}, {"veta", 3, 4}},                                        -- hierro: vetas
    {{"chica", 1, 1}, {"chica", 5, 2}, {"chica", 2, 5}, {"chica", 6, 6}},     -- plata: escamas
    {{"pepita", 0, 1}, {"pepita", 3, 4}, {"chica", 6, 0}},                    -- oro: pepitas
    {{"prisma", 1, 0}, {"prisma", 4, 3}},                                    -- esmeralda: prismas
    {{"rombo", 0, 0}, {"rombo", 3, 3}},                                      -- rubi
    {{"brillo", 0, 1}},                                                      -- diamante
    {{"estrella", 0, 1}},                                                    -- maximita
    -- los de las zonas ultra hondas
    {{"estrella", 0, 0}, {"chica", 6, 6}, {"chica", 0, 6}},                  -- estrellita
    {{"prisma", 0, 2}, {"prisma", 3, 0}, {"prisma", 5, 3}},                  -- prismita
    {{"corazon", 0, 1}, {"chica", 6, 0}},                                    -- arcoirita
    {{"anillo", 1, 2}, {"chica", 3, 0}, {"chica", 6, 6}},                    -- eclipsita
    {{"estrella", 0, 0}, {"brillo", 1, 3}},                                  -- maxium (ZONA MAXI)
}

    local AW, AH = #TIPOS * T, #ZONAS * 3 * T + T
    local id = love.image.newImageData(AW, AH)
    local g = love.math.newRandomGenerator(7)
    local function px(x, y, c, k, a)
        k = k or 1
        id:setPixel(x, y, math.min(1, c[1] * k), math.min(1, c[2] * k), math.min(1, c[3] * k), a or 1)
    end
    local function sello(ox, oy, forma, x0, y0, col)
        for fy, fila in ipairs(forma) do
            for fx = 1, #fila do
                local ch = fila:sub(fx, fx)
                local x, y = x0 + fx - 1, y0 + fy - 1
                if ch ~= "." and x >= 0 and x < T and y >= 0 and y < T then
                    if ch == "o" then px(ox + x, oy + y, col, 0.4)
                    elseif ch == "c" then px(ox + x, oy + y, col)
                    elseif ch == "d" then px(ox + x, oy + y, col, 0.7)
                    else px(ox + x, oy + y, {col[1] * 0.5 + 0.5, col[2] * 0.5 + 0.5, col[3] * 0.5 + 0.5}) end
                end
            end
        end
    end
    QUAD = {}
    local PA = PAISES[MUNDO.pais]
    for ti, tipo in ipairs(TIPOS) do
        QUAD[tipo] = {}
        for z = 1, #ZONAS do
            QUAD[tipo][z] = {}
            local ZZ = ZONAS[z]
            local ac = ZZ.acento
            -- local z = z   (antes: la textura dependia del numero de zona; ahora cada zona dice su "estilo")
            local zn = z
            local z = ZZ.estilo or zn
            for v = 1, 3 do
                -- local ox, oy = (ti - 1) * T, ((z - 1) * 3 + v - 1) * T   (antes)
                local ox, oy = (ti - 1) * T, ((zn - 1) * 3 + v - 1) * T
                local function P(x, y, c, k, a) if x >= 0 and x < T and y >= 0 and y < T then px(ox + x, oy + y, c, k, a) end end
                local function base(c, varia)
                    for y = 0, T - 1 do for x = 0, T - 1 do P(x, y, c, 1 - varia / 2 + g:random() * varia) end end
                end
                local function biselado(c, claro, oscuro)
                    for x = 0, 7 do P(x, 7, c, oscuro); P(7, x, c, oscuro) end
                    for x = 0, 6 do P(x, 0, c, claro); P(0, x, c, claro) end
                end
                -- if tipo == "t" or tonumber(tipo) or tipo == "c" then   (antes: los minerales eran numeros)
                if tipo == "t" or MUNDO.MINDE[tipo] or tipo == "c" then
                    base(ZZ.tierra, 0.14)
                    if z == 1 then        -- tierra: piedritas y raices
                        local x, y = g:random(0, 5), g:random(1, 5)
                        P(x, y, ZZ.roca, 1.25); P(x + 1, y, ZZ.roca, 1.1); P(x, y + 1, ZZ.tierra, 0.6); P(x + 1, y + 1, ZZ.tierra, 0.6)
                        if v == 2 then local rx = g:random(1, 6); for y2 = 0, 3 do P(rx + ((y2 % 2 == 0) and 0 or 1), y2, ZZ.tierra, 0.55) end end
                        if v == 3 then P(g:random(0, 7), g:random(0, 7), ac, 0.9) end
                    elseif z == 2 then    -- arcilla en capas
                        for x = 0, 7 do P(x, (v + 1) % 4, ZZ.tierra, 0.82); P(x, (v + 1) % 4 + 4, ZZ.tierra, 0.88) end
                        P(g:random(0, 7), g:random(0, 7), ac, 1.1)
                    elseif z == 3 then    -- polvo de cristal
                        for k = 1, 2 do P(g:random(0, 7), g:random(0, 7), ac, 1.15) end
                    elseif z == 4 then    -- ceniza con brasas
                        local x, y = g:random(1, 6), g:random(1, 6)
                        P(x, y, ac); P(x + 1, y, ac, 0.6)
                    else                  -- nucleo: venas que brillan
                        local y = g:random(1, 6)
                        for x = 0, 7 do y = math.max(0, math.min(7, y + g:random(-1, 1))); P(x, y, ac, 0.55) end
                    end
                    for k = 1, 3 do P(g:random(0, 7), g:random(0, 7), ZZ.tierra, 0.6) end
                elseif tipo == "r" or tipo == "g" then
                    base(ZZ.roca, 0.1)
                    biselado(ZZ.roca, 1.22, 0.68)
                    if z == 1 then        -- piedra redondita
                        P(0, 0, ZZ.roca, 0.7); P(7, 0, ZZ.roca, 0.7); P(0, 7, ZZ.roca, 0.6); P(7, 7, ZZ.roca, 0.55)
                        local cx = g:random(2, 4); P(cx, 3, ZZ.roca, 0.6); P(cx + 1, 4, ZZ.roca, 0.6); P(cx + 2, 4, ZZ.roca, 0.65)
                    elseif z == 2 then    -- roca en capas
                        local y = 2 + v; for x = 1, 6 do P(x, y, ac, 1.05); P(x, y + 1, ZZ.roca, 0.78) end
                    elseif z == 3 then    -- con un cristal
                        local x = g:random(1, 4)
                        P(x, 5, ac, 0.7); P(x + 1, 4, ac); P(x + 2, 3, ac, 1.1); P(x + 3, 2, {1, 1, 1})
                        P(x + 1, 5, ac, 0.55); P(x + 2, 4, ac, 0.8)
                    elseif z == 4 then    -- basalto con grieta de lava
                        local y = g:random(2, 5)
                        for x = 1, 6 do if g:random() < 0.75 then P(x, y, ac, 0.75 + g:random() * 0.3) end; y = math.max(1, math.min(6, y + g:random(-1, 1))) end
                    else                  -- placas del nucleo
                        P(2, 2, ac, 0.75); P(5, 2, ac, 0.55); P(2, 5, ac, 0.55); P(5, 5, ac, 0.75)
                    end
                elseif tipo == "p" then   -- granito: oscuro, con puntitos y orilla gruesa (se ve duro)
                    local gc = {ZZ.roca[1] * 0.72, ZZ.roca[2] * 0.72, ZZ.roca[3] * 0.78}
                    base(gc, 0.1)
                    for k = 1, 7 do P(g:random(1, 6), g:random(1, 6), gc, 1.75) end
                    for k = 1, 3 do P(g:random(1, 6), g:random(1, 6), gc, 0.55) end
                    for x = 0, 7 do P(x, 7, gc, 0.45); P(7, x, gc, 0.45); P(x, 6, gc, 0.7); P(6, x, gc, 0.7) end
                    for x = 0, 6 do P(x, 0, gc, 1.45); P(0, x, gc, 1.4) end
                elseif tipo == "~" then
                    for y = 0, 7 do for x = 0, 7 do
                        local o = math.sin((x + v * 3) * 0.9 + y * 0.6) + math.sin((y + v) * 1.3) * 0.4
                        local cc = (o > 0.8) and {1, 0.92, 0.45} or ((o > 0.1) and {1, 0.62, 0.1} or {0.85, 0.25, 0.05})
                        P(x, y, cc, 0.92 + g:random() * 0.12)
                    end end
                elseif tipo == "b" then
                    base({0.1, 0.08, 0.14}, 0.2)
                    for k = 1, 4 do P(g:random(0, 7), g:random(0, 7), {0.28, 0.16, 0.38}) end
                    for x = 0, 7 do P(x, (x + v) % 8, {0.05, 0.04, 0.08}) end
                elseif tipo == "n" then
                    for y = 0, 7 do for x = 0, 7 do
                        local d = math.abs(x - 3.5) + math.abs(y - 3.5)
                        local cc = ARCOIRIS[(math.floor(x + y + v) % 6) + 1]
                        P(x, y, (d < 4.5) and cc or {0.25, 0.25, 0.32}, (d < 2) and 1.4 or 1)
                    end end
                elseif tipo == "hueco" then   -- la pared del fondo de la cueva
                    base(ZZ.hueco, 0.22)
                    for k = 1, 2 do P(g:random(0, 7), g:random(0, 7), ZZ.hueco, 0.6) end
                    if z >= 3 and v == 1 then P(g:random(1, 6), g:random(1, 6), ac, 0.35) end
                elseif tipo == "m" then       -- PISO DE METAL reforzado: placa con remaches
                    local mc = {0.5, 0.53, 0.6}
                    base(mc, 0.05)
                    biselado(mc, 1.35, 0.55)
                    for _, q in ipairs({{1, 1}, {6, 1}, {1, 6}, {6, 6}}) do P(q[1], q[2], mc, 1.6); P(q[1], q[2] + 1, mc, 0.6) end
                    for k = 2, 5 do P(k, k, mc, 0.78); P(7 - k, k, mc, 0.78) end   -- refuerzo en X
                -- ---- cuadros de los otros paises
                elseif tipo == "a" then       -- arena: granitos y ondas
                    local ar = PA.arena or {0.9, 0.78, 0.5}
                    local ak = (zn == 1) and 1 or 0.85
                    for y = 0, 7 do for x = 0, 7 do P(x, y, ar, ak * (0.92 + g:random() * 0.14)) end end
                    for x = 0, 7 do P(x, (x + v * 2) % 8 < 4 and 2 or 3, ar, ak * 0.8); P(x, (x + v) % 8 < 4 and 6 or 5, ar, ak * 0.82) end
                    for k = 1, 3 do P(g:random(0, 7), g:random(0, 7), ar, ak * 1.15) end
                elseif tipo == "k" then       -- ladrillo de tumba
                    local lc = {0.78, 0.6, 0.36}
                    base(lc, 0.08)
                    for x = 0, 7 do P(x, 3, lc, 0.55); P(x, 7, lc, 0.55); P(x, 0, lc, 1.15) end
                    P((v * 3) % 8, 1, lc, 0.55); P((v * 3) % 8, 2, lc, 0.55); P((v * 3 + 4) % 8, 4, lc, 0.55); P((v * 3 + 4) % 8, 5, lc, 0.55); P((v * 3 + 4) % 8, 6, lc, 0.55)
                    if v == 2 then P(2, 5, {0.2, 0.35, 0.6}); P(3, 5, {1, 0.8, 0.2}) end   -- dibujitos pintados
                elseif tipo == "o" then       -- vasija con monedas (fondo de hueco)
                    base(ZZ.hueco, 0.2)
                    local vc = {0.75, 0.42, 0.2}
                    for y = 2, 7 do for x = 1, 6 do
                        local ancho = (y == 2 or y == 7) and 1 or 0
                        if x > ancho and x < 7 - ancho then P(x, y, vc, (x <= 2) and 1.2 or ((x >= 5) and 0.75 or 1)) end
                    end end
                    P(2, 1, vc, 0.8); P(3, 1, vc, 0.8); P(4, 1, vc, 0.8); P(5, 1, vc, 0.8)
                    for x = 2, 5 do P(x, 4, {0.25, 0.4, 0.8}) end
                    P(3, 0, {1, 0.85, 0.2}); P(4, 0, {1, 0.95, 0.5}); P(3, 1, {1, 0.85, 0.2})
                elseif tipo == "w" then       -- agua
                    for y = 0, 7 do for x = 0, 7 do
                        local o = math.sin((x + v * 2) * 0.8 + y * 0.9)
                        P(x, y, (o > 0.75) and {0.45, 0.75, 1} or {0.15, 0.4, 0.85}, 0.92 + g:random() * 0.1)
                    end end
                    P((v * 3) % 7, 1, {0.8, 0.95, 1}); P((v * 3) % 7 + 1, 1, {0.8, 0.95, 1})
                elseif tipo == "l" then       -- lodo
                    local lc = {0.32, 0.22, 0.13}
                    base(lc, 0.15)
                    for k = 1, 3 do local x, y = g:random(0, 6), g:random(0, 6); P(x, y, lc, 1.5); P(x + 1, y, lc, 1.25) end
                    for k = 1, 2 do P(g:random(0, 7), g:random(0, 7), lc, 0.6) end
                elseif tipo == "i" then       -- hielo: brillo en diagonal
                    local ic = {0.62, 0.85, 1}
                    base(ic, 0.06)
                    biselado(ic, 1.25, 0.7)
                    for k = 0, 3 do P(1 + k + v - 1, 4 - k, {1, 1, 1}, 0.95) end
                    P(5, 5, {1, 1, 1}, 0.8)
                elseif tipo == "s" then       -- roca suelta: con grietas
                    base(ZZ.roca, 0.12)
                    biselado(ZZ.roca, 1.2, 0.62)
                    local x = g:random(2, 5)
                    for y = 0, 7 do P(x, y, ZZ.roca, 0.4); if y % 2 == 1 then x = math.max(1, math.min(6, x + ((v + y) % 3 - 1))) end end
                    for k = 1, 3 do P(k, 7 - k, ZZ.roca, 0.5) end
                elseif tipo == "v" then       -- respiradero de vapor: roca con hoyo caliente
                    local rc = {ZZ.roca[1] * 0.7, ZZ.roca[2] * 0.7, ZZ.roca[3] * 0.7}
                    base(rc, 0.1)
                    biselado(rc, 1.3, 0.6)
                    for x = 2, 5 do P(x, 0, {0.1, 0.05, 0.05}); P(x, 1, {1, 0.45, 0.1}, (x == 3 or x == 4) and 1.2 or 0.8) end
                    P(3, 2, {1, 0.6, 0.2}); P(4, 2, {1, 0.6, 0.2})
                    P(3, 3, {1, 0.4, 0.1}, 0.7)
                elseif tipo == "e" then       -- geoda: piedra redonda con cristales de colores
                    base(ZZ.roca, 0.1)
                    for y = 0, 7 do for x = 0, 7 do
                        local d = (x - 3.5) ^ 2 + (y - 3.5) ^ 2
                        if d < 13 then P(x, y, {0.5, 0.48, 0.52}, (x + y < 6) and 1.25 or 0.85) end
                        if d < 5 then P(x, y, ARCOIRIS[(x * 2 + y + v) % 6 + 1], 0.9) end
                    end end
                    P(3, 3, {1, 1, 1})
                -- ---- ZONAS ULTRA HONDAS (rocas que casi nada rompe)
                elseif tipo == "x" or tipo == "y" then   -- manto y corazon del planeta: roca gruesa con grietas que brillan
                    local rc = (tipo == "x") and {0.5, 0.2, 0.12} or {0.6, 0.42, 0.12}
                    local gc = (tipo == "x") and {1, 0.5, 0.1} or {1, 0.9, 0.35}
                    base(rc, 0.1)
                    for x = 0, 7 do P(x, 7, rc, 0.4); P(7, x, rc, 0.4); P(x, 6, rc, 0.65); P(6, x, rc, 0.65) end
                    for x = 0, 6 do P(x, 0, rc, 1.5); P(0, x, rc, 1.45) end
                    local y = g:random(2, 5)
                    for x = 1, 6 do P(x, y, gc, 0.8 + g:random() * 0.3); y = math.max(1, math.min(5, y + g:random(-1, 1))) end
                elseif tipo == "z" then   -- roca arcoiris: franjas de colores
                    for y = 0, 7 do for x = 0, 7 do P(x, y, ARCOIRIS[(math.floor((x + y + v * 2) / 2)) % 6 + 1], 0.45 + g:random() * 0.1) end end
                    for x = 0, 7 do P(x, 7, {0.2, 0.15, 0.3}); P(7, x, {0.2, 0.15, 0.3}) end
                    for x = 0, 6 do P(x, 0, {1, 1, 1}, 0.75); P(0, x, {1, 1, 1}, 0.7) end
                elseif tipo == "u" then   -- roca eclipse: negra con chispas de colores que brillan
                    base({0.06, 0.05, 0.09}, 0.15)
                    for x = 0, 7 do P(x, 7, {0, 0, 0}); P(7, x, {0, 0, 0}) end
                    for x = 0, 6 do P(x, 0, {0.25, 0.15, 0.4}); P(0, x, {0.22, 0.13, 0.35}) end
                    P(g:random(1, 6), g:random(1, 6), {0.8, 0.4, 1}); P(g:random(1, 6), g:random(1, 6), {0.3, 0.95, 1})
                    if v == 2 then P(g:random(1, 6), g:random(1, 6), {1, 0.9, 0.4}) end
                elseif tipo == "q" then   -- roca de la ZONA MAXI: oro oscuro con grietas brillantes
                    base({0.32, 0.24, 0.06}, 0.2)
                    for x = 0, 7 do P(x, 7, {0.12, 0.08, 0.01}); P(7, x, {0.12, 0.08, 0.01}) end
                    for x = 0, 6 do P(x, 0, {0.7, 0.55, 0.15}); P(0, x, {0.6, 0.45, 0.12}) end
                    local y = g:random(2, 5)
                    for x = 1, 6 do P(x, y, {1, 0.85, 0.3}, 0.9 + g:random() * 0.2); y = math.max(1, math.min(6, y + g:random(-1, 1))) end
                    if v == 3 then P(g:random(1, 6), g:random(1, 6), {1, 1, 0.8}) end
                elseif tipo == "f" then   -- la otra cara del planeta: pasto y cielo del otro lado!
                    for y = 0, 7 do for x = 0, 7 do
                        local c = (y < 3) and {0.3, 0.75, 0.3} or ((y < 5) and {0.5, 0.33, 0.18} or {0.45, 0.75, 1})
                        P(x, y, c, 0.92 + g:random() * 0.12)
                    end end
                    P((v * 3) % 8, 0, {0.5, 0.95, 0.4}); P((v * 3 + 4) % 8, 6, {1, 1, 1})
                elseif tipo == "h" then   -- cofre eclipse: negro con oro y una gema morada
                    base(ZZ.hueco, 0.2)
                    for y = 2, 7 do for x = 0, 7 do P(x, y, {0.12, 0.1, 0.16}, (y == 2) and 1.6 or 1) end end
                    for x = 0, 7 do P(x, 2, {1, 0.8, 0.2}); P(x, 7, {0.8, 0.6, 0.1}) end
                    for y = 2, 7 do P(0, y, {1, 0.8, 0.2}); P(7, y, {0.8, 0.6, 0.1}) end
                    P(3, 4, {0.8, 0.4, 1}); P(4, 4, {0.8, 0.4, 1}); P(3, 5, {0.5, 0.2, 0.8}); P(4, 5, {0.6, 0.3, 0.9}); P(3, 3, {1, 1, 1})
                elseif tipo == "j" then   -- HONGO SALTARIN: sombrero rojo con puntos blancos y su tallo
                    base(ZZ.hueco, 0.2)
                    for x = 2, 5 do for y = 4, 7 do P(x, y, {0.95, 0.9, 0.8}, (x == 2) and 1.05 or ((x == 5) and 0.75 or 0.92)) end end
                    for y = 0, 4 do
                        local a = (y == 0) and 2 or ((y == 1) and 1 or 0)
                        for x = a, 7 - a do P(x, y, {0.95, 0.2, 0.3}, (y <= 1) and 1.15 or ((y == 4) and 0.6 or 1)) end
                    end
                    P(2, 1, {1, 1, 1}); P(5, 2, {1, 1, 1}); P(1, 3, {1, 1, 1}, 0.9); P(4, 0, {1, 1, 1}, 0.9); P(6, 3, {1, 1, 1}, 0.85)
                end
                -- (texturas) mas detalle en la base de cada cuadro (antes de poner el mineral encima)
                if MUNDO.TEX then MUNDO.TEX.base(tipo, z, v, P, ZZ, ac, id, ox, oy) end
                -- if tipo == "g" then   -- burbujas de gas verdes   (antes: casi no se distinguian de la roca)
                --     for k = 1, 3 do
                --         local x, y = g:random(1, 5), g:random(1, 5)
                --         P(x, y, {0.5, 1, 0.35}); P(x + 1, y, {0.3, 0.7, 0.2}); P(x, y + 1, {0.2, 0.5, 0.15})
                --     end
                if tipo == "g" then   -- (idea de Maximo) ROCA CON GAS: roca oscura con una grieta brillante amarilla y verde
                    for y = 0, 7 do for x = 0, 7 do if (x + y) % 2 == 0 then P(x, y, {0.12, 0.2, 0.06}, 1, 0.35) end end end
                    for _, d in ipairs({{3, 1}, {4, 2}, {2, 2}, {1, 3}, {6, 3}, {5, 4}, {2, 5}, {1, 6}, {5, 6}, {6, 6}, {4, 5}}) do P(d[1], d[2], {0.55, 1, 0.2}) end
                    P(3, 3, {1, 1, 0.45}); P(4, 3, {1, 1, 0.7}); P(3, 4, {0.9, 1, 0.3}); P(4, 4, {1, 1, 0.45})
                    P(2, 3, {0.75, 1, 0.3}); P(5, 3, {0.75, 1, 0.3}); P(3, 2, {0.75, 1, 0.3}); P(4, 5, {0.75, 1, 0.3})
                elseif MUNDO.MINDE[tipo] then   -- el mineral con su forma   (antes: tonumber(tipo))
                    local mi = MUNDO.MINDE[tipo]
                    local mc = MIN[mi].col
                    if mi >= 9 then   -- los ultra brillan: aura de color alrededor
                        for y = 0, 7 do for x = 0, 7 do if (x + y + v) % 5 == 0 then P(x, y, mc, 0.45) end end end
                    end
                    local dx = (v == 2) and 1 or 0
                    for _, s in ipairs(MIN_FORMAS[mi]) do sello(ox, oy, FORMA[s[1]], s[2] + dx, s[3] + ((v == 3) and 1 or 0) - ((s[3] > 3 and v == 3) and 1 or 0), mc) end
                elseif tipo == "c" then   -- cofre con candado de oro
                    for y = 2, 7 do for x = 0, 7 do P(x, y, {0.55, 0.32, 0.12}, (y == 2) and 1.35 or ((y == 7) and 0.7 or 1)) end end
                    for x = 0, 7 do P(x, 4, {0.3, 0.17, 0.06}) end
                    for y = 2, 7 do P(1, y, {0.65, 0.65, 0.72}); P(6, y, {0.65, 0.65, 0.72}) end
                    P(3, 4, {1, 0.85, 0.2}); P(4, 4, {1, 0.85, 0.2}); P(3, 5, {1, 0.85, 0.2}); P(4, 5, {0.8, 0.6, 0.1})
                    P(3, 3, {1, 1, 0.7})
                end
                -- (texturas) sombra y brillo de los minerales y detalles finales
                if MUNDO.TEX then MUNDO.TEX.final(tipo, z, v, P, ZZ, ac, id, ox, oy) end
                -- QUAD[tipo][z][v] = love.graphics.newQuad(ox, oy, T, T, AW, AH)   (antes)
                QUAD[tipo][zn][v] = love.graphics.newQuad(ox, oy, T, T, AW, AH)
            end
        end
    end
    -- capas de sombras y orillas (sirven para todas las zonas): ultima fila del atlas
    local oy = #ZONAS * 3 * T
    local negro = {0, 0, 0}
    local function capa(k, fn)
        local ox = (k - 1) * T
        for y = 0, T - 1 do for x = 0, T - 1 do
            local c, a = fn(x, y)
            if a and a > 0 then px(ox + x, oy + y, c, 1, a) end
        end end
        return love.graphics.newQuad(ox, oy, T, T, AW, AH)
    end
    QUAD.borde = {
        luz      = capa(1, function(x, y) if y == 0 then return {1, 1, 1}, 0.3 elseif y == 1 then return {1, 1, 1}, 0.1 end end),
        abajo    = capa(2, function(x, y) if y == 7 then return negro, 0.5 elseif y == 6 then return negro, 0.2 end end),
        techo    = capa(3, function(x, y) return negro, ({0.6, 0.38, 0.18, 0.06})[y + 1] end),
        izq      = capa(4, function(x, y) return negro, ({0.38, 0.14})[x + 1] end),
        der      = capa(5, function(x, y) return negro, ({[8] = 0.38, [7] = 0.14})[x + 1] end),
        peligro  = capa(6, function(x, y)   -- franjas amarillas y negras arriba del metal
            if y <= 1 then return ((x + y) % 4 < 2) and {1, 0.8, 0.1} or {0.12, 0.12, 0.15}, 1
            elseif y == 2 then return negro, 0.45 end end),
    }
    -- (texturas) calcomanias transparentes (grietas, piedritas, fosiles...) que varian cada cuadro
    if MUNDO.TEX then MUNDO.TEX.decos(capa) end
    ATLAS = love.graphics.newImage(id)
    ATLAS:setFilter("nearest", "nearest")
    -- lote = love.graphics.newSpriteBatch(ATLAS, 30 * COLS, "stream")   (antes: se rehacia cada cuadro)
    lote = love.graphics.newSpriteBatch(ATLAS, 3200, "dynamic")
end


-- luz de la linterna: un circulo transparente en medio de lo negro
local LUZ
local function crearLuz()
    local n = 64
    local id = love.image.newImageData(n, n)
    for y = 0, n - 1 do for x = 0, n - 1 do
        local d = math.sqrt((x - n / 2 + 0.5) ^ 2 + (y - n / 2 + 0.5) ^ 2) / (n / 2)
        local a = math.max(0, math.min(1, (d - 0.45) / 0.55))
        id:setPixel(x, y, 0, 0, 0, a * a * (3 - 2 * a))
    end end
    LUZ = love.graphics.newImage(id)
end

-- ------------------------------------------------------------------ estado
local estado = "titulo"
local menu = {titulo = 1, tienda = 1, pausa = 1, confirmar = false}
local TITULO_OPS = {"JUGAR", "NUEVA MINA", "SONIDO", "SALIR"}
local PAUSA_OPS = {"SEGUIR", "SONIDO", "GUARDAR Y SALIR"}
local j = {}
local camY = 0
local parts, flot = {}, {}
local dinamitas = {}
local aviso = {txt = nil, t = 0, col = C.blanco}
local temblor = 0
local entrada = {}
local ultimo = {}
local venta = nil
local rescate = nil
local final = nil
local zonaVista = 0
local tGas = 0

-- efectos: destello de pantalla, consejo del puesto, piezas de particulas que se reusan
local FX = {flash = 0, flashCol = C.blanco, libres = {}, consejo = nil, ventaSon = 0}
local ARTE = {}   -- dibujos hechos una vez: robot, iconos, fondo del titulo, lienzo para escalar
local MAX_PARTS = 140

local function avisar(txt, col, dur) aviso.txt, aviso.col, aviso.t = txt, col or C.blanco, dur or 2.5 end
-- local function flotar(txt, x, y, col) flot[#flot + 1] = {txt = txt, x = x, y = y, vida = 1.2, col = col or C.blanco} end
local function flotar(txt, x, y, col)
    if #flot > 12 then table.remove(flot, 1) end
    -- que el texto no se salga por los lados de la pantalla
    -- x = math.max(1, math.min(W - 1 - textoAncho(txt), x))   (antes; las minas del espacio son mas anchas)
    -- (dentro de lo que ve la camara)
    local ox = MUNDO.camX or 0
    x = math.max(ox + 1, math.min(ox + W - 1 - textoAncho(txt), x))
    flot[#flot + 1] = {txt = txt, x = x, y = y, vida = 1.2, col = col or C.blanco}
end
-- una particula (se reusan las tablas para no crear basura en la consola)
local function particula(x, y, vx, vy, vida, col, tam)
    if #parts >= MAX_PARTS then return end
    local p = table.remove(FX.libres) or {}
    p.x, p.y, p.vx, p.vy, p.vida, p.col, p.tam = x, y, vx, vy, vida, col, tam or 1
    parts[#parts + 1] = p
end
--[[ antes: tabla nueva por particula y table.remove(parts, 1) (lento con muchas)
local function chispazo(x, y, n, cols)
    for k = 1, n do
        if #parts > 160 then table.remove(parts, 1) end
        parts[#parts + 1] = {x = x, y = y, vx = rnd(-50, 50), vy = rnd(-80, 10), vida = 0.4 + rnd() * 0.4, col = cols[rnd(#cols)]}
    end
end
]]
local function chispazo(x, y, n, cols, tam)
    for k = 1, n do particula(x, y, rnd(-50, 50), rnd(-80, 10), 0.4 + rnd() * 0.4, cols[rnd(#cols)], tam) end
end
-- sacudida y destello (explosiones, golpes fuertes)
local function sacudir(t, flash, col)
    temblor = math.max(temblor, t)
    if flash then FX.flash = math.max(FX.flash, flash); FX.flashCol = col or C.blanco end
end

local function cargaTotal()
    local n = 0
    for _, v in pairs(save.carga) do n = n + v end
    return n
end

local function nuevoRobot()
    j = {x = 97, y = (SUP - 1) * T - 7, w = 6, h = 7, vx = 0, vy = 0, suelo = false, mira = 1,
        dig = nil, inv = 0, vida = valorDe("blindaje"), gas = valorDe("tanque"), enZona = nil, avisoNec = 0,
        helice = 0, alarma = 0}
end

local function empezar()
    -- if not j.enPartida then nuevoRobot(); camY = 0 end   -- si vuelves del menu sigues donde estabas
    -- parts, flot, dinamitas = {}, {}, {}   (antes: la dinamita ya encendida se perdia al ir al menu)
    if not j.enPartida then nuevoRobot(); camY = 0; dinamitas = {} end   -- si vuelves del menu sigues donde estabas
    j.enPartida = true
    parts, flot = {}, {}
    estado = "jugando"
    zonaVista = 0
    tocarMusica("mina")
end

-- ------------------------------------------------------------------ mapa: ayudas
local function letra(c, r)
    if c < 1 or c > COLS or r > PROF then return "b" end
    if r < 1 then return "." end
    return mapa[r][c]
end
-- local function solido(c, r) return letra(c, r) ~= "." end   (antes: el agua de BRASIL seria pared)
local function solido(c, r) return not PASA[letra(c, r)] end
local function hayColision(x, y, w, h)
    local c1, c2 = math.floor(x / T) + 1, math.floor((x + w - 0.001) / T) + 1
    local r1, r2 = math.floor(y / T) + 1, math.floor((y + h - 0.001) / T) + 1
    for r = r1, r2 do for c = c1, c2 do if solido(c, r) then return true end end end
    return false
end

local function moverCuerpo(p, dt)
    p.x = p.x + p.vx * dt
    if hayColision(p.x, p.y, p.w, p.h) then
        if p.vx > 0 then p.x = math.floor((p.x + p.w) / T) * T - p.w - 0.001
        elseif p.vx < 0 then p.x = math.floor(p.x / T + 1) * T end
        p.vx = 0
        p.choco = true
    end
    local antes = p.vy
    p.y = p.y + p.vy * dt
    p.suelo = false
    if hayColision(p.x, p.y, p.w, p.h) then
        if p.vy > 0 then p.y = math.floor((p.y + p.h) / T) * T - p.h - 0.001; p.suelo = true
        elseif p.vy < 0 then p.y = math.floor(p.y / T + 1) * T end
        p.vy = 0
    end
    return antes
end

local function metros() return math.max(0, math.floor((j.y + j.h) / T) + 1 - SUP) end

-- ------------------------------------------------------------------ robot: danio, rescate, venta
local function danar(n, txt)
    if j.inv > 0 or rescate or final then return end
    -- if MUNDO.V3 and MUNDO.V3.estrellaT > 0 then return end   -- (antes)
    if MUNDO.V3 and (MUNDO.V3.estrellaT > 0 or MUNDO.V3.cine) then return end   -- (3.0) ESTRELLA MINERA o ESCENA DE CINE: nada te hace dano
    if (save.escudo or 0) > 0 then     -- el escudo aguanta el golpe
        save.escudo = save.escudo - 1
        j.inv = 1
        sonar(SFX.no)
        avisar("EL ESCUDO TE PROTEGIO! QUEDAN " .. save.escudo, C.cian, 1.8)
        chispazo(j.x + 3, j.y + 3, 12, {C.cian, C.blanco})
        return
    end
    j.vida = j.vida - n
    j.inv = 1
    temblor = 0.25
    sonar(SFX.danio)
    flotar("-" .. n, j.x - 2, j.y - 6, C.rojo)
    if txt then avisar(txt, C.rojo, 1.5) end
    if j.vida <= 0 then
        j.vida = 0
        rescate = {t = 0, porque = "TU ROBOT SE DANO MUCHO"}
    end
end

local function irSuperficie()
    j.x, j.y = 97, (SUP - 1) * T - 7
    j.vx, j.vy, j.dig = 0, 0, nil
    j.enZona = "llegada"
    camY = 0
    MUNDO.camX = 0
end

local function terminarRescate()
    save.carga = {}
    irSuperficie()
    j.vida = valorDe("blindaje")
    j.gas = valorDe("tanque") * 0.5
    rescate = nil
    avisar("UN DRON TE RESCATO. PERDISTE LA CARGA", C.amarillo, 3.5)
    guardar()
end

local function vender()
    local total, lista = 0, {}
    for i, mi in ipairs(MIN) do
        local n = save.carga[i] or 0
        if n > 0 then save.desc = save.desc or {}; save.desc[mi.nombre] = true end   -- ya lo descubriste
        -- EL ESPACIO: lo que pide un cohete se guarda (no se vende)
        local guarda = math.min(n, MUNDO.faltaMat(mi.nombre))
        if guarda > 0 then
            save.mat[mi.nombre] = (save.mat[mi.nombre] or 0) + guarda
            n = n - guarda
            lista[#lista + 1] = {nombre = mi.nombre .. " AL COHETE", n = guarda, val = 0, col = mi.col}
        end
        if n > 0 then
            total = total + n * mi.val
            lista[#lista + 1] = {nombre = mi.nombre, n = n, val = n * mi.val, col = mi.col}
        end
    end
    save.carga = {}
    ganar(total)
    save.total = math.min(DIN_MAX, save.total + total)
    return total, lista
end

-- TIENDA DE MINERALES (pedido de Maximo; la pestana esta mas abajo con las otras)
local MINT = {}   -- los minerales de este lugar que ya descubriste (se arma al abrir la tienda)
local function minDescubierto(k)
    local mi = MIN[k]
    if (save.desc or {})[mi.nombre] or ((save.mat or {})[mi.nombre] or 0) > 0 then return true end
    if (save.record or 0) >= mi.desde then return true end   -- ya bajaste hasta donde sale (partidas de antes)
    return false
end
local function armarMinerales()
    for k = #MINT, 1, -1 do MINT[k] = nil end
    for k = 1, #MIN do if minDescubierto(k) then MINT[#MINT + 1] = k end end
end
local function precioMineral(mi)
    local n = (save.compras or {})[mi.nombre] or 0
    return math.floor(mi.val * 3 * 1.15 ^ n / 100 + 0.5) * 100 + 100
end

local function abrirTienda()
    local total, lista = vender()
    venta = {total = total, lista = lista, t = 0}
    j.vida = valorDe("blindaje")   -- la tienda repara gratis
    estado = "tienda"
    armarMinerales()
    menu.tienda = 1
    menu.tab = 1
    menu.recomendada = j.enPuesto and j.recomendada or nil   -- en los puestos se marca la punta recomendada
    FX.ventaSon = 0
    tocarMusica("tienda")
    if total > 0 then sonar(SFX.compra) else sonar(SFX.menu) end
    guardar()
end

-- gasolinera de un puesto avanzado: 3 veces mas cara y sin regalos (llenas lo que alcance)
local function cargarGasPuesto()
    local falta = valorDe("tanque") - j.gas
    if falta < 0.5 then return end
    local litros = math.min(falta, math.floor(save.dinero / 3))
    if litros < 1 then sonar(SFX.no); avisar("NO TE ALCANZA. AQUI EL LITRO CUESTA $3", C.rojo, 2.5); return end
    save.dinero = save.dinero - math.ceil(litros) * 3
    j.gas = j.gas + litros
    sonar(SFX.gas)
    -- avisar(((litros >= falta) and "TANQUE LLENO! -$" or "CARGASTE LO QUE ALCANZO -$") .. (math.ceil(litros) * 3) .. " (MAS CARA)", C.naranja, 2.5)   (la fuente no tiene parentesis)
    if litros >= falta then avisar("TANQUE LLENO! -$" .. din((math.ceil(litros) * 3)) .. ". AQUI ES MAS CARA", C.naranja, 2.5)
    else avisar("CARGASTE LO QUE ALCANZO: -$" .. din((math.ceil(litros) * 3)), C.naranja, 2.5) end
end

local function cargarGas()
    local falta = valorDe("tanque") - j.gas
    if falta < 0.5 then return end
    local costo = math.ceil(falta)
    local paga = math.min(save.dinero, costo)
    save.dinero = save.dinero - paga
    j.gas = valorDe("tanque")
    sonar(SFX.gas)
    if paga < costo then avisar("TANQUE LLENO! TE REGALAMOS LO QUE FALTABA", C.verde, 3)
    else avisar("TANQUE LLENO! -$" .. din(paga), C.verde, 2.5) end
end

-- ------------------------------------------------------------------ cavar
-- (PUNTA MAXI: la mas rapida y la mas fuerte)
local RAPIDEZ_PUNTA = {diamante = 0.6, fuego = 0.85, laser = 0.5, arcoiris = 0.35, admin = 0.2, maxi = 0.12, corazon = 0.1}
local FUERZA_PUNTA = {laser = 1, arcoiris = 1, admin = 2, maxi = 3, corazon = 4}
-- local function fuerza() return save.taladro + ((save.punta == "laser") and 1 or 0) end
-- local function fuerza() return save.taladro + (FUERZA_PUNTA[save.punta] or 0) end   (antes)
-- (pedido de Maximo) en MAXILANDIA la punta no da fuerza: ni la PUNTA MAXI sola rompe sus minerales
local function fuerza()
    if save.punta == "corazon" then return 99 end   -- la PUNTA CORAZON rompe todo (hasta en MAXILANDIA y la MINA DIFICIL)
    if PAISES[MUNDO.pais] and (PAISES[MUNDO.pais].secreto or PAISES[MUNDO.pais].dificil) then return save.taladro end
    return save.taladro + (FUERZA_PUNTA[save.punta] or 0)
end
-- SUERTE: solo cuenta con la PUNTA DE ORO o la PUNTA ECLIPSE (con la arcoiris queda el 30% de siempre)
-- function MUNDO.suerteActiva() return save.punta == "oro" or save.punta == "admin" end   (antes)
-- (pedido de Maximo) ahora tambien con la PUNTA DIAMANTE y la PUNTA ARCOIRIS
MUNDO.CON_SUERTE = {oro = true, admin = true, diamante = true, arcoiris = true, maxi = true, corazon = true}
-- HERRAMIENTAS DEL ESPACIO: rapidas como la MAXI (las de mas lejos, un poquito mas) y con suerte
-- for id, k in pairs(MUNDO.HERR) do RAPIDEZ_PUNTA[id] = 0.12 - k * 0.005; FUERZA_PUNTA[id] = 3; MUNDO.CON_SUERTE[id] = true end   (antes)
-- (Maximo: "llegue al nucleo en 3 minutos") las primeras 11 cavan como la PUNTA DIAMANTE; las ultimas 4 siguen rapidisimas
for id, k in pairs(MUNDO.HERR) do
    RAPIDEZ_PUNTA[id] = (k >= MUNDO.TODOS_DESDE) and (0.12 - k * 0.005) or 0.6
    FUERZA_PUNTA[id] = 3; MUNDO.CON_SUERTE[id] = true
end
function MUNDO.suerteActiva() return MUNDO.CON_SUERTE[save.punta] == true end
function MUNDO.suerte()   -- probabilidad de doble o mas, de triple y de bolsa de monedas
    if not MUNDO.suerteActiva() then return 0.3, 0, 0 end
    local m, nv = MEJORAS[7], save.suerte or 1
    return m.val[nv] / 100, m.triple[nv] / 100, m.bolsa[nv] / 100
end
-- se puede romper este cuadro? (las rocas ultra hondas tienen su propia regla)
function MUNDO.rompe(q)
    if not q or q.irrompible then return false end
    -- EL ESPACIO: sin la herramienta de ese planeta (o una de mas lejos) no se rompe nada
    if MUNDO.faltaHerr() then return false end
    if q.ultra then
        --[[ antes: sin la PUNTA MAXI
        if q.ultra >= 4 then return save.punta == "admin" end   -- ZONA ECLIPSE: solo la PUNTA ECLIPSE
        return save.punta == "admin" or save.punta == "arcoiris" or save.taladro >= 6 + q.ultra
        ]]
        -- if q.ultra >= 5 then return save.punta == "maxi" or save.punta == "corazon" end   (antes, sin las herramientas del espacio)
        if q.ultra >= 5 then return save.punta == "maxi" or save.punta == "corazon" or MUNDO.herrDe(save.punta) > 0 end   -- ZONA MAXI: SOLO la PUNTA MAXI
        -- if q.ultra >= 4 then return MUNDO.ECLIPSE[save.punta] == true end   (antes)
        -- (las herramientas del espacio ya no todas son ECLIPSE, pero todas siguen rompiendo estas rocas)
        if q.ultra >= 4 then return MUNDO.ECLIPSE[save.punta] == true or MUNDO.herrDe(save.punta) > 0 end   -- ZONA ECLIPSE: PUNTA ECLIPSE o PUNTA MAXI
        return MUNDO.ECLIPSE[save.punta] or MUNDO.herrDe(save.punta) > 0 or save.punta == "arcoiris" or save.taladro >= 6 + q.ultra
    end
    return fuerza() >= q.nec
end
local function tiempoCavar(ch)
    local q = CUADRO[ch]
    -- return (0.1 + 0.17 * q.dureza) * 3 / (2 + save.taladro)
    -- return (0.1 + 0.17 * q.dureza) * 3 / (2 + save.taladro) * (RAPIDEZ_PUNTA[save.punta] or 1)   (antes)
    -- (Maximo: "llegue al nucleo en 3 minutos") en los planetas todo es mas duro: la LUNA 3.3 veces y cada planeta mas lejos un poco mas
    local PA = PAISES[MUNDO.pais]
    local duro = (PA and PA.espacio) and (3 + 0.3 * PA.espacio) or 1
    -- LASER: con un pico del espacio puesto, cada nivel cava mas rapido (+100% = el doble en el nivel 10)
    local laser = (MUNDO.herrDe(save.punta) > 0) and (1 + (valorDe("laseresp") or 0) / 100) or 1
    -- return (0.1 + 0.17 * q.dureza) * 3 / (2 + save.taladro) * (RAPIDEZ_PUNTA[save.punta] or 1) * duro / laser   (antes)
    -- (2.0) TURBO TALADRO (sale en las CAJAS SORPRESA): cava 2.5 veces mas rapido un ratito
    local turbo = (MUNDO.V2 and MUNDO.V2.turboT > 0) and 0.4 or 1
    return (0.1 + 0.17 * q.dureza) * 3 / (2 + save.taladro) * (RAPIDEZ_PUNTA[save.punta] or 1) * duro / laser * turbo
end

local function sacarCuadro(c, r, porDinamita)
    local ch = letra(c, r)
    -- if ch == "." or ch == "b" then return end
    if ch == "." or CUADRO[ch].irrompible then return end   -- el metal y la roca del fondo no se rompen
    local q = CUADRO[ch]
    local cx, cy = (c - 1) * T + 4, (r - 1) * T + 4
    mapa[r][c] = "."
    DIBUJO.sucio = true
    if MUNDO.LGX then MUNDO.LGX.cavo(ch, q, porDinamita) end   -- (logros) cuenta lo que cavas
    if q.mineral then
        local mi = MIN[q.mineral]
        if cargaTotal() >= valorDe("mochila") then
            flotar("LLENO!", cx - 10, cy - 6, C.rojo)
            avisar("MOCHILA LLENA! VUELVE A LA TIENDA", C.rojo, 2)
            chispazo(cx, cy, 4, {mi.col})
        else
            save.carga[q.mineral] = (save.carga[q.mineral] or 0) + 1
            -- PUNTA DE ORO: 30% de sacar doble (si cabe)
            --[[ antes: siempre 30% con el poder de oro
            if tienePoder("oro") and rnd() < 0.3 and cargaTotal() < valorDe("mochila") then
                save.carga[q.mineral] = save.carga[q.mineral] + 1
                flotar("x2!", cx - 4, cy - 14, C.amarillo)
            end
            ]]
            -- ahora la mejora SUERTE sube la probabilidad (solo con la PUNTA DE ORO o la PUNTA ECLIPSE)
            -- if tienePoder("oro") then   (antes; ahora la PUNTA DIAMANTE tambien tiene suerte)
            if tienePoder("oro") or MUNDO.suerteActiva() then
                local doble, triple, bolsa = MUNDO.suerte()
                local x = rnd()
                if x < triple and cargaTotal() + 2 <= valorDe("mochila") then
                    save.carga[q.mineral] = save.carga[q.mineral] + 2
                    flotar("TRIPLE!", cx - 12, cy - 14, C.naranja)
                elseif x < doble and cargaTotal() < valorDe("mochila") then
                    save.carga[q.mineral] = save.carga[q.mineral] + 1
                    flotar("x2!", cx - 4, cy - 14, C.amarillo)
                end
                if bolsa > 0 and rnd() < bolsa then
                    local premio = math.floor((50 + mi.val) * PAISES[MUNDO.pais].paga)
                    ganar(premio)
                    flotar("BOLSA +$" .. din(premio), cx - 16, cy - 22, C.amarillo)
                end
            end
            flotar("+" .. mi.nombre, cx - textoAncho("+" .. mi.nombre) / 2, cy - 6, mi.col)
            chispazo(cx, cy, 8, {mi.col, C.blanco})
            if MUNDO.V2 then MUNDO.V2.sumarCombo(mi) end   -- (2.0) COMBO MINERO
            sonar((q.mineral >= 5) and SFX.raro or SFX.mineral)
            -- PUNTA IMAN: se trae los minerales que esten pegados
            if tienePoder("iman") and not porDinamita then
                for _, v in ipairs({{-1, 0}, {1, 0}, {0, -1}, {0, 1}}) do
                    local l = letra(c + v[1], r + v[2])
                    local q2 = CUADRO[l]
                    -- if q2 and q2.mineral and q2.nec <= fuerza() and r + v[2] > SUP then   (antes)
                    if q2 and q2.mineral and MUNDO.rompe(q2) and r + v[2] > SUP then
                        chispazo((c + v[1] - 1) * T + 4, (r + v[2] - 1) * T + 4, 6, {C.rojo, C.blanco})
                        sacarCuadro(c + v[1], r + v[2], true)
                    end
                end
            end
        end
    elseif ch == "c" then
        local i = reliquiaEn[r .. "," .. c] or 1
        -- local premio = 250 * i   (antes; ahora los paises lejanos pagan mas)
        local premio = math.floor(250 * i * PAISES[MUNDO.pais].paga)
        if not save.reliquias[i] then
            save.reliquias[i] = true
            avisar("RELIQUIA: " .. RELIQUIAS[i].nombre .. "!  +$" .. din(premio), C.amarillo, 4)
        else
            avisar("OTRO " .. RELIQUIAS[i].nombre .. "! +$" .. din(premio), C.amarillo, 3)
        end
        ganar(premio)
        sonar(SFX.reliquia)
        chispazo(cx, cy, 16, ARCOIRIS)
        guardar()
    elseif ch == "~" then
        -- if not porDinamita then danar(math.floor(valorDe("blindaje") * 0.3) + 5, "AY! LAVA") end
        if not porDinamita and not tienePoder("fuego") then danar(math.floor(valorDe("blindaje") * 0.3) + 5, "AY! LAVA")
        elseif not porDinamita then flotar("FUEGO!", cx - 10, cy - 6, C.naranja) end
        chispazo(cx, cy, 10, {C.naranja, C.amarillo, C.rojo})
    elseif ch == "g" then
        if not porDinamita then
            danar(12, "BUM! ERA ROCA CON GAS")
            sonar(SFX.boom)
            for dr = -1, 1 do for dc = -1, 1 do
                local l = letra(c + dc, r + dr)
                if (l == "t" or l == "r") and r + dr > SUP then mapa[r + dr][c + dc] = "." end
            end end
            sacudir(0.35, 0.5, C.verde)
        end
        chispazo(cx, cy, 14, {C.verde, C.amarillo, C.blanco})
    elseif ch == "o" then
        -- vasija de las tumbas: monedas
        local premio = math.floor((40 + 30 * zonaDe(r - SUP)) * PAISES[MUNDO.pais].paga)
        ganar(premio)
        flotar("+$" .. din(premio), cx - 8, cy - 6, C.amarillo)
        chispazo(cx, cy, 12, {C.amarillo, C.naranja, C.blanco})
        sonar(SFX.raro)
    elseif ch == "e" then
        -- GEODA: adentro trae varios minerales de esa hondura
        local m = r - SUP
        local cand = {}
        for i, mi in ipairs(MIN) do if m >= mi.desde and m <= mi.hasta then cand[#cand + 1] = i end end
        if #cand == 0 then cand[1] = 1 end
        local n, saco = rnd(3, 5), 0
        for k = 1, n do
            if cargaTotal() < valorDe("mochila") then
                local i = cand[rnd(1, #cand)]
                save.carga[i] = (save.carga[i] or 0) + 1
                saco = saco + 1
            end
        end
        if saco > 0 then flotar("GEODA! +" .. saco, cx - 14, cy - 6, C.cian)
        else avisar("MOCHILA LLENA! VUELVE A LA TIENDA", C.rojo, 2) end
        chispazo(cx, cy, 16, ARCOIRIS)
        sonar(SFX.raro)
    elseif ch == "h" then
        -- COFRE ECLIPSE: mucho dinero
        local premio = math.floor(8000 * PAISES[MUNDO.pais].paga)
        ganar(premio)
        flotar("+$" .. din(premio), cx - 12, cy - 6, C.amarillo)
        avisar("COFRE ECLIPSE! +$" .. din(premio), C.amarillo, 2)
        chispazo(cx, cy, 18, {C.amarillo, {0.8, 0.4, 1}, C.blanco})
        sonar(SFX.reliquia)
    elseif ch == "f" then
        -- ATRAVESASTE TODO EL PLANETA! (la salida del otro lado)
        local pp = save.paises[MUNDO.pais]
        final = {t = 0, atraveso = true, nueva = not pp.medalla}
        -- (la salida solo la rompe la PUNTA MAXI: cruzaste la ZONA MAXI) puede abrir el PAIS SECRETO
        -- local sec = #PAISES   (antes; ahora el ultimo es la MINA DIFICIL)
        local sec = MUNDO.POS[13]
        local antesSecreto = MUNDO.desbloqueado(sec)
        -- TERMINAR MAXILANDIA: se acaba el juego y se abre la MINA DIFICIL
        if PAISES[MUNDO.pais].secreto then final.fin = true; final.dificil = not MUNDO.desbloqueado(MUNDO.POS[14]) end
        save.cruceMaxi = true
        if not antesSecreto and MUNDO.desbloqueado(sec) then final.secreto = true end
        pp.medalla = true
        save.medallas = (save.medallas or 0) + 1
        final.premio = math.floor(250000 * PAISES[MUNDO.pais].paga)
        ganar(final.premio)
        sonar(SFX.reliquia)
        sacudir(0.6, 1, C.blanco)
        chispazo(cx, cy, 50, ARCOIRIS)
        tocarMusica("titulo")
        guardar()
    elseif ch == "n" then
        final = {t = 0}
        save.corazones = save.corazones + 1
        -- el corazon de ESTE pais (con los 14 se abren 3 secretos)
        local antesTodos = MUNDO.todosCorazones()
        save.paises[MUNDO.pais].corazon = true
        if not antesTodos and MUNDO.todosCorazones() then final.todos = true; MUNDO.todos = true; save.puntas.corazon = true end
        -- ganar(25000)   (antes; ahora cada pais paga lo suyo)
        final.premio = math.floor(25000 * PAISES[MUNDO.pais].paga)
        ganar(final.premio)
        final.antes = MUNDO.desbloqueado(MUNDO.pais + 1)
        sonar(SFX.reliquia)
        sacudir(0.5, 0.9, C.blanco)
        chispazo(cx, cy, 40, ARCOIRIS)
        tocarMusica("titulo")
    else
        chispazo(cx, cy, 4, {ZONAS[zonaDe(r - SUP)].tierra, ZONAS[zonaDe(r - SUP)].roca})
        if MUNDO.todos then chispazo(cx, cy, 3, {{1, 0.3, 0.5}, {1, 0.6, 0.75}}) end   -- corazoncitos al cavar
        if MUNDO.V2 and not porDinamita then MUNDO.V2.sorpresa(r, cx, cy) end   -- (2.0) CAJA SORPRESA
    end
end

local function intentarCavar(c, r, dir)
    if c < 1 or c > COLS or r <= SUP - 1 then return false end
    local ch = letra(c, r)
    -- if ch == "." then return false end   (antes; el agua tampoco se cava: se nada)
    if PASA[ch] then return false end
    local q = CUADRO[ch]
    -- if save.taladro < q.nec then   (antes; ahora la punta laser da +1 de fuerza)
    -- if fuerza() < q.nec then   (antes; ahora tambien las rocas ultra hondas)
    if not MUNDO.rompe(q) then
        if j.avisoNec <= 0 then
            j.avisoNec = 1
            sonar(SFX.no)
            if ch == "m" then avisar("PISO DE METAL: NO SE PUEDE ROMPER", C.gris, 1.5)
            elseif MUNDO.faltaHerr() then avisar("AQUI NECESITAS " .. MUNDO.herrNombre(), C.rojo, 2.5)
            elseif q.ultra and q.ultra >= 5 then avisar("SOLO LA PUNTA MAXI ROMPE ESTA ROCA", C.amarillo, 2.2)
            elseif q.ultra and q.ultra >= 4 then avisar("SOLO LA PUNTA ECLIPSE PUEDE ABRIR ESTA ZONA", C.morado or C.rojo, 2.2)
            elseif q.ultra then avisar("NECESITAS LA PUNTA ARCOIRIS O MEJORAR EL TALADRO", C.rojo, 2.2)
            -- elseif q.nec > 6 then   (antes: el taladro llegaba al 6)
            elseif q.nec > 12 then avisar("ESTA ROCA NO SE PUEDE ROMPER", C.gris, 1.5)
            else avisar("NECESITAS TALADRO NIVEL " .. q.nec, C.rojo, 1.8) end
        end
        return false
    end
    local x1, y1 = (c - 1) * T + 1, (r - 1) * T + 1
    -- if dir ~= "abajo" then y1 = j.y end   (antes: no se cavaba hacia arriba)
    if dir ~= "abajo" and dir ~= "arriba" then y1 = j.y end
    j.dig = {c = c, r = r, t = 0, dur = tiempoCavar(ch), x0 = j.x, y0 = j.y, x1 = x1, y1 = y1, dir = dir, son = 0}
    j.vx, j.vy = 0, 0
    return true
end

-- ------------------------------------------------------------------ dinamita y teletransporte
local function ponerDinamita()
    if save.dinamita <= 0 then avisar("NO TIENES DINAMITA. COMPRA EN LA TIENDA", C.gris, 2); sonar(SFX.no); return end
    if metros() < 1 then avisar("AQUI NO! BAJA A LA MINA", C.gris, 1.5); sonar(SFX.no); return end
    save.dinamita = save.dinamita - 1
    dinamitas[#dinamitas + 1] = {x = j.x + 3, y = j.y + j.h - 2, t = 1.3}
    sonar(SFX.mecha)
    avisar("ALEJATE! 3, 2, 1...", C.naranja, 1.3)
end

local function explotar(d)
    local c, r = math.floor(d.x / T) + 1, math.floor(d.y / T) + 1
    for dr = -1, 1 do for dc = -1, 1 do
        local l = letra(c + dc, r + dr)
        -- if l ~= "." and l ~= "b" and l ~= "n" and r + dr > SUP then sacarCuadro(c + dc, r + dr, true) end
        -- if l ~= "." and l ~= "n" and not CUADRO[l].irrompible and r + dr > SUP then   (antes)
        -- la dinamita no abre las rocas ultra si tu punta o taladro no pueden (ni la salida del planeta)
        if l ~= "." and l ~= "n" and l ~= "f" and not CUADRO[l].irrompible and (not CUADRO[l].ultra or MUNDO.rompe(CUADRO[l])) and r + dr > SUP then
            local zz = ZONAS[zonaDe(math.max(0, r + dr - SUP))]
            for k = 1, 3 do particula((c + dc - 1) * T + 4, (r + dr - 1) * T + 4, rnd(-70, 70), rnd(-110, -10), 0.6 + rnd() * 0.4, (k == 1) and zz.roca or zz.tierra, 2) end
            sacarCuadro(c + dc, r + dr, true)
        end
    end end
    for _, b in ipairs(bichos) do
        if not b.muerto and not b.jefe and math.abs(b.x - d.x) < 22 and math.abs(b.y - d.y) < 22 then   -- (el guardian aguanta la dinamita)
            b.muerto = true
            chispazo(b.x + 3, b.y + 2, 8, {C.verde, C.amarillo})
            ganar(20)
            flotar("+$20", b.x, b.y - 4, C.amarillo)
        end
    end
    sonar(SFX.boom)
    -- temblor = 0.4
    sacudir(0.45, 0.6, C.amarillo)
    chispazo(d.x, d.y, 24, {C.naranja, C.amarillo, C.blanco, C.rojo})
    chispazo(d.x, d.y, 8, {C.gris, C.oscuro}, 2)
end

local function usarTeleporte()
    if save.teleporte <= 0 then avisar("NO TIENES TELEPORTE. COMPRA EN LA TIENDA", C.gris, 2); sonar(SFX.no); return end
    if metros() < 2 then sonar(SFX.no); return end
    save.teleporte = save.teleporte - 1
    chispazo(j.x + 3, j.y + 3, 20, {C.cian, C.blanco, C.morado})
    irSuperficie()
    sonar(SFX.tele)
    chispazo(j.x + 3, j.y + 3, 20, {C.cian, C.blanco, C.morado})
    avisar("TELETRANSPORTE! YA ESTAS ARRIBA", C.cian, 2)
end

local function usarBotiquin()
    if save.botiquin <= 0 then avisar("NO TIENES BOTIQUIN. COMPRA EN LA TIENDA", C.gris, 2); sonar(SFX.no); return end
    if j.vida >= valorDe("blindaje") then avisar("YA TIENES TODA LA VIDA", C.gris, 1.5); sonar(SFX.no); return end
    save.botiquin = save.botiquin - 1
    j.vida = valorDe("blindaje")
    sonar(SFX.compra); chispazo(j.x + 3, j.y + 3, 14, {C.verde, C.blanco})
    avisar("BOTIQUIN! VIDA LLENA", C.verde, 1.8)
end

local function usarBidon()
    if save.bidon <= 0 then avisar("NO TIENES BIDON DE GAS. COMPRA EN LA TIENDA", C.gris, 2); sonar(SFX.no); return end
    if j.gas >= valorDe("tanque") - 0.5 then avisar("TU TANQUE YA ESTA LLENO", C.gris, 1.5); sonar(SFX.no); return end
    save.bidon = save.bidon - 1
    j.gas = math.min(valorDe("tanque"), j.gas + valorDe("tanque") * 0.5)
    sonar(SFX.gas); chispazo(j.x + 3, j.y + 3, 10, {C.naranja, C.amarillo})
    avisar("BIDON! +MEDIO TANQUE", C.naranja, 1.8)
end

-- VAGONETAS: en cada puesto suben a la superficie; arriba bajan al puesto mas hondo que ya visitaste
local function subirVagoneta()
    chispazo(j.x + 3, j.y + 3, 16, {C.amarillo, C.gris})
    irSuperficie()
    sonar(SFX.tele)
    avisar("LA VAGONETA TE SUBIO A LA SUPERFICIE!", C.amarillo, 2.5)
end
local function bajarVagoneta()
    if (save.puestos or 0) < 1 then avisar("PRIMERO LLEGA CAVANDO A UN PUESTO AVANZADO", C.gris, 2.5); sonar(SFX.no); return end
    local f = filaPuesto(save.puestos)
    j.x, j.y, j.vx, j.vy, j.dig = 100, (f - 1) * T - j.h - 0.001, 0, 0, nil
    j.enZona = "vagoneta"
    camY = math.max(0, j.y - 96)
    sonar(SFX.tele)
    -- avisar("BAJASTE AL PUESTO " .. save.puestos .. " (" .. PUESTOS[save.puestos] .. " M)", C.amarillo, 2.5)   (la fuente no tiene parentesis)
    avisar("BAJASTE AL PUESTO " .. save.puestos .. ": " .. PUESTOS[save.puestos] .. " M", C.amarillo, 2.5)
end

-- ------------------------------------------------------------------ entrada
--[[ antes: una tabla nueva y la lista de controles nueva en cada cuadro
local function leerEntrada()
    local kb = love.keyboard.isDown
    local e = {izq = kb("left", "a"), der = kb("right", "d"), arriba = kb("up", "w"), abajo = kb("down", "s"),
        volar = kb("z", "space", "j")}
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
    e.volar = e.volar or e.arriba
    entrada = e
end
]]
-- la lista de controles solo se pide cuando se conecta o desconecta uno
local CONTROLES = {lista = nil}
function CONTROLES.todos()
    if not CONTROLES.lista then CONTROLES.lista = love.joystick.getJoysticks() end
    return CONTROLES.lista
end
function love.joystickadded() CONTROLES.lista = nil end
function love.joystickremoved() CONTROLES.lista = nil end
local function leerEntrada()
    -- local kb = love.keyboard.isDown   (antes: le preguntaba al teclado tecla por tecla en cada cuadro)
    local kb = MUNDO.TEC.esta   -- (3.0) OPTIMIZACION: las teclas se apuntan cuando se aprietan y se sueltan
    MUNDO.TEC.revisar()
    local e = entrada
    e.izq, e.der, e.arriba, e.abajo = kb("left", "a"), kb("right", "d"), kb("up", "w"), kb("down", "s")
    e.volar = kb("z", "space", "j")
    local lista = CONTROLES.todos()
    for n = 1, #lista do
        local js = lista[n]
        if js:isGamepad() then
            local ax, ay = js:getGamepadAxis("leftx"), js:getGamepadAxis("lefty")
            e.izq = e.izq or js:isGamepadDown("dpleft") or ax < -0.45
            e.der = e.der or js:isGamepadDown("dpright") or ax > 0.45
            e.arriba = e.arriba or js:isGamepadDown("dpup") or ay < -0.5
            e.abajo = e.abajo or js:isGamepadDown("dpdown") or ay > 0.5
            e.volar = e.volar or js:isGamepadDown("a")
        end
    end
    e.volar = e.volar or e.arriba
    entrada = e
end

-- ------------------------------------------------------------------ actualizar
local function actualizarRobot(dt)
    j.inv = math.max(0, j.inv - dt)
    j.avisoNec = math.max(0, j.avisoNec - dt)
    local e = entrada
    local gasto = 0.04
    -- cavando: el robot se mueve solito hacia el cuadro
    if j.dig then
        local d = j.dig
        d.t = d.t + dt
        d.son = d.son - dt
        if d.son <= 0 then d.son = 0.11; sonar(SFX.cavar) end
        -- if rnd() < 0.5 then chispazo((d.c - 1) * T + 4, (d.r - 1) * T + 4, 1, {ZONAS[zonaDe(d.r - SUP)].tierra, C.gris}) end   (antes: una tabla nueva en cada cuadro)
        if rnd() < 0.5 then   -- (2.0) la misma tabla de colores se reusa
            local cc = FX.colsCavar
            if not cc then cc = {C.gris, C.gris}; FX.colsCavar = cc end
            cc[1] = ZONAS[zonaDe(d.r - SUP)].tierra
            chispazo((d.c - 1) * T + 4, (d.r - 1) * T + 4, 1, cc)
        end
        -- (2.0) TURBO TALADRO: chispas de colores mientras cavas
        if MUNDO.V2 and MUNDO.V2.turboT > 0 and rnd() < 0.6 then
            particula((d.c - 1) * T + 4, (d.r - 1) * T + 4, rnd(-50, 50), rnd(-80, 10), 0.5, ARCOIRIS[rnd(#ARCOIRIS)], 1)
        end
        local p = math.min(1, d.t / d.dur)
        j.x = d.x0 + (d.x1 - d.x0) * p
        j.y = d.y0 + (d.y1 - d.y0) * p
        -- gasto = 0.16
        gasto = tienePoder("turbo") and 0.08 or 0.16
        if p >= 1 then
            j.dig = nil
            sacarCuadro(d.c, d.r)
            -- PUNTA ANCHA: hacia abajo tambien rompe los de los lados
            if tienePoder("ancha") and d.dir == "abajo" then
                for dc = -1, 1, 2 do
                    local l = letra(d.c + dc, d.r)
                    local q2 = CUADRO[l]
                    -- if q2 and l ~= "n" and q2.nec <= fuerza() then ... end   (antes)
                    if q2 and l ~= "n" and l ~= "f" and MUNDO.rompe(q2) then sacarCuadro(d.c + dc, d.r, l == "~" or l == "g") end
                end
            end
            j.x, j.y = d.x1, d.y1
        end
        j.gas = j.gas - gasto * dt
        return
    end
    -- caminar y volar
    local dir = (e.der and 1 or 0) - (e.izq and 1 or 0)
    if dir ~= 0 then j.mira = dir end
    --[[ antes: siempre igual
    local vel = 52
    local acel = j.suelo and 500 or 300
    ]]
    -- PAISES: el hielo resbala, el lodo frena y en el agua todo va mas lento
    local vel = 52
    local acel = j.suelo and 500 or 300
    local pisa = j.suelo and letra(math.floor((j.x + 3) / T) + 1, math.floor((j.y + j.h + 1) / T) + 1)
    local enAgua = letra(math.floor((j.x + 3) / T) + 1, math.floor((j.y + 3.5) / T) + 1) == "w"
    j.resbala = pisa == "i"
    if pisa == "i" then acel = 70
    elseif pisa == "l" then vel = 28 end
    if enAgua then vel = 32; acel = 200 end
    local objetivo = dir * vel
    if j.vx < objetivo then j.vx = math.min(objetivo, j.vx + acel * dt)
    elseif j.vx > objetivo then j.vx = math.max(objetivo, j.vx - acel * dt) end
    if dir ~= 0 then gasto = 0.1 end
    local maxSube = valorDe("helice")
    -- if e.volar and not e.abajo then   (antes)
    if MUNDO.V4.enEscalera() then   -- (4.0) ESCALERA: ARRIBA o A sube, ABAJO baja, sin gastar gasolina de la helice
        j.vy = (e.volar and not e.abajo) and -46 or (e.abajo and 46 or 0)
        j.helice = j.helice + dt * 6
    elseif e.volar and not e.abajo then
        j.vy = math.max(-maxSube, j.vy - (330 + maxSube * 4) * dt)
        if enAgua then j.vy = math.max(j.vy, -maxSube * 0.6) end
        gasto = 0.22
        j.helice = j.helice + dt * 40
        tGas = tGas - dt
        if tGas <= 0 then tGas = 0.12; sonar(SFX.motor) end
        -- if rnd() < 0.4 then parts[#parts + 1] = {x = j.x + 3 + rnd(-2, 2), y = j.y + j.h, vx = rnd(-10, 10), vy = 40, vida = 0.3, col = C.gris} end
        if rnd() < 0.4 then particula(j.x + 3 + rnd(-2, 2), j.y + j.h, rnd(-10, 10), 40, 0.3, C.gris) end
    else
        -- j.vy = math.min(220, j.vy + 320 * dt)   (antes; EL ESPACIO: cada planeta con su gravedad)
        j.vy = math.min(220, j.vy + 320 * (MUNDO.grav or 1) * dt)
        j.helice = j.helice + dt * 6
    end
    if enAgua then
        j.vy = math.min(j.vy, 45)   -- en el agua se hunde despacito
        if rnd() < 0.08 then particula(j.x + 3 + rnd(-2, 2), j.y, rnd(-4, 4), -30, 0.5, C.cian) end
    end
    j.choco = false
    -- local antes = moverCuerpo(j, dt)
    -- antes se movia todo de un jalon: cayendo rapido con pocos cuadros por segundo podia quedar
    -- metido dentro de un cuadro. Ahora se mueve en pasitos de maximo 3 pixeles.
    local antes = j.vy
    local pasos = math.max(1, math.ceil(math.max(math.abs(j.vx), math.abs(j.vy)) * dt / 3))
    local tocoSuelo = false
    for k = 1, pasos do
        moverCuerpo(j, dt / pasos)
        if j.suelo then tocoSuelo = true end
    end
    j.suelo = tocoSuelo
    if j.y < 0 then j.y = 0; j.vy = math.max(0, j.vy) end   -- no se sale por el cielo
    -- HONGO SALTARIN (ISLA DE HONGOS): si caes encima rebotas y no te haces dano (ABAJO para quedarte y cavar)
    if j.suelo and not e.abajo and letra(math.floor((j.x + 3) / T) + 1, math.floor((j.y + j.h + 1) / T) + 1) == "j" then
        j.vy = -math.max(150, math.min(240, antes * 0.85 + 50))
        j.suelo = false
        antes = 0
        sonar(SFX.boing)
        chispazo(j.x + 3, j.y + j.h, 4, {{1, 0.35, 0.45}, C.blanco})
    end
    if j.suelo and antes > 205 then danar(math.floor((antes - 205) / 4) + 2, "PUM! CAISTE MUY FUERTE"); sacudir(0.2) end
    if j.suelo and antes > 110 then   -- polvito al aterrizar
        for k = -1, 1, 2 do for n = 1, 3 do particula(j.x + 3 + k * 3, j.y + j.h, k * (15 + rnd() * 25), -10 - rnd() * 20, 0.35, C.gris) end end
    end
    -- empezar a cavar: abajo, o hacia un lado si estas en el piso empujando una pared
    if j.suelo then
        local cc = math.floor((j.x + 3) / T) + 1
        local fila = math.floor((j.y + 3.5) / T) + 1
        if e.abajo then
            local rAbajo = math.floor((j.y + j.h + 0.5) / T) + 1
            intentarCavar(cc, rAbajo, "abajo")
        elseif dir ~= 0 then
            local cl = (dir > 0) and (math.floor((j.x + j.w + 0.5) / T) + 1) or (math.floor((j.x - 0.5) / T) + 1)
            if solido(cl, fila) and math.abs(j.vx) < 1 and fila >= SUP then intentarCavar(cl, fila, (dir > 0) and "der" or "izq") end
        end
    elseif e.volar and not e.abajo and j.vy == 0 and not j.dig then
        -- PAISES: la arena y las rocas sueltas que te caen encima se pueden cavar hacia ARRIBA
        -- (si no, te quedarias atrapado en el tunel)
        local cc = math.floor((j.x + 3) / T) + 1
        local rArriba = math.floor((j.y - 0.5) / T) + 1
        local l = letra(cc, rArriba)
        -- if CUADRO[l] and CUADRO[l].cae and rArriba > SUP then intentarCavar(cc, rArriba, "arriba") end   (antes)
        -- (pedido de Maximo) la PUNTA MAXI es la unica que cava cualquier cosa hacia ARRIBA
        -- local maxiArriba = save.punta == "maxi" and l ~= "m"   (antes; las herramientas del espacio tambien)
        local maxiArriba = (save.punta == "maxi" or MUNDO.herrDe(save.punta) > 0) and l ~= "m"
        if CUADRO[l] and (CUADRO[l].cae or maxiArriba) and rArriba > SUP then intentarCavar(cc, rArriba, "arriba") end
    end
    j.gas = j.gas - gasto * dt
end

--[[ antes estaban dentro de actualizarJuego (se creaban 60 veces por segundo)
    local function derrotar(b, como)
        b.muerto = true
        local premio = (PREMIO_BICHO[b.tipo] or 15) * b.zona
        save.dinero = math.min(DIN_MAX, save.dinero + premio)
        save.derrotados = (save.derrotados or 0) + 1
        flotar("+$" .. din(premio), b.x - 4, b.y - 6, C.amarillo)
        chispazo(b.x + 3, b.y + 2, 10, {C.verde, C.amarillo, C.blanco})
        sonar(SFX.mineral)
        if como then avisar(como, C.verde, 1) end
    end
    local MORDIDAS = {bicho = "UN BICHO TE MORDIO!", murcielago = "UN MURCIELAGO TE PICO!", lava = "UN GUSANO DE LAVA TE QUEMO!", fantasma = "UN FANTASMA TE ASUSTO!"}
]]
local MORDIDAS = {bicho = "UN BICHO TE MORDIO!", murcielago = "UN MURCIELAGO TE PICO!", lava = "UN GUSANO DE LAVA TE QUEMO!", fantasma = "UN FANTASMA TE ASUSTO!"}
for tipo, d in pairs(MUNDO.BICHOS) do MORDIDAS[tipo] = d.mordida end
local COLS_DERROTA = {C.verde, C.amarillo, C.blanco}
local function derrotar(b, como)
    -- los grandotes (momia, oso, troll, yeti) aguantan un golpe
    if b.vida and b.vida > 1 and not b.golpeado then
        b.vida = b.vida - 1
        b.congelado = 0.6
        chispazo(b.x + 3, b.y + 2, 8, COLS_DERROTA)
        sonar(SFX.golpe)
        avisar("ES FUERTE! OTRO GOLPE", C.amarillo, 1)
        return
    end
    b.muerto = true
    -- local premio = (PREMIO_BICHO[b.tipo] or 15) * b.zona   (antes; ahora los paises lejanos pagan mas)
    local premio = math.floor((PREMIO_BICHO[b.tipo] or 15) * b.zona * PAISES[MUNDO.pais].paga)
    ganar(premio)
    save.derrotados = math.min(9999999, (save.derrotados or 0) + 1)
    flotar("+$" .. din(premio), b.x - 4, b.y - 6, C.amarillo)
    chispazo(b.x + 3, b.y + 2, 10, COLS_DERROTA)
    sonar(SFX.mineral)
    sacudir(0.12)
    if como then avisar(como, C.verde, 1) end
    -- if b.jefe then avisar("DERROTASTE AL GUARDIAN ECLIPSE! +$" .. premio, C.amarillo, 3); sacudir(0.4, 0.6, C.blanco) end   (antes: todos se llamaban igual)
    if b.jefe then avisar("DERROTASTE AL " .. (MUNDO.JEFES[b.tipo] or "GUARDIAN ECLIPSE") .. "! +$" .. din(premio), C.amarillo, 3); sacudir(0.4, 0.6, C.blanco) end
    -- MUNDO PERDIDO: venciste al GUSANO REY: se abre la BAZUCA en la tienda
    if b.tipo == "gusanorey" then
        save.gusano = true
        chispazo(b.x + 3, b.y + 2, 30, {C.naranja, C.amarillo, C.rojo})
        sacudir(0.6, 0.8, C.naranja)
        avisar("VENCISTE AL GUSANO REY! BAZUCA EN LA TIENDA", C.amarillo, 4)
        guardar()
    end
    -- EL AGUJERO NEGRO: el jefe final. TERMINASTE EXCAVABOT!
    if b.tipo == "agujero" then
        save.agujero = true
        final = {t = 0, galaxia = true, premio = premio}
        chispazo(b.x + 3, b.y + 2, 40, ARCOIRIS)
        sacudir(0.8, 1.2, C.blanco)
        tocarMusica("titulo")
        guardar()
    end
end

-- CONSEJO DEL PUESTO: al llegar te recomienda la punta de taladro para la zona de abajo,
-- segun lo que de verdad hay abajo (lava, enemigos, roca dura, minerales) y tu gasolina
local RAZONES = {
    fuego = "PORQUE HAY MUCHA LAVA ABAJO", hielo = "PORQUE HAY MUCHOS ENEMIGOS ABAJO",
    laserE = "PORQUE HAY MUCHOS ENEMIGOS ABAJO", laser = "PORQUE TU TALADRO NO ROMPE TODO",
    diamante = "PORQUE HAY MUCHA ROCA DURA ABAJO", turbo = "PORQUE TU GASOLINA NO ALCANZA",
    iman = "PORQUE HAY MUCHOS MINERALES ABAJO", oro = "PORQUE ABAJO HAY GEMAS VALIOSAS",
    ultra = "PORQUE ABAJO LA ROCA ES ULTRA DURA",
}
local function recomendarPunta(i)
    local f = filaPuesto(i)
    -- local hasta = (i < #PUESTOS) and (filaPuesto(i + 1) - 5) or (PROF - 11)   (antes)
    local hasta = (i < #PUESTOS) and (filaPuesto(i + 1) - 5) or (PROF - 11)
    if PUESTOS[i] < FONDO_MINA then hasta = math.min(hasta, MUNDO.base - 11) end   -- los de arriba miran hasta el nucleo
    local total, lava, duro, fuerte, gemas = 0, 0, 0, 0, 0
    local ultra = 0
    for r = f + 3, hasta do
        local fila = mapa[r]
        for c = 1, COLS do
            local ch = fila[c]
            local q = CUADRO[ch]
            total = total + 1
            if ch == "~" then lava = lava + 1 elseif ch == "p" then duro = duro + 1 end
            -- if q and not q.irrompible and q.nec > save.taladro then fuerte = fuerte + 1 end   (antes)
            if q and q.ultra then ultra = ultra + 1
            elseif q and not q.irrompible and q.nec > save.taladro then fuerte = fuerte + 1 end
            if q and q.mineral and q.mineral >= 5 then gemas = gemas + 1 end
        end
    end
    local enemigos = 0
    for _, b in ipairs(bichos) do
        local br = math.floor(b.y / T) + 1
        if not b.muerto and br > f and br <= hasta then enemigos = enemigos + 1 end
    end
    local filas = math.max(1, hasta - f)
    local info = {lava = lava / total, enemigos = enemigos / filas, duro = duro / total, fuerte = fuerte / total, gemas = gemas, ultra = ultra / total}
    -- abajo hay roca ultra dura: la PUNTA ARCOIRIS (o el taladro 7, 8, 9)
    if info.ultra > 0.25 and save.taladro < 9 then return "arcoiris", "ultra", info end
    if info.lava > 0.03 then return "fuego", "fuego", info end
    if info.enemigos > 0.15 then
        if save.puntas.laser and not save.puntas.hielo then return "laser", "laserE", info end
        return "hielo", "hielo", info
    end
    if info.fuerte > 0.25 and save.taladro + 1 >= 3 then return "laser", "laser", info end
    if j.gas < valorDe("tanque") * 0.35 or valorDe("tanque") < filas * 0.3 then return "turbo", "turbo", info end
    if info.duro > 0.25 then return "diamante", "diamante", info end
    if gemas > 12 then return "oro", "oro", info end
    return "iman", "iman", info
end
local function darConsejo(i)
    j.consejoPuesto = i
    local lineas, col
    if save.punta == "arcoiris" and PUESTOS[i] > FONDO_MINA then
        -- en el puesto ultra hondo: la arcoiris rompe todo menos la puerta de la ZONA ECLIPSE
        j.recomendada = "admin"
        lineas = {"TU PUNTA ARCOIRIS ROMPE ESTA ROCA", "LA ZONA ECLIPSE SOLO SE ABRE", "CON LA PUNTA ECLIPSE: $" .. din(puntaInfo("admin").precio)}
        col = C.verde
    elseif save.punta == "arcoiris" or MUNDO.ECLIPSE[save.punta] then
        j.recomendada = nil
        lineas = {"TU " .. puntaInfo(save.punta).nombre .. " YA ES LA MEJOR!", "TIENE TODOS LOS PODERES JUNTOS", "NO NECESITAS OTRA"}
        col = C.verde
    else
        local id, rz = recomendarPunta(i)
        local pr = puntaInfo(id)
        j.recomendada = id
        local l3
        if save.punta == id then l3 = "YA LA TRAES PUESTA. MUY BIEN!"
        elseif save.puntas[id] then l3 = "YA ES TUYA: PONLA EN LA TIENDA"
        else l3 = "CUESTA $" .. din(pr.precio) .. " EN LA TIENDA" end
        lineas = {"TE RECOMIENDO: " .. pr.nombre, RAZONES[rz], l3}
        col = pr.col
    end
    FX.consejo = {lineas = lineas, t = 7, col = col, puesto = i}
end

-- ------------------------------------------------------------------ PAISES: enemigos nuevos
do
local function sobrePiso(b, nx)   -- hay piso adelante (para no caerse de la orilla)
    local c = math.floor((nx + ((b.vx > 0) and b.w or 0)) / T) + 1
    return not PASA[letra(c, math.floor((b.y + b.h + 1) / T) + 1)]
end
local function caminar(b, dt, vx)
    local nx = b.x + vx * dt
    if hayColision(nx, b.y, b.w, b.h) or not sobrePiso(b, nx) then return false end
    b.x = nx
    return true
end
function MUNDO.moverBicho(b, dt, dxj, dyj)
    local d = MUNDO.BICHOS[b.tipo]
    local mov = b.mov
    local cerca = math.abs(dxj) < 80 and math.abs(dyj) < 14
    if mov == "camina" then
        if not caminar(b, dt, b.vx) then b.vx = -b.vx end
    elseif mov == "persigue" then
        if cerca then
            b.vx = (dxj > 0 and 1 or -1) * d.vel2
            caminar(b, dt, b.vx)               -- si no puede seguir, te espera en la orilla
        else
            b.vx = (b.vx >= 0 and 1 or -1) * d.vel
            if not caminar(b, dt, b.vx) then b.vx = -b.vx end
        end
    elseif mov == "embiste" then
        local lanza = math.abs(dxj) < 30 and math.abs(dyj) < 8
        if lanza then b.vx = (dxj > 0 and 1 or -1) * d.vel2 else b.vx = (b.vx >= 0 and 1 or -1) * d.vel end
        if not caminar(b, dt, b.vx) then b.vx = -b.vx end
    elseif mov == "salta" then
        b.vy = (b.vy or 0) + 260 * dt
        local ny = b.y + b.vy * dt
        if hayColision(b.x, ny, b.w, b.h) then
            if b.vy > 0 then b.suelo = true end
            b.vy = 0
        else
            b.y = ny
            if b.vy > 30 then b.suelo = false end
        end
        if b.suelo then
            b.espera = b.espera - dt
            if b.espera <= 0 then
                b.espera = 1 + rnd() * 1.8
                b.vy = -d.salto
                b.suelo = false
                if math.abs(dxj) < 70 and math.abs(dyj) < 40 then b.vx = (dxj > 0 and 1 or -1) * d.vel end
            elseif d.anda then
                if not caminar(b, dt, b.vx) then b.vx = -b.vx end
            end
        else
            local nx = b.x + b.vx * dt
            if hayColision(nx, b.y, b.w, b.h) then b.vx = -b.vx else b.x = nx end
        end
    elseif mov == "cuelga" then
        -- cuelga del techo y baja con su hilo cuando pasas abajo
        b.y0 = b.y0 or b.y
        if b.baja then
            local ny = b.y + 55 * dt
            if hayColision(b.x, ny, b.w, b.h) or ny > b.y0 + 64 then b.baja = false else b.y = ny end
        elseif b.y > b.y0 then
            b.y = math.max(b.y0, b.y - 16 * dt)
        elseif math.abs(dxj) < 9 and dyj > 0 and dyj < 70 then
            b.baja = true
        end
    elseif mov then
        MUNDO.moverNuevo(b, dt, dxj, dyj, d, mov)   -- MUNDO PERDIDO: topo, robot bomba, dron, pez y GUSANO REY
    end
end

-- ------------------------------------------------------------------ MUNDO PERDIDO: como se mueven los enemigos nuevos
MUNDO.balasE = {}   -- las balas de los enemigos (del DRON y del GUSANO REY)
MUNDO.CAVA = {t = true, a = true, l = true, s = true, i = true, j = true}           -- lo que cava el TOPO
MUNDO.CAVA_REY = {t = true, a = true, l = true, s = true, i = true, j = true, r = true, p = true, g = true}   -- y el GUSANO REY
function MUNDO.danoExtra()   -- cuanto mas pegan los enemigos de este lugar (antes era MUNDO.pais - 1)
    local P = PAISES[MUNDO.pais]
    return (P and P.dano) or (MUNDO.pais - 1)
end
function MUNDO.disparoEnemigo(x, y, tx, ty, vel, dano, col, txt, atraviesa)
    local B = MUNDO.balasE
    if #B >= 30 then return end
    local dx, dy = tx - x, ty - y
    local d = math.max(1, math.sqrt(dx * dx + dy * dy))
    B[#B + 1] = {x = x, y = y, vx = dx / d * vel, vy = dy / d * vel, t = 2.5, dano = dano, col = col, txt = txt, atraviesa = atraviesa}
end
function MUNDO.esAgua(x, y) return letra(math.floor(x / T) + 1, math.floor(y / T) + 1) == "w" end
-- rompe los cuadros blanditos donde quiere entrar (el topo y el gusano); false si hay algo que no puede romper
function MUNDO.comerTierra(nx, ny, w, h, cava)
    local c1, c2 = math.floor(nx / T) + 1, math.floor((nx + w - 0.001) / T) + 1
    local r1, r2 = math.floor(ny / T) + 1, math.floor((ny + h - 0.001) / T) + 1
    for r = r1, r2 do for c = c1, c2 do
        local ch = letra(c, r)
        if not PASA[ch] and (not cava[ch] or CUARTO[r] or r <= SUP + 1) then return false end
    end end
    for r = r1, r2 do for c = c1, c2 do
        if not PASA[mapa[r][c]] then
            local zz = ZONAS[zonaDe(math.max(0, r - SUP))]
            mapa[r][c] = "."
            particula((c - 1) * T + 4, (r - 1) * T + 4, rnd(-30, 30), rnd(-40, 0), 0.4, zz.tierra, 2)
        end
    end end
    DIBUJO.sucio = true
    return true
end
-- el ROBOT BOMBA explota: te pega si estas cerca y rompe la tierra de alrededor
function MUNDO.explotaBombita(b)
    b.muerto = true
    local cx, cy = b.x + 3, b.y + 3
    local c0, r0 = math.floor(cx / T) + 1, math.floor(cy / T) + 1
    for r = r0 - 1, r0 + 1 do for c = c0 - 1, c0 + 1 do
        local ch = letra(c, r)
        if (ch == "t" or ch == "a" or ch == "l" or ch == "s" or ch == "r") and r > SUP + 1 and not CUARTO[r] then mapa[r][c] = "." end
    end end
    DIBUJO.sucio = true
    sonar(SFX.boom)
    sacudir(0.3, 0.4, C.naranja)
    chispazo(cx, cy, 16, {C.naranja, C.amarillo, C.rojo})
    if math.abs(j.x + 3 - cx) < 22 and math.abs(j.y + 3.5 - cy) < 18 and not j.enPuesto then
        danar(6 + b.zona * 2 + MUNDO.danoExtra() * 2, "BUM! UN ROBOT BOMBA EXPLOTO")
        j.vy = -120; j.vx = (j.x > b.x) and 90 or -90
    end
end
function MUNDO.moverNuevo(b, dt, dxj, dyj, d, mov)
    if mov == "excava" then
        -- TOPO: cava por la tierra blandita hacia ti; si topa con roca dura se da la vuelta un rato
        b.terco = math.max(0, (b.terco or 0) - dt)
        b.espera = (b.espera or 0) - dt
        if b.terco <= 0 and math.abs(dxj) < 100 and math.abs(dyj) < 70 then
            local dd = math.max(1, math.sqrt(dxj * dxj + dyj * dyj))
            b.dx, b.dy = dxj / dd, dyj / dd
        elseif not b.dx or b.espera <= 0 then
            local a = rnd() * math.pi * 2
            b.dx, b.dy, b.espera = math.cos(a), math.sin(a) * 0.6, 1.5 + rnd() * 2
        end
        b.vx = b.dx
        local nx, ny = b.x + b.dx * d.vel * dt, b.y + b.dy * d.vel * dt
        if ny < (SUP + 3) * T then ny = b.y; b.dy = math.abs(b.dy) end
        if not hayColision(nx, ny, b.w, b.h) then b.x, b.y = nx, ny; b.come = 0; return end
        b.come = (b.come or 0) + dt   -- hay tierra enfrente: se la come poco a poco
        if b.come < 0.4 then return end
        b.come = 0
        if MUNDO.comerTierra(nx, ny, b.w, b.h, MUNDO.CAVA) then b.x, b.y = nx, ny
        else b.dx, b.dy, b.terco, b.espera = -b.dx, -b.dy, 1.5, 1.5 end
    elseif mov == "explota" then
        -- ROBOT BOMBA: camina; si te ve corre hacia ti, prende su mecha y... BUM!
        if b.mecha then
            b.mecha = b.mecha - dt
            if math.abs(dxj) > 4 then caminar(b, dt, (dxj > 0 and 1 or -1) * d.vel * 0.7) end   -- se te sigue acercando
            if b.mecha <= 0 then MUNDO.explotaBombita(b) end
            return
        end
        if math.abs(dxj) < 22 and math.abs(dyj) < 10 then b.mecha = 1.1; sonar(SFX.mecha); return end
        local v = d.vel
        if math.abs(dxj) < 70 and math.abs(dyj) < 12 then b.vx = (dxj > 0 and 1 or -1) * v; v = v * 1.7 end
        b.vx = ((b.vx or 1) >= 0 and 1 or -1) * v
        if not caminar(b, dt, b.vx) then b.vx = -b.vx end
    elseif mov == "dispara" then
        -- DRON: flota a un lado y arriba de ti (no se te pega) y te dispara cada rato
        if math.abs(dxj) < 110 and math.abs(dyj) < 80 then
            local sx = (dxj > 0) and 1 or -1
            local vx = math.max(-d.vel, math.min(d.vel, (dxj - sx * 36) * 2))
            local vy = math.max(-d.vel, math.min(d.vel, (dyj - 16) * 2))
            b.vx = (vx ~= 0) and vx or b.vx
            local nx = b.x + vx * dt
            if not hayColision(nx, b.y, b.w, b.h) then b.x = nx end
            local ny = b.y + vy * dt
            if not hayColision(b.x, ny, b.w, b.h) then b.y = ny end
            b.espera = (b.espera or 1) - dt
            if b.espera <= 0 and math.abs(dxj) < 95 then
                b.espera = 2.2 + rnd()
                MUNDO.disparoEnemigo(b.x + 3, b.y + 3, j.x + 3, j.y + 3.5, 70, 8 + b.zona * 2 + MUNDO.danoExtra(), C.rojo, "UN DRON TE DISPARO!")
                sonar(SFX.disparo)
            end
        else
            if (b.vx or 0) == 0 then b.vx = d.vel end
            local nx = b.x + b.vx * 0.5 * dt
            if hayColision(nx, b.y, b.w, b.h) then b.vx = -b.vx else b.x = nx end
        end
    elseif mov == "nada" then
        -- PEZ LINTERNA: solo nada en el agua; si te ve en el agua te persigue. Afuera del agua solo brinca
        if not MUNDO.esAgua(b.x + 3, b.y + 3) then
            b.vy = math.min(160, (b.vy or 0) + 260 * dt)
            local ny = b.y + b.vy * dt
            if hayColision(b.x, ny, b.w, b.h) then
                if b.vy > 0 then b.vy = -40 - rnd() * 40; b.vx = (rnd() < 0.5 and -1 or 1) * 15 else b.vy = 0 end
            else b.y = ny end
            local nx = b.x + (b.vx or 0) * dt
            if not hayColision(nx, b.y, b.w, b.h) then b.x = nx end
            return
        end
        b.vy = 0
        local vx, vy
        if math.abs(dxj) < 80 and math.abs(dyj) < 50 and MUNDO.esAgua(j.x + 3, j.y + 3) then
            local dd = math.max(1, math.sqrt(dxj * dxj + dyj * dyj))
            vx, vy = dxj / dd * d.vel2, dyj / dd * d.vel2
        else
            vx, vy = (((b.vx or 1) >= 0) and 1 or -1) * d.vel, math.sin(b.fase * 0.5) * 6
        end
        local nx, ny = b.x + vx * dt, b.y + vy * dt
        if MUNDO.esAgua(nx + 3, b.y + 3) and not hayColision(nx, b.y, b.w, b.h) then b.x = nx; b.vx = vx
        else b.vx = -vx end
        if MUNDO.esAgua(b.x + 3, ny + 3) and not hayColision(b.x, ny, b.w, b.h) then b.y = ny end
    elseif mov == "gusano" then
        -- GUSANO REY: atraviesa la roca hacia ti (comiendosela) y escupe 3 bolas de fuego
        b.y0 = b.y0 or b.y
        b.come = (b.come or 0) + dt
        if math.abs(dxj) < 130 and math.abs(dyj) < 90 then
            local dd = math.max(1, math.sqrt(dxj * dxj + dyj * dyj))
            b.vx = dxj
            if dd > 12 then
                local nx = math.max(0, math.min(COLS * T - b.w, b.x + dxj / dd * d.vel * dt))
                local ny = math.max(b.y0 - 240, math.min(b.y0 + 240, b.y + dyj / dd * d.vel * dt))
                ny = math.max((SUP + 4) * T, ny)
                if b.come > 0.25 and hayColision(nx, ny, b.w, b.h) then b.come = 0; MUNDO.comerTierra(nx, ny, b.w, b.h, MUNDO.CAVA_REY) end
                b.x, b.y = nx, ny
            end
            b.espera = (b.espera or 2) - dt
            if b.espera <= 0 then
                b.espera = 2.6
                local px, py = j.x + 3, j.y + 3.5
                local dano = 12 + MUNDO.danoExtra() * 2
                MUNDO.disparoEnemigo(b.x + 4, b.y, px, py, 60, dano, C.naranja, "BOLA DE FUEGO DEL GUSANO REY!", true)
                MUNDO.disparoEnemigo(b.x + 4, b.y, px - dyj / dd * 30, py + dxj / dd * 30, 60, dano, C.naranja, "BOLA DE FUEGO DEL GUSANO REY!", true)
                MUNDO.disparoEnemigo(b.x + 4, b.y, px + dyj / dd * 30, py - dxj / dd * 30, 60, dano, C.naranja, "BOLA DE FUEGO DEL GUSANO REY!", true)
                sonar(SFX.boom)
            end
        end
    end
end

-- ------------------------------------------------------------------ PAISES: lo especial de cada uno
-- Arena y rocas sueltas que caen, agua que corre: se revisan solo las filas cerca de la camara,
-- unas 14 veces por segundo (rapido en la consola). Nunca entran a un puesto ni encima del robot.
local function celdaOcupada(c, r)
    local x1, x2 = (c - 1) * T, c * T
    local y1, y2 = (r - 1) * T, r * T
    if j.x < x2 and j.x + j.w > x1 and j.y < y2 and j.y + j.h > y1 then return true end
    local d = j.dig
    if d and d.c == c and d.r == r then return true end
    return false
end
local function libre(c, r)
    if c < 1 or c > COLS or r > PROF - 7 or r <= SUP then return false end
    return mapa[r][c] == "." and not CUARTO[r] and not celdaOcupada(c, r)
end
function MUNDO.pasoCeldas()
    local mec = MUNDO.mec
    local temblando = MUNDO.temblorDura > 0
    local r1 = math.max(SUP + 1, math.floor(camY / T) - 4)
    local r2 = math.min(PROF - 8, math.floor((camY + H) / T) + 5)
    local cambio = false
    local vuelta = math.floor(tiempo * 14) % 2
    for r = r2, r1, -1 do
        local fila, abajo = mapa[r], mapa[r + 1]
        for k = 1, COLS do
            local c = (vuelta == 0) and k or (COLS + 1 - k)
            local ch = fila[c]
            if ch == "a" or ch == "w" or (ch == "s" and temblando) then
                if libre(c, r + 1) then
                    abajo[c] = ch; fila[c] = "."; cambio = true
                    if ch == "s" and rnd() < 0.3 then particula((c - 1) * T + 4, r * T, rnd(-20, 20), -20, 0.4, C.gris) end
                elseif ch == "s" and temblando and abajo[c] == "." and celdaOcupada(c, r + 1) then
                    -- danar(6 + MUNDO.pais, "UNA ROCA TE CAYO ENCIMA!")   (antes; es lo mismo, menos en el MUNDO PERDIDO)
                    danar(7 + MUNDO.danoExtra(), "UNA ROCA TE CAYO ENCIMA!")
                elseif ch == "w" then
                    -- el agua se resbala por las orillas
                    local dc = ((c + r + vuelta) % 2 == 0) and 1 or -1
                    if libre(c + dc, r) and libre(c + dc, r + 1) then fila[c + dc] = "w"; fila[c] = "."; cambio = true
                    elseif libre(c - dc, r) and libre(c - dc, r + 1) then fila[c - dc] = "w"; fila[c] = "."; cambio = true end
                end
            end
            -- agua + lava = roca dura
            if ch == "w" then
                for _, v in ipairs(MUNDO.VECINOS) do
                    local rr, cc = r + v[2], c + v[1]
                    if mapa[rr] and mapa[rr][cc] == "~" then
                        mapa[rr][cc] = "p"; cambio = true
                        chispazo((cc - 1) * T + 4, (rr - 1) * T + 4, 6, {C.blanco, C.gris})
                    end
                end
            end
        end
    end
    if cambio then DIBUJO.sucio = true end
end
MUNDO.VECINOS = {{-1, 0}, {1, 0}, {0, -1}, {0, 1}}

function MUNDO.actualizarMecanica(dt)
    local mec = MUNDO.mec
    if not mec.arena and not mec.agua and not mec.temblor and not mec.vapor then return end
    local m = metros()
    -- TERREMOTOS (JAPON) y AVALANCHAS (ANTARTIDA)
    if mec.temblor then
        if MUNDO.temblorDura > 0 then
            MUNDO.temblorDura = MUNDO.temblorDura - dt
            temblor = math.max(temblor, 0.12)
        elseif m > 3 then
            MUNDO.temblorT = MUNDO.temblorT - dt
            if MUNDO.temblorT <= 0 then
                MUNDO.temblorT = 30 + rnd() * 25
                MUNDO.temblorDura = 2.5
                avisar(mec.avalancha and "AVALANCHA! CUIDADO ARRIBA" or "TERREMOTO! CUIDADO CON LAS ROCAS", C.naranja, 2.5)
                sonar(SFX.boom)
                -- algunas rocas del techo cerca de ti se aflojan
                local rr = math.floor((j.y + 3) / T) + 1
                for k = 1, 12 do
                    local r, c = rr + rnd(-10, 3), rnd(1, COLS)
                    if r > SUP + 2 and r < PROF - 8 and not CUARTO[r] and not CUARTO[r + 1] and (mapa[r][c] == "r" or mapa[r][c] == "t" or mapa[r][c] == "i") and mapa[r + 1][c] == "." then
                        mapa[r][c] = "s"; DIBUJO.sucio = true
                    end
                end
            end
        end
    end
    -- arena, rocas y agua que caen
    if mec.arena or mec.agua or (mec.temblor and MUNDO.temblorDura > 0) then
        MUNDO.celdasT = MUNDO.celdasT - dt
        if MUNDO.celdasT <= 0 then MUNDO.celdasT = 0.07; MUNDO.pasoCeldas() end
    end
    -- VAPOR (ISLANDIA): los respiraderos que se ven echan vapor cada rato
    if mec.vapor and j.inv <= 0 and not j.enPuesto and not CUARTO[math.floor((j.y + 3) / T) + 1] then
        local D = DIBUJO
        local jc = math.floor((j.x + 3) / T) + 1
        local jr = math.floor((j.y + 3.5) / T) + 1
        for k = 1, D.nv do
            local vx, vy = D.vx[k], D.vy[k]
            local c, r = vx / T + 1, vy / T + 1
            if c == jc and jr < r and jr >= r - 4 and MUNDO.vaporActivo(vx, vy) then
                local alto = MUNDO.altoVapor(c, r)
                -- if jr >= r - alto then danar(5 + MUNDO.pais, "VAPOR CALIENTE! CUIDADO"); j.vy = -60 end   (antes)
                if jr >= r - alto then danar(6 + MUNDO.danoExtra(), "VAPOR CALIENTE! CUIDADO"); j.vy = -60 end
            end
        end
    end
end
-- el vapor sale 1.2 de cada 4 segundos (cada respiradero a su tiempo)
function MUNDO.faseVapor(x, y) return (tiempo * 0.25 + x * 0.013 + y * 0.0071) % 1 end
function MUNDO.vaporActivo(x, y) return MUNDO.faseVapor(x, y) < 0.3 end
function MUNDO.altoVapor(c, r)   -- cuantos cuadros vacios hay arriba (maximo 4)
    local n = 0
    for k = 1, 4 do
        local f = mapa[r - k]
        if not f or not PASA[f[c]] then break end
        n = k
    end
    return n
end
end

-- ------------------------------------------------------------------ PAISES: viajar
-- el arte que depende del pais (texturas de la mina y fondo del titulo) se rehace al viajar
function MUNDO.rehacerArte()
    if ATLAS then ATLAS:release() end
    if lote then lote:release() end
    crearAtlas()
    if ARTE.crearTitulo then ARTE.crearTitulo() end
    DIBUJO.sucio = true
    DIBUJO.fila = -1
end
function MUNDO.viajar(i)
    if i == MUNDO.pais then return end
    -- lo que traes en la mochila se vende antes de volar (cada pais tiene sus minerales)
    local total = vender()
    -- se guarda la mina de este pais en su archivo
    MUNDO.guardarActual()
    -- love.filesystem.write("mina-" .. MUNDO.pais .. ".txt", mapaTexto())   (antes; ahora con el numero de siempre)
    love.filesystem.write("mina-" .. PAISES[MUNDO.pais].sem .. ".txt", mapaTexto())
    -- el pais nuevo
    MUNDO.ponerPais(i)
    local pp = save.paises[i]
    save.record, save.puestos, save.reliquias = pp.record, pp.puestos, pp.rel
    local cargado = false
    local archivo = "mina-" .. PAISES[i].sem .. ".txt"
    if pp.visto and love.filesystem.getInfo(archivo) then
        cargado = MUNDO.mapaDeTexto(love.filesystem.read(archivo))
    end
    if cargado then tallarPuestos(); buscarReliquias()
    else generarMina(MUNDO.semillaDe(i)) end
    pp.visto = true
    soltarBichos()
    MUNDO.rehacerArte()
    -- el robot llega arriba, con todo lleno
    final, rescate = nil, nil
    dinamitas = {}
    FX.consejo = nil
    j.enPartida = false
    guardar()
    return total
end
-- comprar el boleto (la primera vez) o volar gratis
function MUNDO.puedeIr(i)
    if i == MUNDO.pais then return false, "AQUI ESTAS" end
    if not MUNDO.desbloqueado(i) then return false, "BLOQUEADO" end
    if not save.boletos[i] and save.dinero < PAISES[i].boleto then return false, "FALTA DINERO" end
    -- EL ESPACIO: el cohete se arma con materiales (se guardan solitos al vender)
    local c = PAISES[i].cohete
    if c and not save.boletos[i] and ((save.mat or {})[c.nombre] or 0) < c.n then return false, "FALTAN MATERIALES" end
    return true
end

-- PISTOLA MAXI (pedido de Maximo): con L2 o R2 apretado dispara sola al enemigo mas cercano.
-- Las balas lo persiguen (atraviesan la roca); los jefes no se pueden vencer asi.
local PIST = {balas = {}, espera = 0, ALCANCE = 72}
function PIST.gatillo()
    for _, js in ipairs(CONTROLES.todos()) do
        if js:isGamepad() and (js:getGamepadAxis("triggerleft") > 0.4 or js:getGamepadAxis("triggerright") > 0.4) then return true end
    end
    return love.keyboard.isDown("f")   -- en la PC: F
end
function PIST.actualizar(dt)
    for i = #PIST.balas, 1, -1 do
        local p = PIST.balas[i]
        p.t = p.t - dt
        local b = p.b
        if b and not b.muerto then
            local dx, dy = (b.x + 3) - p.x, (b.y + 2) - p.y
            local d = math.sqrt(dx * dx + dy * dy)
            if d < 5 then
                derrotar(b, nil)
                chispazo(p.x, p.y, 5, {C.amarillo, C.blanco})
                p.t = 0
            else
                p.vx, p.vy = dx / d * 260, dy / d * 260
            end
        end
        p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
        if p.t <= 0 then table.remove(PIST.balas, i) end
    end
    PIST.espera = math.max(0, PIST.espera - dt)
    -- if (save.pistola or 0) < 1 or PIST.espera > 0 or not PIST.gatillo() then return end   (antes; ahora solo si es el arma que traes puesta)
    PIST.armas(dt)   -- MUNDO PERDIDO: las armas nuevas y las balas de los enemigos
    if (save.pistola or 0) < 1 or PIST.espera > 0 or not PIST.gatillo() or PIST.puesta() ~= "pistola" then return end
    local jx, jy = j.x + 3, j.y + 3.5
    local mejor, md = nil, PIST.ALCANCE
    for _, b in ipairs(bichos) do
        if not b.muerto and not b.jefe then
            local d = math.sqrt(((b.x + 3) - jx) ^ 2 + ((b.y + 2) - jy) ^ 2)
            if d < md then mejor, md = b, d end
        end
    end
    if not mejor then return end
    PIST.balas[#PIST.balas + 1] = {x = jx, y = jy, vx = 0, vy = 0, b = mejor, t = 0.8}
    PIST.espera = 0.2
    sonar(SFX.disparo)
end
-- ------------------------------------------------------------------ MUNDO PERDIDO: ARMAS NUEVAS
-- Solo dispara la que traes PUESTA (se elige en la tienda, en OBJETOS). Si no elegiste, es la PISTOLA.
PIST.tiros = {}      -- chispas, bumeran, rayo y cohete
PIST.esperaN = 0     -- cuanto falta para volver a disparar el arma nueva
PIST.ESPERA = {escopeta = 0.55, bumeran = 0.2, congelador = 1.1, bazuca = 1.6}
function PIST.puesta()
    local a = save.arma
    if a and MUNDO.ARMAS[a] and (save[a] or 0) >= 1 then return a end
    if (save.pistola or 0) >= 1 then return "pistola" end
    return nil
end
function PIST.lado() return (j.mira or 1) < 0 and -1 or 1 end
-- le pega a un enemigo: los jefes aguantan, los demas se derrotan
function PIST.pegar(b, n, como)
    if b.muerto then return end
    if b.jefe then
        b.vida = math.max(1, (b.vida or 1) - n + 1)   -- derrotar le quita el ultimo
        derrotar(b, como)
    else
        b.golpeado = true   -- las armas nuevas derrotan de un golpe a los normales
        derrotar(b, como)
    end
end
function PIST.disparar(a)
    local jx, jy, s = j.x + 3, j.y + 3.5, PIST.lado()
    local T_ = PIST.tiros
    if #T_ >= 12 then return end
    if a == "escopeta" then
        for k = -1, 1 do T_[#T_ + 1] = {a = a, x = jx, y = jy, vx = s * 190, vy = k * 55, t = 0.4} end
        sonar(SFX.disparo)
    elseif a == "bumeran" then
        for _, t in ipairs(T_) do if t.a == "bumeran" then return end end   -- solo uno a la vez
        T_[#T_ + 1] = {a = a, x = jx, y = jy, vx = s * 200, vy = 0, t = 3, vuelta = false, pegados = {}}
        sonar(SFX.motor)
    elseif a == "congelador" then
        T_[#T_ + 1] = {a = a, x = jx, y = jy, s = s, t = 0.35, hecho = false}
        sonar(SFX.gas)
    elseif a == "bazuca" then
        if metros() <= 0 then avisar("LA BAZUCA SOLO FUNCIONA EN LA MINA", C.rojo, 1.5); sonar(SFX.no); return end
        T_[#T_ + 1] = {a = a, x = jx, y = jy, vx = s * 40, vy = 0, t = 1.6}
        sonar(SFX.mecha)
    end
    PIST.esperaN = PIST.ESPERA[a]
end
function PIST.armas(dt)
    PIST.esperaN = math.max(0, PIST.esperaN - dt)
    local a = PIST.puesta()
    if a and a ~= "pistola" and PIST.esperaN <= 0 and PIST.gatillo() then PIST.disparar(a) end
    -- los tiros
    local T_ = PIST.tiros
    for i = #T_, 1, -1 do
        local t = T_[i]
        t.t = t.t - dt
        if t.a == "escopeta" then
            t.x, t.y = t.x + t.vx * dt, t.y + t.vy * dt
            if hayColision(t.x - 1, t.y - 1, 2, 2) then t.t = 0; chispazo(t.x, t.y, 2, {C.amarillo}) end
            for _, b in ipairs(bichos) do
                if t.t > 0 and not b.muerto and math.abs(b.x + 3 - t.x) < 5 and math.abs(b.y + 3 - t.y) < 5 then
                    PIST.pegar(b, 1, nil); t.t = 0
                end
            end
        elseif t.a == "bumeran" then
            -- va derecho y regresa a tus manos; atraviesa la roca y corta a todos (una vez a cada uno)
            if not t.vuelta then
                t.vx = t.vx - (t.vx > 0 and 1 or -1) * 200 * dt
                if math.abs(t.vx) < 10 then t.vuelta = true end
                t.x = t.x + t.vx * dt
            else
                local dx, dy = (j.x + 3) - t.x, (j.y + 3.5) - t.y
                local d = math.max(1, math.sqrt(dx * dx + dy * dy))
                if d < 6 then t.t = 0 end
                t.x, t.y = t.x + dx / d * 180 * dt, t.y + dy / d * 180 * dt
            end
            for _, b in ipairs(bichos) do
                if not b.muerto and not t.pegados[b] and math.abs(b.x + 3 - t.x) < 7 and math.abs(b.y + 3 - t.y) < 7 then
                    t.pegados[b] = true
                    PIST.pegar(b, 1, nil)
                end
            end
        elseif t.a == "congelador" then
            t.x, t.y = j.x + 3, j.y + 3.5
            if not t.hecho then
                t.hecho = true
                local n = 0
                for _, b in ipairs(bichos) do
                    local dx, dy = (b.x + 3 - t.x) * t.s, b.y + 3 - t.y
                    if not b.muerto and dx > -2 and dx < 90 and math.abs(dy) < 6 + dx * 0.4 then
                        b.congelado = b.jefe and 1 or 3
                        chispazo(b.x + 3, b.y + 3, 4, {C.cian, C.blanco})
                        n = n + 1
                    end
                end
                if n > 0 then avisar("CONGELADOS: " .. n .. "! PISALOS", C.cian, 1.2) end
            end
        elseif t.a == "bazuca" then
            t.vx = t.vx + (t.vx > 0 and 1 or -1) * 300 * dt
            t.x = t.x + t.vx * dt
            if rnd() < 0.5 then particula(t.x - (t.vx > 0 and 3 or -3), t.y, rnd(-10, 10), rnd(-10, 10), 0.25, C.gris or C.blanco) end
            local boom = hayColision(t.x - 2, t.y - 2, 4, 4) or t.t <= 0
            for _, b in ipairs(bichos) do
                if not b.muerto and math.abs(b.x + 3 - t.x) < 6 and math.abs(b.y + 3 - t.y) < 6 then
                    boom = true
                    if b.jefe then PIST.pegar(b, 3, "BAZUCA!") end
                end
            end
            if boom then
                t.t = 0
                if metros() > 0 then explotar({x = t.x, y = t.y}) end
            end
        end
        if t.t <= 0 then table.remove(T_, i) end
    end
    -- las balas de los enemigos (DRON y GUSANO REY)
    local B = MUNDO.balasE
    for i = #B, 1, -1 do
        local p = B[i]
        p.t = p.t - dt
        p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
        if not p.atraviesa and hayColision(p.x - 1, p.y - 1, 2, 2) then p.t = 0 end
        if p.t > 0 and math.abs(p.x - (j.x + 3)) < 4 and math.abs(p.y - (j.y + 3.5)) < 4.5 then
            p.t = 0
            local seguro = j.enPuesto or enCuartoPuesto(math.floor((j.y + 3) / T) + 1)
            if not seguro and j.inv <= 0 then
                danar(p.dano, p.txt)
                j.vx = (p.vx > 0) and 60 or -60
            end
            chispazo(p.x, p.y, 4, {p.col, C.blanco})
        end
        if p.t <= 0 then table.remove(B, i) end
    end
end
function PIST.dibujarNuevo()
    local g = love.graphics
    for _, t in ipairs(PIST.tiros) do
        local x, y = math.floor(t.x + 0.5), math.floor(t.y - camY + 0.5)
        if t.a == "escopeta" then
            g.setColor(1, 0.7, 0.1); g.rectangle("fill", x - 1, y - 1, 3, 3)
            g.setColor(1, 1, 0.7); g.rectangle("fill", x, y, 1, 1)
        elseif t.a == "bumeran" then
            local a = love.timer.getTime() * 20
            g.setColor(0.75, 0.8, 0.9); g.circle("fill", x, y, 3.5, 8)
            g.setColor(0.35, 0.4, 0.5); g.circle("fill", x, y, 1.5, 6)
            g.setColor(1, 1, 1); g.line(x + math.cos(a) * 4, y + math.sin(a) * 4, x - math.cos(a) * 4, y - math.sin(a) * 4)
        elseif t.a == "congelador" then
            local al = math.max(0, t.t / 0.35)
            g.setColor(0.5, 0.95, 1, 0.55 * al)
            g.polygon("fill", x, y, x + t.s * 90, y - 42, x + t.s * 90, y + 42)
            g.setColor(1, 1, 1, 0.8 * al)
            g.line(x, y, x + t.s * 90, y)
        elseif t.a == "bazuca" then
            local s = (t.vx > 0) and 1 or -1
            g.setColor(0.45, 0.55, 0.35); g.rectangle("fill", x - 3, y - 1, 6, 3)
            g.setColor(1, 0.3, 0.2); g.rectangle("fill", x + s * 3 - (s < 0 and 1 or 0), y - 1, 1, 3)
            g.setColor(1, 0.8, 0.2); g.rectangle("fill", x - s * 4 - (s > 0 and 1 or 0), y, 2, 1)
        end
    end
    for _, p in ipairs(MUNDO.balasE) do
        local x, y = math.floor(p.x + 0.5), math.floor(p.y - camY + 0.5)
        color(p.col); g.circle("fill", x, y, p.atraviesa and 2.5 or 1.8, 6)
        g.setColor(1, 1, 0.8); g.rectangle("fill", x, y, 1, 1)
    end
end
function PIST.dibujar()
    PIST.dibujarNuevo()   -- MUNDO PERDIDO
    for _, p in ipairs(PIST.balas) do
        local y = math.floor(p.y - camY + 0.5)
        color(C.amarillo); love.graphics.rectangle("fill", math.floor(p.x) - 1, y - 1, 3, 3)
        love.graphics.setColor(1, 1, 1); love.graphics.rectangle("fill", math.floor(p.x), y, 1, 1)
    end
end

local function actualizarJuego(dt)
    if final then
        final.t = final.t + dt
        return
    end
    if rescate then
        if MUNDO.V3 then MUNDO.V3.perder() end   -- (3.0) si te rescatan, el DOOMSDAY se acaba (sin castigo extra)
        rescate.t = rescate.t + dt
        if rescate.t > 2.5 then terminarRescate() end
        return
    end
    actualizarRobot(dt)
    MUNDO.V2.actualizar(dt)   -- (2.0) combo, turbo y radar
    -- ROBOT DE CORAZONES: se cura solo poco a poco
    if MUNDO.todos and j.vida < valorDe("blindaje") then j.vida = math.min(valorDe("blindaje"), j.vida + 1.5 * dt) end
    -- gasolina
    local tanque = valorDe("tanque")
    if j.gas < tanque * 0.25 and metros() > 0 then
        j.alarma = j.alarma - dt
        if j.alarma <= 0 then j.alarma = 2; sonar(SFX.alarma) end
    end
    if j.gas <= 0 then j.gas = 0; rescate = {t = 0, porque = "SE ACABO LA GASOLINA"} end
    -- edificios de la superficie
    --[[ antes: solo la tienda y la gasolinera de arriba
    local enPiso = j.suelo and math.abs(j.y + j.h - (SUP - 1) * T) < 1
    local zona = nil
    if enPiso and j.x + 3 > 14 and j.x + 3 < 50 then zona = "tienda"
    elseif enPiso and j.x + 3 > 150 and j.x + 3 < 186 then zona = "gas" end
    ]]
    local enPiso = j.suelo and math.abs(j.y + j.h - (SUP - 1) * T) < 1
    local px = j.x + 3
    local zona = nil
    if enPiso and px > 14 and px < 50 then zona = "tienda"
    elseif enPiso and px > 150 and px < 186 then zona = "gas"
    elseif enPiso and px > 112 and px < 140 then zona = "bajar"
    elseif enPiso and px > 60 and px < 76 then zona = "aeropuerto" end   -- PAISES: A abre el mapa del mundo
    -- puestos avanzados
    j.enPuesto = nil
    -- si te sales del cuarto del puesto, la proxima vez que llegues te vuelve a dar su consejo
    if j.consejoPuesto and enCuartoPuesto(math.floor((j.y + 3) / T) + 1) ~= j.consejoPuesto then j.consejoPuesto = nil end
    for i = 1, #PUESTOS do
        if j.suelo and math.abs(j.y + j.h - (filaPuesto(i) - 1) * T) < 1 and px > 8 and px < 192 then
            j.enPuesto = i
            if i > (save.puestos or 0) then
                save.puestos = i
                avisar("PUESTO AVANZADO " .. i .. "! TIENDA, GAS Y VAGONETA", C.amarillo, 3.5)
                sonar(SFX.reliquia)
                guardar()
            end
            if j.consejoPuesto ~= i then darConsejo(i) end   -- cada vez que llegas (no mientras estas ahi)
            if px > 14 and px < 50 then zona = "tienda"
            elseif px > 150 and px < 186 then zona = "gasP"
            elseif px > 86 and px < 114 then zona = "vagoneta" end
        end
    end
    if zona ~= j.enZona then
        if j.enZona ~= "llegada" or zona == nil then
            j.enZona = zona
            if zona == "tienda" then abrirTienda()
            elseif zona == "gas" then cargarGas()
            elseif zona == "gasP" then cargarGasPuesto() end
        end
    end
    -- record y zonas
    local m = metros()
    if m > save.record then
        if math.floor(m / 50) > math.floor(save.record / 50) then avisar("NUEVO RECORD: " .. (math.floor(m / 50) * 50) .. " METROS!", C.amarillo, 2) end
        -- PAISES: al llegar al nucleo se desbloquea el siguiente pais
        local antes = MUNDO.desbloqueado(MUNDO.pais + 1)
        local sig = MUNDO.SIGUE[MUNDO.pais]   -- MUNDO PERDIDO: el lugar nuevo que se abre desde aqui
        local antesN = sig and MUNDO.desbloqueado(sig)
        -- save.record = math.min(FONDO_MINA, m)   (antes; ahora la mina sigue abajo del corazon)
        save.record = math.min(PROF - SUP, m)
        if MUNDO.pais < #PAISES and not antes and MUNDO.desbloqueado(MUNDO.pais + 1) then
            avisar("NUEVO PAIS: " .. PAISES[MUNDO.pais + 1].nombre .. "! VE AL AEROPUERTO", C.verde, 4.5)
            sonar(SFX.reliquia)
        end
        if sig and not antesN and MUNDO.desbloqueado(sig) then
            avisar("MUNDO PERDIDO: " .. PAISES[sig].nombre .. "! VE AL AEROPUERTO", C.verde, 4.5)
            sonar(SFX.reliquia)
        end
    end
    -- PAISES: lo especial de este pais (arena, agua, terremotos, vapor)
    MUNDO.actualizarMecanica(dt)
    PIST.actualizar(dt)   -- PISTOLA MAXI
    local z = (m > 0) and zonaDe(m) or 0
    if z ~= zonaVista then
        if z > zonaVista and z > 0 then avisar("ZONA " .. z .. ": " .. ZONAS[z].nombre, C.cian, 2.5) end
        zonaVista = z
        tocarMusica((z >= 3) and "hondo" or "mina")
    end
    -- bichos de las cuevas
    --[[ antes: un solo tipo de bicho
    for i = #bichos, 1, -1 do
        local b = bichos[i]
        if b.muerto then table.remove(bichos, i)
        elseif math.abs(b.y - j.y) < 160 then
            b.fase = b.fase + dt * 6
            local nx = b.x + b.vx * dt
            if hayColision(nx, b.y, b.w, b.h) then b.vx = -b.vx else b.x = nx end
            if j.inv <= 0 and math.abs(b.x + 3 - (j.x + 3)) < 6 and math.abs(b.y + 2 - (j.y + 3.5)) < 6 then
                danar(6 + b.zona * 2, "UN BICHO TE MORDIO!")
                j.vy = -90; j.vx = (j.x > b.x) and 70 or -70
            end
        end
    end
    ]]
    -- (derrotar y MORDIDAS ahora estan afuera: antes se creaban de nuevo en cada cuadro)
    -- for i = #bichos, 1, -1 do   (antes: los 110 a 200 bichos de toda la mina, en cada cuadro)
    --     local b = bichos[i]
    --     if b.muerto then table.remove(bichos, i)
    --     elseif math.abs(b.y - j.y) < 160 then
    -- (3.0) OPTIMIZACION: cada 0.2 segundos se apuntan los bichos cercanos (300 pixeles);
    -- en cada cuadro solo se revisan esos (los lejanos de todos modos no se mueven)
    local CB = MUNDO.CERCA
    CB.t = CB.t - dt
    if CB.t <= 0 or CB.lista ~= bichos then
        CB.t, CB.lista, CB.n = 0.2, bichos, 0
        for i = #bichos, 1, -1 do
            local b = bichos[i]
            if b.muerto then table.remove(bichos, i)
            elseif math.abs(b.y - j.y) < 300 then CB.n = CB.n + 1; CB[CB.n] = b end
        end
        for i = CB.n + 1, #CB do CB[i] = nil end
    end
    for i = CB.n, 1, -1 do
        local b = CB[i]
        if b.muerto then
            -- se quita de la lista grande la proxima vez que se apunten
        elseif math.abs(b.y - j.y) < 160 then
            b.fase = b.fase + dt * 6
            local dxj, dyj = (j.x + 3) - (b.x + 3), (j.y + 3.5) - (b.y + 2)
            local ox, oy, oy0 = b.x, b.y, b.y0          -- para regresarlo si quiere entrar a un puesto
            if b.congelado then
                b.congelado = b.congelado - dt            -- congelado: no se mueve
                if b.congelado <= 0 then b.congelado = nil end
            elseif b.tipo == "bicho" then
                local nx = b.x + b.vx * dt
                if hayColision(nx, b.y, b.w, b.h) then b.vx = -b.vx else b.x = nx end
            -- elseif b.tipo == "murcielago" then   (antes; el dragoncito de JAPON vuela igual)
            elseif b.tipo == "murcielago" or b.mov == "vuela" then
                -- revolotea; si te ve cerca, te persigue (sin atravesar paredes)
                if math.abs(dxj) < 60 and math.abs(dyj) < 45 then
                    b.vx = b.vx + (dxj > 0 and 60 or -60) * dt
                    b.vx = math.max(-30, math.min(30, b.vx))
                    b.y0 = b.y0 + (dyj > 0 and 14 or -14) * dt
                end
                local nx, ny = b.x + b.vx * dt, b.y0 + math.sin(b.fase * 0.7) * 6
                if hayColision(nx, b.y, b.w, b.h) then b.vx = -b.vx else b.x = nx end
                if not hayColision(b.x, ny, b.w, b.h) then b.y = ny else b.y0 = b.y end
            elseif b.tipo == "lava" then
                -- salta de la lava cada rato
                if b.vy == 0 and b.y >= b.y0 then
                    b.espera = b.espera - dt
                    if b.espera <= 0 then b.vy = -110 - rnd() * 30; b.espera = 1.5 + rnd() * 2.5 end
                else
                    b.vy = b.vy + 220 * dt
                    b.y = b.y + b.vy * dt
                    if b.y >= b.y0 then b.y = b.y0; b.vy = 0 end
                    -- if rnd() < 0.3 then parts[#parts + 1] = {x = b.x + 3, y = b.y + 6, vx = rnd(-8, 8), vy = 20, vida = 0.3, col = C.naranja} end
                    if rnd() < 0.3 then particula(b.x + 3, b.y + 6, rnd(-8, 8), 20, 0.3, C.naranja) end
                end
            elseif b.tipo == "fantasma" then
                -- atraviesa la roca despacito hacia ti
                if math.abs(dxj) < 70 and math.abs(dyj) < 70 then
                    local d = math.max(1, math.sqrt(dxj * dxj + dyj * dyj))
                    b.x = b.x + dxj / d * (10 + b.zona * 2) * dt
                    b.y = b.y + dyj / d * (10 + b.zona * 2) * dt
                    -- b.y = math.max(b.y, (SUP + 140) * T)   (antes: 140 m fijos)
                    b.y = math.max(b.y, (SUP + math.floor(140 * PAISES[MUNDO.pais].esc)) * T)   -- no sube hasta la superficie siguiendote
                    b.x = math.max(0, math.min(COLS * T - b.w, b.x))   -- (antes W: las minas del espacio son mas anchas)
                end
            elseif b.mov then
                MUNDO.moverBicho(b, dt, dxj, dyj)   -- los enemigos de los otros paises
            end
            -- los puestos avanzados son zona segura: ningun enemigo puede entrar
            if enCuartoPuesto(math.floor(b.y / T) + 1) or enCuartoPuesto(math.floor((b.y + (b.h or 4)) / T) + 1) then
                if enCuartoPuesto(math.floor(oy / T) + 1) then
                    b.muerto = true                      -- ya estaba adentro: se va
                else
                    b.x, b.y, b.y0 = ox, oy, oy0         -- choca con la entrada y se da la vuelta
                    b.vx = -(b.vx or 0)
                    if b.vy then b.vy = 0 end
                end
            end
            -- choque con el robot (en un puesto no te pueden hacer dano)
            local escondido = b.tipo == "lava" and b.vy == 0
            local enSeguro = j.enPuesto or enCuartoPuesto(math.floor((j.y + 3) / T) + 1)
            if not b.muerto and not enSeguro and not escondido and math.abs(dxj) < 6 and math.abs(dyj) < 6 then
                if b.tipo ~= "fantasma" and j.vy > 40 and j.y + j.h <= b.y + 4 then
                    derrotar(b, "PISOTON!")          -- caerle encima lo derrota
                    j.vy = -110
                elseif (j.dig and tienePoder("laser")) or MUNDO.ECLIPSE[save.punta] then
                    derrotar(b, "LASER!")            -- la punta laser los derrota al cavar
                elseif tienePoder("hielo") and not b.congelado then
                    b.congelado = 4                  -- la punta de hielo los congela
                    chispazo(b.x + 3, b.y + 2, 8, {C.cian, C.blanco})
                    avisar("CONGELADO! PISALO", C.cian, 1)
                elseif j.inv <= 0 and not b.congelado then
                    -- danar(6 + b.zona * 2 + ((b.tipo == "fantasma" or b.tipo == "lava") and 4 or 0), MORDIDAS[b.tipo])   (antes; los paises lejanos pegan mas)
                    -- danar(6 + b.zona * 2 + ((b.tipo == "fantasma" or b.tipo == "lava") and 4 or 0) + (MUNDO.pais - 1) * 2, MORDIDAS[b.tipo])   (antes; el MUNDO PERDIDO pega como la ANTARTIDA)
                    danar(6 + b.zona * 2 + ((b.tipo == "fantasma" or b.tipo == "lava") and 4 or 0) + MUNDO.danoExtra() * 2, MORDIDAS[b.tipo])
                    j.vy = -90; j.vx = (j.x > b.x) and 70 or -70
                end
            end
        end
    end
    -- dinamita
    for i = #dinamitas, 1, -1 do
        local d = dinamitas[i]
        d.t = d.t - dt
        -- if rnd() < 0.5 then parts[#parts + 1] = {x = d.x, y = d.y - 3, vx = rnd(-15, 15), vy = -30, vida = 0.3, col = C.amarillo} end
        if rnd() < 0.5 then particula(d.x, d.y - 6, rnd(-15, 15), -30, 0.3, (rnd() < 0.5) and C.amarillo or C.naranja) end
        if d.t <= 0 then explotar(d); table.remove(dinamitas, i) end
    end
    -- camara
    local objetivo = math.max(0, math.min(PROF * T - H, j.y - 96))
    camY = camY + (objetivo - camY) * math.min(1, dt * 8)
    -- EL ESPACIO: en las minas anchas la camara tambien sigue al robot a los lados
    local objX = math.max(0, math.min(COLS * T - W, j.x + 3 - W / 2))
    MUNDO.camX = (MUNDO.camX or 0) + (objX - (MUNDO.camX or 0)) * math.min(1, dt * 8)
end

local function actualizarEfectos(dt)
    --[[ antes: table.remove en medio de la lista
    for i = #parts, 1, -1 do
        local p = parts[i]
        p.vida = p.vida - dt
        p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt; p.vy = p.vy + 200 * dt
        if p.vida <= 0 then table.remove(parts, i) end
    end
    ]]
    local libres = FX.libres
    for i = #parts, 1, -1 do
        local p = parts[i]
        p.vida = p.vida - dt
        p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt; p.vy = p.vy + 200 * dt
        if p.vida <= 0 then
            local n = #parts
            parts[i] = parts[n]; parts[n] = nil   -- se cambia por la ultima (rapido)
            libres[#libres + 1] = p
        end
    end
    FX.flash = math.max(0, FX.flash - dt * 2.5)
    if FX.consejo and estado == "jugando" then
        FX.consejo.t = FX.consejo.t - dt
        if FX.consejo.t <= 0 then FX.consejo = nil end
    end
    -- monedas que suenan mientras se cuenta lo que vendiste
    if estado == "tienda" and venta and venta.total > 0 and venta.t < 1.2 then
        FX.ventaSon = FX.ventaSon - dt
        if FX.ventaSon <= 0 then FX.ventaSon = 0.09; sonar(SFX.moneda) end
    end
    for i = #flot, 1, -1 do
        local f = flot[i]
        f.vida = f.vida - dt; f.y = f.y - 16 * dt
        if f.vida <= 0 then table.remove(flot, i) end
    end
    aviso.t = math.max(0, aviso.t - dt)
    temblor = math.max(0, temblor - dt)
end

-- ------------------------------------------------------------------ menus
-- antes: mejoras + objetos + volver. Ahora: mejoras, puntas de taladro, objetos, volver
-- local function filasTienda() return #MEJORAS + #PUNTAS + #OBJETOS + 1 end   (antes, sin MINERALES)
-- MINERALES (pedido de Maximo): se compran los minerales que ya descubriste y van al cohete.
-- Cada vez que compras uno, el siguiente de ese mineral cuesta 15% mas.
local function filasTienda() return #MEJORAS + #PUNTAS + #OBJETOS + #MINT + 1 end

-- PESTANAS de la tienda: MEJORAS, PUNTAS y OBJETOS (izquierda/derecha o L1/R1 cambian).
-- menu.tienda sigue siendo el numero de fila de la lista completa; la ultima fila es VOLVER.
-- local TAB = {nombres = {"MEJORAS", "PUNTAS", "OBJETOS"}}   (antes: 3 pestanas)
local TAB = {nombres = {"MEJORAS", "PUNTAS", "OBJETOS", "MINERAL"}}
function TAB.rango(t)
    if t == 1 then return 1, #MEJORAS
    elseif t == 2 then return #MEJORAS + 1, #MEJORAS + #PUNTAS
    elseif t == 4 then return #MEJORAS + #PUNTAS + #OBJETOS + 1, #MEJORAS + #PUNTAS + #OBJETOS + #MINT end
    return #MEJORAS + #PUNTAS + 1, #MEJORAS + #PUNTAS + #OBJETOS
end
function TAB.de(i)
    if i <= #MEJORAS then return 1 elseif i <= #MEJORAS + #PUNTAS then return 2
    elseif i <= #MEJORAS + #PUNTAS + #OBJETOS then return 3
    elseif i <= #MEJORAS + #PUNTAS + #OBJETOS + #MINT then return 4 end
    return menu.tab or 1   -- VOLVER: se queda en la pestana donde estabas
end
function TAB.mover(d)      -- arriba/abajo dentro de la pestana (y VOLVER al final)
    local t = TAB.de(menu.tienda); menu.tab = t
    local a, b = TAB.rango(t)
    local n = b - a + 2
    local pos = (menu.tienda == filasTienda()) and n or (menu.tienda - a + 1)
    pos = (pos - 1 + d) % n + 1
    menu.tienda = (pos == n) and filasTienda() or (a + pos - 1)
end
function TAB.cambiar(d)
    -- local t = (TAB.de(menu.tienda) - 1 + d) % 3 + 1   (antes: 3 pestanas)
    local t = (TAB.de(menu.tienda) - 1 + d) % #TAB.nombres + 1
    menu.tab = t
    menu.tienda = TAB.rango(t)
end

local function comprarPunta(p)
    if save.puntas[p.id] then
        if save.punta == p.id then sonar(SFX.no); avisar("YA LA TRAES PUESTA", C.gris, 1.2); return end
        save.punta = p.id
        sonar(SFX.compra); avisar("TE PUSISTE LA " .. p.nombre, (p.id == "admin") and C.rojo or p.col, 1.8)
    else
        -- if p.doomsday then sonar(SFX.no); avisar("SECRETA: SOBREVIVE A UN DOOMSDAY", C.rojo, 2); return end   -- (antes)
        if p.doomsita then MUNDO.V3.comprarConDoomsita(p); return end   -- (3.0) se compra con DOOMSITA
        if p.secreta then sonar(SFX.no); avisar("SECRETA: JUNTA LOS 14 CORAZONES", C.rojo, 2); return end
        if p.espacio and not MUNDO.cuerpoVisto(p.espacio) then sonar(SFX.no); avisar("PRIMERO VIAJA A " .. MUNDO.CUERPOS[p.espacio], C.rojo, 2); return end
        if save.dinero < p.precio then sonar(SFX.no); avisar("TE FALTAN $" .. din((p.precio - save.dinero)), C.rojo, 1.5); return end
        save.dinero = save.dinero - p.precio
        save.puntas[p.id] = true
        save.punta = p.id
        sonar(SFX.compra); avisar("NUEVA " .. p.nombre .. "! YA LA TRAES PUESTA", (p.id == "admin") and C.rojo or p.col, 2.2)
    end
    guardar()
end

local function comprar()
    local i = menu.tienda
    if i > #MEJORAS and i <= #MEJORAS + #PUNTAS then comprarPunta(PUNTAS[i - #MEJORAS]); return end
    if i > #MEJORAS then i = i - #PUNTAS end
    if i <= #MEJORAS then
        local m = MEJORAS[i]
        local nv = save[m.id]
        -- if nv >= 6 then sonar(SFX.no); return end   (antes: 6 niveles)
        if nv >= maxNivel(m) then sonar(SFX.no); return end
        local precio = m.precios[nv + 1]
        if save.dinero < precio then sonar(SFX.no); avisar("TE FALTAN $" .. din((precio - save.dinero)), C.rojo, 1.5); return end
        save.dinero = save.dinero - precio
        save[m.id] = nv + 1
        if m.id == "tanque" then j.gas = valorDe("tanque") end
        if m.id == "blindaje" then j.vida = valorDe("blindaje") end
        sonar(SFX.compra)
        if m.nombres then avisar("NUEVA: " .. m.nombres[nv + 1] .. "!", C.verde, 1.8)
        else avisar(m.nombre .. " NIVEL " .. (nv + 1) .. "!", C.verde, 1.5) end
    elseif i <= #MEJORAS + #OBJETOS then
        local o = OBJETOS[i - #MEJORAS]
        -- MUNDO PERDIDO: las armas. Si ya la tienes, A te la PONE (es la que dispara con L2 o R2)
        if o.arma then
            if not MUNDO.armaAbierta(o) then sonar(SFX.no); avisar(MUNDO.armaPista(o), C.gris, 2); return end
            if tienesObj(o) >= 1 then
                save.arma = o.id
                sonar(SFX.menu); avisar("PUSISTE: " .. o.nombre, C.verde, 1.5)
                guardar(); return
            end
            if save.dinero < o.precio then sonar(SFX.no); avisar("TE FALTAN $" .. din((o.precio - save.dinero)), C.rojo, 1.5); return end
            save.dinero = save.dinero - o.precio
            save[o.id] = 1
            save.arma = o.id
            sonar(SFX.compra); avisar("NUEVA ARMA: " .. o.nombre .. "!", C.verde, 2)
            guardar(); return
        end
        -- if save[o.id] >= o.max then ... (antes; ahora con tienesObj por el MAXIUM del cohete)
        if o.cohete and MUNDO.faltaMat(o.cohete) <= 0 then sonar(SFX.no); avisar("EL COHETE YA TIENE TODO SU " .. o.cohete, C.gris, 1.8); return end
        if tienesObj(o) >= o.max then sonar(SFX.no); avisar("YA NO CABEN MAS", C.gris, 1.5); return end
        if save.dinero < o.precio then sonar(SFX.no); avisar("TE FALTAN $" .. din((o.precio - save.dinero)), C.rojo, 1.5); return end
        save.dinero = save.dinero - o.precio
        if o.cohete then
            save.mat = save.mat or {}
            save.mat[o.cohete] = tienesObj(o) + 1
            avisar(o.cohete .. " AL COHETE: " .. save.mat[o.cohete] .. " DE " .. o.max, C.amarillo, 1.8)
        else
            save[o.id] = save[o.id] + 1
        end
        sonar(SFX.compra)
    elseif i <= #MEJORAS + #OBJETOS + #MINT then
        local mi = MIN[MINT[i - #MEJORAS - #OBJETOS]]
        local falta = MUNDO.faltaMat(mi.nombre)
        if falta <= 0 then sonar(SFX.no); avisar("NINGUN COHETE PIDE " .. mi.nombre, C.gris, 1.8); return end
        local precio = precioMineral(mi)
        if save.dinero < precio then sonar(SFX.no); avisar("TE FALTAN $" .. din((precio - save.dinero)), C.rojo, 1.5); return end
        save.dinero = save.dinero - precio
        save.mat = save.mat or {}
        save.mat[mi.nombre] = (save.mat[mi.nombre] or 0) + 1
        save.compras = save.compras or {}
        save.compras[mi.nombre] = (save.compras[mi.nombre] or 0) + 1
        sonar(SFX.compra)
        avisar(mi.nombre .. " AL COHETE! FALTAN " .. (falta - 1), C.amarillo, 1.8)
    else
        estado = "jugando"
        tocarMusica("mina"); zonaVista = 0
        guardar()
        return
    end
    guardar()
end

local salioMenu = -1   -- cuando se cerro la tienda o la pausa (para que esa B no tire dinamita)
local accionReal
local function accion(a)
    local antes = estado
    accionReal(a)
    if antes ~= "jugando" and estado == "jugando" then salioMenu = tiempo end
end
accionReal = function(a)
    if ultimo[a] and tiempo - ultimo[a] < 0.06 then return end   -- el mismo boton por dos lados (control y teclado)
    ultimo[a] = tiempo
    -- en la consola la B llega dos veces (como boton y como tecla X): la que cierra la tienda
    -- ya no tira dinamita al llegar la segunda vez
    if a == "dinamita" and tiempo - salioMenu < 0.4 then return end
    if estado == "jugando" then
        if final then
            if a == "aceptar" or a == "start" then
                if final.t > 2 then final = nil; irSuperficie(); guardar(); avisar("ERES UNA LEYENDA DE LA MINERIA!", C.amarillo, 3) end
            end
            return
        end
        if rescate then return end
        if a == "aceptar" and j.enZona == "vagoneta" then subirVagoneta()
        elseif a == "aceptar" and j.enZona == "bajar" then bajarVagoneta()
        elseif a == "aceptar" and j.enZona == "aeropuerto" then   -- PAISES: el mapa del mundo
            estado = "mapa"; menu.pais = MUNDO.pais; sonar(SFX.menu); tocarMusica("tienda")
        elseif a == "botiquin" then usarBotiquin()
        elseif a == "bidon" then usarBidon()
        elseif a == "dinamita" then ponerDinamita()
        elseif a == "teleporte" then usarTeleporte()
        elseif a == "start" then estado = "pausa"; menu.pausa = 1; sonar(SFX.menu) end
    elseif estado == "titulo" then
        if a == "arriba" then menu.titulo = (menu.titulo - 2) % #TITULO_OPS + 1; menu.confirmar = false; sonar(SFX.menu)
        elseif a == "abajo" then menu.titulo = menu.titulo % #TITULO_OPS + 1; menu.confirmar = false; sonar(SFX.menu)
        elseif a == "aceptar" or a == "start" then
            local op = TITULO_OPS[menu.titulo]
            sonar(SFX.menu)
            if op == "JUGAR" then empezar()
            elseif op == "NUEVA MINA" then
                if menu.confirmar then
                    save.semilla = (save.semilla * 31 + os.time()) % 100000
                    save.reliquias = {}
                    save.carga = {}
                    save.paises[MUNDO.pais].rel = save.reliquias
                    -- generarMina(save.semilla)   (antes: un solo pais; ahora la mina nueva es del pais donde estas)
                    generarMina(MUNDO.semillaDe(MUNDO.pais))
                    soltarBichos()
                    guardar()
                    menu.confirmar = false
                    -- antes el robot seguia donde estaba en la mina vieja (podia quedar dentro de la roca)
                    j.enPartida = false
                    FX.consejo = nil
                    rescate = nil
                    empezar()
                    avisar("MINA NUEVA! TUS MEJORAS SE QUEDAN", C.verde, 3)
                else
                    menu.confirmar = true
                end
            elseif op == "SONIDO" then
                save.sonido = not save.sonido
                love.audio.setVolume(save.sonido and 1 or 0)
                guardar()
            elseif op == "SALIR" then
                guardar()
                love.event.quit()
            elseif op == "LOGROS" then MUNDO.LG.pantalla()   -- (logros) la pantalla de LOGROS
            end
        elseif a == "atras" then menu.confirmar = false
        end
    elseif estado == "tienda" then
        --[[ antes: una sola lista larga
        if a == "arriba" then menu.tienda = (menu.tienda - 2) % filasTienda() + 1; sonar(SFX.menu)
        elseif a == "abajo" then menu.tienda = menu.tienda % filasTienda() + 1; sonar(SFX.menu)
        elseif a == "aceptar" then comprar()
        elseif a == "atras" or a == "start" then menu.tienda = filasTienda(); comprar() end
        ]]
        -- el cartel de lo que vendiste: la primera A solo lo cierra (asi no compras sin querer)
        local cartel = venta and venta.total > 0 and not venta.visto and venta.t < 4
        if venta and a ~= "atras" and a ~= "start" then venta.visto = true end
        if a == "arriba" then TAB.mover(-1); sonar(SFX.menu)
        elseif a == "abajo" then TAB.mover(1); sonar(SFX.menu)
        elseif a == "izq" or a == "botiquin" then TAB.cambiar(-1); sonar(SFX.menu)
        elseif a == "der" or a == "bidon" then TAB.cambiar(1); sonar(SFX.menu)
        elseif a == "aceptar" then
            if cartel then sonar(SFX.menu) else comprar() end
        elseif a == "atras" or a == "start" then menu.tienda = filasTienda(); comprar() end
    elseif estado == "mapa" then
        -- PAISES: elegir a donde viajar
        if a == "izq" or a == "arriba" then menu.pais = (menu.pais - 2) % #PAISES + 1; sonar(SFX.menu)
        elseif a == "der" or a == "abajo" then menu.pais = menu.pais % #PAISES + 1; sonar(SFX.menu)
        elseif a == "atras" or a == "start" then estado = "jugando"; tocarMusica("mina"); zonaVista = 0; sonar(SFX.menu)
        elseif a == "aceptar" then
            local i = menu.pais
            local ok, porque = MUNDO.puedeIr(i)
            if not ok then
                sonar(SFX.no)
                if porque == "FALTA DINERO" then avisar("TE FALTAN $" .. din((PAISES[i].boleto - save.dinero)) .. " PARA EL BOLETO", C.rojo, 2.5)
                elseif porque == "FALTAN MATERIALES" then
                    local c = PAISES[i].cohete
                    avisar("AL COHETE LE FALTAN " .. (c.n - (save.mat[c.nombre] or 0)) .. " " .. c.nombre, C.rojo, 3)
                elseif porque == "BLOQUEADO" and PAISES[i].espacio then avisar("BLOQUEADO: LEE LA PISTA DE ABAJO", C.rojo, 2.5)
                -- elseif porque == "BLOQUEADO" then avisar("PRIMERO LLEGA AL NUCLEO DE " .. PAISES[i - 1].nombre, C.rojo, 2.5)   (antes)
                elseif porque == "BLOQUEADO" then avisar("PRIMERO LLEGA AL NUCLEO DE " .. PAISES[PAISES[i].desde or (i - 1)].nombre, C.rojo, 2.5)
                else avisar("YA ESTAS EN " .. PAISES[i].nombre, C.gris, 2) end
            else
                if not save.boletos[i] then
                    save.dinero = save.dinero - PAISES[i].boleto
                    save.boletos[i] = true
                    -- EL ESPACIO: el cohete usa sus materiales
                    local c = PAISES[i].cohete
                    if c then save.mat[c.nombre] = math.max(0, (save.mat[c.nombre] or 0) - c.n) end
                end
                sonar(SFX.compra)
                MUNDO.vuelo = {t = 0, desde = MUNDO.pais, hasta = i}
                MUNDO.vuelo.venta = MUNDO.viajar(i)   -- el trabajo pesado se hace al despegar
                estado = "vuelo"
                sonar(SFX.tele)
            end
        end
    elseif estado == "vuelo" then
        if (a == "aceptar" or a == "start") and MUNDO.vuelo and MUNDO.vuelo.t > 0.6 then MUNDO.vuelo.t = 99 end   -- A: llegar ya
    elseif estado == "pausa" then
        if a == "arriba" then menu.pausa = (menu.pausa - 2) % #PAUSA_OPS + 1; sonar(SFX.menu)
        elseif a == "abajo" then menu.pausa = menu.pausa % #PAUSA_OPS + 1; sonar(SFX.menu)
        elseif a == "start" or a == "atras" then estado = "jugando"; sonar(SFX.menu)
        elseif a == "aceptar" then
            local op = PAUSA_OPS[menu.pausa]
            sonar(SFX.menu)
            if op == "SEGUIR" then estado = "jugando"
            elseif op == "SONIDO" then
                save.sonido = not save.sonido
                love.audio.setVolume(save.sonido and 1 or 0)
            elseif op == "SKIN" then MUNDO.V3.siguienteSkin()   -- (3.0) cambiar la skin del robot
            elseif op == "LOGROS" then MUNDO.LG.pantalla()      -- (logros) la pantalla de LOGROS
            else
                guardar()
                estado = "titulo"
                tocarMusica("titulo")
            end
        end
    end
end

-- ECO: en la consola (gptk) cada boton llega DOS veces: como boton del control y como tecla
-- (a=z, b=x, x/y=c, l1=q, r1=e, start=enter, back=esc, cruceta=flechas). La segunda se ignora,
-- asi ningun boton hace dos cosas (por ejemplo: B cierra la tienda y luego tira dinamita,
-- START pausa y luego quita la pausa, A compra dos veces). Se cuentan los pendientes para no
-- perder los toques rapidos de verdad.
local ECO = {boton = {a = "z", b = "x", x = "c", y = "c", leftshoulder = "q", rightshoulder = "e",
    start = "return", back = "escape", dpup = "up", dpdown = "down", dpleft = "left", dpright = "right"},
    pad = {}, tec = {}, teclas = {}}
for _, k in pairs(ECO.boton) do ECO.teclas[k] = true end
function ECO.es(propia, otra, k)
    local o = otra[k]
    if o and o.n > 0 and tiempo - o.t < 0.25 then o.n = o.n - 1; return true end   -- es el eco del otro
    local p = propia[k]
    if not p then p = {n = 0, t = 0}; propia[k] = p end
    if tiempo - p.t >= 0.25 then p.n = 0 end
    p.n = p.n + 1; p.t = tiempo
    return false
end

function love.keypressed(k)
    if ECO.teclas[k] and ECO.es(ECO.tec, ECO.pad, k) then return end
    if k == "up" or k == "w" then accion("arriba")
    elseif k == "down" or k == "s" then accion("abajo")
    elseif k == "left" or k == "a" then accion("izq")
    elseif k == "right" or k == "d" then accion("der")
    elseif k == "z" or k == "space" or k == "j" then accion("aceptar")
    elseif k == "x" or k == "backspace" then
        if estado == "jugando" then accion("dinamita") else accion("atras") end
    -- elseif k == "c" or k == "v" then accion("teleporte")   (antes)
    -- (4.0) en la consola X y Y llegan las dos como la tecla C: si la Y del control esta apretada, es PONER BLOQUE
    elseif k == "c" or k == "v" then
        if k == "c" and MUNDO.V4.yApretada() then accion("bloque") else accion("teleporte") end
    elseif k == "g" then accion("bloque")       -- (4.0) PONER BLOQUE (en la consola: Y)
    elseif k == "q" then accion("botiquin")     -- L1
    elseif k == "e" then accion("bidon")        -- R1
    elseif k == "return" or k == "kpenter" then accion("start")
    elseif k == "escape" then
        if estado == "jugando" then accion("start") else accion("atras") end
    end
end

function love.gamepadpressed(js, b)
    local k = ECO.boton[b]
    if k and ECO.es(ECO.pad, ECO.tec, k) then return end
    if b == "dpup" then accion("arriba")
    elseif b == "dpdown" then accion("abajo")
    elseif b == "dpleft" then accion("izq")
    elseif b == "dpright" then accion("der")
    elseif b == "a" then accion("aceptar")
    elseif b == "b" then
        if estado == "jugando" then accion("dinamita") else accion("atras") end
    elseif b == "y" and MUNDO.V4.quiereBloque() then accion("bloque")   -- (4.0) con bloques, Y los pone
    elseif b == "x" or b == "y" then accion("teleporte")
    elseif b == "leftshoulder" then accion("botiquin")
    elseif b == "rightshoulder" then accion("bidon")
    elseif b == "start" then
        if js:isGamepadDown("back") then guardar(); love.event.quit() else accion("start") end
    end
end

-- stick en los menus y repetir al mantener una direccion
local rep = {dir = nil, t = 0}
local function repetirMenus(dt)
    if estado == "jugando" then rep.dir = nil; return end
    local d = nil
    -- for _, js in ipairs(love.joystick.getJoysticks()) do
    for _, js in ipairs(CONTROLES.todos()) do
        if js:isGamepad() then
            local ay = js:getGamepadAxis("lefty")
            if js:isGamepadDown("dpup") or ay < -0.6 then d = "arriba"
            elseif js:isGamepadDown("dpdown") or ay > 0.6 then d = "abajo" end
        end
    end
    if love.keyboard.isDown("up", "w") then d = "arriba" elseif love.keyboard.isDown("down", "s") then d = "abajo" end
    if d ~= rep.dir then
        rep.dir = d; rep.t = 0.35
        if d then accion(d) end   -- el stick tambien mueve los menus (accion ignora si la cruceta ya lo hizo)
        return
    end
    if not d then return end
    rep.t = rep.t - dt
    if rep.t <= 0 then rep.t = 0.1; accion(d) end
end

-- ------------------------------------------------------------------ LOVE
function love.load()
    love.graphics.setDefaultFilter("nearest", "nearest")
    love.mouse.setVisible(false)
    canvas = love.graphics.newCanvas(W, H)
    cargarSonidos()
    cargarMusica()
    crearFuente()
    cargarGuardado()
    crearAtlas()
    crearLuz()
    ARTE.crear()
    love.audio.setVolume(save.sonido and 1 or 0)
    nuevoRobot()
    tocarMusica("titulo")
    love.resize(love.graphics.getDimensions())
end

function love.resize(w, h)
    escala = math.min(w / W, h / H)
    offX = math.floor((w - W * escala) / 2)
    offY = math.floor((h - H * escala) / 2)
    -- con escala no entera (720x720 = 3.6) los pixeles salian de distinto tamano y las letras se veian chuecas.
    -- Ahora se agranda primero x4 (entero, nitido) y luego se ajusta suave a la pantalla.
    local k = math.ceil(escala - 0.001)
    if escala - math.floor(escala) > 0.01 and escala < 6 then
        if not ARTE.lienzo or ARTE.k ~= k then
            ARTE.lienzo = love.graphics.newCanvas(W * k, H * k)
            ARTE.lienzo:setFilter("linear", "linear")
            ARTE.k = k
        end
    else
        ARTE.lienzo = nil
    end
end

function love.update(dt)
    dt = math.min(dt, 1 / 20)
    tiempo = tiempo + dt
    repetirMenus(dt)
    if estado == "jugando" then
        leerEntrada()
        actualizarJuego(dt)
    end
    if venta then venta.t = venta.t + dt end
    -- PAISES: el avioncito vuela en el mapa y luego llegas
    if estado == "vuelo" and MUNDO.vuelo then
        MUNDO.vuelo.t = MUNDO.vuelo.t + dt
        if MUNDO.vuelo.t >= 2.6 then
            local v = MUNDO.vuelo
            MUNDO.vuelo = nil
            empezar()
            local P = PAISES[MUNDO.pais]
            if v.venta and v.venta > 0 then avisar("BIENVENIDO A " .. P.nombre .. "! VENDISTE: +$" .. din(v.venta), C.verde, 4)
            else avisar("BIENVENIDO A " .. P.nombre .. "!", C.verde, 3.5) end
            -- EL ESPACIO: aqui se mina con la herramienta de este planeta
            if MUNDO.faltaHerr() then
                if MUNDO.tienesHerr() then avisar("PONTE TU HERRAMIENTA EN LA TIENDA", C.amarillo, 5)
                else avisar("COMPRA " .. MUNDO.herrNombre() .. " EN LA TIENDA", C.amarillo, 5) end
            end
        end
    end
    actualizarEfectos(dt)
end

function love.quit()
    if save then guardar() end
end

--[=[ ===== DIBUJO VIEJO (antes del rediseno) =====
-- ------------------------------------------------------------------ dibujo
local function panel(x, y, w, h, borde)
    color(C.panel, 0.94)
    love.graphics.rectangle("fill", x, y, w, h)
    color(borde or C.oscuro)
    love.graphics.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1)
end

local COL_BOTON = {A = C.verde, B = C.rojo, X = C.azul, START = C.amarillo}
local function botones(lista, y)
    local partes, ancho = {}, 0
    for k, b in ipairs(lista) do
        local wb, wt = textoAncho(b[1], 1) + 4, textoAncho(b[2], 1)
        partes[k] = {b[1], b[2], wb, wt}
        ancho = ancho + wb + 3 + wt + ((k > 1) and 9 or 0)
    end
    local x = math.floor((W - ancho) / 2)
    for k, p in ipairs(partes) do
        if k > 1 then x = x + 9 end
        local cb = COL_BOTON[p[1]] or C.gris
        color({cb[1] * 0.5, cb[2] * 0.5, cb[3] * 0.5}); love.graphics.rectangle("fill", x, y, p[3], 8)
        color(cb); love.graphics.rectangle("fill", x, y - 1, p[3], 8)
        texto(p[1], x + 2, y + 1, 1, C.fondo)
        x = x + p[3] + 3
        texto(p[2], x, y + 1, 1, C.blanco)
        x = x + p[4]
    end
end

-- el robot (dibujado con cuadritos)
local function dibujarRobot(x, y, mira, helice, cavando, dir, parpadeo)
    if parpadeo and math.floor(tiempo * 16) % 2 == 0 then return end
    x, y = math.floor(x + 0.5), math.floor(y + 0.5)
    -- helice
    local h = math.floor(helice) % 4
    color(C.gris); love.graphics.rectangle("fill", x + 2, y - 2, 2, 2)
    color(C.blanco)
    if h < 2 then love.graphics.rectangle("fill", x - 1, y - 3, 8, 1) else love.graphics.rectangle("fill", x + 1, y - 3, 4, 1) end
    -- cuerpo
    color({0.95, 0.6, 0.1}); love.graphics.rectangle("fill", x, y, 6, 5)
    color({1, 0.8, 0.3}); love.graphics.rectangle("fill", x, y, 6, 1)
    -- ventana
    color(C.cian); love.graphics.rectangle("fill", x + ((mira > 0) and 3 or 1), y + 1, 2, 2)
    color(C.blanco); love.graphics.rectangle("fill", x + ((mira > 0) and 3 or 1), y + 1, 1, 1)
    -- orugas
    color({0.2, 0.2, 0.25}); love.graphics.rectangle("fill", x - 1, y + 5, 8, 2)
    color(C.gris)
    local o = math.floor(tiempo * 10) % 2
    love.graphics.rectangle("fill", x + o, y + 6, 1, 1); love.graphics.rectangle("fill", x + 3 + o, y + 6, 1, 1)
    -- taladro
    local vib = cavando and ((math.floor(tiempo * 30) % 2 == 0) and 1 or 0) or 0
    -- color({0.75, 0.75, 0.8})   (antes: siempre gris; ahora el color de la punta puesta)
    local pts
    if dir == "abajo" then pts = {x + 1, y + 7, x + 5, y + 7, x + 3, y + 10 + vib}
    elseif dir == "izq" or (dir == nil and mira < 0) then pts = {x, y + 1, x, y + 5, x - 3 - vib, y + 3}
    else pts = {x + 6, y + 1, x + 6, y + 5, x + 9 + vib, y + 3} end
    if save.punta == "admin" then
        -- negra con brillo rojo
        color(C.rojo, 0.6 + 0.4 * math.sin(tiempo * 8)); love.graphics.setLineWidth(1); love.graphics.polygon("line", pts)
        color(puntaInfo("admin").col); love.graphics.polygon("fill", pts)
    elseif save.punta == "maxi" then
        -- PUNTA MAXI: dorada que brilla, con orilla de colores
        color(ARCOIRIS[math.floor(tiempo * 12) % #ARCOIRIS + 1]); love.graphics.setLineWidth(1); love.graphics.polygon("line", pts)
        local b = 0.75 + 0.25 * math.sin(tiempo * 10)
        love.graphics.setColor(1, 0.75 + 0.2 * b, 0.2 + 0.6 * b); love.graphics.polygon("fill", pts)
    elseif save.punta == "arcoiris" then
        color(ARCOIRIS[math.floor(tiempo * 10) % #ARCOIRIS + 1]); love.graphics.polygon("fill", pts)
    else
        color(puntaInfo(save.punta).col); love.graphics.polygon("fill", pts)
    end
end

local function dibujarCielo()
    local cy = -camY
    if cy + SUP * T < 0 then return end
    -- cielo
    local tonos = {{0.35, 0.65, 1}, {0.45, 0.72, 1}, {0.58, 0.8, 1}, {0.7, 0.86, 1}}
    for k = 1, 4 do
        color(tonos[k]); love.graphics.rectangle("fill", 0, cy + (k - 1) * 18, W, 19)
    end
    color(C.amarillo); love.graphics.circle("fill", 170, cy + 16, 9)
    color({1, 1, 0.75}); love.graphics.circle("fill", 170, cy + 16, 6)
    -- nubes
    color(C.blanco, 0.9)
    local nx = (tiempo * 4) % 260 - 40
    love.graphics.rectangle("fill", nx, cy + 14, 22, 5); love.graphics.rectangle("fill", nx + 5, cy + 11, 12, 4)
    local nx2 = (tiempo * 2.5 + 130) % 260 - 40
    love.graphics.rectangle("fill", nx2, cy + 26, 18, 4); love.graphics.rectangle("fill", nx2 + 4, cy + 23, 9, 3)
    -- montanas
    color({0.35, 0.55, 0.45}); love.graphics.polygon("fill", -10, cy + 72, 40, cy + 38, 90, cy + 72)
    color({0.3, 0.5, 0.42}); love.graphics.polygon("fill", 60, cy + 72, 120, cy + 32, 190, cy + 72)
    color({0.38, 0.6, 0.48}); love.graphics.polygon("fill", 150, cy + 72, 190, cy + 45, 230, cy + 72)
    local piso = cy + (SUP - 1) * T
    -- TIENDA
    color({0.75, 0.3, 0.25}); love.graphics.rectangle("fill", 10, piso - 30, 44, 30)
    color({0.9, 0.85, 0.75}); love.graphics.polygon("fill", 6, piso - 30, 32, piso - 44, 58, piso - 30)
    color({0.55, 0.2, 0.15}); love.graphics.rectangle("fill", 26, piso - 16, 12, 16)
    color(C.amarillo); love.graphics.rectangle("fill", 35, piso - 9, 1, 2)
    color({0.4, 0.75, 1}); love.graphics.rectangle("fill", 14, piso - 22, 8, 7); love.graphics.rectangle("fill", 42, piso - 22, 8, 7)
    panel(12, piso - 30, 40, 8, C.amarillo)
    texto("TIENDA", 15, piso - 28, 1, C.amarillo)
    -- GASOLINERA
    color({0.85, 0.85, 0.9}); love.graphics.rectangle("fill", 146, piso - 34, 46, 5)
    color(C.rojo); love.graphics.rectangle("fill", 146, piso - 30, 46, 2)
    color(C.gris); love.graphics.rectangle("fill", 150, piso - 29, 3, 29); love.graphics.rectangle("fill", 185, piso - 29, 3, 29)
    color(C.verde); love.graphics.rectangle("fill", 163, piso - 18, 12, 18)
    color(C.negro); love.graphics.rectangle("fill", 165, piso - 15, 8, 5)
    color(C.amarillo); love.graphics.rectangle("fill", 166, piso - 14, 6, 3)
    color(C.negro); love.graphics.rectangle("fill", 175, piso - 14, 3, 1); love.graphics.rectangle("fill", 177, piso - 14, 1, 8)
    texto("GAS", 163, piso - 41, 1, C.rojo)
    -- VAGONETA de bajada (lleva al puesto mas hondo que ya visitaste)
    color({0.4, 0.3, 0.2}); love.graphics.rectangle("fill", 112, piso - 2, 28, 2)
    color({0.55, 0.4, 0.25}); love.graphics.rectangle("fill", 116, piso - 10, 20, 7)
    color({0.35, 0.25, 0.15}); love.graphics.rectangle("fill", 116, piso - 10, 20, 1)
    color(C.gris); love.graphics.circle("fill", 120, piso - 2, 2); love.graphics.circle("fill", 132, piso - 2, 2)
    texto("BAJAR", 116, piso - 18, 1, ((save.puestos or 0) > 0) and C.amarillo or C.gris)
end

-- puestos avanzados: tienda, gasolinera (cara) y vagoneta
local function dibujarPuestos()
    for i = 1, #PUESTOS do
        local piso = (filaPuesto(i) - 1) * T - camY
        if piso > -40 and piso < H + 10 then
            -- lamparas
            for _, lx in ipairs({30, 100, 170}) do
                color(C.amarillo, 0.15); love.graphics.circle("fill", lx, piso - 26, 14)
                color(C.amarillo); love.graphics.rectangle("fill", lx - 1, piso - 30, 3, 3)
                color(C.gris); love.graphics.rectangle("fill", lx, piso - 32, 1, 2)
            end
            -- tiendita
            color({0.5, 0.35, 0.25}); love.graphics.rectangle("fill", 14, piso - 20, 36, 20)
            color({0.65, 0.45, 0.3}); love.graphics.rectangle("fill", 12, piso - 22, 40, 3)
            color({0.3, 0.2, 0.12}); love.graphics.rectangle("fill", 28, piso - 12, 8, 12)
            texto("TIENDA", 16, piso - 30, 1, C.amarillo)
            -- gasolinera cara
            color(C.rojo); love.graphics.rectangle("fill", 160, piso - 16, 12, 16)
            color(C.negro); love.graphics.rectangle("fill", 162, piso - 13, 8, 4)
            color(C.amarillo); love.graphics.rectangle("fill", 163, piso - 12, 6, 2)
            texto("GAS $$$", 150, piso - 26, 1, C.naranja)
            -- vagoneta y riel
            color({0.4, 0.3, 0.2}); love.graphics.rectangle("fill", 84, piso - 2, 32, 2)
            for k = 0, 3 do color({0.3, 0.2, 0.12}); love.graphics.rectangle("fill", 86 + k * 8, piso - 1, 3, 1) end
            color({0.55, 0.4, 0.25}); love.graphics.rectangle("fill", 90, piso - 10, 20, 7)
            color(C.gris); love.graphics.circle("fill", 94, piso - 2, 2); love.graphics.circle("fill", 106, piso - 2, 2)
            color(C.blanco); love.graphics.rectangle("fill", 99, piso - 40, 1, 30)   -- cable hacia arriba
            texto("^ ARRIBA", 86, piso - 18, 1, C.amarillo)
            texto("PUESTO " .. i, 76, piso - 36, 1, C.cian)
        end
    end
end

local function dibujarMina()
    local r1 = math.max(1, math.floor(camY / T) + 1)
    local r2 = math.min(PROF, math.floor((camY + H) / T) + 1)
    lote:clear()
    for r = r1, r2 do
        local z = zonaDe(math.max(0, r - SUP))
        local y = (r - 1) * T - camY
        local fila = mapa[r]
        for c = 1, COLS do
            local ch = fila[c]
            local v = (c * 7 + r * 13) % 3 + 1
            if ch == "." then
                if r > SUP then lote:add(QUAD.hueco[z][v], (c - 1) * T, y) end
            else
                local q = QUAD[ch]
                if q then lote:add(q[z][v], (c - 1) * T, y) end
            end
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(lote, 0, 0)
    -- pasto arriba de la tierra
    local ys = (SUP - 1) * T - camY
    if ys > -4 and ys < H then
        for c = 1, COLS do
            if mapa[SUP][c] ~= "." then
                color({0.3, 0.78, 0.3}); love.graphics.rectangle("fill", (c - 1) * T, ys, T, 2)
                color({0.45, 0.9, 0.35}); love.graphics.rectangle("fill", (c - 1) * T + ((c % 3) + 1), ys - 1, 1, 1)
            end
        end
    end
    -- lava que brilla y el corazon
    for r = r1, r2 do
        local fila = mapa[r]
        for c = 1, COLS do
            local ch = fila[c]
            if ch == "~" then
                color(C.amarillo, 0.15 + 0.12 * math.sin(tiempo * 4 + c + r))
                love.graphics.rectangle("fill", (c - 1) * T, (r - 1) * T - camY, T, T)
            elseif ch == "n" then
                local cx, cy = (c - 1) * T + 4, (r - 1) * T + 4 - camY
                color(ARCOIRIS[math.floor(tiempo * 6) % 6 + 1], 0.35)
                love.graphics.circle("fill", cx, cy, 10 + math.sin(tiempo * 3) * 2)
            end
        end
    end
end

local function dibujarMundo()
    local dx = (temblor > 0) and rnd(-2, 2) or 0
    love.graphics.push()
    love.graphics.translate(dx, 0)
    color(C.fondo); love.graphics.rectangle("fill", 0, 0, W, H)
    dibujarCielo()
    dibujarMina()
    dibujarPuestos()
    -- grietas del cuadro que se esta cavando
    if j.dig then
        local d = j.dig
        local p = math.min(1, d.t / d.dur)
        local x, y = (d.c - 1) * T, (d.r - 1) * T - camY
        color(C.negro, 0.6)
        if p > 0.2 then love.graphics.rectangle("fill", x + 2, y + 3, 4, 1) end
        if p > 0.45 then love.graphics.rectangle("fill", x + 1, y + 1, 1, 5); love.graphics.rectangle("fill", x + 5, y + 4, 2, 1) end
        if p > 0.7 then love.graphics.rectangle("fill", x + 3, y + 5, 1, 3); love.graphics.rectangle("fill", x + 6, y, 1, 3) end
    end
    -- bichos
    for _, b in ipairs(bichos) do
        local y = b.y - camY
        if y > -10 and y < H + 10 and b.tipo == "murcielago" then
            local ala = (math.floor(b.fase * 2) % 2 == 0) and -2 or 1
            color({0.35, 0.25, 0.45}); love.graphics.rectangle("fill", b.x + 2, y + 1, 3, 3)
            love.graphics.polygon("fill", b.x + 2, y + 2, b.x - 1, y + ala, b.x, y + 3)
            love.graphics.polygon("fill", b.x + 5, y + 2, b.x + 8, y + ala, b.x + 7, y + 3)
            color(C.rojo); love.graphics.rectangle("fill", b.x + 2, y + 2, 1, 1); love.graphics.rectangle("fill", b.x + 4, y + 2, 1, 1)
        elseif y > -10 and y < H + 10 and b.tipo == "lava" then
            if b.vy ~= 0 or b.y < b.y0 then
                color(C.rojo); love.graphics.rectangle("fill", b.x, y, 6, 6)
                color(C.naranja); love.graphics.rectangle("fill", b.x + 1, y + 1, 4, 3)
                color(C.amarillo); love.graphics.rectangle("fill", b.x + 1, y + 1, 1, 1); love.graphics.rectangle("fill", b.x + 4, y + 1, 1, 1)
            else
                color(C.amarillo, 0.5 + 0.5 * math.sin(b.fase)); love.graphics.rectangle("fill", b.x + 2, y + 2, 1, 1); love.graphics.rectangle("fill", b.x + 4, y + 2, 1, 1)
            end
        elseif y > -10 and y < H + 10 and b.tipo == "fantasma" then
            local a = 0.45 + 0.25 * math.sin(b.fase * 0.5)
            color({0.7, 0.9, 1}, a); love.graphics.rectangle("fill", b.x, y, 6, 5)
            love.graphics.rectangle("fill", b.x + (math.floor(b.fase) % 2), y + 5, 1, 1); love.graphics.rectangle("fill", b.x + 3 + (math.floor(b.fase) % 2), y + 5, 1, 1)
            color(C.morado, a + 0.3); love.graphics.rectangle("fill", b.x + 1, y + 2, 1, 1); love.graphics.rectangle("fill", b.x + 4, y + 2, 1, 1)
        elseif y > -10 and y < H + 10 then
            local cc = (b.zona >= 4) and C.naranja or ((b.zona == 3) and C.morado or C.verde)
            color(cc); love.graphics.rectangle("fill", b.x, y + math.sin(b.fase) * 1, 6, 4)
            color(C.blanco); love.graphics.rectangle("fill", b.x + ((b.vx > 0) and 4 or 1), y + 1 + math.sin(b.fase), 1, 1)
            color(cc, 0.8)
            local pata = math.floor(b.fase) % 2
            love.graphics.rectangle("fill", b.x + pata, y + 4, 1, 1); love.graphics.rectangle("fill", b.x + 4 + pata, y + 4, 1, 1)
        end
        if b.congelado and y > -10 and y < H + 10 then
            color(C.cian, 0.55); love.graphics.rectangle("fill", b.x - 1, y - 1, b.w + 2, b.h + 2)
            color(C.blanco, 0.8); love.graphics.rectangle("line", b.x - 1, y - 1, b.w + 2, b.h + 2)
        end
    end
    -- dinamita
    for _, d in ipairs(dinamitas) do
        color(C.rojo); love.graphics.rectangle("fill", d.x - 2, d.y - 4 - camY, 4, 5)
        color(C.amarillo); love.graphics.rectangle("fill", d.x, d.y - 6 - camY, 1, 2)
    end
    -- robot
    if not rescate or rescate.t < 1.2 then
        local ry = j.y - camY
        if rescate then ry = ry - rescate.t * rescate.t * 40 end
        dibujarRobot(j.x, ry, j.mira, j.helice, j.dig ~= nil, j.dig and j.dig.dir, j.inv > 0)
        if rescate then   -- el dron que lo sube
            color(C.gris); love.graphics.rectangle("fill", j.x - 3, ry - 12, 12, 3)
            color(C.rojo); love.graphics.rectangle("fill", j.x + 2, ry - 11, 2, 1)
            color(C.blanco); love.graphics.rectangle("fill", j.x + 3, ry - 9, 1, 6)
        end
    end
    -- particulas
    for _, p in ipairs(parts) do
        color(p.col, math.min(1, p.vida * 3))
        love.graphics.rectangle("fill", p.x, p.y - camY, 1, 1)
    end
    -- oscuridad de lo hondo (la linterna alumbra alrededor)
    local m = metros()
    local oscuro = math.max(0, math.min(0.95, (m - 20) / 70))
    if j.enPuesto or enCuartoPuesto(math.floor((j.y + 3) / T) + 1) then oscuro = math.min(oscuro, 0.3) end   -- los puestos tienen luz
    if oscuro > 0 then
        local rad = valorDe("linterna")
        local cx, cy = j.x + 3, j.y + 3 - camY
        love.graphics.setColor(1, 1, 1, oscuro)
        love.graphics.draw(LUZ, cx - rad, cy - rad, 0, rad * 2 / 64, rad * 2 / 64)
        color(C.negro, oscuro)
        love.graphics.rectangle("fill", 0, 0, W, math.max(0, cy - rad))
        love.graphics.rectangle("fill", 0, cy + rad, W, H)
        love.graphics.rectangle("fill", 0, cy - rad, math.max(0, cx - rad), rad * 2)
        love.graphics.rectangle("fill", cx + rad, cy - rad, W, rad * 2)
    end
    -- textos flotantes
    for _, f in ipairs(flot) do textoSombra(f.txt, f.x, f.y - camY, f.col) end
    love.graphics.pop()
end

local function barra(x, y, w, v, max, col, txt)
    color(C.negro, 0.7); love.graphics.rectangle("fill", x, y, w, 5)
    local p = math.max(0, math.min(1, v / max))
    color(col); love.graphics.rectangle("fill", x + 1, y + 1, (w - 2) * p, 3)
    texto(txt, x - textoAncho(txt) - 3, y, 1, C.blanco)
end

local function dibujarHUD()
    color(C.negro, 0.55); love.graphics.rectangle("fill", 0, 0, W, 17)
    local tanque = valorDe("tanque")
    local poca = j.gas < tanque * 0.25
    barra(22, 2, 50, j.gas, tanque, (poca and math.floor(tiempo * 4) % 2 == 0) and C.rojo or C.naranja, "GAS")
    barra(22, 10, 50, j.vida, valorDe("blindaje"), C.verde, "VIDA")
    local carga, cap = cargaTotal(), valorDe("mochila")
    texto("MOCHILA " .. carga .. "/" .. cap, 80, 2, 1, (carga >= cap) and C.rojo or C.blanco)
    texto("$" .. din(save.dinero), 80, 10, 1, C.amarillo)
    local m = metros()
    local s = m .. " M"
    texto(s, W - textoAncho(s) - 3, 2, 1, C.cian)
    -- local o = "B:" .. save.dinamita .. " X:" .. save.teleporte
    local o = "B" .. save.dinamita .. " X" .. save.teleporte .. " L" .. save.botiquin .. " R" .. save.bidon .. ((save.escudo > 0) and (" E" .. save.escudo) or "")
    texto(o, W - textoAncho(o) - 3, 10, 1, C.gris)
    if j.enZona == "vagoneta" and estado == "jugando" then textoCentroSombra("A: SUBIR EN VAGONETA", 30, C.amarillo) end
    if j.enZona == "bajar" and estado == "jugando" then textoCentroSombra("A: BAJAR AL PUESTO " .. math.max(1, save.puestos or 0), 30, C.amarillo) end
    if poca and m > 0 then textoCentroSombra("POCA GASOLINA! REGRESA ARRIBA", 22, (math.floor(tiempo * 3) % 2 == 0) and C.rojo or C.amarillo) end
    if aviso.t > 0 and aviso.txt then
        local y = 178
        color(C.negro, 0.6); love.graphics.rectangle("fill", 0, y - 3, W, 11)
        textoCentro(aviso.txt, y, 1, aviso.col)
    end
    if j.enZona == nil and m == 0 and estado == "jugando" and not rescate then
        local px = j.x + 3
        if px < 70 then textoCentroSombra("<- TIENDA: VENDE Y MEJORA", 30, C.amarillo)
        elseif px > 130 then textoCentroSombra("GASOLINERA ->", 30, C.verde)
        else textoCentroSombra("ABAJO PARA CAVAR", 30, C.blanco) end
    end
end

local function dibujarTienda()
    color({0.1, 0.08, 0.16}); love.graphics.rectangle("fill", 0, 0, W, H)
    for k = 0, 12 do color(C.panel, 0.6); love.graphics.rectangle("fill", k * 18 - (tiempo * 6) % 18, 0, 9, H) end
    textoArcoiris("TIENDA", 3, 2, false)
    texto("$" .. din(save.dinero), W - textoAncho("$" .. din(save.dinero)) - 4, 6, 1, C.amarillo)
    local rel = 0
    for i = 1, #RELIQUIAS do if save.reliquias[i] then rel = rel + 1 end end
    texto("RELIQUIAS " .. rel .. "/" .. #RELIQUIAS, 4, 6, 1, C.morado)
    -- lo que vendiste
    if venta and venta.total > 0 then
        local s = "VENDISTE MINERALES: +$" .. din(venta.total)
        textoCentro(s, 16, 1, (math.floor(tiempo * 4) % 2 == 0) and C.verde or C.amarillo)
    else
        textoCentro("RECORD " .. save.record .. " M   ROBOT REPARADO", 16, 1, C.gris)
    end
    local y0 = 26
    -- caben 9 filas: la lista se recorre con el cursor
    local VISIBLES = 9
    local desde = math.max(0, math.min(filasTienda() - VISIBLES, menu.tienda - 5))
    if desde > 0 then textoCentro("^", y0 - 6, 1, C.gris) end
    if desde + VISIBLES < filasTienda() then textoCentro("v", y0 + VISIBLES * 15 - 2, 1, C.gris) end
    for i = desde + 1, math.min(filasTienda(), desde + VISIBLES) do
        local y = y0 + (i - desde - 1) * 15
        local sel = i == menu.tienda
        panel(6, y, 188, 13, sel and C.amarillo or C.oscuro)
        local io = (i > #MEJORAS + #PUNTAS) and (i - #PUNTAS) or i   -- indice sin las puntas (objetos y volver)
        if i <= #MEJORAS then
            local m = MEJORAS[i]
            local nv, mx = save[m.id], maxNivel(m)
            texto(m.nombre, 10, y + 4, 1, sel and C.amarillo or C.blanco)
            local paso = (mx > 8) and 6 or 7
            for k = 1, mx do
                color((k <= nv) and C.verde or C.oscuro)
                love.graphics.rectangle("fill", 56 + (k - 1) * paso, y + 4, paso - 2, 5)
            end
            local p = (nv >= mx) and "MAXIMO" or ("$" .. din(m.precios[nv + 1]))
            local puede = nv < mx and save.dinero >= m.precios[nv + 1]
            texto(p, 190 - textoAncho(p), y + 4, 1, (nv >= mx) and C.cian or (puede and C.amarillo or C.gris))
        elseif i <= #MEJORAS + #PUNTAS then
            local pu = PUNTAS[i - #MEJORAS]
-- (antes sin la PUNTA MAXI) if pu.arcoiris then color(ARCOIRIS[math.floor(tiempo * 10) % #ARCOIRIS + 1])
            if pu.arcoiris or pu.maxi then color(pu.maxi and {1, 0.85, 0.25} or ARCOIRIS[math.floor(tiempo * 10) % #ARCOIRIS + 1])
            elseif pu.id == "admin" then color(C.rojo); love.graphics.polygon("line", 10, y + 3, 16, y + 3, 13, y + 10); color(pu.col)
            else color(pu.col) end
            love.graphics.polygon("fill", 10, y + 3, 16, y + 3, 13, y + 10)
-- (antes sin la PUNTA MAXI) if pu.arcoiris then texto(pu.nombre, 20, y + 4, 1, ARCOIRIS[math.floor(tiempo * 6) % #ARCOIRIS + 1])
            if pu.arcoiris or pu.maxi then texto(pu.nombre, 20, y + 4, 1, ARCOIRIS[math.floor(tiempo * 6) % #ARCOIRIS + 1])
            elseif pu.id == "admin" then texto(pu.nombre, 20, y + 4, 1, sel and C.amarillo or C.rojo)
            else texto(pu.nombre, 20, y + 4, 1, sel and C.amarillo or C.blanco) end
            local p, cp
            if save.punta == pu.id then p, cp = "PUESTA", C.verde
            elseif save.puntas[pu.id] then p, cp = "PONER", C.cian
            elseif pu.secreta or (pu.espacio and not MUNDO.cuerpoVisto(pu.espacio)) then p, cp = "???", C.rojo else p, cp = "$" .. din(pu.precio), (save.dinero >= pu.precio) and C.amarillo or C.gris end
            texto(p, 190 - textoAncho(p), y + 4, 1, cp)
        elseif io <= #MEJORAS + #OBJETOS then
            local o = OBJETOS[io - #MEJORAS]
            texto(o.nombre, 10, y + 4, 1, sel and C.amarillo or C.blanco)
            texto("TIENES " .. tienesObj(o), 62, y + 4, 1, C.cian)
            local p = "$" .. din(o.precio)
            texto(p, 190 - textoAncho(p), y + 4, 1, (save.dinero >= o.precio) and C.amarillo or C.gris)
        else
            textoCentro("VOLVER A LA MINA", y + 4, 1, sel and C.verde or C.blanco)
        end
    end
    -- explicacion del elegido
    local i = menu.tienda
    local y = 162
    if i <= #MEJORAS then
        local m = MEJORAS[i]
        local nv = save[m.id]
        textoCentro(m.txt, y, 1, C.blanco)
        local s = string.format(m.fmt, m.val[nv])
        -- if nv < 6 then s = s .. "  ->  " .. string.format(m.fmt, m.val[nv + 1]) end
        if nv < maxNivel(m) then s = s .. "  ->  " .. string.format(m.fmt, m.val[nv + 1]) end
        if m.nombres then s = m.nombres[nv] .. ": " .. string.format(m.fmt, m.val[nv]) .. ((nv < maxNivel(m)) and ("  -> " .. m.nombres[nv + 1]) or "") end
        textoCentro(s, y + 8, 1, C.verde)
    elseif i <= #MEJORAS + #PUNTAS then
        local pu = PUNTAS[i - #MEJORAS]
        textoCentro(pu.txt, y, 1, C.blanco)
        textoCentro(save.puntas[pu.id] and "YA ES TUYA" or "SE COMPRA UNA VEZ Y ES TUYA", y + 8, 1, (pu.id == "admin") and C.rojo or pu.col)
    elseif i - #PUNTAS <= #MEJORAS + #OBJETOS then
        textoCentro(OBJETOS[i - #PUNTAS - #MEJORAS].txt, y, 1, C.blanco)
    else
        textoCentro("LA GASOLINERA ESTA A LA DERECHA", y, 1, C.gris)
    end
    if aviso.t > 0 and aviso.txt and estado == "tienda" then
        color(C.negro, 0.7); love.graphics.rectangle("fill", 0, 176, W, 9)
        textoCentro(aviso.txt, 178, 1, aviso.col)
    end
    botones({{"A", "COMPRAR"}, {"B", "SALIR"}}, 189)
end

local function dibujarTitulo()
    -- fondo: corte de la tierra con capas
    for k = 0, 9 do
        local z = ZONAS[math.min(5, math.floor(k / 2) + 1)]
        color(z.tierra, 0.9); love.graphics.rectangle("fill", 0, 60 + k * 14, W, 14)
        color(z.roca); for c = 0, 8 do love.graphics.rectangle("fill", (c * 37 + k * 23) % 200, 64 + k * 14, 6, 4) end
        local mc = MIN[k % 8 + 1].col
        color(mc); love.graphics.rectangle("fill", (k * 53 + 20) % 190, 66 + k * 14, 3, 3)
    end
    color({0.4, 0.7, 1}); love.graphics.rectangle("fill", 0, 0, W, 60)
    color({0.3, 0.78, 0.3}); love.graphics.rectangle("fill", 0, 58, W, 3)
    -- tunel con el robot bajando
    local yb = 64 + (tiempo * 20) % 120
    color(C.negro, 0.6); love.graphics.rectangle("fill", 18, 60, 10, yb - 58)
    dibujarRobot(20, yb, 1, tiempo * 30, true, "abajo", false)
    if rnd() < 0.5 then chispazo(23, yb + 9, 1, {C.gris, C.naranja}) end
    for _, p in ipairs(parts) do color(p.col, math.min(1, p.vida * 3)); love.graphics.rectangle("fill", p.x, p.y, 1, 1) end
    textoArcoiris("EXCAVA", 8, 4, true)
    textoArcoiris("BOT", 32, 4, true)
    -- opciones
    for i, op in ipairs(TITULO_OPS) do
        local sel = i == menu.titulo
        local s = op
        if op == "SONIDO" then s = "SONIDO: " .. (save.sonido and "SI" or "NO") end
        if op == "NUEVA MINA" and sel and menu.confirmar then s = "SEGURO? A OTRA VEZ" end
        panel(50, 92 + (i - 1) * 18, 100, 14, sel and C.amarillo or C.oscuro)
        textoCentro(s, 97 + (i - 1) * 18, 1, sel and C.amarillo or C.blanco)
    end
    local s = "RECORD " .. save.record .. " M   $" .. din(save.dinero)
    if save.corazones > 0 then s = s .. "   CORAZONES " .. save.corazones end
    color(C.negro, 0.6); love.graphics.rectangle("fill", 0, 167, W, 10)
    textoCentro(s, 169, 1, C.amarillo)
    botones({{"A", "ELEGIR"}}, 186)
end

local function dibujarPausa()
    color(C.negro, 0.7); love.graphics.rectangle("fill", 0, 0, W, H)
    textoCentro("PAUSA", 30, 3, C.amarillo)
    for i, op in ipairs(PAUSA_OPS) do
        local sel = i == menu.pausa
        local s = op
        if op == "SONIDO" then s = "SONIDO: " .. (save.sonido and "SI" or "NO") end
        panel(40, 62 + (i - 1) * 20, 120, 16, sel and C.amarillo or C.oscuro)
        textoCentro(s, 67 + (i - 1) * 20, 1, sel and C.amarillo or C.blanco)
    end
    local ayuda = {"ABAJO: CAVAR   LADOS: CAVAR PARED", "ARRIBA O A: VOLAR CON LA HELICE",
        "B: DINAMITA   X: TELEPORTE", "VENDE EN LA TIENDA, CARGA GASOLINA"}
    for k, s in ipairs(ayuda) do textoCentro(s, 128 + (k - 1) * 9, 1, C.gris) end
    botones({{"A", "OK"}, {"START", "SEGUIR"}}, 186)
end

local function dibujarFinal()
    color(C.negro, 0.75); love.graphics.rectangle("fill", 0, 0, W, H)
    for k = 1, 40 do
        local a = k * 0.6 + tiempo
        local r = 30 + (k * 7 + tiempo * 40) % 90
        color(ARCOIRIS[k % 6 + 1]); love.graphics.rectangle("fill", 100 + math.cos(a) * r, 90 + math.sin(a) * r, 2, 2)
    end
    textoArcoiris("LO LOGRASTE!", 40, 3, true)
    textoCentro("ENCONTRASTE EL CORAZON", 80, 1, C.blanco)
    textoCentro("DE LA TIERRA", 90, 1, C.blanco)
    textoCentro("+$25000", 108, 2, C.amarillo)
    textoCentro("CORAZONES ENCONTRADOS: " .. save.corazones, 130, 1, C.cian)
    textoCentro("PRUEBA UNA MINA NUEVA EN EL MENU", 142, 1, C.gris)
    if final.t > 2 then botones({{"A", "SEGUIR"}}, 180) end
end

local function dibujarRescate()
    color(C.negro, math.min(0.6, rescate.t * 0.5)); love.graphics.rectangle("fill", 0, 0, W, H)
    textoCentro(rescate.porque, 80, 1, C.rojo)
    textoCentro("LLEGA UN DRON DE RESCATE...", 94, 1, C.blanco)
end

function love.draw()
    love.graphics.setCanvas(canvas)
    love.graphics.clear(C.fondo[1], C.fondo[2], C.fondo[3], 1)
    if estado == "jugando" or estado == "pausa" then
        dibujarMundo()
        dibujarHUD()
        if rescate then dibujarRescate() end
        if final then dibujarFinal() end
        if estado == "pausa" then dibujarPausa() end
    elseif estado == "tienda" then dibujarTienda()
    elseif estado == "titulo" then dibujarTitulo()
    end
    love.graphics.setCanvas()
    love.graphics.clear(0, 0, 0, 1)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(canvas, offX, offY, 0, escala, escala)
end
]=]

-- ------------------------------------------------------------------ dibujo (REDISENO)
-- Todo lo de abajo es el dibujo nuevo: robot con sprite y taladro que gira, cuadros con textura
-- por zona y sombras, minerales que brillan, pueblo en la superficie, puestos de mina con luz,
-- barra de arriba con iconos, tienda con pestanas, titulo nuevo, sacudidas y destellos.
local function rect(x, y, w, h) love.graphics.rectangle("fill", x, y, w, h) end

-- panel con esquinas redondeadas (todo con rectangulos exactos, se ve nitido)
local function panel(x, y, w, h, borde, fondo, a)
    color(fondo or C.panel, a or 0.94)
    rect(x + 1, y + 1, w - 2, h - 2)
    color(borde or C.oscuro)
    rect(x + 1, y, w - 2, 1); rect(x + 1, y + h - 1, w - 2, 1)
    rect(x, y + 1, 1, h - 2); rect(x + w - 1, y + 1, 1, h - 2)
end

local COL_BOTON = {A = C.verde, B = C.rojo, X = C.azul, START = C.amarillo}
local function botones(lista, y)
    local ancho = 0
    for k, b in ipairs(lista) do
        ancho = ancho + textoAncho(b[1]) + 4 + 3 + textoAncho(b[2]) + ((k > 1) and 9 or 0)
    end
    local x = math.floor((W - ancho) / 2)
    for k, b in ipairs(lista) do
        if k > 1 then x = x + 9 end
        local wb = textoAncho(b[1]) + 4
        local cb = COL_BOTON[b[1]] or C.gris
        love.graphics.setColor(cb[1] * 0.45, cb[2] * 0.45, cb[3] * 0.45); rect(x, y, wb, 8)
        color(cb); rect(x, y - 1, wb, 8)
        texto(b[1], x + 2, y + 1, 1, C.fondo)
        x = x + wb + 3
        texto(b[2], x, y + 1, 1, C.blanco)
        x = x + textoAncho(b[2])
    end
end

-- ---------------------------------------------- sprites (robot e iconos), hechos con letras
ARTE.paleta = {
    K = {0.1, 0.09, 0.14}, O = {0.98, 0.62, 0.12}, o = {0.75, 0.4, 0.08}, Y = {1, 0.88, 0.42},
    C = {0.3, 0.95, 1}, c = {0.1, 0.5, 0.7}, W = {1, 1, 1}, G = {0.45, 0.45, 0.54}, g = {0.22, 0.22, 0.28},
    R = {1, 0.25, 0.25}, r = {0.6, 0.1, 0.12}, N = {1, 0.6, 0.12}, A = {1, 0.88, 0.2}, a = {0.75, 0.55, 0.08},
    V = {0.25, 0.85, 0.45}, M = {0.62, 0.4, 0.18}, m = {0.42, 0.26, 0.1}, L = {0.8, 0.8, 0.86},
}
ARTE.orden = {"robot1", "robot2", "gas", "vida", "mochila", "moneda", "hondo", "dinamita", "teleporte", "botiquin", "bidon", "escudo"}
ARTE.dibujos = {
    robot1 = {"..KKKK..", ".KYYYYK.", "KOOOcCWK", "KOOOcCCK", "KooooooK", "KgGgGgGK", "KGgGgGgK", ".KKKKKK."},
    robot2 = {"..KKKK..", ".KYYYYK.", "KOOOcCWK", "KOOOcCCK", "KooooooK", "KGgGgGgK", "KgGgGgGK", ".KKKKKK."},
    gas      = {"..KK...", ".KRRKK.", "KRRRRRK", "KRWRRRK", "KRRWRrK", "KRRRRrK", ".KKKKK."},
    vida     = {".KK.KK.", "KRRKRRK", "KRWRRRK", "KRRRRrK", ".KRRrK.", "..KrK..", "...K..."},
    mochila  = {"..KKK..", ".K...K.", "KMMMMMK", "KMMAMMK", "KMMMMmK", "KMMMMmK", ".KKKKK."},
    moneda   = {"..KKK..", ".KAAAK.", "KAWAAaK", "KAWAAaK", "KAAAAaK", ".KaaaK.", "..KKK.."},
    hondo    = {"..KKK..", "..KCK..", "..KCK..", "KKKCKKK", ".KCCCK.", "..KcK..", "...K..."},
    dinamita = {".....A.", "....N..", ".KKKKK.", "KRRWRRK", "KRrRRrK", "KRrRRrK", ".KKKKK."},
    teleporte = {"..KKK..", ".KCCCK.", "KCKKKCK", "KCKWKCK", "KCcKKCK", ".KCCCK.", "..KKK.."},
    botiquin = {"..KKK..", "KKKKKKK", "KWWRWWK", "KWRRRWK", "KWWRWWK", "KLLLLLK", "KKKKKKK"},
    bidon    = {"...KKK.", "..KNK..", ".KNNNNK", "KNYNNNK", "KNYNNoK", "KNNNNoK", ".KKKKK."},
    escudo   = {"KKKKKKK", "KCWCCcK", "KCWCCcK", "KCCCCcK", ".KCCcK.", "..KcK..", "...K..."},
}
ARTE.objHUD = {"dinamita", "teleporte", "botiquin", "bidon", "escudo"}
-- (texturas) el robot con mas detalle: brillo en el casco, luz del lado izquierdo, sombra a la derecha y remaches
-- (antes) robot1 = {"..KKKK..", ".KYYYYK.", "KOOOcCWK", "KOOOcCCK", "KooooooK", "KgGgGgGK", "KGgGgGgK", ".KKKKKK."}
-- (antes) robot2 = {"..KKKK..", ".KYYYYK.", "KOOOcCWK", "KOOOcCCK", "KooooooK", "KGgGgGgK", "KgGgGgGK", ".KKKKKK."}
ARTE.dibujos.robot1 = {"..KKKK..", ".KWYYOK.", "KYOOcCWK", "KYOOcCCK", "KoLooLoK", "KgGgGgGK", "KGgGgGgK", ".KKKKKK."}
ARTE.dibujos.robot2 = {"..KKKK..", ".KWYYOK.", "KYOOcCWK", "KYOOcCCK", "KoLooLoK", "KGgGgGgK", "KgGgGgGK", ".KKKKKK."}

-- PAISES: mas colores y los enemigos nuevos (8x8, mirando a la derecha). El cuadro 2 de cada
-- enemigo se hace solo: la fila de abajo (las patitas) se recorre un pixel.
for k, c in pairs({b = {0.92, 0.86, 0.7}, B = {0.38, 0.24, 0.12}, E = {0.15, 0.55, 0.22}, e = {0.45, 0.88, 0.35},
    P = {1, 0.6, 0.75}, D = {0.15, 0.2, 0.45}, T = {0.15, 0.75, 0.7}, S = {0.95, 0.75, 0.4}, Q = {0.55, 0.3, 0.75},
    w = {0.88, 0.9, 0.95}, U = {0.35, 0.55, 1}, X = {0.9, 0.35, 0.15}, Z = {0.05, 0.05, 0.08}}) do ARTE.paleta[k] = c end
ARTE.enemigos = {
    escarabajo = {"........", "..K..K..", ".KKKKKK.", "KTWTTTTK", "KTTTKTTK", "KTTAKTTK", ".KKKKKK.", "K.K..K.K"},
    momia      = {"..KKKK..", ".KbbbbK.", ".KRbRbK.", ".KbbbbK.", "KbBbbBbK", ".KbbbbK.", ".KbBbbK.", ".KK..KK."},
    rana       = {"........", ".KK..KK.", "KWKKKWKK", "KEeEEEEK", "KEEEEEEK", "KEEbbEEK", ".KEEEEK.", "KK....KK"},
    serpiente  = {"........", "......KK", ".....KEW", ".....KEK", "..KKKKEK", ".KEeEeEK", "KEeEeEK.", ".KKKKK.."},
    oso        = {".KK..KK.", "KwwKKwwK", "KwwwwwwK", "KwwwKwZK", "KwwwwwwK", "KwwwwwwK", ".KwwwwK.", ".KK..KK."},
    cangrejo   = {"........", "K.K..K.K", "KXK..KXK", ".KKKKKK.", "KXWXXWXK", "KXXXXXXK", ".KXXXXK.", "K.K..K.K"},
    dragon     = {"........", "..KK....", ".KRRK.KK", "KRWRRKRK", ".KRRRRK.", "..KAAK..", "..K..K..", "........"},
    escorpion  = {".....KK.", "......XK", "......XK", ".KKKKXK.", "KXWXXXK.", "KXXXXXK.", ".KKKKK..", "K.K.K.K."},
    arana      = {"........", "K..KK..K", ".K.QQ.K.", "..KQQK..", "KKQRRQKK", "..KQQK..", ".K.KK.K.", "K......K"},
    troll      = {"..KKKK..", ".KVVVVK.", "KVWVVWVK", "KVVVVVVK", "KVKKKKVK", ".KVVVVK.", ".KBBBBK.", ".KK..KK."},
    pinguino   = {"..KKK...", ".KKKKK..", "KKWKKKA.", "KKbbbK..", "KKbbbK..", "KKbbbK..", ".KbbK...", "..AA.A.."},
    yeti       = {"..KKKK..", ".KwwwwK.", "KwDwwDwK", "KwwwwwwK", "KwwKKwwK", "KwwwwwwK", ".KwwwwK.", ".KK..KK."},
    -- ZONA ECLIPSE: sombras que vuelan y el GUARDIAN ECLIPSE (negros con colores que brillan)
    sombra     = {"..QQQQ..", ".QZZZZQ.", "QZCZZCZQ", "QZZZZZZQ", "QZZQQZZQ", ".QZZZZQ.", "..QZZQ..", ".Q.QQ.Q."},
    guardian   = {".Q.QQ.Q.", "QZQZZQZQ", "QZCZZCZQ", "QZZZZZZQ", "QZQCCQZQ", "QZZZZZZQ", ".QZZZZQ.", ".QQ..QQ."},
    -- ZONA MAXI: rayos dorados que vuelan y titanes dorados
    rayo       = {"...AA...", "..AWA...", ".AAAK...", "AAAAAAA.", "...KAAA.", "...AWA..", "...AA...", "..A..A.."},
    titan      = {".KKKKKK.", "KAAAAAAK", "KARAARAK", "KAAAAAAK", "KaKKKKaK", "KAAaaAAK", ".KAAAAK.", "KK.KK.KK"},
    -- CUEVA CORAZON: el REY CORAZON (un corazon rojo con corona)
    reycorazon = {"A..AA..A", "AAAAAAAA", "KRRKKRRK", "RPWRRWPR", "RRRRRRRR", ".RRKKRR.", "..RRRR..", ".KK..KK."},
    -- EL ESPACIO: el alien verde, el ovni y el AGUJERO NEGRO (negro con su anillo morado y dorado)
    alien      = {"..EEEE..", ".EeeeeE.", "EeKeeKeE", "EeWeeWeE", ".EeeeeE.", "..EeeE..", ".EEeeEE.", ".E....E."},
    ovni       = {"........", "...UU...", "..UWWU..", ".wwwwww.", "wAwAwAww", ".wwwwww.", "..U..U..", "........"},
    agujero    = {"..QQQQ..", ".QZZZZQ.", "QZZZZZZQ", "AZZZZZZA", "AZZZZZZA", "QZZZZZZQ", ".QZZZZQ.", "..QQQQ.."},
    -- MUNDO PERDIDO: topo, robot bomba, dron, pez linterna y el GUSANO REY (jefe)
    topo       = {"........", "..KKKK..", ".KMMMMKK", "KMMMKMPK", "KMMMMMMK", "KMmmmmMK", ".KMMMMK.", "Kb.KK.bK"},
    bombita    = {"....A...", "...K....", "..KKKK..", ".KGGGGK.", "KGWGGWGK", "KGGRRGGK", ".KggggK.", "K.K..K.K"},
    dron       = {"........", "KKK..KKK", ".L.KK.L.", "..KGGK..", ".KGRCGK.", "..KGGK..", "...KK...", "..K..K.."},
    pez        = {"...A....", "..K.....", "..KKKK.K", ".KUUUUKK", "KUWUUUUK", "KWWUUUKK", ".KDDDK.K", "..KKKK.."},
    gusanorey  = {"A.A.A...", "AAAAA...", "KRRRRKK.", "RWKRRRRK", "RRRRRRXR", "RXXXXRRR", ".RRRRRR.", "KK.KK.KK"},
}
ARTE.dibujos.avion = {"........", "K.......", "KK......", "KWKKKKK.", "KWWWWWCK", ".KKRRKK.", "...KK...", "........"}
ARTE.dibujos.candado = {"..KKK...", ".K...K..", ".K...K..", "KAAAAAK.", "KAaKaAK.", "KAAKAAK.", "KAAAAAK.", ".KKKKK.."}
ARTE.orden[#ARTE.orden + 1] = "avion"
ARTE.orden[#ARTE.orden + 1] = "candado"
for nombre, dib in pairs(ARTE.enemigos) do
    ARTE.dibujos[nombre .. "1"] = dib
    local otra = {}
    for y, fila in ipairs(dib) do otra[y] = fila end
    otra[8] = "." .. dib[8]:sub(1, 7)
    ARTE.dibujos[nombre .. "2"] = otra
end
do   -- en orden fijo (pairs no tiene orden)
    local nombres = {}
    for nombre in pairs(ARTE.enemigos) do nombres[#nombres + 1] = nombre end
    table.sort(nombres)
    for _, nombre in ipairs(nombres) do ARTE.orden[#ARTE.orden + 1] = nombre .. "1"; ARTE.orden[#ARTE.orden + 1] = nombre .. "2" end
end

function ARTE.crear()
    local P, n = ARTE.paleta, #ARTE.orden
    local id = love.image.newImageData(n * 8, 8)
    for k, nombre in ipairs(ARTE.orden) do
        for y, fila in ipairs(ARTE.dibujos[nombre]) do
            for x = 1, #fila do
                local c = P[fila:sub(x, x)]
                if c then id:setPixel((k - 1) * 8 + x - 1, y - 1, c[1], c[2], c[3], 1) end
            end
        end
        ARTE[nombre] = love.graphics.newQuad((k - 1) * 8, 0, 8, 8, n * 8, 8)
    end
    ARTE.img = love.graphics.newImage(id)
    ARTE.img:setFilter("nearest", "nearest")
    ARTE.crearTitulo()
    MUNDO.crearMapa()
end
-- fondo del titulo: un corte de la tierra con las texturas del pais (se rehace al viajar)
function ARTE.crearTitulo()
    if ARTE.titulo then ARTE.titulo:release() end
    --[[ (antes estaba dentro de ARTE.crear) ]]
    ARTE.titulo = love.graphics.newSpriteBatch(ATLAS, 700, "static")
    local g = love.math.newRandomGenerator(3)
    for r = 0, 17 do
        local z = math.min(#ZONAS, math.floor(r / 3.6) + 1)
        for c = 0, 24 do
            local x = g:random()
            local tipo = (x < 0.5) and "t" or ((x < 0.78) and "r" or ((x < 0.88) and "p" or tostring(math.min(8, z + g:random(0, 3)))))
            if z >= 4 and x < 0.06 then tipo = "~" end
            if c == 2 then tipo = "hueco" end
            ARTE.titulo:add(QUAD[tipo][z][(r + c) % 3 + 1], c * T, 62 + r * T)
            if c == 2 then ARTE.titulo:add(QUAD.borde.izq, c * T, 62 + r * T); ARTE.titulo:add(QUAD.borde.der, c * T, 62 + r * T) end
        end
    end
end

function ARTE.icono(nombre, x, y, a)
    love.graphics.setColor(1, 1, 1, a or 1)
    love.graphics.draw(ARTE.img, ARTE[nombre], math.floor(x), math.floor(y))
end

-- color de la punta de taladro puesta (claro y oscuro, para las rayitas que giran)
local function colorPunta(oscura)
    local p = save.punta
    if p == "arcoiris" then
        local c = ARCOIRIS[(math.floor(tiempo * 10) + (oscura and 3 or 0)) % #ARCOIRIS + 1]
        love.graphics.setColor(c[1], c[2], c[3])
    elseif p == "admin" then
        if oscura then love.graphics.setColor(0.7 + 0.3 * math.sin(tiempo * 8), 0.08, 0.1) else love.graphics.setColor(0.06, 0.05, 0.08) end
    elseif p == "corazon" then   -- rosa y roja, late como un corazon
        local k = 0.6 + 0.4 * math.sin(tiempo * 8)
        if oscura then love.graphics.setColor(0.75 * k, 0.08, 0.25) else love.graphics.setColor(1, 0.3 + 0.3 * k, 0.6) end
    elseif p == "maxi" then   -- dorada con destellos de colores
        if oscura then local c = ARCOIRIS[math.floor(tiempo * 12) % #ARCOIRIS + 1]; love.graphics.setColor(c[1], c[2], c[3])
        else love.graphics.setColor(1, 0.85 + 0.15 * math.sin(tiempo * 10), 0.3) end
    elseif p == "doomsday" then   -- (3.0) TALADRO DOOMSDAY: rojo y negro que palpita
        local k = 0.6 + 0.4 * math.sin(tiempo * 9)
        if oscura then love.graphics.setColor(0.1, 0.02, 0.02) else love.graphics.setColor(1, 0.15 * k, 0.05) end
    else
        local c = puntaInfo(p).col
        local k = oscura and 0.6 or 1
        love.graphics.setColor(c[1] * k, c[2] * k, c[3] * k)
    end
end

--[[ antes: el robot era de cuadritos sueltos (ver el bloque viejo de dibujo)
]]
-- el robot: sprite de 8x8 (mira a la derecha; a la izquierda se voltea), helice y taladro que gira
local function dibujarRobot(x, y, mira, helice, cavando, dir, parpadeo)
    if parpadeo and math.floor(tiempo * 16) % 2 == 0 then return end
    x, y = math.floor(x + 0.5), math.floor(y + 0.5)
    -- helice
    local h = math.floor(helice) % 4
    color(C.oscuro); rect(x + 2, y - 2, 2, 1)
    if h < 2 then
        color(C.blanco); rect(x - 1, y - 3, 8, 1)
        color(C.gris); rect(x - 1, y - 3, 1, 1); rect(x + 6, y - 3, 1, 1)
    else
        color(C.blanco); rect(x + 1, y - 3, 4, 1)
    end
    -- cuerpo (las orugas se mueven)
    local q = (math.floor(tiempo * 10) % 2 == 0) and ARTE.robot1 or ARTE.robot2
    -- love.graphics.setColor(1, 1, 1, 1)   (antes)
    -- ROBOT DE CORAZONES (con los 14 corazones): rojo y brillante, late
    if MUNDO.todos then local k = 0.75 + 0.25 * math.sin(tiempo * 5); love.graphics.setColor(1, 0.5 * k, 0.6 * k, 1)
    else love.graphics.setColor(1, 1, 1, 1) end
    if MUNDO.V3 then MUNDO.V3.tintar() end   -- (3.0) la SKIN del robot (y la ESTRELLA MINERA)
    if mira > 0 then love.graphics.draw(ARTE.img, q, x - 1, y - 1)
    else love.graphics.draw(ARTE.img, q, x + 7, y - 1, 0, -1, 1) end
    -- taladro: rayitas que se mueven cuando cava (parece que gira)
    local giro = cavando and (math.floor(tiempo * 24) % 2) or 0
    local vib = cavando and giro or 0
    if dir == "abajo" then
        colorPunta(giro == 1); rect(x + 1, y + 7, 4, 1)
        colorPunta(giro == 0); rect(x + 1, y + 8, 4, 1)
        colorPunta(giro == 1); rect(x + 2, y + 9, 2, 1)
        colorPunta(giro == 0); rect(x + 2, y + 10, 2, 1 + vib)
    else
        local izq = dir == "izq" or (dir == nil and mira < 0)
        local s = izq and -1 or 1
        local bx = izq and (x - 2) or (x + 7)
        colorPunta(giro == 1); rect(bx, y + 1, 1, 4)
        colorPunta(giro == 0); rect(bx + s, y + 1, 1, 4)
        colorPunta(giro == 1); rect(bx + 2 * s, y + 2, 1, 2)
        colorPunta(giro == 0); rect(bx + 3 * s + ((izq and vib > 0) and -1 or 0), y + 2, 1 + vib, 2)
    end
end

-- ---------------------------------------------- la superficie: pueblo minero
local CIELO = {{0.3, 0.55, 0.95}, {0.36, 0.62, 0.98}, {0.44, 0.7, 1}, {0.53, 0.77, 1}, {0.63, 0.83, 1}, {0.74, 0.89, 1}}
--[==[ antes: un solo pueblo (MEXICO) y sin aeropuerto
local function dibujarCielo()
    local cy = -camY
    if cy + SUP * T < 0 then return end
    for k = 1, #CIELO do color(CIELO[k]); rect(0, cy + (k - 1) * 12, W, 13) end
    -- sol con rayos
    color(C.amarillo, 0.25); love.graphics.circle("fill", 190, cy + 29, 11 + math.sin(tiempo * 2))
    color(C.amarillo); love.graphics.circle("fill", 190, cy + 29, 8)
    love.graphics.setColor(1, 1, 0.75); love.graphics.circle("fill", 188, cy + 27, 4)
    -- nubes
    color(C.blanco, 0.92)
    local nx = (tiempo * 4) % 260 - 40
    rect(nx, cy + 14, 22, 5); rect(nx + 5, cy + 11, 12, 4); rect(nx + 3, cy + 18, 16, 2)
    local nx2 = (tiempo * 2.5 + 130) % 260 - 40
    rect(nx2, cy + 26, 18, 4); rect(nx2 + 4, cy + 23, 9, 3)
    -- montanas lejanas y cercanas
    love.graphics.setColor(0.5, 0.62, 0.78); love.graphics.polygon("fill", -20, cy + 72, 30, cy + 34, 80, cy + 72)
    love.graphics.polygon("fill", 70, cy + 72, 135, cy + 28, 200, cy + 72)
    love.graphics.setColor(0.9, 0.95, 1); love.graphics.polygon("fill", 125, cy + 35, 135, cy + 28, 145, cy + 35, 135, cy + 33)
    love.graphics.setColor(0.32, 0.55, 0.4); love.graphics.polygon("fill", -10, cy + 72, 45, cy + 46, 100, cy + 72)
    love.graphics.setColor(0.28, 0.5, 0.37); love.graphics.polygon("fill", 120, cy + 72, 175, cy + 50, 230, cy + 72)
    local piso = cy + (SUP - 1) * T
    -- arbolitos
    for _, ax in ipairs({60, 104, 196}) do
        love.graphics.setColor(0.4, 0.26, 0.12); rect(ax, piso - 6, 2, 6)
        love.graphics.setColor(0.18, 0.5, 0.25); rect(ax - 3, piso - 12, 8, 6); rect(ax - 2, piso - 15, 6, 3)
        love.graphics.setColor(0.3, 0.65, 0.32); rect(ax - 2, piso - 12, 3, 2)
    end
    -- cerca
    love.graphics.setColor(0.85, 0.75, 0.55)
    rect(64, piso - 5, 40, 1); rect(64, piso - 3, 40, 1)
    for k = 0, 4 do rect(65 + k * 9, piso - 7, 2, 7) end
    -- TIENDA: casa con toldo de rayas
    love.graphics.setColor(0.78, 0.34, 0.27); rect(10, piso - 28, 44, 28)
    love.graphics.setColor(0.62, 0.24, 0.2); rect(10, piso - 28, 2, 28); rect(52, piso - 28, 2, 28)
    love.graphics.setColor(0.35, 0.22, 0.2); rect(8, piso - 32, 48, 4)
    for k = 0, 11 do
        if k % 2 == 0 then color(C.rojo) else color(C.blanco) end
        rect(8 + k * 4, piso - 28, 4, 5)
        rect(8 + k * 4 + 1, piso - 23, 2, 1)
    end
    love.graphics.setColor(0.4, 0.75, 1); rect(14, piso - 19, 9, 8); rect(41, piso - 19, 9, 8)
    love.graphics.setColor(0.85, 0.95, 1); rect(15, piso - 18, 3, 1); rect(42, piso - 18, 3, 1)
    color(MIN[4].col); rect(16, piso - 13, 2, 2); color(MIN[7].col); rect(45, piso - 13, 2, 2)
    love.graphics.setColor(0.45, 0.25, 0.15); rect(27, piso - 17, 10, 17)
    color(C.amarillo); rect(34, piso - 9, 1, 2)
    panel(12, piso - 42, 40, 10, C.amarillo, C.panel)
    texto("TIENDA", 21, piso - 40, 1, C.amarillo)
    -- VAGONETA de bajada: torre de mina con rueda
    love.graphics.setColor(0.5, 0.35, 0.2)
    love.graphics.polygon("fill", 112, piso, 114, piso, 127, piso - 28, 125, piso - 28)
    love.graphics.polygon("fill", 142, piso, 144, piso, 131, piso - 28, 129, piso - 28)
    rect(116, piso - 18, 24, 2)
    color(C.gris); love.graphics.circle("line", 128, piso - 28, 4)
    rect(127, piso - 29, 2, 2)
    color(C.blanco, 0.8); rect(128, piso - 24, 1, 14)
    love.graphics.setColor(0.35, 0.28, 0.2); rect(112, piso - 2, 32, 2)
    love.graphics.setColor(0.55, 0.4, 0.25); rect(117, piso - 10, 22, 7)
    love.graphics.setColor(0.35, 0.25, 0.15); rect(117, piso - 10, 22, 1); rect(117, piso - 6, 22, 1)
    color(C.gris); love.graphics.circle("fill", 121, piso - 2, 2); love.graphics.circle("fill", 135, piso - 2, 2)
    local hay = (save.puestos or 0) > 0
    panel(113, piso - 42, 30, 9, hay and C.amarillo or C.oscuro, C.panel)
    texto("BAJAR", 118, piso - 40, 1, hay and C.amarillo or C.gris)
    -- GASOLINERA: techo con franja roja, bomba y manguera
    love.graphics.setColor(0.88, 0.88, 0.93); rect(146, piso - 36, 46, 5)
    color(C.rojo); rect(146, piso - 31, 46, 2)
    color(C.gris); rect(150, piso - 29, 3, 29); rect(185, piso - 29, 3, 29)
    color(C.verde); rect(163, piso - 18, 12, 18)
    love.graphics.setColor(0.15, 0.55, 0.3); rect(173, piso - 18, 2, 18)
    color(C.negro); rect(165, piso - 15, 8, 5)
    color(C.amarillo); rect(166, piso - 14, 6, 3)
    color(C.negro); rect(175, piso - 14, 3, 1); rect(177, piso - 14, 1, 8)
    panel(158, piso - 44, 22, 9, C.rojo, C.blanco)
    texto("GAS", 163, piso - 42, 1, C.rojo)
end
]==]

-- ---------------------------------------------- PAISES: el paisaje de cada pais (atras de los edificios)
local dibujarCielo, dibujarMapaMundi
do
local function setc(r, g, b, a) love.graphics.setColor(r, g, b, a or 1) end
local function poli(...) love.graphics.polygon("fill", ...) end
local function solYNubes(cy, sx, sy, nubes)
    color(C.amarillo, 0.25); love.graphics.circle("fill", sx, cy + sy, 11 + math.sin(tiempo * 2))
    color(C.amarillo); love.graphics.circle("fill", sx, cy + sy, 8)
    setc(1, 1, 0.75); love.graphics.circle("fill", sx - 2, cy + sy - 2, 4)
    if nubes then
        color(C.blanco, 0.92)
        local nx = (tiempo * 4) % 260 - 40
        rect(nx, cy + 14, 22, 5); rect(nx + 5, cy + 11, 12, 4); rect(nx + 3, cy + 18, 16, 2)
        local nx2 = (tiempo * 2.5 + 130) % 260 - 40
        rect(nx2, cy + 26, 18, 4); rect(nx2 + 4, cy + 23, 9, 3)
    end
end
local function copos(cy, n, col)   -- nieve o petalos que caen
    color(col, 0.85)
    for k = 1, n do
        local x = (k * 37 + math.sin(tiempo + k) * 6 + tiempo * 5) % W
        local y = (k * 23 + tiempo * (10 + k % 5 * 3)) % 70
        rect(x, cy + y, 1, 1)
    end
end
local function pino(x, piso, alto, nieve)
    setc(0.35, 0.22, 0.12); rect(x, piso - 4, 2, 4)
    setc(0.1, 0.35, 0.2); poli(x - 5, piso - 4, x + 1, piso - alto, x + 7, piso - 4)
    setc(0.14, 0.42, 0.25); poli(x - 3, piso - alto * 0.55, x + 1, piso - alto - 2, x + 5, piso - alto * 0.55)
    if nieve then color(C.blanco); rect(x - 1, piso - alto - 1, 4, 2); rect(x - 4, piso - 5, 3, 1); rect(x + 4, piso - 5, 3, 1) end
end
local function palmera(x, piso)
    setc(0.55, 0.38, 0.2); for k = 0, 5 do rect(x + math.floor(k / 3), piso - 4 - k * 3, 2, 4) end
    setc(0.2, 0.6, 0.25)
    local tx, ty = x + 2, piso - 21
    poli(tx, ty, tx - 9, ty + 4, tx - 3, ty + 1); poli(tx, ty, tx + 9, ty + 4, tx + 3, ty + 1)
    poli(tx, ty - 1, tx - 7, ty - 5, tx - 1, ty - 3); poli(tx, ty - 1, tx + 7, ty - 5, tx + 1, ty - 3)
    setc(0.45, 0.3, 0.15); rect(tx - 1, ty + 1, 2, 2)
end
local PAISAJE = {}
-- MEXICO: el de siempre (montanas, arbolitos y cerca)
PAISAJE.mexico = function(cy, piso)
    for k = 1, #CIELO do color(CIELO[k]); rect(0, cy + (k - 1) * 12, W, 13) end
    solYNubes(cy, 190, 29, true)
    setc(0.5, 0.62, 0.78); poli(-20, cy + 72, 30, cy + 34, 80, cy + 72)
    poli(70, cy + 72, 135, cy + 28, 200, cy + 72)
    setc(0.9, 0.95, 1); poli(125, cy + 35, 135, cy + 28, 145, cy + 35, 135, cy + 33)
    setc(0.32, 0.55, 0.4); poli(-10, cy + 72, 45, cy + 46, 100, cy + 72)
    setc(0.28, 0.5, 0.37); poli(120, cy + 72, 175, cy + 50, 230, cy + 72)
    -- for _, ax in ipairs({60, 104, 196}) do   (antes; en 60 ahora esta el aeropuerto)
    for _, ax in ipairs({104, 196}) do
        setc(0.4, 0.26, 0.12); rect(ax, piso - 6, 2, 6)
        setc(0.18, 0.5, 0.25); rect(ax - 3, piso - 12, 8, 6); rect(ax - 2, piso - 15, 6, 3)
        setc(0.3, 0.65, 0.32); rect(ax - 2, piso - 12, 3, 2)
    end
    -- cactus
    setc(0.2, 0.55, 0.3); rect(90, piso - 12, 3, 12); rect(87, piso - 9, 2, 5); rect(86, piso - 9, 1, 2); rect(93, piso - 7, 2, 4); rect(95, piso - 9, 1, 3)
    setc(0.35, 0.7, 0.4); rect(90, piso - 12, 1, 12)
end
PAISAJE.egipto = function(cy, piso)
    local cielo = {{0.3, 0.55, 0.95}, {0.42, 0.65, 0.97}, {0.58, 0.75, 0.97}, {0.75, 0.82, 0.92}, {0.92, 0.86, 0.75}, {1, 0.88, 0.65}}
    for k = 1, 6 do color(cielo[k]); rect(0, cy + (k - 1) * 12, W, 13) end
    solYNubes(cy, 30, 20, false)
    -- piramides (la grande y dos chiquitas)
    local function piramide(x1, x2, alto)
        local mx = (x1 + x2) / 2
        setc(0.93, 0.78, 0.48); poli(x1, cy + 72, mx, cy + 72 - alto, mx, cy + 72)
        setc(0.75, 0.56, 0.32); poli(mx, cy + 72, mx, cy + 72 - alto, x2, cy + 72)
        setc(0.8, 0.62, 0.36, 0.6)
        for y = cy + 72 - alto + 6, cy + 70, 6 do
            local t = (cy + 72 - y) / alto
            rect(x1 + (mx - x1) * (1 - t), y, (x2 - x1) * t, 1)
        end
        setc(1, 0.9, 0.4); rect(mx - 1, cy + 72 - alto, 2, 2)   -- la punta dorada
    end
    piramide(60, 160, 46)
    piramide(140, 196, 26)
    piramide(-6, 46, 22)
    -- dunas
    setc(0.95, 0.8, 0.5); poli(-10, cy + 72, 40, cy + 62, 100, cy + 72); poli(150, cy + 72, 190, cy + 64, 230, cy + 72)
    palmera(96, piso)
    palmera(195, piso)
end
PAISAJE.brasil = function(cy, piso)
    local cielo = {{0.2, 0.5, 0.92}, {0.28, 0.58, 0.95}, {0.38, 0.67, 0.98}, {0.5, 0.76, 1}, {0.62, 0.84, 1}, {0.75, 0.9, 1}}
    for k = 1, 6 do color(cielo[k]); rect(0, cy + (k - 1) * 12, W, 13) end
    solYNubes(cy, 170, 22, true)
    -- cerro redondo y cerros de selva
    setc(0.45, 0.5, 0.5); love.graphics.ellipse("fill", 150, cy + 66, 22, 34)
    setc(0.3, 0.5, 0.35); rect(132, cy + 52, 36, 20)
    setc(0.12, 0.45, 0.2); poli(-10, cy + 72, 50, cy + 44, 120, cy + 72)
    setc(0.1, 0.4, 0.18); poli(90, cy + 72, 140, cy + 52, 220, cy + 72)
    -- copas de la selva
    for k = 0, 13 do
        local x = k * 15 + 2
        setc(0.12 + (k % 3) * 0.04, 0.5 + (k % 2) * 0.08, 0.2); love.graphics.circle("fill", x, cy + 64 - (k % 3) * 3, 8)
    end
    palmera(96, piso)
    -- tucan en la palmera
    color(C.negro); rect(103, piso - 26, 4, 3); color(C.naranja); rect(107, piso - 26, 3, 2); color(C.blanco); rect(103, piso - 25, 1, 1)
    palmera(195, piso)
end
PAISAJE.canada = function(cy, piso)
    local cielo = {{0.42, 0.58, 0.85}, {0.5, 0.65, 0.88}, {0.58, 0.72, 0.9}, {0.66, 0.79, 0.93}, {0.75, 0.85, 0.95}, {0.85, 0.92, 0.98}}
    for k = 1, 6 do color(cielo[k]); rect(0, cy + (k - 1) * 12, W, 13) end
    solYNubes(cy, 30, 18, true)
    -- montanas con nieve
    setc(0.45, 0.5, 0.6); poli(40, cy + 72, 100, cy + 26, 160, cy + 72); poli(120, cy + 72, 170, cy + 38, 225, cy + 72)
    color(C.blanco); poli(88, cy + 37, 100, cy + 26, 112, cy + 37, 104, cy + 34, 100, cy + 38, 95, cy + 34)
    poli(162, cy + 45, 170, cy + 38, 178, cy + 45, 170, cy + 43)
    for k = 0, 9 do pino(k * 22 - 6, cy + 72, 14 + (k % 3) * 4, true) end
    -- el arbol de maple con hojas rojas
    setc(0.4, 0.25, 0.12); rect(97, piso - 9, 3, 9)
    color(C.rojo); love.graphics.circle("fill", 98, piso - 15, 7)
    setc(0.95, 0.45, 0.15); love.graphics.circle("fill", 95, piso - 17, 3); love.graphics.circle("fill", 102, piso - 13, 3)
    pino(196, piso, 18, true)
    copos(cy, 22, C.blanco)
end
PAISAJE.japon = function(cy, piso)
    local cielo = {{0.35, 0.5, 0.85}, {0.48, 0.57, 0.88}, {0.65, 0.64, 0.88}, {0.82, 0.7, 0.86}, {0.95, 0.77, 0.82}, {1, 0.85, 0.78}}
    for k = 1, 6 do color(cielo[k]); rect(0, cy + (k - 1) * 12, W, 13) end
    color(C.rojo, 0.85); love.graphics.circle("fill", 40, cy + 24, 9)   -- sol rojo
    -- volcan con nieve
    setc(0.45, 0.45, 0.62); poli(50, cy + 72, 112, cy + 24, 124, cy + 24, 186, cy + 72)
    color(C.blanco); poli(100, cy + 35, 112, cy + 24, 124, cy + 24, 136, cy + 35, 126, cy + 31, 118, cy + 36, 110, cy + 31)
    setc(0.3, 0.55, 0.35); poli(-10, cy + 72, 30, cy + 56, 80, cy + 72); poli(150, cy + 72, 190, cy + 58, 230, cy + 72)
    -- portal rojo
    color(C.rojo); rect(88, piso - 20, 2, 20); rect(104, piso - 20, 2, 20); rect(85, piso - 22, 24, 2); rect(87, piso - 17, 20, 1)
    setc(0.2, 0.1, 0.1); rect(84, piso - 23, 26, 1)
    -- bambu
    for k = 0, 2 do
        local x = 193 + k * 3
        setc(0.4, 0.7, 0.3); rect(x, piso - 30 + k * 4, 2, 30 - k * 4)
        setc(0.25, 0.5, 0.2); for y = piso - 26 + k * 4, piso - 2, 6 do rect(x, y, 2, 1) end
    end
    copos(cy, 14, C.rosa)   -- petalos de cerezo
end
PAISAJE.australia = function(cy, piso)
    local cielo = {{0.18, 0.42, 0.9}, {0.28, 0.52, 0.95}, {0.42, 0.62, 0.95}, {0.62, 0.72, 0.9}, {0.88, 0.74, 0.6}, {1, 0.7, 0.45}}
    for k = 1, 6 do color(cielo[k]); rect(0, cy + (k - 1) * 12, W, 13) end
    solYNubes(cy, 40, 22, false)
    -- la gran roca roja
    setc(0.78, 0.32, 0.15); poli(110, cy + 72, 122, cy + 52, 132, cy + 48, 175, cy + 47, 188, cy + 52, 200, cy + 72)
    setc(0.62, 0.24, 0.1); poli(160, cy + 72, 175, cy + 47, 188, cy + 52, 200, cy + 72)
    setc(0.9, 0.45, 0.2); rect(132, cy + 49, 40, 1)
    setc(0.85, 0.5, 0.25); poli(-10, cy + 72, 40, cy + 60, 90, cy + 72)
    -- eucalipto
    setc(0.85, 0.82, 0.75); rect(196, piso - 14, 2, 14)
    setc(0.4, 0.6, 0.45); love.graphics.circle("fill", 197, piso - 17, 5)
    -- canguro que brinca
    local f = (tiempo * 0.6) % 1
    local kx = 86 + f * 22
    local ky = piso - 9 - math.abs(math.sin(f * math.pi * 3)) * 6
    setc(0.7, 0.4, 0.2); rect(kx, ky + 2, 5, 5); rect(kx + 4, ky, 3, 3); rect(kx + 5, ky - 2, 1, 2); rect(kx - 3, ky + 6, 4, 1)
    rect(kx + 1, ky + 7, 2, 2)
    color(C.negro); rect(kx + 6, ky + 1, 1, 1)
end
PAISAJE.islandia = function(cy, piso)
    local cielo = {{0.03, 0.05, 0.15}, {0.05, 0.08, 0.2}, {0.07, 0.12, 0.26}, {0.1, 0.16, 0.32}, {0.14, 0.22, 0.38}, {0.2, 0.3, 0.45}}
    for k = 1, 6 do color(cielo[k]); rect(0, cy + (k - 1) * 12, W, 13) end
    -- estrellas y aurora
    color(C.blanco, 0.8)
    for k = 1, 20 do rect((k * 53) % W, cy + (k * 29) % 40, 1, 1) end
    for k = 0, 39 do
        local x = k * 5
        local y = cy + 12 + math.sin(k * 0.35 + tiempo * 0.8) * 5
        setc(0.3, 1, 0.55, 0.22 + 0.1 * math.sin(k * 0.5 + tiempo)); rect(x, y, 5, 12)
        setc(0.6, 0.4, 1, 0.12); rect(x, y + 12, 5, 4)
    end
    -- volcanes oscuros con nieve
    setc(0.18, 0.2, 0.26); poli(20, cy + 72, 70, cy + 36, 120, cy + 72); poli(110, cy + 72, 160, cy + 44, 215, cy + 72)
    color(C.blanco); poli(62, cy + 41, 70, cy + 36, 78, cy + 41); poli(153, cy + 48, 160, cy + 44, 167, cy + 48)
    color(C.naranja, 0.7); rect(68, cy + 36, 4, 1)
    -- geiser que sale cada rato
    local g = (tiempo * 0.3) % 1
    local alto = (g < 0.35) and math.sin(g / 0.35 * math.pi) * 34 or 0
    setc(0.3, 0.45, 0.4); rect(92, piso - 2, 14, 2)
    if alto > 1 then
        color(C.blanco, 0.85); rect(97, piso - alto, 4, alto)
        color(C.blanco, 0.5); love.graphics.circle("fill", 99, piso - alto, 5)
    else
        color(C.blanco, 0.4); rect(97 + math.floor(tiempo * 3) % 3, piso - 6, 2, 4)
    end
end
PAISAJE.antartida = function(cy, piso)
    local cielo = {{0.45, 0.6, 0.88}, {0.54, 0.68, 0.9}, {0.62, 0.75, 0.93}, {0.72, 0.82, 0.95}, {0.82, 0.89, 0.98}, {0.92, 0.95, 1}}
    for k = 1, 6 do color(cielo[k]); rect(0, cy + (k - 1) * 12, W, 13) end
    solYNubes(cy, 175, 20, false)
    -- montanas de hielo e icebergs
    setc(0.8, 0.88, 0.98); poli(-10, cy + 72, 40, cy + 30, 90, cy + 72); poli(70, cy + 72, 130, cy + 40, 200, cy + 72)
    setc(0.62, 0.75, 0.92); poli(40, cy + 30, 90, cy + 72, 50, cy + 72); poli(130, cy + 40, 200, cy + 72, 145, cy + 72)
    setc(0.55, 0.75, 0.95); rect(150, cy + 60, 30, 12); setc(0.85, 0.95, 1); rect(150, cy + 60, 30, 2)
    -- pinguinos
    love.graphics.setColor(1, 1, 1, 1)
    local q = (math.floor(tiempo * 2) % 2 == 0) and ARTE.pinguino1 or ARTE.pinguino2
    love.graphics.draw(ARTE.img, q, 88, piso - 8)
    love.graphics.draw(ARTE.img, ARTE.pinguino1, 104, piso - 8, 0, -1, 1)
    love.graphics.draw(ARTE.img, ARTE.pinguino2, 196, piso - 8)
    copos(cy, 26, C.blanco)
end
-- PAISES NUEVOS (pedido de Maximo)
-- PERU: montanas altas con nieve, terrazas verdes y una llama
PAISAJE.peru = function(cy, piso)
    local cielo = {{0.15, 0.4, 0.9}, {0.22, 0.48, 0.93}, {0.32, 0.58, 0.95}, {0.45, 0.68, 0.97}, {0.6, 0.78, 0.98}, {0.75, 0.87, 1}}
    for k = 1, 6 do color(cielo[k]); rect(0, cy + (k - 1) * 12, W, 13) end
    solYNubes(cy, 165, 20, true)
    setc(0.42, 0.45, 0.55); poli(-20, cy + 72, 45, cy + 20, 110, cy + 72); poli(80, cy + 72, 150, cy + 30, 220, cy + 72)
    color(C.blanco); poli(35, cy + 28, 45, cy + 20, 55, cy + 28, 47, cy + 26); poli(140, cy + 37, 150, cy + 30, 160, cy + 37, 152, cy + 35)
    -- terrazas de cultivo (escalones verdes)
    for k = 0, 4 do setc(0.25 + k * 0.03, 0.55 + k * 0.04, 0.28); rect(110 + k * 6, cy + 52 + k * 4, 90 - k * 12, 4) end
    -- llama
    local lx = 92 + math.floor(math.sin(tiempo * 0.5) * 4)
    setc(0.95, 0.92, 0.85); rect(lx, piso - 8, 8, 4); rect(lx + 6, piso - 14, 2, 7); rect(lx + 6, piso - 15, 3, 2)
    rect(lx, piso - 4, 1, 4); rect(lx + 6, piso - 4, 1, 4)
    color(C.negro); rect(lx + 8, piso - 15, 1, 1)
    color(C.rojo); rect(lx + 2, piso - 9, 4, 1)
end
-- CHINA: cerros redondos con neblina, pagoda roja y farolitos
PAISAJE.china = function(cy, piso)
    local cielo = {{0.4, 0.55, 0.85}, {0.5, 0.62, 0.86}, {0.62, 0.7, 0.86}, {0.75, 0.78, 0.86}, {0.88, 0.85, 0.84}, {0.97, 0.9, 0.82}}
    for k = 1, 6 do color(cielo[k]); rect(0, cy + (k - 1) * 12, W, 13) end
    solYNubes(cy, 30, 22, true)
    for k = 0, 6 do
        local x = k * 32 + 8
        setc(0.35 + (k % 2) * 0.06, 0.5 + (k % 3) * 0.04, 0.45); love.graphics.ellipse("fill", x, cy + 70, 13, 30 - (k % 3) * 6)
    end
    color(C.blanco, 0.35); rect(0, cy + 56, W, 6)   -- neblina
    -- pagoda de 3 techos
    local px = 92
    for k = 0, 2 do
        local y = piso - 8 - k * 8
        setc(0.85, 0.2, 0.15); rect(px + 2 + k, y, 14 - k * 2, 8)
        setc(0.25, 0.15, 0.12); poli(px - 2 + k, y, px + 9, y - 4, px + 20 - k, y)
    end
    color(C.amarillo); rect(px + 8, piso - 36, 2, 4)
    -- farolitos que se mueven
    for k = 0, 1 do
        local fx = 186 + k * 8
        local fy = piso - 16 + math.floor(math.sin(tiempo * 2 + k) + 0.5)
        setc(0.3, 0.2, 0.15); rect(fx + 1, piso - 20, 1, fy - piso + 20)
        color(C.rojo); rect(fx, fy, 4, 5); color(C.amarillo); rect(fx + 1, fy + 2, 2, 1)
    end
end
-- SUDAFRICA: sabana, montana plana, arbol de copa ancha y jirafa
PAISAJE.sudafrica = function(cy, piso)
    local cielo = {{0.2, 0.45, 0.9}, {0.3, 0.55, 0.92}, {0.45, 0.65, 0.92}, {0.68, 0.74, 0.85}, {0.92, 0.78, 0.6}, {1, 0.75, 0.45}}
    for k = 1, 6 do color(cielo[k]); rect(0, cy + (k - 1) * 12, W, 13) end
    solYNubes(cy, 45, 24, false)
    -- montana plana
    setc(0.5, 0.45, 0.5); poli(110, cy + 72, 125, cy + 40, 185, cy + 40, 205, cy + 72)
    setc(0.62, 0.56, 0.58); rect(125, cy + 40, 60, 2)
    setc(0.78, 0.65, 0.32); poli(-10, cy + 72, 50, cy + 60, 120, cy + 72)
    -- arbol de copa ancha
    setc(0.35, 0.25, 0.15); rect(195, piso - 14, 2, 14)
    setc(0.3, 0.45, 0.2); rect(186, piso - 18, 20, 4)
    -- jirafa
    local jx = 90
    setc(0.95, 0.75, 0.3); rect(jx, piso - 10, 9, 5); rect(jx + 7, piso - 22, 2, 12); rect(jx + 7, piso - 24, 4, 3)
    rect(jx, piso - 5, 1, 5); rect(jx + 8, piso - 5, 1, 5)
    setc(0.6, 0.38, 0.15); rect(jx + 2, piso - 9, 2, 2); rect(jx + 5, piso - 8, 2, 2); rect(jx + 7, piso - 18, 1, 2)
    color(C.negro); rect(jx + 10, piso - 23, 1, 1)
end
-- RUSIA: bosque de pinos con nieve, torres de cupula y nieve que cae
PAISAJE.rusia = function(cy, piso)
    local cielo = {{0.35, 0.45, 0.7}, {0.45, 0.53, 0.75}, {0.55, 0.62, 0.8}, {0.65, 0.71, 0.85}, {0.76, 0.8, 0.9}, {0.86, 0.89, 0.95}}
    for k = 1, 6 do color(cielo[k]); rect(0, cy + (k - 1) * 12, W, 13) end
    solYNubes(cy, 175, 16, true)
    setc(0.6, 0.65, 0.75); poli(-10, cy + 72, 60, cy + 44, 130, cy + 72)
    for k = 0, 9 do pino(k * 21 - 4, cy + 72, 13 + (k % 3) * 4, true) end
    -- torres con cupulas de colores
    local cols = {C.rojo, C.verde, C.azul or {0.3, 0.5, 1}}
    for k = 0, 2 do
        local tx = 86 + k * 9
        local alto = 14 + (k == 1 and 6 or 0)
        setc(0.92, 0.9, 0.85); rect(tx, piso - alto, 6, alto)
        color(cols[k + 1]); love.graphics.circle("fill", tx + 3, piso - alto - 2, 4)
        color(C.amarillo); rect(tx + 3, piso - alto - 9, 1, 4)
    end
    pino(196, piso, 18, true)
    copos(cy, 26, C.blanco)
end

-- MAXILANDIA (PAIS SECRETO): atardecer dorado, mar, volcan y la estatua dorada de MAXI
PAISAJE.secreto = function(cy, piso)
    local cielo = {{0.45, 0.2, 0.5}, {0.7, 0.3, 0.45}, {0.9, 0.45, 0.35}, {1, 0.6, 0.3}, {1, 0.75, 0.35}, {1, 0.85, 0.5}}
    for k = 1, 6 do color(cielo[k]); rect(0, cy + (k - 1) * 12, W, 13) end
    solYNubes(cy, 40, 30, false)
    setc(0.15, 0.4, 0.65); rect(0, cy + 60, W, 14)                       -- el mar
    setc(0.4, 0.2, 0.15); poli(120, cy + 74, 158, cy + 38, 196, cy + 74)  -- volcan
    setc(1, 0.45, 0.1); rect(155, cy + 38, 6, 3)
    -- palmeras
    for _, px in ipairs({6, 70}) do
        setc(0.45, 0.3, 0.15); rect(px + 3, piso - 22, 2, 22)
        setc(0.2, 0.6, 0.25); poli(px - 5, piso - 18, px + 4, piso - 24, px + 13, piso - 18)
    end
    -- estatua dorada de MAXI (un robot) en una base
    local sx = 92
    setc(0.5, 0.45, 0.4); rect(sx - 2, piso - 6, 14, 6)
    color(C.amarillo); rect(sx, piso - 20, 10, 14); rect(sx + 2, piso - 26, 6, 6)
    setc(0.8, 0.6, 0.1); rect(sx + 3, piso - 24, 1, 1); rect(sx + 6, piso - 24, 1, 1)
    color(C.blanco, 0.6 + 0.4 * math.sin(tiempo * 3)); rect(sx + 4, piso - 29, 2, 2)
end

-- CUEVA CORAZON: cielo rosa con corazones flotando
PAISAJE.cueva = function(cy, piso)
    local cielo = {{0.95, 0.55, 0.7}, {0.97, 0.62, 0.75}, {1, 0.7, 0.8}, {1, 0.77, 0.85}, {1, 0.84, 0.9}, {1, 0.9, 0.94}}
    for k = 1, 6 do color(cielo[k]); rect(0, cy + (k - 1) * 12, W, 13) end
    for k = 0, 6 do   -- corazones que suben
        local hx = (k * 31 + 10) % W
        local hy = cy + 70 - ((tiempo * 8 + k * 13) % 70)
        color((k % 2 == 0) and C.rojo or {1, 0.45, 0.65}, 0.85)
        love.graphics.circle("fill", hx - 2, hy, 2.5); love.graphics.circle("fill", hx + 2, hy, 2.5)
        poli(hx - 4.5, hy + 1, hx + 4.5, hy + 1, hx, hy + 6)
    end
    setc(0.85, 0.4, 0.55); poli(60, cy + 74, 100, cy + 34, 140, cy + 74)   -- la montana de la cueva
    setc(0.3, 0.05, 0.12); love.graphics.circle("fill", 100, piso - 4, 9)
end
-- MINA DIFICIL: cielo rojo oscuro con rayos, volcanes y calaveras de piedra
PAISAJE.dificil = function(cy, piso)
    local cielo = {{0.08, 0.02, 0.05}, {0.15, 0.03, 0.06}, {0.25, 0.05, 0.07}, {0.35, 0.08, 0.06}, {0.45, 0.12, 0.06}, {0.55, 0.18, 0.08}}
    for k = 1, 6 do color(cielo[k]); rect(0, cy + (k - 1) * 12, W, 13) end
    if math.floor(tiempo * 2) % 7 == 0 then   -- un rayo de vez en cuando
        color(C.blanco, 0.8); local x = 30 + (math.floor(tiempo) * 37) % 140
        for k = 0, 5 do rect(x + ((k % 2 == 0) and 0 or 3), cy + k * 6, 2, 6) end
    end
    setc(0.2, 0.08, 0.08); poli(-10, cy + 74, 40, cy + 30, 90, cy + 74); poli(110, cy + 74, 165, cy + 24, 215, cy + 74)
    setc(1, 0.35, 0.05); rect(37, cy + 30, 6, 3); rect(162, cy + 24, 6, 3)
    for _, sx in ipairs({80, 100}) do   -- calaveras de piedra
        setc(0.75, 0.72, 0.65); rect(sx, piso - 10, 9, 8); rect(sx + 2, piso - 2, 5, 2)
        setc(0.1, 0.02, 0.02); rect(sx + 2, piso - 8, 2, 2); rect(sx + 5, piso - 8, 2, 2)
    end
end

-- EL ESPACIO: cielo negro con estrellas a lo ancho de la mina, el sol chiquito y cerros del color del planeta
PAISAJE.espacio = function(cy, piso)
    local P = PAISES[MUNDO.pais]
    local ancho = COLS * T
    for k = 1, 6 do setc(0.02 + k * 0.012, 0.01 + k * 0.008, 0.06 + k * 0.025); rect(0, cy + (k - 1) * 12, ancho, 13) end
    for k = 1, 70 do
        color(C.blanco, 0.35 + 0.35 * math.sin(tiempo * 2 + k)); rect((k * 67) % ancho, cy + (k * 29) % 62, 1, 1)
    end
    if P.agujero or P.espacio >= 9 then
        -- en el centro de la galaxia se ve el AGUJERO NEGRO
        for a = 1, 3 do color({0.9, 0.5, 1}, 0.15 * a); love.graphics.circle("line", 230, cy + 30, 10 + a * 4 + math.sin(tiempo * 2 + a)) end
        setc(0, 0, 0); love.graphics.circle("fill", 230, cy + 30, 10)
    else
        local rs = math.max(2, 9 - P.espacio)
        color(C.amarillo, 0.3); love.graphics.circle("fill", 30, cy + 20, rs + 3)
        color(C.amarillo); love.graphics.circle("fill", 30, cy + 20, rs)
        if P.espacio == 1 then   -- desde la luna se ve la Tierra
            setc(0.2, 0.45, 0.95); love.graphics.circle("fill", 150, cy + 26, 12)
            setc(0.25, 0.6, 0.3); rect(144, cy + 20, 6, 5); rect(152, cy + 28, 5, 6)
        else
            color(P.zonas[1].acento, 0.8); love.graphics.circle("fill", 160, cy + 24, 5)
        end
    end
    color(P.zonas[1].roca); poli(-10, cy + 72, 40, cy + 50, 90, cy + 72); poli(120, cy + 72, 190, cy + 44, 260, cy + 72)
    poli(240, cy + 72, 300, cy + 52, 360, cy + 72); poli(330, cy + 72, 380, cy + 56, 420, cy + 72)
    color(P.zonas[1].hueco, 0.6); love.graphics.ellipse("fill", 300, piso - 2, 10, 2)
end

-- MUNDO PERDIDO: ISLA DE HONGOS (hongos gigantes), CIUDAD ROBOT (edificios rotos y engranes),
-- FOSA DEL OCEANO (el mar con olas) y VOLCAN GIGANTE (el volcan echando humo y lava)
PAISAJE.hongos = function(cy, piso)
    local cielo = {{0.35, 0.3, 0.6}, {0.45, 0.38, 0.68}, {0.6, 0.45, 0.72}, {0.75, 0.55, 0.72}, {0.88, 0.65, 0.7}, {0.95, 0.78, 0.7}}
    for k = 1, 6 do color(cielo[k]); rect(0, cy + (k - 1) * 12, W, 13) end
    solYNubes(cy, 30, 22, true)
    setc(0.45, 0.32, 0.55); poli(-10, cy + 72, 50, cy + 40, 110, cy + 72); poli(100, cy + 72, 160, cy + 36, 230, cy + 72)
    -- hongos gigantes (tallo y sombrero con puntitos)
    for _, h in ipairs({{92, 26, 1}, {104, 16, 2}, {196, 30, 1}, {6, 22, 2}}) do
        local x, alto, t = h[1], h[2], h[3]
        setc(0.95, 0.9, 0.8); rect(x - 1, piso - alto, 4, alto)
        if t == 1 then setc(0.92, 0.2, 0.3) else setc(0.3, 0.55, 0.95) end
        poli(x - 9, piso - alto + 1, x + 1, piso - alto - 9, x + 11, piso - alto + 1)
        setc(1, 1, 1); rect(x - 3, piso - alto - 3, 2, 2); rect(x + 4, piso - alto - 5, 2, 2); rect(x + 6, piso - alto - 1, 1, 1)
    end
    copos(cy, 14, {1, 0.75, 0.85})   -- esporas que flotan
end
PAISAJE.robots = function(cy, piso)
    local cielo = {{0.3, 0.32, 0.38}, {0.38, 0.4, 0.46}, {0.48, 0.48, 0.52}, {0.6, 0.56, 0.55}, {0.75, 0.62, 0.5}, {0.88, 0.7, 0.45}}
    for k = 1, 6 do color(cielo[k]); rect(0, cy + (k - 1) * 12, W, 13) end
    solYNubes(cy, 172, 24, false)
    -- edificios rotos al fondo
    for k, b in ipairs({{0, 30}, {22, 44}, {48, 26}, {78, 50}, {116, 34}, {140, 46}, {170, 28}}) do
        setc(0.22, 0.24, 0.3); rect(b[1], cy + 72 - b[2], 20, b[2])
        local on = math.floor(tiempo * 2 + k) % 3 == 0
        for v = 0, math.floor(b[2] / 9) - 1 do
            if on and v % 2 == 0 then setc(1, 0.85, 0.3) else setc(0.12, 0.13, 0.18) end
            rect(b[1] + 4, cy + 72 - b[2] + 4 + v * 9, 3, 3); rect(b[1] + 12, cy + 72 - b[2] + 4 + v * 9, 3, 3)
        end
    end
    -- un engrane gigante que gira
    local a = tiempo * 0.8
    setc(0.55, 0.55, 0.6)
    for k = 0, 7 do
        local an = a + k * math.pi / 4
        rect(98 + math.cos(an) * 9 - 1, piso - 12 + math.sin(an) * 9 - 1, 3, 3)
    end
    love.graphics.circle("fill", 98, piso - 12, 8, 10)
    setc(0.3, 0.3, 0.35); love.graphics.circle("fill", 98, piso - 12, 3, 8)
    -- robotito oxidado
    setc(0.6, 0.4, 0.25); rect(193, piso - 8, 6, 6); setc(1, 0.3, 0.2); rect(195, piso - 6, 1, 1)
end
PAISAJE.fosa = function(cy, piso)
    local cielo = {{0.25, 0.55, 0.95}, {0.35, 0.65, 0.97}, {0.48, 0.75, 0.98}, {0.6, 0.83, 0.98}, {0.75, 0.9, 1}, {0.85, 0.95, 1}}
    for k = 1, 6 do color(cielo[k]); rect(0, cy + (k - 1) * 12, W, 13) end
    solYNubes(cy, 160, 20, true)
    -- el mar con olas
    setc(0.1, 0.4, 0.75); rect(0, cy + 50, W, 22)
    setc(0.2, 0.55, 0.9)
    for x = 0, W, 10 do rect(x + math.floor(math.sin(tiempo * 2 + x) * 2), cy + 50, 6, 2) end
    -- un barco a lo lejos
    local bx = (tiempo * 3) % 240 - 20
    setc(0.45, 0.28, 0.15); poli(bx, cy + 46, bx + 16, cy + 46, bx + 13, cy + 50, bx + 3, cy + 50)
    setc(1, 1, 1); poli(bx + 8, cy + 34, bx + 8, cy + 45, bx + 15, cy + 45)
    palmera(92, piso); palmera(196, piso)
end
PAISAJE.volcan = function(cy, piso)
    local cielo = {{0.18, 0.08, 0.1}, {0.3, 0.12, 0.12}, {0.45, 0.18, 0.12}, {0.6, 0.25, 0.12}, {0.75, 0.35, 0.15}, {0.88, 0.45, 0.18}}
    for k = 1, 6 do color(cielo[k]); rect(0, cy + (k - 1) * 12, W, 13) end
    -- el volcan gigante con lava
    setc(0.22, 0.15, 0.15); poli(20, cy + 72, 90, cy + 22, 110, cy + 22, 180, cy + 72)
    setc(1, 0.45, 0.1); poli(90, cy + 22, 110, cy + 22, 104, cy + 40, 98, cy + 30)
    setc(1, 0.8, 0.2); rect(98, cy + 22, 4, 2)
    -- humo que sube
    for k = 1, 4 do
        local t = (tiempo * 0.4 + k / 4) % 1
        setc(0.35, 0.3, 0.3, 0.7 * (1 - t)); love.graphics.circle("fill", 100 + math.sin(t * 6 + k) * 6, cy + 20 - t * 22, 3 + t * 6, 8)
    end
    -- piedras que brillan
    setc(1, 0.5, 0.1, 0.5 + 0.3 * math.sin(tiempo * 3)); rect(92, piso - 3, 3, 3); rect(196, piso - 2, 2, 2)
    setc(0.25, 0.18, 0.18); rect(102, piso - 5, 6, 5)
end
-- los edificios son iguales en todos los paises: TIENDA, AEROPUERTO, BAJAR y GAS
function dibujarCielo()
    local cy = -camY
    if cy + SUP * T < 0 then return end
    local piso = cy + (SUP - 1) * T
    -- PAISAJE[PAISES[MUNDO.pais].id](cy, piso)   (antes; si un pais no tiene su paisaje, sale el de MEXICO)
    local paisaje = PAISAJE[PAISES[MUNDO.pais].id] or PAISAJE.mexico
    paisaje(cy, piso)
    -- avioncito que pasa cada rato
    local av = (tiempo % 16) / 16
    if av < 0.45 and not PAISES[MUNDO.pais].espacio then love.graphics.setColor(1, 1, 1, 1); love.graphics.draw(ARTE.img, ARTE.avion, -10 + av / 0.45 * 220, cy + 6 + math.sin(tiempo) * 2) end
    -- TIENDA: casa con toldo de rayas
    setc(0.78, 0.34, 0.27); rect(10, piso - 28, 44, 28)
    setc(0.62, 0.24, 0.2); rect(10, piso - 28, 2, 28); rect(52, piso - 28, 2, 28)
    setc(0.35, 0.22, 0.2); rect(8, piso - 32, 48, 4)
    for k = 0, 11 do
        if k % 2 == 0 then color(C.rojo) else color(C.blanco) end
        rect(8 + k * 4, piso - 28, 4, 5)
        rect(8 + k * 4 + 1, piso - 23, 2, 1)
    end
    setc(0.4, 0.75, 1); rect(14, piso - 19, 9, 8); rect(41, piso - 19, 9, 8)
    setc(0.85, 0.95, 1); rect(15, piso - 18, 3, 1); rect(42, piso - 18, 3, 1)
    color(MIN[4].col); rect(16, piso - 13, 2, 2); color(MIN[7].col); rect(45, piso - 13, 2, 2)
    setc(0.45, 0.25, 0.15); rect(27, piso - 17, 10, 17)
    color(C.amarillo); rect(34, piso - 9, 1, 2)
    panel(12, piso - 42, 40, 10, C.amarillo, C.panel)
    texto("TIENDA", 21, piso - 40, 1, C.amarillo)
    -- AEROPUERTO: terminal con torre de control
    setc(0.45, 0.5, 0.6); rect(57, piso - 16, 26, 2)
    setc(0.72, 0.76, 0.86); rect(58, piso - 14, 24, 14)
    setc(0.4, 0.75, 1); rect(60, piso - 11, 20, 3)
    setc(0.85, 0.95, 1); rect(61, piso - 11, 4, 1)
    setc(0.3, 0.35, 0.45); rect(67, piso - 7, 6, 7)
    setc(0.6, 0.62, 0.7); rect(77, piso - 25, 3, 9)
    setc(0.25, 0.28, 0.35); rect(74, piso - 31, 9, 1)
    setc(0.4, 0.75, 1); rect(75, piso - 30, 7, 5)
    if math.floor(tiempo * 2) % 2 == 0 then color(C.rojo) else setc(0.4, 0.1, 0.1) end
    rect(78, piso - 33, 1, 2)
    local abierto = MUNDO.desbloqueado(2)
    panel(57, piso - 44, 27, 9, abierto and C.cian or C.oscuro, C.panel)
    texto("VIAJAR", 59, piso - 42, 1, abierto and C.cian or C.gris)
    -- VAGONETA de bajada: torre de mina con rueda
    setc(0.5, 0.35, 0.2)
    poli(112, piso, 114, piso, 127, piso - 28, 125, piso - 28)
    poli(142, piso, 144, piso, 131, piso - 28, 129, piso - 28)
    rect(116, piso - 18, 24, 2)
    color(C.gris); love.graphics.circle("line", 128, piso - 28, 4)
    rect(127, piso - 29, 2, 2)
    color(C.blanco, 0.8); rect(128, piso - 24, 1, 14)
    setc(0.35, 0.28, 0.2); rect(112, piso - 2, 32, 2)
    setc(0.55, 0.4, 0.25); rect(117, piso - 10, 22, 7)
    setc(0.35, 0.25, 0.15); rect(117, piso - 10, 22, 1); rect(117, piso - 6, 22, 1)
    color(C.gris); love.graphics.circle("fill", 121, piso - 2, 2); love.graphics.circle("fill", 135, piso - 2, 2)
    local hay = (save.puestos or 0) > 0
    panel(113, piso - 42, 30, 9, hay and C.amarillo or C.oscuro, C.panel)
    texto("BAJAR", 118, piso - 40, 1, hay and C.amarillo or C.gris)
    -- GASOLINERA: techo con franja roja, bomba y manguera
    setc(0.88, 0.88, 0.93); rect(146, piso - 36, 46, 5)
    color(C.rojo); rect(146, piso - 31, 46, 2)
    color(C.gris); rect(150, piso - 29, 3, 29); rect(185, piso - 29, 3, 29)
    color(C.verde); rect(163, piso - 18, 12, 18)
    setc(0.15, 0.55, 0.3); rect(173, piso - 18, 2, 18)
    color(C.negro); rect(165, piso - 15, 8, 5)
    color(C.amarillo); rect(166, piso - 14, 6, 3)
    color(C.negro); rect(175, piso - 14, 3, 1); rect(177, piso - 14, 1, 8)
    panel(158, piso - 44, 22, 9, C.rojo, C.blanco)
    texto("GAS", 163, piso - 42, 1, C.rojo)
end
MUNDO.setc = setc
end

-- ---------------------------------------------- puestos avanzados: cuarto de mina con luz
local function dibujarPuestos()
    for i = 1, #PUESTOS do
        local piso = (filaPuesto(i) - 1) * T - camY
        if piso > -40 and piso < H + 40 then
            local techo = piso - 32
            -- pared de tablas
            love.graphics.setColor(0.3, 0.2, 0.12); rect(8, techo, 184, 32)
            love.graphics.setColor(0.24, 0.15, 0.09)
            for x = 8, 190, 7 do rect(x, techo, 1, 32) end
            love.graphics.setColor(0.36, 0.25, 0.15)
            for x = 11, 190, 14 do rect(x, techo + 9, 2, 1); rect(x + 7, techo + 21, 2, 1) end
            -- vigas de madera
            love.graphics.setColor(0.55, 0.38, 0.2); rect(8, techo, 184, 3)
            love.graphics.setColor(0.4, 0.27, 0.13); rect(8, techo + 3, 184, 1)
            for _, vx in ipairs({8, 62, 134, 189}) do
                love.graphics.setColor(0.55, 0.38, 0.2); rect(vx, techo, 3, 32)
                love.graphics.setColor(0.4, 0.27, 0.13); rect(vx + 2, techo, 1, 32)
            end
            -- lamparas colgadas con luz calientita
            for _, lx in ipairs({58, 140}) do
                color(C.amarillo, 0.1 + 0.03 * math.sin(tiempo * 3 + lx)); love.graphics.circle("fill", lx, techo + 10, 16)
                color(C.amarillo, 0.12); love.graphics.circle("fill", lx, techo + 10, 8)
                color(C.gris); rect(lx, techo + 4, 1, 4)
                color(C.amarillo); rect(lx - 1, techo + 8, 3, 3)
                love.graphics.setColor(1, 1, 0.8); rect(lx, techo + 9, 1, 1)
            end
            -- tiendita con toldo azul
            love.graphics.setColor(0.5, 0.34, 0.22); rect(14, piso - 14, 36, 14)
            love.graphics.setColor(0.38, 0.25, 0.15); rect(14, piso - 14, 36, 2)
            for k = 0, 9 do
                if k % 2 == 0 then color(C.azul) else color(C.blanco) end
                rect(12 + k * 4, piso - 21, 4, 4)
            end
            color(MIN[5].col); rect(20, piso - 10, 2, 2); color(MIN[6].col); rect(26, piso - 10, 2, 2); color(MIN[4].col); rect(32, piso - 10, 2, 2)
            texto("TIENDA", 21, piso - 28, 1, C.amarillo)
            -- gasolinera cara
            color(C.rojo); rect(160, piso - 16, 12, 16)
            love.graphics.setColor(0.6, 0.1, 0.1); rect(170, piso - 16, 2, 16)
            color(C.negro); rect(162, piso - 13, 8, 4)
            color(C.amarillo); rect(163, piso - 12, 6, 2)
            texto("GAS $$$", 152, piso - 26, 1, C.naranja)
            -- vagoneta con cable al techo
            love.graphics.setColor(0.35, 0.28, 0.2); rect(84, piso - 2, 32, 2)
            for k = 0, 3 do love.graphics.setColor(0.25, 0.18, 0.1); rect(86 + k * 8, piso - 1, 3, 1) end
            love.graphics.setColor(0.55, 0.4, 0.25); rect(90, piso - 10, 20, 7)
            love.graphics.setColor(0.35, 0.25, 0.15); rect(90, piso - 10, 20, 1); rect(90, piso - 6, 20, 1)
            color(C.gris); love.graphics.circle("fill", 94, piso - 2, 2); love.graphics.circle("fill", 106, piso - 2, 2)
            color(C.blanco, 0.8); rect(99, techo + 4, 1, piso - 10 - techo - 4)
            texto("^ ARRIBA", 85, piso - 18, 1, C.amarillo)
            panel(78, techo + 4, 45, 9, C.cian, C.panel)
            texto("PUESTO " .. i, 84, techo + 6, 1, C.cian)
        end
    end
end

-- ---------------------------------------------- la mina: el dibujo de los cuadros se guarda
-- y solo se rehace cuando la camara pasa a otra fila o cuando cambia el mapa
DIBUJO.fila = -1
DIBUJO.bx, DIBUJO.by, DIBUJO.bm, DIBUJO.nb = {}, {}, {}, 0       -- minerales a la vista (brillitos)
DIBUJO.lx, DIBUJO.ly, DIBUJO.lt, DIBUJO.nl = {}, {}, {}, 0       -- lava y corazon a la vista
DIBUJO.rehechos = 0
DIBUJO.vx, DIBUJO.vy, DIBUJO.nv = {}, {}, 0       -- PAISES: respiraderos de vapor a la vista
local function rehacerLote(r1)
    local D, B = DIBUJO, QUAD.borde
    local VAC, V4D = MUNDO.VACIO, MUNDO.V4.D   -- (4.0) la ESCALERA y la ANTORCHA se ven como hueco (con su dibujo encima)
    V4D.n = 0
    lote:clear()
    D.fila, D.sucio, D.nb, D.nl = r1, false, 0, 0
    D.nv = 0
    D.rehechos = D.rehechos + 1
    local r2 = math.min(PROF, r1 + math.ceil(H / T) + 1)
    for r = r1, r2 do
        local z = zonaDe(math.max(0, r - SUP))
        local y = (r - 1) * T
        local fila, arriba, abajo = mapa[r], mapa[r - 1], mapa[r + 1]
        for c = 1, COLS do
            local ch = fila[c]
            local x = (c - 1) * T
            -- local v = (c * 7 + r * 13) % 3 + 1   (antes: se veian diagonales que se repetian)
            -- (texturas) cada cuadro escoge su dibujo con una semilla fija (no parpadea) y a veces lleva calcomania
            local hv = (c * 92821 + r * 68917 + (c * r) % 13 * 7919) % 997
            local v = hv % 3 + 1
            local deco = MUNDO.TEX and MUNDO.TEX.DECO[ch] and MUNDO.TEX.DECO[ch][math.floor(hv / 3) % 31]
            --[[ (antes, sin la ESCALERA ni la ANTORCHA de la 4.0)
            if ch == "." then
                if r > SUP then
                    lote:add(QUAD.hueco[z][v], x, y)
                    if deco then lote:add(deco, x, y) end   -- (texturas)
                    if arriba and arriba[c] ~= "." and r - 1 >= SUP then lote:add(B.techo, x, y) end
                    if c > 1 and fila[c - 1] ~= "." then lote:add(B.izq, x, y) end
                    if c < COLS and fila[c + 1] ~= "." then lote:add(B.der, x, y) end
                end
            else
                local q = QUAD[ch]
                if q then lote:add(q[z][v], x, y) end
                if deco and r > SUP then lote:add(deco, x, y) end   -- (texturas)
                if r > SUP and arriba and arriba[c] == "." then lote:add(B.luz, x, y) end
                if abajo and abajo[c] == "." then lote:add(B.abajo, x, y) end
            ]]
            if VAC[ch] then   -- (4.0)
                if r > SUP then
                    lote:add(QUAD.hueco[z][v], x, y)
                    if deco then lote:add(deco, x, y) end   -- (texturas)
                    if arriba and not VAC[arriba[c]] and r - 1 >= SUP then lote:add(B.techo, x, y) end
                    if c > 1 and not VAC[fila[c - 1]] then lote:add(B.izq, x, y) end
                    if c < COLS and not VAC[fila[c + 1]] then lote:add(B.der, x, y) end
                    if ch ~= "." then   -- (4.0) la ESCALERA o la ANTORCHA encima del hueco
                        lote:add(QUAD[ch][z][v], x, y)
                        if ch == "T" then V4D.n = V4D.n + 1; V4D.x[V4D.n], V4D.y[V4D.n], V4D.ch[V4D.n] = x, y, ch end
                    end
                end
            else
                local q = QUAD[ch]
                if q then lote:add(q[z][v], x, y) end
                if deco and r > SUP then lote:add(deco, x, y) end   -- (texturas)
                if r > SUP and arriba and VAC[arriba[c]] then lote:add(B.luz, x, y) end   -- (4.0) (antes: arriba[c] == ".")
                if abajo and VAC[abajo[c]] then lote:add(B.abajo, x, y) end                -- (4.0) (antes: abajo[c] == ".")
                if ch == "E" or ch == "Z" then V4D.n = V4D.n + 1; V4D.x[V4D.n], V4D.y[V4D.n], V4D.ch[V4D.n] = x, y, ch end   -- (4.0) brillan
                if ch == "m" and (not arriba or arriba[c] ~= "m") then lote:add(B.peligro, x, y) end
                local cu = CUADRO[ch]
                if cu and cu.mineral then
                    D.nb = D.nb + 1; D.bx[D.nb], D.by[D.nb], D.bm[D.nb] = x, y, cu.mineral
                elseif ch == "~" or ch == "n" then
                    D.nl = D.nl + 1; D.lx[D.nl], D.ly[D.nl], D.lt[D.nl] = x, y, ch
                elseif ch == "v" then
                    D.nv = D.nv + 1; D.vx[D.nv], D.vy[D.nv] = x, y
                end
            end
        end
    end
end

local function dibujarMina()
    local r1 = math.max(1, math.floor(camY / T) + 1)
    if DIBUJO.sucio or r1 ~= DIBUJO.fila then rehacerLote(r1) end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(lote, 0, -camY)
    local D = DIBUJO
    -- pasto arriba de la tierra
    local ys = (SUP - 1) * T - camY
    if ys > -4 and ys < H then
        local fila = mapa[SUP]
        local pa = PAISES[MUNDO.pais].pasto   -- PAISES: pasto, arena o nieve (antes siempre verde)
        for c = 1, COLS do
            local ch = fila[c]
            if ch ~= "." and ch ~= "m" then
                color(pa[1]); rect((c - 1) * T, ys, T, 2)
                color(pa[2]); rect((c - 1) * T + (c % 3) + 1, ys - 1, 1, 1); rect((c - 1) * T + (c % 4) + 3, ys - 2, 1, 2)
                color(pa[3]); rect((c - 1) * T, ys + 2, T, 1)
            end
        end
    end
    -- lava que brilla y el corazon
    for k = 1, D.nl do
        local x, y = D.lx[k], D.ly[k] - camY
        if D.lt[k] == "~" then
            color(C.amarillo, 0.12 + 0.12 * math.sin(tiempo * 4 + x * 0.3 + y * 0.2)); rect(x, y, T, T)
        else
            color(ARCOIRIS[math.floor(tiempo * 6) % 6 + 1], 0.35)
            love.graphics.circle("fill", x + 4, y + 4, 10 + math.sin(tiempo * 3) * 2)
        end
    end
    -- PAISES: vapor de los respiraderos (ISLANDIA)
    for k = 1, D.nv do
        local x, y = D.vx[k], D.vy[k]
        local f = MUNDO.faseVapor(x, y)
        if f < 0.3 then
            local alto = MUNDO.altoVapor(x / T + 1, y / T + 1) * T
            if alto > 0 then
                local yy = y - camY
                color(C.blanco, 0.55); rect(x + 2, yy - alto, 4, alto)
                color(C.blanco, 0.3)
                for p = 0, 3 do
                    local py = yy - ((tiempo * 30 + p * alto / 4) % alto)
                    rect(x + 1 + math.floor(math.sin(tiempo * 6 + p) * 1.5), py - 2, 6, 3)
                end
            end
        elseif f > 0.88 then   -- aviso: unas burbujitas antes de soplar
            color(C.blanco, 0.5); rect(x + 3 + math.floor(tiempo * 8) % 2, y - camY - 3, 2, 2)
        end
    end
    -- brillitos de los minerales (las gemas caras brillan mas seguido)
    for k = 1, D.nb do
        local periodo = 2.6 - D.bm[k] * 0.2
        local fase = (tiempo + D.bx[k] * 0.137 + D.by[k] * 0.071) % periodo
        if fase < 0.36 then
            local a = 1 - math.abs(fase - 0.18) / 0.18
            local sx = D.bx[k] + 2 + (D.by[k] / 8) % 4
            local sy = D.by[k] + 2 + (D.bx[k] / 8) % 3 - camY
            color(C.blanco, a)
            rect(sx, sy - 1, 1, 3); rect(sx - 1, sy, 3, 1)
        end
    end
end

-- enemigos (los de fuera de la pantalla no se dibujan)
local function dibujarBichos()
    -- for _, b in ipairs(bichos) do   (antes: todos los bichos de la mina)
    local CB = MUNDO.CERCA                       -- (3.0) OPTIMIZACION: solo los de cerca
    local lista, nl = CB, CB.n
    if CB.lista ~= bichos then lista, nl = bichos, #bichos end
    for ib = 1, nl do
        local b = lista[ib]
        local y = b.y - camY
        if y > -10 and y < H + 10 and not b.muerto then
            local bx = math.floor(b.x + 0.5)
            y = math.floor(y + 0.5)
            -- local spr = ARTE[b.tipo .. "1"]   (antes: armaba el nombre en cada cuadro)
            local spr = MUNDO.sprBicho(b.tipo, 1)   -- (3.0)
            if spr and ARTE.enemigos[b.tipo] then
                -- PAISES: enemigos nuevos con sprite (2 cuadros, se voltean hacia donde van)
                if b.mov == "cuelga" then color(C.blanco, 0.6); rect(bx + 3, b.y0 - camY, 1, math.max(0, y - (b.y0 - camY))) end
                -- local q = (math.floor(b.fase) % 2 == 0) and spr or ARTE[b.tipo .. "2"]   (antes)
                local q = (math.floor(b.fase) % 2 == 0) and spr or MUNDO.sprBicho(b.tipo, 2)   -- (3.0)
                local izq = (b.vx or 0) < 0
                if b.mov == "persigue" or b.mov == "cuelga" then izq = (j.x < b.x) end
                if b.mov == "dispara" or b.mov == "gusano" then izq = (j.x < b.x) end   -- MUNDO PERDIDO: te miran
                if b.mov == "nada" then color(C.amarillo, 0.18 + 0.1 * math.sin(b.fase)); love.graphics.circle("fill", bx + (izq and 4 or 3), y - 1, 5, 8) end   -- la lucecita del pez
                love.graphics.setColor(1, 1, 1, 1)
                local sy = y + b.h - 8
                if b.jefe then   -- el GUARDIAN es grandote (doble de tamano) y brilla
                    -- color({0.8, 0.4, 1}, ...)   (antes; el REY CORAZON brilla rosa)
                    -- color((b.tipo == "reycorazon") and {1, 0.3, 0.5} or {0.8, 0.4, 1}, ...)   (antes; el GUSANO REY brilla naranja)
                    -- color((b.tipo == "reycorazon") and {1, 0.3, 0.5} or ((b.tipo == "gusanorey") and {1, 0.5, 0.1} or {0.8, 0.4, 1}), ...)   (antes: 3 colores nuevos en cada cuadro)
                    color(MUNDO.BRILLO_JEFE[b.tipo] or MUNDO.BRILLO_JEFE.otro, 0.25 + 0.15 * math.sin(tiempo * 5)); love.graphics.circle("fill", bx + 4, y + b.h - 8, 12)   -- (3.0)
                    love.graphics.setColor(1, 1, 1, 1)
                    if izq then love.graphics.draw(ARTE.img, q, bx + 12, y + b.h - 16, 0, -2, 2) else love.graphics.draw(ARTE.img, q, bx - 4, y + b.h - 16, 0, 2, 2) end
                elseif izq then love.graphics.draw(ARTE.img, q, bx + 7, sy, 0, -1, 1) else love.graphics.draw(ARTE.img, q, bx - 1, sy) end
                if b.mecha and math.floor(b.mecha * 10) % 2 == 0 then   -- ROBOT BOMBA a punto de explotar: parpadea
                    color(C.rojo, 0.6); love.graphics.circle("fill", bx + 3, sy + 4, 6, 10)
                    color(C.amarillo); rect(bx + 3, sy - 2, 2, 2)
                end
            elseif b.tipo == "murcielago" then
                local ala = (math.floor(b.fase * 2) % 2 == 0) and -2 or 1
                love.graphics.setColor(0.35, 0.25, 0.45); rect(bx + 2, y + 1, 3, 3)
                love.graphics.polygon("fill", bx + 2, y + 2, bx - 1, y + ala, bx, y + 3)
                love.graphics.polygon("fill", bx + 5, y + 2, bx + 8, y + ala, bx + 7, y + 3)
                love.graphics.setColor(0.2, 0.14, 0.28); rect(bx + 2, y + 4, 3, 1); rect(bx + 2, y, 1, 1); rect(bx + 4, y, 1, 1)
                color(C.rojo); rect(bx + 2, y + 2, 1, 1); rect(bx + 4, y + 2, 1, 1)
            elseif b.tipo == "lava" then
                if b.vy ~= 0 or b.y < b.y0 then
                    color(C.rojo); rect(bx, y, 6, 6)
                    color(C.naranja); rect(bx + 1, y + 1, 4, 3)
                    color(C.amarillo); rect(bx + 1, y + 1, 1, 1); rect(bx + 4, y + 1, 1, 1)
                    love.graphics.setColor(0.5, 0.05, 0.05); rect(bx + 2, y + 4, 2, 1)
                else
                    color(C.amarillo, 0.5 + 0.5 * math.sin(b.fase)); rect(bx + 2, y + 2, 1, 1); rect(bx + 4, y + 2, 1, 1)
                end
            elseif b.tipo == "fantasma" then
                local a = 0.45 + 0.25 * math.sin(b.fase * 0.5)
                love.graphics.setColor(0.7, 0.9, 1, a); rect(bx + 1, y, 4, 1); rect(bx, y + 1, 6, 4)
                rect(bx + (math.floor(b.fase) % 2), y + 5, 1, 1); rect(bx + 3 + (math.floor(b.fase) % 2), y + 5, 1, 1)
                color(C.morado, a + 0.3); rect(bx + 1, y + 2, 1, 2); rect(bx + 4, y + 2, 1, 2)
            else
                local cc = (b.zona >= 4) and C.naranja or ((b.zona == 3) and C.morado or C.verde)
                local by = y + math.floor(math.sin(b.fase) + 0.5)
                love.graphics.setColor(0, 0, 0, 0.5); rect(bx, by + 4, 6, 1)
                color(cc); rect(bx, by, 6, 4)
                love.graphics.setColor(cc[1] * 0.6, cc[2] * 0.6, cc[3] * 0.6); rect(bx, by + 3, 6, 1)
                color(C.blanco); rect(bx + ((b.vx > 0) and 4 or 1), by + 1, 1, 1)
                color(cc)
                local pata = math.floor(b.fase) % 2
                rect(bx + pata, by + 4, 1, 1); rect(bx + 4 + pata, by + 4, 1, 1)
                rect(bx + ((b.vx > 0) and 5 or 0), by - 1, 1, 1)   -- antenita
            end
            if b.congelado then
                color(C.cian, 0.55); rect(bx - 1, y - 1, b.w + 2, b.h + 2)
                color(C.blanco, 0.8); love.graphics.rectangle("line", bx - 0.5, y - 0.5, b.w + 2, b.h + 2)
            end
        end
    end
end

local function dibujarMundo()
    -- sacudida en las dos direcciones (explosiones, golpes)
    local fuerza = math.floor(math.min(3, temblor * 10) + 0.5)
    local dx, dy = 0, 0
    if fuerza > 0 then dx, dy = rnd(-fuerza, fuerza), rnd(-fuerza, fuerza) end
    love.graphics.push()
    -- love.graphics.translate(dx, dy)   (antes; EL ESPACIO: la camara tambien se mueve a los lados)
    local ox = math.floor((MUNDO.camX or 0) + 0.5)
    love.graphics.translate(dx - ox, dy)
    color(C.fondo); rect(-4, -4, W + 8, H + 8)
    dibujarCielo()
    dibujarMina()
    dibujarPuestos()
    -- grietas del cuadro que se esta cavando
    if j.dig then
        local d = j.dig
        local p = math.min(1, d.t / d.dur)
        local x, y = (d.c - 1) * T, (d.r - 1) * T - camY
        color(C.negro, 0.65)
        if p > 0.2 then rect(x + 2, y + 3, 4, 1) end
        if p > 0.45 then rect(x + 1, y + 1, 1, 5); rect(x + 5, y + 4, 2, 1) end
        if p > 0.7 then rect(x + 3, y + 5, 1, 3); rect(x + 6, y, 1, 3); rect(x, y + 6, 3, 1) end
    end
    dibujarBichos()
    PIST.dibujar()   -- balas de la PISTOLA MAXI
    -- dinamita con mecha que chispea
    for _, d in ipairs(dinamitas) do
        local y = d.y - camY
        color(C.negro, 0.6); rect(d.x - 3, y - 5, 6, 7)
        -- color(C.rojo); rect(d.x - 2, y - 4, 4, 5)   (antes)
        color(d.ds and MUNDO.V4.COL_DINAMITA_DS or C.rojo); rect(d.x - 2, y - 4, 4, 5)   -- (4.0) la DINAMITA DOOMSITA es morada
        love.graphics.setColor(0.6, 0.1, 0.1); rect(d.x + 1, y - 4, 1, 5)
        color(C.blanco); rect(d.x - 2, y - 2, 4, 1)
        color(C.gris); rect(d.x, y - 6, 1, 2)
        if math.floor(tiempo * 12) % 2 == 0 then color(C.amarillo) else color(C.blanco) end
        rect(d.x, y - 7, 1, 1)
        if d.t < 0.5 and math.floor(tiempo * 16) % 2 == 0 then color(C.blanco, 0.5); rect(d.x - 3, y - 5, 6, 7) end
    end
    -- robot
    if not rescate or rescate.t < 1.2 then
        local ry = j.y - camY
        if rescate then ry = ry - rescate.t * rescate.t * 40 end
        dibujarRobot(j.x, ry, j.mira, j.helice, j.dig ~= nil, j.dig and j.dig.dir, j.inv > 0)
        if rescate then   -- el dron que lo sube
            color(C.gris); rect(j.x - 3, ry - 12, 12, 3)
            color(C.oscuro); rect(j.x - 5, ry - 13, 4, 1); rect(j.x + 7, ry - 13, 4, 1)
            color(C.rojo); rect(j.x + 2, ry - 11, 2, 1)
            color(C.blanco); rect(j.x + 3, ry - 9, 1, 6)
        end
    end
    -- particulas
    for _, p in ipairs(parts) do
        color(p.col, math.min(1, p.vida * 3))
        rect(p.x, p.y - camY, p.tam or 1, p.tam or 1)
    end
    -- oscuridad de lo hondo (la linterna alumbra alrededor)
    local m = metros()
    local oscuro = math.max(0, math.min(0.95, (m - 20) / 70))
    if j.enPuesto or enCuartoPuesto(math.floor((j.y + 3) / T) + 1) then oscuro = math.min(oscuro, 0.3) end   -- los puestos tienen luz
    if oscuro > 0 then
        local rad = valorDe("linterna")
        local cx, cy = math.floor(j.x + 3), math.floor(j.y + 3 - camY)
        love.graphics.setColor(1, 1, 1, oscuro)
        love.graphics.draw(LUZ, cx - rad, cy - rad, 0, rad * 2 / 64, rad * 2 / 64)
        color(C.negro, oscuro)
        -- (con la camara de lado: desde ox)
        rect(ox - 4, -4, W + 8, math.max(0, cy - rad + 4))
        rect(ox - 4, cy + rad, W + 8, H + 8)
        rect(ox - 4, cy - rad, math.max(0, cx - rad + 4 - ox), rad * 2)
        rect(cx + rad, cy - rad, W + 8, rad * 2)
        -- la lava se alcanza a ver un poquito en lo oscuro (para no caer sin querer)
        for k = 1, DIBUJO.nl do
            if DIBUJO.lt[k] == "~" then color(C.naranja, oscuro * (0.13 + 0.06 * math.sin(tiempo * 3 + k))); rect(DIBUJO.lx[k], DIBUJO.ly[k] - camY, T, T) end
        end
        -- ZONAS ULTRA: sus minerales brillan en lo oscuro (la ZONA ECLIPSE: negra con lucecitas de colores)
        for k = 1, DIBUJO.nb do
            local mi = DIBUJO.bm[k]
            if mi >= 9 then
                color(MIN[mi].col, oscuro * (0.5 + 0.35 * math.sin(tiempo * 3 + k)))
                rect(DIBUJO.bx[k] + 2, DIBUJO.by[k] + 2 - camY, 4, 4)
                color(C.blanco, oscuro * 0.5); rect(DIBUJO.bx[k] + 3, DIBUJO.by[k] + 3 - camY, 1, 1)
            end
        end
    end
    MUNDO.V4.dibujarMina(oscuro)   -- (4.0) ANTORCHAS que alumbran, COBRE ESPECIAL que brilla, cofres que se abren y la BRUJULA
    MUNDO.V2.dibujarRadar()   -- (2.0) la flecha del RADAR (se ve aunque este oscuro)
    -- textos flotantes
    -- for _, f in ipairs(flot) do textoSombra(f.txt, f.x, f.y - camY, f.col) end   (antes; ahora con la camara de lado)
    love.graphics.pop()
    for _, f in ipairs(flot) do textoSombra(f.txt, math.floor(f.x - ox), f.y - camY, f.col) end
end

-- ---------------------------------------------- barra de arriba (HUD)
local function barra(x, y, w, v, max, col)
    color(C.negro, 0.8); rect(x, y, w, 6)
    local p = math.max(0, math.min(1, v / max))
    local lw = math.floor((w - 2) * p + 0.5)
    if lw > 0 then
        color(col); rect(x + 1, y + 1, lw, 4)
        love.graphics.setColor(1, 1, 1, 0.35); rect(x + 1, y + 1, lw, 1)
        love.graphics.setColor(0, 0, 0, 0.3); rect(x + 1, y + 4, lw, 1)
    end
    love.graphics.setColor(0, 0, 0, 0.45)
    for k = x + 8, x + w - 3, 8 do rect(k, y + 1, 1, 4) end   -- rayitas para medir
end

-- medidor de profundidad a la derecha: zonas, puestos, tu record y donde vas
local function dibujarMedidor(m)
    local y0, alto, x = 24, 140, W - 4
    color(C.negro, 0.55); rect(x - 1, y0 - 1, 4, alto + 3)
    --[[ antes: el medidor llegaba hasta el corazon (FONDO_MINA)
    for z = 1, #ZONAS do
        local a = (z == 1) and 0 or ZONAS[z - 1].hasta
        local b = math.min(FONDO_MINA, ZONAS[z].hasta)
        color(ZONAS[z].tierra, 0.9); rect(x, y0 + math.floor(a / FONDO_MINA * alto), 2, math.ceil((b - a) / FONDO_MINA * alto))
    end
    for i = 1, #PUESTOS do
        if i <= (save.puestos or 0) then color(C.amarillo) else color(C.gris, 0.7) end
        rect(x - 1, y0 + math.floor(PUESTOS[i] / FONDO_MINA * alto), 4, 1)
    end
    color(C.blanco, 0.6); rect(x - 1, y0 + math.floor(save.record / FONDO_MINA * alto), 4, 1)
    local ym = y0 + math.floor(math.min(m, FONDO_MINA) / FONDO_MINA * alto)
    ]]
    -- ahora llega hasta el otro lado del planeta (con las zonas ultra hondas en sus colores)
    local total = PROF - SUP
    for z = 1, #ZONAS do
        local a = (z == 1) and 0 or ZONAS[z - 1].hasta
        local b = math.min(total, ZONAS[z].hasta)
        color((z > 5) and ZONAS[z].acento or ZONAS[z].tierra, (z > 5) and 0.75 or 0.9)
        rect(x, y0 + math.floor(a / total * alto), 2, math.ceil((b - a) / total * alto))
    end
    for i = 1, #PUESTOS do
        if i <= (save.puestos or 0) then color(C.amarillo) else color(C.gris, 0.7) end
        rect(x - 1, y0 + math.floor(PUESTOS[i] / total * alto), 4, 1)
    end
    color(C.blanco, 0.6); rect(x - 1, y0 + math.floor(save.record / total * alto), 4, 1)
    local ym = y0 + math.floor(math.min(m, total) / total * alto)
    color(C.cian); rect(x - 3, ym - 1, 2, 3); rect(x - 4, ym, 1, 1)
end

-- MUNDO PERDIDO: arriba, el arma que traes puesta (con su rayita de recarga) y, si hay un jefe cerca, su vida
function MUNDO.dibujarHUDNuevo(m)
    local a = PIST.puesta()
    if a then
        MUNDO.iconoArma(a, 106, 1)
        local e = (a == "pistola") and (PIST.espera / 0.2) or (PIST.esperaN / PIST.ESPERA[a])
        color(C.oscuro); rect(116, 4, 14, 3)
        color((e <= 0) and C.verde or C.naranja); rect(116, 4, math.floor(14 * (1 - math.min(1, e))), 3)
    end
    if m <= 0 or estado ~= "jugando" then return end
    for _, b in ipairs(bichos) do
        if b.jefe and not b.muerto and b.vidaMax and math.abs(b.y - j.y) < 110 then
            local nombre = MUNDO.JEFES[b.tipo] or "JEFE"
            local col = (b.tipo == "gusanorey") and C.naranja or C.morado
            textoCentroSombra(nombre, 40, col)
            color(C.negro, 0.8); rect(49, 47, 102, 6)
            color(col); rect(50, 48, math.floor(100 * math.max(0, b.vida or 0) / b.vidaMax), 4)
            love.graphics.setColor(1, 1, 1, 0.35); rect(50, 48, math.floor(100 * math.max(0, b.vida or 0) / b.vidaMax), 1)
            return
        end
    end
end
local function dibujarHUD()
    color(C.negro, 0.78); rect(0, 0, W, 19)
    color(C.oscuro, 0.9); rect(0, 19, W, 1)
    local tanque, blind = valorDe("tanque"), valorDe("blindaje")
    local poca = j.gas < tanque * 0.25
    ARTE.icono("gas", 2, 1)
    barra(11, 2, 48, j.gas, tanque, (poca and math.floor(tiempo * 4) % 2 == 0) and C.rojo or C.naranja)
    ARTE.icono("vida", 2, 10)
    barra(11, 11, 48, j.vida, blind, (j.vida < blind * 0.3) and C.rojo or C.verde)
    ARTE.icono("moneda", 63, 1)
    -- texto(din(save.dinero), 72, 3, 1, C.amarillo)   (antes: el texto se armaba en cada cuadro)
    texto(MUNDO.V4.txtDinero(save.dinero), 72, 3, 1, C.amarillo)   -- (4.0) solo se arma si cambia
    local carga, cap = cargaTotal(), valorDe("mochila")
    ARTE.icono("mochila", 63, 10)
    -- texto(carga .. "/" .. cap, 72, 12, 1, (carga >= cap) and C.rojo or C.blanco)   (antes)
    texto(MUNDO.V3.txtCarga(carga, cap), 72, 12, 1, (carga >= cap) and C.rojo or C.blanco)   -- (3.0) el texto se arma solo si cambia
    local m = metros()
    -- local s = m .. " M"   (antes)
    local s = MUNDO.V3.txtMetros(m)   -- (3.0)
    local ws = textoAncho(s)
    texto(s, W - ws - 3, 3, 1, C.cian)
    ARTE.icono("hondo", W - ws - 12, 1)
    -- objetos: dinamita (B), teleporte (X), botiquin (L1), bidon (R1), escudo
    local x = W - 61
    for _, id in ipairs(ARTE.objHUD) do
        local n = save[id] or 0
        ARTE.icono(id, x, 10, (n > 0) and 1 or 0.35)
        -- texto(n, x + 8, 12, 1, (n > 0) and C.blanco or C.oscuro)   (antes: numero a texto en cada cuadro)
        texto(MUNDO.V3.numero(n), x + 8, 12, 1, (n > 0) and C.blanco or C.oscuro)   -- (4.0)
        x = x + 12
    end
    if m > 0 and estado == "jugando" then dibujarMedidor(m) end
    MUNDO.dibujarHUDNuevo(m)   -- MUNDO PERDIDO: el arma puesta y la vida del jefe
    if estado == "jugando" then MUNDO.V2.dibujarHUD() end   -- (2.0) COMBO y TURBO
    if j.enZona == "vagoneta" and estado == "jugando" then textoCentroSombra("A: SUBIR EN VAGONETA", 23, C.amarillo) end
    if j.enZona == "bajar" and estado == "jugando" then textoCentroSombra("A: BAJAR AL PUESTO " .. math.max(1, save.puestos or 0), 23, C.amarillo) end
    if poca and m > 0 then textoCentroSombra("POCA GASOLINA! REGRESA ARRIBA", 31, (math.floor(tiempo * 3) % 2 == 0) and C.rojo or C.amarillo) end
    -- consejo del puesto (la punta recomendada)
    local cs = FX.consejo
    if cs and estado == "jugando" and not rescate and not final then
        local bc = (cs.col == puntaInfo("admin").col) and C.rojo or cs.col
        panel(3, 143, W - 6, 30, bc, C.panel, 0.95)
        textoCentro(cs.lineas[1], 147, 1, C.amarillo)
        textoCentro(cs.lineas[2], 156, 1, C.blanco)
        textoCentro(cs.lineas[3], 165, 1, C.cian)
    end
    if aviso.t > 0 and aviso.txt and estado ~= "pausa" then
        local w = math.min(W, textoAncho(aviso.txt) + 8)
        panel(math.floor((W - w) / 2), 175, w, 11, aviso.col, C.panel, 0.92)
        textoCentro(aviso.txt, 178, 1, aviso.col)
    end
    if j.enZona == "aeropuerto" and estado == "jugando" then
        if MUNDO.desbloqueado(2) then textoCentroSombra("A: VIAJAR A OTRO PAIS", 23, C.cian)
        else textoCentroSombra("A: VER EL MAPA DEL MUNDO", 23, C.cian) end
    end
    if j.enZona == nil and m == 0 and estado == "jugando" and not rescate then
        local px = j.x + 3
        --[[ antes:
        if px < 70 then textoCentroSombra("<- TIENDA: VENDE Y MEJORA", 23, C.amarillo)
        ]]
        if px < 56 then textoCentroSombra("<- TIENDA: VENDE Y MEJORA", 23, C.amarillo)
        elseif px < 86 then textoCentroSombra("<- AEROPUERTO: OTROS PAISES", 23, C.cian)
        elseif px > 130 then textoCentroSombra("GASOLINERA ->", 23, C.verde)
        else textoCentroSombra("ABAJO PARA CAVAR", 23, C.blanco) end
    end
end

-- ---------------------------------------------- la tienda (con pestanas)
local function nombreCorto(p) return (p.nombre:gsub("^PUNTA ", "")) end

local function dibujarFilaTienda(i, y, sel)
    panel(6, y, 188, 11, sel and C.amarillo or C.oscuro, sel and C.oscuro or C.panel, 0.95)
    local ty = y + 3
    if i <= #MEJORAS then
        local m = MEJORAS[i]
        local nv, mx = save[m.id], maxNivel(m)
        texto(m.nombre, 10, ty, 1, sel and C.amarillo or C.blanco)
        --[[ antes: una barrita por nivel (con 20 niveles ya no caben)
        local paso = (mx > 8) and 6 or 7
        for k = 1, mx do
            if k <= nv then color(C.verde) else color(C.negro, 0.6) end
            rect(52 + (k - 1) * paso, ty, paso - 2, 5)
            if k <= nv then love.graphics.setColor(1, 1, 1, 0.35); rect(52 + (k - 1) * paso, ty, paso - 2, 1) end
        end
        ]]
        -- (pedido de Maximo) el nivel con numeros
        texto("NV " .. nv .. "/" .. mx, 62, ty, 1, (nv >= mx) and C.cian or C.verde)
        local p = (nv >= mx) and "MAXIMO" or ("$" .. din(m.precios[nv + 1]))
        local puede = nv < mx and save.dinero >= m.precios[nv + 1]
        texto(p, 190 - textoAncho(p), ty, 1, (nv >= mx) and C.cian or (puede and C.amarillo or C.gris))
    elseif i <= #MEJORAS + #PUNTAS then
        local pu = PUNTAS[i - #MEJORAS]
-- (antes sin la PUNTA MAXI) if pu.arcoiris then color(ARCOIRIS[math.floor(tiempo * 10) % #ARCOIRIS + 1])
        if pu.arcoiris or pu.maxi then color(pu.maxi and {1, 0.85, 0.25} or ARCOIRIS[math.floor(tiempo * 10) % #ARCOIRIS + 1])
        elseif pu.id == "admin" then color(C.rojo); love.graphics.polygon("line", 10, ty - 1, 16, ty - 1, 13, ty + 6); color(pu.col)
        else color(pu.col) end
        love.graphics.polygon("fill", 10, ty - 1, 16, ty - 1, 13, ty + 6)
        local nombre = nombreCorto(pu)
-- (antes sin la PUNTA MAXI) if pu.arcoiris then texto(nombre, 20, ty, 1, ARCOIRIS[math.floor(tiempo * 6) % #ARCOIRIS + 1])
        if pu.arcoiris or pu.maxi then texto(nombre, 20, ty, 1, ARCOIRIS[math.floor(tiempo * 6) % #ARCOIRIS + 1])
        elseif pu.id == "admin" then texto(nombre, 20, ty, 1, sel and C.amarillo or C.rojo)
        else texto(nombre, 20, ty, 1, sel and C.amarillo or C.blanco) end
        if menu.recomendada == pu.id then   -- etiqueta de la punta recomendada en el puesto
            local on = math.floor(tiempo * 3) % 2 == 0
            color(on and C.amarillo or C.naranja); rect(58, y + 2, 50, 7)
            texto("RECOMENDADA", 60, ty, 1, C.fondo)
        end
        local p, cp
        if save.punta == pu.id then p, cp = "PUESTA", C.verde
        elseif save.puntas[pu.id] then p, cp = "PONER", C.cian
        elseif pu.forja then p, cp = "FORJA", C.naranja   -- (4.0) se fabrica en la FORJA
        elseif pu.doomsita then p, cp = MUNDO.V3.TXT_PRECIO_DS, ((save.doomsita or 0) >= pu.doomsita) and C.morado or C.gris   -- (3.0)
        elseif pu.secreta or (pu.espacio and not MUNDO.cuerpoVisto(pu.espacio)) then p, cp = "???", C.rojo else p, cp = "$" .. din(pu.precio), (save.dinero >= pu.precio) and C.amarillo or C.gris end
        texto(p, 190 - textoAncho(p), ty, 1, cp)
    elseif i <= #MEJORAS + #PUNTAS + #OBJETOS then
        local o = OBJETOS[i - #MEJORAS - #PUNTAS]
        -- ARTE.icono((o.id == "bidon") and "bidon" or o.id, 9, y + 2)   (antes; el MAXIUM no tiene icono: un cuadrito dorado)
        if o.id == "pistola" then   -- una pistolita dorada
            love.graphics.setColor(1, 0.8, 0.15); rect(9, y + 3, 8, 3); rect(9, y + 5, 3, 4)
            love.graphics.setColor(1, 1, 0.7); rect(10, y + 3, 6, 1)
        elseif o.arma then   -- MUNDO PERDIDO: el dibujito de cada arma nueva
            MUNDO.iconoArma(o.id, 9, y + 2)
        elseif o.cohete then
            love.graphics.setColor(1, 0.8, 0.15); love.graphics.rectangle("fill", 10, y + 3, 6, 6)
            love.graphics.setColor(1, 1, 0.7); love.graphics.rectangle("fill", 11, y + 4, 2, 2)
        else ARTE.icono((o.id == "bidon") and "bidon" or o.id, 9, y + 2) end
        texto(o.nombre, 19, ty, 1, sel and C.amarillo or C.blanco)
        if o.arma then   -- MUNDO PERDIDO: las armas se PONEN (como las puntas)
            local p, cp
            if PIST.puesta() == o.id then p, cp = "PUESTA", C.verde
            elseif tienesObj(o) >= 1 then p, cp = "PONER", C.cian
            elseif not MUNDO.armaAbierta(o) then p, cp = "???", C.rojo
            else p, cp = "$" .. din(o.precio), (save.dinero >= o.precio) and C.amarillo or C.gris end
            texto(p, 190 - textoAncho(p), ty, 1, cp)
        else
        texto("TIENES " .. tienesObj(o) .. "/" .. o.max, 80, ty, 1, (tienesObj(o) >= o.max) and C.cian or C.gris)
        local p = "$" .. din(o.precio)
        texto(p, 190 - textoAncho(p), ty, 1, (save.dinero >= o.precio and tienesObj(o) < o.max) and C.amarillo or C.gris)
        end
    elseif i <= #MEJORAS + #PUNTAS + #OBJETOS + #MINT then
        local mi = MIN[MINT[i - #MEJORAS - #PUNTAS - #OBJETOS]]
        color(mi.col); rect(10, y + 3, 6, 6)
        love.graphics.setColor(1, 1, 1, 0.6); rect(11, y + 4, 2, 1)
        texto(mi.nombre, 19, ty, 1, sel and C.amarillo or C.blanco)
        local falta = MUNDO.faltaMat(mi.nombre)
        if falta > 0 then texto("FALTAN " .. falta, 92, ty, 1, C.cian) end
        local precio = precioMineral(mi)
        local p = "$" .. din(precio)
        texto(p, 190 - textoAncho(p), ty, 1, (falta > 0 and save.dinero >= precio) and C.amarillo or C.gris)
    else
        textoCentro("VOLVER A LA MINA", ty, 1, sel and C.verde or C.blanco)
    end
end

local function dibujarVenta()
    local lista = venta.lista
    local n = math.min(5, #lista)
    local alto = 40 + n * 8
    local y0 = 40
    panel(24, y0, 152, alto, C.amarillo, C.panel, 0.97)
    textoCentro("VENDISTE!", y0 + 4, 1, C.verde)
    for k = 1, n do
        local it = lista[k]
        local y = y0 + 12 + (k - 1) * 8
        color(it.col); rect(30, y, 5, 5)
        love.graphics.setColor(1, 1, 1, 0.6); rect(30, y, 2, 1)
        texto(it.nombre .. " x" .. it.n, 39, y, 1, C.blanco)
        local s = "+$" .. din(it.val)
        texto(s, 170 - textoAncho(s), y, 1, C.amarillo)
    end
    if #lista > n then textoCentro("Y MAS...", y0 + 12 + n * 8, 1, C.gris) end
    local p = math.min(1, venta.t / 1.2)
    local s = "+$" .. din(math.floor(venta.total * p))
    textoCentro(s, y0 + alto - 21, 2, (math.floor(tiempo * 6) % 2 == 0) and C.amarillo or C.blanco)
    textoCentro("A: OK", y0 + alto - 8, 1, C.gris)
    -- monedas que vuelan al dinero
    for k = 1, 10 do
        local f = venta.t * 1.4 - k * 0.09
        if f > 0 and f < 1 then
            local ya = y0 + alto - 20
            ARTE.icono("moneda", 100 + (W - 14 - 100) * f, ya + (3 - ya) * f - math.sin(f * math.pi) * 30)
        end
    end
end

local function dibujarTienda()
    love.graphics.setColor(0.09, 0.07, 0.15); rect(0, 0, W, H)
    love.graphics.setColor(0.12, 0.1, 0.2)
    local mov = (tiempo * 6) % 18
    for k = -1, 12 do love.graphics.polygon("fill", k * 18 + mov, 0, k * 18 + mov + 9, 0, k * 18 + mov - 191, H, k * 18 + mov - 200, H) end
    -- cabecera
    local titulo = j.enPuesto and ("PUESTO " .. j.enPuesto) or "TIENDA"
    texto(titulo, 5, 4, 2, C.negro, 0.7); texto(titulo, 4, 3, 2, C.amarillo)
    local dinero = save.dinero
    if venta and venta.total > 0 then dinero = save.dinero - math.floor(venta.total * (1 - math.min(1, venta.t / 1.2))) end
    local sd = din(dinero)
    texto(sd, W - textoAncho(sd) - 4, 4, 1, C.amarillo)
    ARTE.icono("moneda", W - textoAncho(sd) - 13, 3)
    local rel = 0
    for i = 1, #RELIQUIAS do if save.reliquias[i] then rel = rel + 1 end end
    local sr = "RELIQUIAS " .. rel .. "/" .. #RELIQUIAS
    texto(sr, W - textoAncho(sr) - 4, 11, 1, C.morado)
    -- pestanas
    local tab = TAB.de(menu.tienda)
    -- for t = 1, 3 do local x = 4 + (t - 1) * 64 ... ancho 62   (antes: 3 pestanas)
    for t = 1, #TAB.nombres do
        local x = 5 + (t - 1) * 48
        local sel = t == tab
        panel(x, 18, 46, 11, sel and C.amarillo or C.oscuro, sel and C.oscuro or C.panel, 0.95)
        local nombre = TAB.nombres[t]
        if t == 2 and menu.recomendada then nombre = nombre .. "!" end
        texto(nombre, x + math.floor((46 - textoAncho(nombre)) / 2), 21, 1, sel and C.amarillo or C.gris)
    end
    texto("<", 1, 21, 1, C.gris); texto(">", W - 4, 21, 1, C.gris)
    -- lista de la pestana
    local a, b = TAB.rango(tab)
    local n = b - a + 2
    local VIS = 9
    local pos = (menu.tienda == filasTienda()) and n or (menu.tienda - a + 1)
    local desde = math.max(0, math.min(n - VIS, pos - 5))
    for k = desde + 1, math.min(n, desde + VIS) do
        local i = (k == n) and filasTienda() or (a + k - 1)
        dibujarFilaTienda(i, 32 + (k - desde - 1) * 12, i == menu.tienda)
    end
    if desde > 0 then texto("^", W - 5, 32, 1, C.amarillo) end
    if desde + VIS < n then texto("V", W - 5, 129, 1, C.amarillo) end
    -- explicacion del elegido
    local i = menu.tienda
    panel(4, 142, W - 8, 31, C.oscuro, C.panel, 0.95)
    local y = 146
    if i <= #MEJORAS then
        local m = MEJORAS[i]
        local nv = save[m.id]
        textoCentro(m.txt, y, 1, C.blanco)
        local s = string.format(m.fmt, m.val[nv])
        if nv < maxNivel(m) then s = s .. "  ->  " .. string.format(m.fmt, m.val[nv + 1]) end
        if m.nombres then s = m.nombres[nv] .. ": " .. string.format(m.fmt, m.val[nv]) .. ((nv < maxNivel(m)) and ("  -> " .. m.nombres[nv + 1]) or "") end
        if m.id == "suerte" then
            -- SUERTE: lo que tienes ahora, lo que sigue, y con que punta funciona
            s = "AHORA: " .. m.val[nv] .. "%" .. ((nv < maxNivel(m)) and ("  SIGUIENTE: " .. m.val[nv + 1] .. "%") or "  MAXIMO")
            if m.triple[math.min(maxNivel(m), nv + 1)] > 0 then s = s .. "  TRIPLE" end
            textoCentro(s, y + 9, 1, C.verde)
            --[[ antes: solo oro o eclipse
            if MUNDO.suerteActiva() then textoCentro("SOLO CON PUNTA DE ORO O PUNTA ECLIPSE", y + 18, 1, C.gris)
            else textoCentro("PONTE LA PUNTA DE ORO O ECLIPSE PARA USARLA", y + 18, 1, C.rojo) end
            ]]
            if MUNDO.suerteActiva() then textoCentro("PUNTAS: ORO DIAMANTE ARCOIRIS ECLIPSE", y + 18, 1, C.gris)
            else textoCentro("USALA CON ORO DIAMANTE ARCOIRIS ECLIPSE", y + 18, 1, C.rojo) end
        else
        textoCentro(s, y + 9, 1, C.verde)
        textoCentro("NIVEL " .. nv .. " DE " .. maxNivel(m), y + 18, 1, C.gris)
        end
    elseif i <= #MEJORAS + #PUNTAS then
        local pu = PUNTAS[i - #MEJORAS]
        textoCentro(pu.txt, y, 1, C.blanco)
        -- textoCentro(save.puntas[pu.id] and "YA ES TUYA" or "SE COMPRA UNA VEZ Y ES TUYA", y + 9, 1, (pu.id == "admin") and C.rojo or pu.col)   (antes)
        textoCentro(save.puntas[pu.id] and "YA ES TUYA" or (pu.forja and "SE FABRICA EN LA FORJA (BOTON X)" or "SE COMPRA UNA VEZ Y ES TUYA"), y + 9, 1, (pu.id == "admin") and C.rojo or pu.col)   -- (4.0)
        if menu.recomendada == pu.id then textoCentro("RECOMENDADA PARA ABAJO DE ESTE PUESTO", y + 18, 1, C.amarillo)
        elseif menu.recomendada then textoCentro("LA RECOMENDADA AQUI: " .. nombreCorto(puntaInfo(menu.recomendada)), y + 18, 1, C.gris) end
    elseif i <= #MEJORAS + #PUNTAS + #OBJETOS then
        local o = OBJETOS[i - #PUNTAS - #MEJORAS]
        textoCentro(o.txt, y, 1, C.blanco)
        if o.arma then   -- MUNDO PERDIDO
            if not MUNDO.armaAbierta(o) then textoCentro(MUNDO.armaPista(o), y + 9, 1, C.rojo)
            elseif PIST.puesta() == o.id then textoCentro("ES LA QUE TRAES PUESTA", y + 9, 1, C.verde)
            elseif tienesObj(o) >= 1 then textoCentro("A: PONERTELA", y + 9, 1, C.cian)
            else textoCentro("SE COMPRA UNA VEZ Y ES TUYA", y + 9, 1, C.cian) end
            textoCentro("SOLO DISPARA LA QUE TRAES PUESTA", y + 18, 1, C.gris)
        else
        textoCentro("TIENES " .. tienesObj(o) .. ". CABEN " .. o.max, y + 9, 1, C.cian)
        end
    elseif i <= #MEJORAS + #PUNTAS + #OBJETOS + #MINT then
        local mi = MIN[MINT[i - #MEJORAS - #PUNTAS - #OBJETOS]]
        local falta = MUNDO.faltaMat(mi.nombre)
        if falta > 0 then
            textoCentro("VA DIRECTO AL COHETE. LE FALTAN " .. falta, y, 1, C.blanco)
        else
            textoCentro("NINGUN COHETE LO PIDE AHORA", y, 1, C.gris)
        end
        textoCentro("CADA VEZ QUE LO COMPRAS SUBE DE PRECIO", y + 9, 1, C.naranja)
        textoCentro("COMPRADOS: " .. ((save.compras or {})[mi.nombre] or 0), y + 18, 1, C.gris)
    elseif tab == 4 then
        textoCentro("AQUI SALEN LOS MINERALES", y, 1, C.blanco)
        textoCentro("QUE YA DESCUBRISTE EN ESTE LUGAR", y + 9, 1, C.blanco)
        textoCentro("A: VOLVER A CAVAR", y + 18, 1, C.verde)
    else
        textoCentro("A: VOLVER A CAVAR", y, 1, C.verde)
        textoCentro(j.enPuesto and "LA GASOLINA AQUI ES MAS CARA" or "LA GASOLINERA ESTA A LA DERECHA", y + 9, 1, C.gris)
        textoCentro("<  > CAMBIA DE PESTANA", y + 18, 1, C.gris)
    end
    if venta and venta.total > 0 and not venta.visto and venta.t < 4 then dibujarVenta() end
    if aviso.t > 0 and aviso.txt and estado == "tienda" then
        local w = math.min(W, textoAncho(aviso.txt) + 8)
        panel(math.floor((W - w) / 2), 175, w, 11, aviso.col, C.panel, 0.97)
        textoCentro(aviso.txt, 178, 1, aviso.col)
    end
    -- botones({{"A", "COMPRAR"}, {"B", "SALIR"}, {"<>", "PESTANA"}}, 190)   (antes: tablas nuevas en cada cuadro)
    botones(MUNDO.V2.BOT_TIENDA, 190)   -- (2.0)
end

-- ---------------------------------------------- titulo
local function dibujarTitulo()
    -- cielo
    for k = 1, #CIELO do color(CIELO[k]); rect(0, (k - 1) * 11, W, 12) end
    color(C.amarillo, 0.25); love.graphics.circle("fill", 180, 50, 12 + math.sin(tiempo * 2))
    color(C.amarillo); love.graphics.circle("fill", 180, 50, 8)
    color(C.blanco, 0.9)
    local nx = (tiempo * 5) % 260 - 40
    rect(nx, 44, 22, 5); rect(nx + 5, 41, 12, 4)
    love.graphics.setColor(0.32, 0.55, 0.4); love.graphics.polygon("fill", -10, 62, 50, 40, 110, 62)
    love.graphics.setColor(0.28, 0.5, 0.37); love.graphics.polygon("fill", 90, 62, 160, 36, 230, 62)
    -- corte de la tierra (texturas de verdad de cada zona)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(ARTE.titulo, 0, 0)
    -- love.graphics.setColor(0.3, 0.75, 0.3); rect(0, 60, W, 2)   (antes siempre pasto verde)
    local pa = PAISES[MUNDO.pais].pasto
    color(pa[1]); rect(0, 60, W, 2)
    color(pa[2]); for c = 0, 24 do rect(c * 8 + (c % 3) + 1, 59, 1, 1) end
    -- el robot baja por el tunel
    local yb = 64 + (tiempo * 20) % 128
    dibujarRobot(17, yb, 1, tiempo * 30, true, "abajo", false)
    -- if rnd() < 0.5 then chispazo(20, yb + 10, 1, {C.gris, C.naranja}) end   (antes: tabla nueva en cada cuadro)
    if rnd() < 0.5 then chispazo(20, yb + 10, 1, MUNDO.V2.COLS_TITULO) end   -- (2.0)
    for _, p in ipairs(parts) do color(p.col, math.min(1, p.vida * 3)); rect(p.x, p.y, 1, 1) end
    -- logo con sombra
    local s = "EXCAVABOT"
    local x0 = math.floor((W - textoAncho(s, 4)) / 2)
    local x = x0
    for i = 1, #s do
        local ch = s:sub(i, i)
        local dy = math.floor(math.sin(tiempo * 3 + i) * 2)
        texto(ch, x + 1, 9 + dy + 2, 4, C.negro, 0.55)
        texto(ch, x, 9 + dy, 4, ARCOIRIS[(i - 1) % 6 + 1])
        x = x + (#glifo(ch)[1] + 1) * 4
    end
    color(C.negro, 0.45); rect(38, 34, 124, 9)
    textoCentro("EL ROBOT MINERO DE MAXIMO", 36, 1, C.blanco)
    -- PAISES: en que pais esta tu mina
    -- local sp = "MINA DE " .. PAISES[MUNDO.pais].nombre   (antes: se armaba en cada cuadro)
    local sp = MUNDO.V4.txtMina()   -- (4.0)
    MUNDO.V4.dibujarAvisoTitulo(47)   -- (4.0) EVENTO DOOMSDAY: QUEDAN N DIAS (y lo NUEVO de la 4.0)
    color(C.negro, 0.6); rect(math.floor((W - textoAncho(sp)) / 2) - 4, 70, textoAncho(sp) + 8, 10)
    textoCentro(sp, 72, 1, C.cian)
    -- opciones
    for i, op in ipairs(TITULO_OPS) do
        local sel = i == menu.titulo
        local t = op
        if op == "SONIDO" then t = "SONIDO: " .. (save.sonido and "SI" or "NO") end
        if op == "NUEVA MINA" and sel and menu.confirmar then t = "SEGURO? A OTRA VEZ" end
        if op == "LOGROS" then t = MUNDO.LG.textoMenu() end   -- (logros) "LOGROS  120 PM"
        -- local y = 86 + (i - 1) * 18   (antes: 4 opciones)
        -- panel(48, y, 104, 14, sel and C.amarillo or C.oscuro, sel and C.oscuro or C.panel, 0.95)   (antes)
        -- (logros) 5 opciones: un poco mas juntas para que quepan arriba de los trofeos
        local y = 84 + (i - 1) * 14
        panel(48, y, 104, 13, sel and C.amarillo or C.oscuro, sel and C.oscuro or C.panel, 0.95)
        if sel then
            local b = math.floor(tiempo * 4) % 2
            -- texto(">", 53 + b, y + 5, 1, C.amarillo); texto("<", 144 - b, y + 5, 1, C.amarillo)   (antes)
            texto(">", 53 + b, y + 4, 1, C.amarillo); texto("<", 144 - b, y + 4, 1, C.amarillo)
        end
        -- textoCentro(t, y + 5, 1, sel and C.amarillo or C.blanco)   (antes)
        textoCentro(t, y + 4, 1, sel and C.amarillo or C.blanco)
    end
    --[[ (antes: se armaba en cada cuadro)
    local r = "RECORD " .. save.record .. " M   $" .. din(save.dinero)
    if save.corazones > 0 then r = r .. "   CORAZONES " .. save.corazones end
    ]]
    local r = MUNDO.V3.txtRecord()   -- (3.0) solo se arma si cambia
    color(C.negro, 0.65); rect(0, 165, W, 11)
    textoCentro(r, 168, 1, C.amarillo)
    -- botones({{"A", "ELEGIR"}}, 186)   (antes: tablas nuevas en cada cuadro)
    botones(MUNDO.V2.BOT_ELEGIR, 186)   -- (2.0)
    -- (2.0) la version, chiquita arriba a la derecha
    -- texto("V2.0", W - 19, 3, 1, C.negro, 0.7); texto("V2.0", W - 20, 2, 1, C.blanco)   (antes)
    -- texto("V3.0", W - 19, 3, 1, C.negro, 0.7); texto("V3.0", W - 20, 2, 1, C.rojo)   -- (3.0)   (antes)
    texto("V4.0", W - 19, 3, 1, C.negro, 0.7); texto("V4.0", W - 20, 2, 1, C.naranja)   -- (4.0)
    MUNDO.V3.dibujarTrofeos(157)   -- (3.0) DOOMSDAY sobrevividos
end

-- ---------------------------------------------- PAISES: el mapa del mundo
-- los continentes se dibujan UNA vez en un lienzo (luego es un solo dibujo por cuadro)
do
local setc = MUNDO.setc
local MAPA_Y = 16                     -- donde empieza el mapa en la pantalla
local function aMapa(lon, lat) return (lon + 180) / 360 * W, (90 - lat) * 0.72 end
MUNDO.CONTINENTES = {
    {-165, 65, -140, 70, -95, 72, -80, 62, -60, 55, -55, 47, -70, 42, -76, 35, -80, 25, -97, 26, -97, 18, -88, 15, -83, 9, -78, 8, -95, 15, -105, 20, -112, 30, -118, 34, -125, 48, -140, 59, -165, 58},
    {-55, 82, -22, 82, -18, 72, -42, 60, -55, 70},
    {-80, 10, -60, 11, -50, 0, -35, -6, -40, -22, -48, -27, -58, -38, -68, -55, -75, -48, -71, -20, -81, -5},
    {-10, 36, -9, 44, -2, 48, 5, 52, 9, 57, 6, 62, 15, 70, 30, 71, 42, 67, 45, 45, 28, 41, 22, 38, 12, 44, 0, 40},
    {-17, 15, -17, 28, -8, 36, 10, 37, 20, 32, 32, 31, 35, 28, 43, 12, 51, 12, 40, -5, 40, -15, 33, -26, 20, -35, 12, -18, 9, -2, 5, 5, -8, 4},
    {35, 31, 43, 12, 52, 15, 58, 22, 50, 30, 45, 40, 36, 36},
    {42, 67, 70, 75, 110, 77, 140, 72, 178, 68, 165, 60, 155, 52, 140, 46, 130, 42, 122, 30, 108, 20, 105, 10, 100, 2, 96, 16, 88, 21, 80, 8, 72, 20, 58, 25, 50, 30, 45, 40, 45, 45},
    {130, 32, 136, 34, 140, 36, 142, 40, 142, 45, 139, 40, 135, 35, 131, 34},
    {114, -22, 122, -17, 131, -12, 137, -12, 142, -11, 146, -19, 153, -26, 150, -37, 140, -38, 132, -32, 115, -34},
    {-24, 64, -22, 66.5, -15, 66.5, -13, 65, -18, 63.4},
    {-6, 50, 2, 51, -2, 58, -6, 57},
    {44, -25, 50, -16, 49, -13, 44, -19},
    {95, 5, 106, -6, 120, -9, 141, -3, 150, -6, 140, -9, 118, -9, 105, -7},
    {166, -46, 174, -41, 178, -38, 172, -34, 168, -44},
}
function MUNDO.crearMapa()
    if MUNDO.lienzoMapa then return end
    local cv = love.graphics.newCanvas(W, 132)
    love.graphics.push("all")
    love.graphics.setCanvas(cv)
    love.graphics.origin()
    love.graphics.clear(0, 0, 0, 1)
    for y = 0, 131 do
        local k = y / 131
        love.graphics.setColor(0.1 + 0.04 * k, 0.27 + 0.02 * math.sin(y * 0.4), 0.55 - 0.1 * k); love.graphics.rectangle("fill", 0, y, W, 1)
    end
    love.graphics.setColor(1, 1, 1, 0.07)
    for x = 0, W, 25 do love.graphics.rectangle("fill", x, 0, 1, 132) end
    for y = 0, 131, 18 do love.graphics.rectangle("fill", 0, y, W, 1) end
    love.graphics.setLineWidth(1)
    for _, cont in ipairs(MUNDO.CONTINENTES) do
        local v = {}
        for k = 1, #cont, 2 do local x, y = aMapa(cont[k], cont[k + 1]); v[#v + 1] = x; v[#v + 1] = y end
        local ok, tris = pcall(love.math.triangulate, v)
        love.graphics.setColor(0.25, 0.55, 0.3)
        if ok then
            for _, t in ipairs(tris) do love.graphics.polygon("fill", t) end
        end
        love.graphics.setColor(0.55, 0.8, 0.45)
        love.graphics.polygon("line", v)
    end
    -- la antartida (abajo, blanca)
    love.graphics.setColor(0.88, 0.93, 1)
    for x = 0, W - 1, 4 do love.graphics.rectangle("fill", x, 118 + math.sin(x * 0.2) * 2 + (x % 3), 4, 20) end
    -- desiertos y selva
    love.graphics.setColor(0.8, 0.7, 0.4, 0.8)
    love.graphics.ellipse("fill", 110, 55, 14, 5); love.graphics.ellipse("fill", 172, 99, 8, 5)
    love.graphics.setColor(0.12, 0.42, 0.18, 0.8)
    love.graphics.ellipse("fill", 72, 72, 9, 6)
    love.graphics.pop()
    MUNDO.lienzoMapa = cv
end
function MUNDO.posPais(i)
    local x, y = aMapa(PAISES[i].lon, PAISES[i].lat)
    return math.floor(x), math.floor(y) + MAPA_Y
end

-- EL ESPACIO: el mapa del SISTEMA SOLAR (luna y 7 planetas) y el del CENTRO DE LA GALAXIA (7 planetas y el agujero)
MUNDO.ESP_POS = {{36, 58}, {54, 98}, {74, 64}, {94, 102}, {118, 60}, {144, 102}, {164, 62}, {182, 100}}
MUNDO.ESP_TAM = {3, 3, 5, 4, 10, 8, 6, 6}
function MUNDO.posCuerpo(k)
    if k <= 8 then return MUNDO.ESP_POS[k][1], MUNDO.ESP_POS[k][2], MUNDO.ESP_TAM[k] end
    if k >= 16 then return 100, 80, 12 end
    local a = (k - 9) / 7 * math.pi * 2 - math.pi / 2
    return 100 + math.cos(a) * 72, 80 + math.sin(a) * 42, 5
end
function MUNDO.posEspacio(i)
    local P = PAISES[i]
    local x, y, tam = MUNDO.posCuerpo(P.espacio)
    if P.region then
        if P.region == 1 and #PAISES >= i + 1 and PAISES[i + 1].espacio == P.espacio then return x - 4, y + tam + 6 end
        if P.region == 2 then return x + 4, y + tam + 6 end
    end
    return x, y + tam + 6
end
function MUNDO.dibujarCuerpo(k)
    local x, y, tam = MUNDO.posCuerpo(k)
    local P
    for i = 1, #PAISES do if PAISES[i].espacio == k then P = PAISES[i]; break end end
    if k >= 16 then
        for a = 1, 4 do color({0.9, 0.5, 1}, 0.12 * a); love.graphics.circle("line", x, y, tam + a * 3 + math.sin(tiempo * 3 + a)) end
        for q = 1, 14 do local an = tiempo * 2 + q * 0.45; color(ARCOIRIS[q % 6 + 1], 0.7); rect(x + math.cos(an) * (tam + 6), y + math.sin(an) * (tam + 3), 1, 1) end
        setc(0, 0, 0); love.graphics.circle("fill", x, y, tam)
        return
    end
    color(P.zonas[1].tierra); love.graphics.circle("fill", x, y, tam)
    color(P.zonas[1].acento, 0.6); love.graphics.circle("fill", x - tam * 0.3, y - tam * 0.3, tam * 0.45)
    if k == 6 then color(P.zonas[1].acento); love.graphics.ellipse("line", x, y, tam + 5, 2) end
    if k == 5 then setc(0.8, 0.3, 0.2); love.graphics.ellipse("fill", x + 3, y + 3, 2, 1) end
end
function MUNDO.dibujarEspacio(sel, v)
    local centro = PAISES[sel].espacio >= 9
    setc(0.01, 0.01, 0.04); rect(0, 0, W, H)
    for k = 1, 90 do color(C.blanco, 0.25 + 0.3 * math.sin(tiempo * 1.5 + k * 1.7)); rect((k * 71) % W, 14 + (k * 37) % 124, 1, 1) end
    textoCentro(centro and "CENTRO DE LA GALAXIA" or "SISTEMA SOLAR", 5, 1, C.amarillo)
    local sd = din(save.dinero)
    texto(sd, W - textoAncho(sd) - 3, 5, 1, C.amarillo)
    ARTE.icono("moneda", W - textoAncho(sd) - 12, 4)
    local x0, y0 = 20, 80   -- de donde sale el cohete (la Tierra, o la orilla en el centro)
    if centro then
        for k = 1, 30 do color({0.6, 0.35, 0.9}, 0.06); love.graphics.circle("fill", 100 + math.cos(k) * k * 3, 80 + math.sin(k) * k * 1.6, 8) end
        texto("<- SISTEMA SOLAR", 3, 140, 1, C.gris)
        x0, y0 = 0, 80
    else
        color(C.amarillo, 0.25); love.graphics.circle("fill", 0, 80, 22 + math.sin(tiempo * 2))
        color(C.amarillo); love.graphics.circle("fill", 0, 80, 15)
        setc(0.2, 0.45, 0.95); love.graphics.circle("fill", 20, 80, 5); setc(0.25, 0.6, 0.3); rect(18, 78, 3, 2); rect(21, 81, 2, 2)
        texto("TIERRA", 6, 89, 1, C.gris)
        texto("CENTRO ->", W - textoAncho("CENTRO ->") - 3, 140, 1, C.gris)
    end
    -- rutas y planetas de esta vista
    local desde, hasta = centro and 9 or 1, centro and 16 or 8
    local px, py = x0, y0
    for k = desde, hasta do
        local x, y = MUNDO.posCuerpo(k)
        local primero
        for i = 1, #PAISES do if PAISES[i].espacio == k then primero = i; break end end
        if MUNDO.desbloqueado(primero) then color(C.amarillo, 0.7) else color(C.gris, 0.35) end
        for q = 1, 9 do local t = q / 10; rect(math.floor(px + (x - px) * t), math.floor(py + (y - py) * t), 1, 1) end
        px, py = x, y
    end
    for k = desde, hasta do MUNDO.dibujarCuerpo(k) end
    for i = 1, #PAISES do
        local P = PAISES[i]
        if P.espacio and P.espacio >= desde and P.espacio <= hasta then
            local x, y = MUNDO.posEspacio(i)
            local abierto = MUNDO.desbloqueado(i)
            if i == sel and math.floor(tiempo * 4) % 2 == 0 then color(C.blanco); rect(x - 4, y - 4, 9, 1); rect(x - 4, y + 4, 9, 1); rect(x - 4, y - 3, 1, 7); rect(x + 4, y - 3, 1, 7) end
            color(C.negro); rect(x - 2, y - 2, 5, 5)
            if i == MUNDO.pais then color(C.verde) elseif save.paises[i].visto then color(C.amarillo) elseif abierto then color(C.cian) else color(C.gris) end
            rect(x - 1, y - 1, 3, 3)
            if save.paises[i].medalla then color(C.amarillo); love.graphics.circle("fill", x + 5, y + 4, 2) end
        end
    end
    -- el cohete volando, o el robot donde estas
    if v then
        local x1, y1 = x0, y0
        if PAISES[v.desde].espacio and (PAISES[v.desde].espacio >= 9) == centro then x1, y1 = MUNDO.posEspacio(v.desde) end
        local x2, y2 = MUNDO.posEspacio(v.hasta)
        local t = math.min(1, v.t / 2.2)
        t = t * t * (3 - 2 * t)
        local x, y = x1 + (x2 - x1) * t, y1 + (y2 - y1) * t - math.sin(t * math.pi) * 18
        for q = 1, 6 do color((q % 2 == 0) and C.naranja or C.amarillo, 0.7 - q * 0.1); rect(math.floor(x - 1 + math.sin(q + tiempo * 30)), math.floor(y + 4 + q), 2, 2) end
        color(C.blanco); rect(math.floor(x - 1), math.floor(y - 3), 3, 7)
        color(C.rojo); rect(math.floor(x), math.floor(y - 5), 1, 2); rect(math.floor(x - 2), math.floor(y + 2), 1, 2); rect(math.floor(x + 2), math.floor(y + 2), 1, 2)
        color(C.cian); rect(math.floor(x), math.floor(y - 1), 1, 1)
    elseif PAISES[MUNDO.pais].espacio and (PAISES[MUNDO.pais].espacio >= 9) == centro then
        local x, y = MUNDO.posEspacio(MUNDO.pais)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(ARTE.img, ARTE.robot1, x - 4, y - 13 + math.floor(math.sin(tiempo * 4) + 0.5))
    end
    -- informacion del lugar elegido
    local P, pp = PAISES[sel], save.paises[sel]
    panel(3, 150, W - 6, 35, C.amarillo, C.panel, 0.96)
    if v then
        textoCentro("COHETE A " .. P.nombre .. "...", 154, 1, C.amarillo)
        textoCentro(P.desc[1], 164, 1, C.blanco)
        textoCentro(P.desc[2], 173, 1, C.blanco)
    else
        texto(sel .. ". " .. P.nombre, 8, 154, 1, C.amarillo)
        local abierto = MUNDO.desbloqueado(sel)
        local c = P.cohete
        local st, cst
        if sel == MUNDO.pais then st, cst = "AQUI ESTAS", C.verde
        elseif not abierto then st, cst = "BLOQUEADO", C.rojo
        elseif save.boletos[sel] then st, cst = "VUELO GRATIS", C.verde
        elseif c then st, cst = "COHETE", ((save.mat[c.nombre] or 0) >= c.n) and C.verde or C.rojo
        else st, cst = "BOLETO $" .. din(P.boleto), (save.dinero >= P.boleto) and C.amarillo or C.rojo end
        texto(st, W - 8 - textoAncho(st), 154, 1, cst)
        if not abierto then
            local a, b = MUNDO.pistaEspacio(sel)
            textoCentro(a, 164, 1, C.blanco); textoCentro(b, 173, 1, C.gris)
        elseif c and not save.boletos[sel] then
            textoCentro("EL COHETE NECESITA " .. c.n .. " " .. c.nombre, 164, 1, C.blanco)
            textoCentro("TIENES " .. (save.mat[c.nombre] or 0) .. ". SE GUARDAN AL VENDER", 173, 1, C.gris)
        else
            textoCentro(P.desc[1], 164, 1, C.blanco)
            local s, cs = P.desc[2], C.blanco
            local hondo = P.fondo + 6 + P.ultra.filas
            if sel == MUNDO.pais then s, cs = "RECORD " .. save.record .. " DE " .. hondo .. " M", C.cian
            elseif pp.visto then s, cs = "RECORD " .. pp.record .. " DE " .. hondo .. " M", C.cian end
            if pp.medalla then s = s .. " - MEDALLA!" end
            textoCentro(s, 173, 1, cs)
        end
    end
    if aviso.t > 0 and aviso.txt and estado == "mapa" then
        local w = math.min(W, textoAncho(aviso.txt) + 8)
        panel(math.floor((W - w) / 2), 136, w, 11, aviso.col, C.panel, 0.97)
        textoCentro(aviso.txt, 139, 1, aviso.col)
    end
    if v then botones({{"A", "LLEGAR YA"}}, 190)
    else botones({{"A", "VIAJAR"}, {"B", "SALIR"}, {"<>", "LUGAR"}}, 190) end
end

function dibujarMapaMundi()
    -- EL ESPACIO: si el lugar elegido es del espacio, se dibuja su propio mapa
    do
        local vv = MUNDO.vuelo
        local s = vv and vv.hasta or menu.pais or MUNDO.pais
        if PAISES[s] and PAISES[s].espacio then return MUNDO.dibujarEspacio(s, vv) end
    end
    setc(0.06, 0.08, 0.16); rect(0, 0, W, H)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(MUNDO.lienzoMapa, 0, MAPA_Y)
    -- cabecera
    local vis = 0
    for i = 1, #PAISES do if save.paises[i].visto then vis = vis + 1 end end
    texto("PAISES " .. vis .. "/" .. #PAISES, 3, 5, 1, C.cian)
    textoCentro("MAPA DEL MUNDO", 5, 1, C.amarillo)
    local sd = din(save.dinero)
    texto(sd, W - textoAncho(sd) - 3, 5, 1, C.amarillo)
    ARTE.icono("moneda", W - textoAncho(sd) - 12, 4)
    local v = MUNDO.vuelo
    local sel = v and v.hasta or menu.pais or MUNDO.pais
    -- rutas entre los paises (en orden) y los puntos
    -- for i = 1, #PAISES - 1 do   (antes; EL ESPACIO tiene su propio mapa)
    -- for i = 1, MUNDO.nTierra() - 1 do   (antes; el MUNDO PERDIDO esta al final de la lista: se salta el espacio)
    for i2 = 2, #PAISES do
        local P2 = PAISES[i2]
        local i = P2.desde or (i2 - 1)   -- MUNDO PERDIDO: su camino sale del lugar que lo abre
        if not P2.espacio and not PAISES[i].espacio then
        local x1, y1 = MUNDO.posPais(i)
        local x2, y2 = MUNDO.posPais(i2)
        local abierto = MUNDO.desbloqueado(i2)
        if abierto then color(C.amarillo, 0.75) else color(C.gris, 0.35) end
        if (P2.secreto or P2.dificil or P2.cueva) and not abierto then color(C.negro, 0) end   -- el camino al PAIS SECRETO no se ve
        for k = 1, 11 do
            local t = k / 12
            rect(math.floor(x1 + (x2 - x1) * t), math.floor(y1 + (y2 - y1) * t - math.sin(t * math.pi) * 8), 1, 1)
        end
        end
    end
    -- for i = 1, #PAISES do   (antes; EL ESPACIO tiene su propio mapa)
    -- for i = 1, MUNDO.nTierra() do   (antes, sin el MUNDO PERDIDO)
    for i = 1, #PAISES do if not PAISES[i].espacio then
        local x, y = MUNDO.posPais(i)
        local abierto = MUNDO.desbloqueado(i)
        if i == sel and math.floor(tiempo * 4) % 2 == 0 then color(C.blanco); rect(x - 4, y - 4, 9, 1); rect(x - 4, y + 4, 9, 1); rect(x - 4, y - 3, 1, 7); rect(x + 4, y - 3, 1, 7) end
        color(C.negro); rect(x - 2, y - 2, 5, 5)
        if i == MUNDO.pais then color(C.verde) elseif save.paises[i].visto then color(C.amarillo) elseif abierto then color(C.cian) else color(C.gris) end
        rect(x - 1, y - 1, 3, 3)
        if (PAISES[i].secreto or PAISES[i].dificil or PAISES[i].cueva) and not abierto then color(C.gris); rect(x - 1, y - 1, 3, 3); texto("?", x + 3, y - 9, 1, C.morado or C.gris)
        elseif not abierto then ARTE.icono("candado", x + 3, y - 10) end
        if save.paises[i].medalla then color(C.amarillo); love.graphics.circle("fill", x + 5, y + 4, 2) end   -- atravesaste el planeta aqui
        local sn = tostring(i)
        texto(sn, x - 4 - textoAncho(sn), y - 2, 1, (i == sel) and C.blanco or C.gris)
    end end
    -- el robot donde estas, o el avion volando
    if v then
        local x1, y1 = MUNDO.posPais(v.desde)
        local x2, y2 = MUNDO.posPais(v.hasta)
        local t = math.min(1, v.t / 2.2)
        t = t * t * (3 - 2 * t)
        local function punto(tt) return x1 + (x2 - x1) * tt, y1 + (y2 - y1) * tt - math.sin(tt * math.pi) * 22 end
        for k = 1, 8 do
            local px, py = punto(math.max(0, t - k * 0.025))
            color(C.blanco, 0.6 - k * 0.07); rect(math.floor(px), math.floor(py), 1, 1)
        end
        local x, y = punto(t)
        love.graphics.setColor(1, 1, 1, 1)
        if x2 >= x1 then love.graphics.draw(ARTE.img, ARTE.avion, math.floor(x - 4), math.floor(y - 4))
        else love.graphics.draw(ARTE.img, ARTE.avion, math.floor(x + 4), math.floor(y - 4), 0, -1, 1) end
    else
        local x, y = MUNDO.posPais(MUNDO.pais)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(ARTE.img, ARTE.robot1, x - 4, y - 13 + math.floor(math.sin(tiempo * 4) + 0.5))
    end
    -- informacion del pais elegido
    local P = PAISES[sel]
    local pp = save.paises[sel]
    panel(3, 150, W - 6, 35, C.amarillo, C.panel, 0.96)
    if v then
        textoCentro("VOLANDO A " .. P.nombre .. "...", 154, 1, C.amarillo)
        textoCentro(P.desc[1], 164, 1, C.blanco)
        textoCentro(P.desc[2], 173, 1, C.blanco)
    else
        -- texto(sel .. ". " .. P.nombre, 8, 154, 1, C.amarillo)   (antes)
        local escondido = (P.secreto or P.dificil or P.cueva) and not MUNDO.desbloqueado(sel)
        texto(sel .. ". " .. (escondido and "???" or P.nombre), 8, 154, 1, C.amarillo)
        local st, cst
        if sel == MUNDO.pais then st, cst = "AQUI ESTAS", C.verde
        elseif not MUNDO.desbloqueado(sel) then st, cst = "BLOQUEADO", C.rojo
        elseif save.boletos[sel] then st, cst = "VUELO GRATIS", C.verde
        else st, cst = "BOLETO $" .. din(P.boleto), (save.dinero >= P.boleto) and C.amarillo or C.rojo end
        texto(st, W - 8 - textoAncho(st), 154, 1, cst)
        if escondido and P.cueva then   -- CUEVA CORAZON: la pista
            local nc, tc = MUNDO.cuentaCorazones()
            textoCentro("LUGAR SECRETO: JUNTA LOS " .. tc, 164, 1, C.blanco)
            textoCentro("CORAZONES. TIENES " .. nc .. "/" .. tc, 173, 1, C.gris)
        elseif escondido and P.dificil then   -- MINA DIFICIL: la pista
            textoCentro("MODO DIFICIL: TERMINA TODO", 164, 1, C.blanco)
            textoCentro("EL PAIS SECRETO", 173, 1, C.gris)
        elseif escondido then   -- PAIS SECRETO: la pista para abrirlo
            textoCentro("PAIS SECRETO: PUNTA MAXI, TODAS", 164, 1, C.blanco)
            textoCentro("LAS MEJORAS Y CRUZA LA ZONA MAXI", 173, 1, C.gris)
        elseif not MUNDO.desbloqueado(sel) then
            -- local A = PAISES[sel - 1]   (antes; el MUNDO PERDIDO se abre desde su lugar "desde")
            local ia = P.desde or (sel - 1)
            local A = PAISES[ia]
            textoCentro("PARA IR: LLEGA A " .. A.zonas[5].nombre, 164, 1, C.blanco)
            textoCentro("EN " .. A.nombre .. ": " .. A.meta .. " M. TU RECORD: " .. MUNDO.recordDe(ia) .. " M", 173, 1, C.gris)
        else
            textoCentro(P.desc[1], 164, 1, C.blanco)
            local s, cs = P.desc[2], C.blanco
            local hondo = P.fondo + 6 + P.ultra.filas
            if sel == MUNDO.pais then s, cs = "RECORD " .. save.record .. " DE " .. hondo .. " M", C.cian
            elseif pp.visto then s, cs = "RECORD " .. pp.record .. " DE " .. hondo .. " M", C.cian end
            if pp.medalla then s = s .. " - MEDALLA!" end
            textoCentro(s, 173, 1, cs)
        end
    end
    if aviso.t > 0 and aviso.txt and estado == "mapa" then
        local w = math.min(W, textoAncho(aviso.txt) + 8)
        panel(math.floor((W - w) / 2), 136, w, 11, aviso.col, C.panel, 0.97)
        textoCentro(aviso.txt, 139, 1, aviso.col)
    end
    if v then botones({{"A", "LLEGAR YA"}}, 190)
    else botones({{"A", "VIAJAR"}, {"B", "SALIR"}, {"<>", "PAIS"}}, 190) end
end
end

local function dibujarPausa()
    color(C.negro, 0.72); rect(0, 0, W, H)
    -- texto("PAUSA", math.floor((W - textoAncho("PAUSA", 3)) / 2) + 1, 29, 3, C.negro)   (antes)
    -- textoCentro("PAUSA", 28, 3, C.amarillo)   (antes)
    -- (4.0) 6 opciones (con la FORJA) y el aviso del evento: todo un poco mas arriba
    texto("PAUSA", math.floor((W - textoAncho("PAUSA", 3)) / 2) + 1, 9, 3, C.negro)
    textoCentro("PAUSA", 8, 3, C.amarillo)
    local ev = MUNDO.V4.EV
    textoCentro(ev.textoAviso(), 26, 1, ev.activo() and ((math.floor(tiempo * 3) % 2 == 0) and C.rojo or C.amarillo) or C.gris)
    for i, op in ipairs(PAUSA_OPS) do
        local sel = i == menu.pausa
        local s = op
        if op == "SONIDO" then s = "SONIDO: " .. (save.sonido and "SI" or "NO") end
        if op == "SKIN" then s = MUNDO.V3.textoSkin() end   -- (3.0)
        if op == "LOGROS" then s = MUNDO.LG.textoMenu() end   -- (logros)
        if op == "FORJA" then s = MUNDO.V4.FJ.textoMenu() end   -- (4.0) "FORJA !" si ya puedes fabricar algo
        -- panel(40, 58 + (i - 1) * 20, 120, 16, sel and C.amarillo or C.oscuro, sel and C.oscuro or C.panel, 0.95)   (antes)
        -- textoCentro(s, 64 + (i - 1) * 20, 1, sel and C.amarillo or C.blanco)   (antes)
        -- (3.0) 4 opciones: un poco mas juntas para que no tapen la ayuda
        -- panel(40, 50 + (i - 1) * 16, 120, 14, sel and C.amarillo or C.oscuro, sel and C.oscuro or C.panel, 0.95)   (antes)
        -- textoCentro(s, 55 + (i - 1) * 16, 1, sel and C.amarillo or C.blanco)   (antes)
        -- (logros) 5 opciones (con LOGROS): todavia un poco mas juntas
        -- panel(40, 46 + (i - 1) * 13, 120, 12, sel and C.amarillo or C.oscuro, sel and C.oscuro or C.panel, 0.95)   (antes)
        -- textoCentro(s, 50 + (i - 1) * 13, 1, sel and C.amarillo or C.blanco)   (antes)
        panel(40, 36 + (i - 1) * 12, 120, 11, (sel and op == "FORJA") and C.naranja or (sel and C.amarillo or C.oscuro), sel and C.oscuro or C.panel, 0.95)   -- (4.0)
        textoCentro(s, 39 + (i - 1) * 12, 1, sel and C.amarillo or ((op == "FORJA") and C.naranja or C.blanco))
    end
    -- MUNDO.V3.dibujarTrofeos(114)   -- (3.0) cuantos DOOMSDAY sobreviviste   (antes)
    -- panel(6, 122, W - 12, 52, C.oscuro, C.panel, 0.9)   (antes)
    MUNDO.V3.dibujarTrofeos(110)   -- (4.0)
    panel(6, 119, W - 12, 60, C.oscuro, C.panel, 0.9)
    -- local ayuda = {"ABAJO: CAVAR   LADOS: CAVAR PARED", "ARRIBA O A: VOLAR CON LA HELICE",
    --         "B: DINAMITA   X: TELEPORTE", "L1: BOTIQUIN   R1: BIDON DE GAS", "VENDE EN LA TIENDA, CARGA GASOLINA"}   (antes: tabla nueva en cada cuadro)
    local ayuda = MUNDO.V3.AYUDA   -- (3.0)
    -- for k, s in ipairs(ayuda) do textoCentro(s, 126 + (k - 1) * 9, 1, (k == 5) and C.amarillo or C.gris) end   (antes)
    for k, s in ipairs(ayuda) do textoCentro(s, 123 + (k - 1) * 9, 1, (k == 5) and C.amarillo or ((k == 6) and C.naranja or C.gris)) end   -- (4.0) + los BLOQUES
    -- botones({{"A", "OK"}, {"START", "SEGUIR"}}, 186)   (antes: tablas nuevas en cada cuadro)
    botones(MUNDO.V4.BOT_PAUSA, 186)   -- (4.0)
end

-- ATRAVESASTE TODO EL PLANETA! el planeta con el tunel, el robot saliendo del otro lado y la medalla
function MUNDO.dibujarAtraveso()
    color(C.negro, 0.85); rect(0, 0, W, H)
    for k = 1, 30 do color(C.blanco, 0.4 + 0.4 * math.sin(tiempo * 3 + k)); rect((k * 53) % W, (k * 37) % 120, 1, 1) end
    local cx, cy, R = 100, 82, 30
    color({0.2, 0.45, 0.9}); love.graphics.circle("fill", cx, cy, R)
    color({0.25, 0.65, 0.3}); love.graphics.circle("fill", cx - 9, cy - 8, 11); love.graphics.circle("fill", cx + 12, cy + 9, 9)
    color({0.9, 0.5, 0.15}); love.graphics.circle("fill", cx, cy, 12)
    color({1, 0.9, 0.3}); love.graphics.circle("fill", cx, cy, 6)
    -- el tunel de arriba hasta abajo
    local t = math.min(1, (final.t or 0) / 1.5)
    color(C.negro); rect(cx - 1, cy - R, 3, math.floor(2 * R * t))
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(ARTE.img, ARTE.robot1, cx - 4, cy - R - 8 + math.floor(2 * R * t + 8 * t))
    for k = 1, 24 do
        local a = k * 0.8 + tiempo * 2
        local r = 38 + (k * 5 + tiempo * 30) % 40
        color(ARCOIRIS[k % 6 + 1]); rect(cx + math.cos(a) * r, cy + math.sin(a) * r * 0.8, 2, 2)
    end
    textoArcoiris("ATRAVESASTE", 10, 2, true)
    textoArcoiris("TODO EL PLANETA!", 26, 2, true)
    -- la medalla
    local mx, my = 168, 104
    color(C.rojo); love.graphics.polygon("fill", mx - 5, my - 14, mx - 1, my - 14, mx + 2, my - 4, mx - 2, my - 4)
    color(C.azul or {0.3, 0.5, 1}); love.graphics.polygon("fill", mx + 5, my - 14, mx + 1, my - 14, mx - 2, my - 4, mx + 2, my - 4)
    color(C.amarillo); love.graphics.circle("fill", mx, my + 2, 7)
    color({0.8, 0.55, 0.1}); love.graphics.circle("line", mx, my + 2, 5)
    color(C.blanco); rect(mx - 1, my - 1, 2, 2)
    if final.secreto then textoArcoiris("ABRISTE EL PAIS SECRETO!", 116, 1, true) end
    if final.fin then   -- terminaste MAXILANDIA: TERMINASTE EL JUEGO
        textoArcoiris("TERMINASTE EL JUEGO!", 116, 1, true)
    end
    textoCentro(final.nueva and "NUEVA MEDALLA: " .. PAISES[MUNDO.pais].nombre or "OTRA VEZ! MEDALLA DE " .. PAISES[MUNDO.pais].nombre, 124, 1, C.amarillo)
    textoCentro("+$" .. din((final.premio or 0)), 136, 2, C.amarillo)
    textoCentro("MEDALLAS DEL PLANETA: " .. (save.medallas or 0), 156, 1, C.cian)
    -- textoCentro("SALISTE DEL OTRO LADO!", 166, 1, C.verde)   (antes)
    if final.dificil then textoCentro("ABRISTE LA MINA DIFICIL!", 166, 1, C.rojo)
    else textoCentro("SALISTE DEL OTRO LADO!", 166, 1, C.verde) end
    if final.t > 2 then botones({{"A", "VOLVER ARRIBA"}}, 182) end
end

-- EL AGUJERO NEGRO: TERMINASTE EXCAVABOT!
function MUNDO.dibujarGalaxia()
    color(C.negro, 0.85); rect(0, 0, W, H)
    for k = 1, 70 do
        local a = k * 0.5 + tiempo * (0.5 + (k % 3) * 0.2)
        local r = 14 + (k * 5 + tiempo * 25) % 90
        color(ARCOIRIS[k % 6 + 1], 0.8); rect(100 + math.cos(a) * r, 95 + math.sin(a) * r * 0.5, 2, 2)
    end
    love.graphics.setColor(0, 0, 0); love.graphics.circle("fill", 100, 95, 12)
    textoArcoiris("TERMINASTE", 22, 3, true)
    textoArcoiris("EXCAVABOT!", 48, 3, true)
    textoCentro("VENCISTE AL AGUJERO NEGRO,", 122, 1, C.blanco)
    textoCentro("EL JEFE FINAL DE LA GALAXIA", 132, 1, C.blanco)
    textoCentro("+$" .. din((final.premio or 0)), 145, 2, C.amarillo)
    textoCentro("ERES EL MEJOR MINERO DEL UNIVERSO!", 164, 1, C.verde)
    if final.t > 2 then botones({{"A", "SEGUIR"}}, 180) end
end
local function dibujarFinal()
    if final.atraveso then return MUNDO.dibujarAtraveso() end
    if final.galaxia then return MUNDO.dibujarGalaxia() end
    color(C.negro, 0.75); rect(0, 0, W, H)
    for k = 1, 40 do
        local a = k * 0.6 + tiempo
        local r = 30 + (k * 7 + tiempo * 40) % 90
        color(ARCOIRIS[k % 6 + 1]); rect(100 + math.cos(a) * r, 90 + math.sin(a) * r, 2, 2)
    end
    textoArcoiris("LO LOGRASTE!", 40, 3, true)
    --[[ antes: siempre el corazon de la tierra y $25000
    textoCentro("ENCONTRASTE EL CORAZON", 80, 1, C.blanco)
    textoCentro("DE LA TIERRA", 90, 1, C.blanco)
    textoCentro("+$25000", 108, 2, C.amarillo)
    ]]
    -- PAISES: cada pais tiene su tesoro del fondo
    local P = PAISES[MUNDO.pais]
    textoCentro("ENCONTRASTE " .. P.tesoro[1], 80, 1, C.blanco)
    textoCentro(P.tesoro[2], 90, 1, C.blanco)
    textoCentro("+$" .. din((final.premio or 25000)), 108, 2, C.amarillo)
    -- textoCentro("CORAZONES ENCONTRADOS: " .. save.corazones, 130, 1, C.cian)   (antes)
    -- local nc, tc = MUNDO.cuentaCorazones()
    -- textoCentro("CORAZONES DE PAISES: " .. nc .. "/" .. tc, 130, 1, C.cian)   (antes: tambien salia en el espacio)
    if P.espacio then
        local nc, tc = MUNDO.cuentaCorazonesEspacio()
        textoCentro("CORAZONES DEL ESPACIO: " .. nc .. "/" .. tc, 130, 1, C.cian)
    else
        local nc, tc = MUNDO.cuentaCorazones()
        textoCentro("CORAZONES DE PAISES: " .. nc .. "/" .. tc, 130, 1, C.cian)
    end
    -- if MUNDO.pais < #PAISES then   (antes; el PAIS SECRETO no se abre asi)
    if P.espacio then   -- en el espacio no se habla de paises ni del aeropuerto
        if MUNDO.pais < #PAISES and PAISES[MUNDO.pais + 1].espacio and MUNDO.desbloqueado(MUNDO.pais + 1) then
            textoCentro("YA PUEDES IR A " .. PAISES[MUNDO.pais + 1].nombre .. "!", 142, 1, C.verde)
            textoCentro("VE AL COHETE", 152, 1, C.gris)
        else
            textoCentro("ERES EL MEJOR MINERO DEL ESPACIO!", 142, 1, C.verde)
        end
    elseif final.todos then   -- los 14 corazones: 3 secretos!
        textoArcoiris("JUNTASTE TODOS LOS CORAZONES!", 142, 1, true)
        textoCentro("SECRETOS: PUNTA, ROBOT Y CUEVA", 152, 1, C.rojo)
    elseif MUNDO.pais < #PAISES and MUNDO.desbloqueado(MUNDO.pais + 1) then
        textoCentro("YA PUEDES VIAJAR A " .. PAISES[MUNDO.pais + 1].nombre .. "!", 142, 1, C.verde)
        textoCentro("VE AL AEROPUERTO", 152, 1, C.gris)
    elseif MUNDO.pais >= MUNDO.POS[8] then   -- (antes: >= #PAISES - 1) de la ANTARTIDA en adelante
        textoCentro("ERES EL MEJOR MINERO DEL MUNDO!", 142, 1, C.verde)
    else
        textoCentro("PRUEBA UNA MINA NUEVA EN EL MENU", 142, 1, C.gris)
    end
    if final.t > 2 then botones({{"A", "SEGUIR"}}, 180) end
end

local function dibujarRescate()
    color(C.negro, math.min(0.6, rescate.t * 0.5)); rect(0, 0, W, H)
    panel(20, 74, 160, 30, C.rojo, C.panel, math.min(0.95, rescate.t))
    textoCentro(rescate.porque, 80, 1, C.rojo)
    textoCentro("LLEGA UN DRON DE RESCATE...", 92, 1, C.blanco)
end

-- =====================================================================
-- (2.0) ACTUALIZACION 2.0: COMBO MINERO, CAJAS SORPRESA, TURBO TALADRO y RADAR
-- (todo vive en MUNDO.V2: el archivo ya tiene casi 200 variables locales)
-- =====================================================================
MUNDO.V2 = {
    combo = 0, comboT = 0, comboGana = 0, comboVer = 0,   -- COMBO MINERO
    turboT = 0,                                           -- TURBO TALADRO
    radarT = 0, radarC = nil, radarR = nil, radarCol = C.cian,   -- RADAR: a donde apunta
    saludo = false,
    COLS_TITULO = {C.gris, C.naranja}, BOT_ELEGIR = {{"A", "ELEGIR"}}, BOT_TIENDA = {{"A", "COMPRAR"}, {"B", "SALIR"}, {"<>", "PESTANA"}},
    COLS_CAJA = {C.amarillo, C.naranja, C.blanco, C.cian},
    TXT_COMBO = {}, TXT_TURBO = {},                       -- textos ya armados (no se crean en cada cuadro)
}

-- COMBO MINERO: minerales seguidos (menos de 2.5 s entre uno y otro). Desde el X3 cada uno da dinero extra.
function MUNDO.V2.sumarCombo(mi)
    local V = MUNDO.V2
    if V.comboT > 0 then V.combo = V.combo + 1 else V.combo = 1; V.comboGana = 0 end
    V.comboT = 2.5
    if V.combo >= 3 then
        local extra = math.max(1, math.floor(mi.val * 0.1 * math.min(V.combo - 2, 10)))
        ganar(extra)
        V.comboGana = math.min(DIN_MAX, V.comboGana + extra)
        V.comboVer = 0.25   -- el letrero brinca
        if V.combo % 5 == 0 then
            sonar(SFX.moneda)
            avisar("COMBO X" .. V.combo .. "! SUPER MINERO!", C.naranja, 1.6)
            chispazo(j.x + 3, j.y, 10, ARCOIRIS)
        end
    end
end

-- CAJA SORPRESA: a veces, al cavar tierra o roca, sale una caja con un regalo
function MUNDO.V2.sorpresa(r, cx, cy)
    local m = r - SUP
    if m < 3 or rnd() > 1 / 140 then return end
    local V = MUNDO.V2
    -- el dinero depende de lo que valen los minerales de esta hondura (asi sirve en todos los paises)
    local mejor = 0
    for k = 1, #MIN do if m >= MIN[k].desde and MIN[k].val > mejor then mejor = MIN[k].val end end
    local paga = (PAISES[MUNDO.pais] and PAISES[MUNDO.pais].paga) or 1
    local x = rnd()
    local txt
    if x < 0.22 then
        V.turboT = 12
        txt = "TURBO TALADRO!"
    elseif x < 0.37 and (save.dinamita or 0) < 9 then
        save.dinamita = save.dinamita + 1
        txt = "+1 DINAMITA!"
    elseif x < 0.52 and j.gas < valorDe("tanque") * 0.9 then
        j.gas = valorDe("tanque")
        txt = "GASOLINA LLENA!"
    elseif x < 0.67 and j.vida < valorDe("blindaje") then
        j.vida = valorDe("blindaje")
        txt = "VIDA LLENA!"
    else
        local premio = math.floor((100 + mejor) * 3 * paga)
        ganar(premio)
        txt = "+$" .. din(premio)
    end
    avisar("CAJA SORPRESA: " .. txt, C.amarillo, 2.5)
    flotar("SORPRESA!", cx - 16, cy - 14, C.amarillo)
    chispazo(cx, cy, 18, V.COLS_CAJA)
    chispazo(cx, cy, 10, ARCOIRIS)
    sacudir(0.12, 0.35, C.amarillo)
    sonar(SFX.raro)
end

-- el tesoro mas valioso dentro del radio del RADAR (se busca 4 veces por segundo, no en cada cuadro)
function MUNDO.V2.buscarRadar()
    local V = MUNDO.V2
    V.radarC, V.radarR = nil, nil
    local rad = valorDe("radar") or 0
    if rad <= 0 or metros() < 1 then return end
    local c0, r0 = math.floor((j.x + 3) / T) + 1, math.floor((j.y + 3) / T) + 1
    local mejor, md = 0, 0
    for r = math.max(SUP + 1, r0 - rad), math.min(PROF, r0 + rad) do
        local fila = mapa[r]
        if fila then
            for c = math.max(1, c0 - rad), math.min(COLS, c0 + rad) do
                local ch = fila[c]
                local v = 0
                if ch == "c" then v = 1e15                     -- reliquia
                elseif ch == "h" then v = 1e14                 -- cofre eclipse
                elseif ch == "e" then v = 1e3                  -- geoda
                elseif ch == "o" then v = 60                   -- vasija
                else
                    local q = CUADRO[ch]
                    if q and q.mineral and MIN[q.mineral] then v = MIN[q.mineral].val end
                end
                if v > 0 then
                    local dc, dr = c - c0, r - r0
                    local d = dc * dc + dr * dr
                    if d > 0 and d <= rad * rad and (v > mejor or (v == mejor and d < md)) then
                        mejor, md = v, d
                        V.radarC, V.radarR = c, r
                    end
                end
            end
        end
    end
    if V.radarC then V.radarCol = (mejor >= 1e14) and C.amarillo or ((mejor >= 1e3) and C.rosa or C.cian) end
end

function MUNDO.V2.actualizar(dt)
    local V = MUNDO.V2
    if not V.saludo then
        V.saludo = true
        avisar("NUEVO V2.0: RADAR, COMBOS Y CAJAS SORPRESA!", C.cian, 4)
    end
    if V.comboT > 0 then
        V.comboT = V.comboT - dt
        if V.comboT <= 0 then V.combo = 0; V.comboGana = 0 end
    end
    V.comboVer = math.max(0, V.comboVer - dt)
    if V.turboT > 0 then
        V.turboT = V.turboT - dt
        if V.turboT <= 0 then V.turboT = 0; avisar("SE ACABO EL TURBO", C.gris, 1.2) end
    end
    V.radarT = V.radarT - dt
    if V.radarT <= 0 then V.radarT = 0.25; V.buscarRadar() end
end

-- la flecha del radar: gira alrededor del robot apuntando al tesoro, y el tesoro brilla si se ve
function MUNDO.V2.dibujarRadar()
    local V = MUNDO.V2
    if not V.radarC or rescate or final then return end
    local cx, cy = j.x + 3, j.y + 3 - camY
    local tx, ty = (V.radarC - 1) * T + 4, (V.radarR - 1) * T + 4 - camY
    local dx, dy = tx - cx, ty - cy
    local d = math.sqrt(dx * dx + dy * dy)
    if d < 1 then return end
    dx, dy = dx / d, dy / d
    local a = 0.55 + 0.45 * math.sin(tiempo * 6)
    local col = V.radarCol
    if d > 12 then
        local px, py = cx + dx * 9, cy + dy * 9
        color(C.negro, 0.5 * a)
        love.graphics.polygon("fill", px + dx * 4 + 0.5, py + dy * 4 + 0.5, px - dy * 3 + 0.5, py + dx * 3 + 0.5, px + dy * 3 + 0.5, py - dx * 3 + 0.5)
        color(col, a)
        love.graphics.polygon("fill", px + dx * 4, py + dy * 4, px - dy * 3, py + dx * 3, px + dy * 3, py - dx * 3)
    end
    -- el cuadro del tesoro brilla (si esta en la pantalla)
    if ty > -8 and ty < H + 8 then
        color(col, 0.35 + 0.4 * a)
        love.graphics.rectangle("line", tx - 4.5, ty - 4.5, T + 1, T + 1)
    end
end

-- COMBO y TURBO arriba a la izquierda (debajo de la barra)
function MUNDO.V2.dibujarHUD()
    local V = MUNDO.V2
    local y = 22
    if V.combo >= 2 and V.comboT > 0 then
        local s = V.TXT_COMBO[V.combo]
        if not s then s = "COMBO X" .. V.combo; V.TXT_COMBO[V.combo] = s end
        local col = (V.combo >= 10) and ARCOIRIS[math.floor(tiempo * 10) % 6 + 1] or ((V.combo >= 3) and C.naranja or C.blanco)
        textoSombra(s, 3, y - ((V.comboVer > 0) and 1 or 0), col)
        -- barrita del tiempo que queda para seguir el combo
        color(C.negro, 0.6); rect(3, y + 7, 30, 2)
        color(col); rect(3, y + 7, math.floor(30 * math.min(1, V.comboT / 2.5)), 2)
        y = y + 11
    end
    if V.turboT > 0 then
        local n = math.ceil(V.turboT)
        local s = V.TXT_TURBO[n]
        if not s then s = "TURBO " .. n; V.TXT_TURBO[n] = s end
        if V.turboT > 2 or math.floor(tiempo * 8) % 2 == 0 then
            textoSombra(s, 3, y, ARCOIRIS[math.floor(tiempo * 8) % 6 + 1])
        end
    end
end

function love.draw()
    love.graphics.setCanvas(canvas)
    love.graphics.clear(C.fondo[1], C.fondo[2], C.fondo[3], 1)
    -- la camara se dibuja en pixeles enteros (antes los cuadros temblaban medio pixel)
    local camReal = camY
    camY = math.floor(camY + 0.5)
    if estado == "jugando" or estado == "pausa" then
        dibujarMundo()
        dibujarHUD()
        if rescate then dibujarRescate() end
        if final then dibujarFinal() end
        if estado == "pausa" then dibujarPausa() end
    elseif estado == "tienda" then dibujarTienda()
    elseif estado == "titulo" then dibujarTitulo()
    elseif estado == "mapa" or estado == "vuelo" then dibujarMapaMundi()   -- PAISES
    end
    camY = camReal
    if FX.flash > 0 and estado == "jugando" then color(FX.flashCol, FX.flash * 0.45); rect(0, 0, W, H) end
    love.graphics.setCanvas()
    love.graphics.clear(0, 0, 0, 1)
    love.graphics.setColor(1, 1, 1, 1)
    if ARTE.lienzo then
        love.graphics.setCanvas(ARTE.lienzo)
        love.graphics.draw(canvas, 0, 0, 0, ARTE.k, ARTE.k)
        love.graphics.setCanvas()
        love.graphics.draw(ARTE.lienzo, offX, offY, 0, escala / ARTE.k, escala / ARTE.k)
    else
        love.graphics.draw(canvas, offX, offY, 0, escala, escala)
    end
end

-- =====================================================================
-- (3.0) ACTUALIZACION 3.0: EL DOOMSDAY (TERREMOTO GIGANTE), HORA DORADA, LLUVIA DE MONEDAS,
-- ESTRELLA MINERA, CASCO, TALADRO DOOMSDAY, SKINS DEL ROBOT y TROFEOS
-- (todo vive en MUNDO.V3: el archivo ya tiene casi 200 variables locales)
-- =====================================================================
MUNDO.V3 = {
    DURA = 45,                                  -- segundos que dura el DOOMSDAY
    MAX_ROCAS = 14, MAX_GRIETAS = 4, MAX_MONEDAS = 20,
    reloj = 0, proximo = 300 + rnd() * 240,     -- el DOOMSDAY llega despues de 5 a 9 minutos bajo tierra
    mini = 0, proxMini = 80 + rnd() * 60,       -- eventos chiquitos (HORA DORADA, LLUVIA DE MONEDAS)
    dd = nil,                                   -- el DOOMSDAY que esta pasando
    rocas = {}, grietas = {}, monedas = {}, libres = {},   -- (las tablas se reusan: nada de basura)
    doradaT = 0, lluviaT = 0, lluviaSig = 0, estrellaT = 0, valorMoneda = 10,
    gano = 0, ganoTxt = "", ganoTxt2 = nil,
    saludo = false, skinT = 0, skinsVistas = nil,
    TXT_NUM = {}, TXT_TROFEO = {}, TXT_SKIN = {},          -- textos ya armados (no se crean en cada cuadro)
    COLS_ROCA = {{0.45, 0.38, 0.32}, {0.6, 0.52, 0.42}, C.gris},
    COLS_LAVA = {C.naranja, C.rojo, C.amarillo},
    COLS_GAS = {C.verde, {0.65, 1, 0.5}, C.blanco},
    COLS_MONEDA = {C.amarillo, C.naranja, C.blanco},
    ROCA_OSC = {0.28, 0.23, 0.2}, ROCA_CLA = {0.62, 0.55, 0.47}, GAS_OSC = {0.15, 0.6, 0.25},
    -- (3.0) DOOMSITA y ESCENAS DE CINE
    cristales = {}, MAX_CRISTALES = 16, PRECIO_DS = 15, cine = nil,
    -- (3.0) ronda 2: METEORITO, BRASAS, LOGROS y textos guardados
    met = nil, BRASAS = {}, logrosVistos = nil, TXT_EV = {}, COLS_BRASA = {C.naranja, C.amarillo, C.rojo},
    COLS_DS = {{1, 0.15, 0.25}, {0.7, 0.2, 1}, {1, 0.6, 0.9}},
    -- el TRAJE AZUL del REY DEL FIN (antes era morado)
    AZUL = {0.12, 0.3, 0.78}, AZUL_CLA = {0.35, 0.6, 1}, AZUL_OSC = {0.05, 0.11, 0.32}, METAL = {0.72, 0.76, 0.84},
    -- lo que dice el REY DEL FIN (dos renglones grandes por cada frase)
    DICE_INI = {{"JA JA JA JA!", "SOY EL REY DEL FIN!"}, {"HA LLEGADO EL", "DOOMSDAY!"}, {"TU MINA VA A", "TEMBLAR!"}},
    DICE_FIN = {{"NOOOO!", "NO PUEDE SER!"}, {"UN ROBOTITO", "ME GANO..."}, {"VOLVERE EN EL", "OTRO DOOMSDAY!"}},
}

-- SKINS (colores del robot). Se cambian en la PAUSA. Cada una se abre con un reto.
MUNDO.V3.SKINS = {
    {nombre = "CLASICO",  col = {1, 1, 1},          pista = "",                        abierta = function() return true end},
    {nombre = "MENTA",    col = {0.6, 1, 0.7},      pista = "LLEGA A 50 METROS",       abierta = function() return (save.record or 0) >= 50 end},
    {nombre = "CIELO",    col = {0.6, 0.8, 1},      pista = "VENCE A 10 ENEMIGOS",     abierta = function() return (save.derrotados or 0) >= 10 end},
    {nombre = "SOMBRA",   col = {0.5, 0.5, 0.68},   pista = "LLEGA A 300 METROS",      abierta = function() return (save.record or 0) >= 300 end},
    {nombre = "DORADO",   col = {1, 0.85, 0.35},    pista = "GANA $1M EN TOTAL",       abierta = function() return (save.total or 0) >= 1000000 end},
    {nombre = "DOOMSDAY", doom = true,              pista = "SOBREVIVE A 1 DOOMSDAY",  abierta = function() return (save.doomsday or 0) >= 1 end},
    {nombre = "ARCOIRIS", arcoiris = true,          pista = "SOBREVIVE A 3 DOOMSDAY",  abierta = function() return (save.doomsday or 0) >= 3 end},
}

-- CASCO (mejora nueva de la tienda): las rocas y grietas del DOOMSDAY te quitan menos vida
-- (al final de la lista: la SUERTE sigue siendo la numero 7; secreto = 1: no se pide para el PAIS SECRETO)
MEJORAS[#MEJORAS + 1] = {id = "casco", nombre = "CASCO", precios = {0, 5000, 40000, 300000},
    val = {0, 20, 40, 60}, txt = "EL DOOMSDAY TE QUITA MENOS VIDA", fmt = "-%d%% DE DANO", secreto = 1,
    nombres = {"SIN CASCO", "CASCO", "CASCO DE ACERO", "CASCO DOOMSDAY"}}
MUNDO.MEJ.casco = MEJORAS[#MEJORAS]
-- TALADRO DOOMSDAY (premio secreto): no se compra, es tuyo al sobrevivir el primer DOOMSDAY.   (antes)
-- (3.0) ahora se COMPRA con 15 DOOMSITA (el cristal que sale en el DOOMSDAY). Si ya lo tenias, sigue siendo tuyo.
-- Al final de la lista de puntas: las partidas guardadas no se mueven.
-- PUNTAS[#PUNTAS + 1] = {id = "doomsday", nombre = "TALADRO DOOMSDAY", precio = 0, col = {0.95, 0.12, 0.08}, secreta = true, doomsday = true,
--     txt = "SECRETA: FUEGO, IMAN, ANCHA, TURBO Y LASER"}   (antes)
PUNTAS[#PUNTAS + 1] = {id = "doomsday", nombre = "TALADRO DOOMSDAY", precio = 0, col = {0.95, 0.12, 0.08}, secreta = true, doomsday = true,
    doomsita = MUNDO.V3.PRECIO_DS, txt = "DOOMSITA: FUEGO, IMAN, ANCHA, TURBO, LASER"}
MUNDO.V3.TXT_PRECIO_DS = MUNDO.V3.PRECIO_DS .. " DOOMSITA"
for _, k in ipairs({"fuego", "iman", "ancha", "turbo", "laser"}) do PODERES[k].doomsday = true end
RAPIDEZ_PUNTA.doomsday = 0.45
FUERZA_PUNTA.doomsday = 1
-- la PAUSA tiene una opcion nueva: SKIN
table.insert(PAUSA_OPS, 3, "SKIN")

-- el mejor mineral que sale a esta hondura (asi los premios sirven en todos los paises)
function MUNDO.V3.mejorMineral()
    local m = math.max(metros(), 20)
    local mejor = 0
    for k = 1, #MIN do if m >= MIN[k].desde and MIN[k].val > mejor then mejor = MIN[k].val end end
    return mejor
end

-- una tabla de la bodega (para rocas, monedas y grietas)
function MUNDO.V3.tabla(lista)
    local t = table.remove(MUNDO.V3.libres) or {}
    lista[#lista + 1] = t
    return t
end
function MUNDO.V3.quitar(lista, i)
    local t, n = lista[i], #lista
    lista[i] = lista[n]; lista[n] = nil
    local L = MUNDO.V3.libres
    L[#L + 1] = t
end
function MUNDO.V3.limpiar(lista)
    for i = #lista, 1, -1 do MUNDO.V3.quitar(lista, i) end
end

-- ---------------------------------------------------------------- el DOOMSDAY
function MUNDO.V3.forzarDoomsday()
    local V = MUNDO.V3
    if V.dd then return end
    -- V.dd = {t = V.DURA, intro = 3, rocaT = 3, grietaT = 4, pais = MUNDO.pais, bip = 6, fase = "cuenta"}   (antes)
    V.dd = {t = V.DURA, intro = 0, rocaT = 1.5, grietaT = 3, pais = MUNDO.pais, bip = 6, fase = "cuenta"}
    V.empezarCine("ini")   -- (3.0) ESCENA DE CINE: el REY DEL FIN habla
    V.doradaT, V.lluviaT = 0, 0
    V.limpiar(V.monedas)
    V.reloj = 0
    sonar(V.sirena)
    sacudir(0.6, 0.7, C.rojo)
    avisar("!! DOOMSDAY !! UN TERREMOTO GIGANTE!", C.rojo, 4)
end

function MUNDO.V3.perder()
    local V = MUNDO.V3
    if V.dd then
        V.dd = nil
        V.limpiar(V.rocas); V.limpiar(V.grietas)
    end
    V.cine = nil   -- (3.0)
end

-- (x, oy: el REY DEL FIN la avienta desde donde esta)
function MUNDO.V3.soltarRoca(x, oy)
    local V = MUNDO.V3
    if #V.rocas >= V.MAX_ROCAS then return end
    local ox = MUNDO.camX or 0
    if not x then
        if rnd() < 0.4 then x = j.x + 3 + rnd(-20, 20) else x = ox + rnd(8, W - 8) end
    end
    local r = V.tabla(V.rocas)
    r.x = math.max(4, math.min(COLS * T - 4, x))
    r.oy = oy or 22
    r.y, r.vy, r.espera, r.tam = camY + r.oy, 0, oy and 0.3 or 0.8, rnd(5, 7)
end

function MUNDO.V3.abrirGrieta()
    local V = MUNDO.V3
    if #V.grietas >= V.MAX_GRIETAS then return end
    local c0, r0 = math.floor((j.x + 3) / T) + 1, math.floor((j.y + 3) / T) + 1
    for k = 1, 12 do
        local c, r = c0 + rnd(-7, 7), r0 + rnd(-3, 3)
        if c >= 1 and c <= COLS and r >= 2 and r < PROF and c ~= c0 and PASA[letra(c, r)] and solido(c, r + 1)
            and not enCuartoPuesto(r) then
            local g = V.tabla(V.grietas)
            g.x, g.y, g.t, g.lava = (c - 1) * T, r * T, 0, rnd() < 0.5
            return
        end
    end
end

function MUNDO.V3.danoDoom(k)
    local casco = valorDe("casco") or 0
    return math.max(2, math.floor(valorDe("blindaje") * k * (1 - casco / 100)))
end

function MUNDO.V3.ganarDoom()
    local V = MUNDO.V3
    -- local rey = V.dd and V.dd.fase == "rey"   (antes)
    local rey = V.dd and (V.dd.fase == "rey" or V.dd.fase == "fin")   -- (3.0) fin: la escena de cine del final
    V.perder()
    save.doomsday = math.min(9999, (save.doomsday or 0) + 1)
    local premio = (150 + V.mejorMineral()) * 60
    if rey then premio = premio * 3 end   -- venciste al REY DEL FIN: premio todavia mas grande
    ganar(premio)
    j.vida = valorDe("blindaje")
    j.gas = math.max(j.gas, valorDe("tanque") * 0.6)
    save.dinamita = math.min(9, (save.dinamita or 0) + 3)
    V.ganoTxt = "+$" .. din(premio) .. "  +3 DINAMITAS"
    V.ganoTxt2 = nil
    --[[ (antes) el TALADRO DOOMSDAY era regalo del primer DOOMSDAY
    if not save.puntas.doomsday then
        save.puntas.doomsday = true
        V.ganoTxt2 = "NUEVO: TALADRO Y SKIN DOOMSDAY!"
    end
    ]]
    -- (3.0) el REY DEL FIN suelta DOOMSITA: 5 al instante y 4 que caen junto a ti
    local ds = rey and 5 or 2
    save.doomsita = math.min(99999, (save.doomsita or 0) + ds)
    save.dsTotal = math.min(9999999, (save.dsTotal or 0) + ds)   -- (3.0) LOGROS
    for k = 1, 4 do V.soltarCristal(j.x + 3 + rnd(-24, 24), j.y - 30 - k * 6) end
    V.ganoTxt2 = "+" .. ds .. " DOOMSITA!  (TIENES " .. save.doomsita .. ")"
    if save.doomsday == 1 then V.ganoTxt2 = "+" .. ds .. " DOOMSITA Y SKIN DOOMSDAY!" end
    V.gano = 5.5
    V.ganoRey = rey
    sonar(SFX.reliquia)
    sacudir(0.25, 0.8, C.amarillo)
    chispazo(j.x + 3, j.y, 25, ARCOIRIS)
    chispazo(j.x + 3, j.y, 15, V.COLS_MONEDA, 2)
    guardar()
end

function MUNDO.V3.actualizarDoom(dt)
    local V = MUNDO.V3
    local d = V.dd
    if d.pais ~= MUNDO.pais then V.perder(); return end   -- viajaste: el terremoto se queda alla
    d.intro = math.max(0, d.intro - dt)
    temblor = math.max(temblor, 0.12)   -- la mina se sacude suave todo el tiempo
    V.moverBrasas(dt)   -- (3.0) BRASAS
    if V.cine then V.actualizarCine(dt); return end   -- (3.0) en la escena de cine todo espera
    if d.fase == "rey" then
        V.actualizarRey(dt)
        if not V.dd then return end
    else
        d.t = d.t - dt
        local n = math.ceil(d.t)
        if n < d.bip and n <= 5 then d.bip = n; sonar(SFX.alarma) end
        if d.t <= 0 then V.llegaRey(); return end
        d.rocaT = d.rocaT - dt
        if d.rocaT <= 0 then
            d.rocaT = (d.t < 15) and (0.45 + rnd() * 0.35) or (0.6 + rnd() * 0.45)   -- al final caen mas
            V.soltarRoca()
        end
    end
    d.grietaT = d.grietaT - dt
    if d.grietaT <= 0 then d.grietaT = (d.fase == "rey" and 3 or 1.8) + rnd() * 1.2; V.abrirGrieta() end
end

-- ---------------------------------------------------------------- EL REY DEL FIN (jefe final del DOOMSDAY)
-- un robot rey gigante de metal morado oscuro, con corona dorada de picos y ojos rojos.   (antes)
-- (3.0) ahora con TRAJE AZUL: armadura azul con detalles de metal plateado, corona dorada y ojos rojos.
-- Baja al final de la cuenta, flota sobre ti y te avienta rocas. Se cansa poco a poco
-- (si aguantas 22 segundos se va derrotado) y la DINAMITA le baja mucha vida.
function MUNDO.V3.llegaRey()
    local V = MUNDO.V3
    local d = V.dd
    d.fase = "rey"
    d.rey = {x = j.x + 3, y = -40, hp = 100, t = 0, tiro = 2, flash = 0}
    avisar("EL REY DEL FIN BAJO! AGUANTA O USA DINAMITA", C.azul, 3.5)   -- (3.0) traje azul (antes C.morado)
    sonar(V.sirena)
    sacudir(0.5, 0.5, C.azul)
end
function MUNDO.V3.actualizarRey(dt)
    local V = MUNDO.V3
    local R = V.dd.rey
    R.t = R.t + dt
    R.flash = math.max(0, R.flash - dt)
    R.y = R.y + (44 - R.y) * math.min(1, dt * 2)            -- baja hasta arriba de la pantalla
    local ox = MUNDO.camX or 0
    -- local meta = j.x + 3 + math.sin(R.t * 0.9) * 40   (antes)
    local meta = j.x + 3 + math.sin(R.t * (R.furia and 1.4 or 0.9)) * 40   -- flota sobre ti, de lado a lado (3.0: mas rapido en FURIA)
    meta = math.max(ox + 20, math.min(ox + W - 20, meta))
    R.x = R.x + (meta - R.x) * math.min(1, dt * 1.2)
    R.hp = R.hp - dt * 100 / 22                              -- se cansa: en 22 segundos se va
    -- (3.0) REY EN FURIA: con media vida se enoja (brilla rojo, se mueve mas rapido y avienta 3 rocas en abanico)
    if R.hp < 50 and not R.furia then
        R.furia = true
        avisar("EL REY SE ENOJO! ESQUIVA EL ABANICO", C.rojo, 3)
        sacudir(0.4, 0.5, C.rojo)
        sonar(V.voz or SFX.golpe)
    end
    if R.t > 2 then
        R.tiro = R.tiro - dt
        if R.tiro <= 0 then
            -- R.tiro = 1 + rnd() * 0.5   (antes)
            -- V.soltarRoca(R.x + rnd(-6, 6), math.floor(R.y) + 30)   (antes)
            if R.furia then
                R.tiro = 1.5 + rnd() * 0.4   -- mas rocas, pero con mas tiempo para esquivarlas
                for k = -1, 1 do V.soltarRoca(R.x + k * 16, math.floor(R.y) + 30) end
            else
                R.tiro = 1 + rnd() * 0.5
                V.soltarRoca(R.x + rnd(-6, 6), math.floor(R.y) + 30)
            end
            sonar(SFX.golpe)
        end
    end
    if R.hp <= 0 then
        chispazo(R.x, camY + R.y + 15, 30, ARCOIRIS)
        sacudir(0.4, 0.8, C.blanco)
        -- V.ganarDoom()   (antes)
        -- (3.0) ESCENA DE CINE del final: el REY DEL FIN habla y se va; luego el premio
        V.dd.fase = "fin"
        V.limpiar(V.rocas); V.limpiar(V.grietas)
        for k = 1, 3 do V.soltarCristal(R.x + rnd(-12, 12), camY + R.y + 20) end
        V.empezarCine("fin")
    end
end
-- la DINAMITA tambien le pega al REY DEL FIN (se engancha a la explosion de siempre)
MUNDO.V3.explotarBase = explotar
explotar = function(dn)
    MUNDO.V3.explotarBase(dn)
    local d = MUNDO.V3.dd
    if d and d.fase == "rey" and d.rey then
        local R = d.rey
        local dx, dy = dn.x - R.x, (dn.y - camY) - (R.y + 15)
        if dx * dx + dy * dy < 50 * 50 then
            R.hp = R.hp - 25; R.flash = 0.25
            avisar("LE PEGASTE AL REY DEL FIN!", C.amarillo, 1.5)
        end
    end
end

-- dibujo del REY DEL FIN con rectangulos y circulos (cx, y: centro de arriba; s: tamano)
--[[ (antes) el REY DEL FIN morado
function MUNDO.V3.dibujarReyMorado(cx, y, s, flash)
    local g = love.graphics
    g.push()
    g.translate(math.floor(cx), math.floor(y))
    g.scale(s, s)
    local k = flash and 1 or 0
    local brillo = 0.6 + 0.4 * math.sin(tiempo * 8)
    -- corona dorada de picos
    g.setColor(1, 0.8, 0.2)
    g.rectangle("fill", -8, 0, 16, 3)
    for p = 0, 4 do g.polygon("fill", -8 + p * 3.5, 0, -6 + p * 3.5, -4, -4.5 + p * 3.5, 0) end
    g.setColor(1, 0.25, 0.3); g.rectangle("fill", -1, 1, 2, 1)
    -- cabeza
    g.setColor(0.22 + k, 0.12 + k, 0.32 + k); g.rectangle("fill", -7, 3, 14, 10)
    g.setColor(0.1, 0.05, 0.15); g.rectangle("fill", -6, 6, 12, 4)
    g.setColor(1, 0.1, 0.1, 0.35 * brillo); g.circle("fill", -3, 8, 2.6, 10); g.circle("fill", 3, 8, 2.6, 10)
    g.setColor(1, 0.15 + 0.2 * brillo, 0.1); g.circle("fill", -3, 8, 1.3, 8); g.circle("fill", 3, 8, 1.3, 8)
    -- cuello, cuerpo, hombros y brazos
    g.setColor(0.12, 0.06, 0.18); g.rectangle("fill", -3, 13, 6, 2)
    g.setColor(0.22 + k, 0.12 + k, 0.32 + k); g.rectangle("fill", -11, 15, 22, 13)
    g.setColor(0.36, 0.2, 0.48); g.rectangle("fill", -11, 15, 22, 2)
    g.setColor(0.12, 0.06, 0.18); g.rectangle("fill", -15, 15, 5, 6); g.rectangle("fill", 10, 15, 5, 6)
    g.setColor(0.22 + k, 0.12 + k, 0.32 + k); g.rectangle("fill", -14, 21, 4, 8); g.rectangle("fill", 10, 21, 4, 8)
    g.setColor(0.55, 0.55, 0.62); g.rectangle("fill", -15, 28, 6, 4); g.rectangle("fill", 9, 28, 6, 4)
    -- joya dorada en el pecho
    g.setColor(1, 0.8, 0.2); g.polygon("fill", 0, 18, 3, 21, 0, 24, -3, 21)
    g.setColor(1, 0.2, 0.2, brillo); g.circle("fill", 0, 21, 1, 6)
    -- piernas
    g.setColor(0.12, 0.06, 0.18); g.rectangle("fill", -8, 28, 6, 5); g.rectangle("fill", 2, 28, 6, 5)
    g.pop()
end
]]
-- (3.0) el REY DEL FIN con TRAJE AZUL
function MUNDO.V3.dibujarRey(cx, y, s, flash)
    local g = love.graphics
    local V = MUNDO.V3
    g.push()
    g.translate(math.floor(cx), math.floor(y))
    g.scale(s, s)
    local k = flash and 1 or 0
    local A, AC, AO, M = V.AZUL, V.AZUL_CLA, V.AZUL_OSC, V.METAL
    local brillo = 0.6 + 0.4 * math.sin(tiempo * 8)
    -- capa azul oscura detras
    g.setColor(AO[1], AO[2], AO[3]); g.polygon("fill", -12, 15, 12, 15, 15, 33, -15, 33)
    -- corona dorada de picos
    g.setColor(1, 0.8, 0.2)
    g.rectangle("fill", -8, 0, 16, 3)
    for p = 0, 4 do g.polygon("fill", -8 + p * 3.5, 0, -6 + p * 3.5, -4, -4.5 + p * 3.5, 0) end
    g.setColor(1, 0.25, 0.3); g.rectangle("fill", -1, 1, 2, 1)
    -- casco azul con orilla de metal
    g.setColor(A[1] + k, A[2] + k, A[3] + k); g.rectangle("fill", -7, 3, 14, 10)
    g.setColor(M[1], M[2], M[3]); g.rectangle("fill", -7, 3, 14, 1); g.rectangle("fill", -8, 6, 1, 5); g.rectangle("fill", 7, 6, 1, 5)
    g.setColor(0.03, 0.05, 0.14); g.rectangle("fill", -6, 6, 12, 4)
    g.setColor(1, 0.1, 0.1, 0.35 * brillo); g.circle("fill", -3, 8, 2.6, 10); g.circle("fill", 3, 8, 2.6, 10)
    g.setColor(1, 0.15 + 0.2 * brillo, 0.1); g.circle("fill", -3, 8, 1.3, 8); g.circle("fill", 3, 8, 1.3, 8)
    g.setColor(M[1], M[2], M[3]); g.rectangle("fill", -2, 11, 4, 1)   -- rejilla de la boca
    -- cuello, armadura del pecho, hombreras de metal y brazos azules
    g.setColor(M[1] * 0.6, M[2] * 0.6, M[3] * 0.6); g.rectangle("fill", -3, 13, 6, 2)
    g.setColor(A[1] + k, A[2] + k, A[3] + k); g.rectangle("fill", -11, 15, 22, 13)
    g.setColor(AC[1], AC[2], AC[3]); g.rectangle("fill", -11, 15, 22, 2); g.rectangle("fill", -9, 19, 2, 7); g.rectangle("fill", 7, 19, 2, 7)
    g.setColor(M[1], M[2], M[3]); g.rectangle("fill", -11, 26, 22, 2)   -- cinturon de metal
    g.setColor(M[1], M[2], M[3]); g.rectangle("fill", -16, 14, 6, 6); g.rectangle("fill", 10, 14, 6, 6)
    g.setColor(1, 1, 1, 0.6); g.rectangle("fill", -15, 14, 4, 1); g.rectangle("fill", 11, 14, 4, 1)
    g.setColor(A[1] + k, A[2] + k, A[3] + k); g.rectangle("fill", -14, 20, 4, 8); g.rectangle("fill", 10, 20, 4, 8)
    g.setColor(M[1], M[2], M[3]); g.rectangle("fill", -15, 28, 6, 4); g.rectangle("fill", 9, 28, 6, 4)
    -- joya dorada en el pecho
    g.setColor(1, 0.8, 0.2); g.polygon("fill", 0, 18, 3, 21, 0, 24, -3, 21)
    g.setColor(1, 0.2, 0.2, brillo); g.circle("fill", 0, 21, 1, 6)
    -- piernas azules con botas de metal
    g.setColor(AO[1], AO[2], AO[3]); g.rectangle("fill", -8, 28, 6, 3); g.rectangle("fill", 2, 28, 6, 3)
    g.setColor(M[1], M[2], M[3]); g.rectangle("fill", -8, 31, 6, 2); g.rectangle("fill", 2, 31, 6, 2)
    g.pop()
end

-- rocas que caen, grietas de lava y gas, y monedas
function MUNDO.V3.actualizarCosas(dt)
    local V = MUNDO.V3
    local jx, jy = j.x + 3, j.y + 3.5
    local rs = V.rocas
    for i = #rs, 1, -1 do
        local r = rs[i]
        local fuera = false
        if r.espera > 0 then
            r.espera = r.espera - dt
            r.y = camY + (r.oy or 22)          -- primero avisa arriba de la pantalla
        else
            r.vy = math.min(230, r.vy + 260 * dt)
            r.y = r.y + r.vy * dt
            local h = r.tam / 2
            if not rescate and math.abs(r.x - jx) < h + 3 and math.abs(r.y - jy) < h + 3.5 then
                danar(V.danoDoom(0.07), "UNA ROCA TE CAYO ENCIMA!")
                chispazo(r.x, r.y, 8, V.COLS_ROCA)
                fuera = true
            elseif r.y > j.y - 2 and solido(math.floor(r.x / T) + 1, math.floor((r.y + h) / T) + 1) then
                chispazo(r.x, r.y, 5, V.COLS_ROCA)   -- se rompe contra el piso
                if rnd() < 0.3 then V.soltarCristal(r.x, r.y - 3) end   -- (3.0) a veces sale DOOMSITA
                fuera = true
            elseif r.y > camY + H + 10 then fuera = true end
        end
        if fuera then V.quitar(rs, i) end
    end
    local gs = V.grietas
    for i = #gs, 1, -1 do
        local g = gs[i]
        g.t = g.t + dt
        if g.t > 2.9 then V.quitar(gs, i)
        elseif g.t > 1.3 then   -- ERUPCION: una columna de lava o gas de 3 cuadros
            if rnd() < 0.5 then
                particula(g.x + 2 + rnd() * 4, g.y - rnd() * 24, rnd(-10, 10), -40, 0.4, g.lava and V.COLS_LAVA[rnd(3)] or V.COLS_GAS[rnd(3)])
            end
            if not rescate and jx > g.x - 1 and jx < g.x + T + 1 and jy > g.y - 26 and jy < g.y + 2 then
                if g.lava and tienePoder("fuego") then
                    -- con poder de FUEGO la lava no te quema
                else
                    if j.inv <= 0 then j.vy = -110 end
                    danar(V.danoDoom(g.lava and 0.08 or 0.05), g.lava and "LA LAVA TE QUEMO!" or "GAS! CUIDADO")
                end
            end
        end
    end
    V.actualizarCristales(dt, jx, jy)   -- (3.0) DOOMSITA
    local ms = V.monedas
    for i = #ms, 1, -1 do
        local m = ms[i]
        m.vida = m.vida - dt
        if not m.quieta then
            m.vy = math.min(120, m.vy + 200 * dt)
            local ny = m.y + m.vy * dt
            if m.y > j.y - 4 and solido(math.floor(m.x / T) + 1, math.floor((ny + 2) / T) + 1) then m.quieta = true else m.y = ny end
        end
        if not rescate and math.abs(m.x - jx) < 6 and math.abs(m.y - jy) < 7 then
            ganar(V.valorMoneda)
            sonar(SFX.moneda)
            chispazo(m.x, m.y, 3, V.COLS_MONEDA)
            V.quitar(ms, i)
        elseif m.vida <= 0 or m.y > camY + H + 8 then V.quitar(ms, i) end
    end
end

-- ---------------------------------------------------------------- eventos chiquitos
function MUNDO.V3.horaDorada()
    MUNDO.V3.doradaT = 25
    avisar("HORA DORADA! LOS MINERALES DAN EL DOBLE", C.amarillo, 3)
    sonar(SFX.raro)
end
function MUNDO.V3.lluvia()
    local V = MUNDO.V3
    V.lluviaT, V.lluviaSig = 12, 0
    V.valorMoneda = 20 + V.mejorMineral()
    avisar("LLUVIA DE MONEDAS! JUNTALAS", C.amarillo, 3)
    sonar(SFX.raro)
end
function MUNDO.V3.estrella()
    MUNDO.V3.estrellaT = 10
    MUNDO.V2.turboT = math.max(MUNDO.V2.turboT, 10)
end

function MUNDO.V3.revisarSkins(callado)
    local V = MUNDO.V3
    if not V.skinsVistas then V.skinsVistas = {}; callado = true end
    for i, s in ipairs(V.SKINS) do
        if not V.skinsVistas[i] and s.abierta() then
            V.skinsVistas[i] = true
            if not callado then avisar("NUEVA SKIN: " .. s.nombre .. "! CAMBIALA EN PAUSA", C.cian, 3.5); sonar(SFX.compra) end
        end
    end
end
function MUNDO.V3.siguienteSkin()
    local V = MUNDO.V3
    local n = #V.SKINS
    local i = math.max(1, math.min(n, save.skin or 1))
    for k = 1, n do
        local s = (i + k - 1) % n + 1
        if V.SKINS[s].abierta() then save.skin = s; break end
    end
    -- cual sigue por abrir (para que sepas que hacer)
    for _, s in ipairs(V.SKINS) do
        if not s.abierta() then avisar("SIGUIENTE SKIN: " .. s.pista, C.gris, 2.5); return end
    end
end
function MUNDO.V3.textoSkin()
    local V = MUNDO.V3
    local i = math.max(1, math.min(#V.SKINS, save.skin or 1))
    local s = V.TXT_SKIN[i]
    if not s then s = "SKIN: " .. V.SKINS[i].nombre; V.TXT_SKIN[i] = s end
    return s
end
-- el color del robot (se llama al dibujarlo)
function MUNDO.V3.tintar()
    local V = MUNDO.V3
    if V.estrellaT > 0 then
        local c = ARCOIRIS[math.floor(tiempo * 14) % #ARCOIRIS + 1]
        love.graphics.setColor(0.5 + 0.5 * c[1], 0.5 + 0.5 * c[2], 0.5 + 0.5 * c[3], 1)
        return
    end
    local i = save.skin or 1
    local s = V.SKINS[i]
    if i == 1 or not s then return end
    if s.doom then
        local k = 0.6 + 0.4 * math.sin(tiempo * 6)
        love.graphics.setColor(1, 0.2 + 0.2 * k, 0.15 * k, 1)
    elseif s.arcoiris then
        local c = ARCOIRIS[math.floor(tiempo * 6) % #ARCOIRIS + 1]
        love.graphics.setColor(0.4 + 0.6 * c[1], 0.4 + 0.6 * c[2], 0.4 + 0.6 * c[3], 1)
    else
        love.graphics.setColor(s.col[1], s.col[2], s.col[3], 1)
    end
end

-- ---------------------------------------------------------------- cada cuadro (va despues del 2.0)
function MUNDO.V3.actualizar(dt)
    local V = MUNDO.V3
    if not V.saludo then
        V.saludo = true
        -- avisar("NUEVO V3.0: DOOMSDAY Y EL REY DEL FIN!", C.rojo, 4)   (antes)
        -- avisar("NUEVO: LOGROS Y TEXTURAS NUEVAS!", C.amarillo, 4)   -- (logros) (texturas) las novedades   (antes)
        -- (4.0) "NUEVO 4.0: CHOQUE DE PLANETAS, FORJA Y COBRE ESPECIAL!" no cabe en un letrero: va en dos
        avisar("NUEVO 4.0: CHOQUE DE PLANETAS!", C.naranja, 4)
        MUNDO.V4.aviso2 = 4
        V.revisarSkins(true)
        V.revisarLogros(true)   -- (3.0)
    end
    V.skinT = V.skinT - dt
    -- if V.skinT <= 0 then V.skinT = 2; V.revisarSkins() end   (antes)
    if V.skinT <= 0 then V.skinT = 2; V.revisarSkins(); V.revisarLogros() end   -- (3.0) + LOGROS
    if V.met then V.actualizarMeteoro(dt) end   -- (3.0)
    if V.estrellaT > 0 then
        V.estrellaT = V.estrellaT - dt
        if V.estrellaT <= 0 then V.estrellaT = 0; avisar("SE ACABO LA ESTRELLA", C.gris, 1.2) end
    end
    if V.gano > 0 then V.gano = V.gano - dt end
    V.actualizarCosas(dt)
    if V.dd then V.actualizarDoom(dt); return end
    if V.doradaT > 0 then
        V.doradaT = V.doradaT - dt
        if V.doradaT <= 0 then V.doradaT = 0; avisar("SE ACABO LA HORA DORADA", C.gris, 1.2) end
    end
    if V.lluviaT > 0 then
        V.lluviaT = V.lluviaT - dt
        V.lluviaSig = V.lluviaSig - dt
        if V.lluviaSig <= 0 and #V.monedas < V.MAX_MONEDAS then
            V.lluviaSig = 0.3
            local m = V.tabla(V.monedas)
            local ox = MUNDO.camX or 0
            m.x = math.max(4, math.min(COLS * T - 4, j.x + 3 + rnd(-50, 50)))
            m.x = math.max(ox + 4, math.min(ox + W - 8, m.x))
            m.y, m.vy, m.vida, m.quieta = camY + 22, 0, 6, false
        end
    end
    -- los relojes solo corren bajo tierra (en la superficie no pasa nada)
    if metros() >= 15 then
        V.reloj = V.reloj + dt
        V.mini = V.mini + dt
    end
    -- (4.0) el evento es por tiempo limitado: despues del 28 de febrero de 2027 el DOOMSDAY ya no llega
    if V.reloj >= V.proximo and not MUNDO.V4.EV.activo() then V.reloj = 0 end
    if V.reloj >= V.proximo then
        V.proximo = 300 + rnd() * 240
        V.forzarDoomsday()
    elseif V.mini >= V.proxMini and V.doradaT <= 0 and V.lluviaT <= 0 then
        V.mini, V.proxMini = 0, 80 + rnd() * 80
        -- if rnd() < 0.5 then V.horaDorada() else V.lluvia() end   (antes)
        local q = rnd()   -- (3.0) + METEORITO DE DOOMSITA
        if q < 0.34 then V.horaDorada() elseif q < 0.67 then V.lluvia() else V.meteoro() end
    end
end

-- ---------------------------------------------------------------- dibujos
-- en el mundo (con la camara): rocas, grietas y monedas
function MUNDO.V3.dibujarMundo()
    local V = MUNDO.V3
    local parpa = math.floor(tiempo * 10) % 2 == 0
    local d = V.dd
    if d and d.fase == "rey" and d.rey and not rescate then
        if d.rey.furia then   -- (3.0) aura roja de FURIA
            love.graphics.setColor(1, 0.1, 0.1, 0.22 + 0.12 * math.sin(tiempo * 10))
            love.graphics.circle("fill", math.floor(d.rey.x), math.floor(d.rey.y) + 15, 24, 16)
        end
        V.dibujarRey(d.rey.x, d.rey.y, 1, d.rey.flash > 0 and parpa)
    end
    if V.met then V.dibujarMeteoro(parpa) end   -- (3.0)
    V.dibujarCristales(parpa)   -- (3.0) DOOMSITA
    for _, g in ipairs(V.grietas) do
        local y = g.y - camY
        local erupcion = g.t > 1.3
        local c1 = g.lava and C.naranja or C.verde
        color(C.negro, 0.8); rect(g.x + 1, y - 1, 6, 1)
        if not erupcion then   -- aviso: la grieta brilla y burbujea
            color(c1, 0.35 + 0.35 * math.sin(tiempo * 14)); rect(g.x + 2, y - 2, 4, 1)
            if parpa then rect(g.x + 3, y - 4 - math.floor(g.t * 3) % 3, 1, 1) end
        else
            local a = (g.t > 2.6) and (2.9 - g.t) / 0.3 or 1
            color(g.lava and C.rojo or V.GAS_OSC, 0.55 * a); rect(g.x + 1, y - 26, 6, 26)
            color(c1, 0.85 * a); rect(g.x + 2, y - 24 + (parpa and 1 or 0), 4, 24)
            color(g.lava and C.amarillo or C.blanco, 0.7 * a); rect(g.x + 3, y - 22, 2, 22)
        end
    end
    for _, r in ipairs(V.rocas) do
        local s = r.tam
        local x, y = math.floor(r.x - s / 2), math.floor(r.y - s / 2 - camY)
        if r.espera > 0 then   -- aviso: un "!" rojo donde va a caer
            if parpa then texto("!", math.floor(r.x) - 1, y - 1, 1, C.rojo) end
            color(C.rojo, 0.25); rect(math.floor(r.x), y + 6, 1, 30)
        else
            color(C.negro, 0.5); rect(x + 1, y + 1, s, s)
            color(V.ROCA_OSC); rect(x, y, s, s)
            color(V.ROCA_CLA); rect(x, y, s - 1, s - 2)
            color(C.blanco, 0.5); rect(x + 1, y + 1, 1, 1)
        end
    end
    for _, m in ipairs(V.monedas) do
        if m.vida > 1.5 or parpa then
            local x, y = math.floor(m.x - 2), math.floor(m.y - 2 - camY)
            color(C.naranja); rect(x, y, 4, 4)
            color(C.amarillo); rect(x, y, 3, 3)
            color(C.blanco); rect(x + 1, y + 1, 1, 1)
        end
    end
end

function MUNDO.V3.numero(n)
    local s = MUNDO.V3.TXT_NUM[n]
    if not s then s = tostring(n); MUNDO.V3.TXT_NUM[n] = s end
    return s
end

-- encima del HUD: el letrero del DOOMSDAY, la cuenta regresiva y los eventos
function MUNDO.V3.dibujarHUD()
    local V = MUNDO.V3
    local d = V.dd
    if d and not rescate then V.dibujarBrasas() end   -- (3.0) BRASAS del DOOMSDAY
    if V.cine and not rescate then V.dibujarCine(); return end   -- (3.0) ESCENA DE CINE
    if d and not rescate then
        -- la pantalla parpadea en rojo
        local a = 0.1 + 0.07 * math.sin(tiempo * 8) + ((d.intro > 0) and 0.12 * (math.floor(tiempo * 6) % 2) or 0)
        color(C.rojo, a); rect(0, 20, W, H - 20)
        local col = (math.floor(tiempo * 6) % 2 == 0) and C.rojo or C.amarillo
        if d.intro > 0 then
            -- (3.0) EL REY DEL FIN aparece grande: HA LLEGADO EL DOOMSDAY
            panel(10, 24, W - 20, 132, C.rojo, C.negro, 0.88)
            V.dibujarRey(W / 2, 40 + math.floor(math.sin(tiempo * 3) * 2), 2, false)
            textoCentro("HA LLEGADO EL DOOMSDAY", 112, 1, col)
            textoCentro("EL REY DEL FIN HACE TEMBLAR LA MINA!", 122, 1, C.blanco)
            textoCentro("ESQUIVA ROCAS, LAVA Y GAS", 132, 1, C.naranja)
            textoCentro("AGUANTA 45 SEGUNDOS", 142, 1, C.amarillo)
        elseif d.fase == "rey" and d.rey then
            -- (3.0) la barra de vida del REY DEL FIN
            -- textoCentroSombra("REY DEL FIN", 26, C.morado)   (antes: morado)
            textoCentroSombra("REY DEL FIN", 26, C.azul)
            color(C.negro, 0.8); rect(49, 33, 102, 6)
            -- color(C.morado); rect(50, 34, math.floor(100 * math.max(0, d.rey.hp) / 100), 4)   (antes)
            color(C.azul); rect(50, 34, math.floor(100 * math.max(0, d.rey.hp) / 100), 4)
            love.graphics.setColor(1, 1, 1, 0.35); rect(50, 34, math.floor(100 * math.max(0, d.rey.hp) / 100), 1)
        else
            texto("!! DOOMSDAY !!", math.floor((W - textoAncho("!! DOOMSDAY !!", 2)) / 2) + 1, 41, 2, C.negro, 0.8)
            textoCentro("!! DOOMSDAY !!", 40, 2, col)
            local s = V.numero(math.max(0, math.ceil(d.t)))
            local x = math.floor((W - textoAncho(s, 2)) / 2)
            texto(s, x + 1, 54, 2, C.negro, 0.8)
            texto(s, x, 53, 2, (d.t <= 10) and col or C.blanco)
        end
    end
    if V.gano > 0 then
        panel(10, 52, W - 20, 54, C.amarillo, C.negro, 0.88)
        if V.ganoRey then   -- (3.0)
            textoArcoiris("DERROTASTE AL", 58, 2, true)
            textoArcoiris("REY DEL FIN!", 74, 2, true)
        else
        textoArcoiris("SOBREVIVISTE AL", 58, 2, true)
        textoArcoiris("DOOMSDAY!", 74, 2, true)
        end
        textoCentro(V.ganoTxt, 90, 1, C.amarillo)
        if V.ganoTxt2 then textoCentro(V.ganoTxt2, 98, 1, C.cian) end
    end
    -- (3.0) cuantas DOOMSITA llevas (solo en el DOOMSDAY)
    if d and not rescate then V.dibujarContadorDS(8, 22) end
    -- eventos chiquitos: a la derecha, debajo de la barra
    local y = 22
    if V.doradaT > 0 then
        if V.doradaT > 3 or math.floor(tiempo * 8) % 2 == 0 then
            -- local s = "HORA DORADA " .. V.numero(math.ceil(V.doradaT))   (antes: un texto nuevo en cada cuadro)
            local s = V.txtEvento("HORA DORADA ", math.ceil(V.doradaT))   -- (3.0)
            textoSombra(s, W - 8 - textoAncho(s), y, C.amarillo)
        end
        y = y + 9
    end
    if V.lluviaT > 0 then
        textoSombra("LLUVIA DE MONEDAS!", W - 8 - textoAncho("LLUVIA DE MONEDAS!"), y, ARCOIRIS[math.floor(tiempo * 8) % 6 + 1])
        y = y + 9
    end
    if V.estrellaT > 0 then
        -- local s = "ESTRELLA " .. V.numero(math.ceil(V.estrellaT))   (antes)
        local s = V.txtEvento("ESTRELLA ", math.ceil(V.estrellaT))   -- (3.0)
        textoSombra(s, W - 8 - textoAncho(s), y, ARCOIRIS[math.floor(tiempo * 10) % 6 + 1])
    end
end

-- trofeos: cuantos DOOMSDAY sobreviviste (titulo y pausa)
function MUNDO.V3.dibujarTrofeos(y)
    local n = save.doomsday or 0
    -- if n <= 0 then return end   (antes)
    local nd = save.doomsita or 0
    if n <= 0 and nd <= 0 then return end
    local V = MUNDO.V3
    -- local s = V.TXT_TROFEO[n]   (antes)
    local nl = V.contarLogros()
    -- local clave = n * 100000 + nd   (antes)
    -- local clave = (n * 100000 + nd) * 10 + nl   (antes)
    local pm = (MUNDO.LG and MUNDO.LG.puntos and MUNDO.LG.puntos()) or 0   -- (logros) los PUNTOS MAXIMOT
    local clave = (n * 100000 + nd) * 100000 + pm   -- (logros)
    local s = V.TXT_TROFEO[clave]
    -- if not s then s = "DOOMSDAY SOBREVIVIDOS: " .. n; V.TXT_TROFEO[n] = s end   (antes)
    -- if not s then s = "DOOMSDAY SOBREVIVIDOS " .. n .. "  DOOMSITA " .. nd; ... end   (antes)
    -- if not s then s = "DOOMSDAY " .. n .. "  DOOMSITA " .. nd .. "  LOGROS " .. nl .. "/" .. #V.LOGROS; V.TXT_TROFEO[clave] = s end   -- (3.0)   (antes)
    if not s then s = "DOOMSDAY " .. n .. "  DOOMSITA " .. nd .. "  LOGROS " .. pm .. " PM"; V.TXT_TROFEO[clave] = s end   -- (logros)
    textoCentroSombra(s, y, C.rojo)
end

-- CAJAS SORPRESA NUEVAS: ESTRELLA MINERA, HORA DORADA y LLUVIA DE MONEDAS
function MUNDO.V3.cajaNueva(cx, cy)
    local V = MUNDO.V3
    local x = rnd()
    local txt
    if x < 0.4 then V.estrella(); txt = "ESTRELLA MINERA!"
    elseif x < 0.7 then V.horaDorada(); txt = "HORA DORADA!"
    else V.lluvia(); txt = "LLUVIA DE MONEDAS!" end
    avisar("CAJA SORPRESA: " .. txt, C.amarillo, 2.5)
    flotar("SORPRESA!", cx - 16, cy - 14, C.amarillo)
    chispazo(cx, cy, 18, ARCOIRIS)
    sacudir(0.12, 0.35, C.amarillo)
    sonar(SFX.raro)
end

-- (3.0) OPTIMIZACION: textos del HUD, del titulo y de la pausa que antes se armaban en cada cuadro
MUNDO.V3.AYUDA = {"ABAJO: CAVAR   LADOS: CAVAR PARED", "ARRIBA O A: VOLAR CON LA HELICE",
    "B: DINAMITA   X: TELEPORTE", "L1: BOTIQUIN   R1: BIDON DE GAS", "VENDE EN LA TIENDA, CARGA GASOLINA"}
MUNDO.V3.cache = {}
function MUNDO.V3.txtCarga(carga, cap)
    local K = MUNDO.V3.cache
    if K.carga ~= carga or K.cap ~= cap then K.carga, K.cap = carga, cap; K.sCarga = carga .. "/" .. cap end
    return K.sCarga
end
function MUNDO.V3.txtMetros(m)
    local K = MUNDO.V3.cache
    if K.m ~= m then K.m = m; K.sM = m .. " M" end
    return K.sM
end
function MUNDO.V3.txtRecord()
    local K = MUNDO.V3.cache
    if K.rec ~= save.record or K.din ~= save.dinero or K.cor ~= save.corazones then
        K.rec, K.din, K.cor = save.record, save.dinero, save.corazones
        local r = "RECORD " .. save.record .. " M   $" .. din(save.dinero)
        if save.corazones > 0 then r = r .. "   CORAZONES " .. save.corazones end
        K.sRec = r
    end
    return K.sRec
end

-- =====================================================================
-- (3.0) DOOMSITA: cristal rojo y morado que brilla. Sale de las rocas del DOOMSDAY y del REY DEL FIN.
-- Con 15 DOOMSITA se compra el TALADRO DOOMSDAY en la tienda (pestana PUNTAS).
-- =====================================================================
function MUNDO.V3.soltarCristal(x, y)
    local V = MUNDO.V3
    if #V.cristales >= V.MAX_CRISTALES then return end
    local c = V.tabla(V.cristales)
    c.x = math.max(4, math.min(COLS * T - 4, x))
    c.y, c.vy, c.vida, c.quieta = y, -40, 9, false
    c.met = nil   -- (3.0) (el METEORITO lo marca)
    return c
end
function MUNDO.V3.actualizarCristales(dt, jx, jy)
    local V = MUNDO.V3
    local cs = V.cristales
    local radar = valorDe("imands") or 0   -- (3.0)
    for i = #cs, 1, -1 do
        local c = cs[i]
        c.vida = c.vida - dt
        local dx, dy = jx - c.x, jy - c.y
        if radar > 0 and dx * dx + dy * dy < radar * radar then   -- (3.0) IMAN DOOMSITA: vuela hacia ti
            local d = math.max(1, math.sqrt(dx * dx + dy * dy))
            c.x, c.y, c.quieta = c.x + dx / d * 110 * dt, c.y + dy / d * 110 * dt, true
        elseif not c.quieta then
            c.vy = math.min(120, c.vy + 200 * dt)
            local ny = c.y + c.vy * dt
            if c.vy > 0 and c.y > j.y - 4 and solido(math.floor(c.x / T) + 1, math.floor((ny + 3) / T) + 1) then c.quieta = true else c.y = ny end
        end
        if not rescate and math.abs(c.x - jx) < 7 and math.abs(c.y - jy) < 8 then
            save.doomsita = math.min(99999, (save.doomsita or 0) + 1)
            save.dsTotal = math.min(9999999, (save.dsTotal or 0) + 1)   -- (3.0) LOGROS
            if c.met then save.meteoros = math.min(9999999, (save.meteoros or 0) + 1) end
            sonar(SFX.raro)
            chispazo(c.x, c.y, 5, V.COLS_DS)
            V.quitar(cs, i)
        elseif c.vida <= 0 or c.y > camY + H + 8 then V.quitar(cs, i) end
    end
end
function MUNDO.V3.dibujarCristales(parpa)
    local V = MUNDO.V3
    local g = love.graphics
    local b = 0.5 + 0.5 * math.sin(tiempo * 7)
    for _, c in ipairs(V.cristales) do
        if c.vida > 2 or parpa then
            local x, y = math.floor(c.x), math.floor(c.y - camY)
            g.setColor(1, 0.2, 0.6, 0.25 + 0.2 * b); g.circle("fill", x, y, 5, 10)        -- brillo
            g.setColor(0.6, 0.12, 0.85); g.polygon("fill", x, y - 4, x + 3, y, x, y + 4, x - 3, y)
            g.setColor(1, 0.15, 0.25); g.polygon("fill", x, y - 4, x + 3, y, x, y)
            g.setColor(1, 0.85, 0.95, b); g.rectangle("fill", x - 1, y - 2, 1, 1)
        end
    end
end
-- el dibujito del cristal y cuantos llevas (HUD)
function MUNDO.V3.dibujarContadorDS(x, y)
    local V = MUNDO.V3
    local g = love.graphics
    g.setColor(0.6, 0.12, 0.85); g.polygon("fill", x + 3, y - 1, x + 6, y + 3, x + 3, y + 7, x, y + 3)
    g.setColor(1, 0.15, 0.25); g.polygon("fill", x + 3, y - 1, x + 6, y + 3, x + 3, y + 3)
    textoSombra(V.numero(save.doomsita or 0), x + 9, y, V.COLS_DS[3])
end
function MUNDO.V3.comprarConDoomsita(p)
    local V = MUNDO.V3
    local tengo = save.doomsita or 0
    if tengo < p.doomsita then
        sonar(SFX.no)
        avisar("TE FALTAN " .. (p.doomsita - tengo) .. " DOOMSITA (SALEN EN EL DOOMSDAY)", C.morado, 2.2)
        return
    end
    save.doomsita = tengo - p.doomsita
    save.puntas[p.id] = true
    save.punta = p.id
    sonar(SFX.compra)
    avisar("NUEVO " .. p.nombre .. "! YA LO TRAES PUESTO", p.col, 2.2)
    guardar()
end

-- =====================================================================
-- (3.0) ESCENAS DE CINE: barras negras, el REY DEL FIN habla con letras grandes y la camara tiembla.
-- Mientras dura la escena todo espera (el robot no se mueve y nada te hace dano).
-- =====================================================================
function MUNDO.V3.empezarCine(tipo)
    local V = MUNDO.V3
    V.cine = {tipo = tipo, t = 0, dur = 5.4, frase = 0, dice = (tipo == "ini") and V.DICE_INI or V.DICE_FIN}
end
function MUNDO.V3.actualizarCine(dt)
    local V = MUNDO.V3
    local c = V.cine
    c.t = c.t + dt
    temblor = math.max(temblor, (c.tipo == "ini") and 0.3 or 0.2)   -- la camara tiembla
    aviso.t = 0   -- los letreros de abajo no tapan lo que dice el REY
    local f = math.min(#c.dice, math.floor(c.t / 1.6) + 1)
    if f ~= c.frase then
        c.frase = f
        if V.voz then sonar(V.voz) end   -- la voz del REY
        if c.tipo == "ini" and f == 2 then sonar(V.sirena) end
    end
    if c.t >= c.dur then
        V.cine = nil
        if c.tipo == "fin" then V.ganarDoom() end
    end
end
function MUNDO.V3.dibujarCine()
    local V = MUNDO.V3
    local c = V.cine
    local g = love.graphics
    local ini = c.tipo == "ini"
    -- fondo: rojo que palpita (al empezar) o luz que se apaga (al final)
    if ini then color(C.rojo, 0.22 + 0.1 * math.sin(tiempo * 9)) else color(C.negro, 0.35) end
    rect(0, 0, W, H)
    -- el REY DEL FIN grande y temblando
    local tx, ty = rnd(-2, 2), rnd(-2, 2)
    local ry = 52
    if ini then ry = 52 - math.max(0, 1 - c.t * 1.5) * 60 + math.floor(math.sin(tiempo * 3) * 2)   -- baja del cielo
    else ry = 52 + math.max(0, c.t - 3.2) * 30 end                                                 -- al final se hunde
    local flash = (not ini) and (math.floor(tiempo * 12) % 2 == 0) and c.t < 3.2
    V.dibujarRey(W / 2 + tx, ry + ty, 2.6, flash)
    if not ini and math.floor(tiempo * 20) % 3 == 0 then chispazo((MUNDO.camX or 0) + W / 2 + rnd(-30, 30), camY + ry + rnd(10, 70), 1, ARCOIRIS) end
    -- barras negras de cine (entran desde afuera)
    local b = math.floor(math.min(1, c.t * 3) * 36)
    color(C.negro); rect(0, 0, W, b); rect(0, H - b, W, b)
    color(C.rojo, 0.8); rect(0, b - 1, W, 1); rect(0, H - b, W, 1)
    if b < 36 then return end
    -- arriba: quien habla
    textoCentro(ini and "!! DOOMSDAY !!" or "FIN DEL DOOMSDAY", 6, 1, (math.floor(tiempo * 6) % 2 == 0) and C.rojo or C.amarillo)
    textoCentro("EL REY DEL FIN DICE:", 20, 1, C.azul)
    -- abajo: lo que dice, con letras grandes
    local d = c.dice[c.frase] or c.dice[1]
    local col = ini and C.amarillo or C.blanco
    textoCentro(d[1], H - 31, 2, col)
    textoCentro(d[2], H - 17, 2, col)
end

-- (3.0) en la escena de cine el robot se queda quieto (se engancha a como se mueve siempre)
MUNDO.V3.robotBase = actualizarRobot
actualizarRobot = function(dt)
    if MUNDO.V3.cine then return end
    MUNDO.V3.robotBase(dt)
end

-- =====================================================================
-- (3.0) RONDA 2: METEORITO DE DOOMSITA, IMAN DOOMSITA, LOGROS, SKIN CRISTAL y BRASAS
-- =====================================================================
-- IMAN DOOMSITA (mejora de la tienda, "IMAN DS"): la DOOMSITA cercana vuela hacia ti
-- (al final de la lista; secreto = 1: no se pide para el PAIS SECRETO)
MEJORAS[#MEJORAS + 1] = {id = "imands", nombre = "IMAN DS", precios = {0, 8000, 60000},
    val = {0, 30, 70}, txt = "LA DOOMSITA CERCANA VUELA HACIA TI", fmt = "ALCANCE %d", secreto = 1,
    nombres = {"SIN IMAN", "IMAN DOOMSITA", "IMAN DOOMSITA PRO"}}
MUNDO.MEJ.imands = MEJORAS[#MEJORAS]

-- LOGROS: se ven en el TITULO y en la PAUSA. Con 4 se abre la SKIN CRISTAL.
MUNDO.V3.LOGROS = {
    {nombre = "SOBREVIVE A UN DOOMSDAY",   hecho = function() return (save.doomsday or 0) >= 1 end},
    {nombre = "VENCE AL REY DEL FIN 3 VECES", hecho = function() return (save.doomsday or 0) >= 3 end},
    {nombre = "JUNTA 25 DOOMSITA",         hecho = function() return (save.dsTotal or 0) >= 25 end},
    {nombre = "ATRAPA DOOMSITA DE METEORITO", hecho = function() return (save.meteoros or 0) >= 1 end},
    {nombre = "COMPRA EL TALADRO DOOMSDAY", hecho = function() return save.puntas.doomsday == true end},
    {nombre = "COMPRA EL IMAN DOOMSITA",  hecho = function() return (save.imands or 1) >= 2 end},
}
MUNDO.V3.SKINS[#MUNDO.V3.SKINS + 1] = {nombre = "CRISTAL", col = {1, 0.55, 0.9}, pista = "CONSIGUE 4 LOGROS",
    abierta = function() return MUNDO.V3.contarLogros() >= 4 end}
function MUNDO.V3.contarLogros()
    local n = 0
    for _, l in ipairs(MUNDO.V3.LOGROS) do if l.hecho() then n = n + 1 end end
    return n
end
function MUNDO.V3.revisarLogros(callado)
    local V = MUNDO.V3
    if not V.logrosVistos then V.logrosVistos = {}; callado = true end
    for i, l in ipairs(V.LOGROS) do
        if not V.logrosVistos[i] and l.hecho() then
            V.logrosVistos[i] = true
            -- if not callado then avisar("LOGRO: " .. l.nombre .. "!", C.amarillo, 3); sonar(SFX.reliquia) end   (antes)
            -- (logros) ahora estos 6 tambien son LOGROS nuevos: sale su cartel con PUNTOS MAXIMOT (sin aviso doble)
            if not callado and not MUNDO.LG then avisar("LOGRO: " .. l.nombre .. "!", C.amarillo, 3); sonar(SFX.reliquia) end
        end
    end
end

-- METEORITO DE DOOMSITA (evento chiquito): cae del techo con aviso y deja 3 DOOMSITA
function MUNDO.V3.meteoro()
    local V = MUNDO.V3
    local ox = MUNDO.camX or 0
    local x = math.max(ox + 16, math.min(ox + W - 16, j.x + 3 + rnd(-40, 40)))
    V.met = {x = x, y = camY + 24, vy = 0, espera = 1.4}
    avisar("METEORITO DE DOOMSITA! NO TE PONGAS ABAJO", C.morado, 2.5)
    sonar(SFX.raro)
end
function MUNDO.V3.actualizarMeteoro(dt)
    local V = MUNDO.V3
    local m = V.met
    if m.espera > 0 then
        m.espera = m.espera - dt
        m.y = camY + 24
        return
    end
    m.vy = math.min(180, m.vy + 240 * dt)
    m.y = m.y + m.vy * dt
    if rnd() < 0.6 then particula(m.x + rnd(-2, 2), m.y - 4, rnd(-6, 6), -20, 0.35, V.COLS_DS[rnd(3)]) end
    local jx, jy = j.x + 3, j.y + 3.5
    local choca = false
    if not rescate and math.abs(m.x - jx) < 7 and math.abs(m.y - jy) < 7 then
        danar(V.danoDoom(0.05), "UN METEORITO TE PEGO!")
        choca = true
    elseif m.y > j.y - 2 and solido(math.floor(m.x / T) + 1, math.floor((m.y + 4) / T) + 1) then
        choca = true
    elseif m.y > camY + H + 10 then V.met = nil; return end
    if choca then
        chispazo(m.x, m.y, 14, V.COLS_DS)
        sacudir(0.3, 0.4, C.morado)
        sonar(SFX.golpe)
        for k = -1, 1 do
            local c = V.soltarCristal(m.x + k * 6, m.y - 4)
            if c then c.met = true end
        end
        V.met = nil
    end
end
function MUNDO.V3.dibujarMeteoro(parpa)
    local m = MUNDO.V3.met
    local g = love.graphics
    local x, y = math.floor(m.x), math.floor(m.y - camY)
    if m.espera > 0 then
        if parpa then texto("!", x - 1, y - 2, 2, C.morado) end
        g.setColor(0.8, 0.2, 1, 0.25); g.rectangle("fill", x, y + 10, 1, 40)
        return
    end
    g.setColor(1, 0.3, 0.7, 0.3); g.circle("fill", x, y, 7, 12)
    g.setColor(0.6, 0.12, 0.85); g.circle("fill", x, y, 4, 10)
    g.setColor(1, 0.15, 0.25); g.circle("fill", x - 1, y - 1, 2, 8)
end

-- BRASAS del DOOMSDAY: chispitas que suben por la pantalla (20 fijas: nada de basura)
for i = 1, 20 do MUNDO.V3.BRASAS[i] = {x = rnd() * W, y = 20 + rnd() * (H - 20), v = 12 + rnd() * 22, f = rnd() * 6} end
function MUNDO.V3.moverBrasas(dt)
    local B = MUNDO.V3.BRASAS
    for i = 1, #B do
        local b = B[i]
        b.y = b.y - b.v * dt
        b.f = b.f + dt * 3
        if b.y < 20 then b.y = H; b.x = rnd() * W end
    end
end
function MUNDO.V3.dibujarBrasas()
    local V = MUNDO.V3
    local B = V.BRASAS
    for i = 1, #B do
        local b = B[i]
        local c = V.COLS_BRASA[i % 3 + 1]
        love.graphics.setColor(c[1], c[2], c[3], 0.5 + 0.4 * math.sin(b.f))
        rect(math.floor(b.x + math.sin(b.f) * 3), math.floor(b.y), 1, 1)
    end
end

-- textos de los eventos (HORA DORADA 12, ESTRELLA 5): se arman una vez y se guardan
function MUNDO.V3.txtEvento(base, n)
    local T2 = MUNDO.V3.TXT_EV
    local t = T2[base]
    if not t then t = {}; T2[base] = t end
    local s = t[n]
    if not s then s = base .. n; t[n] = s end
    return s
end

-- (3.0) OPTIMIZACION: los bichos cercanos, sus dibujos y el brillo de los guardianes
MUNDO.CERCA = {t = 0, n = 0, lista = nil}
MUNDO.SPR = {{}, {}}
function MUNDO.sprBicho(tipo, k)
    local L = MUNDO.SPR[k]
    local q = L[tipo]
    if q == nil then q = ARTE[tipo .. k] or false; L[tipo] = q end
    return q or nil
end
MUNDO.BRILLO_JEFE = {reycorazon = {1, 0.3, 0.5}, gusanorey = {1, 0.5, 0.1}, otro = {0.8, 0.4, 1}}

-- (3.0) OPTIMIZACION: el TECLADO. Antes, en cada cuadro se le preguntaba al teclado por 13 teclas.
-- Ahora se apunta cada tecla cuando se aprieta y cuando se suelta. Cada medio segundo se revisa
-- que ninguna se haya quedado "pegada" (por si el menu rapido se trago el soltar).
MUNDO.TEC = {K = {}, t = 0}
function MUNDO.TEC.esta(a, b, c)
    local K = MUNDO.TEC.K
    return K[a] or K[b] or (c ~= nil and K[c]) or false
end
function MUNDO.TEC.revisar()
    local T2 = MUNDO.TEC
    T2.t = T2.t + 1
    if T2.t < 30 then return end
    T2.t = 0
    local kd = love.keyboard.isDown
    for k in pairs(T2.K) do if not kd(k) then T2.K[k] = nil end end
end
MUNDO.TEC.apretarBase = love.keypressed
function love.keypressed(k, ...)
    MUNDO.TEC.K[k] = true
    return MUNDO.TEC.apretarBase(k, ...)
end
MUNDO.TEC.soltarBase = love.keyreleased
function love.keyreleased(k, ...)
    MUNDO.TEC.K[k] = nil
    if MUNDO.TEC.soltarBase then return MUNDO.TEC.soltarBase(k, ...) end
end
MUNDO.TEC.focoBase = love.focus
function love.focus(f, ...)
    if not f then MUNDO.TEC.K = {} end
    if MUNDO.TEC.focoBase then return MUNDO.TEC.focoBase(f, ...) end
end

-- se enganchan a lo del 2.0 (sin cambiar como se llaman)
MUNDO.V3.baseActualizar = MUNDO.V2.actualizar
function MUNDO.V2.actualizar(dt)
    MUNDO.V3.baseActualizar(dt)
    MUNDO.V3.actualizar(dt)
end
MUNDO.V3.baseRadar = MUNDO.V2.dibujarRadar
function MUNDO.V2.dibujarRadar()
    MUNDO.V3.baseRadar()
    MUNDO.V3.dibujarMundo()
end
MUNDO.V3.baseHUD = MUNDO.V2.dibujarHUD
function MUNDO.V2.dibujarHUD()
    MUNDO.V3.baseHUD()
    MUNDO.V3.dibujarHUD()
end
MUNDO.V3.baseCombo = MUNDO.V2.sumarCombo
function MUNDO.V2.sumarCombo(mi)
    MUNDO.V3.baseCombo(mi)
    if MUNDO.V3.doradaT > 0 then ganar(mi.val) end   -- HORA DORADA: cada mineral te paga su precio otra vez
end
MUNDO.V3.baseSorpresa = MUNDO.V2.sorpresa
function MUNDO.V2.sorpresa(r, cx, cy)
    if r - SUP >= 3 and rnd() < 1 / 450 and not MUNDO.V3.dd then MUNDO.V3.cajaNueva(cx, cy); return end
    MUNDO.V3.baseSorpresa(r, cx, cy)
end
-- la SIRENA del DOOMSDAY (se hace una vez al cargar)
MUNDO.V3.baseLoad = love.load
function love.load(...)
    MUNDO.V3.baseLoad(...)
    local fase = 0
    MUNDO.V3.sirena = generar(1.8, function(t, p)
        local f = 520 + 330 * math.sin(p * math.pi * 6)
        fase = fase + f / 22050
        return (fase % 1 < 0.5) and 1 or -1
    end, 0.1)
    -- (3.0) la VOZ del REY DEL FIN: un zumbido grave que baja
    local fv = 0
    MUNDO.V3.voz = generar(0.45, function(t, p)
        local f = 150 - 70 * p + 25 * math.sin(p * math.pi * 10)
        fv = fv + f / 22050
        return (fv % 1 < 0.35) and 1 or -1
    end, 0.12)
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
-- ---- lo de este juego (Excavabot) ----
DMus.TONO, DMus.PULSO = -3, 0.35
DMus.BPM_DOOM, DMus.BPM_JEFE = 144, 168
DMus.ORDEN_DOOM, DMus.ORDEN_JEFE = {1, 2, 4, 3}, {2, 1, 3, 4}
DMus.CAMBIOS_DOOM, DMus.CAMBIOS_JEFE = {}, {}
-- el Doomsday vive en MUNDO.V3.dd; el REY DEL FIN baja en la fase "rey"
-- y "fin" (la escena de cine del final) solo llega despues de ganarle al rey
function DMus.quiere()
    local d = MUNDO and MUNDO.V3 and MUNDO.V3.dd
    if not d then return nil end
    if d.fase == "rey" or d.fase == "fin" then return DMus.jefe end
    return DMus.doom
end
-- la musica de siempre es musicaActual (el juego le pone 0.6 al tocarla)
function DMus.normal() return musicaActual end
-- AJUSTES: SONIDO SI / NO apaga todo el audio (love.audio.setVolume), asi que aqui no hace falta nada
function DMus.ajuste() return 1 end
function DMus.pausado()
    if estado == "pausa" then return "pausa" end
    if estado ~= "jugando" then return "menu" end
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
--   Los cuadros se siguen dibujando UNA sola vez al cargar (en el ATLAS) y la mina se dibuja con un
--   SpriteBatch, asi que tener mas detalle no gasta nada en cada cuadro:
--   * tierra con piedritas que tienen luz y sombra, puntitos claros y oscuros
--   * roca con grietas (raya oscura con su orilla clara), motitas y mas variacion
--   * minerales con sombra abajo a la derecha y luz en la orilla de arriba (se ven "salidos")
--   * el fondo de las cuevas con capas de tierra y piedritas
--   * calcomanias (grietas, piedritas, fosiles, raices, goteras) que salen en algunos cuadros:
--     cada cuadro escoge con una semilla fija por su lugar, asi no parpadean
--   Todo vive en MUNDO.TEX (no agrega locales de arriba).
-- =====================================================================
MUNDO.TEX = {DECO = {}, g = love.math.newRandomGenerator(1), snap = {}}
-- multiplica el color de un pixel que ya esta pintado (para luces y sombras)
function MUNDO.TEX.mul(id, ox, oy, x, y, k)
    if x < 0 or x >= T or y < 0 or y >= T then return end
    local r, g, b, a = id:getPixel(ox + x, oy + y)
    id:setPixel(ox + x, oy + y, math.min(1, r * k), math.min(1, g * k), math.min(1, b * k), a)
end
function MUNDO.TEX.semilla(tipo, z, v)
    MUNDO.TEX.g:setSeed(string.byte(tipo, 1) * 131 + #tipo * 17 + z * 977 + v * 7919)
    return MUNDO.TEX.g
end
function MUNDO.TEX.base(tipo, z, v, P, ZZ, ac, id, ox, oy)
    local X = MUNDO.TEX
    local g = X.semilla(tipo, z, v)
    local mul = X.mul
    if tipo == "t" or MUNDO.MINDE[tipo] or tipo == "c" then
        -- motitas claras y oscuras (la tierra se ve con grano)
        for k = 1, 4 do mul(id, ox, oy, g:random(0, 7), g:random(0, 7), 0.8) end
        for k = 1, 2 do mul(id, ox, oy, g:random(0, 7), g:random(0, 7), 1.14) end
        -- un terroncito con luz arriba a la izquierda y sombra abajo a la derecha (no en todos: asi no se ve cuadriculado)
        local px, py = g:random(0, 5), g:random(0, 5)
        if v == 2 then
            P(px, py, ZZ.tierra, 1.4); P(px + 1, py, ZZ.tierra, 1.22); P(px, py + 1, ZZ.tierra, 1.12)
            mul(id, ox, oy, px + 2, py + 1, 0.72); mul(id, ox, oy, px + 1, py + 2, 0.72); mul(id, ox, oy, px + 2, py + 2, 0.8)
        elseif v == 3 then   -- una piedrita gris chiquita
            P(px, py, ZZ.roca, 1.25); P(px + 1, py, ZZ.roca, 0.95); mul(id, ox, oy, px + 1, py + 1, 0.7)
        end
        if MUNDO.MINDE[tipo] then   -- se guarda como quedo la tierra: lo que cambie despues es el mineral
            local S = X.snap
            for y = 0, T - 1 do for x = 0, T - 1 do
                local r, gg, b = id:getPixel(ox + x, oy + y)
                S[y * T + x + 1] = r + gg * 3 + b * 7
            end end
        end
    elseif tipo == "r" then
        for k = 1, 3 do mul(id, ox, oy, g:random(1, 6), g:random(1, 6), 1.16) end
        for k = 1, 3 do mul(id, ox, oy, g:random(1, 6), g:random(1, 6), 0.84) end
        mul(id, ox, oy, 6, 6, 0.85); mul(id, ox, oy, 1, 1, 1.12)   -- esquinitas (se ve mas redonda)
        if v == 2 then   -- grieta: raya oscura con su orilla clara abajo (en uno de cada 3 dibujos)
            local x, y = g:random(1, 3), g:random(1, 3)
            for k = 1, 4 do
                mul(id, ox, oy, x, y, 0.55); mul(id, ox, oy, x, y + 1, 1.18)
                x = x + 1; if g:random() < 0.6 then y = math.min(6, y + 1) end
            end
        end
    elseif tipo == "p" then
        -- granito: brillitos de mica en cruz y una grieta fina
        local x, y = g:random(2, 5), g:random(2, 5)
        mul(id, ox, oy, x, y, 1.6); mul(id, ox, oy, x - 1, y, 1.2); mul(id, ox, oy, x + 1, y, 1.2); mul(id, ox, oy, x, y - 1, 1.2)
        if v == 2 then for k = 1, 4 do mul(id, ox, oy, k + 1, 7 - k, 0.6) end end
    elseif tipo == "hueco" then
        -- el fondo de la cueva: capas de tierra (con huequitos) y piedritas
        local y1 = (v * 3) % 8
        for x = 0, 7 do
            if (x + v) % 4 ~= 0 then mul(id, ox, oy, x, y1, 0.82) end
            if (x + v * 2) % 3 ~= 0 then mul(id, ox, oy, x, (y1 + 4) % 8, 0.9) end
        end
        local px, py = g:random(0, 6), g:random(0, 6)
        mul(id, ox, oy, px, py, 1.45); mul(id, ox, oy, px + 1, py, 1.2); mul(id, ox, oy, px + 1, py + 1, 0.7)
        for k = 1, 3 do mul(id, ox, oy, g:random(0, 7), g:random(0, 7), 0.78) end
    elseif tipo == "~" then
        -- lava: burbujitas que brillan
        for k = 1, 2 do
            local x, y = g:random(1, 6), g:random(1, 6)
            P(x, y, {1, 0.97, 0.7}); P(x + 1, y, {1, 0.85, 0.35}); P(x, y + 1, {1, 0.8, 0.3}, 0.9)
        end
    end
end
function MUNDO.TEX.final(tipo, z, v, P, ZZ, ac, id, ox, oy)
    local X = MUNDO.TEX
    if not MUNDO.MINDE[tipo] then return end
    -- el mineral: los pixeles que cambiaron desde la tierra
    local S, M = X.snap, X.mask or {}
    X.mask = M
    for y = 0, T - 1 do for x = 0, T - 1 do
        local r, gg, b = id:getPixel(ox + x, oy + y)
        M[y * T + x + 1] = math.abs(r + gg * 3 + b * 7 - S[y * T + x + 1]) > 0.004
    end end
    local function es(x, y) return x >= 0 and x < T and y >= 0 and y < T and M[y * T + x + 1] end
    for y = T - 1, 0, -1 do for x = T - 1, 0, -1 do
        if es(x, y) then
            -- sombra que cae abajo a la derecha (sobre la tierra) y luz en la orilla de arriba
            if not es(x + 1, y + 1) and x + 1 < T and y + 1 < T then X.mul(id, ox, oy, x + 1, y + 1, 0.62) end
            if not es(x, y - 1) and not es(x - 1, y) then X.mul(id, ox, oy, x, y, 1.22) end
        end
    end end
end
-- calcomanias: 8x8 transparentes. # = oscuro, x = oscurito, + = claro, o = blanco
MUNDO.TEX.DIB = {
    grieta1  = {"........", ".#......", "..#.....", "..+##...", "....+#..", ".....#..", ".....+#.", "........"},
    grieta2  = {"...#....", "...#....", "...+#...", "..#.+#..", ".#....#.", ".+.....+", "........", "........"},
    piedras  = {"........", ".....o..", ".....x..", "........", "..oo....", "..o+x...", "...xx...", "........"},
    fosil    = {"........", "..oooo..", ".o#..o..", ".o.o#o..", ".o.oo...", "..o.....", "...oo...", "........"},
    raices   = {"..x.....", "..x.....", "...x....", "...x.x..", "..x.x...", ".x...x..", ".....x..", "........"},
    brillos  = {"........", "......o.", "........", "..+.....", "........", ".....+..", ".o......", "........"},
    gotera   = {"...#....", "...#....", "...x....", "........", "...o....", "...+....", "........", "........"},
    manchas  = {"........", "..xxx...", ".xxxxx..", "..xxx...", "........", "......x.", ".....xx.", "........"},
    hueso    = {"........", ".o......", "oo......", "..o.....", "...o....", "....oo..", ".....o..", "........"},
}
MUNDO.TEX.ALFA = {["#"] = {0, 0.4}, x = {0, 0.2}, ["+"] = {1, 0.13}, o = {1, 0.22}}
function MUNDO.TEX.decos(capa)
    local X = MUNDO.TEX
    local q = {}
    local k = 7   -- las primeras 6 son las sombras y orillas de siempre
    for _, nombre in ipairs({"grieta1", "grieta2", "piedras", "fosil", "raices", "brillos", "gotera", "manchas", "hueso"}) do
        local d = X.DIB[nombre]
        q[nombre] = capa(k, function(x, y)
            local a = X.ALFA[d[y + 1]:sub(x + 1, x + 1)]
            if a then return {a[1], a[1], a[1]}, a[2] end
        end)
        k = k + 1
    end
    -- en que cuadros sale cada una (31 lugares por cuadro: casi siempre no sale nada; los fosiles casi nunca)
    X.DECO = {
        t = {[0] = q.grieta1, [5] = q.piedras, [11] = q.raices, [17] = q.brillos, [23] = q.fosil, [28] = q.hueso},
        r = {[1] = q.grieta1, [8] = q.grieta2, [15] = q.brillos, [22] = q.piedras},
        p = {[2] = q.grieta2, [12] = q.brillos},
        ["."] = {[3] = q.gotera, [10] = q.manchas, [19] = q.piedras, [26] = q.manchas},
    }
end
-- (texturas) fin

-- =====================================================================
-- (logros) (idea de Maximo) LOGROS: GANA PUNTOS MAXIMOT
--   El modulo comun es logros.lua (el mismo en todos los juegos). Aqui esta la lista de
--   Excavabot y donde se ganan. Los 6 LOGROS de la 3.0 siguen igual (abren la SKIN CRISTAL)
--   y ahora tambien son logros nuevos con su cartel. Todo vive en MUNDO.LG y MUNDO.LGX.
-- =====================================================================
MUNDO.LGX = {}
MUNDO.LGX.LISTA = {
    -- cavar
    {id = "primer_hoyo",   nombre = "PRIMER HOYO",        txt = "CAVA TU PRIMER BLOQUE",            pts = 10,  cuenta = "cavar", meta = 1},
    {id = "cavar_500",     nombre = "TOPO APRENDIZ",      txt = "CAVA 500 BLOQUES",                 pts = 25,  cuenta = "cavar", meta = 500},
    {id = "cavar_5000",    nombre = "TOPO MAESTRO",       txt = "CAVA 5000 BLOQUES",                pts = 50,  cuenta = "cavar", meta = 5000},
    {id = "cavar_25000",   nombre = "TALADRO LEGENDARIO", txt = "CAVA 25000 BLOQUES",               pts = 100, cuenta = "cavar", meta = 25000},
    {id = "dinamita",      nombre = "BUM!",               txt = "USA DINAMITA EN LA MINA",          pts = 10},
    -- minerales
    {id = "primer_mineral", nombre = "PRIMER TESORO",     txt = "SACA TU PRIMER MINERAL",           pts = 10},
    {id = "diamante",      nombre = "BRILLA BRILLA",      txt = "SACA UN DIAMANTE",                 pts = 25},
    {id = "gema_rara",     nombre = "GEMA LEGENDARIA",    txt = "SACA LA GEMA MAS RARA DE UN LUGAR", pts = 50},
    {id = "combo_10",      nombre = "COMBO X10",          txt = "HAZ UN COMBO MINERO DE 10",        pts = 25},
    {id = "reliquia",      nombre = "ARQUEOLOGO",         txt = "ENCUENTRA UNA RELIQUIA",           pts = 10},
    -- dinero
    {id = "venta_1",       nombre = "PRIMERA VENTA",      txt = "VENDE MINERALES EN LA TIENDA",     pts = 10},
    {id = "venta_grande",  nombre = "VENTA GIGANTE",      txt = "VENDE $10K DE UNA SOLA VEZ",       pts = 25},
    {id = "total_1m",      nombre = "MILLONARIO",         txt = "GANA $1M EN TOTAL",                pts = 50,  meta = 1000000},
    {id = "total_1b",      nombre = "MULTIMILLONARIO",    txt = "GANA $1B EN TOTAL",                pts = 100, meta = 1000000000},
    -- profundidad
    {id = "m300",          nombre = "HASTA EL MAGMA",     txt = "BAJA A 300 METROS",                pts = 25,  meta = 300},
    {id = "corazon",       nombre = "CORAZON DE LA TIERRA", txt = "LLEGA AL FONDO Y TOMA SU CORAZON", pts = 50},
    {id = "atravesar",     nombre = "DEL OTRO LADO",      txt = "ATRAVIESA TODO EL PLANETA",        pts = 100},
    -- tienda
    {id = "primera_mejora", nombre = "MEJORADO",          txt = "COMPRA TU PRIMERA MEJORA",         pts = 10},
    {id = "mejora_max",    nombre = "AL MAXIMO",          txt = "SUBE UNA MEJORA HASTA EL TOPE",    pts = 50},
    {id = "puntas_5",      nombre = "COLECCIONISTA",      txt = "TEN 5 PUNTAS DE TALADRO",          pts = 25,  meta = 5},
    -- viajes
    {id = "viaje",         nombre = "PASAPORTE",          txt = "VIAJA A OTRO PAIS",                pts = 25},
    {id = "paises_6",      nombre = "TROTAMUNDOS",        txt = "CONOCE 6 LUGARES",                 pts = 50,  meta = 6},
    -- enemigos y jefes
    {id = "bichos_25",     nombre = "CAZABICHOS",         txt = "VENCE A 25 ENEMIGOS",              pts = 10,  meta = 25},
    {id = "bichos_250",    nombre = "EXTERMINADOR",       txt = "VENCE A 250 ENEMIGOS",             pts = 50,  meta = 250},
    {id = "gusano",        nombre = "GUSANO REY",         txt = "VENCE AL GUSANO REY",              pts = 50},
    -- DOOMSDAY (los 6 LOGROS de la 3.0)
    {id = "doom_1",        nombre = "SOBREVIVIENTE",      txt = "SOBREVIVE A UN DOOMSDAY",          pts = 25},
    {id = "rey_3",         nombre = "REY DESTRONADO",     txt = "VENCE AL REY DEL FIN 3 VECES",     pts = 100, meta = 3},
    {id = "ds_25",         nombre = "CAZADOR DE DOOMSITA", txt = "JUNTA 25 DOOMSITA",               pts = 25,  meta = 25},
    {id = "meteoro",       nombre = "LLUVIA MORADA",      txt = "ATRAPA DOOMSITA DE METEORITO",     pts = 25},
    {id = "taladro_doom",  nombre = "TALADRO DOOMSDAY",   txt = "COMPRA EL TALADRO DOOMSDAY",       pts = 50},
    {id = "iman_ds",       nombre = "IMAN DOOMSITA",      txt = "COMPRA EL IMAN DOOMSITA",          pts = 25},
    -- (4.0) CHOQUE DE PLANETAS, FORJA y COBRE ESPECIAL
    {id = "cobre_1",       nombre = "COBRE ESPECIAL",     txt = "SACA TU PRIMER COBRE ESPECIAL",    pts = 10},
    {id = "forja_1",       nombre = "HERRERO",            txt = "FABRICA ALGO EN LA FORJA",         pts = 10,  meta = 1},
    {id = "forja_10",      nombre = "MAESTRO HERRERO",    txt = "FABRICA 10 COSAS EN LA FORJA",     pts = 25,  meta = 10},
    {id = "taladro_ds",    nombre = "TALADRO DOOMSITA",   txt = "FABRICA EL TALADRO DOOMSITA",      pts = 50},
    {id = "armadura",      nombre = "ARMADURA COMPLETA",  txt = "ARMADURA DOOMSITA Y BOTAS",        pts = 50},
    {id = "choque",        nombre = "CHOQUE DE PLANETAS", txt = "MIRA CHOCAR LOS PLANETAS",         pts = 25},
    -- secretos (salen como ??? hasta que los ganas)
    {id = "cofre_ds",      nombre = "COFRE DEL FIN",      txt = "ABRE UN COFRE DOOMSITA",           pts = 50,  secreto = true},   -- (4.0)
    {id = "rescate",       nombre = "AL RESCATE",         txt = "UN DRON TE RESCATO",               pts = 10,  secreto = true},
    {id = "corazones",     nombre = "ROBOT DE CORAZONES", txt = "JUNTA TODOS LOS CORAZONES",        pts = 100, secreto = true},
    {id = "agujero",       nombre = "HORIZONTE DE EVENTOS", txt = "VENCE AL AGUJERO NEGRO",         pts = 100, secreto = true},
}
-- cada bloque que se cava (lo llama sacarCuadro)
function MUNDO.LGX.cavo(ch, q, porDinamita)
    local LG = MUNDO.LG
    if not LG then return end
    LG.sumar("cavar", 1)
    -- (porDinamita tambien llega con la PUNTA IMAN y la ANCHA: la dinamita se revisa en MUNDO.LGX.revisar)
    if q.mineral then
        if cargaTotal() < valorDe("mochila") then   -- (si la mochila esta llena no te lo llevas)
            LG.ganar("primer_mineral")
            local mi = MIN[q.mineral]
            if mi and mi.nombre == "DIAMANTE" then LG.ganar("diamante") end
            if q.mineral == 8 then LG.ganar("gema_rara") end
        end
    elseif ch == "c" then LG.ganar("reliquia") end
end
-- cada medio segundo: los contadores y medallas que el juego ya guarda
function MUNDO.LGX.revisar()
    local LG = MUNDO.LG
    if not save or not save.puntas then return end
    LG.progreso("total_1m", save.total or 0)
    LG.progreso("total_1b", save.total or 0)
    LG.progreso("m300", save.record or 0)
    if (save.corazones or 0) >= 1 then LG.ganar("corazon") end
    if (save.medallas or 0) >= 1 then LG.ganar("atravesar") end
    local mejoro, tope = false, false
    for _, m in ipairs(MEJORAS) do
        local n = save[m.id] or 1
        if n > 1 then mejoro = true end
        if #m.val > 1 and n >= #m.val then tope = true end
    end
    if mejoro then LG.ganar("primera_mejora") end
    if tope then LG.ganar("mejora_max") end
    local np = 0
    for _, p in ipairs(PUNTAS) do if save.puntas[p.id] then np = np + 1 end end
    LG.progreso("puntas_5", np)
    local nv = 0
    for i = 1, #PAISES do if save.paises and save.paises[i] and save.paises[i].visto then nv = nv + 1 end end
    if nv >= 2 then LG.ganar("viaje") end
    LG.progreso("paises_6", nv)
    LG.progreso("bichos_25", save.derrotados or 0)
    LG.progreso("bichos_250", save.derrotados or 0)
    if save.gusano then LG.ganar("gusano") end
    if save.agujero then LG.ganar("agujero") end
    if MUNDO.todos then LG.ganar("corazones") end
    -- los 6 LOGROS de la 3.0 (MUNDO.V3.LOGROS) tambien dan su logro nuevo
    if (save.doomsday or 0) >= 1 then LG.ganar("doom_1") end
    LG.progreso("rey_3", save.doomsday or 0)
    LG.progreso("ds_25", save.dsTotal or 0)
    if (save.meteoros or 0) >= 1 then LG.ganar("meteoro") end
    if save.puntas.doomsday then LG.ganar("taladro_doom") end
    if (save.imands or 1) >= 2 then LG.ganar("iman_ds") end
    if MUNDO.V2 and (MUNDO.V2.combo or 0) >= 10 then LG.ganar("combo_10") end
    if venta and (venta.total or 0) > 0 then
        LG.ganar("venta_1")
        if venta.total >= 10000 then LG.ganar("venta_grande") end
    end
    if rescate then LG.ganar("rescate") end
    if #dinamitas > 0 then LG.ganar("dinamita") end   -- hay una dinamita prendida (la mecha dura 1.3 s)
    if MUNDO.V4 then MUNDO.V4.revisarLogros(LG) end   -- (4.0) FORJA y COBRE ESPECIAL
end
-- el fondo de la pantalla de LOGROS: el mismo del titulo (cielo, el corte de la tierra y el robot cavando)
function MUNDO.LGX.fondo()
    local g = love.graphics
    for k = 1, #CIELO do color(CIELO[k]); rect(0, (k - 1) * 11, W, 12) end
    color(C.amarillo, 0.25); g.circle("fill", 180, 50, 12 + math.sin(tiempo * 2))
    color(C.amarillo); g.circle("fill", 180, 50, 8)
    color(C.blanco, 0.9)
    local nx = (tiempo * 5) % 260 - 40
    rect(nx, 44, 22, 5); rect(nx + 5, 41, 12, 4)
    g.setColor(0.32, 0.55, 0.4); g.polygon("fill", -10, 62, 50, 40, 110, 62)
    g.setColor(0.28, 0.5, 0.37); g.polygon("fill", 90, 62, 160, 36, 230, 62)
    g.setColor(1, 1, 1, 1)
    if ARTE.titulo then g.draw(ARTE.titulo, 0, 0) end
    local pa = PAISES[MUNDO.pais].pasto
    color(pa[1]); rect(0, 60, W, 2)
    dibujarRobot(17, 64 + (tiempo * 20) % 128, 1, tiempo * 30, true, "abajo", false)
end
MUNDO.LG = require("logros")
MUNDO.LG.iniciar({
    juego = "excavabot", ancho = W, alto = H,
    lista = MUNDO.LGX.LISTA,
    fondo = MUNDO.LGX.fondo,
    actualizarFondo = function(dt) tiempo = tiempo + dt end,   -- el robot del fondo sigue cavando
    revisar = MUNDO.LGX.revisar,
    sonarMenu = function() sonar(SFX.menu) end,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.oscuro, fondo = C.fondo},
})
MUNDO.LG.enganchar()
-- la opcion LOGROS en el TITULO (antes de SALIR) y en la PAUSA (antes de GUARDAR Y SALIR)
table.insert(TITULO_OPS, #TITULO_OPS, "LOGROS")
table.insert(PAUSA_OPS, #PAUSA_OPS, "LOGROS")
-- (logros) fin

-- =====================================================================
-- (4.0) ACTUALIZACION 4.0 "DOOMSDAY: CHOQUE DE PLANETAS"  (ideas de Maximo)
--   * DOOMSDAY 2: dos planetas chocan y el REY DEL FIN trae su MASCARA DE METAL (evento.lua,
--     el mismo archivo en todos los juegos). Lluvia de pedazos de planeta durante el DOOMSDAY.
--   * Evento por TIEMPO LIMITADO: hasta el 28 de febrero de 2027. Despues ya no llega el DOOMSDAY.
--   * LA FORJA (forja.lua): con DOOMSITA y COBRE ESPECIAL se fabrican taladros, armaduras,
--     municion, bloques y objetos. Se abre en la PAUSA y en la TIENDA (boton X).
--   * COBRE ESPECIAL: rosa-naranja con venas turquesa que brillan (a media hondura; mas en el DOOMSDAY).
--   * BLOQUES (como en los juegos de bloques, pero propios): ESCALERA, ANTORCHA y SOPORTE (boton Y).
--   * COFRES NUEVOS: de MADERA, HIERRO, ORO y DOOMSITA, con animacion al abrirse.
--   Todo vive en MUNDO.V4 (el archivo ya casi no tiene variables locales libres).
-- =====================================================================
MUNDO.V4 = {
    D = {n = 0, x = {}, y = {}, ch = {}},       -- ANTORCHAS, COBRE y COFRES DOOMSITA en pantalla (los apunta rehacerLote)
    cofres = {},                                -- cofres que se estan abriendo (4 como maximo; se reusan)
    BLOQUES = {"escaleras", "antorchas", "soportes"},
    LETRA_BLOQUE = {escaleras = "L", antorchas = "T", soportes = "S"},
    BLOQUE_DE = {L = "escaleras", T = "antorchas", S = "soportes"},
    NOMBRE_BLOQUE = {escaleras = "ESCALERA", antorchas = "ANTORCHA", soportes = "SOPORTE"},
    PROPIO = {E = true, L = true, T = true, S = true, Z = true},
    bloque = 1, bombaT = 0, brujT = 0, bru = {ok = false, x = 0, y = 0}, aviso2 = nil,
    COBRE = {1, 0.55, 0.45}, VENA = {0.25, 1, 0.85},
    COLS_COBRE = {{1, 0.55, 0.45}, {0.25, 1, 0.85}, {1, 1, 1}},
    COLS_DS = {{0.7, 0.2, 1}, {1, 0.15, 0.3}, {1, 0.7, 1}},
    COLS_ORO = {C.amarillo, C.naranja, C.blanco},
    COL_DINAMITA_DS = {0.62, 0.18, 0.9},
    BOT_PAUSA = {{"A", "OK"}, {"START", "SEGUIR"}},
    cache = {},
}
MUNDO.V4.EV = require("evento")
MUNDO.VACIO = {["."] = true, L = true, T = true}   -- cuadros que se dibujan como hueco

-- ---------------------------------------------------------------- cuadros nuevos
CUADRO.E = {dureza = 2, nec = 2}   -- COBRE ESPECIAL (taladro nivel 2)
CUADRO.L = {dureza = 1, nec = 1}   -- ESCALERA (se pasa a traves; la dinamita la quita)
CUADRO.T = {dureza = 1, nec = 1}   -- ANTORCHA (se pasa a traves; la dinamita la quita)
CUADRO.S = {dureza = 3, nec = 1}   -- SOPORTE de madera (las rocas del DOOMSDAY no te caen debajo)
CUADRO.Z = {dureza = 1, nec = 1}   -- COFRE DOOMSITA (sale en el DOOMSDAY)
PASA.L, PASA.T = true, true
for _, t in ipairs({"E", "L", "T", "S", "Z"}) do TIPOS[#TIPOS + 1] = t end   -- al final: los dibujos de antes no cambian

-- ---------------------------------------------------------------- dibujos (se hacen UNA vez en el ATLAS)
MUNDO.V4.PAL_COFRE = {   -- o orilla, L tapa clara, S brillo, W madera, G veta, B fleje, R remache, K candado, k cerradura
    madera   = {o = {0.16, 0.09, 0.04}, L = {0.82, 0.57, 0.28}, S = {1, 0.95, 0.8}, W = {0.62, 0.38, 0.16}, G = {0.42, 0.24, 0.09},
                B = {0.52, 0.55, 0.6}, R = {0.88, 0.9, 0.95}, K = {1, 0.82, 0.2}, k = {0.35, 0.22, 0.05}},
    hierro   = {o = {0.1, 0.08, 0.08}, L = {0.62, 0.47, 0.32}, S = {1, 1, 1}, W = {0.46, 0.33, 0.22}, G = {0.3, 0.2, 0.12},
                B = {0.38, 0.43, 0.53}, R = {0.78, 0.84, 0.95}, K = {0.85, 0.88, 0.95}, k = {0.15, 0.15, 0.2}},
    oro      = {o = {0.2, 0.1, 0.02}, L = {0.62, 0.25, 0.18}, S = {1, 1, 0.8}, W = {0.45, 0.15, 0.12}, G = {0.3, 0.08, 0.07},
                B = {0.95, 0.72, 0.15}, R = {1, 0.95, 0.55}, K = {1, 0.2, 0.3}, k = {0.5, 0.05, 0.1}},
    doomsita = {o = {0.04, 0.01, 0.06}, L = {0.32, 0.13, 0.42}, S = {1, 0.85, 1}, W = {0.18, 0.07, 0.25}, G = {0.1, 0.03, 0.14},
                B = {0.7, 0.2, 1}, R = {1, 0.65, 1}, K = {1, 0.15, 0.3}, k = {1, 0.8, 0.85}},
}
MUNDO.V4.DIB_COFRE = {   -- 3 dibujos (la veta de la madera cambia)
    {"........", "oSLLLLLo", "oRWGWWRo", "oBBKKBBo", "oBWkKGBo", "oBGWWWBo", "oRWWGWRo", "ooBBBBoo"},
    {"........", "oLSLLLLo", "oRWWGWRo", "oBBKKBBo", "oBGkKWBo", "oBWWGWBo", "oRGWWWRo", "ooBBBBoo"},
    {"........", "oLLSLLLo", "oRGWWWRo", "oBBKKBBo", "oBWkKWBo", "oBWGWGBo", "oRWGWWRo", "ooBBBBoo"},
}
MUNDO.V4.DIB_COBRE = {   -- o orilla, c cobre, h brillo, d sombra, t vena turquesa, w vena que brilla
    {"...t....", ".occ.t..", "ohccd.t.", ".odd..t.", "..t..occ", ".t..ohcd", "t....odw", "..t....."},
    {"....t...", "..t.occ.", ".t.ohccd", "..t.odd.", "occ...t.", "hccd..t.", "odd....w", "....t..."},
    {"t.......", ".t..occ.", "..tohccd", "...todd.", ".occ.t..", "ohccd.t.", ".odd...w", "......t."},
}
function MUNDO.V4.zonaIdx(ZZ)   -- (solo cuando se hace el ATLAS)
    for i, zz in ipairs(ZONAS) do if zz == ZZ then return i end end
    return 1
end
function MUNDO.V4.estiloCofre(zn) return (zn <= 2) and "madera" or ((zn == 3) and "hierro" or "oro") end
function MUNDO.V4.pintar(P, dib, pal)
    for y = 1, 8 do
        local fila = dib[y]
        for x = 1, 8 do
            local c = pal[fila:sub(x, x)]
            if c then P(x - 1, y - 1, c) end
        end
    end
end
MUNDO.V4.ARTE = {
    c = function(v, P, ZZ)   -- COFRE: madera arriba, hierro en la zona 3, oro en lo hondo
        local V4 = MUNDO.V4
        V4.pintar(P, V4.DIB_COFRE[v], V4.PAL_COFRE[V4.estiloCofre(V4.zonaIdx(ZZ))])
    end,
    Z = function(v, P, ZZ)   -- COFRE DOOMSITA: negro y morado con candado rojo
        local V4 = MUNDO.V4
        for y = 0, 7 do for x = 0, 7 do P(x, y, ZZ.hueco, 0.9 + ((x * 3 + y * 5 + v) % 4) * 0.05) end end
        V4.pintar(P, V4.DIB_COFRE[v], V4.PAL_COFRE.doomsita)
    end,
    E = function(v, P, ZZ)   -- COBRE ESPECIAL: roca oscura con pepitas rosa-naranja y venas turquesa
        local V4 = MUNDO.V4
        local rc = ZZ.roca
        for y = 0, 7 do for x = 0, 7 do P(x, y, rc, 0.6 + ((x * 7 + y * 13 + v * 5) % 5) * 0.035) end end
        for x = 0, 6 do P(x, 0, rc, 0.85); P(0, x, rc, 0.8) end
        for x = 1, 7 do P(x, 7, rc, 0.42); P(7, x, rc, 0.45) end
        local cu = V4.COBRE
        V4.pintar(P, V4.DIB_COBRE[v], {o = {cu[1] * 0.45, cu[2] * 0.4, cu[3] * 0.4}, c = cu, h = {1, 0.86, 0.78},
            d = {cu[1] * 0.72, cu[2] * 0.62, cu[3] * 0.6}, t = V4.VENA, w = {0.85, 1, 1}})
    end,
    L = function(v, P)       -- ESCALERA de madera (lo demas transparente: se ve el hueco)
        local m, mc, mo = {0.62, 0.42, 0.2}, {0.8, 0.58, 0.3}, {0.38, 0.24, 0.1}
        for y = 0, 7 do P(1, y, mc); P(2, y, m); P(5, y, m); P(6, y, mo) end
        for _, y in ipairs({1, 5}) do for x = 2, 5 do P(x, y, mc) end; for x = 3, 4 do P(x, y + 1, mo, 1, 0.8) end end
        P(1, (v * 3) % 8, m, 0.8)
    end,
    T = function(v, P)       -- ANTORCHA: palito, cabeza de metal y llama
        local palo, palo2 = {0.55, 0.33, 0.13}, {0.72, 0.48, 0.22}
        for y = 4, 7 do P(3, y, palo2); P(4, y, palo) end
        P(2, 3, {0.32, 0.32, 0.38}); P(3, 3, {0.55, 0.55, 0.62}); P(4, 3, {0.45, 0.45, 0.52}); P(5, 3, {0.28, 0.28, 0.33})
        local tip = (v == 2) and 4 or 3
        P(tip, 0, {1, 0.95, 0.55})
        for x = 2, 5 do P(x, 1, {1, 0.55, 0.12}); P(x, 2, {1, 0.4, 0.08}) end
        P(3, 1, {1, 0.92, 0.5}); P(4, 1, {1, 0.85, 0.35}); P(3, 2, {1, 1, 0.8}); P(4, 2, {1, 0.9, 0.5})
    end,
    S = function(v, P)       -- SOPORTE: marco de vigas con cruz y tornillos
        local fondo, viga, clara, cruz = {0.22, 0.14, 0.08}, {0.58, 0.38, 0.18}, {0.78, 0.55, 0.28}, {0.46, 0.3, 0.14}
        for y = 0, 7 do for x = 0, 7 do P(x, y, fondo, 0.9 + ((x + y * 3 + v) % 3) * 0.06) end end
        for k = 1, 6 do P(k, k, cruz); P(7 - k, k, cruz) end
        for x = 0, 7 do P(x, 0, clara); P(x, 1, viga) end
        for y = 0, 7 do P(0, y, viga); P(1, y, clara, 0.9); P(6, y, viga); P(7, y, viga, 0.7) end
        for x = 0, 7 do P(x, 7, viga, 0.6) end
        P(1, 1, {0.85, 0.87, 0.92}); P(6, 1, {0.85, 0.87, 0.92}); P(1, 6, {0.7, 0.72, 0.78}); P(6, 6, {0.7, 0.72, 0.78})
    end,
}
MUNDO.V4.texFinalBase = MUNDO.TEX.final
function MUNDO.TEX.final(tipo, z, v, P, ZZ, ac, id, ox, oy)
    MUNDO.V4.texFinalBase(tipo, z, v, P, ZZ, ac, id, ox, oy)
    local f = MUNDO.V4.ARTE[tipo]
    if f then f(v, P, ZZ) end   -- (el cofre "c" de antes se dibuja igual en crearAtlas, y aqui se pinta el nuevo encima)
end

-- ---------------------------------------------------------------- los taladros que se hacen en la FORJA
-- (al final de la lista de puntas: las partidas guardadas no se mueven)
PUNTAS[#PUNTAS + 1] = {id = "cobre_esp", nombre = "TALADRO DE COBRE", precio = 0, col = {1, 0.55, 0.45}, forja = true,
    txt = "FORJA: RAPIDO, ANCHO Y CON SUERTE"}
PUNTAS[#PUNTAS + 1] = {id = "doomsita_f", nombre = "TALADRO DOOMSITA", precio = 0, col = {0.75, 0.25, 1}, forja = true,
    txt = "FORJA: TODOS LOS PODERES, +3 FUERZA"}
RAPIDEZ_PUNTA.cobre_esp, FUERZA_PUNTA.cobre_esp = 0.4, 2
RAPIDEZ_PUNTA.doomsita_f, FUERZA_PUNTA.doomsita_f = 0.25, 3
PODERES.ancha.cobre_esp = true
for _, t in pairs(PODERES) do t.doomsita_f = true end
MUNDO.CON_SUERTE.cobre_esp, MUNDO.CON_SUERTE.doomsita_f = true, true
MUNDO.V4.comprarPuntaBase = comprarPunta
comprarPunta = function(p)
    if p.forja and not save.puntas[p.id] then
        sonar(SFX.no)
        avisar("SE FABRICA EN LA FORJA (BOTON X)", C.naranja, 2.2)
        return
    end
    return MUNDO.V4.comprarPuntaBase(p)
end

-- ---------------------------------------------------------------- COBRE ESPECIAL en las minas
-- se siembra una vez en cada mina (las nuevas y las de las partidas de antes); la mina nueva lo trae siempre
function MUNDO.V4.sembrar(forzar)
    if not save or not mapa[1] then return 0 end
    local sem = PAISES[MUNDO.pais].sem
    local marca = "|" .. sem .. "|"
    local hay = (save.cobreSem or ""):find(marca, 1, true) ~= nil
    if hay and not forzar then return 0 end
    if not hay then save.cobreSem = (save.cobreSem or "") .. marca end
    local g = love.math.newRandomGenerator((MUNDO.semillaDe(MUNDO.pais) * 13 + 4040) % 2147483647)
    local fondo = MUNDO.base - SUP
    local r1, r2 = SUP + math.floor(fondo * 0.18), SUP + math.floor(fondo * 0.8)
    local puso = 0
    for k = 1, math.floor((r2 - r1) / 5) do
        local r, c = g:random(r1, r2), g:random(1, COLS)
        local horiz = g:random() < 0.6
        for q = 0, g:random(1, 3) - 1 do
            local rr, cc = horiz and r or (r + q), horiz and (c + q) or c
            local fila = mapa[rr]
            if fila and rr <= r2 and cc <= COLS and not enCuartoPuesto(rr) then
                local ch = fila[cc]
                if ch == "t" or ch == "r" or ch == "p" then fila[cc] = "E"; puso = puso + 1 end
            end
        end
    end
    DIBUJO.sucio = true
    MUNDO.V4.sembrados = puso
    return puso
end
MUNDO.V4.generarBase = generarMina
generarMina = function(semilla)
    MUNDO.V4.generarBase(semilla)
    MUNDO.V4.sembrar(true)
end
MUNDO.V4.mapaBase = MUNDO.mapaDeTexto
function MUNDO.mapaDeTexto(s)
    local ok = MUNDO.V4.mapaBase(s)
    if ok then MUNDO.V4.sembrar(false) end
    return ok
end

-- ---------------------------------------------------------------- cavar los cuadros nuevos y abrir cofres
MUNDO.V4.sacarBase = sacarCuadro
sacarCuadro = function(c, r, porDinamita)
    local V4 = MUNDO.V4
    local ch = letra(c, r)
    if V4.PROPIO[ch] then V4.sacarPropio(ch, c, r, porDinamita); return end
    if ch == "c" then V4.abrirCofre(c, r, nil) end
    return V4.sacarBase(c, r, porDinamita)
end
function MUNDO.V4.sacarPropio(ch, c, r, porDinamita)
    local V4 = MUNDO.V4
    local F = V4.FJ
    local cx, cy = (c - 1) * T + 4, (r - 1) * T + 4
    mapa[r][c] = "."
    DIBUJO.sucio = true
    if MUNDO.LGX then MUNDO.LGX.cavo(ch, CUADRO[ch], porDinamita) end
    if ch == "E" then
        local n = 1
        if MUNDO.suerteActiva() and rnd() < (MUNDO.suerte()) then n = 2 end   -- con suerte, doble
        if MUNDO.V3.dd then n = n + 1 end                                    -- en el DOOMSDAY vale mas
        F.agregar("cobreesp", n)
        flotar((n > 1) and ("COBRE ESPECIAL X" .. n .. "!") or "+COBRE ESPECIAL", cx - 30, cy - 6, V4.COBRE)
        chispazo(cx, cy, 10, V4.COLS_COBRE)
        sonar(SFX.raro)
        if MUNDO.LG then MUNDO.LG.ganar("cobre_1") end
    elseif ch == "Z" then
        V4.abrirCofre(c, r, "doomsita")
        local ds, cu = rnd(3, 6), rnd(2, 4)
        save.doomsita = math.min(99999, (save.doomsita or 0) + ds)
        save.dsTotal = math.min(9999999, (save.dsTotal or 0) + ds)
        F.agregar("cobreesp", cu)
        avisar("COFRE DOOMSITA: +" .. ds .. " DS Y +" .. cu .. " COBRE", C.morado, 3)
        sonar(SFX.reliquia)
        chispazo(cx, cy, 18, V4.COLS_DS)
        if MUNDO.LG then MUNDO.LG.ganar("cofre_ds") end
    else   -- un bloque que pusiste: regresa a tu bolsa
        F.devolver(V4.BLOQUE_DE[ch], 1)
        chispazo(cx, cy, 5, V4.COLS_COBRE)
    end
end
function MUNDO.V4.abrirCofre(c, r, estilo)
    local V4 = MUNDO.V4
    local zn = zonaDe(math.max(0, r - SUP))
    if not estilo then
        estilo = V4.estiloCofre(zn)
        -- (4.0) los cofres de HIERRO y de ORO tambien traen COBRE ESPECIAL
        local extra = (estilo == "hierro") and 1 or ((estilo == "oro") and 2 or 0)
        if extra > 0 then
            V4.FJ.agregar("cobreesp", extra)
            flotar("+" .. extra .. " COBRE ESPECIAL", (c - 1) * T - 22, (r - 1) * T - 14, V4.COBRE)
        end
    end
    local A, slot = V4.cofres, nil
    for k = 1, 4 do
        local a = A[k]
        if not a then a = {t = 99}; A[k] = a end
        if a.t >= 1 then slot = a; break end
    end
    slot = slot or A[1]
    slot.x, slot.y, slot.t, slot.tipo, slot.zn = (c - 1) * T, (r - 1) * T, 0, (estilo == "doomsita") and "Z" or "c", zn
end
-- los pedazos del cofre (cuerpo y tapa) para la animacion: se hacen una vez por ATLAS
function MUNDO.V4.quadsCofre(tipo, zn)
    local V4 = MUNDO.V4
    if V4.atlasQ ~= ATLAS then V4.atlasQ = ATLAS; V4.QC = {c = {}, Z = {}} end
    local q = V4.QC[tipo][zn]
    if not q then
        local qx, qy = QUAD[tipo][zn][1]:getViewport()
        local aw, ah = ATLAS:getDimensions()
        q = {love.graphics.newQuad(qx, qy + 4, T, 4, aw, ah), love.graphics.newQuad(qx, qy + 1, T, 3, aw, ah)}
        V4.QC[tipo][zn] = q
    end
    return q[1], q[2]
end

-- ---------------------------------------------------------------- golpes: ARMADURAS, BOTAS y SOPORTES
MUNDO.V4.danarBase = danar
danar = function(n, txt)
    local F = MUNDO.V4.FJ
    if txt == "PUM! CAISTE MUY FUERTE" and F.tiene("botas") then return end
    if txt == "UNA ROCA TE CAYO ENCIMA!" and MUNDO.V4.bajoSoporte() then
        if j.inv <= 0 then flotar("SOPORTE!", j.x - 10, j.y - 8, MUNDO.V4.COBRE); j.inv = 0.4 end
        return
    end
    local a = F.tiene("armadura_ds") and 0.35 or (F.tiene("armadura_cobre") and 0.15 or 0)
    if a > 0 and n then n = math.max(1, math.floor(n * (1 - a) + 0.5)) end
    return MUNDO.V4.danarBase(n, txt)
end
function MUNDO.V4.bajoSoporte()
    local cc, rr = math.floor((j.x + 3) / T) + 1, math.floor((j.y + 3) / T) + 1
    for r = rr - 4, rr - 1 do
        for c = cc - 1, cc + 1 do if letra(c, r) == "S" then return true end end
    end
    return false
end
-- MOCHILA GRANDE (FORJA): +25% de espacio por nivel
MUNDO.V4.valorBase = valorDe
valorDe = function(id)
    local v = MUNDO.V4.valorBase(id)
    if id == "mochila" and v and MUNDO.V4.FJ then
        local n = MUNDO.V4.FJ.nivel("mochila")
        if n > 0 then v = math.floor(v * (1 + 0.25 * n)) end
    end
    return v
end
-- DINAMITA DOOMSITA (FORJA): B la usa primero; explota 5x5 y le pega mas al REY DEL FIN
MUNDO.V4.dinamitaBase = ponerDinamita
ponerDinamita = function()
    local F = MUNDO.V4.FJ
    if F.cantidad("dinamita_ds") > 0 and metros() >= 1 then
        F.usar("dinamita_ds", 1)
        dinamitas[#dinamitas + 1] = {x = j.x + 3, y = j.y + j.h - 2, t = 1.3, ds = true}
        sonar(SFX.mecha)
        avisar("DINAMITA DOOMSITA! CORRE!", C.morado, 1.3)
        return
    end
    return MUNDO.V4.dinamitaBase()
end
MUNDO.V4.explotarV3 = explotar
explotar = function(dn)
    if dn.ds then   -- el anillo de afuera (el centro 3x3 lo hace la explosion de siempre)
        local c, r = math.floor(dn.x / T) + 1, math.floor(dn.y / T) + 1
        for dr = -2, 2 do for dc = -2, 2 do
            if math.abs(dr) == 2 or math.abs(dc) == 2 then
                local l = letra(c + dc, r + dr)
                if l ~= "." and l ~= "n" and l ~= "f" and not CUADRO[l].irrompible and (not CUADRO[l].ultra or MUNDO.rompe(CUADRO[l])) and r + dr > SUP then
                    particula((c + dc - 1) * T + 4, (r + dr - 1) * T + 4, rnd(-70, 70), rnd(-110, -10), 0.7, MUNDO.V4.COL_DINAMITA_DS, 2)
                    sacarCuadro(c + dc, r + dr, true)
                end
            end
        end end
        for _, b in ipairs(bichos) do
            if not b.muerto and not b.jefe and math.abs(b.x - dn.x) < 34 and math.abs(b.y - dn.y) < 34 then b.muerto = true; ganar(20) end
        end
        chispazo(dn.x, dn.y, 16, MUNDO.V4.COLS_DS)
    end
    MUNDO.V4.explotarV3(dn)
    local d = MUNDO.V3.dd
    if dn.ds and d and d.fase == "rey" and d.rey then
        local R = d.rey
        local dx, dy = dn.x - R.x, (dn.y - camY) - (R.y + 15)
        if dx * dx + dy * dy < 60 * 60 then R.hp = R.hp - 25; R.flash = 0.3 end   -- + los 25 de siempre: 50
    end
end
-- BOMBA DE CHOQUE (FORJA): se usa sola si te queda poca vida
function MUNDO.V4.bomba()
    local V4, V = MUNDO.V4, MUNDO.V3
    V4.FJ.usar("bomba", 1)
    V4.bombaT = 3
    local bl = valorDe("blindaje")
    j.vida = math.min(bl, j.vida + bl * 0.25)
    j.inv = math.max(j.inv, 1.5)
    V.limpiar(V.rocas); V.limpiar(V.grietas)
    for _, b in ipairs(bichos) do
        if not b.muerto and not b.jefe and math.abs(b.x - j.x) < 60 and math.abs(b.y - j.y) < 60 then
            b.muerto = true
            chispazo(b.x + 3, b.y + 2, 6, V4.COLS_DS)
        end
    end
    if V.dd and V.dd.fase == "rey" and V.dd.rey then V.dd.rey.hp = V.dd.rey.hp - 20; V.dd.rey.flash = 0.3 end
    sacudir(0.5, 0.9, C.morado)
    chispazo(j.x + 3, j.y + 3, 30, V4.COLS_DS)
    sonar(SFX.boom)
    avisar("BOMBA DE CHOQUE! TE SALVO", C.morado, 2.5)
    V4.FJ.guardar()
end

-- ---------------------------------------------------------------- BLOQUES: ESCALERA, ANTORCHA y SOPORTE
function MUNDO.V4.enEscalera()
    local c = math.floor((j.x + 3) / T) + 1
    return letra(c, math.floor((j.y + 3.5) / T) + 1) == "L" or letra(c, math.floor((j.y + j.h - 0.5) / T) + 1) == "L"
end
function MUNDO.V4.hayBloques()
    local F = MUNDO.V4.FJ
    for _, id in ipairs(MUNDO.V4.BLOQUES) do if F.cantidad(id) > 0 then return true end end
    return false
end
function MUNDO.V4.quiereBloque() return estado == "jugando" and MUNDO.V4.hayBloques() end
function MUNDO.V4.yApretada()   -- la Y del control esta abajo (y hay bloques que poner)
    if not MUNDO.V4.quiereBloque() then return false end
    local lista = CONTROLES.todos()
    for n = 1, #lista do
        local js = lista[n]
        if js:isGamepad() and js:isGamepadDown("y") then return true end
    end
    return false
end
function MUNDO.V4.ponerBloque()
    local V4 = MUNDO.V4
    local F = V4.FJ
    local L = V4.BLOQUES
    if not V4.hayBloques() then sonar(SFX.no); avisar("SIN BLOQUES: HAZLOS EN LA FORJA", C.gris, 2); return end
    if entrada.abajo then   -- ABAJO + Y: cambia de bloque
        for k = 1, #L do
            V4.bloque = V4.bloque % #L + 1
            if F.cantidad(L[V4.bloque]) > 0 then break end
        end
        local id = L[V4.bloque]
        sonar(SFX.menu)
        avisar("BLOQUE: " .. V4.NOMBRE_BLOQUE[id] .. " (" .. F.cantidad(id) .. ")", C.naranja, 1.5)
        return
    end
    if F.cantidad(L[V4.bloque]) <= 0 then   -- se acabo el que traias: el siguiente que tengas
        for k = 1, #L do if F.cantidad(L[k]) > 0 then V4.bloque = k; break end end
    end
    local id = L[V4.bloque]
    local ch = V4.LETRA_BLOQUE[id]
    local cc, fila = math.floor((j.x + 3) / T) + 1, math.floor((j.y + 3.5) / T) + 1
    local c, r = cc, fila
    if ch == "S" then c = cc + (j.mira or 1)          -- el SOPORTE va enfrente
    elseif letra(c, r) == ch then r = r - 1 end       -- la ESCALERA y la ANTORCHA en tu lugar (o arriba si ya hay)
    if r <= SUP or r >= PROF - 1 or c < 1 or c > COLS or letra(c, r) ~= "." or enCuartoPuesto(r) or j.dig then
        sonar(SFX.no); avisar("AQUI NO SE PUEDE PONER", C.gris, 1.2); return
    end
    mapa[r][c] = ch
    DIBUJO.sucio = true
    F.usar(id, 1)
    sonar(SFX.compra)
    chispazo((c - 1) * T + 4, (r - 1) * T + 4, 6, V4.COLS_COBRE)
end

-- ---------------------------------------------------------------- DOOMSDAY 2: el choque de planetas
-- al empezar el DOOMSDAY salen COFRES DOOMSITA y mas COBRE ESPECIAL cerca de ti
MUNDO.V4.forzarBase = MUNDO.V3.forzarDoomsday
function MUNDO.V3.forzarDoomsday()
    local ya = MUNDO.V3.dd
    MUNDO.V4.forzarBase()
    if not ya and MUNDO.V3.dd then MUNDO.V4.alEmpezarDoom() end
end
function MUNDO.V4.alEmpezarDoom()
    local cc, rr = math.floor((j.x + 3) / T) + 1, math.floor((j.y + 3) / T) + 1
    local puso, cofres = 0, 0
    for k = 1, 60 do
        if puso >= 8 then break end
        local c, r = rnd(1, COLS), rr + rnd(-6, 14)
        local fila = mapa[r]
        if fila and r > SUP + 2 and r < MUNDO.base - 2 and not enCuartoPuesto(r) and (c ~= cc or r ~= rr) then
            local ch = fila[c]
            if ch == "t" or ch == "r" or ch == "p" then
                if cofres < 2 then fila[c] = "Z"; cofres = cofres + 1 else fila[c] = "E" end
                puso = puso + 1
            end
        end
    end
    DIBUJO.sucio = true
    MUNDO.V4.EV.limpiarLluvia()
end
-- el REY DEL FIN ahora es el de evento.lua: TRAJE AZUL, CAPA y MASCARA DE METAL con visor rojo
MUNDO.V4.reyAzul = MUNDO.V3.dibujarRey   -- (antes) el REY con casco azul de la 3.0
function MUNDO.V3.dibujarRey(cx, y, s, flash)
    local V = MUNDO.V3
    local c = V.cine
    local modo = "parado"
    if c then modo = (c.tipo == "fin") and "derrota" or ((c.t > 1.6) and "risa" or "parado")
    elseif V.dd and V.dd.rey and V.dd.rey.furia then modo = "furia" end
    MUNDO.V4.EV.dibujarVillano(cx, y, s, tiempo, modo, flash)
end
-- la escena de cine: los planetas chocan detras del REY DEL FIN
MUNDO.V4.cineBase = MUNDO.V3.dibujarCine   -- (antes) solo el REY con fondo rojo
function MUNDO.V3.dibujarCine()
    local V = MUNDO.V3
    local c = V.cine
    local EV = MUNDO.V4.EV
    local ini = c.tipo == "ini"
    if ini then
        EV.dibujarChoque(c.t, 0, 0, W + 40, H, 1)   -- (mas ancho que la pantalla: los planetas quedan a la derecha del REY)
        if c.t > 2 and MUNDO.LG then MUNDO.LG.ganar("choque") end
    else
        EV.dibujarChoque(c.t + 3, 0, 0, W + 40, H, 0.7)     -- queda el planeta ardiendo
        color(C.negro, 0.35); rect(0, 0, W, H)
    end
    -- el REY DEL FIN a la izquierda, temblando
    local tx, ty = rnd(-1, 1), rnd(-1, 1)
    local ry = 58
    if ini then ry = 58 - math.max(0, 1 - c.t * 1.5) * 60 + math.floor(math.sin(tiempo * 3) * 2)
    else ry = 58 + math.max(0, c.t - 3.2) * 30 end
    local flash = (not ini) and (math.floor(tiempo * 12) % 2 == 0) and c.t < 3.2
    V.dibujarRey(46 + tx, ry + ty, 2.1, flash)
    -- barras negras de cine y lo que dice (igual que en la 3.0)
    local b = math.floor(math.min(1, c.t * 3) * 36)
    color(C.negro); rect(0, 0, W, b); rect(0, H - b, W, b)
    color(C.rojo, 0.8); rect(0, b - 1, W, 1); rect(0, H - b, W, 1)
    if b < 36 then return end
    textoCentro(ini and "!! CHOQUE DE PLANETAS !!" or "FIN DEL DOOMSDAY", 6, 1, (math.floor(tiempo * 6) % 2 == 0) and C.rojo or C.amarillo)
    textoCentro("EL REY DEL FIN DICE:", 20, 1, C.azul)
    local d = c.dice[c.frase] or c.dice[1]
    local col = ini and C.amarillo or C.blanco
    textoCentro(d[1], H - 31, 2, col)
    textoCentro(d[2], H - 17, 2, col)
end
-- encima del HUD: la lluvia de pedazos de planeta (debajo de la barra) y el bloque que traes
MUNDO.V4.hudBase = MUNDO.V3.dibujarHUD
function MUNDO.V3.dibujarHUD()
    local V4 = MUNDO.V4
    if MUNDO.V3.dd and not MUNDO.V3.cine and not rescate then
        love.graphics.push()
        love.graphics.translate(0, 20)
        V4.EV.dibujarLluvia(W, H - 20)
        love.graphics.pop()
    end
    V4.hudBase()
    V4.dibujarHUD()
end
function MUNDO.V4.dibujarHUD()
    local V4 = MUNDO.V4
    if MUNDO.V3.cine or rescate or not V4.hayBloques() then return end
    local id = V4.BLOQUES[V4.bloque]
    local n = V4.FJ.cantidad(id)
    color(C.negro, 0.6); rect(2, 187, 22, 11)
    if n > 0 then
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(ATLAS, QUAD[V4.LETRA_BLOQUE[id]][1][1], 3, 188)
    end
    texto(MUNDO.V3.numero(n), 13, 190, 1, (n > 0) and C.blanco or C.gris)
end

-- ---------------------------------------------------------------- cada cuadro
MUNDO.V4.v3Actualizar = MUNDO.V3.actualizar
function MUNDO.V3.actualizar(dt)
    MUNDO.V4.actualizar(dt)
    return MUNDO.V4.v3Actualizar(dt)
end
function MUNDO.V4.actualizar(dt)
    local V4, V = MUNDO.V4, MUNDO.V3
    if V4.aviso2 then
        V4.aviso2 = V4.aviso2 - dt
        if V4.aviso2 <= 0 then V4.aviso2 = nil; avisar("FORJA Y COBRE ESPECIAL! (PAUSA)", C.naranja, 4) end
    end
    local A = V4.cofres
    for k = 1, #A do if A[k].t < 1 then A[k].t = A[k].t + dt end end
    V4.EV.lluvia(dt, (V.dd and not V.cine) and 40 or 0)   -- (sin DOOMSDAY solo terminan de caer)
    if V.dd and not V.cine and math.floor(tiempo * 0.7) ~= math.floor((tiempo - dt) * 0.7) then
        temblor = math.max(temblor, 0.3)   -- cae un pedazo grande: la mina se sacude
    end
    local F = V4.FJ
    if V4.bombaT > 0 then V4.bombaT = V4.bombaT - dt end
    if V4.bombaT <= 0 and not rescate and not final and j.vida > 0 and j.vida < valorDe("blindaje") * 0.3 and F.cantidad("bomba") > 0 then
        V4.bomba()
    end
    if F.tiene("brujula") then
        V4.brujT = V4.brujT - dt
        if V4.brujT <= 0 then V4.brujT = 0.6; V4.buscarCobre() end
    else V4.bru.ok = false end
end
function MUNDO.V4.buscarCobre()
    local B = MUNDO.V4.bru
    local cc, rr = math.floor((j.x + 3) / T) + 1, math.floor((j.y + 3) / T) + 1
    local mejor, bx, by = 1e9, nil, nil
    for r = math.max(1, rr - 50), math.min(PROF, rr + 50) do
        local fila = mapa[r]
        if fila then
            for c = 1, COLS do
                if fila[c] == "E" then
                    local d = (c - cc) * (c - cc) + (r - rr) * (r - rr)
                    if d < mejor then mejor, bx, by = d, c, r end
                end
            end
        end
    end
    B.ok = bx ~= nil and mejor > 1
    if bx then B.x, B.y = (bx - 1) * T + 4, (by - 1) * T + 4 end
end

-- ---------------------------------------------------------------- dibujos en la mina (despues de la oscuridad)
function MUNDO.V4.dibujarMina(oscuro)
    local V4 = MUNDO.V4
    local g = love.graphics
    local D = V4.D
    -- ANTORCHAS: alumbran los cuadros de alrededor (por niveles, como la luz de los juegos de bloques)
    if oscuro > 0 then
        local nt = 0
        for k = 1, D.n do
            if D.ch[k] == "T" and nt < 6 then
                nt = nt + 1
                local x, y = D.x[k], D.y[k] - camY
                for nivel = 1, 2 do
                    local rad = (nivel == 1) and 16 or 8
                    local sx, sy = g.transformPoint(x - rad, y - rad)
                    g.setScissor(math.max(0, math.floor(sx)), math.max(0, math.floor(sy)), T + rad * 2, T + rad * 2)
                    g.setColor(1, 1, 1, oscuro * ((nivel == 1) and 0.45 or 0.5))
                    g.draw(lote, 0, -camY)
                end
                g.setScissor()
            end
        end
    end
    if D.n > 0 then
        g.setBlendMode("add")
        for k = 1, D.n do
            local ch, x, y = D.ch[k], D.x[k], D.y[k] - camY
            if ch == "T" then
                local f = 0.85 + 0.15 * math.sin(tiempo * 11 + x)
                local a = (0.03 + 0.07 * oscuro) * f   -- luz suave: 3 circulos que se suman (mas fuerte en el centro)
                g.setColor(1, 0.55, 0.2, a); g.circle("fill", x + 4, y + 2, 15 * f, 16)
                g.setColor(1, 0.6, 0.25, a); g.circle("fill", x + 4, y + 2, 10 * f, 14)
                g.setColor(1, 0.85, 0.45, a * 1.5); g.circle("fill", x + 4, y + 2, 5, 10)
            elseif ch == "E" then
                local a = 0.5 + 0.5 * math.sin(tiempo * 3 + x * 0.3 + y * 0.2)   -- las venas turquesa brillan poquito
                g.setColor(0.25, 1, 0.85, a * (0.04 + oscuro * 0.12)); g.rectangle("fill", x + 1, y + 1, 6, 6)
                local k = math.floor(tiempo * 5 + x + y) % 8   -- y una chispita que recorre la vena
                g.setColor(0.6, 1, 0.95, 0.25 + 0.5 * a); g.rectangle("fill", x + ((k < 4) and (3 - k) or (k - 4)), y + ((k < 4) and k or (7 - (k - 4))), 1, 1)
            else
                g.setColor(0.8, 0.2, 1, (0.08 + 0.05 * math.sin(tiempo * 5 + x)) * (0.4 + oscuro)); g.circle("fill", x + 4, y + 4, 7, 12)
            end
        end
        g.setBlendMode("alpha")
    end
    -- cofres que se abren: la tapa se levanta, sale luz, chispas y monedas
    local A = V4.cofres
    for k = 1, #A do
        local a = A[k]
        if a.t < 1 then
            local cuerpo, tapa = V4.quadsCofre(a.tipo, a.zn)
            local p, x, y = a.t, a.x, a.y - camY
            local ds = a.tipo == "Z"
            local luz = (1 - p) * 0.3
            g.setBlendMode("add")
            if ds then g.setColor(0.8, 0.25, 1, luz) else g.setColor(1, 0.85, 0.3, luz) end
            g.polygon("fill", x + 2, y + 4, x + 6, y + 4, x + 8, y - 8, x, y - 8)
            g.setBlendMode("alpha")
            local fin = (p > 0.7) and (1 - (p - 0.7) / 0.3) or 1
            g.setColor(1, 1, 1, fin)
            g.draw(ATLAS, cuerpo, x, y + 4)
            g.draw(ATLAS, tapa, x, y + 4, -math.min(1, p * 3) * 1.9, 1, 1, 0, 3)
            local cols = ds and V4.COLS_DS or V4.COLS_ORO
            for s = 0, 5 do
                local ang = s * 1.05 + p * 4
                local rr = 3 + p * 14
                color(cols[s % 3 + 1], 1 - p)
                rect(math.floor(x + 4 + math.cos(ang) * rr), math.floor(y + 2 + math.sin(ang) * rr * 0.7), 1, 1)
            end
            for s = -1, 1 do   -- monedas (o cristales) que brincan
                local h = p * 1.6
                color(ds and V4.COLS_DS[1] or C.amarillo, fin)
                rect(math.floor(x + 3 + s * 4 * p * 2), math.floor(y + 2 - (h - h * h) * 26), 2, 2)
            end
        end
    end
    -- la BRUJULA: una flechita turquesa que apunta al COBRE ESPECIAL mas cercano
    local B = V4.bru
    if B.ok and estado == "jugando" and not rescate and not j.dig then
        local cx, cy = j.x + 3, j.y + 3
        local dx, dy = B.x - cx, B.y - cy
        local d = math.max(1, math.sqrt(dx * dx + dy * dy))
        dx, dy = dx / d, dy / d
        local px, py = cx + dx * 11, cy + dy * 11 - camY
        local pul = 0.6 + 0.4 * math.sin(tiempo * 6)
        g.setColor(0.25, 1, 0.85, pul)
        g.polygon("fill", px + dx * 3, py + dy * 3, px - dy * 2 - dx, py + dx * 2 - dy, px + dy * 2 - dx, py - dx * 2 - dy)
    end
end

-- ---------------------------------------------------------------- textos (se arman solo si cambian)
function MUNDO.V4.txtDinero(n)
    local K = MUNDO.V4.cache
    if K.din ~= n then K.din = n; K.sDin = din(n) end
    return K.sDin
end
function MUNDO.V4.txtMina()
    local K = MUNDO.V4.cache
    if K.pais ~= MUNDO.pais then K.pais = MUNDO.pais; K.sMina = "MINA DE " .. PAISES[MUNDO.pais].nombre end
    return K.sMina
end
MUNDO.V4.NOVEDAD = {"NUEVO 4.0: CHOQUE DE PLANETAS!", "FORJA Y COBRE ESPECIAL!"}
-- (antes) "NUEVO: LOGROS Y TEXTURAS NUEVAS!"
function MUNDO.V4.dibujarAvisoTitulo(y)
    local EV = MUNDO.V4.EV
    local fase = math.floor(tiempo / 3) % 3   -- 0: el evento, 1 y 2: lo nuevo
    local s, col
    if fase == 0 then
        s = EV.textoAviso()
        col = EV.activo() and ((math.floor(tiempo * 3) % 2 == 0) and C.rojo or C.amarillo) or C.gris
    else
        s = MUNDO.V4.NOVEDAD[fase]
        col = (fase == 1) and C.naranja or MUNDO.V4.COBRE
    end
    local w = textoAncho(s)
    color(C.negro, 0.6); rect(math.floor((W - w) / 2) - 4, y, w + 8, 10)
    textoCentro(s, y + 2, 1, col)
end

-- ---------------------------------------------------------------- botones: FORJA en la PAUSA y en la TIENDA, Y pone bloques
MUNDO.V4.accionBase = accionReal
accionReal = function(a)
    local V4 = MUNDO.V4
    local propia = (a == "bloque") or (estado == "pausa" and a == "aceptar" and PAUSA_OPS[menu.pausa] == "FORJA")
        or (estado == "tienda" and a == "teleporte")
    if not propia then return V4.accionBase(a) end
    if ultimo[a] and tiempo - ultimo[a] < 0.06 then return end
    ultimo[a] = tiempo
    if a == "bloque" then
        if estado == "jugando" and not final and not rescate then V4.ponerBloque() end
        return
    end
    sonar(SFX.menu)
    V4.FJ.pantalla()
end
table.insert(PAUSA_OPS, #PAUSA_OPS, "FORJA")   -- antes de GUARDAR Y SALIR
MUNDO.V2.BOT_TIENDA[#MUNDO.V2.BOT_TIENDA + 1] = {"X", "FORJA"}
MUNDO.V3.AYUDA[6] = "Y: PONER BLOQUE   ABAJO+Y: CAMBIAR"

-- ---------------------------------------------------------------- LOGROS de la 4.0 (los revisa MUNDO.LGX.revisar)
function MUNDO.V4.revisarLogros(LG)
    local F = MUNDO.V4.FJ
    if not F then return end
    LG.progreso("forja_1", F.fabricadas or 0)
    LG.progreso("forja_10", F.fabricadas or 0)
    if F.tiene("taladro_ds") then LG.ganar("taladro_ds") end
    if F.tiene("armadura_ds") and F.tiene("botas") then LG.ganar("armadura") end
    if F.material("cobreesp") > 0 then LG.ganar("cobre_1") end
end

-- ---------------------------------------------------------------- LA FORJA: iconos y recetas
MUNDO.V4.ICONO = {}
do
    local g = love.graphics
    local I = MUNDO.V4.ICONO
    local function taladro(x, y, c1, c2, brillo)
        g.setColor(0.35, 0.35, 0.42); g.rectangle("fill", x + 5, y + 1, 6, 3)
        g.setColor(c1[1], c1[2], c1[3]); g.polygon("fill", x + 3, y + 4, x + 13, y + 4, x + 8, y + 15)
        g.setColor(c2[1], c2[2], c2[3]); g.polygon("fill", x + 4, y + 6, x + 12, y + 6, x + 11, y + 8, x + 5, y + 8)
        g.polygon("fill", x + 6, y + 10, x + 10, y + 10, x + 9, y + 12, x + 7, y + 12)
        g.setColor(1, 1, 1, brillo); g.rectangle("fill", x + 5, y + 4, 1, 3)
    end
    local function peto(x, y, c1, c2)
        g.setColor(c1[1] * 0.6, c1[2] * 0.6, c1[3] * 0.6); g.rectangle("fill", x + 1, y + 2, 4, 4); g.rectangle("fill", x + 11, y + 2, 4, 4)
        g.setColor(c1[1], c1[2], c1[3]); g.polygon("fill", x + 3, y + 2, x + 13, y + 2, x + 13, y + 11, x + 8, y + 15, x + 3, y + 11)
        g.setColor(c2[1], c2[2], c2[3]); g.rectangle("fill", x + 7, y + 4, 2, 8)
        g.setColor(1, 1, 1, 0.45); g.rectangle("fill", x + 4, y + 3, 2, 6)
    end
    I.taladro_cobre = function(x, y) taladro(x, y, MUNDO.V4.COBRE, MUNDO.V4.VENA, 0.5) end
    I.taladro_ds = function(x, y)
        g.setColor(0.8, 0.2, 1, 0.3 + 0.15 * math.sin(tiempo * 5)); g.circle("fill", x + 8, y + 9, 8, 12)
        taladro(x, y, {0.6, 0.15, 0.85}, {1, 0.2, 0.35}, 0.6)
    end
    I.armadura_cobre = function(x, y) peto(x, y, MUNDO.V4.COBRE, MUNDO.V4.VENA) end
    I.armadura_ds = function(x, y) peto(x, y, {0.55, 0.15, 0.8}, {1, 0.2, 0.35}) end
    I.botas = function(x, y)
        local c = MUNDO.V4.COBRE
        g.setColor(c[1], c[2], c[3]); g.rectangle("fill", x + 2, y + 3, 4, 9); g.rectangle("fill", x + 9, y + 3, 4, 9)
        g.rectangle("fill", x + 2, y + 10, 6, 4); g.rectangle("fill", x + 9, y + 10, 6, 4)
        g.setColor(0.25, 1, 0.85); g.rectangle("fill", x + 2, y + 6, 4, 1); g.rectangle("fill", x + 9, y + 6, 4, 1)
        g.setColor(0.3, 0.2, 0.15); g.rectangle("fill", x + 2, y + 14, 6, 1); g.rectangle("fill", x + 9, y + 14, 6, 1)
    end
    I.dinamita_ds = function(x, y)
        for k = 0, 2 do
            g.setColor(0.62, 0.18, 0.9); g.rectangle("fill", x + 2 + k * 4, y + 5, 3, 9)
            g.setColor(1, 0.7, 1); g.rectangle("fill", x + 2 + k * 4, y + 7, 3, 1)
        end
        g.setColor(0.7, 0.7, 0.7); g.rectangle("fill", x + 7, y + 2, 1, 3)
        g.setColor(1, 0.9, 0.3); g.rectangle("fill", x + 7, y + 1, 1, 1)
    end
    I.bomba = function(x, y)
        g.setColor(0.2, 0.12, 0.3); g.circle("fill", x + 8, y + 9, 6, 14)
        g.setColor(1, 0.3, 0.4); g.ellipse("line", x + 8, y + 9, 7.5, 2.5, 16)
        g.setColor(0.6, 0.6, 0.65); g.rectangle("fill", x + 10, y + 1, 2, 3)
        g.setColor(1, 0.9, 0.3); g.rectangle("fill", x + 11, y, 1, 1)
        g.setColor(1, 1, 1, 0.5); g.rectangle("fill", x + 5, y + 6, 2, 2)
    end
    local function bloque(ch) return function(x, y) g.setColor(1, 1, 1, 1); g.draw(ATLAS, QUAD[ch][1][1], x, y, 0, 2, 2) end end
    I.escaleras, I.antorchas, I.soportes = bloque("L"), bloque("T"), bloque("S")
    I.brujula = function(x, y)
        g.setColor(0.55, 0.4, 0.2); g.circle("fill", x + 8, y + 8, 7, 16)
        g.setColor(0.9, 0.92, 0.88); g.circle("fill", x + 8, y + 8, 5, 14)
        g.setColor(0.25, 1, 0.85); g.polygon("fill", x + 8, y + 3, x + 10, y + 8, x + 6, y + 8)
        g.setColor(1, 0.3, 0.3); g.polygon("fill", x + 8, y + 13, x + 10, y + 8, x + 6, y + 8)
    end
    I.mochila = function(x, y, nivel)
        local c = MUNDO.V4.COBRE
        g.setColor(0.45, 0.3, 0.18); g.rectangle("fill", x + 3, y + 3, 10, 12)
        g.setColor(c[1], c[2], c[3]); g.rectangle("fill", x + 4, y + 8, 8, 5)
        g.setColor(0.3, 0.2, 0.1); g.rectangle("fill", x + 5, y + 1, 6, 2)
        g.setColor(0.25, 1, 0.85); g.rectangle("fill", x + 7, y + 9, 2, 2)
    end
    I.vender_cobre = function(x, y)
        g.setColor(1, 0.8, 0.15); g.circle("fill", x + 10, y + 10, 5, 12)
        g.setColor(1, 0.95, 0.5); g.rectangle("fill", x + 9, y + 7, 2, 6)
        local c = MUNDO.V4.COBRE
        g.setColor(c[1], c[2], c[3]); g.polygon("fill", x + 2, y + 6, x + 6, y + 2, x + 9, y + 5, x + 5, y + 9)
        g.setColor(0.25, 1, 0.85); g.rectangle("fill", x + 5, y + 4, 1, 3)
    end
end
MUNDO.V4.RECETAS = {
    {id = "taladro_cobre", nombre = "TALADRO DE COBRE", cat = "TALADROS", txt = "RAPIDO, ANCHO Y +2 DE FUERZA",
     costo = {cobreesp = 12, dinero = 20000}},
    {id = "taladro_ds", nombre = "TALADRO DOOMSITA", cat = "TALADROS", txt = "TODOS LOS PODERES Y +3 DE FUERZA",
     costo = {doomsita = 40, cobreesp = 20}, requiere = "taladro_cobre"},
    {id = "armadura_cobre", nombre = "ARMADURA DE COBRE", cat = "ARMADURAS", txt = "TE QUITAN 15% MENOS DE VIDA",
     costo = {cobreesp = 10, dinero = 15000}},
    {id = "armadura_ds", nombre = "ARMADURA DOOMSITA", cat = "ARMADURAS", txt = "TE QUITAN 35% MENOS DE VIDA",
     costo = {doomsita = 30, cobreesp = 15}, requiere = "armadura_cobre"},
    {id = "botas", nombre = "BOTAS DE COBRE", cat = "ARMADURAS", txt = "YA NO TE LASTIMAS AL CAER",
     costo = {cobreesp = 6, dinero = 5000}},
    {id = "dinamita_ds", nombre = "DINAMITA DOOMSITA", cat = "MUNICION", txt = "B: EXPLOTA 5X5 Y PEGA DOBLE AL REY",
     costo = {doomsita = 10, cobreesp = 2}, cuantos = 3, max = 9},
    {id = "bomba", nombre = "BOMBA DE CHOQUE", cat = "MUNICION", txt = "SE USA SOLA SI TE QUEDA POCA VIDA",
     costo = {doomsita = 12, cobreesp = 4}, cuantos = 2, max = 4},
    {id = "escaleras", nombre = "ESCALERAS", cat = "BLOQUES", txt = "Y: PONLA Y SUBE SIN GASOLINA",
     costo = {cobreesp = 1, dinero = 300}, cuantos = 10, max = 60},
    {id = "antorchas", nombre = "ANTORCHAS", cat = "BLOQUES", txt = "Y: PONLA Y ALUMBRA LA MINA",
     costo = {cobreesp = 1, dinero = 200}, cuantos = 8, max = 48},
    {id = "soportes", nombre = "SOPORTES", cat = "BLOQUES", txt = "Y: TE CUBRE DE LAS ROCAS DOOMSDAY",
     costo = {cobreesp = 2, dinero = 500}, cuantos = 6, max = 36},
    {id = "brujula", nombre = "BRUJULA DE COBRE", cat = "OBJETOS", txt = "UNA FLECHA TE LLEVA AL COBRE",
     costo = {cobreesp = 5, dinero = 8000}},
    {id = "mochila", nombre = "MOCHILA GRANDE", cat = "OBJETOS", txt = "+25% DE ESPACIO POR NIVEL", max = 2,
     costo = {cobreesp = 4, dinero = 10000}, costos = {{cobreesp = 4, dinero = 10000}, {cobreesp = 10, doomsita = 10}}},
    {id = "vender_cobre", nombre = "VENDER COBRE ESPECIAL", cat = "OBJETOS", txt = "TE PAGAN $1,500 POR CADA UNO",
     costo = {cobreesp = 1}, repetir = true},
}
for _, r in ipairs(MUNDO.V4.RECETAS) do r.icono = MUNDO.V4.ICONO[r.id] end
MUNDO.V4.PRECIO_COBRE = 1500
function MUNDO.V4.alFabricar(id, nivel)
    local V4 = MUNDO.V4
    if id == "taladro_cobre" or id == "taladro_ds" then
        local pid = (id == "taladro_cobre") and "cobre_esp" or "doomsita_f"
        save.puntas[pid] = true
        save.punta = pid
        avisar("YA TRAES EL " .. ((id == "taladro_cobre") and "TALADRO DE COBRE" or "TALADRO DOOMSITA"), C.naranja, 2.5)
    elseif id == "vender_cobre" then
        ganar(V4.PRECIO_COBRE)
        save.total = math.min(DIN_MAX, (save.total or 0) + V4.PRECIO_COBRE)
    elseif V4.LETRA_BLOQUE[id] then
        for k, b in ipairs(V4.BLOQUES) do if b == id then V4.bloque = k end end
    end
    guardar()
end
MUNDO.V4.FJ = require("forja")
MUNDO.V4.FJ.iniciar({
    juego = "excavabot", ancho = W, alto = H,
    materiales = {
        {id = "doomsita", nombre = "DOOMSITA", corto = "DOOMSITA", col = {0.7, 0.25, 1},
         tener = function() return save and save.doomsita or 0 end,
         gastar = function(n) save.doomsita = math.max(0, (save.doomsita or 0) - n) end},
        {id = "cobreesp", nombre = "COBRE ESPECIAL", corto = "COBRE", col = MUNDO.V4.COBRE},   -- lo guarda la FORJA
        {id = "dinero", nombre = "DINERO", dinero = true,
         tener = function() return save and save.dinero or 0 end,
         gastar = function(n) save.dinero = math.max(0, save.dinero - n) end},
    },
    recetas = MUNDO.V4.RECETAS,
    sonarMenu = function() sonar(SFX.menu) end,
    alFabricar = MUNDO.V4.alFabricar,
    formatoDinero = din,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.oscuro, fondo = C.fondo},
})
MUNDO.V4.FJ.enganchar()
-- (4.0) fin

-- MaximotOS: MENU RAPIDO (SELECT en la consola, F1 en la PC): seguir, guardar, cargar, brillo, volumen, salir, apagar
require("menurapido").poner({nombre = "EXCAVABOT", guardar = function() if save then guardar() end end})
