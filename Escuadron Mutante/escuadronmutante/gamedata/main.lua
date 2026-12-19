-- =====================================================================
-- ESCUADRON MUTANTE MAXIMOT  -  juego original para MaximotOS (LOVE 11.5)
-- =====================================================================
-- En la ACADEMIA MAXIMOT estudian chavos con super poderes. Un dia llega
-- EL ROBAPODER, un robot que quiere robarse todos los poderes del mundo.
-- Cuatro alumnos salen a detenerlo y se cambian entre ellos con L / R:
--   * CHISPA: lanza rayos de energia. Sus rayos prenden los BOTONES que
--     abren las PUERTAS DE ENERGIA. Y = SUPER RAYO.
--   * NIEVE: congela a los robots (y te puedes parar encima de ellos).
--     Y = PUENTE DE HIELO para cruzar huecos muy grandes.
--   * ROCO: super fuerte. Rompe los BLOQUES ROTOS y EMPUJA CAJAS.
--     Y = TERREMOTO.
--   * LUNA: se teletransporta. Con Y cruza las PAREDES DELGADAS moradas.
--     Salta mas alto y su luna regresa como bumeran.
-- 5 zonas, cada una con su jefe. Monedas, tienda, corazones y vidas.
-- Consola: cruceta mueve, A salta, B ataca, Y poder, L / R cambia de heroe,
--          START pausa, SELECT menu rapido, SELECT+START salir
-- PC:      flechas, Z = A, X = B, C = X, V = Y, Q / E = L / R, Enter = START,
--          Esc = pausa / atras, F1 = menu rapido, F11 pantalla completa
-- Todo (dibujos, niveles, musica y sonidos) sale de este codigo.
--   * (2.0) DOOMSDAY CON CHOQUE DE PLANETAS, EL PLANETA ROTO Y EL REY DEL FIN (hasta el 28 de febrero de 2027),
--     LA FORJA, COFRES, BLOQUES (X), BOMBAS (ABAJO+B), TORRETAS (ARRIBA+X) y el DRON DOOMSITA
--   * (logros) LOGROS: GANA PUNTOS MAXIMOT (PM). 28 logros con cartel, sonido y su pantalla (TITULO y PAUSA).
--   * (texturas) TEXTURAS NUEVAS: la tierra con piedritas y grietas (3 dibujos), los fondos y los personajes
--     con luz y sombra
-- =====================================================================
local W, H = 320, 240
local TS, MH = 16, 15
local lg = love.graphics
local floor, min, max, sin, cos, abs, sqrt = math.floor, math.min, math.max, math.sin, math.cos, math.abs, math.sqrt
local rnd = love.math.random
local tiempo = 0
local canvas
local escala, offX, offY = 2, 0, 0
-- local VERSION = "V1.0"   (antes)
local VERSION = "V2.0"   -- (2.0)

local C = {
    negro = {0, 0, 0}, blanco = {1, 1, 1}, gris = {0.6, 0.62, 0.68}, oscuro = {0.16, 0.16, 0.24},
    rojo = {1, 0.3, 0.3}, naranja = {1, 0.6, 0.2}, amarillo = {1, 0.88, 0.3}, verde = {0.4, 0.92, 0.45},
    azul = {0.35, 0.6, 1}, cian = {0.45, 0.95, 1}, morado = {0.72, 0.45, 1}, crema = {1, 0.95, 0.85},
    panel = {0.07, 0.07, 0.13}, rosa = {1, 0.55, 0.75}, cafe = {0.6, 0.42, 0.25},
}
local COL_HEROE = {{1, 0.85, 0.2}, {0.5, 0.9, 1}, {1, 0.38, 0.3}, {0.75, 0.5, 1}}
local function color(c, a) lg.setColor(c[1], c[2], c[3], a or 1) end
local function rect(x, y, w, h) lg.rectangle("fill", x, y, w, h) end
local function solapa(ax, ay, aw, ah, b) return ax < b.x + b.w and ax + aw > b.x and ay < b.y + b.h and ay + ah > b.y end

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
    lg.setFont(FUENTE.img)
end
local function glifo(ch) return GLIFOS[ch] or GLIFOS[" "] end
local ANCHOS = {n = 0, t = {}}
local function textoAncho(s, t)
    local w = ANCHOS.t[s]
    if not w then
        local str = tostring(s)
        w = 0
        for i = 1, #str do w = w + #glifo(str:sub(i, i))[1] + 1 end
        w = max(0, w - 1)
        ANCHOS.n = ANCHOS.n + 1
        if ANCHOS.n > 500 then ANCHOS.t, ANCHOS.n = {}, 0 end
        ANCHOS.t[s] = w
    end
    return w * (t or 1)
end
local function texto(s, x, y, t, col, a)
    t = t or 1
    if col then color(col, a) end
    s = tostring(s)
    if s:find(FUENTE.raro) then s = s:gsub(FUENTE.raro, " ") end
    lg.print(s, floor(x), floor(y), 0, t, t)
end
local function textoCentro(s, y, t, col, a) texto(s, (W - textoAncho(s, t)) / 2, y, t, col, a) end
local function textoEn(s, cx, y, t, col, a) texto(s, cx - textoAncho(s, t) / 2, y, t, col, a) end
local function textoSombra(s, x, y, t, col)
    texto(s, x + (t or 1), y + (t or 1), t, C.negro, 0.7); texto(s, x, y, t, col)
end
local function textoCentroSombra(s, y, t, col) textoSombra(s, floor((W - textoAncho(s, t)) / 2), y, t, col) end

-- panel con esquinas redondeadas y botones de ayuda (como en Excavabot)
local function panel(x, y, w, h, borde, fondo, a)
    color(fondo or C.panel, a or 0.94)
    rect(x + 1, y + 1, w - 2, h - 2)
    color(borde or C.oscuro)
    rect(x + 1, y, w - 2, 1); rect(x + 1, y + h - 1, w - 2, 1)
    rect(x, y + 1, 1, h - 2); rect(x + w - 1, y + 1, 1, h - 2)
end
local COL_BOTON = {A = C.verde, B = C.rojo, X = C.azul, Y = C.amarillo, START = C.amarillo, L = C.gris, R = C.gris, ["L R"] = C.gris}
local function botones(lista, y)
    local ancho = 0
    for k, b in ipairs(lista) do ancho = ancho + textoAncho(b[1]) + 4 + 3 + textoAncho(b[2]) + ((k > 1) and 9 or 0) end
    local x = floor((W - ancho) / 2)
    for k, b in ipairs(lista) do
        if k > 1 then x = x + 9 end
        local wb = textoAncho(b[1]) + 4
        local cb = COL_BOTON[b[1]] or C.gris
        lg.setColor(cb[1] * 0.45, cb[2] * 0.45, cb[3] * 0.45); rect(x, y, wb, 8)
        color(cb); rect(x, y - 1, wb, 8)
        texto(b[1], x + 2, y + 1, 1, C.panel)
        x = x + wb + 3
        texto(b[2], x, y + 1, 1, C.blanco)
        x = x + textoAncho(b[2])
    end
end
-- las listas de botones se arman UNA vez (no tablas nuevas en cada cuadro)
local BOT = {
    elegir = {{"A", "ELEGIR"}}, heroes = {{"<>", "OTRO HEROE"}, {"B", "VOLVER"}},
    -- ruta = {{"A", "JUGAR"}, {"X", "TIENDA"}, {"B", "SALIR"}}, tienda = {{"A", "COMPRAR"}, {"B", "SALIR"}},   (antes)
    ruta = {{"A", "JUGAR"}, {"X", "TIENDA"}, {"Y", "FORJA"}, {"B", "SALIR"}}, tienda = {{"A", "COMPRAR"}, {"X", "FORJA"}, {"B", "SALIR"}},   -- (2.0)
    seguir = {{"A", "SEGUIR"}}, irTienda = {{"A", "IR A LA TIENDA"}}, perdiste = {{"A", "OTRA VEZ"}, {"B", "MAPA"}}, pausa = {{"A", "OK"}, {"START", "SEGUIR"}},
}

-- =====================================================================
-- CONTROLES
-- =====================================================================
local IN = {act = {}, ant = {}, pres = {}, t = {}, ultimo = 0}
local TECLAS = {izq = {"left"}, der = {"right"}, arriba = {"up"}, abajo = {"down"}, a = {"z", "space"}, b = {"x"},
    x = {"c"}, y = {"v"}, l1 = {"q"}, r1 = {"e"}, start = {"return", "kpenter"}}
local BOTONES = {izq = "dpleft", der = "dpright", arriba = "dpup", abajo = "dpdown", a = "a", b = "b", x = "x", y = "y",
    l1 = "leftshoulder", r1 = "rightshoulder", start = "start"}
function IN.leer(dt)
    local ahora = love.timer.getTime()
    local salto = ahora - IN.ultimo > 0.2      -- el juego estuvo congelado (menu rapido): no cuenta lo apretado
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
        IN.t[id] = d and ((IN.t[id] or 0) + dt) or 0
    end
end
function IN.rep(id)
    if IN.pres[id] then return true end
    local t = IN.t[id] or 0
    return t > 0.35 and floor((t - 0.35) / 0.09) ~= floor((t - 0.35 - love.timer.getDelta()) / 0.09)
end

-- =====================================================================
-- SONIDOS Y MUSICA (generados con SoundData, una sola vez)
-- =====================================================================
local Son = {fx = {}, on = true}
local function onda(f, t) return (sin(6.2832 * f * t) >= 0) and 1 or -1 end
function Son.gen(dur, fn, vol)
    local sr = 22050
    local n = floor(dur * sr)
    local sd = love.sound.newSoundData(n, sr, 16, 1)
    for i = 0, n - 1 do
        local t = i / sr
        sd:setSample(i, max(-1, min(1, fn(t, i / n) * (1 - i / n) * (vol or 0.3))))
    end
    return love.audio.newSource(sd, "static")
end
function Son.cargar()
    local ruido = function() return rnd() * 2 - 1 end
    local F = Son.fx
    F.salto = Son.gen(0.14, function(t, p) return onda(320 + 520 * p, t) end, 0.08)
    F.moneda = Son.gen(0.16, function(t, p) return onda(p < 0.35 and 988 or 1319, t) end, 0.07)
    F.rayo = Son.gen(0.12, function(t, p) return onda(1500 - 1100 * p, t) * 0.7 + ruido() * 0.3 end, 0.07)
    F.super = Son.gen(0.5, function(t, p) return onda(200 + 900 * (1 - p), t) * 0.6 + ruido() * 0.4 end, 0.12)
    F.hielo = Son.gen(0.18, function(t, p) return sin(6.2832 * (1800 + 600 * p) * t) end, 0.12)
    F.puente = Son.gen(0.45, function(t, p) return sin(6.2832 * (900 + 1400 * p) * t) * 0.7 + onda(2400, t) * 0.15 end, 0.13)
    F.golpe = Son.gen(0.12, function(t, p) return ruido() * 0.7 + onda(110, t) * 0.5 end, 0.16)
    F.romper = Son.gen(0.3, function(t, p) return ruido() * 0.8 + onda(70 + 50 * p, t) * 0.4 end, 0.16)
    F.terremoto = Son.gen(0.6, function(t, p) return ruido() * 0.6 + onda(45 + 20 * sin(t * 40), t) * 0.6 end, 0.2)
    F.tele = Son.gen(0.3, function(t, p) return sin(6.2832 * (300 + 1500 * p) * t) end, 0.12)
    F.dano = Son.gen(0.25, function(t, p) return onda(420 - 300 * p, t) end, 0.12)
    F.pop = Son.gen(0.18, function(t, p) return ruido() * 0.6 + onda(600 - 400 * p, t) * 0.4 end, 0.12)
    F.explota = Son.gen(0.55, function(t, p) return ruido() * (1 - p) end, 0.22)
    F.poder = Son.gen(0.35, function(t, p) local n = floor(p * 4); return onda(523 * (1 + n * 0.26), t) end, 0.08)
    F.menu = Son.gen(0.06, function(t) return onda(760, t) end, 0.06)
    F.no = Son.gen(0.18, function(t) return onda(140, t) end, 0.1)
    F.cambio = Son.gen(0.14, function(t, p) return onda(600 + 500 * p, t) end, 0.07)
    F.clank = Son.gen(0.16, function(t, p) return onda(1800, t) * 0.4 + onda(1270, t) * 0.4 + ruido() * 0.2 end, 0.1)
    F.bandera = Son.gen(0.4, function(t, p) local n = floor(p * 3); return onda(659 * (1 + n * 0.25), t) end, 0.08)
    F.robo = Son.gen(0.6, function(t, p) return onda(900 - 700 * p, t) * 0.6 + sin(6.2832 * 60 * t) * 0.4 end, 0.15)
    F.jefe = Son.gen(0.8, function(t, p) return onda(80 + 30 * sin(t * 18), t) end, 0.16)
    -- musica: una melodia heroica de 32 pasos que se repite
    local mel = {72, 0, 72, 74, 76, 0, 79, 0, 77, 76, 74, 0, 72, 0, 67, 0, 69, 0, 69, 71, 72, 0, 76, 0, 74, 72, 71, 0, 74, 0, 79, 0}
    local baj = {48, 55, 53, 55, 45, 52, 50, 55}
    local paso, sr = 0.19, 22050
    local n = floor(#mel * paso * sr)
    local sd = love.sound.newSoundData(n, sr, 16, 1)
    local function hz(m) return 440 * 2 ^ ((m - 69) / 12) end
    for i = 0, n - 1 do
        local t = i / sr
        local k = floor(t / paso)
        local dentro = (t - k * paso) / paso
        local v = 0
        local m = mel[k + 1]
        if m and m > 0 then v = v + onda(hz(m), t) * 0.05 * (1 - dentro * 0.7) end
        local b = baj[floor(k / 4) + 1]
        local fb = hz(b)
        local tri = 2 * abs(2 * ((t * fb) % 1) - 1) - 1
        v = v + tri * 0.08 * (1 - dentro * 0.4)
        if k % 2 == 0 and dentro < 0.12 then v = v + (rnd() * 2 - 1) * 0.04 end
        sd:setSample(i, v)
    end
    Son.musica = love.audio.newSource(sd, "static")
    Son.musica:setLooping(true)
    Son.musica:setVolume(0.6)
end
local function sonar(nombre)
    if not Son.on then return end
    local s = Son.fx[nombre]
    if s then s:stop(); s:play() end
end
function Son.aplicar()
    if Son.on then if not Son.musica:isPlaying() then Son.musica:play() end else Son.musica:stop() end
end

-- =====================================================================
-- ZONAS, NIVELES Y HEROES
-- =====================================================================
local ZONAS = {
    {nombre = "PATIO DE LA ACADEMIA", jefe = "topo", largo = 8,
     cielo = {{0.42, 0.7, 1}, {0.78, 0.92, 1}}, suelo = {0.62, 0.42, 0.28}, top = {0.35, 0.82, 0.35}, plat = {0.85, 0.62, 0.38},
     sil = {0.45, 0.62, 0.82}, sil2 = {0.33, 0.5, 0.7}},
    {nombre = "BOSQUE ELECTRICO", jefe = "avispa", largo = 9,
     cielo = {{0.1, 0.08, 0.28}, {0.18, 0.45, 0.5}}, suelo = {0.28, 0.24, 0.34}, top = {0.3, 0.95, 0.6}, plat = {0.55, 0.42, 0.3},
     sil = {0.1, 0.28, 0.28}, sil2 = {0.05, 0.16, 0.18}},
    {nombre = "FABRICA DE CHATARRA", jefe = "golem", largo = 10,
     cielo = {{0.5, 0.28, 0.2}, {0.95, 0.66, 0.36}}, suelo = {0.44, 0.44, 0.5}, top = {0.78, 0.74, 0.6}, plat = {0.75, 0.52, 0.2},
     sil = {0.38, 0.24, 0.2}, sil2 = {0.26, 0.16, 0.14}},
    {nombre = "CIUDAD DE NOCHE", jefe = "cangrejo", largo = 11,
     cielo = {{0.02, 0.03, 0.1}, {0.12, 0.16, 0.36}}, suelo = {0.32, 0.32, 0.4}, top = {0.58, 0.58, 0.68}, plat = {0.62, 0.62, 0.72},
     sil = {0.12, 0.14, 0.28}, sil2 = {0.07, 0.08, 0.18}},
    {nombre = "TORRE DEL ROBAPODER", jefe = "robapoder", largo = 12,
     cielo = {{0.18, 0.03, 0.1}, {0.55, 0.12, 0.25}}, suelo = {0.3, 0.2, 0.38}, top = {1, 0.32, 0.38}, plat = {0.58, 0.36, 0.62},
     sil = {0.18, 0.06, 0.16}, sil2 = {0.11, 0.03, 0.1}},
}

local HEROES = {
    {nombre = "CHISPA", vel = 100, salto = 320, costo = 50, fuente = "chispa",
     info = {"LANZA RAYOS DE ENERGIA", "B: RAYO DE ENERGIA", "Y: SUPER RAYO", "SUS RAYOS PRENDEN LOS BOTONES", "QUE ABREN LAS PUERTAS DE ENERGIA"}},
    {nombre = "NIEVE", vel = 95, salto = 320, costo = 35, fuente = "nieve",
     info = {"SE VUELVE DE HIELO", "B: BOLA DE HIELO (CONGELA)", "Y: PUENTE DE HIELO", "CRUZA HUECOS GIGANTES Y SE PARA", "ENCIMA DE LOS ROBOTS CONGELADOS"}},
    {nombre = "ROCO", vel = 85, salto = 305, costo = 40, fuente = "roco",
     info = {"EL MAS FUERTE DE LA ACADEMIA", "B: SUPER GOLPE", "Y: TERREMOTO", "ROMPE LOS BLOQUES ROTOS", "Y EMPUJA LAS CAJAS PESADAS"}},
    {nombre = "LUNA", vel = 115, salto = 335, costo = 25, fuente = "luna",
     info = {"SE TELETRANSPORTA", "B: LUNA BUMERAN", "Y: TELETRANSPORTE", "CRUZA LAS PAREDES DELGADAS", "CORRE Y SALTA MAS QUE NADIE"}},
}
local HIDX = {chispa = 1, nieve = 2, roco = 3, luna = 4}

-- tipos de cuadro del mapa
local T = {VACIO = 0, SUELO = 1, PLAT = 2, ROTO = 3, PARED = 4, PINCHO = 5, HIELO = 6, PUERTA = 7, BOTON = 8, BOTON_ON = 9}
local SOLIDO = {[1] = true, [3] = true, [4] = true, [5] = true, [6] = true, [7] = true}

-- tramos del nivel: 20 de ancho, se escriben las 9 filas de abajo (filas 6 a 14)
-- # suelo  = plataforma  R bloque roto  P pared delgada  ^ pinchos  D puerta de energia  S boton
-- o moneda  M moneda grande  h corazon  * estrella  b poder  C caja  F bandera
-- e robot  j saltarin  d dron  t torreta  z erizo
local TRAMOS = {
    inicio = {"....................", "....................", "....................", "....................",
        "....................", "......o.o.o.........", "####################", "####################", "####################"},
    plano = {"....................", "....................", ".........ooo........", ".......=====........",
        "....................", "..o.o.o......e...o..", "####################", "####################", "####################"},
    escalones = {"....................", "...........ooo......", "..........####......", "......o...####......",
        ".....###..####...j..", ".....###.#####......", "####################", "####################", "####################"},
    hueco = {"....................", "....................", "....................", "........ooo.........",
        "....................", "...o..............e.", "#######...##########", "#######...##########", "#######...##########"},
    plataformas = {"....................", "...........ooo......", "..........====......", "....ooo.........d...",
        "...====........===..", "....................", "###..............###", "###..............###", "###..............###"},
    nieve = {"....................", "....................", "....................", "....................",
        ".....oooooooo.......", "..o.................", "#####........#######", "#####........#######", "#####........#######"},
    roco = {"..........R.........", "..........R.........", "..........R.........", "..........R.........",
        "....o.o...R...ooo...", "..........R.....e...", "####################", "####################", "####################"},
    luna = {"..........P.........", "..........P.........", "..........P.........", "..........P.........",
        "....o.o...P...ooo...", "..........P.....e...", "####################", "####################", "####################"},
    chispa = {"............D.......", "............D.......", "............D.......", "............D.......",
        "............D..ooo..", "........S...D.......", "####################", "####################", "####################"},
    caja = {"....................", "..............ooM...", "............########", "............########",
        "............########", ".....C......########", "####################", "####################", "####################"},
    pinchos = {"....................", "....................", "....................", "........ooo.........",
        "......=====.........", "....................", "#####^^^^^^^^^######", "####################", "####################"},
    torreta = {"....................", "....................", "....................", "....................",
        ".........#..........", "..o.o....#....t.....", "####################", "####################", "####################"},
    drones = {"....................", "...d.........d......", "....................", "....ooo.....ooo.....",
        "....................", ".........z..........", "####################", "####################", "####################"},
    alto = {"..........ooo.......", ".........=====......", "....................", ".....====.....====..",
        "....................", "..........e.........", "####################", "####################", "####################"},
    saltarines = {"....................", "....................", "....................", "......o.o.o.o.......",
        "....................", "...j..........j.....", "####################", "####################", "####################"},
    pre = {"....................", "....................", "....................", "....................",
        "....................", ".F.......h....b.....", "####################", "####################", "####################"},
    arena = {"...................#", "...................#", "...................#", "...===........===..#",
        "...................#", "...................#", "####################", "####################", "####################"},
}
local SECUENCIA1 = {"inicio", "plano", "chispa", "escalones", "nieve", "plataformas", "roco", "hueco", "luna", "caja", "pre", "arena"}

-- =====================================================================
-- ESTADO DEL JUEGO
-- =====================================================================
local G = {estado = "titulo", cam = {x = 0}, ene = {}, proy = {}, items = {}, banderas = {}, cajas = {},
    robados = {0, 0, 0, 0}, zona = 1, vidas = 3, corMax = 3, esc = false}
local J = {x = 0, y = 0, w = 12, h = 20, vx = 0, vy = 0, dir = 1, heroe = 1, suelo = false, cor = 3, poder = 100,
    inv = 0, atk = 0, estrella = 0, lento = 0, empuje = 0, coyote = 0, golpe = 0, cambioT = 0, seguro = {x = 0, y = 0}}
local P, A    -- P = la partida (zona, monedas, mejoras)   A = ajustes (sonido, record)
local Partida, Mapa, Arte, Fx, Ene, Proy, Items, Jefe, Juego, Dib = {}, {w = 0, t = {}, sucio = true}, {}, {}, {}, {}, {}, {}, {}, {}
local Titulo, Ruta, Tienda, VerHeroes = {sel = 1, ops = {}}, {sel = 1}, {sel = 1}, {sel = 1}

-- =====================================================================
-- PARTIDA (se guarda con love.filesystem)
-- =====================================================================
local function serial(v)
    if type(v) == "table" then
        local p = {"{"}
        for k, x in pairs(v) do
            p[#p + 1] = "[" .. (type(k) == "string" and string.format("%q", k) or tostring(k)) .. "]=" .. serial(x) .. ","
        end
        p[#p + 1] = "}"
        return table.concat(p)
    elseif type(v) == "string" then return string.format("%q", v) end
    return tostring(v)
end
local function leerArchivo(nombre)
    local s = love.filesystem.getInfo(nombre) and love.filesystem.read(nombre)
    if not s then return nil end
    local f = loadstring(s)
    if not f then return nil end
    setfenv(f, {})
    local ok, t = pcall(f)
    if ok and type(t) == "table" then return t end
end
function Partida.defecto() return {zona = 1, monedas = 0, total = 0, mej = {cor = 0, pod = 0, vid = 0, iman = 0}, completas = {}, gano = false} end
function Partida.cargarAjustes()
    A = leerArchivo("ajustes.lua") or {}
    if type(A.sonido) ~= "boolean" then A.sonido = true end
    A.record = tonumber(A.record) or 0
    if type(A.gano) ~= "boolean" then A.gano = false end
    Son.on = A.sonido
end
function Partida.guardarAjustes() love.filesystem.write("ajustes.lua", "return " .. serial(A)) end
function Partida.hay() return love.filesystem.getInfo("partida.lua") ~= nil end
function Partida.cargar()
    local t = leerArchivo("partida.lua") or {}
    local d = Partida.defecto()
    for k, v in pairs(d) do if type(t[k]) ~= type(v) then t[k] = v end end
    for k, v in pairs(d.mej) do if type(t.mej[k]) ~= "number" then t.mej[k] = v end end
    t.zona = max(1, min(5, floor(tonumber(t.zona) or 1)))
    P = t
end
function Partida.guardar()
    if not P then return end
    if P.total > A.record then A.record = P.total end
    love.filesystem.write("partida.lua", "return " .. serial(P))
    Partida.guardarAjustes()
end

-- =====================================================================
-- ARTE: sprites de pixel hechos con letras, se convierten en imagenes UNA vez
-- =====================================================================
local BORDE = {0.06, 0.05, 0.1}
function Arte.hacer(filas, pal)
    local h, w = #filas, 0
    for _, f in ipairs(filas) do w = max(w, #f) end
    local d = love.image.newImageData(w + 2, h + 2)
    for y = 1, h do
        local f = filas[y]
        for x = 1, #f do
            local c = pal[f:sub(x, x)]
            if c then d:setPixel(x, y, c[1], c[2], c[3], 1) end
        end
    end
    if G.TEX then G.TEX.sombrear(d, w + 2, h + 2) end   -- (texturas) luz arriba a la izquierda y sombra abajo a la derecha
    -- contorno oscuro alrededor (asi resaltan en cualquier fondo)
    local marcas = {}
    for y = 0, h + 1 do
        for x = 0, w + 1 do
            local _, _, _, a = d:getPixel(x, y)
            if a == 0 then
                local junto = false
                for k = 1, 4 do
                    local nx, ny = x + (k == 1 and 1 or k == 2 and -1 or 0), y + (k == 3 and 1 or k == 4 and -1 or 0)
                    if nx >= 0 and ny >= 0 and nx <= w + 1 and ny <= h + 1 then
                        local _, _, _, a2 = d:getPixel(nx, ny)
                        if a2 > 0 then junto = true end
                    end
                end
                if junto then marcas[#marcas + 1] = x; marcas[#marcas + 1] = y end
            end
        end
    end
    for i = 1, #marcas, 2 do d:setPixel(marcas[i], marcas[i + 1], BORDE[1], BORDE[2], BORDE[3], 1) end
    local img = lg.newImage(d)
    img:setFilter("nearest", "nearest")
    return img
end

local CUERPOS = {
    { -- CHISPA
        ".....H.H.H....", "....HHHHHHH...", "...HHHHHHHHH..", "...HSSSSSSSH..", "...SVVVVVVVS..", "...SVWVVVWVS..",
        "...SSSSSSSSS..", "....SSKKSSS...", "...UUUUUUUUU..", "..UUUUAAUUUUU.", ".AUUUAAUUUUUA.", ".AUUUUAAUUUUA.",
        ".AUUUUUUUUUUA.", "..AAAAAAAAAA.."},
    { -- NIEVE
        "....HHHHHH....", "...HHHHHHHH...", "..HHHHHHHHHH..", "..HHSSSSSSHH..", "..HSSKSSKSSH..", "..HSSKSSKSSH..",
        "..HSSSSSSSSH..", "..HHSSRRSSHH..", "..HAAAAAAAAH..", "..HUUUUWUUUH..", ".SUUUUWWWUUUS.", ".SUUUUUWUUUUS.",
        "..UUUUUUUUUU..", "..AAAAAAAAAA.."},
    { -- ROCO
        "..............", "....HHHHHH....", "...HHHHHHHH...", "...HSSSSSSH...", "...SSKSSKSS...", "...SSSSSSSS...",
        "....SKKKKS....", "..UUUUUUUUUU..", ".UUUUUUUUUUUU.", "GUUUUAAAUUUUUG", "GGUUUUAUUUUUGG", "GGUUUUUUUUUUGG",
        ".GUUUUUUUUUUG.", "..AAAAAAAAAA.."},
    { -- LUNA
        ".....HHHHH....", "....HHHHHHH...", "HH.HHHHHHHHH..", ".HHHHSSSSSHH..", "..HHSKSSSKSS..", "...HSKSSSKSS..",
        "...HSSSSSSSS..", "....SSSRRSS...", "...UUUUUUUUU..", "..UUUUUUWUUUU.", ".SUUUUUWWUUUS.", ".SUUUUUUWUUUS.",
        "..UUUUUUUUUU..", "..AAAAAAAAAA.."},
}
local PIERNAS = {
    parado = {"...UUU..UUU...", "...UUU..UUU...", "...UUU..UUU...", "...uuu..uuu...", "..BBBB..BBBB..", "..BBBB..BBBB.."},
    paso1 = {"...UUU..UUU...", "...UUU...UUU..", "..UUU....UUU..", "..uuu.....uuu.", ".BBBB.....BBBB", ".BBBB.....BBBB"},
    paso2 = {"...UUU..UUU...", "....UUUUUU....", "....UUUUU.....", "....uuuuu.....", "...BBBBBB.....", "...BBBBBB....."},
    salto = {"...UUU..UUU...", "..UUU....UUU..", ".UUU......UUU.", ".BBB.......BBB", ".BBB..........", ".............."},
}
local PALETAS = {
    {H = {1, 0.55, 0.12}, S = {1, 0.8, 0.62}, V = {0.3, 0.9, 1}, W = {1, 1, 1}, U = {1, 0.84, 0.2}, A = {0.15, 0.3, 0.75},
     B = {0.15, 0.3, 0.75}, K = {0.25, 0.12, 0.1}, R = {0.95, 0.45, 0.5}},
    {H = {0.88, 0.96, 1}, S = {0.98, 0.8, 0.68}, K = {0.15, 0.2, 0.4}, R = {0.95, 0.5, 0.6}, A = {0.25, 0.45, 0.95},
     U = {0.5, 0.88, 1}, W = {1, 1, 1}, B = {0.9, 0.95, 1}},
    {H = {0.22, 0.14, 0.08}, S = {0.8, 0.56, 0.4}, K = {0.2, 0.1, 0.08}, U = {0.92, 0.28, 0.22}, A = {1, 0.78, 0.2},
     G = {0.66, 0.68, 0.74}, B = {0.45, 0.28, 0.15}},
    {H = {0.4, 0.2, 0.62}, S = {1, 0.82, 0.7}, K = {0.2, 0.1, 0.3}, R = {0.95, 0.45, 0.55}, U = {0.62, 0.38, 0.95},
     W = {1, 0.92, 0.45}, A = {0.28, 0.12, 0.45}, B = {0.28, 0.12, 0.45}},
}
local ESPRITES = {
    robot = {{"....LLLL....", "..GGGGGGGG..", "..GWWWWWWG..", "..GWWWRRWG..", "..GWWWWWWG..", "..GGGGGGGG..", "...DDDDDD...",
        ".GGGGGGGGGG.", "..GGGGGGGG..", "...DD..DD...", "..DDD..DDD.."},
        {"....LLLL....", "..GGGGGGGG..", "..GWWWWWWG..", "..GWWWRRWG..", "..GWWWWWWG..", "..GGGGGGGG..", "...DDDDDD...",
        ".GGGGGGGGGG.", "..GGGGGGGG..", "..DD....DD..", ".DDD....DDD."}},
    salta = {{"...EEEEEE...", "..EEEEEEEE..", ".EEWWEEWWEE.", ".EEWKEEWKEE.", ".EEEEEEEEEE.", ".EEEKKKKEEE.", "..EEEEEEEE..",
        "....LLLL....", "...L....L...", "..LL....LL.."}},
    dron = {{"LLLLL..LLLLL", "....D..D....", "...GGGGGG...", "..GGWWWWGG..", "..GGWWRWGG..", "...GGGGGG...", "....R..R...."},
        {".LLL....LLL.", "....D..D....", "...GGGGGG...", "..GGWWWWGG..", "..GGWWRWGG..", "...GGGGGG...", "....R..R...."}},
    torre = {{"....GGGG....", "...GGGGGG...", "..GGRRGGGLLL", "..GGRRGGGLLL", "...GGGGGG...", "..DDDDDDDD..", ".DDDDDDDDDD.", ".DDDDDDDDDD."}},
    erizo = {{"..X..X..X...", ".XXXXXXXXX..", "XQQQQQQQQQX.", "XQQQQQQWKQX.", "XQQQQQQQQQQX", ".QQQQQQQQQQ.", "..DD....DD.."},
        {"..X..X..X...", ".XXXXXXXXX..", "XQQQQQQQQQX.", "XQQQQQQWKQX.", "XQQQQQQQQQQX", ".QQQQQQQQQQ.", "...DD..DD..."}},
}
local PAL_ENE = {G = {0.62, 0.64, 0.7}, L = {0.85, 0.87, 0.92}, D = {0.3, 0.3, 0.38}, W = {1, 1, 1}, R = {1, 0.25, 0.25},
    K = {0.08, 0.08, 0.1}, E = {0.35, 0.85, 0.4}, Q = {0.58, 0.32, 0.78}, X = {0.88, 0.7, 1}}
local OBJETOS = {
    corazon = {".RR.RR.", "RRRRRRR", "RWRRRRR", ".RRRRR.", "..RRR..", "...R..."},
    estrella = {"...Y...", "..YYY..", "YYYYYYY", ".YYWYY.", "..YYY..", ".YY.YY.", "YY...YY"},
    poder = {"...CC.", "..CC..", ".CC...", "CCCCC.", "...CC.", "..CC..", ".CC...", "C....."},
}
function Arte.crear()
    -- heroes: 4 cuadros cada uno (parado, paso1, paso2, salto)
    Arte.heroes = {}
    for i = 1, 4 do
        local pal = {}
        for k, c in pairs(PALETAS[i]) do pal[k] = c end
        pal.u = {pal.U[1] * 0.72, pal.U[2] * 0.72, pal.U[3] * 0.72}
        Arte.heroes[i] = {}
        for _, nombre in ipairs({"parado", "paso1", "paso2", "salto"}) do
            local filas = {}
            for _, f in ipairs(CUERPOS[i]) do filas[#filas + 1] = f end
            for _, f in ipairs(PIERNAS[nombre]) do filas[#filas + 1] = f end
            Arte.heroes[i][nombre] = Arte.hacer(filas, pal)
        end
    end
    Arte.cabeza = lg.newQuad(0, 0, 16, 11, 16, 22)
    Arte.ene = {}
    for k, cuadros in pairs(ESPRITES) do
        Arte.ene[k] = {}
        for n, filas in ipairs(cuadros) do Arte.ene[k][n] = Arte.hacer(filas, PAL_ENE) end
    end
    local palO = {R = {1, 0.25, 0.35}, W = {1, 1, 1}, Y = {1, 0.88, 0.2}, C = {0.35, 0.85, 1}}
    Arte.obj = {}
    for k, filas in pairs(OBJETOS) do Arte.obj[k] = Arte.hacer(filas, palO) end
    Arte.obj.vacio = Arte.hacer(OBJETOS.corazon, {R = {0.25, 0.22, 0.3}, W = {0.4, 0.38, 0.45}})
    Arte.tiles()
    Arte.cielo = lg.newCanvas(W, H)
    Arte.sil = lg.newCanvas(640, 140)
    Arte.cielo:setFilter("nearest", "nearest"); Arte.sil:setFilter("nearest", "nearest")
    Arte.titulo = lg.newCanvas(W, H)
    Arte.crearTitulo()
end

-- dibujo de un heroe (x = centro, y = los pies)
function Arte.heroe(i, cuadro, x, y, dir, s)
    s = s or 1
    lg.draw(Arte.heroes[i][cuadro], floor(x), floor(y), 0, (dir or 1) * s, s, 8, 21)
end

-- cuadros del mapa: un lienzo con los 11 dibujos de cada una de las 5 zonas
function Arte.tiles()
    local cv = lg.newCanvas(16 * 11, 16 * 5)
    cv:setFilter("nearest", "nearest")
    lg.push("all")
    lg.setCanvas(cv)
    lg.clear(0, 0, 0, 0)
    local function tono(c, k, a) lg.setColor(min(1, c[1] * k), min(1, c[2] * k), min(1, c[3] * k), a or 1) end
    for z = 1, 5 do
        local Z, oy = ZONAS[z], (z - 1) * 16
        local s, tp = Z.suelo, Z.top
        for k = 1, 2 do
            local ox = (k - 1) * 16
            tono(s, 1); rect(ox, oy, 16, 16)
            tono(s, 0.78); rect(ox, oy + 7, 16, 1); rect(ox, oy + 15, 16, 1); rect(ox + 5, oy, 1, 7); rect(ox + 12, oy + 8, 1, 7)
            tono(s, 1.2); rect(ox + 1, oy + 1, 3, 1); rect(ox + 7, oy + 9, 3, 1)
            if k == 1 then
                tono(tp, 1); rect(ox, oy, 16, 4)
                tono(tp, 0.72); rect(ox, oy + 4, 16, 1); rect(ox + 3, oy + 5, 2, 1); rect(ox + 10, oy + 5, 1, 2)
                tono(tp, 1.3); rect(ox + 1, oy, 3, 1); rect(ox + 8, oy + 1, 2, 1); rect(ox + 13, oy, 2, 1)
            end
        end
        -- plataforma
        tono(Z.plat, 1); rect(32, oy, 16, 5)
        tono(Z.plat, 1.25); rect(32, oy, 16, 1)
        tono(Z.plat, 0.6); rect(32, oy + 4, 16, 1); rect(34, oy + 5, 2, 4); rect(44, oy + 5, 2, 4)
        -- bloque roto
        lg.setColor(0.58, 0.48, 0.42); rect(48, oy, 16, 16)
        lg.setColor(0.72, 0.62, 0.54); rect(48, oy, 16, 2); rect(48, oy, 2, 16)
        lg.setColor(0.36, 0.28, 0.24); rect(48, oy + 15, 16, 1); rect(63, oy, 1, 16)
        lg.setColor(0.2, 0.14, 0.12)
        rect(52, oy + 2, 1, 3); rect(53, oy + 5, 1, 3); rect(54, oy + 8, 2, 1); rect(56, oy + 9, 1, 4)
        rect(58, oy + 3, 3, 1); rect(60, oy + 4, 1, 3); rect(50, oy + 11, 3, 1)
        -- pared delgada (morada, brilla)
        lg.setColor(0.55, 0.3, 1, 0.3); rect(67, oy, 10, 16)
        lg.setColor(0.7, 0.45, 1, 0.85); rect(69, oy, 6, 16)
        lg.setColor(0.95, 0.85, 1, 0.9); rect(71, oy, 2, 16)
        lg.setColor(1, 1, 1, 1); rect(70, oy + 3, 1, 1); rect(73, oy + 10, 1, 1)
        -- pinchos
        lg.setColor(0.25, 0.22, 0.3); rect(80, oy + 12, 16, 4)
        for i = 0, 3 do
            lg.setColor(0.8, 0.82, 0.88); lg.polygon("fill", 80 + i * 4, oy + 12, 82 + i * 4, oy + 3, 84 + i * 4, oy + 12)
            lg.setColor(1, 1, 1); rect(81 + i * 4, oy + 8, 1, 3)
        end
        -- hielo
        lg.setColor(0.35, 0.7, 0.95); rect(96, oy, 16, 16)
        lg.setColor(0.62, 0.9, 1); rect(97, oy + 1, 14, 14)
        lg.setColor(0.9, 0.98, 1); rect(97, oy + 1, 14, 2); rect(99, oy + 5, 1, 4); rect(100, oy + 4, 1, 1); rect(106, oy + 9, 3, 1)
        -- puerta de energia
        lg.setColor(0.14, 0.13, 0.2); rect(112, oy, 16, 16)
        lg.setColor(0.3, 0.28, 0.4); rect(112, oy, 2, 16); rect(126, oy, 2, 16)
        lg.setColor(1, 0.7, 0.15, 0.5); rect(115, oy, 10, 16)
        lg.setColor(1, 0.9, 0.3); rect(116, oy, 2, 16); rect(122, oy, 2, 16)
        lg.setColor(1, 1, 0.8); rect(119, oy + 2, 2, 3); rect(119, oy + 9, 2, 3)
        -- boton apagado y prendido
        for k = 0, 1 do
            local ox = 128 + k * 16
            lg.setColor(0.4, 0.4, 0.48); rect(ox + 5, oy + 8, 6, 8)
            lg.setColor(0.6, 0.6, 0.68); rect(ox + 4, oy + 13, 8, 3); rect(ox + 5, oy + 8, 6, 1)
            lg.setColor(0.2, 0.2, 0.25); lg.circle("fill", ox + 8, oy + 6, 5)
            if k == 0 then lg.setColor(1, 0.25, 0.25) else lg.setColor(0.3, 1, 0.4) end
            lg.circle("fill", ox + 8, oy + 6, 3.5)
            lg.setColor(1, 1, 1, 0.8); rect(ox + 7, oy + 4, 1, 1)
        end
        -- caja de madera
        lg.setColor(0.42, 0.25, 0.12); rect(160, oy, 16, 16)
        lg.setColor(0.72, 0.47, 0.24); rect(161, oy + 1, 14, 14)
        lg.setColor(0.5, 0.31, 0.15); rect(161, oy + 5, 14, 1); rect(161, oy + 10, 14, 1)
        lg.setColor(0.42, 0.25, 0.12); rect(161, oy + 1, 2, 14); rect(173, oy + 1, 2, 14)
        lg.setColor(0.88, 0.65, 0.38); rect(163, oy + 2, 4, 1)
    end
    lg.pop()
    Arte.tileset = cv
    Arte.q = {}
    for z = 1, 5 do
        Arte.q[z] = {}
        for k = 1, 11 do Arte.q[z][k] = lg.newQuad((k - 1) * 16, (z - 1) * 16, 16, 16, 16 * 11, 16 * 5) end
    end
end

-- fondo de cada zona: cielo y siluetas (se dibuja al empezar la zona, no en cada cuadro)
function Arte.fondoZona(z)
    local Z = ZONAS[z]
    local R = love.math.newRandomGenerator(z * 97 + 3)
    lg.push("all")
    lg.setCanvas(Arte.cielo)
    lg.clear(0, 0, 0, 1)
    local a, b = Z.cielo[1], Z.cielo[2]
    for k = 0, 23 do
        local f = k / 23
        lg.setColor(a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f)
        rect(0, k * 10, W, 10)
    end
    if z == 1 then
        lg.setColor(1, 0.95, 0.6, 0.35); lg.circle("fill", 250, 40, 20)
        lg.setColor(1, 0.92, 0.5); lg.circle("fill", 250, 40, 13)
        lg.setColor(1, 1, 1, 0.9)
        for k = 1, 5 do local x, y = R:random(0, 300), R:random(15, 80); rect(x, y, 26, 6); rect(x + 6, y - 4, 14, 5) end
    elseif z == 3 then
        lg.setColor(1, 0.85, 0.5, 0.5); lg.circle("fill", 70, 55, 22)
        lg.setColor(0.6, 0.45, 0.35, 0.5)
        for k = 1, 6 do rect(R:random(0, 300), R:random(20, 90), R:random(30, 60), 8) end
    else
        for k = 1, 50 do
            lg.setColor(1, 1, 1, 0.4 + R:random() * 0.6)
            rect(R:random(0, W), R:random(0, 120), 1, 1)
        end
        if z == 4 then lg.setColor(0.95, 0.95, 0.8); lg.circle("fill", 60, 40, 12); lg.setColor(a[1], a[2], a[3]); lg.circle("fill", 66, 36, 10) end
        if z == 5 then lg.setColor(1, 0.4, 0.5, 0.35); lg.circle("fill", 160, 60, 40) end
    end
    lg.setCanvas(Arte.sil)
    lg.clear(0, 0, 0, 0)
    local function dos(f, x, ...) f(x, ...); f(x - 640, ...); f(x + 640, ...) end
    local function cuadro(x, y, w, h) rect(x, y, w, h) end
    -- capa de atras
    color(Z.sil)
    for x = 0, 640, 40 do
        local h = R:random(30, 70)
        if z == 2 then dos(function(xx) lg.polygon("fill", xx - 18, 140, xx, 140 - h - 30, xx + 18, 140) end, x)
        else dos(cuadro, x, 140 - h, 36, h) end
    end
    -- capa de adelante
    color(Z.sil2)
    for x = 10, 640, 70 do
        local h = R:random(40, 90)
        if z == 1 then
            dos(cuadro, x, 140 - h, 50, h); dos(function(xx) lg.polygon("fill", xx - 4, 140 - h, xx + 25, 140 - h - 18, xx + 54, 140 - h) end, x)
            lg.setColor(0.95, 0.95, 0.7, 0.5)
            for wy = 140 - h + 8, 130, 14 do dos(cuadro, x + 8, wy, 6, 6); dos(cuadro, x + 22, wy, 6, 6); dos(cuadro, x + 36, wy, 6, 6) end
            color(Z.sil2)
        elseif z == 2 then
            dos(function(xx) lg.polygon("fill", xx - 22, 140, xx, 140 - h - 30, xx + 22, 140) end, x)
            lg.setColor(1, 1, 0.4, 0.8); dos(cuadro, x - 2, 140 - h, 2, 2); dos(cuadro, x + 8, 120 - h * 0.3, 2, 2)
            color(Z.sil2)
        elseif z == 3 then
            dos(cuadro, x, 140 - h, 56, h); dos(cuadro, x + 8, 140 - h - 40, 10, 40); dos(cuadro, x + 32, 140 - h - 28, 8, 28)
            lg.setColor(1, 0.6, 0.2, 0.7); dos(cuadro, x + 10, 140 - h + 10, 30, 3)
            color(Z.sil2)
        elseif z == 4 then
            dos(cuadro, x, 140 - h - 20, 48, h + 20)
            for wy = 140 - h - 12, 132, 10 do
                for wx = 6, 40, 10 do
                    if R:random() < 0.5 then lg.setColor(1, 0.9, 0.45, 0.9) else lg.setColor(0.15, 0.17, 0.3) end
                    dos(cuadro, x + wx, wy, 4, 5)
                end
            end
            color(Z.sil2)
        else
            dos(function(xx) lg.polygon("fill", xx, 140, xx + 14, 140 - h - 40, xx + 28, 140) end, x)
            lg.setColor(1, 0.2, 0.3, 0.9); dos(cuadro, x + 13, 140 - h - 36, 2, 2)
            color(Z.sil2)
        end
    end
    lg.pop()
end

-- fondo del titulo: la Academia Maximot de noche (se dibuja una vez)
function Arte.crearTitulo()
    local R = love.math.newRandomGenerator(42)
    lg.push("all")
    lg.setCanvas(Arte.titulo)
    lg.clear(0, 0, 0, 1)
    for k = 0, 23 do
        local f = k / 23
        lg.setColor(0.05 + 0.2 * f, 0.04 + 0.08 * f, 0.18 + 0.22 * f)
        rect(0, k * 10, W, 10)
    end
    lg.setColor(0.95, 0.95, 0.8); lg.circle("fill", 272, 34, 14)
    lg.setColor(0.1, 0.08, 0.25); lg.circle("fill", 279, 30, 12)
    -- cerros
    lg.setColor(0.12, 0.12, 0.3)
    lg.polygon("fill", -20, 210, 60, 170, 140, 210)
    lg.polygon("fill", 180, 210, 260, 165, 350, 210)
    -- la academia
    lg.setColor(0.18, 0.16, 0.36); rect(110, 150, 100, 60)
    lg.setColor(0.22, 0.2, 0.44); rect(140, 128, 40, 30)
    lg.polygon("fill", 134, 130, 160, 110, 186, 130)
    rect(102, 160, 12, 50); rect(206, 160, 12, 50)
    lg.setColor(1, 0.85, 0.35, 0.9)
    for wx = 118, 196, 14 do rect(wx, 162, 6, 7); rect(wx, 178, 6, 7) end
    lg.setColor(1, 0.9, 0.5); rect(155, 135, 10, 10)
    lg.setColor(0.08, 0.06, 0.15); rect(153, 192, 14, 18)
    -- piso
    lg.setColor(0.16, 0.36, 0.22); rect(0, 210, W, 30)
    lg.setColor(0.25, 0.55, 0.3); rect(0, 210, W, 3)
    lg.setColor(0.12, 0.26, 0.16)
    for k = 1, 40 do rect(R:random(0, W), R:random(215, 238), 3, 1) end
    lg.pop()
end

-- =====================================================================
-- EFECTOS: chispitas (con tope), letreros flotantes, temblor y pistas
-- =====================================================================
Fx.MAX = 170
Fx.p = {}
for i = 1, Fx.MAX do Fx.p[i] = {vida = 0, x = 0, y = 0, vx = 0, vy = 0, max = 1, c = C.blanco, s = 1} end
Fx.i, Fx.temblor, Fx.textos = 1, 0, {}
function Fx.reset()
    for i = 1, Fx.MAX do Fx.p[i].vida = 0 end
    Fx.textos = {}; Fx.temblor = 0
end
function Fx.chispa(x, y, c, vx, vy, vida, s)
    local p = Fx.p[Fx.i]
    Fx.i = Fx.i % Fx.MAX + 1
    p.x, p.y, p.vx, p.vy, p.vida, p.max, p.c, p.s = x, y, vx, vy, vida, vida, c, s or 1
end
function Fx.chispas(x, y, c, n, vel)
    for _ = 1, n do
        local a = rnd() * 6.283
        local v = vel * (0.3 + rnd() * 0.7)
        Fx.chispa(x, y, c, cos(a) * v, sin(a) * v - vel * 0.3, 0.3 + rnd() * 0.4, rnd() < 0.3 and 2 or 1)
    end
end
function Fx.texto(s, x, y, c)
    if #Fx.textos >= 10 then table.remove(Fx.textos, 1) end
    Fx.textos[#Fx.textos + 1] = {s = s, x = x, y = y, c = c or C.amarillo, t = 1.1}
end
function Fx.pista(s)
    if G.pista == s and G.pistaT and G.pistaT > -4 then return end
    G.pista, G.pistaT = s, 3
end
function Fx.update(dt)
    for i = 1, Fx.MAX do
        local p = Fx.p[i]
        if p.vida > 0 then
            p.vida = p.vida - dt
            p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt
            p.vy = p.vy + 220 * dt
        end
    end
    for i = #Fx.textos, 1, -1 do
        local t = Fx.textos[i]
        t.t = t.t - dt; t.y = t.y - 22 * dt
        if t.t <= 0 then table.remove(Fx.textos, i) end
    end
    Fx.temblor = max(0, Fx.temblor - dt)
    if G.pistaT then G.pistaT = G.pistaT - dt end
end
function Fx.dibujar()
    for i = 1, Fx.MAX do
        local p = Fx.p[i]
        if p.vida > 0 then
            color(p.c, min(1, p.vida / p.max * 2))
            rect(floor(p.x), floor(p.y), p.s, p.s)
        end
    end
    for _, t in ipairs(Fx.textos) do
        local x = t.x - textoAncho(t.s) / 2
        texto(t.s, x + 1, t.y + 1, 1, C.negro, min(1, t.t * 2))
        texto(t.s, x, t.y, 1, t.c, min(1, t.t * 2))
    end
end

-- =====================================================================
-- MAPA
-- =====================================================================
function Mapa.get(tx, ty)
    if tx < 0 or tx >= Mapa.w then return 1 end
    if ty < 0 or ty >= MH then return 0 end
    return Mapa.t[ty * Mapa.w + tx + 1]
end
function Mapa.set(tx, ty, v)
    if tx < 0 or tx >= Mapa.w or ty < 0 or ty >= MH then return end
    Mapa.t[ty * Mapa.w + tx + 1] = v
    Mapa.sucio = true
end
function Mapa.secuencia(z)
    if z == 1 then return SECUENCIA1 end
    local R = love.math.newRandomGenerator(z * 1234 + 7)
    local pool = {"plano", "escalones", "hueco", "plataformas", "pinchos", "torreta", "drones", "alto", "saltarines"}
    local pz = {"chispa", "nieve", "roco", "luna", "caja"}
    if z >= 4 then pz[#pz + 1] = pz[R:random(1, 4)]; pz[#pz + 1] = pz[R:random(1, 4)] end
    for i = #pz, 2, -1 do local k = R:random(1, i); pz[i], pz[k] = pz[k], pz[i] end
    local lista = {"inicio"}
    local n = ZONAS[z].largo
    for i = 1, max(n, #pz) do
        if i <= n then lista[#lista + 1] = pool[R:random(1, #pool)] end
        if pz[i] then lista[#lista + 1] = pz[i] end
    end
    lista[#lista + 1] = "pre"
    lista[#lista + 1] = "arena"
    return lista
end
local LETRA_T = {["#"] = T.SUELO, ["="] = T.PLAT, R = T.ROTO, P = T.PARED, ["^"] = T.PINCHO, D = T.PUERTA, S = T.BOTON}
local LETRA_E = {e = "robot", j = "salta", d = "dron", t = "torre", z = "erizo"}
function Mapa.construir(z)
    local lista = Mapa.secuencia(z)
    local R = love.math.newRandomGenerator(z * 31 + 5)
    Mapa.w = #lista * 20
    local t = {}
    for i = 1, Mapa.w * MH do t[i] = 0 end
    Mapa.t = t
    G.ene, G.items, G.banderas, G.cajas, G.proy = {}, {}, {}, {}, {}
    for ci, nombre in ipairs(lista) do
        local tr = TRAMOS[nombre]
        local x0 = (ci - 1) * 20
        for r = 1, 9 do
            local fila = tr[r] or ""
            local ty = r + 5
            for c = 1, 20 do
                local ch = fila:sub(c, c)
                local tx = x0 + c - 1
                local px, py = tx * TS, ty * TS
                if LETRA_T[ch] then t[ty * Mapa.w + tx + 1] = LETRA_T[ch]
                elseif ch == "o" or ch == "M" or ch == "h" or ch == "*" or ch == "b" then
                    local tipo = (ch == "o" and "moneda") or (ch == "M" and "grande") or (ch == "h" and "corazon") or (ch == "*" and "estrella") or "poder"
                    G.items[#G.items + 1] = {tipo = tipo, x = px + 4, y = py + 4, w = 8, h = 8, activo = true, t = rnd() * 6}
                elseif ch == "C" then
                    G.cajas[#G.cajas + 1] = {x = px, y = py, w = 16, h = 16, vy = 0, x0 = px, y0 = py}
                elseif ch == "F" then
                    G.banderas[#G.banderas + 1] = {x = px + 4, y = py - 8, activa = false}
                elseif LETRA_E[ch] then
                    local tipo = LETRA_E[ch]
                    if tipo == "robot" and R:random() < (z - 2) * 0.22 then tipo = "erizo" end
                    Ene.nuevo(tipo, px, py)
                end
            end
        end
        -- una bandera cada 3 tramos (para no empezar desde el principio)
        if ci > 1 and ci % 3 == 1 and nombre ~= "arena" and nombre ~= "pre" and t[12 * Mapa.w + x0 + 2] == T.SUELO and t[11 * Mapa.w + x0 + 2] == 0 then
            G.banderas[#G.banderas + 1] = {x = (x0 + 1) * TS + 4, y = 11 * TS - 8, activa = false}
        end
        -- mas drones en las zonas dificiles
        if z >= 3 and nombre ~= "arena" and nombre ~= "pre" and nombre ~= "inicio" and R:random() < 0.25 + z * 0.05 then
            Ene.nuevo("dron", (x0 + R:random(4, 16)) * TS, R:random(4, 6) * TS)
        end
    end
    Mapa.lista = lista
    G.hielos = {}
    Mapa.arenaCol = (#lista - 1) * 20
    Mapa.arenaX = Mapa.arenaCol * TS
    Mapa.sucio = true
end
function Mapa.armarBatch()
    local b = Mapa.batch
    b:clear()
    local q = Arte.q[G.zona]
    local w, t = Mapa.w, Mapa.t
    for ty = 0, MH - 1 do
        for tx = 0, w - 1 do
            local v = t[ty * w + tx + 1]
            if v ~= 0 then
                local k
                if v == T.SUELO then k = (ty > 0 and t[(ty - 1) * w + tx + 1] ~= T.SUELO) and 1 or 2
                elseif v == T.PLAT then k = 3 elseif v == T.ROTO then k = 4 elseif v == T.PARED then k = 5
                elseif v == T.PINCHO then k = 6 elseif v == T.HIELO then k = 7 elseif v == T.PUERTA then k = 8
                elseif v == T.BOTON then k = 9 else k = 10 end
                if G.TEX then k = G.TEX.variante(k, tx, ty) end   -- (texturas) otro dibujo de tierra segun el lugar (fijo)
                b:add(q[k], tx * TS, ty * TS)
            end
        end
    end
    Mapa.sucio = false
end
-- una columna sin piso hasta abajo (un hueco de verdad)
function Mapa.hondo(tx, fila)
    for ty = fila, MH - 1 do
        local v = Mapa.get(tx, ty)
        if v ~= 0 then return false end
    end
    return true
end
function Mapa.romper(tx, ty)
    Mapa.set(tx, ty, 0)
    sonar("romper")
    Fx.temblor = max(Fx.temblor, 0.12)
    for _ = 1, 8 do Fx.chispa(tx * TS + 8, ty * TS + 8, C.cafe, (rnd() - 0.5) * 160, -rnd() * 160, 0.6, 2) end
    if rnd() < 0.35 then Items.soltar(tx * TS + 4, ty * TS + 4) end
end
function Mapa.boton(tx, ty)
    Mapa.set(tx, ty, T.BOTON_ON)
    sonar("poder")
    Fx.chispas(tx * TS + 8, ty * TS + 6, C.verde, 10, 80)
    Fx.texto("PUERTA ABIERTA!", tx * TS + 8, ty * TS - 10, C.verde)
    for x = tx - 14, tx + 14 do
        for y = 0, MH - 1 do
            if Mapa.get(x, y) == T.PUERTA then
                Mapa.set(x, y, 0)
                Fx.chispas(x * TS + 8, y * TS + 8, C.amarillo, 3, 60)
            end
        end
    end
end
function Mapa.cerrarArena()
    for ty = 0, 11 do Mapa.set(Mapa.arenaCol, ty, T.PUERTA) end
    G.arena = true
end
function Mapa.abrirArena()
    for ty = 0, 11 do if Mapa.get(Mapa.arenaCol, ty) == T.PUERTA then Mapa.set(Mapa.arenaCol, ty, 0) end end
    G.arena = false
end

-- ------------------------------------------------------------------ choques con el mapa
local function moverX(e, dx)
    if dx == 0 then return nil end
    e.x = e.x + dx
    local y0, y1 = floor(e.y / TS), floor((e.y + e.h - 0.01) / TS)
    if dx > 0 then
        local tx = floor((e.x + e.w - 0.01) / TS)
        for ty = y0, y1 do
            local v = Mapa.get(tx, ty)
            if SOLIDO[v] then e.x = tx * TS - e.w; e.vx = 0; return v end
        end
    else
        local tx = floor(e.x / TS)
        for ty = y0, y1 do
            local v = Mapa.get(tx, ty)
            if SOLIDO[v] then e.x = (tx + 1) * TS; e.vx = 0; return v end
        end
    end
    return nil
end
local function moverY(e, dy)
    if dy == 0 then return nil end
    local antes = e.y + e.h
    e.y = e.y + dy
    local x0, x1 = floor(e.x / TS), floor((e.x + e.w - 0.01) / TS)
    if dy > 0 then
        local ty = floor((e.y + e.h - 0.01) / TS)
        local pisa
        for tx = x0, x1 do
            local v = Mapa.get(tx, ty)
            if SOLIDO[v] or (v == T.PLAT and antes <= ty * TS + 0.5) then
                if pisa == nil or pisa == T.PINCHO then pisa = v end
            end
        end
        if pisa then e.y = ty * TS - e.h; e.vy = 0; e.suelo = true; return pisa end
    else
        local ty = floor(e.y / TS)
        for tx = x0, x1 do
            if SOLIDO[Mapa.get(tx, ty)] then e.y = (ty + 1) * TS; e.vy = 0; return -1 end
        end
    end
    return nil
end
local function libre(x, y, w, h)
    for tx = floor(x / TS), floor((x + w - 0.01) / TS) do
        for ty = floor(y / TS), floor((y + h - 0.01) / TS) do
            if SOLIDO[Mapa.get(tx, ty)] then return false end
        end
    end
    for _, c in ipairs(G.cajas) do if solapa(x, y, w, h, c) then return false end end
    return true
end

-- =====================================================================
-- OBJETOS: monedas, corazones, poderes
-- =====================================================================
local IMAN = {0, 45, 75}
function Items.soltar(x, y)
    G.items[#G.items + 1] = {tipo = "moneda", x = x, y = y, w = 8, h = 8, activo = true, t = 0, suelta = true,
        vx = (rnd() - 0.5) * 60, vy = -140, vida = 8}
end
function Items.update(dt)
    local iman = IMAN[(P and P.mej.iman or 0) + 1] or 0
    local cx, cy = J.x + J.w / 2, J.y + J.h / 2
    for i = #G.items, 1, -1 do
        local it = G.items[i]
        it.t = it.t + dt
        if it.suelta then
            it.vida = it.vida - dt
            it.vy = min(it.vy + 600 * dt, 300)
            moverX(it, it.vx * dt)
            it.suelo = false
            if moverY(it, it.vy * dt) then it.vx = it.vx * 0.8; it.vy = -it.vy * 0.3 end
            if it.vida <= 0 or it.y > MH * TS then it.activo = false end
        end
        if it.activo and (it.tipo == "moneda" or it.tipo == "grande") then
            local dx, dy = cx - (it.x + 4), cy - (it.y + 4)
            if iman > 0 and abs(dx) < iman and abs(dy) < iman then
                local d = sqrt(dx * dx + dy * dy) + 0.1
                it.x = it.x + dx / d * 160 * dt; it.y = it.y + dy / d * 160 * dt
            end
        end
        if it.activo and solapa(it.x, it.y, it.w, it.h, J) and not G.muerteT then
            it.activo = false
            if it.tipo == "moneda" or it.tipo == "grande" then
                local n = it.tipo == "grande" and 5 or 1
                P.monedas = P.monedas + n; P.total = P.total + n; G.monedasZona = G.monedasZona + n
                sonar("moneda")
                if n > 1 then Fx.texto("+5", it.x + 4, it.y, C.amarillo) end
                Fx.chispas(it.x + 4, it.y + 4, C.amarillo, 4, 50)
            elseif it.tipo == "corazon" then
                if J.cor < G.corMax then J.cor = J.cor + 1; Fx.texto("+1 CORAZON", it.x + 4, it.y, C.rosa)
                else P.monedas = P.monedas + 5; P.total = P.total + 5; Fx.texto("+5", it.x + 4, it.y, C.amarillo) end
                sonar("poder")
            elseif it.tipo == "estrella" then
                J.estrella = 7; sonar("poder"); Fx.texto("ESTRELLA!", it.x + 4, it.y, C.amarillo)
            elseif it.tipo == "poder" then
                J.poder = 100; sonar("poder"); Fx.texto("PODER LLENO!", it.x + 4, it.y, C.cian)
            end
        end
        if not it.activo then table.remove(G.items, i) end
    end
    -- banderas
    for _, b in ipairs(G.banderas) do
        if not b.activa and J.x + J.w > b.x and J.x < b.x + 10 and J.y + J.h > b.y and J.y < b.y + 24 then
            b.activa = true
            G.check = {x = b.x - 2, y = b.y + 24 - J.h}
            sonar("bandera"); Fx.chispas(b.x + 4, b.y, C.verde, 14, 90)
            Fx.texto("BANDERA!", b.x + 4, b.y - 8, C.verde)
            Partida.guardar()
        end
    end
end
function Items.dibujar(x0, x1)
    for _, it in ipairs(G.items) do
        if it.x > x0 - 16 and it.x < x1 + 16 then
            local bob = floor(sin(it.t * 4) * 1.5)
            if it.tipo == "moneda" or it.tipo == "grande" then
                local g = it.tipo == "grande" and 1.6 or 1
                local w = abs(cos(it.t * 5)) * 6 * g + 1
                local cx, cy = it.x + 4, it.y + 4 + bob
                lg.setColor(0.6, 0.4, 0.05); rect(floor(cx - w / 2), floor(cy - 3 * g), floor(w + 0.5), floor(7 * g))
                lg.setColor(1, 0.85, 0.2); rect(floor(cx - w / 2 + 0.5), floor(cy - 3 * g), max(1, floor(w - 1)), floor(6 * g))
                lg.setColor(1, 1, 0.7); rect(floor(cx - w / 4), floor(cy - 2 * g), 1, 2)
            else
                local img = Arte.obj[it.tipo]
                lg.setColor(1, 1, 1)
                lg.draw(img, floor(it.x + 4 - img:getWidth() / 2), floor(it.y + bob - 1))
            end
        end
    end
    for _, b in ipairs(G.banderas) do
        if b.x > x0 - 16 and b.x < x1 + 16 then
            lg.setColor(0.8, 0.8, 0.85); rect(b.x, b.y, 2, 24)
            if b.activa then lg.setColor(0.3, 1, 0.45) else lg.setColor(0.9, 0.3, 0.3) end
            local o = floor(sin(tiempo * 6) * 1)
            lg.polygon("fill", b.x + 2, b.y, b.x + 12, b.y + 4 + o, b.x + 2, b.y + 9)
            lg.setColor(1, 1, 1); rect(b.x + 4, b.y + 3, 2, 2)
        end
    end
end

-- =====================================================================
-- CAJAS (solo ROCO las puede empujar)
-- =====================================================================
local function cajasUpdate(dt)
    for _, c in ipairs(G.cajas) do
        c.vy = min(c.vy + 900 * dt, 380)
        c.suelo = false
        moverY(c, c.vy * dt)
        if c.y > MH * TS + 20 then c.x, c.y, c.vy = c.x0, c.y0, 0 end
    end
end

-- =====================================================================
-- ENEMIGOS (robots y monstruos que se apagan en chispas)
-- =====================================================================
local ETIPOS = {
    robot = {vida = 2, vel = 28, pisable = true, col = {0.62, 0.64, 0.7}},
    salta = {vida = 2, pisable = true, col = {0.35, 0.85, 0.4}},
    dron = {vida = 1, vuela = true, pisable = true, col = {0.85, 0.87, 0.92}},
    torre = {vida = 3, pisable = true, col = {0.62, 0.64, 0.7}},
    erizo = {vida = 3, vel = 20, pisable = false, col = {0.58, 0.32, 0.78}},
}
function Ene.nuevo(tipo, px, py)
    local d = ETIPOS[tipo]
    local img = Arte.ene[tipo][1]
    local w, h = img:getWidth() - 2, img:getHeight() - 2
    local e = {tipo = tipo, d = d, x = px + (TS - w) / 2, y = py + TS - h, w = w, h = h, vx = 0, vy = 0, dir = -1,
        vida = d.vida + (G.zona >= 4 and 1 or 0), t = rnd() * 2, frio = 0, flash = 0, vivo = true, inv = 0}
    e.x0, e.y0 = e.x, e.y
    G.ene[#G.ene + 1] = e
    return e
end
function Ene.congelar(e)
    e.frio = 5
    sonar("hielo")
    Fx.chispas(e.x + e.w / 2, e.y + e.h / 2, C.cian, 8, 60)
end
function Ene.danar(e, n, fuente)
    if not e.vivo or e.inv > 0 then return end
    if e.frio > 0 then n = n * 2 end
    e.vida = e.vida - n
    e.flash, e.inv = 0.12, 0.15
    if e.vida <= 0 then Ene.morir(e) else sonar("golpe") end
end
function Ene.morir(e)
    e.vivo = false
    sonar("pop")
    local cx, cy = e.x + e.w / 2, e.y + e.h / 2
    Fx.chispas(cx, cy, e.d.col, 10, 110)
    Fx.chispas(cx, cy, C.amarillo, 6, 90)
    if e.frio > 0 then Fx.chispas(cx, cy, C.cian, 8, 100) end
    if rnd() < 0.6 then Items.soltar(cx - 4, cy - 4) end
end
function Ene.update(dt)
    local mult = 1 + (G.zona - 1) * 0.12
    local cxmin, cxmax = G.cam.x - 48, G.cam.x + W + 48
    for i = #G.ene, 1, -1 do
        local e = G.ene[i]
        if not e.vivo then table.remove(G.ene, i)
        elseif e.x + e.w > cxmin and e.x < cxmax then
            e.t = e.t + dt
            e.flash = max(0, e.flash - dt); e.inv = max(0, e.inv - dt)
            if e.frio > 0 then
                e.frio = e.frio - dt
                e.vy = min(e.vy + 900 * dt, 380)
                moverY(e, e.vy * dt)
                if e.frio <= 0 and e.d.vuela then e.y0 = e.y; e.t = 0 end
            else
                local tipo = e.tipo
                if tipo == "robot" or tipo == "erizo" then
                    e.vx = e.dir * e.d.vel * mult
                    if moverX(e, e.vx * dt) then e.dir = -e.dir end
                    -- se da vuelta en la orilla
                    local fx = (e.dir > 0) and (e.x + e.w + 1) or (e.x - 1)
                    local v = Mapa.get(floor(fx / TS), floor((e.y + e.h + 2) / TS))
                    if not SOLIDO[v] and v ~= T.PLAT then e.dir = -e.dir end
                    e.vy = min(e.vy + 900 * dt, 380)
                    e.suelo = false
                    moverY(e, e.vy * dt)
                elseif tipo == "salta" then
                    e.vy = min(e.vy + 900 * dt, 380)
                    if e.suelo then
                        e.vx = 0
                        if e.t > 1.3 / mult then
                            e.t = 0
                            e.dir = (J.x < e.x) and -1 or 1
                            e.vy = -270; e.vx = e.dir * 55 * mult; e.suelo = false
                        end
                    end
                    if moverX(e, e.vx * dt) then e.vx = -e.vx end
                    e.suelo = false
                    moverY(e, e.vy * dt)
                elseif tipo == "dron" then
                    e.x = e.x0 + sin(e.t * 1.4 * mult) * 34
                    e.y = e.y0 + sin(e.t * 3) * 6
                    e.dir = (cos(e.t * 1.4 * mult) >= 0) and 1 or -1
                elseif tipo == "torre" then
                    e.dir = (J.x < e.x) and -1 or 1
                    e.vy = min(e.vy + 900 * dt, 380); e.suelo = false; moverY(e, e.vy * dt)
                    if e.t > 2.4 / mult and abs(J.x - e.x) < 220 then
                        e.t = 0
                        Proy.nuevo("bala", e.x + e.w / 2 + e.dir * 8, e.y + 4, e.dir * 110 * mult, 0, "e")
                    end
                end
                if e.y > MH * TS + 30 then e.vivo = false end
            end
        end
    end
end
function Ene.dibujar(x0, x1)
    for _, e in ipairs(G.ene) do
        if e.vivo and e.x + e.w > x0 and e.x < x1 then
            local cuadros = Arte.ene[e.tipo]
            local img = cuadros[(#cuadros > 1 and floor(e.t * 6) % 2 == 1) and 2 or 1]
            if e.frio > 0 then lg.setColor(0.6, 0.85, 1)
            elseif e.flash > 0 then lg.setColor(1, 0.5, 0.5)
            else lg.setColor(1, 1, 1) end
            local sy = 1
            if e.tipo == "salta" and not e.suelo then sy = 1.15 end
            lg.draw(img, floor(e.x + e.w / 2), floor(e.y + e.h + 1), 0, e.dir, sy, img:getWidth() / 2, img:getHeight() - 1)
            if e.frio > 0 then
                lg.setColor(0.7, 0.95, 1, 0.45); rect(floor(e.x) - 2, floor(e.y) - 2, e.w + 4, e.h + 3)
                lg.setColor(1, 1, 1, 0.8); rect(floor(e.x) - 1, floor(e.y) - 1, e.w + 2, 1); rect(floor(e.x), floor(e.y) + 2, 1, 3)
            end
        end
    end
end

-- =====================================================================
-- PROYECTILES (de los heroes y de los robots)
-- =====================================================================
local PTAM = {rayo = {8, 3}, hielo = {6, 5}, luna = {8, 8}, bala = {4, 4}, onda = {10, 8}, bomba = {7, 7},
    chatarra = {7, 7}, burbuja = {6, 6}, rayoJ = {8, 4}, hieloJ = {6, 6}}
function Proy.nuevo(tipo, x, y, vx, vy, dueno, grav)
    local t = PTAM[tipo]
    local p = {tipo = tipo, x = x, y = y, vx = vx, vy = vy, dueno = dueno, w = t[1], h = t[2], vida = 3, t = 0, grav = grav}
    if tipo == "luna" then p.vida = 1.6 end
    G.proy[#G.proy + 1] = p
    return p
end
local function proyChoca(p, b) return abs(p.x - (b.x + b.w / 2)) < (p.w + b.w) / 2 and abs(p.y - (b.y + b.h / 2)) < (p.h + b.h) / 2 end
function Proy.explotar(p)
    sonar("explota")
    Fx.chispas(p.x, p.y, C.naranja, 12, 120)
    Fx.chispas(p.x, p.y, C.amarillo, 6, 80)
    local dx, dy = J.x + J.w / 2 - p.x, J.y + J.h / 2 - p.y
    if dx * dx + dy * dy < 24 * 24 then J.danar() end
end
function Proy.update(dt)
    local L = G.proy
    for i = #L, 1, -1 do
        local p = L[i]
        p.vida = p.vida - dt
        p.t = p.t + dt
        if p.grav then p.vy = p.vy + p.grav * dt end
        if p.tipo == "luna" and p.t > 0.32 then
            local dx, dy = (J.x + J.w / 2) - p.x, (J.y + 9) - p.y
            local d = sqrt(dx * dx + dy * dy) + 0.01
            p.vx, p.vy = dx / d * 250, dy / d * 250
            if d < 10 then p.vida = 0 end
        end
        p.x = p.x + p.vx * dt
        p.y = p.y + p.vy * dt
        local muere = p.vida <= 0 or p.x < G.cam.x - 60 or p.x > G.cam.x + W + 60 or p.y > MH * TS + 20
        if not muere then
            local tx, ty = floor(p.x / TS), floor(p.y / TS)
            local v = Mapa.get(tx, ty)
            if p.tipo == "rayo" and v == T.BOTON then Mapa.boton(tx, ty) end
            if SOLIDO[v] then
                if p.tipo == "luna" then
                    if p.t <= 0.32 then p.t = 0.33 end
                else
                    muere = true
                    if p.tipo == "bomba" or p.tipo == "chatarra" then Proy.explotar(p)
                    else Fx.chispas(p.x - p.vx * dt, p.y, (p.tipo == "hielo" or p.tipo == "hieloJ") and C.cian or C.amarillo, 4, 50) end
                    if p.tipo == "hielo" and v ~= T.HIELO then Fx.chispas(p.x, p.y, C.cian, 3, 40) end
                end
            end
        end
        if not muere then
            if p.dueno == "j" then
                local fuente = (p.tipo == "rayo" and "chispa") or (p.tipo == "hielo" and "nieve") or "luna"
                for _, e in ipairs(G.ene) do
                    if e.vivo and e.inv <= 0 and proyChoca(p, e) then
                        if p.tipo == "hielo" then
                            if e.frio > 0 then Ene.danar(e, 1, fuente) else Ene.congelar(e) end
                        else
                            Ene.danar(e, 1, fuente)
                        end
                        if p.tipo ~= "luna" then muere = true; break end
                    end
                end
                local b = G.jefe
                if not muere and b and not b.muerto and b.inv <= 0 and proyChoca(p, b) then
                    if p.tipo == "hielo" then Jefe.congelar() end
                    Jefe.danar(1, fuente, p.x - p.vx)
                    if p.tipo ~= "luna" then muere = true else p.t = max(p.t, 0.33) end
                end
            elseif proyChoca(p, J) and not G.muerteT then
                if J.estrella <= 0 and J.inv <= 0 then
                    J.danar()
                    if p.tipo == "hieloJ" then J.lento = 1.5 end
                end
                muere = (p.tipo ~= "onda")
                if muere and (p.tipo == "bomba" or p.tipo == "chatarra") then Fx.chispas(p.x, p.y, C.naranja, 8, 90) end
            end
        end
        if muere then table.remove(L, i) end
    end
end
function Proy.dibujar()
    for _, p in ipairs(G.proy) do
        local x, y = floor(p.x), floor(p.y)
        local tp = p.tipo
        if tp == "rayo" or tp == "rayoJ" then
            if tp == "rayo" then lg.setColor(1, 0.9, 0.3, 0.5) else lg.setColor(1, 0.3, 0.6, 0.5) end
            rect(x - 6, y - 3, 12, 6)
            lg.setColor(1, 1, 0.85); rect(x - 4, y - 1, 8, 2)
        elseif tp == "hielo" or tp == "hieloJ" then
            lg.setColor(0.5, 0.9, 1); rect(x - 3, y - 2, 6, 4)
            lg.setColor(1, 1, 1); rect(x - 1, y - 3, 2, 6); rect(x - 4, y, 8, 1)
        elseif tp == "luna" then
            local a = p.t * 18
            lg.setColor(1, 0.92, 0.45); lg.arc("fill", x, y, 5, a, a + 3.3)
            lg.setColor(1, 1, 0.85); lg.arc("fill", x, y, 3, a + 0.4, a + 2.6)
        elseif tp == "bala" then
            lg.setColor(1, 0.35, 0.25); lg.circle("fill", x, y, 3)
            lg.setColor(1, 0.9, 0.6); rect(x - 1, y - 1, 2, 2)
        elseif tp == "onda" then
            lg.setColor(0.9, 0.75, 0.5, 0.8); lg.polygon("fill", x - 6, y + 4, x, y - 5 - floor(sin(p.t * 30) * 2), x + 6, y + 4)
            lg.setColor(1, 1, 0.8); rect(x - 1, y - 2, 2, 5)
        elseif tp == "bomba" or tp == "chatarra" then
            if tp == "bomba" then lg.setColor(0.2, 0.2, 0.25) else lg.setColor(0.55, 0.45, 0.4) end
            lg.circle("fill", x, y, 4)
            lg.setColor(1, 0.5, 0.2); rect(x - 1, y - 6, 2, 2)
        elseif tp == "burbuja" then
            lg.setColor(0.6, 0.85, 1, 0.6); lg.circle("fill", x, y, 4)
            lg.setColor(1, 1, 1); rect(x - 2, y - 2, 1, 1)
        end
    end
end

-- =====================================================================
-- EL JUGADOR (los 4 heroes)
-- =====================================================================
local function robado() return (G.robados[J.heroe] or 0) > 0 end

-- choques con las cajas y los robots congelados (son como bloques)
local function choqueCuerposX(dx)
    for _, c in ipairs(G.cajas) do
        if solapa(J.x, J.y, J.w, J.h, c) then
            if J.heroe == 3 and J.suelo then
                -- ROCO empuja la caja
                local antes = c.x
                if dx > 0 then moverX(c, J.x + J.w - c.x) else moverX(c, J.x - (c.x + c.w)) end
                for _, o in ipairs(G.cajas) do
                    if o ~= c and solapa(c.x, c.y, c.w, c.h, o) then c.x = antes end
                end
                J.empujando = 0.15
            else
                if J.heroe ~= 3 then Fx.pista("ROCO EMPUJA LAS CAJAS (L / R)") end
            end
            if solapa(J.x, J.y, J.w, J.h, c) then
                if dx > 0 then J.x = c.x - J.w else J.x = c.x + c.w end
                J.vx = 0
            end
        end
    end
    for _, e in ipairs(G.ene) do
        if e.vivo and e.frio > 0 and solapa(J.x, J.y, J.w, J.h, e) then
            if J.y + J.h > e.y + 3 then
                if dx > 0 then J.x = e.x - J.w else J.x = e.x + e.w end
                J.vx = 0
            end
        end
    end
end
local function choqueCuerposY(dy, antes)
    local function uno(b)
        if solapa(J.x, J.y, J.w, J.h, b) then
            if dy > 0 and antes <= b.y + 3 then
                J.y = b.y - J.h; J.vy = 0; J.suelo = true; J.sobreCuerpo = true
            elseif dy < 0 and J.y < b.y + b.h and J.y > b.y then
                J.y = b.y + b.h; J.vy = 0
            end
        end
    end
    for _, c in ipairs(G.cajas) do uno(c) end
    for _, e in ipairs(G.ene) do if e.vivo and e.frio > 0 then uno(e) end end
end

function J.danar(n)
    if J.inv > 0 or J.estrella > 0 or G.muerteT then return end
    J.cor = J.cor - (n or 1)
    J.inv, J.empuje = 1.3, 0.22
    J.vy = -170; J.vx = -J.dir * 110
    sonar("dano")
    Fx.temblor = max(Fx.temblor, 0.2)
    Fx.chispas(J.x + 6, J.y + 10, C.rojo, 8, 70)
    if J.cor <= 0 then Juego.muerte() end
end

function J.cambiar(d)
    J.heroe = (J.heroe - 1 + d) % 4 + 1
    J.cambioT = 0.3
    Fx.chispas(J.x + J.w / 2, J.y + J.h / 2, COL_HEROE[J.heroe], 14, 90)
    sonar("cambio")
    if robado() then Fx.pista("EL ROBAPODER TIENE SU PODER! USA OTRO") end
end

function J.golpear()
    local hx = (J.dir > 0) and (J.x + J.w) or (J.x - 18)
    local hy, hw, hh = J.y + 2, 18, 16
    for tx = floor(hx / TS), floor((hx + hw - 1) / TS) do
        for ty = floor(hy / TS), floor((hy + hh - 1) / TS) do
            if Mapa.get(tx, ty) == T.ROTO then Mapa.romper(tx, ty) end
        end
    end
    for _, e in ipairs(G.ene) do
        if e.vivo and solapa(hx, hy, hw, hh, e) then Ene.danar(e, 3, "roco") end
    end
    if G.jefe and solapa(hx, hy, hw, hh, G.jefe) then Jefe.danar(3, "roco", J.x + J.w / 2) end
    Fx.chispas(hx + hw / 2, hy + 8, C.naranja, 4, 60)
end

function J.terremoto()
    sonar("terremoto")
    Fx.temblor = 0.4
    local cx, pie = J.x + J.w / 2, J.y + J.h
    for k = -6, 6 do Fx.chispa(cx + k * 12, pie - 2, C.cafe, k * 8, -80 - rnd() * 80, 0.6, 2) end
    for _, e in ipairs(G.ene) do
        if e.vivo and not (e.d.vuela and e.frio <= 0) and abs(e.x + e.w / 2 - cx) < 110 and abs(e.y + e.h - pie) < 26 then
            Ene.danar(e, 3, "roco")
        end
    end
    local b = G.jefe
    if b and not b.muerto and abs(b.x + b.w / 2 - cx) < 130 and (b.suelo or b.frio > 0) then Jefe.danar(3, "roco", cx) end
    local tx0, ty0 = floor(cx / TS), floor((pie - 1) / TS)
    for tx = tx0 - 3, tx0 + 3 do
        for ty = ty0 - 3, ty0 + 1 do
            if Mapa.get(tx, ty) == T.ROTO then Mapa.romper(tx, ty) end
        end
    end
end

function J.teleport()
    for d = 4 * TS + 6, TS, -4 do
        local nx = J.x + J.dir * d
        if libre(nx, J.y, J.w, J.h) and nx > 0 and nx < Mapa.w * TS - J.w then
            -- el camino solo puede tener aire o PAREDES DELGADAS
            local ok = true
            local a, b = min(J.x, nx), max(J.x, nx) + J.w
            for tx = floor(a / TS), floor((b - 0.01) / TS) do
                for ty = floor(J.y / TS), floor((J.y + J.h - 0.01) / TS) do
                    local v = Mapa.get(tx, ty)
                    if SOLIDO[v] and v ~= T.PARED then ok = false end
                end
            end
            if ok then
                Fx.chispas(J.x + J.w / 2, J.y + J.h / 2, C.morado, 14, 90)
                J.x = nx
                J.vy = min(J.vy, 0)
                Fx.chispas(J.x + J.w / 2, J.y + J.h / 2, C.morado, 14, 90)
                J.inv = max(J.inv, 0.3)
                sonar("tele")
                return true
            end
        end
    end
    return false
end

function J.puenteHielo()
    local fila = floor((J.y + J.h + 1) / TS)
    local c = floor(((J.dir > 0) and (J.x + J.w - 1) or J.x) / TS)
    local hechos, vistos = 0, 0
    for i = 0, (J.suelo and not J.sobreCuerpo) and 14 or -1 do
        local col = c + i * J.dir
        local v = Mapa.get(col, fila)
        if v == 0 then
            Mapa.set(col, fila, T.HIELO)
            G.hielos[#G.hielos + 1] = {tx = col, ty = fila, t = 14 + hechos * 0.15}
            hechos = hechos + 1
            for _ = 1, 3 do Fx.chispa(col * TS + rnd() * 16, fila * TS + rnd() * 16, C.cian, 0, -30, 0.5, 1) end
            if hechos >= 10 then break end
        elseif hechos > 0 then break
        else
            vistos = vistos + 1
            if vistos > 3 then break end
        end
    end
    -- ventisca: congela a los robots cercanos
    for _, e in ipairs(G.ene) do
        if e.vivo and abs(e.x - J.x) < 90 and abs(e.y - J.y) < 60 then Ene.congelar(e) end
    end
    if G.jefe and abs(G.jefe.x + G.jefe.w / 2 - J.x) < 100 then Jefe.congelar() end
    Fx.chispas(J.x + J.w / 2, J.y + J.h / 2, C.cian, 18, 120)
    sonar("puente")
    return hechos
end

function J.superRayo()
    local cx, y = J.x + J.w / 2, J.y + 9
    G.rayo = {t = 0.35, y = y, x = cx, dir = J.dir}
    sonar("super")
    Fx.temblor = max(Fx.temblor, 0.25)
    local x0, x1 = (J.dir > 0) and cx or G.cam.x, (J.dir > 0) and (G.cam.x + W) or cx
    for _, e in ipairs(G.ene) do
        if e.vivo and e.x + e.w > x0 and e.x < x1 and e.y < y + 8 and e.y + e.h > y - 8 then Ene.danar(e, 4, "chispa") end
    end
    local b = G.jefe
    if b and not b.muerto and b.x + b.w > x0 and b.x < x1 and b.y < y + 8 and b.y + b.h > y - 8 then Jefe.danar(3, "chispa", cx) end
    local ty = floor(y / TS)
    for tx = floor(x0 / TS), floor(x1 / TS) do
        if Mapa.get(tx, ty) == T.BOTON then Mapa.boton(tx, ty) end
    end
end

function J.atacar()
    local h = J.heroe
    local fx = (J.dir > 0) and (J.x + J.w + 2) or (J.x - 2)
    if h == 1 then
        Proy.nuevo("rayo", fx, J.y + 9, J.dir * 260, 0, "j"); J.atk = 0.22; sonar("rayo")
    elseif h == 2 then
        Proy.nuevo("hielo", fx, J.y + 9, J.dir * 200, 0, "j"); J.atk = 0.38; sonar("hielo")
    elseif h == 3 then
        J.golpe = 0.16; J.atk = 0.32; sonar("golpe"); J.golpear()
    else
        for _, p in ipairs(G.proy) do if p.tipo == "luna" then return end end
        Proy.nuevo("luna", fx, J.y + 9, J.dir * 230, 0, "j"); J.atk = 0.25; sonar("cambio")
    end
    J.anAtk = 0.15
end

function J.especial()
    local h = HEROES[J.heroe]
    if J.poder < h.costo then sonar("no"); G.poderFlash = 0.5; Fx.pista("FALTA PODER: ESPERA QUE SE LLENE LA BARRA"); return end
    if J.heroe == 1 then
        J.poder = J.poder - h.costo; J.superRayo()
    elseif J.heroe == 2 then
        J.poder = J.poder - h.costo; J.puenteHielo()
    elseif J.heroe == 3 then
        J.poder = J.poder - h.costo
        if J.suelo then J.terremoto() else J.vy = 420; J.cayendo = true end
    else
        if J.teleport() then J.poder = J.poder - h.costo
        else sonar("no"); Fx.pista("NO HAY LUGAR PARA TELETRANSPORTARSE") end
    end
end

-- pistas: si chocas con algo que otro heroe puede resolver
local PISTA_TILE = {[T.ROTO] = {3, "ROCO ROMPE LOS BLOQUES ROTOS (L / R)"}, [T.PARED] = {4, "LUNA CRUZA LA PARED CON Y (L / R)"},
    [T.PUERTA] = {1, "CHISPA: DISPARA AL BOTON ROJO (L / R)"}}
local PISTA_PROPIA = {[T.ROTO] = "B: GOLPEA EL BLOQUE", [T.PARED] = "Y: TELETRANSPORTE", [T.PUERTA] = "B: DISPARA AL BOTON ROJO"}
function J.revisarHueco()
    if not J.suelo or J.sobreCuerpo then return end
    local fila = floor((J.y + J.h + 1) / TS)
    local c = floor(((J.dir > 0) and (J.x + J.w + 8) or (J.x - 8)) / TS)
    local n = 0
    for i = 0, 8 do
        if Mapa.hondo(c + i * J.dir, fila) then n = n + 1 else break end
    end
    if n >= 6 then
        if J.heroe == 2 then Fx.pista("Y: PUENTE DE HIELO") else Fx.pista("HUECO GIGANTE! NIEVE HACE PUENTES (L / R)") end
    end
end

function J.update(dt)
    local h = HEROES[J.heroe]
    J.inv = max(0, J.inv - dt); J.atk = max(0, J.atk - dt); J.golpe = max(0, J.golpe - dt)
    J.estrella = max(0, J.estrella - dt); J.lento = max(0, J.lento - dt); J.cambioT = max(0, J.cambioT - dt)
    J.anAtk = max(0, (J.anAtk or 0) - dt); J.empujando = max(0, (J.empujando or 0) - dt)
    G.poderFlash = max(0, (G.poderFlash or 0) - dt)
    J.poder = min(100, J.poder + (9 + 5 * P.mej.pod) * dt)
    -- cambiar de heroe
    if IN.pres.l1 then J.cambiar(-1) elseif IN.pres.r1 then J.cambiar(1) end
    -- moverse
    local dirIn = (IN.act.der and 1 or 0) - (IN.act.izq and 1 or 0)
    local vmax = h.vel * ((J.lento > 0) and 0.5 or 1) * ((J.empujando > 0) and 0.6 or 1)
    if J.empuje > 0 then
        J.empuje = J.empuje - dt
    else
        local obj = dirIn * vmax
        local acel = J.suelo and 1000 or 700
        if J.vx < obj then J.vx = min(obj, J.vx + acel * dt) elseif J.vx > obj then J.vx = max(obj, J.vx - acel * dt) end
        if dirIn ~= 0 then J.dir = dirIn end
    end
    -- saltar
    if J.suelo then J.coyote = 0.1 else J.coyote = J.coyote - dt end
    if IN.pres.a and J.coyote > 0 then
        J.vy = -h.salto; J.coyote = 0; J.suelo = false
        sonar("salto")
    end
    if not IN.act.a and J.vy < -150 then J.vy = -150 end
    -- atacar y poder
    if IN.pres.b and J.atk <= 0 then
        if robado() then sonar("no"); Fx.pista("EL ROBAPODER TIENE ESE PODER! CAMBIA (L / R)") else J.atacar() end
    end
    if IN.pres.y then
        if robado() then sonar("no"); Fx.pista("EL ROBAPODER TIENE ESE PODER! CAMBIA (L / R)") else J.especial() end
    end
    -- fisica
    J.vy = min(J.vy + 900 * dt, J.cayendo and 460 or 380)
    local choca = moverX(J, J.vx * dt)
    choqueCuerposX(J.vx * dt)
    if choca and PISTA_TILE[choca] and dirIn ~= 0 then
        local p = PISTA_TILE[choca]
        if J.heroe == p[1] then Fx.pista(PISTA_PROPIA[choca]) else Fx.pista(p[2]) end
    end
    local antes = J.y + J.h
    local eraSuelo = J.suelo
    J.suelo, J.sobreCuerpo = false, false
    local pisa = moverY(J, J.vy * dt)
    choqueCuerposY(J.vy * dt + 0.001, antes)
    if J.suelo and not eraSuelo and J.cayendo then J.cayendo = false; J.terremoto() end
    if J.suelo and J.cayendo then J.cayendo = false end
    if pisa == T.PINCHO and not J.sobreCuerpo then
        J.danar(); J.vy = -280; J.suelo = false
    end
    -- lugar seguro (para volver si te caes en un hueco)
    if J.suelo and not J.sobreCuerpo and pisa and pisa ~= T.PINCHO then
        local fila = floor((J.y + J.h + 1) / TS)
        local a, b = Mapa.get(floor(J.x / TS), fila), Mapa.get(floor((J.x + J.w - 1) / TS), fila)
        if (SOLIDO[a] or a == T.PLAT) and (SOLIDO[b] or b == T.PLAT) and a ~= T.PINCHO and b ~= T.PINCHO and a ~= T.HIELO and b ~= T.HIELO then
            J.seguro.x, J.seguro.y = J.x, J.y
        end
    end
    J.x = max(0, min(Mapa.w * TS - J.w, J.x))
    -- te caiste en un hueco
    if J.y > MH * TS + 16 then
        J.cor = J.cor - 1
        sonar("dano")
        if J.cor <= 0 then Juego.muerte()
        else
            J.x, J.y, J.vx, J.vy = J.seguro.x, J.seguro.y, 0, 0
            J.inv = 1.3
            Fx.texto("CUIDADO!", J.x + 6, J.y - 6, C.rojo)
        end
        return
    end
    -- choques con robots
    for _, e in ipairs(G.ene) do
        if e.vivo and e.frio <= 0 and solapa(J.x, J.y, J.w, J.h, e) then
            if J.estrella > 0 then
                Ene.morir(e)
            elseif J.vy > 0 and antes <= e.y + 6 and e.d.pisable then
                Ene.danar(e, 2, "salto"); J.vy = -260; sonar("salto")
            elseif J.vy > 0 and antes <= e.y + 6 and not e.d.pisable then
                J.danar(); Fx.pista("AU! EL ERIZO PICA: USA TU PODER")
            else
                J.danar()
            end
        end
    end
    if J.suelo and floor(tiempo * 2) ~= floor((tiempo - dt) * 2) then J.revisarHueco() end
    if J.estrella > 0 and rnd() < 0.5 then Fx.chispa(J.x + rnd() * J.w, J.y + rnd() * J.h, COL_HEROE[rnd(1, 4)], 0, -20, 0.4, 1) end
end

function J.dibujar()
    if J.inv > 0 and J.estrella <= 0 and floor(tiempo * 16) % 2 == 0 and not G.muerteT then return end
    local cuadro = "parado"
    if not J.suelo then cuadro = "salto"
    elseif abs(J.vx) > 10 then cuadro = (floor(tiempo * 10) % 2 == 0) and "paso1" or "paso2" end
    local cx, pie = J.x + J.w / 2, J.y + J.h + 1
    if J.estrella > 0 then local c = COL_HEROE[floor(tiempo * 12) % 4 + 1]; lg.setColor(0.5 + c[1] * 0.5, 0.5 + c[2] * 0.5, 0.5 + c[3] * 0.5)
    elseif robado() then lg.setColor(0.6, 0.6, 0.65)
    else lg.setColor(1, 1, 1) end
    if G.muerteT then
        lg.draw(Arte.heroes[J.heroe].salto, floor(cx), floor(J.y + 10), tiempo * 10, J.dir, 1, 8, 11)
        return
    end
    Arte.heroe(J.heroe, cuadro, cx, pie, J.dir)
    -- ataques
    if J.heroe == 3 and J.golpe > 0 then
        local gx = (J.dir > 0) and (J.x + J.w) or (J.x - 9)
        lg.setColor(0.66, 0.68, 0.74); rect(floor(gx), floor(J.y + 9), 9, 7)
        lg.setColor(1, 1, 1); rect(floor(gx) + 2, floor(J.y + 10), 4, 1)
        lg.setColor(1, 0.8, 0.3, 0.7); rect(floor(gx + J.dir * 6), floor(J.y + 6), 4, 12)
    -- elseif J.anAtk > 0 and J.heroe ~= 3 then   (antes: al empezar una zona J.anAtk era nil y el juego tronaba)
    elseif (J.anAtk or 0) > 0 and J.heroe ~= 3 then
        local gx = (J.dir > 0) and (J.x + J.w + 1) or (J.x - 3)
        color(COL_HEROE[J.heroe], 0.8); lg.circle("fill", floor(gx), floor(J.y + 10), 3)
    end
    if J.cambioT > 0 then
        color(COL_HEROE[J.heroe], J.cambioT * 3)
        lg.circle("line", floor(cx), floor(J.y + 10), 14 - J.cambioT * 20)
    end
    if robado() then
        lg.setColor(1, 0.3, 0.4); rect(floor(cx) - 3, floor(J.y) - 9, 7, 5)
        lg.setColor(1, 0.85, 0.3); lg.rectangle("line", floor(cx) - 1.5, floor(J.y) - 12.5, 4, 4)
    end
end

-- =====================================================================
-- JEFES
-- =====================================================================
local JEFES = {
    topo = {nombre = "TOPO MECANICO", w = 40, h = 28, vida = 14},
    avispa = {nombre = "AVISPA DE LATA", w = 36, h = 22, vida = 16, vuela = true},
    golem = {nombre = "GOLEM DE CHATARRA", w = 36, h = 44, vida = 26},
    cangrejo = {nombre = "CANGREJO DE ACERO", w = 48, h = 24, vida = 24},
    robapoder = {nombre = "EL ROBAPODER", w = 36, h = 46, vida = 30, vuela = true},
}
function Jefe.crear(tipo)
    local d = JEFES[tipo]
    local b = {tipo = tipo, d = d, x = Mapa.arenaX + W - 70, y = 12 * TS - d.h, w = d.w, h = d.h, vx = 0, vy = 0,
        vida = d.vida, max = d.vida, dir = -1, t = 0, est = "entra", estT = 1.5, frio = 0, flash = 0, inv = 0, suelo = true,
        bombaT = 2, tiraT = 2}
    if d.vuela then b.y = 64; b.baseY = 64 end
    G.jefe = b
    sonar("jefe")
    Fx.temblor = 0.5
    if Son.musica then Son.musica:setPitch(1.15) end
end
function Jefe.congelar()
    local b = G.jefe
    if not b or b.muerto then return end
    if b.tipo == "robapoder" and (G.robados[2] or 0) > 0 then return end
    local t = ({topo = 2.5, avispa = 3, golem = 2.5, cangrejo = 3, robapoder = 1.5})[b.tipo]
    if b.frio <= 0 then Fx.texto("CONGELADO!", b.x + b.w / 2, b.y - 6, C.cian) end
    b.frio = t
    sonar("hielo")
end
function Jefe.danar(n, fuente, desdeX)
    local b = G.jefe
    if not b or b.muerto or b.inv > 0 then return false end
    local ok, msg = true, nil
    if b.tipo == "golem" then
        local atras = ((desdeX or 0) - (b.x + b.w / 2)) * b.dir < 0
        if not (fuente == "roco" or atras or b.frio > 0) then ok = false; msg = "CLANK! USA A ROCO O PEGALE POR ATRAS" end
    elseif b.tipo == "cangrejo" then
        if not (b.est == "abierto" or b.frio > 0) then ok = false; msg = "CONCHA DURA! CONGELALO CON NIEVE" end
    elseif b.tipo == "robapoder" then
        local k = HIDX[fuente]
        if k and (G.robados[k] or 0) > 0 then ok = false; msg = "JA! ESE PODER YA ES MIO!" end
    end
    if not ok then
        b.inv = 0.2
        sonar("clank")
        Fx.chispas(b.x + b.w / 2, b.y + b.h / 2, C.blanco, 4, 60)
        Fx.pista(msg)
        return false
    end
    if b.frio > 0 then n = n * 2 end
    b.vida = b.vida - n
    b.flash, b.inv = 0.12, 0.1
    sonar("golpe")
    Fx.chispas(b.x + b.w / 2, b.y + b.h / 2, C.amarillo, 6, 90)
    if b.vida <= 0 then
        b.vida = 0; b.muerto = true; b.muertoT = 2.2
        sonar("explota")
        Fx.temblor = 0.8
        G.robados = {0, 0, 0, 0}
    end
    return true
end
local function robar()
    local k = J.heroe
    if (G.robados[k] or 0) <= 0 then
        G.robados[k] = 12
        sonar("robo")
        Fx.texto("ROBO EL PODER DE " .. HEROES[k].nombre .. "!", J.x + 6, J.y - 14, C.rosa)
        Fx.pista("CAMBIA DE HEROE CON L / R!")
    end
    J.danar()
end
local JEFE_MOV = {}
function JEFE_MOV.topo(b, dt, r)
    if b.est == "entra" then
        if b.estT <= 0 then b.est = "camina"; b.estT = 2.2 end
    elseif b.est == "camina" then
        b.dir = (J.x + J.w / 2 < b.x + b.w / 2) and -1 or 1
        b.vx = b.dir * 45 * r
        if b.estT <= 0 and b.suelo then b.vy = -360; b.est = "salta"; b.suelo = false; b.vx = b.vx * 1.5 end
    elseif b.est == "salta" then
        if b.suelo then
            Proy.nuevo("onda", b.x - 4, b.y + b.h - 5, -150 * r, 0, "e").vida = 1.6
            Proy.nuevo("onda", b.x + b.w + 4, b.y + b.h - 5, 150 * r, 0, "e").vida = 1.6
            Fx.temblor = 0.3; sonar("terremoto")
            b.est = "camina"; b.estT = 2.4 / r
        end
    end
end
function JEFE_MOV.avispa(b, dt, r)
    local ax = Mapa.arenaX
    if b.est == "entra" then
        if b.estT <= 0 then b.est = "vuela"; b.estT = 5 end
    elseif b.est == "vuela" then
        b.x = b.x + b.dir * 60 * r * dt
        if b.x < ax + 24 then b.dir = 1 elseif b.x > ax + W - 24 - b.w then b.dir = -1 end
        b.y = b.y + ((b.baseY + sin(b.t * 2.5) * 14) - b.y) * min(1, dt * 4)
        b.bombaT = b.bombaT - dt
        if b.bombaT <= 0 then
            b.bombaT = 1.6 / r
            Proy.nuevo("bomba", b.x + b.w / 2, b.y + b.h, 0, 40, "e", 500)
        end
        if b.estT <= 0 then b.est = "baja"; b.objX = J.x + J.w / 2 - b.w / 2; b.estT = 1.3 end
    elseif b.est == "baja" then
        b.x = b.x + (b.objX - b.x) * min(1, dt * 3)
        b.y = b.y + ((12 * TS - b.h - 2) - b.y) * min(1, dt * 3.5)
        if b.estT <= 0 then b.est = "sube"; b.estT = 1.2 end
    elseif b.est == "sube" then
        b.y = b.y + (b.baseY - b.y) * min(1, dt * 3)
        if b.estT <= 0 then b.est = "vuela"; b.estT = 5 / r end
    end
end
function JEFE_MOV.golem(b, dt, r)
    if b.est == "entra" then
        if b.estT <= 0 then b.est = "camina"; b.estT = 1.6 end
    else
        if b.estT <= 0 then
            b.dir = (J.x + J.w / 2 < b.x + b.w / 2) and -1 or 1
            b.estT = 1.6 / r
        end
        b.vx = b.dir * 28 * r
        b.tiraT = b.tiraT - dt
        if b.tiraT <= 0 then
            b.tiraT = 2.6 / r
            local dx = (J.x + J.w / 2) - (b.x + b.w / 2)
            local vx = max(-190, min(190, dx / 0.9))
            Proy.nuevo("chatarra", b.x + b.w / 2, b.y + 6, vx, -280, "e", 620)
            sonar("golpe")
        end
    end
end
function JEFE_MOV.cangrejo(b, dt, r)
    local ax = Mapa.arenaX
    if b.est == "entra" then
        if b.estT <= 0 then b.est = "camina"; b.estT = 2 end
    elseif b.est == "camina" then
        b.dir = (J.x + J.w / 2 < b.x + b.w / 2) and -1 or 1
        b.vx = b.dir * 70 * r * ((sin(b.t * 8) > 0) and 1 or 0.4)
        if b.estT <= 0 then b.est = "apunta"; b.estT = 0.6; b.vx = 0 end
    elseif b.est == "apunta" then
        b.vx = 0
        if b.estT <= 0 then b.est = "carga"; b.estT = 3; sonar("jefe") end
    elseif b.est == "carga" then
        b.vx = b.dir * 230 * r
        if b.x <= ax + 17 or b.x + b.w >= ax + W - 17 or b.estT <= 0 or b.chocaMuro then
            b.est = "abierto"; b.estT = 2.6; b.vx = 0
            Fx.temblor = 0.35; sonar("romper")
            for k = -1, 1 do Proy.nuevo("burbuja", b.x + b.w / 2, b.y, k * 70 + (rnd() - 0.5) * 30, -240, "e", 320) end
        end
    elseif b.est == "abierto" then
        b.vx = 0
        if b.estT <= 0 then b.est = "camina"; b.estT = 2 end
    end
end
function JEFE_MOV.robapoder(b, dt, r)
    local ax = Mapa.arenaX
    if b.est == "entra" then
        if b.estT <= 0 then b.est = "flota"; b.estT = 2; b.tx, b.ty = ax + 200, 70 end
    elseif b.est == "flota" then
        b.x = b.x + (b.tx - b.x) * min(1, dt * 1.6 * r)
        b.y = b.y + (b.ty + sin(b.t * 3) * 6 - b.y) * min(1, dt * 2)
        b.dir = (J.x < b.x) and -1 or 1
        if b.estT <= 0 then b.est = "apunta"; b.estT = 1.0 / r; b.mira = J.y + 10 end
    elseif b.est == "apunta" then
        b.dir = (J.x < b.x) and -1 or 1
        b.mira = b.mira + ((J.y + 10) - b.mira) * min(1, dt * 2)
        if b.estT <= 0 then b.est = "rayo"; b.estT = 0.45; b.pego = false; sonar("super") end
    elseif b.est == "rayo" then
        local x0 = (b.dir > 0) and (b.x + b.w / 2) or ax
        local x1 = (b.dir > 0) and (ax + W) or (b.x + b.w / 2)
        if not b.pego and J.x + J.w > x0 and J.x < x1 and J.y < b.mira + 6 and J.y + J.h > b.mira - 6 then
            b.pego = true
            if J.inv <= 0 and J.estrella <= 0 then robar() end
        end
        if b.estT <= 0 then
            local lista = {}
            for k = 1, 4 do if G.robados[k] > 0 then lista[#lista + 1] = k end end
            if #lista > 0 then b.est = "usa"; b.estT = 1.3; b.usa = lista[rnd(1, #lista)]; b.usado = false
            else b.est = "flota"; b.estT = 2 / r; b.tx, b.ty = ax + rnd(40, W - 80), rnd(56, 120) end
        end
    elseif b.est == "usa" then
        if not b.usado then
            b.usado = true
            local cx, cy = b.x + b.w / 2, b.y + b.h / 2
            local dx, dy = (J.x + 6) - cx, (J.y + 10) - cy
            local d = sqrt(dx * dx + dy * dy) + 0.1
            Fx.texto("PODER ROBADO!", cx, b.y - 8, COL_HEROE[b.usa])
            if b.usa == 1 then
                for k = -1, 1 do Proy.nuevo("rayoJ", cx, cy, dx / d * 170, dy / d * 170 + k * 45, "e") end
                sonar("rayo")
            elseif b.usa == 2 then
                for k = -1, 1 do Proy.nuevo("hieloJ", cx, cy, dx / d * 110 + k * 30, dy / d * 110, "e") end
                sonar("hielo")
            elseif b.usa == 3 then
                b.y = 12 * TS - b.h
                Proy.nuevo("onda", b.x - 4, 12 * TS - 5, -150, 0, "e").vida = 1.6
                Proy.nuevo("onda", b.x + b.w + 4, 12 * TS - 5, 150, 0, "e").vida = 1.6
                Fx.temblor = 0.35; sonar("terremoto")
            else
                Fx.chispas(cx, cy, C.morado, 14, 90)
                b.x = max(ax + 17, min(ax + W - 17 - b.w, J.x - J.dir * 50))
                b.y = J.y - 20
                Fx.chispas(b.x + b.w / 2, b.y + b.h / 2, C.morado, 14, 90)
                sonar("tele")
            end
        end
        if b.estT <= 0 then b.est = "flota"; b.estT = 1.6 / r; b.tx, b.ty = ax + rnd(40, W - 80), rnd(56, 120) end
    end
end
function Jefe.update(dt)
    local b = G.jefe
    if not b then return end
    b.t = b.t + dt
    b.flash = max(0, b.flash - dt); b.inv = max(0, b.inv - dt); b.estT = b.estT - dt
    for k = 1, 4 do if G.robados[k] > 0 then G.robados[k] = max(0, G.robados[k] - dt) end end
    if b.muerto then
        b.muertoT = b.muertoT - dt
        if rnd() < 0.5 then
            Fx.chispas(b.x + rnd() * b.w, b.y + rnd() * b.h, (rnd() < 0.5) and C.naranja or C.amarillo, 6, 120)
            if rnd() < 0.15 then sonar("explota") end
        end
        if b.muertoT <= 0 then
            for _ = 1, 12 do Items.soltar(b.x + rnd() * b.w, b.y + rnd() * b.h * 0.5) end
            Fx.chispas(b.x + b.w / 2, b.y + b.h / 2, C.blanco, 30, 160)
            G.jefe = nil
            G.jefeVencido = true
            G.vencidoT = 3
            if Son.musica then Son.musica:setPitch(1) end
        end
        return
    end
    local r = (b.vida <= b.max / 2) and 1.3 or 1
    local vuela = b.d.vuela
    if b.frio > 0 then
        b.frio = b.frio - dt
        b.vx = 0
        b.vy = min(b.vy + 900 * dt, 380)
        b.suelo = false
        moverY(b, b.vy * dt)
        if b.frio <= 0 and vuela then b.est = (b.tipo == "avispa") and "sube" or "flota"; b.estT = 1.2; b.tx, b.ty = b.x, 80; b.vy = 0 end
    else
        JEFE_MOV[b.tipo](b, dt, r)
        if not vuela then
            b.vy = min(b.vy + 900 * dt, 400)
            b.suelo = false
            b.chocaMuro = moverX(b, b.vx * dt) ~= nil
            moverY(b, b.vy * dt)
        end
    end
    b.x = max(Mapa.arenaX + 17, min(Mapa.arenaX + W - 17 - b.w, b.x))
    -- choques con el heroe
    if not G.muerteT and solapa(J.x, J.y, J.w, J.h, b) then
        local antes = J.y + J.h - J.vy * dt
        if J.vy > 0 and antes <= b.y + 8 then
            Jefe.danar(1, "salto", J.x + J.w / 2)
            J.vy = -300
            sonar("salto")
        elseif b.frio <= 0 and J.estrella <= 0 then
            J.danar()
        end
    end
end
-- dibujo de los jefes (con rectangulos)
local function cj(b, r, g, bl, a)
    if b.flash > 0 then lg.setColor(1, 1, 1, a or 1)
    elseif b.frio > 0 then lg.setColor(r * 0.5 + 0.35, g * 0.5 + 0.45, bl * 0.5 + 0.5, a or 1)
    else lg.setColor(r, g, bl, a or 1) end
end
local JEFE_DIB = {}
function JEFE_DIB.topo(b, x, y)
    local d = b.dir
    cj(b, 0.45, 0.4, 0.45); rect(x + 2, y + 6, 36, 18)
    cj(b, 0.6, 0.55, 0.58); rect(x + 4, y + 4, 32, 6)
    cj(b, 0.25, 0.22, 0.28); rect(x, y + 22, 40, 6)
    for k = 0, 4 do cj(b, 0.5, 0.5, 0.55); rect(x + 2 + k * 8 + floor(b.t * 20) % 4, y + 24, 3, 3) end
    local nx = (d > 0) and (x + 38) or (x + 2)
    cj(b, 0.85, 0.8, 0.4)
    lg.polygon("fill", nx, y + 8, nx + d * 14, y + 15, nx, y + 22)
    cj(b, 0.6, 0.55, 0.3); rect(nx + d * 3 - 1, y + 12, 2, 6)
    cj(b, 1, 0.25, 0.25); rect(x + 20 + d * 8 - 3, y + 10, 6, 4)
    cj(b, 1, 1, 1); rect(x + 20 + d * 8 - 1, y + 10, 2, 2)
end
function JEFE_DIB.avispa(b, x, y)
    local a = (floor(b.t * 20) % 2 == 0) and 6 or 2
    cj(b, 0.85, 0.95, 1, 0.6); rect(x + 6, y - a, 10, a + 2); rect(x + 20, y - a, 10, a + 2)
    cj(b, 1, 0.82, 0.15); rect(x + 4, y + 4, 28, 14)
    cj(b, 0.15, 0.12, 0.15); rect(x + 10, y + 4, 4, 14); rect(x + 20, y + 4, 4, 14)
    local cxh = (b.dir > 0) and (x + 30) or (x - 4)
    cj(b, 0.6, 0.6, 0.66); rect(cxh, y + 5, 10, 10)
    cj(b, 1, 0.2, 0.2); rect(cxh + ((b.dir > 0) and 5 or 1), y + 8, 4, 3)
    local sx = (b.dir > 0) and (x + 4) or (x + 32)
    cj(b, 0.4, 0.4, 0.45); lg.polygon("fill", sx, y + 8, sx - b.dir * 8, y + 11, sx, y + 14)
end
function JEFE_DIB.golem(b, x, y)
    local d = b.dir
    cj(b, 0.45, 0.4, 0.38); rect(x + 4, y + 12, 28, 22)
    cj(b, 0.55, 0.5, 0.46); rect(x + 8, y, 20, 14)
    cj(b, 0.6, 0.35, 0.2); rect(x + 10, y + 16, 6, 4); rect(x + 22, y + 26, 5, 3)
    cj(b, 0.35, 0.3, 0.3); rect(x + 6, y + 34, 9, 10); rect(x + 21, y + 34, 9, 10)
    cj(b, 0.4, 0.36, 0.34); rect(x, y + 14, 6, 16); rect(x + 30, y + 14, 6, 16)
    -- coraza del frente
    local fx = (d > 0) and (x + 26) or (x + 2)
    cj(b, 0.75, 0.78, 0.85); rect(fx, y + 10, 8, 26)
    cj(b, 1, 1, 1, 0.8); rect(fx + 2, y + 12, 1, 20)
    cj(b, 1, 0.6, 0.15); rect(x + 18 + d * 4 - 2, y + 4, 5, 4)
end
function JEFE_DIB.cangrejo(b, x, y)
    local abierto = b.est == "abierto"
    for k = 0, 3 do
        cj(b, 0.7, 0.25, 0.15)
        local o = floor(sin(b.t * 14 + k) * 2)
        rect(x + 4 + k * 4, y + 18 + o, 2, 6); rect(x + 36 + k * 3, y + 18 - o, 2, 6)
    end
    cj(b, 0.9, 0.35, 0.2); rect(x + 6, y + 6, 36, 14)
    cj(b, 1, 0.5, 0.3); rect(x + 10, y + 3, 28, 6)
    if b.est == "apunta" then cj(b, 1, 1, 0.4); rect(x + 10, y + 3, 28, 2) end
    if abierto then
        cj(b, 1, 0.8, 0.6); rect(x + 14, y + 8, 20, 10)
        cj(b, 0.2, 0.1, 0.1); rect(x + 18, y + 11, 3, 3); rect(x + 27, y + 11, 3, 3)
    end
    cj(b, 0.1, 0.1, 0.1); rect(x + 17, y - 2, 2, 5); rect(x + 29, y - 2, 2, 5)
    cj(b, 1, 1, 1); rect(x + 16, y - 4, 4, 3); rect(x + 28, y - 4, 4, 3)
    cj(b, 0.95, 0.4, 0.25)
    local ab = abierto and 5 or 1
    rect(x - 4, y + 4, 10, 5); rect(x - 4, y + 9 + ab, 10, 5)
    rect(x + 42, y + 4, 10, 5); rect(x + 42, y + 9 + ab, 10, 5)
end
function JEFE_DIB.robapoder(b, x, y)
    local fl = floor(sin(b.t * 20) * 2)
    cj(b, 1, 0.5, 0.2, 0.8); rect(x + 10, y + 42 + fl, 5, 5 - fl); rect(x + 21, y + 42 + fl, 5, 5 - fl)
    cj(b, 0.22, 0.12, 0.32); rect(x + 4, y + 16, 28, 26)
    cj(b, 0.38, 0.22, 0.52); rect(x + 6, y + 18, 24, 3)
    cj(b, 0.3, 0.18, 0.42); rect(x + 6, y + 2, 24, 16)
    cj(b, 0.45, 0.3, 0.6); rect(x + 8, y, 20, 4)
    cj(b, 1, 0.15, 0.3); rect(x + 9, y + 8, 18, 4)
    cj(b, 1, 0.8, 0.85); rect(x + 18 + b.dir * 5, y + 9, 3, 2)
    -- nucleo: muestra los poderes que robo
    cj(b, 0.1, 0.06, 0.15); rect(x + 12, y + 24, 12, 12)
    for k = 1, 4 do
        if G.robados[k] > 0 then
            local c = COL_HEROE[k]
            cj(b, c[1], c[2], c[3]); rect(x + 13 + ((k - 1) % 2) * 5, y + 25 + floor((k - 1) / 2) * 5, 5, 5)
        end
    end
    -- garras
    cj(b, 0.55, 0.5, 0.65); rect(x - 4, y + 20, 8, 12); rect(x + 32, y + 20, 8, 12)
    cj(b, 0.8, 0.8, 0.9); rect(x - 5, y + 32, 3, 4); rect(x + 1, y + 32, 3, 4); rect(x + 32, y + 32, 3, 4); rect(x + 38, y + 32, 3, 4)
end
function Jefe.dibujar()
    local b = G.jefe
    if not b then return end
    local x, y = floor(b.x), floor(b.y)
    JEFE_DIB[b.tipo](b, x, y)
    if b.frio > 0 then
        lg.setColor(0.7, 0.95, 1, 0.35); rect(x - 3, y - 3, b.w + 6, b.h + 6)
    end
    -- el rayo del robapoder
    if b.tipo == "robapoder" and (b.est == "apunta" or b.est == "rayo") then
        local cx = b.x + b.w / 2
        local x0 = (b.dir > 0) and cx or Mapa.arenaX
        local x1 = (b.dir > 0) and (Mapa.arenaX + W) or cx
        if b.est == "apunta" then
            if floor(tiempo * 12) % 2 == 0 then lg.setColor(1, 0.2, 0.4, 0.7); rect(floor(x0), floor(b.mira), floor(x1 - x0), 1) end
            lg.setColor(1, 0.3, 0.6, 0.6); lg.circle("fill", cx + b.dir * 18, b.mira, 3 + (1 - b.estT) * 4)
        else
            lg.setColor(1, 0.2, 0.5, 0.45); rect(floor(x0), floor(b.mira - 7), floor(x1 - x0), 14)
            lg.setColor(1, 0.75, 0.9); rect(floor(x0), floor(b.mira - 2), floor(x1 - x0), 4)
        end
    end
end

-- =====================================================================
-- EL JUEGO (una zona)
-- =====================================================================
function Juego.empezar(z)
    G.zona = z
    Mapa.construir(z)
    Arte.fondoZona(z)
    G.vidas = 3 + P.mej.vid
    G.corMax = 3 + P.mej.cor
    J.cor = G.corMax
    J.heroe = J.heroe or 1
    J.x, J.y, J.vx, J.vy, J.dir = 2 * TS, 12 * TS - J.h, 0, 0, 1
    J.inv, J.estrella, J.lento, J.cayendo, J.poder = 0, 0, 0, false, 100
    J.seguro.x, J.seguro.y = J.x, J.y
    G.check = {x = J.x, y = J.y}
    G.jefe, G.arena, G.jefeVencido, G.vencidoT, G.muerteT, G.rayo = nil, false, false, nil, nil, nil
    G.robados = {0, 0, 0, 0}
    G.monedasZona = 0
    G.pausa = false
    G.pista, G.pistaT = nil, nil
    G.cam.x = 0
    Fx.reset()
    G.banner = {s1 = "ZONA " .. z, s2 = ZONAS[z].nombre, t = 3.5}
    if z == 1 then G.banner.s3 = "DETENGAN AL ROBAPODER!" end
    G.estado = "juego"
    if Son.musica then Son.musica:setPitch(1) end
end
function Juego.muerte()
    if G.muerteT then return end
    G.muerteT = 1.6
    J.vy = -260; J.vx = 0
    sonar("dano")
end
function Juego.volverBandera(sinCosto)
    J.x, J.y, J.vx, J.vy = G.check.x, G.check.y, 0, 0
    J.seguro.x, J.seguro.y = J.x, J.y
    J.inv = 1.5; J.cayendo = false
    if not sinCosto then J.cor = G.corMax; J.poder = 100 end
    if G.arena and not G.jefeVencido then
        Mapa.abrirArena(); G.jefe = nil; G.robados = {0, 0, 0, 0}
        if Son.musica then Son.musica:setPitch(1) end
    end
    for _, c in ipairs(G.cajas) do c.x, c.y, c.vy = c.x0, c.y0, 0 end
    G.proy = {}
end
function Juego.revivir()
    G.vidas = G.vidas - 1
    if G.vidas <= 0 then
        G.estado = "perdiste"; G.t = 0
        Partida.guardar()
        return
    end
    Juego.volverBandera(false)
    Fx.texto("QUEDAN " .. G.vidas .. " VIDAS", J.x + 6, J.y - 10, C.amarillo)
end
function Juego.ganarZona()
    local z = G.zona
    local bono = 20 * z
    P.monedas = P.monedas + bono; P.total = P.total + bono
    P.completas[z] = true
    if z < 5 then P.zona = max(P.zona, z + 1) end
    G.completa = {bono = bono, monedas = G.monedasZona, z = z}
    G.t = 0
    if z == 5 then
        P.gano = true; A.gano = true
        G.estado = "final"
    else
        G.estado = "completa"
    end
    Partida.guardar()
    sonar("bandera")
end
-- local PAUSA_OPS = {"SEGUIR", "VOLVER A LA BANDERA", "SALIR AL MAPA", "SONIDO"}   (antes)
-- local PAUSA_OPS = {"SEGUIR", "VOLVER A LA BANDERA", "LOGROS", "SALIR AL MAPA", "SONIDO"}   -- (logros)   (antes)
local PAUSA_OPS = {"SEGUIR", "FORJA", "VOLVER A LA BANDERA", "LOGROS", "SALIR AL MAPA", "SONIDO"}   -- (2.0) la FORJA
function Juego.update(dt)
    dt = min(dt, 1 / 30)
    if G.pausa then
        if IN.rep("arriba") then G.pausaSel = (G.pausaSel - 2) % #PAUSA_OPS + 1; sonar("menu") end
        if IN.rep("abajo") then G.pausaSel = G.pausaSel % #PAUSA_OPS + 1; sonar("menu") end
        if IN.pres.start or IN.pres.b or G.esc then G.pausa = false; return end
        if IN.pres.a then
            local op = PAUSA_OPS[G.pausaSel]
            if op == "SEGUIR" then G.pausa = false
            elseif op == "VOLVER A LA BANDERA" then Juego.volverBandera(true); G.pausa = false
            elseif op == "LOGROS" then G.LG.pantalla()   -- (logros)
            elseif op == "FORJA" then G.V4.FJ.pantalla()   -- (2.0)
            elseif op == "SALIR AL MAPA" then Partida.guardar(); Ruta.abrir()
            elseif op == "SONIDO" then A.sonido = not A.sonido; Son.on = A.sonido; Son.aplicar(); Partida.guardarAjustes() end
            sonar("menu")
        end
        return
    end
    if IN.pres.start or G.esc then G.pausa = true; G.pausaSel = 1; sonar("menu"); return end
    if G.banner then G.banner.t = G.banner.t - dt; if G.banner.t <= 0 then G.banner = nil end end
    if G.rayo then G.rayo.t = G.rayo.t - dt; if G.rayo.t <= 0 then G.rayo = nil end end
    if G.muerteT then
        G.muerteT = G.muerteT - dt
        J.vy = J.vy + 700 * dt; J.y = J.y + J.vy * dt
        Fx.update(dt)
        if G.muerteT <= 0 then G.muerteT = nil; Juego.revivir() end
        return
    end
    J.update(dt)
    if G.estado ~= "juego" then return end
    cajasUpdate(dt)
    -- el hielo del puente se derrite despues de un rato
    for i = #G.hielos, 1, -1 do
        local h = G.hielos[i]
        h.t = h.t - dt
        if h.t < 2 and rnd() < 0.06 then Fx.chispa(h.tx * TS + rnd() * 16, h.ty * TS + 14, C.cian, 0, 30, 0.5, 1) end
        if h.t <= 0 then
            if Mapa.get(h.tx, h.ty) == T.HIELO then Mapa.set(h.tx, h.ty, 0) end
            table.remove(G.hielos, i)
        end
    end
    Ene.update(dt)
    Proy.update(dt)
    Items.update(dt)
    Jefe.update(dt)
    Fx.update(dt)
    -- la arena del jefe
    if not G.arena and not G.jefeVencido and J.x > Mapa.arenaX + 48 then
        Mapa.cerrarArena()
        Jefe.crear(ZONAS[G.zona].jefe)
        G.banner = {s1 = "CUIDADO!", s2 = JEFES[ZONAS[G.zona].jefe].nombre, t = 2.2}
    end
    if G.vencidoT then
        G.vencidoT = G.vencidoT - dt
        if G.vencidoT <= 0 then G.vencidoT = nil; Juego.ganarZona() end
    end
    -- camara
    local obj = J.x + J.w / 2 - W / 2 + J.dir * 20
    if G.arena then obj = Mapa.arenaX end
    G.cam.x = G.cam.x + (obj - G.cam.x) * min(1, dt * 5)
    G.cam.x = max(0, min(Mapa.w * TS - W, G.cam.x))
end

-- ------------------------------------------------------------------ dibujo del juego
function Dib.hud()
    color(C.negro, 0.55); rect(0, 0, W, 21)
    for i = 1, G.corMax do
        lg.setColor(1, 1, 1)
        lg.draw((i <= J.cor) and Arte.obj.corazon or Arte.obj.vacio, 2 + (i - 1) * 9, 2)
    end
    -- barra de poder
    local hc = COL_HEROE[J.heroe]
    lg.setColor(0.1, 0.1, 0.15); rect(3, 13, 62, 5)
    if (G.poderFlash or 0) > 0 and floor(tiempo * 12) % 2 == 0 then color(C.rojo) else color(hc) end
    rect(4, 14, floor(60 * J.poder / 100), 3)
    if J.poder >= HEROES[J.heroe].costo then lg.setColor(1, 1, 1, 0.8); rect(4, 14, floor(60 * J.poder / 100), 1) end
    texto("Y", 68, 13, 1, C.amarillo)
    -- vidas
    lg.setColor(1, 1, 1)
    lg.draw(Arte.heroes[J.heroe].parado, Arte.cabeza, 84, 3)
    texto("x" .. G.vidas, 100, 7, 1, C.blanco)
    -- monedas
    lg.setColor(0.6, 0.4, 0.05); rect(116, 5, 7, 8)
    lg.setColor(1, 0.85, 0.2); rect(117, 5, 5, 7)
    texto(P.monedas, 126, 7, 1, C.amarillo)
    -- heroes (L / R)
    local x0 = W - 4 * 15 - 14
    texto("L", x0 - 2, 7, 1, C.gris)
    for i = 1, 4 do
        local x = x0 + 6 + (i - 1) * 15
        if i == J.heroe then color(hc); rect(x - 1, 1, 15, 15) ; lg.setColor(0.1, 0.1, 0.15); rect(x, 2, 13, 13)
        else lg.setColor(0.15, 0.15, 0.22); rect(x, 2, 13, 13) end
        if G.robados[i] > 0 then lg.setColor(0.4, 0.4, 0.45) else lg.setColor(1, 1, 1) end
        lg.draw(Arte.heroes[i].parado, Arte.cabeza, x - 1, 3)
        if G.robados[i] > 0 then
            lg.setColor(1, 0.25, 0.35); lg.setLineWidth(2); lg.line(x + 1, 3, x + 12, 14); lg.line(x + 12, 3, x + 1, 14); lg.setLineWidth(1)
        end
    end
    texto("R", x0 + 6 + 4 * 15, 7, 1, C.gris)
    -- nombre del heroe
    textoSombra(HEROES[J.heroe].nombre, x0 + 4, 17, 1, hc)
end
function Dib.juego()
    lg.setColor(1, 1, 1)
    lg.draw(Arte.cielo, 0, 0)
    local px = (-floor(G.cam.x * 0.35)) % 640
    lg.draw(Arte.sil, px - 640, 100); lg.draw(Arte.sil, px, 100)
    lg.push()
    local sx, sy = 0, 0
    if Fx.temblor > 0 then sx, sy = floor(sin(tiempo * 70) * 2), floor(cos(tiempo * 60) * 2) end
    lg.translate(-floor(G.cam.x) + sx, sy)
    if Mapa.sucio then Mapa.armarBatch() end
    lg.setColor(1, 1, 1)
    lg.draw(Mapa.batch, 0, 0)
    local x0, x1 = G.cam.x, G.cam.x + W
    -- cajas
    lg.setColor(1, 1, 1)
    for _, c in ipairs(G.cajas) do lg.draw(Arte.tileset, Arte.q[G.zona][11], floor(c.x), floor(c.y)) end
    Items.dibujar(x0, x1)
    Ene.dibujar(x0, x1)
    Jefe.dibujar()
    J.dibujar()
    Proy.dibujar()
    if G.rayo then
        local r = G.rayo
        local a0 = (r.dir > 0) and r.x or G.cam.x
        local a1 = (r.dir > 0) and (G.cam.x + W) or r.x
        local g = r.t / 0.35
        lg.setColor(1, 0.85, 0.2, 0.5 * g); rect(floor(a0), floor(r.y - 8 * g), floor(a1 - a0), floor(16 * g))
        lg.setColor(1, 1, 0.8, g); rect(floor(a0), floor(r.y - 2), floor(a1 - a0), 4)
    end
    Fx.dibujar()
    -- pista arriba del heroe
    if G.pista and G.pistaT and G.pistaT > 0 then
        local s = G.pista
        local w = textoAncho(s) + 8
        local bx = max(G.cam.x + 2, min(G.cam.x + W - w - 2, J.x + J.w / 2 - w / 2))
        local by = max(24, J.y - 22)
        panel(floor(bx), floor(by), w, 11, C.amarillo, C.panel, 0.9)
        texto(s, floor(bx) + 4, floor(by) + 3, 1, C.crema)
    end
    lg.pop()
    Dib.hud()
    -- barra del jefe
    local b = G.jefe
    if b then
        panel(60, 24, W - 120, 15, C.rojo)
        textoCentro(b.d.nombre, 26, 1, C.crema)
        lg.setColor(0.25, 0.1, 0.12); rect(63, 33, W - 126, 4)
        lg.setColor(1, 0.3, 0.3); rect(63, 33, floor((W - 126) * b.vida / b.max), 4)
    end
    if G.banner then
        local a = min(1, G.banner.t * 2)
        color(C.negro, 0.55 * a); rect(0, 74, W, G.banner.s3 and 50 or 40)
        textoCentroSombra(G.banner.s1, 80, 2, C.amarillo)
        textoCentroSombra(G.banner.s2, 96, 1, C.crema)
        if G.banner.s3 then textoCentroSombra(G.banner.s3, 108, 1, C.rosa) end
    end
    if G.muerteT then
        color(C.negro, 0.4); rect(0, 100, W, 30)
        textoCentroSombra("AY! TE GANARON", 106, 2, C.rojo)
    end
    if G.vencidoT then
        textoCentroSombra("JEFE VENCIDO!", 90, 3, C.amarillo)
    end
    if G.pausa then
        color(C.negro, 0.7); rect(0, 0, W, H)
        textoCentroSombra("PAUSA", 28, 3, C.amarillo)
        for i, op in ipairs(PAUSA_OPS) do
            local sel = i == G.pausaSel
            local t = op
            if op == "SONIDO" then t = A.sonido and "SONIDO: SI" or "SONIDO: NO" end
            if op == "LOGROS" then t = G.LG.textoMenu() end   -- (logros)
            -- local y = 58 + (i - 1) * 18   (antes)
            -- local y = 56 + (i - 1) * 16   -- (logros) 5 opciones: un poco mas juntas   (antes)
            -- panel(80, y, 160, 14, sel and C.amarillo or C.oscuro, sel and C.oscuro or C.panel, 0.95)   (antes)
            if op == "FORJA" then t = G.V4.FJ.textoMenu() end   -- (2.0) "FORJA !" si ya puedes fabricar algo
            local y = 52 + (i - 1) * 14   -- (2.0) 6 opciones
            panel(80, y, 160, 12, sel and C.amarillo or C.oscuro, sel and C.oscuro or C.panel, 0.95)
            if sel then
                local bb = floor(tiempo * 4) % 2
                texto(">", 85 + bb, y + 4, 1, C.amarillo); texto("<", 232 - bb, y + 4, 1, C.amarillo)
            end
            textoCentro(t, y + 4, 1, sel and C.amarillo or C.blanco)
        end
        textoCentro("A: SALTAR   B: ATACAR   Y: PODER", 142, 1, C.gris)
        textoCentro("L / R: CAMBIAR DE HEROE", 151, 1, C.gris)
        textoCentro("X: BLOQUE   ABAJO+B: BOMBA   ARRIBA+X: TORRETA", 160, 1, G.V4.CHIP)   -- (2.0)
        textoCentro("VOLVER A LA BANDERA ACOMODA LAS CAJAS", 169, 1, C.gris)
        botones(BOT.pausa, 182)
        G.V4.dibujarAviso(202)   -- (2.0) EVENTO DOOMSDAY: QUEDAN N DIAS
    end
end

-- =====================================================================
-- PANTALLAS: titulo, heroes, mapa, tienda, zona completa, final
-- =====================================================================
function Titulo.abrir()
    G.estado = "titulo"
    Titulo.hay = Partida.hay()
    Titulo.ops = {"JUGAR"}
    if Titulo.hay then Titulo.ops[#Titulo.ops + 1] = "CONTINUAR" end
    Titulo.ops[#Titulo.ops + 1] = "HEROES"
    Titulo.ops[#Titulo.ops + 1] = "LOGROS"   -- (logros)
    Titulo.ops[#Titulo.ops + 1] = "SONIDO"
    Titulo.sel = Titulo.hay and 2 or 1
    Titulo.confirmar = false
    if Titulo.hay then Partida.cargar() else P = Partida.defecto() end
    Titulo.textoRecord = "RECORD: " .. A.record .. " MONEDAS" .. (Titulo.hay and ("   ZONA " .. P.zona .. " DE 5") or "")
    if Son.musica then Son.musica:setPitch(1) end
end
function Titulo.update(dt)
    if IN.rep("arriba") then Titulo.sel = (Titulo.sel - 2) % #Titulo.ops + 1; Titulo.confirmar = false; sonar("menu") end
    if IN.rep("abajo") then Titulo.sel = Titulo.sel % #Titulo.ops + 1; Titulo.confirmar = false; sonar("menu") end
    if IN.pres.a or IN.pres.start then
        local op = Titulo.ops[Titulo.sel]
        sonar("menu")
        if op == "JUGAR" then
            if Titulo.hay and not Titulo.confirmar then Titulo.confirmar = true
            else
                P = Partida.defecto(); Partida.guardar()
                J.heroe = 1
                Juego.empezar(1)
            end
        elseif op == "CONTINUAR" then
            Partida.cargar(); Ruta.abrir()
        elseif op == "HEROES" then
            G.estado = "heroes"; VerHeroes.sel = 1
        elseif op == "LOGROS" then G.LG.pantalla()   -- (logros) la pantalla de LOGROS
        elseif op == "SONIDO" then
            A.sonido = not A.sonido; Son.on = A.sonido; Son.aplicar(); Partida.guardarAjustes()
        end
    end
end
local LOGO1, LOGO2 = "ESCUADRON", "MUTANTE"
local function logo(s, y, t)
    local x = floor((W - textoAncho(s, t)) / 2)
    for i = 1, #s do
        local ch = s:sub(i, i)
        local dy = floor(sin(tiempo * 3 + i * 0.7) * 2)
        texto(ch, x + 2, y + dy + 2, t, C.negro, 0.6)
        texto(ch, x, y + dy, t, COL_HEROE[(i - 1) % 4 + 1])
        x = x + (#glifo(ch)[1] + 1) * t
    end
end
local ESTRELLAS = {}
for i = 1, 40 do ESTRELLAS[i] = {(i * 73) % 320, (i * 37) % 110, i % 5} end
function Titulo.dibujar()
    lg.setColor(1, 1, 1)
    lg.draw(Arte.titulo, 0, 0)
    -- for _, e in ipairs(ESTRELLAS) do   (antes)
    --     lg.setColor(1, 1, 1, 0.4 + 0.6 * abs(sin(tiempo * (1 + e[3] * 0.4) + e[1])))
    --     rect(e[1], e[2], 1, 1)
    -- end
    local E = Titulo.puntos   -- (2.0) OPTIMIZADO: las 40 estrellas en una sola llamada
    if not E then
        E = {}
        for i, e in ipairs(ESTRELLAS) do E[i] = {e[1] + 0.5, e[2] + 0.5, 1, 1, 1, 1} end
        Titulo.puntos = E
    end
    for i, e in ipairs(ESTRELLAS) do E[i][6] = 0.4 + 0.6 * abs(sin(tiempo * (1 + e[3] * 0.4) + e[1])) end
    lg.setColor(1, 1, 1, 1); lg.points(E)
    -- los 4 heroes corren abajo
    for i = 1, 4 do
        local x = (tiempo * 45 + i * 34) % 420 - 50
        local cuadro = (floor(tiempo * 10 + i) % 2 == 0) and "paso1" or "paso2"
        lg.setColor(1, 1, 1)
        Arte.heroe(i, cuadro, x, 222, 1)
        if i == 1 and floor(tiempo * 2) % 3 == 0 then
            local bx = x + 10 + (tiempo * 2 % 1) * 90
            lg.setColor(1, 0.9, 0.3, 0.6); rect(floor(bx), 210, 10, 4)
            lg.setColor(1, 1, 0.85); rect(floor(bx) + 2, 211, 6, 2)
        end
    end
    -- logo
    logo(LOGO1, 8, 4)
    logo(LOGO2, 32, 4)
    color(C.negro, 0.5); rect(110, 56, 100, 13)
    textoCentro("MAXIMOT", 58, 2, C.crema)
    -- opciones
    for i, op in ipairs(Titulo.ops) do
        local sel = i == Titulo.sel
        local t = op
        if op == "SONIDO" then t = A.sonido and "SONIDO: SI" or "SONIDO: NO" end
        if op == "JUGAR" and sel and Titulo.confirmar then t = "SEGURO? A OTRA VEZ" end
        if op == "LOGROS" then t = G.LG.textoMenu() end   -- (logros) "LOGROS  120 PM"
        -- local y = 78 + (i - 1) * 17   (antes)
        -- panel(100, y, 120, 14, sel and C.amarillo or C.oscuro, sel and C.oscuro or C.panel, 0.95)   (antes)
        -- (logros) hasta 5 opciones: un poco mas juntas para que no tapen el RECORD
        -- local y = 76 + (i - 1) * 14   (antes)
        -- panel(100, y, 120, 13, sel and C.amarillo or C.oscuro, sel and C.oscuro or C.panel, 0.95)   (antes)
        if op == "FORJA" then t = G.V4.FJ.textoMenu() end   -- (2.0)
        local y = 75 + (i - 1) * 12   -- (2.0) hasta 6 opciones
        panel(100, y, 120, 11, sel and C.amarillo or C.oscuro, sel and C.oscuro or C.panel, 0.95)
        if sel then
            local b = floor(tiempo * 4) % 2
            -- texto(">", 105 + b, y + 5, 1, C.amarillo); texto("<", 212 - b, y + 5, 1, C.amarillo)   (antes)
            texto(">", 105 + b, y + 3, 1, C.amarillo); texto("<", 212 - b, y + 3, 1, C.amarillo)   -- (2.0) y + 3
        end
        -- textoCentro(t, y + 5, 1, sel and C.amarillo or C.blanco)   (antes)
        textoCentro(t, y + 3, 1, sel and C.amarillo or C.blanco)   -- (2.0) y + 3
    end
    color(C.negro, 0.65); rect(0, 150, W, 11)
    textoCentro(Titulo.textoRecord, 153, 1, C.amarillo)
    if A.gano then textoCentro("GANASTE EL JUEGO! LA ACADEMIA ESTA A SALVO", 164, 1, C.verde) end
    color(C.negro, 0.5); rect(0, 172, W, 12)
    botones(BOT.elegir, 176)
    G.V4.dibujarAviso(189)   -- (2.0) el evento y las novedades
    texto(VERSION, W - 19, 3, 1, C.negro, 0.7); texto(VERSION, W - 20, 2, 1, C.amarillo)
end

function VerHeroes.update(dt)
    if IN.rep("izq") then VerHeroes.sel = (VerHeroes.sel - 2) % 4 + 1; sonar("cambio") end
    if IN.rep("der") or IN.pres.r1 then VerHeroes.sel = VerHeroes.sel % 4 + 1; sonar("cambio") end
    if IN.pres.l1 then VerHeroes.sel = (VerHeroes.sel - 2) % 4 + 1; sonar("cambio") end
    if IN.pres.b or G.esc or IN.pres.a then sonar("menu"); Titulo.abrir() end
end
function VerHeroes.dibujar()
    lg.setColor(1, 1, 1)
    lg.draw(Arte.titulo, 0, 0)
    color(C.negro, 0.45); rect(0, 0, W, H)
    textoCentroSombra("LOS HEROES DE LA ACADEMIA", 8, 2, C.amarillo)
    for i = 1, 4 do
        local x = 40 + (i - 1) * 80
        local sel = i == VerHeroes.sel
        panel(x - 30, 26, 60, 56, sel and COL_HEROE[i] or C.oscuro, C.panel, 0.9)
        lg.setColor(1, 1, 1)
        local salto = sel and floor(abs(sin(tiempo * 5)) * 4) or 0
        Arte.heroe(i, sel and ((floor(tiempo * 8) % 2 == 0) and "paso1" or "paso2") or "parado", x, 72 - salto, 1, 2)
        textoEn(HEROES[i].nombre, x, 75, 1, sel and COL_HEROE[i] or C.gris)
    end
    local h = HEROES[VerHeroes.sel]
    local c = COL_HEROE[VerHeroes.sel]
    panel(20, 90, W - 40, 80, c, C.panel, 0.95)
    textoCentroSombra(h.nombre, 96, 3, c)
    textoCentro(h.info[1], 116, 1, C.crema)
    texto(h.info[2], 34, 128, 1, C.rojo)
    texto(h.info[3], 34, 138, 1, C.amarillo)
    textoCentro(h.info[4], 152, 1, C.cian)
    textoCentro(h.info[5], 160, 1, C.cian)
    textoCentro("EN EL JUEGO CAMBIAS DE HEROE CON L / R", 178, 1, C.blanco)
    botones(BOT.heroes, 196)
end

function Ruta.abrir()
    G.estado = "ruta"
    Ruta.sel = P.zona
    G.pausa = false
    if Son.musica then Son.musica:setPitch(1) end
end
function Ruta.update(dt)
    if IN.rep("arriba") then Ruta.sel = max(1, Ruta.sel - 1); sonar("menu") end
    if IN.rep("abajo") then Ruta.sel = min(P.zona, Ruta.sel + 1); sonar("menu") end
    if IN.pres.a or IN.pres.start then sonar("menu"); Juego.empezar(Ruta.sel)
    elseif IN.pres.x then sonar("menu"); Tienda.abrir()
    elseif IN.pres.b or G.esc then sonar("menu"); Titulo.abrir() end
end
function Ruta.dibujar()
    lg.setColor(1, 1, 1)
    lg.draw(Arte.titulo, 0, 0)
    color(C.negro, 0.5); rect(0, 0, W, H)
    textoCentroSombra("MAPA DE MISIONES", 8, 2, C.amarillo)
    lg.setColor(0.6, 0.4, 0.05); rect(W - 52, 8, 7, 8)
    lg.setColor(1, 0.85, 0.2); rect(W - 51, 8, 5, 7)
    texto(P.monedas, W - 42, 10, 1, C.amarillo)
    for z = 1, 5 do
        local y = 28 + (z - 1) * 29
        local abierta = z <= P.zona
        local sel = z == Ruta.sel
        local Z = ZONAS[z]
        panel(30, y, W - 60, 25, sel and C.amarillo or C.oscuro, sel and C.oscuro or C.panel, 0.95)
        -- cuadrito con los colores de la zona
        color(Z.cielo[2]); rect(36, y + 4, 18, 10)
        color(Z.top); rect(36, y + 14, 18, 3)
        color(Z.suelo); rect(36, y + 17, 18, 4)
        if abierta then
            texto("ZONA " .. z, 60, y + 5, 1, sel and C.amarillo or C.blanco)
            texto(Z.nombre, 60, y + 14, 1, C.crema)
            local jefeN = "JEFE: " .. JEFES[Z.jefe].nombre
            texto(jefeN, W - 36 - textoAncho(jefeN), y + 5, 1, C.rosa)
            if P.completas[z] then texto("COMPLETA!", W - 36 - textoAncho("COMPLETA!"), y + 14, 1, C.verde)
            else texto("NUEVA", W - 36 - textoAncho("NUEVA"), y + 14, 1, C.amarillo) end
        else
            lg.setColor(0.5, 0.5, 0.55); rect(41, y + 9, 8, 6); lg.rectangle("line", 42.5, y + 5.5, 5, 5)
            texto("ZONA " .. z, 60, y + 5, 1, C.gris)
            texto("???  GANA LA ZONA ANTERIOR", 60, y + 14, 1, C.gris)
        end
        if sel then
            local b = floor(tiempo * 4) % 2
            texto(">", 22 + b, y + 10, 1, C.amarillo); texto("<", W - 26 - b, y + 10, 1, C.amarillo)
        end
    end
    botones(BOT.ruta, 182)
    textoCentro("EL ROBAPODER TE ESPERA EN SU TORRE", 196, 1, C.gris)
end

local TIENDA = {
    {id = "cor", nombre = "CORAZON EXTRA", desc = "EMPIEZAS CADA ZONA CON UN CORAZON MAS", precio = {30, 60, 100}},
    {id = "pod", nombre = "PODER RAPIDO", desc = "LA BARRA DE PODER SE LLENA MAS RAPIDO", precio = {25, 50, 80}},
    {id = "vid", nombre = "VIDA EXTRA", desc = "UNA VIDA MAS EN CADA ZONA", precio = {40, 80}},
    {id = "iman", nombre = "IMAN DE MONEDAS", desc = "LAS MONEDAS VUELAN HACIA TI", precio = {35, 70}},
}
function Tienda.abrir() G.estado = "tienda"; Tienda.sel = 1; Tienda.msg = nil end
function Tienda.update(dt)
    if IN.rep("arriba") then Tienda.sel = (Tienda.sel - 2) % #TIENDA + 1; sonar("menu") end
    if IN.rep("abajo") then Tienda.sel = Tienda.sel % #TIENDA + 1; sonar("menu") end
    if IN.pres.a then
        local it = TIENDA[Tienda.sel]
        local nivel = P.mej[it.id]
        local precio = it.precio[nivel + 1]
        if not precio then sonar("no"); Tienda.msg = "YA LO TIENES AL MAXIMO"
        elseif P.monedas < precio then sonar("no"); Tienda.msg = "TE FALTAN MONEDAS"
        else
            P.monedas = P.monedas - precio
            P.mej[it.id] = nivel + 1
            sonar("poder")
            Tienda.msg = "COMPRASTE " .. it.nombre .. "!"
            Partida.guardar()
        end
    elseif IN.pres.b or G.esc then sonar("menu"); Partida.guardar(); Ruta.abrir() end
end
function Tienda.dibujar()
    lg.setColor(1, 1, 1)
    lg.draw(Arte.titulo, 0, 0)
    color(C.negro, 0.55); rect(0, 0, W, H)
    textoCentroSombra("TIENDA DE LA ACADEMIA", 8, 2, C.amarillo)
    lg.setColor(0.6, 0.4, 0.05); rect(W / 2 - 22, 25, 7, 8)
    lg.setColor(1, 0.85, 0.2); rect(W / 2 - 21, 25, 5, 7)
    texto(P.monedas .. " MONEDAS", W / 2 - 11, 27, 1, C.amarillo)
    for i, it in ipairs(TIENDA) do
        local y = 40 + (i - 1) * 30
        local sel = i == Tienda.sel
        local nivel = P.mej[it.id]
        local precio = it.precio[nivel + 1]
        panel(24, y, W - 48, 26, sel and C.amarillo or C.oscuro, sel and C.oscuro or C.panel, 0.95)
        texto(it.nombre, 32, y + 5, 1, sel and C.amarillo or C.blanco)
        texto(it.desc, 32, y + 15, 1, C.gris)
        for k = 1, #it.precio do
            if k <= nivel then color(C.verde) else lg.setColor(0.25, 0.25, 0.3) end
            rect(W - 70 + (k - 1) * 8, y + 5, 6, 5)
        end
        local s = precio and ("$" .. precio) or "MAXIMO"
        texto(s, W - 32 - textoAncho(s), y + 15, 1, precio and (P.monedas >= precio and C.amarillo or C.rojo) or C.verde)
        if sel then
            local b = floor(tiempo * 4) % 2
            texto(">", 16 + b, y + 10, 1, C.amarillo)
        end
    end
    if Tienda.msg then textoCentro(Tienda.msg, 166, 1, C.cian) end
    botones(BOT.tienda, 182)
end

function Dib.completa()
    Dib.juego()
    color(C.negro, 0.7); rect(0, 0, W, H)
    local c = G.completa
    textoCentroSombra("ZONA " .. c.z .. " COMPLETA!", 40, 3, C.amarillo)
    textoCentro(ZONAS[c.z].nombre, 66, 1, C.crema)
    for i = 1, 4 do
        lg.setColor(1, 1, 1)
        Arte.heroe(i, "salto", 100 + (i - 1) * 40, 120 - floor(abs(sin(tiempo * 5 + i)) * 10), 1, 2)
    end
    textoCentro("MONEDAS EN LA ZONA: " .. c.monedas, 136, 1, C.amarillo)
    textoCentro("PREMIO: +" .. c.bono .. " MONEDAS", 146, 1, C.verde)
    textoCentro("ZONA " .. (c.z + 1) .. " ABIERTA: " .. ZONAS[c.z + 1].nombre, 160, 1, C.cian)
    if G.t > 1 then botones(BOT.irTienda, 186) end
end
function Dib.perdiste()
    Dib.juego()
    color(C.negro, 0.75); rect(0, 0, W, H)
    textoCentroSombra("SIN VIDAS!", 60, 3, C.rojo)
    textoCentro("TUS MONEDAS SE QUEDAN GUARDADAS", 96, 1, C.crema)
    textoCentro("COMPRA CORAZONES EN LA TIENDA", 108, 1, C.amarillo)
    textoCentro("Y VUELVE A INTENTARLO!", 118, 1, C.amarillo)
    if G.t > 1 then botones(BOT.perdiste, 160) end
end
function Dib.final()
    lg.setColor(1, 1, 1)
    lg.draw(Arte.titulo, 0, 0)
    for k = 1, 40 do
        local a = k * 0.6 + tiempo
        local r = 30 + (k * 7 + tiempo * 40) % 120
        color(COL_HEROE[k % 4 + 1]); rect(160 + cos(a) * r, 100 + sin(a) * r * 0.6, 2, 2)
    end
    color(C.negro, 0.55); rect(0, 48, W, 24); rect(0, 160, W, 26)
    textoCentroSombra("GANASTE!", 20, 4, C.amarillo)
    textoCentro("EL ROBAPODER SE APAGO PARA SIEMPRE", 52, 1, C.crema)
    textoCentro("Y TODOS LOS PODERES VOLVIERON A SU DUENO", 62, 1, C.crema)
    for i = 1, 4 do
        lg.setColor(1, 1, 1)
        Arte.heroe(i, "salto", 85 + (i - 1) * 50, 140 - floor(abs(sin(tiempo * 4 + i)) * 14), 1, 2)
        textoEn(HEROES[i].nombre, 85 + (i - 1) * 50, 146, 1, COL_HEROE[i])
    end
    textoCentro("LA ACADEMIA MAXIMOT ESTA A SALVO!", 164, 1, C.verde)
    textoCentro("MONEDAS DE TODA LA AVENTURA: " .. P.total, 176, 1, C.amarillo)
    if G.t > 3 then botones(BOT.seguir, 196) end
end

-- =====================================================================
-- LOVE
-- =====================================================================
function love.load()
    lg.setDefaultFilter("nearest", "nearest")
    lg.setLineStyle("rough")
    love.mouse.setVisible(false)
    canvas = lg.newCanvas(W, H)
    canvas:setFilter("nearest", "nearest")
    crearFuente()
    Son.cargar()
    Partida.cargarAjustes()
    Arte.crear()
    Mapa.batch = lg.newSpriteBatch(Arte.tileset, 7000, "dynamic")
    Titulo.abrir()
    Son.aplicar()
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
    if k == "escape" then
        if G.estado == "titulo" then love.event.quit() else G.escPend = true end
    end
end

function love.update(dt)
    tiempo = tiempo + dt
    IN.leer(dt)
    G.esc = G.escPend or false
    G.escPend = false
    if IN.salir then
        if P and Partida.hay() then Partida.guardar() end
        love.event.quit(); return
    end
    G.t = (G.t or 0) + dt
    local e = G.estado
    if e == "titulo" then Titulo.update(dt)
    elseif e == "heroes" then VerHeroes.update(dt)
    elseif e == "ruta" then Ruta.update(dt)
    elseif e == "tienda" then Tienda.update(dt)
    elseif e == "juego" then Juego.update(dt)
    elseif e == "completa" then
        Fx.update(min(dt, 1 / 30))
        if G.t > 1 and (IN.pres.a or IN.pres.start) then sonar("menu"); Tienda.abrir() end
    elseif e == "perdiste" then
        if G.t > 1 then
            if IN.pres.a or IN.pres.start then sonar("menu"); Juego.empezar(G.zona)
            elseif IN.pres.b or G.esc then sonar("menu"); Ruta.abrir() end
        end
    elseif e == "final" then
        if G.t > 3 and (IN.pres.a or IN.pres.start) then sonar("menu"); Titulo.abrir() end
    end
end

function love.draw()
    lg.setCanvas(canvas)
    lg.clear(0, 0, 0, 1)
    lg.setColor(1, 1, 1)
    local e = G.estado
    if e == "titulo" then Titulo.dibujar()
    elseif e == "heroes" then VerHeroes.dibujar()
    elseif e == "ruta" then Ruta.dibujar()
    elseif e == "tienda" then Tienda.dibujar()
    elseif e == "juego" then Dib.juego()
    elseif e == "completa" then Dib.completa()
    elseif e == "perdiste" then Dib.perdiste()
    elseif e == "final" then Dib.final()
    elseif e == "ddcine" and G.V4.cine then G.V4.dibujarCine(G.V4.cine)   -- (2.0) la escena del DOOMSDAY
    end
    lg.setCanvas()
    lg.clear(0, 0, 0, 1)
    lg.setColor(1, 1, 1, 1)
    lg.draw(canvas, offX, offY, 0, escala, escala)
end

function love.quit()
    if P and Partida.hay() then Partida.guardar() end
end

-- =====================================================================
-- (texturas) (idea de Maximo) TEXTURAS NUEVAS (todo se hornea UNA vez; nada cuesta por cuadro)
--   * TIERRA: antes cada cuadro de tierra era igual. Ahora hay 3 dibujos de tierra y 2 de pasto, con
--     grano, piedritas con luz y sombra, grietas con su orilla clara y raices. Cada lugar escoge su dibujo
--     con una semilla fija (no parpadea). Van en el mismo tileset y el mismo SpriteBatch.
--   * PERSONAJES Y ROBOTS: cada sprite lleva luz arriba a la izquierda y sombra abajo a la derecha.
--   * FONDOS: las siluetas de atras llevan grano y ventanitas de ladrillo (multiplicado una vez).
-- =====================================================================
G.TEX = {}
function G.TEX.hash(x, y) return (x * 92821 + y * 68917 + (x * y) % 13 * 7919) % 997 end
-- luz y sombra para los sprites hechos con letras (antes del contorno)
function G.TEX.sombrear(d, w, h)
    local function op(x, y)
        if x < 0 or y < 0 or x >= w or y >= h then return false end
        local _, _, _, a = d:getPixel(x, y)
        return a > 0
    end
    local luz, sombra = {}, {}
    for y = 0, h - 1 do
        for x = 0, w - 1 do
            if op(x, y) then
                if not op(x - 1, y) or not op(x, y - 1) then luz[#luz + 1] = x; luz[#luz + 1] = y
                elseif not op(x + 1, y) or not op(x, y + 1) then sombra[#sombra + 1] = x; sombra[#sombra + 1] = y end
            end
        end
    end
    for i = 1, #luz, 2 do
        local r, g, b, a = d:getPixel(luz[i], luz[i + 1])
        d:setPixel(luz[i], luz[i + 1], min(1, r * 1.15 + 0.03), min(1, g * 1.15 + 0.03), min(1, b * 1.15 + 0.03), a)
    end
    for i = 1, #sombra, 2 do
        local r, g, b, a = d:getPixel(sombra[i], sombra[i + 1])
        d:setPixel(sombra[i], sombra[i + 1], r * 0.78, g * 0.78, b * 0.8, a)
    end
end
-- el tileset con 3 columnas mas: 12 y 13 = otra tierra, 14 = otro pasto
G.TEX.tiles = Arte.tiles
function Arte.tiles()
    G.TEX.tiles()
    local viejo = Arte.tileset
    -- local N = 14   (antes)
    local N = 15   -- (2.0) 15 = BLOQUE DE PIEDRA
    local cv = lg.newCanvas(16 * N, 16 * 5)
    cv:setFilter("nearest", "nearest")
    -- la calcomania: negro y blanco con transparencia (sirve para las 5 zonas)
    local d = love.image.newImageData(16 * N, 16)
    local function px(x, y, blanco, a)
        if x < 0 or y < 0 or x >= 16 * N or y >= 16 then return end
        local v = blanco and 1 or 0
        d:setPixel(x, y, v, v, v, a)
    end
    for _, col in ipairs({0, 1, 11, 12, 13}) do
        local ox = col * 16
        local y0 = (col == 0 or col == 13) and 5 or 0   -- en el pasto solo la tierra de abajo
        for y = y0, 15 do
            for x = 0, 15 do
                local h = G.TEX.hash(ox + x, y + col * 5)
                if h % 9 == 0 then px(ox + x, y, false, 0.2)
                elseif h % 13 == 0 then px(ox + x, y, true, 0.12) end
            end
        end
    end
    -- tierra 2 (col 12): dos piedritas y una grieta
    local o = 11 * 16
    for _, p in ipairs({{3, 3}, {10, 11}}) do
        px(o + p[1], p[2], true, 0.4); px(o + p[1] + 1, p[2], true, 0.22)
        px(o + p[1], p[2] + 1, true, 0.15); px(o + p[1] + 1, p[2] + 1, false, 0.25)
        px(o + p[1] + 2, p[2] + 1, false, 0.4); px(o + p[1] + 1, p[2] + 2, false, 0.4); px(o + p[1] + 2, p[2] + 2, false, 0.3)
    end
    for _, p in ipairs({{8, 4}, {9, 4}, {10, 5}, {11, 5}, {12, 6}}) do px(o + p[1], p[2], false, 0.5); px(o + p[1], p[2] + 1, true, 0.18) end
    -- tierra 3 (col 13): raicitas y una conchita
    o = 12 * 16
    for _, p in ipairs({{2, 2}, {3, 3}, {3, 4}, {4, 5}, {6, 5}, {5, 6}, {12, 1}, {12, 2}, {11, 3}}) do px(o + p[1], p[2], false, 0.42) end
    for _, p in ipairs({{7, 11}, {8, 10}, {9, 10}, {10, 11}, {8, 12}, {9, 12}}) do px(o + p[1], p[2], true, 0.25) end
    px(o + 9, 11, false, 0.3)
    -- pasto 2 (col 14): florecitas y una piedrita
    o = 13 * 16
    px(o + 4, 0, true, 0.6); px(o + 11, 1, true, 0.5)
    px(o + 7, 9, true, 0.35); px(o + 8, 10, false, 0.35); px(o + 9, 10, false, 0.25)
    local calco = lg.newImage(d)
    calco:setFilter("nearest", "nearest")
    lg.push("all")
    lg.origin()
    lg.setCanvas(cv)
    lg.clear(0, 0, 0, 0)
    lg.setColor(1, 1, 1, 1)
    lg.draw(viejo, 0, 0)
    for z = 1, 5 do
        local oy = (z - 1) * 16
        lg.draw(viejo, lg.newQuad(16, oy, 16, 16, viejo:getWidth(), viejo:getHeight()), 11 * 16, oy)
        lg.draw(viejo, lg.newQuad(16, oy, 16, 16, viejo:getWidth(), viejo:getHeight()), 12 * 16, oy)
        lg.draw(viejo, lg.newQuad(0, oy, 16, 16, viejo:getWidth(), viejo:getHeight()), 13 * 16, oy)
        lg.draw(calco, 0, oy)
        -- (2.0) BLOQUE DE PIEDRA: ladrillos con luz arriba y sombra abajo
        lg.setColor(0.24, 0.2, 0.18); rect(224, oy, 16, 16)
        for f = 0, 2 do
            for c = -1, 2 do
                local x1, x2 = max(225, 225 + c * 7 + (f % 2) * 4), min(239, 225 + c * 7 + (f % 2) * 4 + 6)
                if x2 > x1 then
                    local v = 1 - ((c * 3 + f * 5) % 4) * 0.06
                    lg.setColor(0.66 * v, 0.6 * v, 0.52 * v); rect(x1, oy + 1 + f * 5, x2 - x1, 4)
                    lg.setColor(0.82 * v, 0.76 * v, 0.66 * v); rect(x1, oy + 1 + f * 5, x2 - x1, 1)
                    lg.setColor(0.45 * v, 0.4 * v, 0.34 * v); rect(x1, oy + 4 + f * 5, x2 - x1, 1)
                end
            end
        end
        lg.setColor(1, 1, 1, 1)
    end
    lg.setCanvas()
    lg.pop()
    Arte.tileset = cv
    for z = 1, 5 do
        for k = 1, N do Arte.q[z][k] = lg.newQuad((k - 1) * 16, (z - 1) * 16, 16, 16, 16 * N, 16 * 5) end
    end
    viejo:release()
end
-- cada lugar escoge su dibujo (siempre el mismo para el mismo lugar)
function G.TEX.variante(k, tx, ty)
    if k == 2 then
        local h = G.TEX.hash(tx, ty) % 5
        if h == 1 then return 12 elseif h == 3 then return 13 end
    elseif k == 1 then
        if G.TEX.hash(tx, 3) % 3 == 0 then return 14 end
    end
    return k
end
-- los fondos de cada zona: grano y ventanitas en las siluetas (se multiplica una sola vez)
G.TEX.fondo = Arte.fondoZona
function Arte.fondoZona(z)
    G.TEX.fondo(z)
    if not G.TEX.grano then
        local f = love.image.newImageData(640, 140)
        for y = 0, 139 do
            for x = 0, 639 do
                local h = G.TEX.hash(x + 3, y + 11)
                local v = 1
                if h % 6 == 0 then v = 0.88 elseif h % 29 == 0 then v = 0.74 end
                if y % 5 == 4 then v = v * 0.94 end
                f:setPixel(x, y, v, v, v, 1)
            end
        end
        G.TEX.grano = lg.newImage(f)
    end
    lg.push("all")
    lg.origin()
    lg.setCanvas(Arte.sil)
    lg.setColor(1, 1, 1, 1)
    lg.setBlendMode("multiply", "premultiplied")
    lg.draw(G.TEX.grano, 0, 0)
    lg.setCanvas()
    lg.pop()
end
-- (texturas) fin

-- =====================================================================
-- (logros) (idea de Maximo) LOGROS: GANA PUNTOS MAXIMOT
--   El modulo comun es logros.lua (el mismo en todos los juegos). Aqui esta la lista de
--   ESCUADRON MUTANTE y donde se ganan. Todo vive en G.LG y G.LGX (no gasta locales).
-- =====================================================================
G.LGX = {usados = {}}
G.LGX.LISTA = {
    -- robots
    {id = "robot_1",       nombre = "PRIMER ROBOT",       txt = "DETEN A TU PRIMER ROBOT",          pts = 10,  cuenta = "robots", meta = 1},
    {id = "robots_100",    nombre = "PATRULLA ESCOLAR",   txt = "DETEN 100 ROBOTS",                 pts = 25,  cuenta = "robots", meta = 100},
    {id = "robots_500",    nombre = "TERROR DE LOS ROBOTS", txt = "DETEN 500 ROBOTS",               pts = 50,  cuenta = "robots", meta = 500},
    {id = "congelar",      nombre = "CUBO DE HIELO",      txt = "CONGELA A UN ROBOT",               pts = 10},
    {id = "romper_1",      nombre = "ROMPEBLOQUES",       txt = "ROMPE UN BLOQUE ROTO",             pts = 10,  cuenta = "romper", meta = 1},
    {id = "romper_50",     nombre = "DEMOLEDOR",          txt = "ROMPE 50 BLOQUES ROTOS",           pts = 25,  cuenta = "romper", meta = 50},
    {id = "boton",         nombre = "PUERTA ABIERTA",     txt = "PRENDE UN BOTON CON UN RAYO",      pts = 10},
    -- los poderes (Y) de cada alumno
    {id = "super_rayo",    nombre = "SUPER RAYO",         txt = "USA EL SUPER RAYO DE CHISPA",      pts = 10},
    {id = "puente",        nombre = "PUENTE DE HIELO",    txt = "USA EL PUENTE DE HIELO DE NIEVE",  pts = 10},
    {id = "terremoto",     nombre = "TERREMOTO",          txt = "USA EL TERREMOTO DE ROCO",         pts = 10},
    {id = "teleport",      nombre = "TELETRANSPORTE",     txt = "TELETRANSPORTATE CON LUNA",        pts = 10},
    {id = "equipo",        nombre = "TRABAJO EN EQUIPO",  txt = "JUEGA CON LOS 4 ALUMNOS",          pts = 10},
    -- jefes
    {id = "jefe_topo",     nombre = "ADIOS TOPO",         txt = "VENCE AL TOPO MECANICO",           pts = 25},
    {id = "jefe_avispa",   nombre = "SIN AGUIJON",        txt = "VENCE A LA AVISPA DE LATA",        pts = 25},
    {id = "jefe_golem",    nombre = "CHATARRA",           txt = "VENCE AL GOLEM DE CHATARRA",       pts = 50},
    {id = "jefe_cangrejo", nombre = "CONCHA ROTA",        txt = "VENCE AL CANGREJO DE ACERO",       pts = 50},
    {id = "jefe_robapoder", nombre = "PODERES DEVUELTOS", txt = "VENCE AL ROBAPODER",               pts = 50},
    -- avance
    {id = "zona_1",        nombre = "PRIMERA ZONA",       txt = "TERMINA UNA ZONA",                 pts = 10},
    {id = "academia",      nombre = "ACADEMIA A SALVO",   txt = "GANA EL JUEGO",                    pts = 100},
    -- monedas y tienda
    {id = "monedas_100",   nombre = "MESADA",             txt = "JUNTA 100 MONEDAS",                pts = 10,  cuenta = "monedas", meta = 100},
    {id = "monedas_1000",  nombre = "AHORRADOR",          txt = "JUNTA 1000 MONEDAS",               pts = 25,  cuenta = "monedas", meta = 1000},
    {id = "monedas_5000",  nombre = "TESORO DE LA ACADEMIA", txt = "JUNTA 5000 MONEDAS",            pts = 50,  cuenta = "monedas", meta = 5000},
    {id = "mejora_1",      nombre = "PRIMERA COMPRA",     txt = "COMPRA UNA MEJORA",                pts = 10},
    {id = "mejoras_todas", nombre = "ALUMNO ESTRELLA",    txt = "TODAS LAS MEJORAS AL MAXIMO",      pts = 100},
    {id = "estrella",      nombre = "INVENCIBLE",         txt = "AGARRA UNA ESTRELLA",              pts = 10},
    -- secretos
    -- (2.0) DOOMSDAY, FORJA, COFRES y BLOQUES
    {id = "choque",        nombre = "CHOQUE DE PLANETAS", txt = "MIRA COMO CHOCAN LOS PLANETAS",    pts = 25},
    {id = "jefe_rey",      nombre = "ADIOS REY DEL FIN",  txt = "VENCE AL REY DEL FIN",             pts = 50},
    {id = "forja_1",       nombre = "PRIMERA FORJA",      txt = "FABRICA ALGO EN LA FORJA",         pts = 10,  meta = 1},
    {id = "forja_10",      nombre = "CLASE DE TALLER",    txt = "FABRICA 10 COSAS EN LA FORJA",     pts = 25,  meta = 10},
    {id = "armadura_ds",   nombre = "ARMADURA DEL FIN",   txt = "FABRICA LA ARMADURA DOOMSITA",     pts = 50},
    {id = "cofre_ds",      nombre = "COFRE DEL FIN",      txt = "ABRE UN COFRE DOOMSITA",           pts = 25},
    {id = "torre_bloques", nombre = "ARQUITECTO",         txt = "HAZ UNA TORRE DE 4 BLOQUES",       pts = 25, secreto = true},
    {id = "robado",        nombre = "LADRON DE PODERES",  txt = "EL ROBAPODER TE ROBO UN PODER",    pts = 10,  secreto = true},
    {id = "sin_caer",      nombre = "SIN UN RASPON",      txt = "TERMINA UNA ZONA SIN PERDER VIDA", pts = 50,  secreto = true},
    {id = "perdiste",      nombre = "A LA ENFERMERIA",    txt = "PIERDE TODAS LAS VIDAS",           pts = 10,  secreto = true},
}
-- cada robot que se detiene
G.LGX.morir = Ene.morir
function Ene.morir(e)
    local vivo = e.vivo
    G.LGX.morir(e)
    if vivo and G.LG then G.LG.sumar("robots", 1) end
end
G.LGX.congelar = Ene.congelar
function Ene.congelar(e)
    G.LGX.congelar(e)
    if G.LG then G.LG.ganar("congelar") end
end
G.LGX.romper = Mapa.romper
function Mapa.romper(tx, ty)
    G.LGX.romper(tx, ty)
    if G.LG then G.LG.sumar("romper", 1) end
end
G.LGX.boton = Mapa.boton
function Mapa.boton(tx, ty)
    G.LGX.boton(tx, ty)
    if G.LG then G.LG.ganar("boton") end
end
-- los poderes de cada alumno
G.LGX.superRayo, G.LGX.puente, G.LGX.terremoto, G.LGX.teleport = J.superRayo, J.puenteHielo, J.terremoto, J.teleport
function J.superRayo(...) if G.LG then G.LG.ganar("super_rayo") end; return G.LGX.superRayo(...) end
function J.puenteHielo(...) if G.LG then G.LG.ganar("puente") end; return G.LGX.puente(...) end
function J.terremoto(...) if G.LG then G.LG.ganar("terremoto") end; return G.LGX.terremoto(...) end
function J.teleport(...)
    local ok = G.LGX.teleport(...)
    if ok and G.LG then G.LG.ganar("teleport") end
    return ok
end
-- los jefes
G.LGX.jefeDanar = Jefe.danar
function Jefe.danar(n, fuente, desdeX)
    local b = G.jefe
    local antes = b and b.muerto
    local r = G.LGX.jefeDanar(n, fuente, desdeX)
    if b and b.muerto and not antes and G.LG then G.LG.ganar("jefe_" .. b.tipo) end
    return r
end
-- una zona sin perder vida
G.LGX.empezar = Juego.empezar
function Juego.empezar(z)
    G.LGX.cayo = false
    return G.LGX.empezar(z)
end
G.LGX.muerte = Juego.muerte
function Juego.muerte()
    G.LGX.cayo = true
    return G.LGX.muerte()
end
G.LGX.ganarZona = Juego.ganarZona
function Juego.ganarZona()
    G.LGX.ganarZona()
    if G.LG then
        G.LG.ganar("zona_1")
        if not G.LGX.cayo then G.LG.ganar("sin_caer") end
    end
end
-- cada medio segundo: lo que el juego ya guarda
function G.LGX.revisar()
    local LG = G.LG
    if not P or not P.mej then return end
    -- las monedas que juntas (P.total crece en cada partida; si empieza otra se vuelve a contar desde ahi)
    local t = P.total or 0
    if G.LGX.P == P and t > (G.LGX.total or 0) then LG.sumar("monedas", t - G.LGX.total) end
    G.LGX.P, G.LGX.total = P, t
    if G.estado == "juego" then G.LGX.usados[J.heroe] = true end
    local n = 0
    for k = 1, 4 do if G.LGX.usados[k] then n = n + 1 end end
    if n >= 4 then LG.ganar("equipo") end
    if P.gano or (A and A.gano) then LG.ganar("academia") end
    local una, todas = false, true
    for _, it in ipairs(TIENDA) do
        local v = P.mej[it.id] or 0
        if v > 0 then una = true end
        if v < #it.precio then todas = false end
    end
    if una then LG.ganar("mejora_1") end
    if todas then LG.ganar("mejoras_todas") end
    if (J.estrella or 0) > 0 then LG.ganar("estrella") end
    if G.estado == "juego" then
        for k = 1, 4 do if (G.robados[k] or 0) > 0 then LG.ganar("robado") end end
    end
    if G.estado == "perdiste" then LG.ganar("perdiste") end
    if G.V4 then G.V4.revisarLogros(LG) end   -- (2.0) FORJA
end
-- el fondo de la pantalla de LOGROS: el del titulo (la academia de noche y los 4 alumnos corriendo)
function G.LGX.fondo()
    lg.setColor(1, 1, 1)
    lg.draw(Arte.titulo, 0, 0)
    for _, e in ipairs(ESTRELLAS) do
        lg.setColor(1, 1, 1, 0.4 + 0.6 * abs(sin(tiempo * (1 + e[3] * 0.4) + e[1])))
        rect(e[1], e[2], 1, 1)
    end
    for i = 1, 4 do
        local x = (tiempo * 45 + i * 34) % 420 - 50
        local cuadro = (floor(tiempo * 10 + i) % 2 == 0) and "paso1" or "paso2"
        lg.setColor(1, 1, 1)
        Arte.heroe(i, cuadro, x, 222, 1)
    end
end
G.LG = require("logros")
G.LG.iniciar({
    juego = "escuadronmutante", ancho = W, alto = H,
    lista = G.LGX.LISTA,
    fondo = G.LGX.fondo,
    actualizarFondo = function(dt) tiempo = tiempo + dt end,   -- los alumnos siguen corriendo
    revisar = G.LGX.revisar,
    sonarMenu = function() sonar("menu") end,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.oscuro},
})
G.LG.enganchar()
-- (la opcion LOGROS esta en Titulo.abrir y en PAUSA_OPS)
-- (logros) fin
-- =====================================================================
-- (2.0) ACTUALIZACION 2.0 "DOOMSDAY: CHOQUE DE PLANETAS"  (ideas de Maximo)
--   * DOOMSDAY (por tiempo limitado, hasta el 28 de febrero de 2027): cada 5 a 9 minutos de juego dos
--     planetas CHOCAN y el REY DEL FIN (mascara de metal y traje azul) se lleva al escuadron al
--     PLANETA ROTO (lugar nuevo): 50 segundos de lluvia de pedazos con robots mas fuertes y al final
--     la pelea contra el REY. Suelta DOOMSITA y regresas justo a donde estabas.
--   * LA FORJA (forja.lua): con DOOMSITA, MONEDAS y CHIPS DE ROBOT fabricas armas, armaduras, bombas,
--     BLOQUES que pones donde quieras y TORRETAS. Esta en el TITULO, la PAUSA, el MAPA (Y) y la TIENDA (X).
--   * COFRES de MADERA, HIERRO, ORO y DOOMSITA. DRON DOOMSITA (zonas 3, 4 y 5).
--   * OPTIMIZADO: el mapa solo manda a dibujar las columnas que se ven, la barra de arriba se hornea y
--     solo se vuelve a hacer cuando cambia, las estrellas van en una sola llamada.
--   Todo vive en G.V4 (no gasta locales). La DOOMSITA se guarda en ajustes.lua (A): no se pierde al
--   empezar otra partida.
-- =====================================================================
G.V4 = {
    EV = require("evento"),
    dd = {activo = false}, ddT = 0, ddProx = 300 + love.math.random(0, 240),
    cofres = {}, bloques = {}, torres = {}, bombas = {}, escT = 0, congT = 0,
    cache = {}, hud = {},
    CHIP = {0.45, 1, 0.75}, DS = {0.75, 0.3, 1}, PIEDRA = {0.62, 0.55, 0.46},
}
-- los ajustes guardados: campos nuevos (los viejos los toman en 0)
G.V4.ajustesBase = Partida.cargarAjustes
function Partida.cargarAjustes()
    G.V4.ajustesBase()
    A.doomsita, A.doomsdays, A.reyesFin = tonumber(A.doomsita) or 0, tonumber(A.doomsdays) or 0, tonumber(A.reyesFin) or 0
end
function G.V4.sumarDS(n) A.doomsita = min(999, A.doomsita + n) end

-- ---------------------------------------------------------------- COFRES: textura horneada UNA vez
-- o orilla, L tapa clara, S brillo, W madera, G veta, B fleje, R remache, K candado, k cerradura
G.V4.PAL_COFRE = {
    {o = {0.16, 0.09, 0.04}, L = {0.82, 0.57, 0.28}, S = {1, 0.95, 0.8}, W = {0.62, 0.38, 0.16}, G = {0.42, 0.24, 0.09},
     B = {0.52, 0.55, 0.6}, R = {0.88, 0.9, 0.95}, K = {1, 0.82, 0.2}, k = {0.35, 0.22, 0.05}},   -- MADERA
    {o = {0.1, 0.08, 0.08}, L = {0.62, 0.47, 0.32}, S = {1, 1, 1}, W = {0.46, 0.33, 0.22}, G = {0.3, 0.2, 0.12},
     B = {0.38, 0.43, 0.53}, R = {0.78, 0.84, 0.95}, K = {0.85, 0.88, 0.95}, k = {0.15, 0.15, 0.2}},   -- HIERRO
    {o = {0.2, 0.1, 0.02}, L = {0.62, 0.25, 0.18}, S = {1, 1, 0.8}, W = {0.45, 0.15, 0.12}, G = {0.3, 0.08, 0.07},
     B = {0.95, 0.72, 0.15}, R = {1, 0.95, 0.55}, K = {1, 0.2, 0.3}, k = {0.5, 0.05, 0.1}},   -- ORO
    {o = {0.04, 0.01, 0.06}, L = {0.32, 0.13, 0.42}, S = {1, 0.85, 1}, W = {0.18, 0.07, 0.25}, G = {0.1, 0.03, 0.14},
     B = {0.7, 0.2, 1}, R = {1, 0.65, 1}, K = {1, 0.15, 0.3}, k = {1, 0.8, 0.85}},   -- DOOMSITA
}
G.V4.NOMBRE_COFRE = {"MADERA", "HIERRO", "ORO", "DOOMSITA"}
G.V4.DIB_COFRE = {   -- 14 x 11: la tapa son las filas 1-5 y el cuerpo las 6-11
    {".oooooooooooo.", "oSLLLLLLLLLLLo", "oLWGWWWWGWWWLo", "oLWWWGWWWWGWLo", "oBBBBBKKBBBBBo", "oRWWWWKkWWWWRo",
     "oBWGWWKKWWGWBo", "oBWWWGWWWWWWBo", "oBWWWWWWGWWWBo", "oRGWWWWWWWWGRo", "oooooooooooooo"},
    {".oooooooooooo.", "oLSLLLLLLLLLLo", "oLWWGWWWWWGWLo", "oLGWWWWGWWWWLo", "oBBBBBKKBBBBBo", "oRWGWWKkWWWWRo",
     "oBWWWWKKWGWWBo", "oBGWWWWWWWWGBo", "oBWWWGWWWWWWBo", "oRWWWWWGWWWWRo", "oooooooooooooo"},
}
function G.V4.hornearCofres()
    local V4 = G.V4
    local d = love.image.newImageData(56, 11)
    for t = 1, 4 do
        local pal, dib = V4.PAL_COFRE[t], V4.DIB_COFRE[(t % 2) + 1]
        for y = 1, 11 do
            local fila = dib[y]
            for x = 1, 14 do
                local c = pal[fila:sub(x, x)]
                if c then d:setPixel((t - 1) * 14 + x - 1, y - 1, c[1], c[2], c[3], 1) end
            end
        end
    end
    V4.imgCofre = lg.newImage(d)
    V4.imgCofre:setFilter("nearest", "nearest")
    V4.qCofre, V4.qTapa, V4.qCuerpo = {}, {}, {}
    for t = 1, 4 do
        V4.qCofre[t] = lg.newQuad((t - 1) * 14, 0, 14, 11, 56, 11)
        V4.qTapa[t] = lg.newQuad((t - 1) * 14, 0, 14, 5, 56, 11)
        V4.qCuerpo[t] = lg.newQuad((t - 1) * 14, 5, 14, 6, 56, 11)
    end
end
-- busca un lugar con piso firme y aire arriba cerca de la columna tx (para no dejar cofres flotando)
function G.V4.ponerCofre(tipo, tx)
    for d = 0, 12 do
        for s = -1, 1, 2 do
            local c = tx + d * s
            if c > 1 and c < Mapa.w - 1 and Mapa.get(c, 12) == T.SUELO and Mapa.get(c, 11) == 0 and Mapa.get(c, 10) == 0 then
                local libre1 = true
                for _, k in ipairs(G.cajas) do if abs(k.x - c * TS) < 20 then libre1 = false end end
                for _, k in ipairs(G.banderas) do if abs(k.x - c * TS) < 16 then libre1 = false end end
                for _, k in ipairs(G.V4.cofres) do if abs(k.x - c * TS) < 20 then libre1 = false end end
                if libre1 then
                    local cf = {x = c * TS + 1, y = 12 * TS - 11, w = 14, h = 11, tipo = tipo, abierto = false, t = 0}
                    G.V4.cofres[#G.V4.cofres + 1] = cf
                    return cf
                end
            end
        end
    end
end
function G.V4.abrirCofre(cf)
    local V4 = G.V4
    cf.abierto, cf.t = true, 0
    local cx, cy = cf.x + 7, cf.y + 2
    local mon, ch, ds = 0, 0, 0
    if cf.tipo == 1 then mon, ch = rnd(5, 8), rnd(1, 2)
    elseif cf.tipo == 2 then mon, ch = rnd(8, 12), rnd(2, 3)
    elseif cf.tipo == 3 then mon, ch = rnd(13, 18), rnd(3, 4); if rnd() < 0.3 then ds = 1 end
    else mon, ch, ds = rnd(6, 10), rnd(3, 5), rnd(4, 6) end
    for _ = 1, mon do Items.soltar(cx - 4 + rnd(-6, 6), cy - 12) end
    V4.FJ.agregar("chips", ch)
    if ds > 0 then V4.sumarDS(ds) end
    Partida.guardar()
    if cf.tipo == 4 then
        Fx.chispas(cx, cy, V4.DS, 20, 110)
        Fx.texto("+" .. ds .. " DOOMSITA", cx, cy - 30, C.rosa)
        if G.LG then G.LG.ganar("cofre_ds") end
        sonar("bandera")
    else
        Fx.chispas(cx, cy, C.amarillo, 12, 90)
        sonar("poder")
    end
    Fx.texto("COFRE DE " .. V4.NOMBRE_COFRE[cf.tipo] .. "!", cx, cy - 12, C.amarillo)
    Fx.texto("+" .. ch .. " CHIPS" .. ((ds > 0 and cf.tipo ~= 4) and " +1 DOOMSITA" or ""), cx, cy - 21, V4.CHIP)
end
function G.V4.dibujarCofres()
    local V4 = G.V4
    local fx = G.cam.x
    for _, cf in ipairs(V4.cofres) do
        if cf.x + 20 > fx and cf.x - 20 < fx + W then
            local x, y, t = cf.x, cf.y, cf.tipo
            if not cf.abierto then
                if t == 4 then lg.setColor(0.8, 0.25, 1, 0.2 + 0.1 * sin(tiempo * 5)); lg.circle("fill", x + 7, y + 6, 12) end
                lg.setColor(1, 1, 1, 1)
                lg.draw(V4.imgCofre, V4.qCofre[t], x, y)
                if floor(tiempo * 2 + x) % 5 == 0 then lg.setColor(1, 1, 1, 0.85); rect(x + 1 + floor(tiempo * 12) % 12, y + 1, 1, 1) end
            else
                local p = min(1, cf.t)
                local a = (p > 0.7) and (1 - (p - 0.7) / 0.3) * 0.6 + 0.4 or 1
                if p < 1 then
                    lg.setBlendMode("add")
                    if t == 4 then lg.setColor(0.8, 0.25, 1, (1 - p) * 0.45) else lg.setColor(1, 0.85, 0.3, (1 - p) * 0.45) end
                    lg.polygon("fill", x + 3, y + 5, x + 11, y + 5, x + 16, y - 16, x - 2, y - 16)
                    lg.setBlendMode("alpha")
                end
                lg.setColor(1, 1, 1, a)
                lg.draw(V4.imgCofre, V4.qCuerpo[t], x, y + 5)
                lg.draw(V4.imgCofre, V4.qTapa[t], x, y + 5, -min(1, p * 3) * 1.9, 1, 1, 0, 5)
            end
        end
    end
end
-- ---------------------------------------------------------------- BLOQUES, TORRETAS y BOMBAS (botones X y B)
T.BLOQUE = 10
SOLIDO[10] = true
G.V4.VIDA_BLOQUE = 30   -- se deshacen solos: asi nunca tapan el camino
function G.V4.ponerBloque()
    local V4 = G.V4
    local tx, ty
    if J.suelo or J.coyote > 0 then   -- coyote: a muchos cuadros por segundo "suelo" parpadea
        tx = floor((J.dir > 0 and (J.x + J.w + 3) or (J.x - 4)) / TS)
        ty = floor((J.y + J.h - 1) / TS)
        if Mapa.get(tx, ty) ~= 0 then ty = ty - 1 end   -- ya hay algo: va encima (para hacer escaleras)
    else
        tx = floor((J.x + J.w / 2) / TS)                 -- en el aire: abajo de tus pies (puentes y torres)
        ty = math.ceil((J.y + J.h) / TS)
    end
    local x, y = tx * TS, ty * TS
    local mal = ty < 1 or ty >= MH or tx < 0 or tx >= Mapa.w or Mapa.get(tx, ty) ~= 0 or solapa(x, y, TS, TS, J)
    if not mal then
        for _, c in ipairs(G.cajas) do if solapa(x, y, TS, TS, c) then mal = true end end
        for _, e in ipairs(G.ene) do if e.vivo and solapa(x, y, TS, TS, e) then mal = true end end
        if G.jefe and solapa(x, y, TS, TS, G.jefe) then mal = true end
    end
    if mal then sonar("no"); Fx.pista("AQUI NO CABE EL BLOQUE"); return false end
    if #V4.bloques >= 12 then V4.quitarBloque(1) end
    Mapa.set(tx, ty, T.BLOQUE)
    V4.bloques[#V4.bloques + 1] = {tx = tx, ty = ty, t = V4.VIDA_BLOQUE}
    V4.FJ.usar("bloques", 1)
    sonar("golpe")
    Fx.chispas(x + 8, y + 8, V4.PIEDRA, 6, 50)
    -- secreto: una torre de 4 bloques
    local n = 0
    for k = ty, ty + 3 do if Mapa.get(tx, k) == T.BLOQUE then n = n + 1 else break end end
    if n >= 4 and G.LG then G.LG.ganar("torre_bloques") end
    return true
end
function G.V4.quitarBloque(i)
    local b = G.V4.bloques[i]
    if Mapa.get(b.tx, b.ty) == T.BLOQUE then
        Mapa.set(b.tx, b.ty, 0)
        Fx.chispas(b.tx * TS + 8, b.ty * TS + 8, G.V4.PIEDRA, 6, 60)
    end
    table.remove(G.V4.bloques, i)
end
function G.V4.ponerTorre()
    local V4 = G.V4
    if not (J.suelo or J.coyote > 0) or J.sobreCuerpo then sonar("no"); return end
    if #V4.torres >= 2 then sonar("no"); Fx.pista("MAXIMO 2 TORRETAS"); return end
    V4.torres[#V4.torres + 1] = {x = J.x, y = J.y + J.h - 14, t = 25, tiro = 0.4, dir = J.dir}
    V4.FJ.usar("torreta", 1)
    sonar("poder")
    Fx.chispas(J.x + 6, J.y + 12, C.cian, 8, 60)
end
function G.V4.explotar(b)
    sonar("explota")
    Fx.temblor = max(Fx.temblor, 0.2)
    Fx.chispas(b.x, b.y, C.naranja, 14, 140); Fx.chispas(b.x, b.y, C.cian, 8, 100)
    for _, e in ipairs(G.ene) do
        if e.vivo and abs(e.x + e.w / 2 - b.x) < 42 and abs(e.y + e.h / 2 - b.y) < 42 then Ene.danar(e, 4, "bomba") end
    end
    local k = G.jefe
    if k and not k.muerto and abs(k.x + k.w / 2 - b.x) < 42 + k.w / 2 and abs(k.y + k.h / 2 - b.y) < 42 + k.h / 2 then Jefe.danar(3, "bomba", b.x - b.vx) end
    local cx, cy = floor(b.x / TS), floor(b.y / TS)
    for tx = cx - 1, cx + 1 do
        for ty = cy - 1, cy + 1 do if Mapa.get(tx, ty) == T.ROTO then Mapa.romper(tx, ty) end end
    end
end
function G.V4.pasoCosas(dt)
    local V4 = G.V4
    for i = #V4.bloques, 1, -1 do
        local b = V4.bloques[i]
        b.t = b.t - dt
        if b.t < 3 and rnd() < 0.08 then Fx.chispa(b.tx * TS + rnd() * 16, b.ty * TS + 14, V4.PIEDRA, 0, 20, 0.4, 1) end
        if b.t <= 0 then V4.quitarBloque(i) end
    end
    for i = #V4.torres, 1, -1 do
        local t = V4.torres[i]
        t.t = t.t - dt; t.tiro = t.tiro - dt
        if t.tiro <= 0 then
            local mejor, md = nil, 170
            local tx, ty = t.x + 6, t.y + 4
            for _, e in ipairs(G.ene) do
                if e.vivo then
                    local d = abs(e.x + e.w / 2 - tx) + abs(e.y + e.h / 2 - ty) * 0.6
                    if d < md then mejor, md = e, d end
                end
            end
            if not mejor and G.jefe and not G.jefe.muerto and abs(G.jefe.x - tx) < 200 then mejor = G.jefe end
            if mejor then
                t.tiro = 0.7
                local dx, dy = mejor.x + mejor.w / 2 - tx, mejor.y + mejor.h / 2 - ty
                local d = max(1, sqrt(dx * dx + dy * dy))
                t.dir = dx > 0 and 1 or -1
                Proy.nuevo("rayo", tx + t.dir * 7, ty, dx / d * 250, dy / d * 250, "j")
                sonar("rayo")
            else t.tiro = 0.3 end
        end
        if t.t <= 0 then Fx.chispas(t.x + 6, t.y + 7, C.cian, 10, 70); table.remove(V4.torres, i) end
    end
    for i = #V4.bombas, 1, -1 do
        local b = V4.bombas[i]
        b.t = b.t - dt
        b.vy = b.vy + 600 * dt
        b.x, b.y = b.x + b.vx * dt, b.y + b.vy * dt
        local pega = b.t <= 0 or SOLIDO[Mapa.get(floor(b.x / TS), floor(b.y / TS))]
        if not pega then
            for _, e in ipairs(G.ene) do if e.vivo and solapa(b.x - 4, b.y - 4, 8, 8, e) then pega = true; break end end
            if G.jefe and not G.jefe.muerto and solapa(b.x - 4, b.y - 4, 8, 8, G.jefe) then pega = true end
        end
        if pega then table.remove(V4.bombas, i); V4.explotar(b) end
    end
end
function G.V4.dibujarCosas()
    local V4 = G.V4
    for _, t in ipairs(V4.torres) do
        if t.t > 3 or floor(tiempo * 10) % 2 == 0 then
            local x, y = floor(t.x), floor(t.y)
            lg.setColor(0.3, 0.32, 0.42); rect(x + 1, y + 8, 10, 6)
            lg.setColor(0.45, 0.48, 0.6); rect(x + 2, y + 2, 8, 7)
            color(C.cian); rect(x + 4, y + 4, 4, 2)
            lg.setColor(0.6, 0.62, 0.72); if t.dir > 0 then rect(x + 9, y + 4, 5, 2) else rect(x - 2, y + 4, 5, 2) end
        end
    end
    for _, b in ipairs(V4.bombas) do
        lg.setColor(0.15, 0.3, 0.45); lg.circle("fill", b.x, b.y, 4)
        lg.setColor(0.4, 1, 1); rect(floor(b.x) - 1, floor(b.y) - 1, 3, 3)
    end
    -- BRUJULA DE COFRES: flechita hacia el cofre cerrado mas cercano
    if V4.FJ.tiene("brujula") and not G.arena then
        local md, mx = 1e9, nil
        for _, cf in ipairs(V4.cofres) do
            local d = cf.x - J.x
            if not cf.abierto and abs(d) < abs(md) then md, mx = d, cf.x end
        end
        if mx and abs(md) > 60 then
            local s = md > 0 and 1 or -1
            local x, y = floor(J.x + 6 + s * (20 + floor(tiempo * 4) % 2)), floor(J.y + 4)
            color(C.amarillo, 0.85); lg.polygon("fill", x, y - 4, x + s * 7, y, x, y + 4)
        end
    end
end

-- ---------------------------------------------------------------- EL DOOMSDAY (en el PLANETA ROTO)
G.V4.FRASES = {
    entra = {"LOS PLANETAS VAN A CHOCAR!", "SOY EL REY DEL FIN!", "VENGAN A MI PLANETA ROTO!"},
    habla = {"AGUANTARON LA LLUVIA?", "AHORA PELEEN CONMIGO!"},
    cae = {"NOOO! MI MASCARA!", "VOLVERE EN OTRO DOOMSDAY!"},
}
G.V4.PLANETA = {"....................", "....................", "....................", "....................", "....................",
    "....................", "........====........", "....................", "....................", "...====......====...", "....................",
    "....................", "####################", "####################", "####################"}
function G.V4.verCine(modo, titulo, dur, alFin)
    G.V4.cine = {modo = modo, titulo = titulo, frases = G.V4.FRASES[modo], t = 0, dur = dur, alFin = alFin}
    G.estado = "ddcine"
end
function G.V4.puedeDD()
    return G.V4.EV.activo() and G.estado == "juego" and not G.V4.dd.activo and not G.arena and not G.jefeVencido and not G.jefe
        and not G.muerteT and (J.suelo or J.coyote > 0) and not J.sobreCuerpo and J.x < Mapa.arenaX - 40
end
-- guarda la zona como esta y arma el PLANETA ROTO (una pantalla)
function G.V4.irPlaneta()
    local V4 = G.V4
    V4.mundo = {w = Mapa.w, t = Mapa.t, lista = Mapa.lista, arenaCol = Mapa.arenaCol, arenaX = Mapa.arenaX,
        ene = G.ene, items = G.items, banderas = G.banderas, cajas = G.cajas, hielos = G.hielos, check = G.check,
        x = J.seguro.x, y = J.seguro.y, cam = G.cam.x, cofres = V4.cofres, bloques = V4.bloques, torres = V4.torres}
    local t = {}
    for ty = 1, MH do
        for tx = 1, 20 do
            local ch = V4.PLANETA[ty]:sub(tx, tx)
            t[(ty - 1) * 20 + tx] = (ch == "#" and T.SUELO) or (ch == "=" and T.PLAT) or 0
        end
    end
    Mapa.w, Mapa.t, Mapa.arenaCol, Mapa.arenaX, Mapa.sucio = 20, t, 0, 0, true
    G.ene, G.items, G.banderas, G.cajas, G.hielos, G.proy = {}, {}, {}, {}, {}, {}
    V4.cofres, V4.bloques, V4.torres, V4.bombas = {}, {}, {}, {}
    G.arena, G.rayo, G.cam.x = true, nil, 0   -- la camara se queda quieta y no sale el jefe de la zona
    J.x, J.y, J.vx, J.vy = 5 * TS, 12 * TS - J.h, 0, 0
    J.seguro.x, J.seguro.y = J.x, J.y
    J.inv = 1.5
    G.check = {x = J.x, y = J.y}
    Fx.reset()
    -- el cielo: los planetas chocando, dibujado UNA vez
    lg.push("all"); lg.origin(); lg.setCanvas(Arte.cielo)
    V4.EV.dibujarChoque(3.2, 0, 0, W, H, 0.9)
    lg.setCanvas(Arte.sil); lg.clear(0, 0, 0, 0)
    lg.setColor(0.16, 0.06, 0.2)
    for k = 0, 15 do
        local h = 20 + (k * 37) % 46
        lg.polygon("fill", k * 40, 140, k * 40 + 14, 140 - h, k * 40 + 30, 140 - h * 0.6, k * 40 + 44, 140)
    end
    lg.pop()
end
function G.V4.volverZona()
    local V4 = G.V4
    local m = V4.mundo
    if not m then return end
    Mapa.w, Mapa.t, Mapa.lista, Mapa.arenaCol, Mapa.arenaX, Mapa.sucio = m.w, m.t, m.lista, m.arenaCol, m.arenaX, true
    G.ene, G.items, G.banderas, G.cajas, G.hielos, G.check, G.proy = m.ene, m.items, m.banderas, m.cajas, m.hielos, m.check, {}
    V4.cofres, V4.bloques, V4.torres, V4.bombas = m.cofres, m.bloques, m.torres, {}
    G.arena, G.jefeVencido, G.vencidoT, G.jefe, G.rayo = false, false, nil, nil, nil
    G.robados[1], G.robados[2], G.robados[3], G.robados[4] = 0, 0, 0, 0
    J.x, J.y, J.vx, J.vy = m.x, m.y, 0, 0
    J.seguro.x, J.seguro.y = J.x, J.y
    J.inv, J.lento, J.cayendo = 2.5, 0, false
    G.cam.x = m.cam
    V4.mundo, V4.rey = nil, nil
    Fx.reset()
    Arte.fondoZona(G.zona)
end
function G.V4.empezarDD()
    local V4 = G.V4
    local dd = V4.dd
    dd.activo, dd.fase, dd.t, dd.spawn, dd.met = true, "cine", 0, 1, 1.5
    V4.ddT, V4.ddProx = 0, 300 + rnd(0, 240)
    V4.EV.limpiarLluvia()
    sonar("jefe")
    V4.verCine("entra", "CHOQUE DE PLANETAS", 5.5, function()
        V4.irPlaneta()
        dd.fase, dd.t = "lluvia", 50
        G.banner = {s1 = "DOOMSDAY!", s2 = "PLANETA ROTO", s3 = "AGUANTA LA LLUVIA DE PEDAZOS", t = 2.8}
    end)
end
function G.V4.meteoro(x)
    local p = Proy.nuevo("chatarra", x, -10, rnd(-25, 25), 50, "e", 190)
    p.meteoro, p.vida = true, 6
end
function G.V4.pasoDD(dt)
    local V4 = G.V4
    local dd = V4.dd
    if not dd.activo then
        V4.ddT = V4.ddT + dt
        if (V4.ddT >= V4.ddProx or V4.forzarDD) and V4.puedeDD() then V4.forzarDD = nil; V4.empezarDD() end
        return
    end
    if dd.fase == "lluvia" then
        dd.t = dd.t - dt
        dd.spawn = dd.spawn - dt
        if dd.spawn <= 0 and #G.ene < 5 then
            dd.spawn = 1.3 + rnd() * 0.9
            local r = rnd()
            local tipo = (r < 0.3 and "drondoom") or (r < 0.55 and "dron") or (r < 0.8 and "robot") or "salta"
            local tx = (J.x > W / 2) and rnd(1, 6) or rnd(13, 18)   -- lejos de ti
            Ene.nuevo(tipo, tx * TS, (tipo == "dron" or tipo == "drondoom") and rnd(3, 6) * TS or 0)
        end
        dd.met = dd.met - dt
        if dd.met <= 0 then dd.met = 1 + rnd() * 0.6; V4.meteoro(rnd(20, W - 20)) end
        if dd.t <= 0 then
            dd.fase = "rey"
            G.proy = {}
            V4.verCine("habla", "REY DEL FIN", 3.4, function()
                Jefe.crear("rey")
                V4.rey = G.jefe
                G.banner = {s1 = "REY DEL FIN!", s2 = "QUITALE LA MASCARA", t = 2.2}
            end)
        end
    elseif dd.fase == "rey" and V4.rey and not G.jefe then   -- vencido (Jefe.update ya lo quito)
        V4.reyVencido()
    end
    V4.EV.lluvia(dt, 22)
end
function G.V4.reyVencido()
    local V4 = G.V4
    local dd = V4.dd
    G.jefeVencido, G.vencidoT = false, nil   -- no es el jefe de la zona: la zona sigue
    dd.fase = "fin"
    A.doomsdays, A.reyesFin = A.doomsdays + 1, A.reyesFin + 1
    local n = 8 + 2 * G.zona
    V4.sumarDS(n)
    V4.FJ.agregar("chips", 6)
    -- las monedas que solto el REY se juntan solas (ya nos vamos)
    local m = 0
    for _, it in ipairs(G.items) do if it.activo and it.tipo == "moneda" then m = m + 1 end end
    P.monedas, P.total, G.monedasZona = P.monedas + m, P.total + m, G.monedasZona + m
    Partida.guardar()
    V4.verCine("cae", "REY DEL FIN VENCIDO", 3.4, function()
        V4.volverZona()
        dd.activo, dd.fase = false, nil
        V4.EV.limpiarLluvia()
        G.banner = {s1 = "SOBREVIVISTE!", s2 = "+" .. n .. " DOOMSITA  +6 CHIPS", s3 = "HAY UN COFRE DOOMSITA CERCA", t = 3}
        sonar("bandera")
        V4.ponerCofre(4, floor(J.x / TS) + 3)
    end)
end
-- el REY DEL FIN: camina, salta (ondas), dispara en abanico y llama pedazos de planeta
JEFES.rey = {nombre = "REY DEL FIN", w = 26, h = 40, vida = 42}
function JEFE_MOV.rey(b, dt, r)
    if not b.ini then b.ini, b.saltoT, b.tiroT, b.metT = true, 3, 2, 5 end
    local jx, cx = J.x + J.w / 2, b.x + b.w / 2
    if b.est == "entra" then
        b.vx = 0
        if b.estT <= 0 then b.est = "camina" end
        return
    end
    b.dir = (jx < cx) and -1 or 1
    if b.est == "camina" then
        b.vx = (abs(jx - cx) < 12) and 0 or b.dir * 34 * r
        b.saltoT = b.saltoT - dt
        if b.saltoT <= 0 and b.suelo then
            b.saltoT = 3.6 / r
            b.vy, b.vx, b.est, b.suelo = -350, max(-190, min(190, (jx - cx) * 1.2)), "salta", false
            sonar("salto")
        end
    elseif b.est == "salta" and b.suelo then
        Proy.nuevo("onda", b.x - 4, b.y + b.h - 5, -140 * r, 0, "e").vida = 1.4
        Proy.nuevo("onda", b.x + b.w + 4, b.y + b.h - 5, 140 * r, 0, "e").vida = 1.4
        Fx.temblor = 0.3; sonar("terremoto")
        b.est = "camina"
    end
    b.tiroT = b.tiroT - dt
    if b.tiroT <= 0 then
        b.tiroT = 2.6 / r
        local a0 = math.atan2((J.y + 10) - (b.y + 12), jx - cx)
        for k = -1, 1 do Proy.nuevo("bala", cx, b.y + 12, cos(a0 + k * 0.28) * 105, sin(a0 + k * 0.28) * 105, "e") end
        sonar("rayo")
    end
    b.metT = b.metT - dt
    if b.metT <= 0 then
        b.metT = 4.6 / r
        for _ = 1, 3 do G.V4.meteoro(max(10, min(W - 10, jx + rnd(-70, 70)))) end
    end
end
function JEFE_DIB.rey(b, x, y)
    local modo = b.muerto and "derrota" or ((b.vida <= b.max / 2) and "furia" or ((b.est == "salta") and "risa" or "parado"))
    G.V4.EV.dibujarVillano(x + b.w / 2, y, 1, b.t, modo, b.flash > 0)
end
G.V4.jefeCongelar = Jefe.congelar
function Jefe.congelar()
    local b, V4 = G.jefe, G.V4
    if b and b.tipo == "rey" then   -- al REY solo se le congela un ratito y descansa unos segundos
        if b.muerto or V4.congT > 0 then return end
        V4.congT, b.frio = 7, 1.3
        Fx.texto("CONGELADO!", b.x + b.w / 2, b.y - 6, C.cian); sonar("hielo")
        return
    end
    V4.jefeCongelar()
    if b and not b.muerto and b.frio > 0 and V4.FJ.tiene("nucleo") then b.frio = b.frio * 1.4 end
end

-- ---------------------------------------------------------------- DRON DOOMSITA (enemigo nuevo): 3 bolas en abanico
ETIPOS.drondoom = {vida = 2, vuela = true, pisable = true, col = {0.75, 0.3, 1}}
ESPRITES.drondoom = {{"XXXXX..XXXXX", "....D..D....", "...QQQQQQ...", "..QQXXXXQQ..", "..QQXRRXQQ..", "...QQQQQQ...", "....R..R...."},
    {".XXX....XXX.", "....D..D....", "...QQQQQQ...", "..QQXXXXQQ..", "..QQXRRXQQ..", "...QQQQQQ...", "....R..R...."}}
G.V4.eneNuevo = Ene.nuevo
function Ene.nuevo(tipo, px, py)
    local V4 = G.V4
    if tipo == "dron" and G.zona >= 3 and not V4.dd.activo and rnd() < 0.35 then tipo = "drondoom" end
    local e = V4.eneNuevo(tipo, px, py)
    if V4.dd.activo then e.vida, e.dd = math.ceil(e.vida * 1.6), true end   -- en el DOOMSDAY son mas fuertes
    return e
end
G.V4.eneUpdate = Ene.update
function Ene.update(dt)
    G.V4.eneUpdate(dt)
    local x0, x1 = G.cam.x - 48, G.cam.x + W + 48
    for _, e in ipairs(G.ene) do
        if e.tipo == "drondoom" and e.vivo and e.frio <= 0 and e.x + e.w > x0 and e.x < x1 then
            e.x = e.x0 + sin(e.t * 1.1) * 44
            e.y = e.y0 + sin(e.t * 2.6) * 9
            e.dir = (J.x < e.x) and -1 or 1
            e.tiro = (e.tiro or 1.6) - dt
            if e.tiro <= 0 and abs(J.x - e.x) < 190 then
                e.tiro = 2.8
                local cx, cy = e.x + e.w / 2, e.y + e.h
                local a0 = math.atan2((J.y + 10) - cy, J.x + 6 - cx)
                for k = -1, 1 do Proy.nuevo("bala", cx, cy, cos(a0 + k * 0.3) * 80, sin(a0 + k * 0.3) * 80, "e") end
            end
        end
    end
end
-- CHIPS DE ROBOT y cristales de DOOMSITA al apagar robots
G.V4.eneMorir = Ene.morir
function Ene.morir(e)
    local V4 = G.V4
    local vivo = e.vivo
    V4.eneMorir(e)
    if not vivo then return end
    if rnd() < (V4.FJ.tiene("iman_ds") and 0.4 or 0.18) then
        V4.FJ.agregar("chips", 1); Fx.texto("+1 CHIP", e.x + e.w / 2, e.y - 4, V4.CHIP)
    end
    if (V4.dd.activo and rnd() < 0.35) or (e.tipo == "drondoom" and rnd() < 0.5) then
        V4.sumarDS(1); Fx.texto("+1 DOOMSITA", e.x + e.w / 2, e.y - 13, C.rosa); Fx.chispas(e.x + e.w / 2, e.y, V4.DS, 8, 90)
    end
end
-- los robots del DOOMSDAY brillan, y los pedazos de planeta
G.V4.eneDibujar = Ene.dibujar
function Ene.dibujar(x0, x1)
    if G.V4.dd.activo then
        lg.setColor(1, 0.15, 0.35, 0.2 + 0.08 * sin(tiempo * 9))
        for _, e in ipairs(G.ene) do if e.vivo and e.dd then lg.circle("fill", e.x + e.w / 2, e.y + e.h / 2, 10) end end
    end
    G.V4.eneDibujar(x0, x1)
end
G.V4.proyDibujar = Proy.dibujar
function Proy.dibujar()
    G.V4.proyDibujar()
    for _, p in ipairs(G.proy) do
        if p.meteoro then
            lg.setColor(0, 0, 0, 0.35); lg.ellipse("fill", p.x, 12 * TS - 1, 6, 2)   -- su sombra: avisa donde cae
            lg.setColor(1, 0.45, 0.1, 0.55); lg.circle("fill", p.x - p.vx * 0.03, p.y - 7, 4)
            lg.setColor(1, 0.6, 0.15); lg.circle("fill", p.x, p.y, 5)
            lg.setColor(0.35, 0.18, 0.12); lg.circle("fill", p.x, p.y, 3.5)
        end
    end
end

-- ---------------------------------------------------------------- enganches al juego
G.V4.empezarBase = Juego.empezar
function Juego.empezar(z)
    local V4 = G.V4
    V4.dd.activo, V4.dd.fase, V4.mundo, V4.rey, V4.cine = false, nil, nil, nil, nil
    V4.cofres, V4.bloques, V4.torres, V4.bombas = {}, {}, {}, {}
    V4.escT, V4.congT, V4.doble = 0, 0, false
    V4.EV.limpiarLluvia()
    V4.empezarBase(z)
    if V4.FJ.tiene("traje") then G.corMax = G.corMax + 1; J.cor = G.corMax end
    -- 3 cofres por zona, repartidos
    for k = 1, 3 do
        local r = rnd()
        local tipo = (z <= 2) and ((r < 0.65) and 1 or 2) or ((r < 0.35) and 1 or (r < 0.75) and 2 or 3)
        if V4.forzarCofres then tipo = k end
        V4.ponerCofre(tipo, floor((Mapa.arenaCol - 20) * k / 3.4) + 4)
    end
    if V4.forzarCofres then V4.ponerCofre(4, 26) end
end
-- si pierdes una vida en el PLANETA ROTO sigues ahi (y el REY no se cura)
G.V4.volverBase = Juego.volverBandera
function Juego.volverBandera(sinCosto)
    local V4 = G.V4
    local jefe = G.jefe
    V4.volverBase(sinCosto)
    V4.bombas = {}
    if V4.dd.activo then G.arena, G.jefe = true, jefe end
end
G.V4.juegoBase = Juego.update
function Juego.update(dt)
    local V4, F = G.V4, G.V4.FJ
    local jugando = not G.pausa and not G.muerteT
    if jugando then
        -- PILAS DE PODER: si no te alcanza el poder se usa una sola
        if IN.pres.y and J.poder < HEROES[J.heroe].costo and not robado() and F.cantidad("pilas") > 0 then
            F.usar("pilas", 1); J.poder = 100
            Fx.texto("PILA DE PODER!", J.x + 6, J.y - 10, C.cian)
        end
        -- ABAJO + B: BOMBA DE PULSO
        if IN.pres.b and IN.act.abajo and F.cantidad("bombas") > 0 then
            IN.pres.b = false
            F.usar("bombas", 1)
            V4.bombas[#V4.bombas + 1] = {x = J.x + J.w / 2 + J.dir * 8, y = J.y + 6, vx = J.dir * 120, vy = -150, t = 1.6}
            sonar("salto")
        end
        if IN.pres.x then
            if IN.act.arriba then
                if F.cantidad("torreta") > 0 then V4.ponerTorre() else sonar("no"); Fx.pista("SIN TORRETAS: VE A LA FORJA") end
            elseif F.cantidad("bloques") > 0 then V4.ponerBloque()
            else sonar("no"); Fx.pista("SIN BLOQUES: VE A LA FORJA") end
        end
    end
    V4.juegoBase(dt)
    if jugando and not G.pausa and G.estado == "juego" then
        dt = min(dt, 1 / 30)
        V4.escT, V4.congT = max(0, V4.escT - dt), max(0, V4.congT - dt)
        V4.pasoCosas(dt)
        for _, cf in ipairs(V4.cofres) do
            if cf.abierto then cf.t = cf.t + dt
            elseif solapa(J.x, J.y, J.w, J.h, cf) then V4.abrirCofre(cf) end
        end
        V4.pasoDD(dt)
    end
end
-- BOTAS MUTANTES (doble salto) y que un BLOQUE no cuente como "lugar seguro" (se deshace)
G.V4.jUpdate = J.update
function J.update(dt)
    local V4 = G.V4
    local podia = J.suelo or J.coyote - dt > 0
    local sx, sy = J.seguro.x, J.seguro.y
    V4.jUpdate(dt)
    if J.suelo then
        V4.doble = false
        if #V4.bloques > 0 then
            local fila = floor((J.y + J.h + 1) / TS)
            if Mapa.get(floor(J.x / TS), fila) == T.BLOQUE or Mapa.get(floor((J.x + J.w - 1) / TS), fila) == T.BLOQUE then
                J.seguro.x, J.seguro.y = sx, sy
            end
        end
    elseif IN.pres.a and not podia and not V4.doble and V4.FJ.tiene("botas") then
        V4.doble = true
        J.vy = -HEROES[J.heroe].salto * 0.88
        sonar("salto"); Fx.chispas(J.x + 6, J.y + J.h, C.naranja, 8, 70)
    end
end
-- ARMADURA DOOMSITA: cada 20 segundos detiene un golpe
G.V4.jDanar = J.danar
function J.danar(n)
    local V4 = G.V4
    if not (J.inv > 0 or J.estrella > 0 or G.muerteT) and V4.escT <= 0 and V4.FJ.tiene("armadura_ds") then
        V4.escT = 20
        J.inv = 1.3
        sonar("clank")
        Fx.chispas(J.x + 6, J.y + 10, V4.DS, 18, 110)
        Fx.texto("ESCUDO DOOMSITA!", J.x + 6, J.y - 8, C.rosa)
        return
    end
    return V4.jDanar(n)
end
G.V4.jDibujar = J.dibujar
function J.dibujar()
    G.V4.jDibujar()
    if G.V4.escT <= 0 and not G.muerteT and G.V4.FJ.tiene("armadura_ds") then
        lg.setColor(0.8, 0.3, 1, 0.45 + 0.2 * sin(tiempo * 4)); lg.circle("line", floor(J.x + 6), floor(J.y + 10), 14)
    end
end
-- ARMAS de la FORJA
G.V4.jAtacar = J.atacar
function J.atacar()
    G.V4.jAtacar()
    if J.heroe == 1 and G.V4.FJ.tiene("guantes") then   -- GUANTES DE RAYO: 3 rayos en abanico
        local fx = (J.dir > 0) and (J.x + J.w + 2) or (J.x - 2)
        Proy.nuevo("rayo", fx, J.y + 7, J.dir * 250, -45, "j")
        Proy.nuevo("rayo", fx, J.y + 11, J.dir * 250, 45, "j")
    end
end
function G.V4.fuerza(n, fuente)
    local F = G.V4.FJ
    if fuente == "roco" and F.tiene("taladro") then return n + 2 end
    if fuente == "luna" and F.tiene("luna_ds") then return n * 2 end
    return n
end
G.V4.eneDanar = Ene.danar
function Ene.danar(e, n, fuente) return G.V4.eneDanar(e, G.V4.fuerza(n, fuente), fuente) end
G.V4.jefeDanar = Jefe.danar
function Jefe.danar(n, fuente, desdeX) return G.V4.jefeDanar(G.V4.fuerza(n, fuente), fuente, desdeX) end
G.V4.eneCongelar = Ene.congelar
function Ene.congelar(e)
    G.V4.eneCongelar(e)
    if G.V4.FJ.tiene("nucleo") then e.frio = 9 end
end

-- ---------------------------------------------------------------- OPTIMIZADO: dibujo
-- el mapa se arma por COLUMNAS y solo se mandan las que se ven (antes: el mapa entero en cada cuadro)
G.V4.COL_TILE = {[1] = 2, [2] = 3, [3] = 4, [4] = 5, [5] = 6, [6] = 7, [7] = 8, [8] = 9, [9] = 10, [10] = 15}
function Mapa.armarBatch()
    local b = Mapa.batch
    b:clear()
    local q, K = Arte.q[G.zona], G.V4.COL_TILE
    local w, t = Mapa.w, Mapa.t
    local ini, n = Mapa.ini or {}, 0
    for tx = 0, w - 1 do
        ini[tx] = n
        for ty = 0, MH - 1 do
            local v = t[ty * w + tx + 1]
            if v ~= 0 then
                local k = K[v]
                if v == T.SUELO and ty > 0 and t[(ty - 1) * w + tx + 1] ~= T.SUELO then k = 1 end
                k = G.TEX.variante(k, tx, ty)
                b:add(q[k], tx * TS, ty * TS)
                n = n + 1
            end
        end
    end
    ini[w] = n
    Mapa.ini = ini
    Mapa.sucio = false
end
G.V4.dibJuego = Dib.juego
function Dib.juego()
    if Mapa.sucio then Mapa.armarBatch() end
    local a = max(0, min(Mapa.w - 1, floor(G.cam.x / TS) - 1))
    local z = max(a + 1, min(Mapa.w, floor((G.cam.x + W) / TS) + 2))
    local n = Mapa.ini[z] - Mapa.ini[a]
    if n > 0 then Mapa.batch:setDrawRange(Mapa.ini[a] + 1, n) end
    G.V4.dibJuego()
end
G.V4.itemsDibujar = Items.dibujar
function Items.dibujar(x0, x1)
    G.V4.dibujarCofres()
    G.V4.itemsDibujar(x0, x1)
    G.V4.dibujarCosas()
end
-- la barra de arriba se hornea en un lienzo; solo se vuelve a dibujar cuando algo cambia
G.V4.hudBase = Dib.hud
function Dib.hud()
    local V4, K = G.V4, G.V4.hud
    local R = G.robados
    local r = (R[1] > 0 and 1 or 0) + (R[2] > 0 and 2 or 0) + (R[3] > 0 and 4 or 0) + (R[4] > 0 and 8 or 0)
    if K.cor ~= J.cor or K.corMax ~= G.corMax or K.heroe ~= J.heroe or K.vidas ~= G.vidas or K.monedas ~= P.monedas or K.r ~= r or K.ds ~= A.doomsita then
        K.cor, K.corMax, K.heroe, K.vidas, K.monedas, K.r, K.ds = J.cor, G.corMax, J.heroe, G.vidas, P.monedas, r, A.doomsita
        if not K.cv then K.cv = lg.newCanvas(W, 24); K.cv:setFilter("nearest", "nearest") end
        local poder = J.poder
        J.poder = 0
        lg.push("all"); lg.origin(); lg.setCanvas(K.cv); lg.clear(0, 0, 0, 0)
        V4.hudBase()
        lg.setColor(V4.DS[1], V4.DS[2], V4.DS[3]); lg.polygon("fill", 160, 4, 164, 8, 160, 13, 156, 8)
        lg.setColor(1, 0.75, 1); rect(159, 6, 1, 3)
        texto(A.doomsita, 168, 7, 1, C.rosa)
        lg.pop()
        J.poder = poder
    end
    lg.setColor(1, 1, 1, 1)
    lg.setBlendMode("alpha", "premultiplied"); lg.draw(K.cv, 0, 0); lg.setBlendMode("alpha")
    if (G.poderFlash or 0) > 0 and floor(tiempo * 12) % 2 == 0 then color(C.rojo) else color(COL_HEROE[J.heroe]) end
    local w = floor(60 * J.poder / 100)
    rect(4, 14, w, 3)
    if J.poder >= HEROES[J.heroe].costo then lg.setColor(1, 1, 1, 0.8); rect(4, 14, w, 1) end
    -- lo que traes de la FORJA
    local F, M = V4.FJ, V4.cache
    local b, o, t = F.cantidad("bloques"), F.cantidad("bombas"), F.cantidad("torreta")
    if b + o + t > 0 then
        if M.b ~= b or M.o ~= o or M.t ~= t then
            M.b, M.o, M.t = b, o, t
            M.txt = "X:BLOQUE " .. b .. "  ABAJO+B:BOMBA " .. o .. "  ARRIBA+X:TORRE " .. t
        end
        color(C.negro, 0.5); rect(0, H - 10, textoAncho(M.txt) + 8, 10)
        texto(M.txt, 4, H - 7, 1, V4.CHIP)
    end
    if V4.dd.activo then
        V4.EV.dibujarLluvia(W, H)
        if V4.dd.fase == "lluvia" then
            local s = math.ceil(V4.dd.t)
            if M.ddS ~= s then M.ddS = s; M.ddTxt = "DOOMSDAY: AGUANTA " .. s end
            color(C.negro, 0.55); rect(W / 2 - 50, 24, 100, 11)
            textoCentro(M.ddTxt, 27, 1, (floor(tiempo * 3) % 2 == 0) and C.rojo or C.amarillo)
        end
    end
end

-- ---------------------------------------------------------------- escenas, TITULO, MAPA y TIENDA
G.V4.updateBase = love.update
function love.update(dt)
    G.V4.updateBase(dt)
    local c = G.V4.cine
    if G.estado == "ddcine" and c then
        c.t = c.t + min(dt, 1 / 20)
        if c.t > 2 and c.modo == "entra" and G.LG then G.LG.ganar("choque") end
        if c.t >= c.dur or (c.t > 2.2 and (IN.pres.a or IN.pres.start)) then
            G.estado, G.V4.cine = "juego", nil
            if c.alFin then c.alFin() end
        end
    end
end
function G.V4.dibujarCine(c)
    local EV = G.V4.EV
    local parpadeo = floor(tiempo * 5) % 2 == 0
    local barra = floor(30 * min(1, c.t / 0.35))
    if c.modo == "entra" then
        EV.dibujarChoque(c.t, 0, 0, W + 60, H, 1)
    elseif c.modo == "habla" then
        EV.dibujarChoque(c.t + 3, 0, 0, W + 60, H, 0.8)
    else
        EV.dibujarChoque(c.t + 3.5, 0, 0, W + 60, H, 0.6)
        color(C.negro, 0.4); rect(0, 0, W, H)
    end
    local y = 78
    if c.modo == "entra" then y = 78 - max(0, 1 - c.t * 1.5) * 110
    elseif c.modo == "cae" then y = 78 + max(0, c.t - 1.8) * 22 end
    local modo = (c.modo == "cae") and "derrota" or ((c.modo == "habla") and "furia" or ((c.t > 1.6) and "risa" or "parado"))
    local flash = c.modo == "cae" and c.t < 1.8 and floor(c.t * 10) % 2 == 0
    EV.dibujarVillano(82 + rnd(-1, 1), y, 2.6, tiempo, modo, flash)
    color(C.negro); rect(0, 0, W, barra); rect(0, H - barra, W, barra)
    color(C.rojo, 0.8); rect(0, barra - 1, W, 1); rect(0, H - barra, W, 1)
    if barra >= 30 then
        if c.modo == "entra" then
            textoCentro("!! DOOMSDAY !!", 5, 2, parpadeo and C.rojo or C.amarillo)
            textoCentro(c.titulo, 19, 1, C.naranja)
        else
            textoCentro(c.titulo, 9, 2, parpadeo and C.rojo or C.amarillo)
        end
        local i = min(#c.frases, floor(c.t / c.dur * #c.frases) + 1)
        texto("REY DEL FIN:", 8, H - 27, 1, C.azul)
        textoCentro(c.frases[i], H - 17, 2, C.blanco)
        if c.t > 2.2 and parpadeo then texto("A", W - 12, H - 27, 1, C.gris) end
    end
end
-- el aviso del evento en el TITULO y la PAUSA (se arma una vez por segundo)
G.V4.NOVEDAD = {"NUEVO 2.0: DOOMSDAY CON EL REY DEL FIN!", "FORJA, COFRES, BLOQUES Y TORRETAS!"}
function G.V4.dibujarAviso(y)
    local V4 = G.V4
    local EV, K = V4.EV, V4.cache
    if not K.avisoT or abs(tiempo - K.avisoT) > 1 then K.avisoT, K.aviso, K.activo = tiempo, EV.textoAviso(), EV.activo() end
    local fase = floor(tiempo / 3) % 3
    local s, col
    if fase == 0 then
        s = K.aviso
        col = K.activo and ((floor(tiempo * 3) % 2 == 0) and C.rojo or C.amarillo) or C.gris
    else
        s = V4.NOVEDAD[fase]
        col = (fase == 1) and C.naranja or V4.CHIP
    end
    local w = textoAncho(s)
    color(C.negro, 0.65); rect(floor((W - w) / 2) - 4, y - 2, w + 8, 9)
    textoCentro(s, y, 1, col)
end
G.V4.tituloAbrir = Titulo.abrir
function Titulo.abrir()
    G.V4.tituloAbrir()
    for i, op in ipairs(Titulo.ops) do if op == "LOGROS" then table.insert(Titulo.ops, i, "FORJA"); break end end
end
G.V4.tituloUpdate = Titulo.update
function Titulo.update(dt)
    if (IN.pres.a or IN.pres.start) and Titulo.ops[Titulo.sel] == "FORJA" then sonar("menu"); G.V4.FJ.pantalla(); return end
    G.V4.tituloUpdate(dt)
end
G.V4.rutaUpdate = Ruta.update
function Ruta.update(dt)
    if IN.pres.y then sonar("menu"); G.V4.FJ.pantalla(); return end
    G.V4.rutaUpdate(dt)
end
G.V4.tiendaUpdate = Tienda.update
function Tienda.update(dt)
    if IN.pres.x then sonar("menu"); G.V4.FJ.pantalla(); return end
    G.V4.tiendaUpdate(dt)
end
-- LOGROS de la 2.0 (los revisa G.LGX.revisar)
function G.V4.revisarLogros(LG)
    local F = G.V4.FJ
    if not F then return end
    LG.progreso("forja_1", F.fabricadas or 0)
    LG.progreso("forja_10", F.fabricadas or 0)
    if F.tiene("armadura_ds") then LG.ganar("armadura_ds") end
end

-- ---------------------------------------------------------------- LA FORJA: iconos y recetas
G.V4.ICONO = {}
do
    local I = G.V4.ICONO
    local function sc(r, g, b, a) lg.setColor(r, g, b, a or 1) end
    I.guantes = function(x, y)
        sc(0.15, 0.3, 0.75); rect(x + 1, y + 6, 8, 8); sc(1, 0.84, 0.2); rect(x + 1, y + 12, 8, 2); rect(x + 8, y + 7, 2, 5)
        sc(1, 1, 0.7); rect(x + 11, y + 3, 4, 1); rect(x + 11, y + 8, 5, 1); rect(x + 11, y + 13, 4, 1)
    end
    I.nucleo = function(x, y)
        sc(0.35, 0.7, 0.95); lg.circle("fill", x + 8, y + 8, 7); sc(0.75, 0.95, 1); lg.circle("fill", x + 8, y + 8, 4)
        sc(1, 1, 1); rect(x + 7, y + 2, 2, 12); rect(x + 2, y + 7, 12, 2)
    end
    I.taladro = function(x, y)
        sc(0.92, 0.28, 0.22); rect(x + 1, y + 5, 6, 7); sc(0.65, 0.2, 0.9); lg.polygon("fill", x + 7, y + 3, x + 7, y + 14, x + 15, y + 8)
        sc(1, 0.7, 1); rect(x + 8, y + 6, 1, 5); rect(x + 11, y + 7, 1, 3)
    end
    I.luna_ds = function(x, y)
        sc(0.8, 0.3, 1, 0.35); lg.circle("fill", x + 8, y + 8, 8); sc(1, 0.75, 1); lg.arc("fill", x + 8, y + 8, 6, 0.6, 4.2)
        sc(0.55, 0.15, 0.85); lg.arc("fill", x + 9, y + 8, 4, 0.9, 3.9)
    end
    local function peto(x, y, r, g, b)
        sc(r * 0.6, g * 0.6, b * 0.6); rect(x + 1, y + 2, 4, 4); rect(x + 11, y + 2, 4, 4)
        sc(r, g, b); lg.polygon("fill", x + 3, y + 2, x + 13, y + 2, x + 13, y + 11, x + 8, y + 15, x + 3, y + 11)
        sc(1, 1, 1, 0.45); rect(x + 4, y + 3, 2, 6)
    end
    I.traje = function(x, y) peto(x, y, 0.72, 0.78, 0.88); color(C.cian); rect(x + 7, y + 5, 2, 6) end
    I.armadura_ds = function(x, y) peto(x, y, 0.55, 0.15, 0.8); color(C.rojo); rect(x + 7, y + 5, 2, 6) end
    I.botas = function(x, y)
        sc(0.4, 0.92, 0.45); rect(x + 2, y + 3, 4, 8); rect(x + 9, y + 3, 4, 8); rect(x + 2, y + 9, 6, 3); rect(x + 9, y + 9, 6, 3)
        color(C.naranja); rect(x + 3, y + 13, 3, 2); rect(x + 10, y + 13, 3, 2)
    end
    I.bombas = function(x, y)
        for k = 0, 1 do
            sc(0.15, 0.3, 0.45); lg.circle("fill", x + 5 + k * 6, y + 10 - k * 3, 4); sc(0.4, 1, 1); rect(x + 4 + k * 6, y + 9 - k * 3, 2, 2)
        end
    end
    I.pilas = function(x, y)
        sc(0.2, 0.3, 0.5); rect(x + 3, y + 2, 10, 13); color(C.cian); rect(x + 5, y + 4, 6, 9); sc(0.6, 0.6, 0.65); rect(x + 6, y, 4, 2)
        color(C.amarillo); rect(x + 7, y + 5, 2, 3); rect(x + 6, y + 8, 3, 2); rect(x + 6, y + 10, 2, 2)
    end
    I.bloques = function(x, y) sc(1, 1, 1); lg.draw(Arte.tileset, Arte.q[1][15], x, y) end
    I.torreta = function(x, y)
        sc(0.3, 0.32, 0.42); rect(x + 3, y + 9, 10, 6); sc(0.45, 0.48, 0.6); rect(x + 4, y + 3, 8, 7)
        color(C.cian); rect(x + 6, y + 5, 4, 2); sc(0.6, 0.62, 0.72); rect(x + 11, y + 5, 5, 2)
    end
    I.iman_ds = function(x, y)
        sc(0.75, 0.25, 0.9); lg.setLineWidth(3); lg.arc("line", "open", x + 8, y + 7, 5, 0, math.pi); lg.setLineWidth(1)
        sc(0.85, 0.85, 0.9); rect(x + 2, y + 3, 3, 4); rect(x + 11, y + 3, 3, 4)
    end
    I.brujula = function(x, y)
        sc(0.8, 0.6, 0.2); lg.circle("fill", x + 8, y + 8, 7); sc(0.95, 0.95, 0.9); lg.circle("fill", x + 8, y + 8, 5)
        sc(1, 0.25, 0.25); lg.polygon("fill", x + 8, y + 3, x + 10, y + 8, x + 6, y + 8)
        sc(0.3, 0.3, 0.4); lg.polygon("fill", x + 8, y + 13, x + 10, y + 8, x + 6, y + 8)
    end
end
G.V4.RECETAS = {
    {id = "guantes", nombre = "GUANTES DE RAYO", cat = "ARMAS", txt = "CHISPA LANZA 3 RAYOS", costo = {monedas = 60, chips = 4}},
    {id = "nucleo", nombre = "NUCLEO DE HIELO", cat = "ARMAS", txt = "NIEVE CONGELA CASI EL DOBLE", costo = {monedas = 70, chips = 4}},
    {id = "taladro", nombre = "PUNO TALADRO", cat = "ARMAS", txt = "ROCO PEGA MUCHO MAS FUERTE", costo = {doomsita = 20, chips = 6}},
    {id = "luna_ds", nombre = "LUNA DOOMSITA", cat = "ARMAS", txt = "LA LUNA BUMERAN PEGA DOBLE", costo = {doomsita = 25, chips = 8}},
    {id = "traje", nombre = "TRAJE DE ACERO", cat = "ARMADURAS", txt = "+1 CORAZON EN CADA ZONA", costo = {monedas = 80, chips = 6}},
    {id = "armadura_ds", nombre = "ARMADURA DOOMSITA", cat = "ARMADURAS", txt = "PARA UN GOLPE CADA 20 SEGUNDOS",
     costo = {doomsita = 30, chips = 10}, requiere = "traje"},
    {id = "botas", nombre = "BOTAS MUTANTES", cat = "ARMADURAS", txt = "DOBLE SALTO PARA TODOS", costo = {monedas = 75, chips = 5}},
    {id = "bombas", nombre = "BOMBAS DE PULSO", cat = "MUNICION", txt = "ABAJO+B: EXPLOTA Y ROMPE", costo = {monedas = 20, chips = 2}, cuantos = 3, max = 9},
    {id = "pilas", nombre = "PILAS DE PODER", cat = "MUNICION", txt = "Y SIN PODER: SE USA UNA SOLA", costo = {monedas = 25, chips = 2}, cuantos = 2, max = 6},
    {id = "bloques", nombre = "BLOQUES DE PIEDRA", cat = "BLOQUES", txt = "X: PON UNO DONDE QUIERAS", costo = {monedas = 10, chips = 1}, cuantos = 10, max = 60},
    {id = "torreta", nombre = "TORRETA ALIADA", cat = "BLOQUES", txt = "ARRIBA+X: DISPARA SOLA 25 SEG", costo = {doomsita = 12, chips = 5}, cuantos = 1, max = 3},
    {id = "iman_ds", nombre = "IMAN DE CHIPS", cat = "OBJETOS", txt = "LOS ROBOTS SUELTAN MAS CHIPS", costo = {doomsita = 10, chips = 4}},
    {id = "brujula", nombre = "BRUJULA DE COFRES", cat = "OBJETOS", txt = "TE DICE DONDE HAY UN COFRE", costo = {monedas = 40, chips = 3}},
}
for _, r in ipairs(G.V4.RECETAS) do r.icono = G.V4.ICONO[r.id] end
function G.V4.guardar()   -- no crea una partida si todavia no hay
    if P and Partida.hay() then Partida.guardar() else Partida.guardarAjustes() end
end
G.V4.FJ = require("forja")
G.V4.FJ.iniciar({
    juego = "escuadronmutante", ancho = W, alto = H,
    materiales = {
        {id = "doomsita", nombre = "DOOMSITA", corto = "DOOMSITA", col = G.V4.DS,
         tener = function() return A and A.doomsita or 0 end,
         gastar = function(n) A.doomsita = max(0, A.doomsita - n); G.V4.guardar() end},
        {id = "chips", nombre = "CHIPS DE ROBOT", corto = "CHIPS", col = G.V4.CHIP},   -- los guarda la FORJA
        {id = "monedas", nombre = "MONEDAS", corto = "MONEDAS", col = C.amarillo,
         tener = function() return P and P.monedas or 0 end,
         gastar = function(n) P.monedas = max(0, P.monedas - n); G.V4.guardar() end},
    },
    recetas = G.V4.RECETAS,
    sonarMenu = function() sonar("menu") end,
    alFabricar = function(id)
        if id == "traje" and G.estado == "juego" then G.corMax = G.corMax + 1; J.cor = J.cor + 1 end   -- se nota de una vez
    end,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.oscuro, fondo = C.panel},
})
G.V4.FJ.enganchar()
G.V4.cargaBase = love.load
function love.load()
    G.V4.cargaBase()
    G.V4.hornearCofres()
end
-- (2.0) fin

require("menurapido").poner({nombre = "ESCUADRON MUTANTE", guardar = function() if P and Partida.hay() then Partida.guardar() end end})
