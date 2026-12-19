-- =====================================================================
-- LIGA DE HEROES MAXIMOT  -  juego original para MaximotOS (LOVE 11.5)
-- =====================================================================
-- Una invasion de ALIENIGENAS-ROBOT llego a la ciudad. La LIGA DE HEROES
-- MAXIMOT la defiende: cuatro heroes que se turnan (L / R para cambiar).
--   VOLTO  - robot volador: disparo de plasma (B). Manten A en el aire para
--            volar un rato. Especial (Y): LLUVIA DE COHETES.
--   LIRA   - arquera laser: flechas que rebotan (B), arriba/abajo apunta.
--            Especial: ABANICO DE FLECHAS.
--   ROCO   - gigante de piedra: puno de roca (B) que rompe escudos.
--            Especial: TERREMOTO que sacude el suelo.
--   CHISPA - mago del rayo: rayo en cadena (B). Especial: ESCUDO MAGICO.
-- 4 niveles: LAS CALLES, LAS AZOTEAS, EL METRO y LA NAVE NODRIZA, con un
-- jefe gigante al final de cada uno. Monedas, taller de mejoras, power-ups.
-- Al ganar empieza otra VUELTA mas dificil.
-- Consola: cruceta mueve, A salta, B ataca, Y especial, L/R cambia de heroe,
--          abajo + A baja de una plataforma, START pausa, SELECT menu rapido.
-- PC: flechas, Z = A, X = B, C = X, V = Y, Q/E = L/R, Enter = START,
--     F1 = menu rapido, F11 pantalla completa.
-- Todo (dibujos, musica y sonidos) sale de este codigo: nada copiado.
-- Los enemigos son robots: no se lastiman, solo "se apagan" en chispas.
--   * (2.0) DOOMSDAY CON CHOQUE DE PLANETAS Y EL REY DEL FIN (hasta el 28 de febrero de 2027), LA FORJA,
--     COFRES, BARRICADAS, TORRETAS, GRANADAS (X) y el DRON DOOMSITA
--   * (logros) LOGROS: GANA PUNTOS MAXIMOT (PM). 27 logros con cartel, sonido y su pantalla (TITULO y PAUSA).
--   * (texturas) TEXTURAS NUEVAS: el suelo, los edificios del fondo y los heroes con mas detalle
-- =====================================================================
local W, H = 320, 240
local lg = love.graphics
local floor, min, max, sin, cos, abs, sqrt, pi = math.floor, math.min, math.max, math.sin, math.cos, math.abs, math.sqrt, math.pi
local rnd = love.math.random
local tiempo = 0
local canvas
local escala, offX, offY = 2, 0, 0
local SUELO = 200
local GRAV = 620
-- local VERSION = "V1.0"   (antes)
local VERSION = "V2.0"   -- (2.0)

local C = {
    negro = {0, 0, 0}, blanco = {1, 1, 1}, gris = {0.6, 0.62, 0.7}, oscuro = {0.12, 0.12, 0.2},
    rojo = {1, 0.3, 0.3}, naranja = {1, 0.6, 0.2}, amarillo = {1, 0.88, 0.3}, verde = {0.4, 0.95, 0.45},
    azul = {0.35, 0.6, 1}, cian = {0.45, 0.95, 1}, morado = {0.7, 0.45, 1}, rosa = {1, 0.45, 0.8},
    crema = {1, 0.96, 0.85}, panel = {0.06, 0.06, 0.13}, panel2 = {0.16, 0.14, 0.32},
}
local ARCOIRIS = {{1, 0.35, 0.35}, {1, 0.65, 0.2}, {1, 0.9, 0.3}, {0.4, 0.95, 0.45}, {0.4, 0.75, 1}, {0.75, 0.5, 1}}
local blancoForzado = false
local function color(c, a)
    if blancoForzado then lg.setColor(1, 1, 1, a or 1) else lg.setColor(c[1], c[2], c[3], a or 1) end
end
local function setc(r, g, b, a)
    if blancoForzado then lg.setColor(1, 1, 1, a or 1) else lg.setColor(r, g, b, a or 1) end
end
local function rect(x, y, w, h) lg.rectangle("fill", x, y, w, h) end
local function solapa(ax, ay, aw, ah, bx, by, bw, bh)
    return ax < bx + bw and bx < ax + aw and ay < by + bh and by < ay + ah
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
-- (2.0) OPTIMIZADO: el ancho de cada texto se cuenta UNA vez y se guarda (antes se contaba letra por letra en cada cuadro)
--   (antes) local w = 0; for i = 1, #s do w = w + #glifo(s:sub(i, i))[1] + 1 end; return max(0, w - 1) * (t or 1)
FUENTE.anchos, FUENTE.nAnchos, FUENTE.limpios = {}, 0, {}
local function textoAncho(s, t)
    s = tostring(s)
    local a = FUENTE.anchos[s]
    if not a then
        local w = 0
        for i = 1, #s do w = w + #glifo(s:sub(i, i))[1] + 1 end
        a = max(0, w - 1)
        if FUENTE.nAnchos > 800 then FUENTE.anchos, FUENTE.nAnchos, FUENTE.limpios = {}, 0, {} end   -- no crece sin fin
        FUENTE.anchos[s] = a
        FUENTE.nAnchos = FUENTE.nAnchos + 1
    end
    return a * (t or 1)
end
local function texto(s, x, y, t, col, a)
    t = t or 1
    if col then color(col, a) end
    s = tostring(s)
    -- if s:find(FUENTE.raro) then s = s:gsub(FUENTE.raro, " ") end   (antes)
    local l = FUENTE.limpios[s]   -- (2.0) cada texto se revisa una sola vez
    if not l then
        l = s:gsub(FUENTE.raro, " ")
        FUENTE.limpios[s] = l
        FUENTE.nAnchos = FUENTE.nAnchos + 1
        if FUENTE.nAnchos > 1600 then FUENTE.anchos, FUENTE.nAnchos, FUENTE.limpios = {}, 0, {} end
    end
    s = l
    lg.setFont(FUENTE.img)
    lg.print(s, floor(x), floor(y), 0, t, t)
end
local function textoCentro(s, y, t, col, a) texto(s, (W - textoAncho(s, t)) / 2, y, t, col, a) end
local function textoCentroEn(s, cx, y, t, col, a) texto(s, cx - textoAncho(s, t) / 2, y, t, col, a) end
local function textoSombra(s, x, y, t, col)
    texto(s, x + (t or 1), y + (t or 1), t, C.negro, 0.7); texto(s, x, y, t, col)
end
-- letras que bailan con sombra (para el logo y los carteles)
local function textoBaila(s, cx, y, t, cols, fuerza)
    local x = floor(cx - textoAncho(s, t) / 2)
    for i = 1, #s do
        local ch = s:sub(i, i)
        local dy = floor(sin(tiempo * 3 + i * 0.7) * (fuerza or 2))
        texto(ch, x + max(1, floor(t / 2)), y + dy + max(1, floor(t / 2)), t, C.negro, 0.65)
        texto(ch, x, y + dy, t, cols[(i - 1) % #cols + 1])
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
local function panel(x, y, w, h, borde, fondo, a)
    color(fondo or C.panel, a or 0.92); rect(x, y, w, h)
    color(borde or C.gris); lg.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1)
end
local COL_BOTON = {A = {0.3, 0.85, 0.4}, B = {1, 0.35, 0.35}, X = {0.35, 0.6, 1}, Y = {1, 0.85, 0.3}}
local function botones(lista, y)
    local total = 0
    for _, b in ipairs(lista) do total = total + textoAncho(b[1]) + 6 + textoAncho(b[2]) + 10 end
    local x = floor((W - total + 10) / 2)
    for _, b in ipairs(lista) do
        local wb = textoAncho(b[1]) + 4
        color(COL_BOTON[b[1]] or C.gris); lg.rectangle("fill", x, y - 1, wb, 7, 2, 2)
        texto(b[1], x + 2, y, 1, C.negro)
        x = x + wb + 2
        texto(b[2], x, y, 1, C.crema)
        x = x + textoAncho(b[2]) + 10
    end
end
local COLS_LIGA = {C.cian, C.blanco}
local COLS_OH = {C.rojo, C.naranja}
local BOT_TITULO = {{"A", "ELEGIR"}, {"^", "MOVER"}}
local BOT_HEROES = {{"<>", "OTRO HEROE"}, {"B", "ATRAS"}}
local BOT_TIENDA = {{"A", "COMPRAR"}, {"B", "SEGUIR"}}

-- =====================================================================
-- CONTROLES
-- =====================================================================
local IN = {act = {}, ant = {}, pres = {}, ultimo = 0, js = {}, jsT = 0}
local TECLAS = {izq = {"left", "a"}, der = {"right", "d"}, arriba = {"up", "w"}, abajo = {"down", "s"},
    a = {"z", "space"}, b = {"x"}, x = {"c"}, y = {"v"}, l = {"q"}, r = {"e"}, start = {"return", "kpenter"},
    esc = {"escape"}}
local BOTONES = {izq = "dpleft", der = "dpright", arriba = "dpup", abajo = "dpdown", a = "a", b = "b", x = "x", y = "y",
    l = "leftshoulder", r = "rightshoulder", start = "start"}
function IN.leer(dt)
    local ahora = love.timer.getTime()
    local salto = ahora - IN.ultimo > 0.2      -- el juego estuvo en pausa (menu rapido): no cuenta lo apretado
    IN.ultimo = ahora
    IN.jsT = IN.jsT - dt
    if IN.jsT <= 0 then IN.js = love.joystick.getJoysticks(); IN.jsT = 2 end
    local js = IN.js
    local ax, ay = 0, 0
    for _, j in ipairs(js) do
        if j:isConnected() and j:isGamepad() then
            if j:isGamepadDown("back") and j:isGamepadDown("start") then IN.salir = true end
            local a1, a2 = j:getGamepadAxis("leftx"), j:getGamepadAxis("lefty")
            if abs(a1) > abs(ax) then ax = a1 end
            if abs(a2) > abs(ay) then ay = a2 end
        end
    end
    for id, ks in pairs(TECLAS) do
        local d = love.keyboard.isDown(unpack(ks))
        if not d and BOTONES[id] then
            for _, j in ipairs(js) do
                if j:isConnected() and j:isGamepad() and j:isGamepadDown(BOTONES[id]) then d = true; break end
            end
        end
        if not d then
            if id == "izq" then d = ax < -0.5 elseif id == "der" then d = ax > 0.5
            elseif id == "arriba" then d = ay < -0.5 elseif id == "abajo" then d = ay > 0.5 end
        end
        IN.ant[id] = IN.act[id]
        IN.act[id] = d
        IN.pres[id] = d and not IN.ant[id] and not salto
    end
end

-- =====================================================================
-- PARTIDA GUARDADA
-- =====================================================================
local save
local DEF = {sonido = true, record = 0, monedas = 0, vida = 0, fuerza = 0, recarga = 0, iman = 0, ganadas = 0,
    partida = false, pnivel = 1, pvuelta = 1, pvidas = 3, ppuntos = 0}
local ARCHIVO = "liga.sav"
local function guardar()
    if not save then return end
    local partes = {"return {"}
    for k, v in pairs(DEF) do
        local x = save[k]
        if type(x) == "number" then x = floor(x) end
        partes[#partes + 1] = k .. "=" .. tostring(x) .. ","
    end
    partes[#partes + 1] = "}"
    love.filesystem.write(ARCHIVO, table.concat(partes))
end
local function cargarPartida()
    save = {}
    local t
    if love.filesystem.getInfo(ARCHIVO) then
        local ok, f = pcall(love.filesystem.load, ARCHIVO)
        if ok and f then
            local ok2, r = pcall(f)
            if ok2 and type(r) == "table" then t = r end
        end
    end
    for k, v in pairs(DEF) do
        if t and type(t[k]) == type(v) then save[k] = t[k] else save[k] = v end
    end
end

-- =====================================================================
-- SONIDOS Y MUSICA (generados aqui mismo)
-- =====================================================================
local Son = {sfx = {}, musica = nil}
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
local function ruido() return rnd() * 2 - 1 end
local function notas(lista, paso)
    return function(t) return cuadrada(lista[min(#lista, floor(t / paso) + 1)], t) end
end
function Son.cargar()
    local s = Son.sfx
    s.plasma  = generar(0.09, function(t, p) return cuadrada(1000 - p * 600, t) end, 0.07)
    s.flecha  = generar(0.1, function(t, p) return cuadrada(1500 - p * 1000, t) * 0.6 + ruido() * 0.2 end, 0.06)
    s.puno    = generar(0.13, function(t, p) return ruido() * (1 - p) * 0.8 + cuadrada(110 - p * 40, t) * 0.5 end, 0.2)
    s.temblor = generar(0.7, function(t, p) return ruido() * 0.7 + cuadrada(48 + sin(t * 30) * 10, t) * 0.5 end, 0.25)
    s.rayo    = generar(0.2, function(t, p) return ruido() * 0.6 + cuadrada(1800 * (1 - p) + 200, t) * 0.4 end, 0.1)
    s.escudo  = generar(0.45, function(t, p) return cuadrada(400 + p * 700 + sin(t * 60) * 40, t) end, 0.07)
    s.cohete  = generar(0.5, function(t, p) return ruido() * 0.5 + cuadrada(300 + p * 600, t) * 0.4 end, 0.12)
    s.salto   = generar(0.12, function(t, p) return cuadrada(300 + p * 500, t) end, 0.07)
    s.golpe   = generar(0.07, function(t, p) return ruido() * 0.6 + cuadrada(600 - p * 300, t) * 0.4 end, 0.12)
    s.apaga   = generar(0.3, function(t, p) return ruido() * (1 - p) * 0.5 + cuadrada(900 - p * 700, t) * 0.5 end, 0.13)
    s.ting    = generar(0.12, function(t) return cuadrada(2100, t) * 0.7 + cuadrada(3150, t) * 0.3 end, 0.06)
    s.dano    = generar(0.25, function(t, p) return cuadrada(240 - p * 140, t) end, 0.18)
    s.moneda  = generar(0.08, function(t) return cuadrada(t < 0.035 and 988 or 1319, t) end, 0.06)
    s.power   = generar(0.4, notas({523, 659, 784, 1047, 1319}, 0.08), 0.12)
    s.menu    = generar(0.04, function(t) return cuadrada(760, t) end, 0.07)
    s.cambio  = generar(0.15, function(t, p) return cuadrada(500 + p * 900, t) * 0.6 + ruido() * 0.2 end, 0.09)
    s.error   = generar(0.15, function(t) return cuadrada(130, t) end, 0.13)
    s.dispara = generar(0.15, function(t, p) return cuadrada(500 - p * 350, t) end, 0.07)
    s.boom    = generar(0.5, function(t, p) return ruido() * (1 - p) + cuadrada(70, t) * 0.3 end, 0.22)
    s.boom2   = generar(0.2, function(t, p) return ruido() * (1 - p) * 0.8 end, 0.12)
    s.alarma  = generar(0.6, function(t) return cuadrada((floor(t / 0.15) % 2 == 0) and 880 or 660, t) end, 0.08)
    s.jefe    = generar(1.0, function(t) return cuadrada(90 + sin(t * 20) * 30, t) * 0.7 + ruido() * 0.3 end, 0.2)
    s.tren    = generar(0.8, function(t, p) return ruido() * 0.5 + cuadrada(60 + p * 40, t) * 0.5 end, 0.18)
    s.listo   = generar(0.35, notas({784, 988, 1175}, 0.1), 0.1)
    s.gana    = generar(1.4, notas({523, 659, 784, 1047, 784, 1047, 1319}, 0.18), 0.14)
    s.perdio  = generar(1.0, notas({392, 349, 330, 262}, 0.22), 0.13)
    -- musica: marcha de heroes (original), cuadrada + bajo
    local sr, bpm = 22050, 140
    local paso = 60 / bpm / 2
    local mel = {67, 0, 67, 72, 74, 0, 76, 74, 72, 0, 69, 72, 74, 0, 0, 0,
                 67, 0, 67, 72, 74, 0, 76, 79, 81, 79, 76, 74, 72, 0, 0, 0,
                 76, 0, 76, 74, 72, 0, 74, 76, 79, 0, 76, 74, 72, 0, 69, 0,
                 67, 0, 69, 72, 74, 0, 72, 74, 76, 74, 72, 71, 72, 0, 0, 0}
    local baj = {48, 48, 53, 53, 45, 45, 43, 43, 48, 48, 53, 53, 41, 43, 48, 48}
    local n = floor(#mel * paso * sr)
    local sd = love.sound.newSoundData(n, sr, 16, 1)
    local function hz(m) return 440 * 2 ^ ((m - 69) / 12) end
    for i = 0, n - 1 do
        local t = i / sr
        local k = floor(t / paso)
        local tt = t - k * paso
        local v = 0
        local m = mel[k % #mel + 1]
        if m > 0 then v = v + cuadrada(hz(m), t) * 0.32 * max(0, 1 - tt / paso * 0.8) end
        local b = baj[floor(k / 4) % #baj + 1]
        local fb = hz(b)
        local fase = (t * fb) % 1
        v = v + (abs(fase * 4 - 2) - 1) * 0.42
        if k % 2 == 0 and tt < 0.03 then v = v + ruido() * 0.25 end
        sd:setSample(i, v * 0.22)
    end
    Son.musica = love.audio.newSource(sd, "static")
    Son.musica:setLooping(true)
    Son.musica:setVolume(0.55)
end
local function sonar(n)
    if not save or not save.sonido then return end
    local s = Son.sfx[n]
    if s then s:stop(); s:play() end
end

-- =====================================================================
-- LOS HEROES
-- =====================================================================
local HEROES = {
    {id = "volto", nombre = "VOLTO", tipo = "ROBOT VOLADOR", col = {0.35, 0.6, 1}, vel = 82, salto = 250, costo = 100,
     b = "DISPARO DE PLASMA", y = "LLUVIA DE COHETES", extra = "MANTEN A EN EL AIRE Y VUELA UN RATO. LOS COHETES BUSCAN A LOS ROBOTS."},
    {id = "lira", nombre = "LIRA", tipo = "ARQUERA LASER", col = {0.3, 0.9, 0.78}, vel = 92, salto = 262, costo = 100,
     b = "FLECHAS QUE REBOTAN", y = "ABANICO DE FLECHAS", extra = "ARRIBA O ABAJO APUNTA. LAS FLECHAS REBOTAN EN EL SUELO, EL TECHO Y LAS ORILLAS."},
    {id = "roco", nombre = "ROCO", tipo = "GIGANTE DE PIEDRA", col = {0.78, 0.68, 0.55}, vel = 64, salto = 238, costo = 100,
     b = "PUNO DE ROCA", y = "TERREMOTO", extra = "SU PUNO ROMPE LOS ESCUDOS. CASI NO LO EMPUJAN. EL TERREMOTO MAREA A LOS ROBOTS."},
    {id = "chispa", nombre = "CHISPA", tipo = "MAGO DEL RAYO", col = {1, 0.86, 0.3}, vel = 80, salto = 250, costo = 70,
     b = "RAYO EN CADENA", y = "ESCUDO MAGICO", extra = "EL RAYO SALTA DE ROBOT EN ROBOT. EL ESCUDO TE CUIDA Y APAGA A LOS QUE LO TOCAN."},
}
for _, h in ipairs(HEROES) do
    h.ini = h.nombre:sub(1, 1)
    h.txtB = "B: " .. h.b
    h.txtY = "Y: " .. h.y
    h.grito = h.y .. "!"
end
local VTXT = {}
for i = 0, 9 do VTXT[i] = "x" .. i end

-- =====================================================================
-- EL ESTADO DEL JUEGO
-- =====================================================================
local G = {estado = "titulo", P = {heroe = 1, vidas = 3}, ene = {}, balas = {}, ebalas = {}, parts = {}, mon = {}, items = {},
    rayos = {}, ondas = {}, flot = {}, en = {60, 60, 60, 60}, camX = 0, temblor = 0, nivel = 1, vuelta = 1, puntos = 0,
    plats = {}, huecos = {}, laseres = {}, oleadas = {}, largo = 2000, arena = 1700, sigue = 0, tsel = 1,
    txtMon = "0", txtPts = "000000"}

local NIVELES = {
    {nombre = "LAS CALLES", sub = "LOS ROBOTS ALIENIGENAS LLEGARON A LA CIUDAD!", oleadas = 4,
     pool = {"patas", "patas", "patas", "saltarin"}, jefe = "arana", jefeNombre = "TANQUE ARANA"},
    {nombre = "LAS AZOTEAS", sub = "SALTA LOS HUECOS ENTRE LOS EDIFICIOS", oleadas = 5,
     pool = {"patas", "dron", "saltarin", "patas"}, jefe = "halcon", jefeNombre = "HALCON DE HIERRO", huecos = true},
    {nombre = "EL METRO", sub = "LOS ROBOTS SE ESCONDEN BAJO LA CIUDAD", oleadas = 5,
     pool = {"patas", "escudo", "dron", "lanza", "saltarin"}, jefe = "tren", jefeNombre = "TREN TALADRO"},
    {nombre = "LA NAVE NODRIZA", sub = "ENTRA A LA NAVE Y APAGA AL JEFE. CUIDADO CON LOS LASERES!", oleadas = 6,
     pool = {"patas", "escudo", "dron", "lanza", "saltarin", "dron"}, jefe = "cerebro", jefeNombre = "CEREBRO ESTELAR", laseres = true},
}
for _, n in ipairs(NIVELES) do n.lineas = envolver(n.sub, 220) end

local TIPOS = {
    patas    = {vida = 3, vel = 30, w = 14, h = 20, puntos = 100, monedas = 2},
    saltarin = {vida = 2, vel = 0, w = 14, h = 15, puntos = 120, monedas = 2},
    dron     = {vida = 2, vel = 45, w = 18, h = 10, puntos = 150, monedas = 3, vuela = true},
    escudo   = {vida = 6, vel = 20, w = 16, h = 22, puntos = 200, monedas = 4, escudo = true},
    lanza    = {vida = 3, vel = 28, w = 14, h = 20, puntos = 180, monedas = 3},
    arana    = {vida = 55, w = 70, h = 46, puntos = 2000, monedas = 20, jefe = true},
    halcon   = {vida = 65, w = 64, h = 26, puntos = 2500, monedas = 22, jefe = true, vuela = true},
    tren     = {vida = 85, w = 90, h = 40, puntos = 3000, monedas = 25, jefe = true},
    cerebro  = {vida = 110, w = 50, h = 54, puntos = 4000, monedas = 30, jefe = true, vuela = true},
}

local Fx, Jug, Bala, EBala, Ene, IA, Item, Nivel, Partida, Onda = {}, {}, {}, {}, {}, {}, {}, {}, {}, {}
local Dib, Fondo, Titulo, HeroesVer, Tienda = {}, {lejos = {}, medio = {}}, {}, {}, {}

-- =====================================================================
-- EFECTOS (chispas, rayos, textos que flotan, carteles)
-- =====================================================================
local MAXP = 160
Fx.libres = {}   -- (2.0) chispas apagadas que se vuelven a usar
function Fx.chispas(x, y, col, n, vel, grav)
    local ps = G.parts
    for _ = 1, n do
        if #ps >= MAXP then return end
        local a = rnd() * pi * 2
        local v = (vel or 60) * (0.3 + rnd() * 0.7)
        -- ps[#ps + 1] = {x = x, y = y, vx = cos(a) * v, vy = sin(a) * v - 20, vida = 0.3 + rnd() * 0.4, col = col, g = grav or 120}   (antes)
        local lib = Fx.libres   -- (2.0) las chispas se reusan: no crean basura
        local p = lib[#lib]
        if p then lib[#lib] = nil else p = {} end
        p.x, p.y, p.vx, p.vy, p.vida, p.col, p.g = x, y, cos(a) * v, sin(a) * v - 20, 0.3 + rnd() * 0.4, col, grav or 120
        ps[#ps + 1] = p
    end
end
function Fx.texto(s, x, y, col)
    if #G.flot < 10 then G.flot[#G.flot + 1] = {s = s, x = x, y = y, t = 1, col = col or C.blanco} end
end
function Fx.rayo(x1, y1, x2, y2)
    if #G.rayos >= 12 then return end
    local pts = {x1, y1}
    for k = 1, 5 do
        local f = k / 6
        pts[#pts + 1] = x1 + (x2 - x1) * f + rnd(-3, 3)
        pts[#pts + 1] = y1 + (y2 - y1) * f + rnd(-6, 6)
    end
    pts[#pts + 1] = x2; pts[#pts + 1] = y2
    G.rayos[#G.rayos + 1] = {pts = pts, t = 0.18}
end
function Fx.banner(s1, s2, t) G.banner = {s1 = s1, s2 = s2, t = t or 2} end
function Fx.aviso(s, t, col) G.aviso = {s = s, t = t or 1.5, col = col or C.amarillo} end
local function quitarViejos(L, dt)
    for i = #L, 1, -1 do
        local o = L[i]
        o.t = o.t - dt
        if o.t <= 0 then L[i] = L[#L]; L[#L] = nil end
    end
end
function Fx.update(dt)
    local ps = G.parts
    for i = #ps, 1, -1 do
        local p = ps[i]
        p.vida = p.vida - dt
        -- if p.vida <= 0 then ps[i] = ps[#ps]; ps[#ps] = nil   (antes)
        if p.vida <= 0 then ps[i] = ps[#ps]; ps[#ps] = nil; Fx.libres[#Fx.libres + 1] = p   -- (2.0)
        else
            p.vx = p.vx * (1 - dt * 2); p.vy = p.vy + p.g * dt
            p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt
        end
    end
    for _, f in ipairs(G.flot) do f.y = f.y - 18 * dt end
    quitarViejos(G.flot, dt)
    quitarViejos(G.rayos, dt)
    if G.banner then G.banner.t = G.banner.t - dt; if G.banner.t <= 0 then G.banner = nil end end
    if G.aviso then G.aviso.t = G.aviso.t - dt; if G.aviso.t <= 0 then G.aviso = nil end end
end

-- =====================================================================
-- EL NIVEL: oleadas, huecos, plataformas, laseres y la arena del jefe
-- =====================================================================
local ESP = 420     -- distancia entre oleadas
function Nivel.armar(n)
    local N = NIVELES[n]
    G.niv, G.nivel = N, n
    G.oleadas, G.plats, G.huecos, G.laseres = {}, {}, {}, {}
    for i = 1, N.oleadas do G.oleadas[i] = {x = 300 + (i - 1) * ESP, i = i, hecha = false} end
    G.largo = 300 + N.oleadas * ESP + 200
    G.arena = G.largo - W
    for i, o in ipairs(G.oleadas) do
        G.plats[#G.plats + 1] = {x = o.x - 70 + (i % 3) * 8, y = SUELO - 44, w = 52}
        if n >= 2 then G.plats[#G.plats + 1] = {x = o.x + 30, y = SUELO - 84, w = 46} end
        if N.huecos then
            local hx = o.x + ESP / 2
            G.huecos[#G.huecos + 1] = {x0 = hx - 16, x1 = hx + 16}
            G.plats[#G.plats + 1] = {x = hx - 70, y = SUELO - 40, w = 36}
        end
        if N.laseres then G.laseres[#G.laseres + 1] = {x = o.x + ESP / 2, fase = i * 0.9} end
    end
    G.plats[#G.plats + 1] = {x = G.arena + 34, y = SUELO - 50, w = 58}
    G.plats[#G.plats + 1] = {x = G.arena + W - 92, y = SUELO - 50, w = 58}
end
function Nivel.hueco(x)
    for _, g in ipairs(G.huecos) do if x > g.x0 and x < g.x1 then return true end end
    return false
end
-- hay suelo debajo de [a, b] (solo te caes si estas todo encima del hueco)
function Nivel.haySuelo(a, b)
    for _, g in ipairs(G.huecos) do if a >= g.x0 and b <= g.x1 then return false end end
    return true
end
function Nivel.lejosDeHueco(x)
    for _, g in ipairs(G.huecos) do if x > g.x0 - 30 and x < g.x1 + 16 then return false end end
    return true
end
function Nivel.empezar(n)
    Nivel.armar(n)
    G.ene, G.balas, G.ebalas, G.parts, G.mon, G.items, G.rayos, G.ondas, G.flot = {}, {}, {}, {}, {}, {}, {}, {}, {}
    G.camX, G.bloqueo, G.oleadaAct = 0, nil, nil
    G.jefeActivo, G.jefe, G.listoT = false, nil, nil
    G.sigue, G.banner, G.aviso, G.temblor = 0, nil, nil, 0
    Jug.reset(40)
    G.seguroX = 40
    save.partida, save.pnivel, save.pvuelta, save.pvidas, save.ppuntos = true, n, G.vuelta, G.P.vidas, G.puntos
    guardar()
    Partida.sumarMonedas(0); Partida.sumarPuntos(0)
    G.txtNivel = "NIVEL " .. n .. (G.vuelta > 1 and ("   VUELTA " .. G.vuelta) or "")
    G.estado, G.introT = "intro", 0
end
function Nivel.crearJefe()
    local tipo = G.niv.jefe
    local e
    if tipo == "arana" then e = Ene.nuevo("arana", G.arena + W - 100, SUELO - 46 - 90)
    elseif tipo == "halcon" then e = Ene.nuevo("halcon", G.arena + W - 80, -40); e.t = 4
    elseif tipo == "tren" then e = Ene.nuevo("tren", G.arena + W - 70, SUELO - 40)
    else e = Ene.nuevo("cerebro", G.arena + W - 90, -60) end
    return e
end
function Nivel.update(dt)
    local P = G.P
    local pcx = P.x + P.w / 2
    local o = G.oleadaAct
    if not o then
        for _, w in ipairs(G.oleadas) do
            if not w.hecha and pcx >= w.x - 30 then
                G.oleadaAct = w
                G.bloqueo = max(G.camX, w.x - W / 2)
                w.cola = min(12, 2 + w.i + (G.nivel - 1) + (G.vuelta - 1) * 2)
                w.spawnT = 0.3
                Fx.aviso("ALTO! VIENEN ROBOTS!", 1.6, C.rojo)
                break
            end
        end
    else
        o.spawnT = o.spawnT - dt
        local vivos = #G.ene
        local tope = 3 + floor(G.nivel / 2) + (G.vuelta > 1 and 1 or 0)
        if o.cola > 0 and o.spawnT <= 0 and vivos < tope then
            o.cola = o.cola - 1
            o.spawnT = 0.7 + rnd() * 0.6
            local pool = G.niv.pool
            local tipo = pool[rnd(1, #pool)]
            local T = TIPOS[tipo]
            local lado = rnd() < 0.6 and 1 or -1
            if pcx > G.bloqueo + W - 70 then lado = -1 elseif pcx < G.bloqueo + 70 then lado = 1 end
            local x = lado > 0 and (G.bloqueo + W + 6) or (G.bloqueo - 6 - T.w)
            Ene.nuevo(tipo, x, T.vuela and -20 or nil)
        elseif o.cola <= 0 and vivos == 0 then
            o.hecha = true
            G.oleadaAct, G.bloqueo = nil, nil
            G.sigue = 3
            sonar("listo")
        end
    end
    -- el jefe
    if not G.jefeActivo and not G.oleadaAct and pcx >= G.arena + 70 then
        G.jefeActivo = true
        G.bloqueo = G.arena
        G.jefe = Nivel.crearJefe()
        Fx.banner("CUIDADO!", G.niv.jefeNombre, 2.4)
        sonar("jefe")
    end
    -- la camara solo avanza
    local meta = G.bloqueo or (P.x - 120)
    meta = max(G.camX, min(meta, G.arena))
    G.camX = G.camX + (meta - G.camX) * min(1, dt * 5)
    if abs(meta - G.camX) < 0.5 then G.camX = meta end
    -- laseres de la nave
    for _, L in ipairs(G.laseres) do
        local c = (tiempo + L.fase) % 3.6
        L.on = c < 1.6
        L.aviso = c > 2.9
        if L.on and P.x + P.w > L.x - 3 and P.x < L.x + 3 then Jug.dano(1, L.x) end
    end
    if G.listoT then
        G.listoT = G.listoT - dt
        if G.listoT <= 0 then Nivel.terminar() end
    end
end
function Nivel.jefeVencido(e)
    G.listoT = 2.6
    G.ebalas = {}
    G.temblor = 0.8
    G.P.inv = 6
    for _, o in ipairs(G.ene) do if o ~= e and not o.muerto then Ene.apagar(o) end end
    Fx.banner("JEFE APAGADO!", "JUNTA LAS MONEDAS!", 2.4)
end
function Nivel.terminar()
    for _, m in ipairs(G.mon) do Partida.sumarMonedas(m.v) end
    G.mon = {}
    local bono = 10 * G.nivel * G.vuelta
    Partida.sumarMonedas(bono)
    G.txtBono = "+" .. bono .. " MONEDAS DE PREMIO"
    if G.puntos > save.record then save.record = G.puntos end
    guardar()
    G.estado, G.listoT, G.listoT2 = "listo", nil, 0
    sonar("gana")
end

-- =====================================================================
-- PARTIDA
-- =====================================================================
function Partida.sumarMonedas(n) save.monedas = save.monedas + n; G.txtMon = tostring(save.monedas) end
function Partida.sumarPuntos(n) G.puntos = G.puntos + n; G.txtPts = string.format("%06d", G.puntos) end
function Partida.nueva()
    G.vuelta, G.puntos = 1, 0
    G.P.vidas, G.P.heroe = 3, 1
    G.en = {60, 60, 60, 60}
    Nivel.empezar(1)
end
function Partida.continuar()
    G.vuelta, G.puntos = save.pvuelta, save.ppuntos
    G.P.vidas, G.P.heroe = max(1, save.pvidas), 1
    G.en = {60, 60, 60, 60}
    Nivel.empezar(max(1, min(4, save.pnivel)))
end

-- =====================================================================
-- EL JUGADOR (el heroe que esta en la calle)
-- =====================================================================
function Jug.reset(x)
    local P = G.P
    P.x, P.y, P.w, P.h = x, SUELO - 24, 14, 24
    P.vx, P.vy, P.kx = 0, 0, 0
    P.dir, P.suelo, P.sobrePlat, P.coyote, P.fuel = 1, true, false, 0, 1.4
    P.inv, P.cd, P.anim, P.ataT, P.espT = 1, 0, 0, 0, 0
    P.escudo, P.estrella, P.bajar, P.cambioT, P.vuela = 0, 0, 0, 0, false
    P.vidaMax = 5 + save.vida
    P.vida = P.vidaMax
end
function Jug.fuerza() return 1 + 0.25 * save.fuerza end
function Jug.cargar(k, n) G.en[k] = min(100, G.en[k] + n) end
function Jug.dano(n, desdeX, forzar)
    local P = G.P
    if G.estado ~= "juego" then return end
    if not forzar and (P.inv > 0 or P.escudo > 0 or P.estrella > 0) then return end
    P.vida = P.vida - n
    P.inv = 1.3
    local k = HEROES[P.heroe].id == "roco" and 50 or 150
    P.kx = ((P.x + P.w / 2) < desdeX) and -k or k
    if not forzar then P.vy = -120 end
    sonar("dano")
    G.temblor = max(G.temblor, 0.2)
    Fx.chispas(P.x + 7, P.y + 12, C.rojo, 8, 70)
    if P.vida <= 0 then
        P.vidas = P.vidas - 1
        if P.vidas <= 0 then
            G.estado, G.perdioT = "perdio", 0
            save.pvidas = 3
            if G.puntos > save.record then save.record = G.puntos end
            guardar()
            sonar("perdio")
        else
            P.vida = P.vidaMax
            P.inv = 2.5
            G.ebalas = {}
            Fx.banner("OTRA VIDA!", "LA LIGA NO SE RINDE", 1.8)
        end
    end
end
function Jug.update(dt)
    local P = G.P
    local h = HEROES[P.heroe]
    P.inv = max(0, P.inv - dt); P.cd = max(0, P.cd - dt); P.ataT = max(0, P.ataT - dt); P.espT = max(0, P.espT - dt)
    P.escudo = max(0, P.escudo - dt); P.estrella = max(0, P.estrella - dt); P.bajar = max(0, P.bajar - dt)
    P.cambioT = max(0, P.cambioT - dt)
    -- cambiar de heroe con L / R
    if IN.pres.l or IN.pres.r then
        P.heroe = (P.heroe - 1 + (IN.pres.r and 1 or -1)) % 4 + 1
        h = HEROES[P.heroe]
        P.cambioT = 1
        sonar("cambio")
        Fx.chispas(P.x + 7, P.y + 12, h.col, 14, 70)
    end
    -- caminar
    local mx = (IN.act.der and 1 or 0) - (IN.act.izq and 1 or 0)
    if mx ~= 0 then P.dir = mx end
    local vel = h.vel * (P.estrella > 0 and 1.2 or 1)
    if h.id == "roco" and P.ataT > 0 then vel = vel * 0.3 end
    P.x = P.x + (mx * vel + P.kx) * dt
    P.kx = P.kx * max(0, 1 - dt * 7)
    P.anim = (mx ~= 0) and (P.anim + dt) or 0
    P.mueve = mx ~= 0
    local izq = G.camX + 2
    local der = G.bloqueo and (G.bloqueo + W - P.w - 2) or (G.largo - P.w - 2)
    P.x = max(izq, min(der, P.x))
    -- saltar / volar
    P.vuela = false
    if IN.pres.a and IN.act.abajo and P.sobrePlat then
        P.bajar = 0.25
    elseif IN.pres.a and (P.suelo or P.coyote > 0) then
        P.vy = -h.salto; P.suelo = false; P.coyote = 0
        sonar("salto")
    elseif h.id == "volto" and IN.act.a and not P.suelo and P.vy > -60 and P.fuel > 0 then
        P.vy = max(-75, P.vy - 1100 * dt)
        P.fuel = P.fuel - dt
        P.vuela = true
        if rnd() < 0.5 then Fx.chispas(P.x + 7 - P.dir * 7, P.y + 16, C.naranja, 1, 30, 200) end
    end
    if not IN.act.a and P.vy < -110 then P.vy = -110 end      -- salto corto si sueltas A
    P.vy = min(380, P.vy + GRAV * dt)
    local pieAnt = P.y + P.h
    P.y = P.y + P.vy * dt
    local pie = P.y + P.h
    P.suelo, P.sobrePlat = false, false
    if P.vy >= 0 then
        if P.bajar <= 0 then
            for _, p in ipairs(G.plats) do
                if P.x + P.w > p.x + 1 and P.x < p.x + p.w - 1 and pieAnt <= p.y + 1 and pie >= p.y then
                    P.y = p.y - P.h; P.vy = 0; P.suelo = true; P.sobrePlat = true
                    break
                end
            end
        end
        if not P.suelo and pie >= SUELO and pieAnt <= SUELO + 3 and Nivel.haySuelo(P.x + 3, P.x + P.w - 3) then
            P.y = SUELO - P.h; P.vy = 0; P.suelo = true
        end
    end
    if P.suelo then
        P.coyote = 0.1; P.fuel = 1.4
        if not P.sobrePlat and Nivel.lejosDeHueco(P.x + 7) then G.seguroX = P.x end
    else
        P.coyote = P.coyote - dt
    end
    if P.y > H + 30 then
        -- se cayo por un hueco: regresa a la orilla y pierde un corazon
        P.x = max(G.camX + 10, G.seguroX or (G.camX + 20))
        P.y = SUELO - P.h - 40; P.vy = 0
        Jug.dano(1, P.x, true)
        P.kx = 0
        Fx.texto("CUIDADO!", P.x - 10, P.y - 8, C.amarillo)
    end
    -- atacar (B) y poder especial (Y)
    if IN.pres.b and P.cd <= 0 then Jug.atacar(h) end
    if IN.pres.y then
        if G.en[P.heroe] >= h.costo then
            G.en[P.heroe] = G.en[P.heroe] - h.costo
            Jug.especial(h)
        else
            sonar("error")
            Fx.texto("FALTA PODER", P.x - 14, P.y - 10, C.gris)
        end
    end
    -- el poder de todos se llena solito
    local rec = 5 * (1 + 0.4 * save.recarga) * dt
    for i = 1, 4 do G.en[i] = min(100, G.en[i] + rec) end
    -- el escudo y la estrella apagan a los que los tocan
    if P.escudo > 0 or P.estrella > 0 then
        local r = P.escudo > 0 and 8 or 0
        for _, e in ipairs(G.ene) do
            if not e.muerto and e.toqueT <= 0 and solapa(P.x - r, P.y - r, P.w + r * 2, P.h + r * 2, e.x, e.y, e.w, e.h) then
                Ene.danar(e, P.estrella > 0 and 2 or 1, (e.x > P.x) and 1 or -1, 120)
                e.toqueT = 0.35
            end
        end
    end
end
function Jug.atacar(h)
    local P = G.P
    local f = Jug.fuerza()
    local cx = P.x + P.w / 2
    P.ataT = 0.2
    if h.id == "volto" then
        P.cd = 0.22
        Bala.nueva("plasma", cx + P.dir * 9, P.y + 9, P.dir * 230, 0, f)
        sonar("plasma")
    elseif h.id == "lira" then
        P.cd = 0.3
        local vy = 0
        if IN.act.arriba then vy = -150 elseif IN.act.abajo and not P.suelo then vy = 150 end
        local vx = (vy == 0) and 240 or 190
        Bala.nueva("flecha", cx + P.dir * 7, P.y + 8, P.dir * vx, vy, f)
        sonar("flecha")
    elseif h.id == "roco" then
        P.cd, P.ataT = 0.42, 0.25
        local hx = P.dir > 0 and (P.x + P.w) or (P.x - 22)
        local pego = false
        for _, e in ipairs(G.ene) do
            if not e.muerto and solapa(hx, P.y - 4, 22, 28, e.x, e.y, e.w, e.h) then
                if e.T.escudo and not e.roto then
                    e.roto = true
                    Fx.texto("ESCUDO ROTO!", e.x - 12, e.y - 10, C.amarillo)
                    Fx.chispas(e.x + e.w / 2, e.y + 10, C.cian, 8, 80)
                end
                Ene.danar(e, 3 * f, P.dir, 230)
                pego = true
            end
        end
        sonar("puno")
        Fx.chispas(hx + 11, P.y + 10, {0.7, 0.65, 0.55}, 4, 40)
        if pego then G.temblor = max(G.temblor, 0.12); Jug.cargar(P.heroe, 7) end
    elseif h.id == "chispa" then
        P.cd = 0.45
        Jug.rayoCadena(cx + P.dir * 8, P.y + 4, 2 * f)
    end
end
function Jug.rayoCadena(x, y, dmg)
    local P = G.P
    local usados = {}
    local px, py = x, y
    local n = 0
    for salto = 1, 4 do
        local mejor, md = nil, (salto == 1) and 125 or 85
        for _, e in ipairs(G.ene) do
            if not e.muerto and not usados[e] then
                local ex, ey = e.x + e.w / 2, e.y + e.h / 2
                local d = abs(ex - px) + abs(ey - py) * 0.7
                if (salto > 1 or (ex - px) * P.dir > -12) and d < md then mejor, md = e, d end
            end
        end
        if not mejor then break end
        usados[mejor] = true
        local ex, ey = mejor.x + mejor.w / 2, mejor.y + mejor.h / 2
        Fx.rayo(px, py, ex, ey)
        Ene.danar(mejor, salto == 1 and dmg or dmg * 0.6, P.dir, 50)
        px, py = ex, ey
        n = n + 1
    end
    if n == 0 then Fx.rayo(x, y, x + P.dir * 40, y + rnd(-8, 8)) else Jug.cargar(P.heroe, 5) end
    sonar("rayo")
end
function Jug.especial(h)
    local P = G.P
    local f = Jug.fuerza()
    local cx, cy = P.x + P.w / 2, P.y + 10
    P.espT = 0.6
    Fx.texto(h.grito, cx - textoAncho(h.grito) / 2, P.y - 14, h.col)
    if h.id == "volto" then
        local k = 0
        for _, e in ipairs(G.ene) do
            if not e.muerto and k < 8 then
                k = k + 1
                Bala.nueva("cohete", e.x + e.w / 2 + rnd(-6, 6), -10 - k * 16, 0, 250, 3 * f)
            end
        end
        for i = k + 1, 8 do Bala.nueva("cohete", G.camX + 20 + rnd() * (W - 40), -10 - i * 16, 0, 250, 3 * f) end
        sonar("cohete")
    elseif h.id == "lira" then
        for i = -3, 3 do
            local a = i * 0.26
            local b = Bala.nueva("flecha", cx, cy, P.dir * cos(a) * 250, sin(a) * 250, 1.5 * f)
            if b then b.reb = -2; b.vida = 2.2 end
        end
        sonar("flecha")
    elseif h.id == "roco" then
        G.temblor = 0.7
        sonar("temblor")
        for _, e in ipairs(G.ene) do
            if not e.muerto and e.x + e.w > G.camX and e.x < G.camX + W then
                if e.T.jefe then Ene.danar(e, 6 * f, 0, 0)
                elseif e.T.vuela then Ene.danar(e, 1 * f, 0, 0)
                else
                    Ene.danar(e, 4 * f, 0, 0)
                    e.atur = 1.8; e.vy = -130
                end
            end
        end
        for i = 0, 15 do Fx.chispas(G.camX + i * 20 + 10, SUELO - 2, {0.7, 0.6, 0.45}, 2, 60) end
    elseif h.id == "chispa" then
        P.escudo = 5
        sonar("escudo")
    end
end

-- =====================================================================
-- DISPAROS DE LOS HEROES
-- =====================================================================
function Bala.nueva(tipo, x, y, vx, vy, dmg)
    if #G.balas >= 40 then return nil end
    local b = {tipo = tipo, x = x, y = y, vx = vx, vy = vy, dmg = dmg, vida = (tipo == "cohete") and 3 or 1.6,
        reb = 0, heroe = G.P.heroe}
    if tipo == "flecha" then b.golpe = {} end
    G.balas[#G.balas + 1] = b
    return b
end
function Bala.explota(b)
    b.vida = 0
    Fx.chispas(b.x, b.y, C.naranja, 8, 90)
    Fx.chispas(b.x, b.y, C.amarillo, 4, 60)
    sonar("boom2")
    G.temblor = max(G.temblor, 0.1)
    for _, e in ipairs(G.ene) do
        if not e.muerto and solapa(b.x - 26, b.y - 26, 52, 52, e.x, e.y, e.w, e.h) then Ene.danar(e, b.dmg, 0, 0) end
    end
end
-- el robot del escudo tapa lo que le llega de frente
function Ene.bloquea(e, b)
    return e.T.escudo and not e.roto and b.vx * e.dir < 0 and abs(b.vy) < abs(b.vx) * 0.8
end
function Bala.update(dt)
    local L = G.balas
    for i = #L, 1, -1 do
        local b = L[i]
        b.vida = b.vida - dt
        b.x = b.x + b.vx * dt
        b.y = b.y + b.vy * dt
        local fuera = b.x < G.camX - 10 or b.x > G.camX + W + 10
        if b.tipo == "flecha" then
            if b.y >= SUELO - 1 and b.vy > 0 then b.vy = -b.vy; b.reb = b.reb + 1; Fx.chispas(b.x, SUELO - 1, C.rosa, 2, 30) end
            if b.y <= 22 and b.vy < 0 then b.vy = -b.vy; b.reb = b.reb + 1 end
            if (b.x <= G.camX + 1 and b.vx < 0) or (b.x >= G.camX + W - 1 and b.vx > 0) then
                b.vx = -b.vx; b.reb = b.reb + 1; fuera = false
                Fx.chispas(b.x, b.y, C.rosa, 2, 30)
            end
            if b.reb > 3 then b.vida = 0 end
        end
        if b.vida > 0 then
            for _, e in ipairs(G.ene) do
                if not e.muerto and b.x >= e.x - 2 and b.x <= e.x + e.w + 2 and b.y >= e.y - 2 and b.y <= e.y + e.h + 2 then
                    if b.tipo == "cohete" then
                        Bala.explota(b)
                        break
                    elseif b.tipo == "flecha" then
                        if not b.golpe[e] then
                            b.golpe[e] = true
                            if Ene.bloquea(e, b) then
                                b.vx = -b.vx; b.reb = b.reb + 1
                                sonar("ting"); Fx.chispas(b.x, b.y, C.cian, 3, 50)
                            else
                                Ene.danar(e, b.dmg, b.vx > 0 and 1 or -1, 70)
                                Jug.cargar(b.heroe, 4)
                            end
                        end
                    else
                        if Ene.bloquea(e, b) then
                            sonar("ting"); Fx.chispas(b.x, b.y, C.cian, 3, 50)
                            Fx.texto("TING!", b.x - 8, b.y - 10, C.cian)
                        else
                            Ene.danar(e, b.dmg, b.vx > 0 and 1 or -1, 80)
                            Jug.cargar(b.heroe, 4)
                        end
                        b.vida = 0
                        break
                    end
                end
            end
        end
        if b.tipo == "cohete" and b.vida > 0 and b.y >= SUELO - 2 then Bala.explota(b) end
        if b.vida <= 0 or (fuera and b.tipo ~= "cohete") then L[i] = L[#L]; L[#L] = nil end
    end
end

-- =====================================================================
-- DISPAROS DE LOS ROBOTS
-- =====================================================================
function EBala.nueva(x, y, vx, vy, g, tipo)
    if #G.ebalas >= 30 then return end
    G.ebalas[#G.ebalas + 1] = {x = x, y = y, vx = vx, vy = vy, g = g, tipo = tipo, vida = 5}
end
function EBala.update(dt)
    local P = G.P
    local L = G.ebalas
    for i = #L, 1, -1 do
        local b = L[i]
        b.vida = b.vida - dt
        b.vy = b.vy + b.g * dt
        b.x = b.x + b.vx * dt
        b.y = b.y + b.vy * dt
        local r = (b.tipo == "bomba") and 4 or 3
        if b.tipo == "bomba" and b.y >= SUELO - 3 and b.vy > 0 and Nivel.haySuelo(b.x - 1, b.x + 1) then
            b.vida = 0
            Fx.chispas(b.x, SUELO - 3, C.naranja, 6, 60)
            sonar("boom2")
            if abs((P.x + P.w / 2) - b.x) < 15 and P.y + P.h > SUELO - 12 then Jug.dano(1, b.x) end
        elseif P.escudo > 0 and solapa(b.x - r, b.y - r, r * 2, r * 2, P.x - 8, P.y - 8, P.w + 16, P.h + 16) then
            b.vida = 0
            Fx.chispas(b.x, b.y, C.cian, 5, 60)
            sonar("ting")
        elseif solapa(b.x - r, b.y - r, r * 2, r * 2, P.x + 2, P.y + 2, P.w - 4, P.h - 4) then
            b.vida = 0
            Jug.dano(1, b.x)
        end
        if b.x < G.camX - 40 or b.x > G.camX + W + 40 or b.y > H + 10 then b.vida = 0 end
        if b.vida <= 0 then L[i] = L[#L]; L[#L] = nil end
    end
end

-- ondas del suelo (cuando el TANQUE ARANA cae)
function Onda.nueva(x, dir) G.ondas[#G.ondas + 1] = {x = x, dir = dir, t = 1.6} end
function Onda.update(dt)
    local P = G.P
    for i = #G.ondas, 1, -1 do
        local o = G.ondas[i]
        o.t = o.t - dt
        o.x = o.x + o.dir * 150 * dt
        if P.suelo and P.x + P.w > o.x - 5 and P.x < o.x + 5 then Jug.dano(1, o.x - o.dir * 10) end
        if o.t <= 0 then G.ondas[i] = G.ondas[#G.ondas]; G.ondas[#G.ondas] = nil end
    end
end

-- =====================================================================
-- LOS ALIENIGENAS-ROBOT
-- =====================================================================
function Ene.nuevo(tipo, x, y)
    local T = TIPOS[tipo]
    local mult = (1 + 0.4 * (G.vuelta - 1)) * (T.jefe and 1 or (1 + 0.15 * (G.nivel - 1)))
    local e = {tipo = tipo, T = T, x = x, y = y or (SUELO - T.h), w = T.w, h = T.h, vx = 0, vy = 0, kx = 0,
        vida = T.vida * mult, dir = -1, t = 0.5 + rnd() * 1.2, est = "anda", flash = 0, atur = 0, toqueT = 0,
        fase = rnd() * 6, suelo = false}
    e.vidaMax = e.vida
    G.ene[#G.ene + 1] = e
    return e
end
function Ene.danar(e, d, kdir, kb)
    if e.muerto then return end
    if e.est == "mareado" then d = d * 1.5 end
    e.vida = e.vida - d
    e.flash = 0.12
    if not e.T.jefe and kb and kb > 0 then e.kx = (kdir or 0) * kb end
    Fx.chispas(e.x + e.w / 2, e.y + e.h / 2, C.amarillo, 3, 50)
    sonar("golpe")
    if e.vida <= 0 then Ene.apagar(e) end
end
function Ene.apagar(e)
    if e.muerto then return end
    e.muerto = true
    local cx, cy = e.x + e.w / 2, e.y + e.h / 2
    local jefe = e.T.jefe
    Fx.chispas(cx, cy, C.cian, jefe and 40 or 12, jefe and 170 or 90)
    Fx.chispas(cx, cy, C.amarillo, jefe and 30 or 6, 120)
    sonar(jefe and "boom" or "apaga")
    Partida.sumarPuntos(e.T.puntos * G.vuelta)
    for _ = 1, e.T.monedas do Item.moneda(cx, cy, 1) end
    if not jefe and rnd() < 0.13 then
        local r = rnd()
        Item.nuevo(r < 0.4 and "corazon" or (r < 0.6 and "estrella" or (r < 0.8 and "energia" or "bolsa")), cx, cy)
    end
    if jefe then Nivel.jefeVencido(e) end
end
local function adelanteHueco(e, v)
    local fx = v > 0 and (e.x + e.w + 3) or (e.x - 3)
    return Nivel.hueco(fx)
end
function Ene.update(dt)
    local P = G.P
    local pcx = P.x + P.w / 2
    for i = #G.ene, 1, -1 do
        local e = G.ene[i]
        if e.muerto then
            table.remove(G.ene, i)
        else
            e.flash = max(0, e.flash - dt)
            e.toqueT = max(0, e.toqueT - dt)
            e.t = e.t - dt
            e.fase = e.fase + dt
            local ecx = e.x + e.w / 2
            if e.atur > 0 then
                e.atur = e.atur - dt
                e.vx = 0
            else
                IA[e.tipo](e, dt, pcx, ecx)
            end
            if not e.T.vuela then
                local pieAnt = e.y + e.h
                e.vy = min(400, e.vy + GRAV * dt)
                e.y = e.y + e.vy * dt
                if e.vy >= 0 and e.y + e.h >= SUELO and pieAnt <= SUELO + 3 and Nivel.haySuelo(e.x + 2, e.x + e.w - 2) then
                    e.y = SUELO - e.h; e.vy = 0; e.suelo = true
                else
                    e.suelo = false
                end
            end
            e.x = e.x + (e.vx + e.kx) * dt
            e.kx = e.kx * max(0, 1 - dt * 6)
            if e.T.jefe then
                if e.tipo ~= "tren" then e.x = max(G.arena + 2, min(G.arena + W - e.w - 2, e.x)) end
            elseif G.bloqueo then
                e.x = max(G.bloqueo - 40, min(G.bloqueo + W + 20, e.x))
            end
            if e.y > H + 20 then
                e.muerto = true
                Fx.chispas(e.x + e.w / 2, H - 4, C.cian, 6, 60)
            end
        end
    end
end

-- ------------------------------------------------------------------ cerebros de cada robot
local function tocaJugador(e, ecx)
    local P = G.P
    if solapa(e.x + 2, e.y + 2, e.w - 4, e.h - 4, P.x, P.y, P.w, P.h) then Jug.dano(1, ecx) end
end
function IA.patas(e, dt, pcx, ecx)
    local P = G.P
    local dx = pcx - ecx
    if e.est == "anda" then
        e.dir = dx > 0 and 1 or -1
        if abs(dx) > 15 then
            local v = e.T.vel * e.dir
            e.vx = adelanteHueco(e, v) and 0 or v
        else
            e.vx = 0
            e.est, e.t = "carga", 0.55
        end
    elseif e.est == "carga" then
        e.vx = 0
        if e.t <= 0 then
            local ax = e.dir > 0 and (e.x + e.w - 2) or (e.x - 12)
            if solapa(ax, e.y, 14, e.h, P.x, P.y, P.w, P.h) then Jug.dano(1, ecx) end
            e.est, e.t = "descansa", 0.8
        end
    else
        e.vx = 0
        if e.t <= 0 then e.est = "anda" end
    end
end
IA.escudo = IA.patas
function IA.saltarin(e, dt, pcx, ecx)
    e.dir = pcx > ecx and 1 or -1
    if e.suelo then
        e.vx = 0
        if e.t <= 0 then
            e.vy = -200 - rnd(0, 40)
            e.vx = e.dir * (50 + rnd(0, 30))
            e.t = 0.9 + rnd() * 0.7
        end
    end
    tocaJugador(e, ecx)
end
function IA.dron(e, dt, pcx, ecx)
    if not e.baseY then e.baseY = 66 + rnd(0, 44); e.lado = rnd() < 0.5 and -1 or 1; e.t = 1.5 + rnd() end
    local tx = max(G.camX + 10, min(G.camX + W - 28, pcx + e.lado * 70 - e.w / 2))
    e.vx = max(-e.T.vel, min(e.T.vel, (tx - e.x) * 1.5))
    e.y = e.y + (e.baseY + sin(e.fase * 2) * 8 - e.y) * min(1, dt * 3)
    e.dir = pcx > ecx and 1 or -1
    if e.t <= 0 then
        e.t = max(1.4, 2.8 - G.nivel * 0.2 - (G.vuelta - 1) * 0.3)
        local P = G.P
        local dx, dy = pcx - ecx, (P.y + 12) - (e.y + e.h)
        local d = max(1, sqrt(dx * dx + dy * dy))
        EBala.nueva(ecx, e.y + e.h, dx / d * 85, dy / d * 85, 0, "bola")
        sonar("dispara")
    end
end
function IA.lanza(e, dt, pcx, ecx)
    local dx = pcx - ecx
    e.dir = dx > 0 and 1 or -1
    local ad = abs(dx)
    local v = 0
    if ad < 70 then v = -e.dir * e.T.vel elseif ad > 120 then v = e.dir * e.T.vel end
    if ecx < G.camX + 12 then v = e.T.vel elseif ecx > G.camX + W - 12 then v = -e.T.vel end
    e.vx = adelanteHueco(e, v) and 0 or v
    if e.t <= 0 and ad < 210 then
        e.t = max(1.6, 2.6 - (G.vuelta - 1) * 0.3)
        local tv = 0.9
        EBala.nueva(ecx, e.y + 2, dx / tv, -0.5 * 420 * tv, 420, "bomba")
        sonar("dispara")
    end
end
-- JEFE 1: TANQUE ARANA (camina, dispara bombas y salta haciendo ondas)
function IA.arana(e, dt, pcx, ecx)
    e.dir = pcx > ecx and 1 or -1
    if e.est == "anda" then
        if not e.meta then e.meta = G.arena + 30 + rnd() * (W - 60 - e.w) end
        local d = e.meta - e.x
        e.vx = (d > 0 and 1 or -1) * (40 + G.vuelta * 6)
        if abs(d) < 4 or (e.t <= -3) then
            e.meta, e.vx = nil, 0
            e.est = (rnd() < 0.55) and "apunta" or "agacha"
            e.t = 0.7
        end
    elseif e.est == "apunta" then
        e.vx = 0
        if e.t <= 0 then
            for k = -1, 1 do
                local tv = 1.0 + k * 0.15
                local dx = pcx + k * 30 - (ecx + e.dir * 30)
                EBala.nueva(ecx + e.dir * 30, e.y + 10, dx / tv, -0.5 * 380 * tv, 380, "bomba")
            end
            sonar("dispara")
            e.est, e.t = "anda", 0
        end
    elseif e.est == "agacha" then
        e.vx = 0
        if e.t <= 0 then
            e.vy = -330
            e.vx = max(-160, min(160, (pcx - ecx) * 0.9))
            e.est = "salta"
        end
    elseif e.est == "salta" then
        if e.suelo then
            e.vx = 0
            e.est, e.t = "anda", 0
            G.temblor = 0.4
            sonar("temblor")
            Onda.nueva(ecx, -1); Onda.nueva(ecx, 1)
        end
    end
    tocaJugador(e, ecx)
end
-- JEFE 2: HALCON DE HIERRO (vuela, suelta bombas y se lanza en picada)
function IA.halcon(e, dt, pcx, ecx)
    if e.est == "anda" then
        e.vdir = e.vdir or -1
        e.vx = e.vdir * (55 + G.vuelta * 8)
        if e.x < G.arena + 10 then e.vdir = 1 elseif e.x + e.w > G.arena + W - 10 then e.vdir = -1 end
        e.dir = e.vdir
        e.y = e.y + ((38 + sin(e.fase * 2.2) * 14) - e.y) * min(1, dt * 3)
        e.bombaT = (e.bombaT or 1.2) - dt
        if e.bombaT <= 0 then
            e.bombaT = max(0.7, 1.4 - G.vuelta * 0.15)
            EBala.nueva(ecx, e.y + e.h, e.vx * 0.3, 20, 300, "bomba")
        end
        if e.t <= 0 then e.est, e.t, e.vx = "aviso", 1.1, 0; sonar("alarma") end
    elseif e.est == "aviso" then
        e.vx = 0
        local lado = (pcx < G.arena + W / 2) and (G.arena + W - e.w - 4) or (G.arena + 4)
        e.x = e.x + (lado - e.x) * min(1, dt * 4)
        e.y = e.y + ((SUELO - 34) - e.y) * min(1, dt * 4)
        e.dir = (e.x < G.arena + W / 2) and 1 or -1
        if e.t <= 0 then e.est = "picada"; e.vdir = e.dir end
    elseif e.est == "picada" then
        e.vx = e.vdir * 230
        if (e.vdir > 0 and e.x + e.w >= G.arena + W - 4) or (e.vdir < 0 and e.x <= G.arena + 4) then
            e.est, e.t = "anda", 5 + rnd() * 2
            e.vdir = -e.vdir
        end
    end
    tocaJugador(e, ecx)
end
-- JEFE 3: TREN TALADRO (avisa, embiste, se marea y dispara taladros)
function IA.tren(e, dt, pcx, ecx)
    local izqX, derX = G.arena - 20, G.arena + W - e.w + 20
    if e.est == "anda" then
        e.est, e.t = "aviso", 1.4
        sonar("alarma")
    elseif e.est == "aviso" then
        e.vx = 0
        e.dir = (ecx < G.arena + W / 2) and 1 or -1
        if e.t <= 0 then e.est = "carga"; sonar("tren") end
    elseif e.est == "carga" then
        e.vx = e.dir * (200 + G.vuelta * 20)
        if rnd() < 0.5 then Fx.chispas(e.x + rnd(0, e.w), SUELO - 2, C.naranja, 1, 40) end
        if (e.dir > 0 and e.x >= derX) or (e.dir < 0 and e.x <= izqX) then
            e.x = e.dir > 0 and derX or izqX
            e.vx = 0
            e.est, e.t = "mareado", 2.6
            G.temblor = 0.4
            sonar("boom")
        end
        tocaJugador(e, ecx)
    elseif e.est == "mareado" then
        e.vx = 0
        if e.t <= 0 then e.est, e.t, e.tiros = "dispara", 0.4, 3 end
    elseif e.est == "dispara" then
        e.vx = 0
        e.dir = (ecx < G.arena + W / 2) and 1 or -1
        if e.t <= 0 then
            if e.tiros > 0 then
                e.tiros = e.tiros - 1
                e.t = 0.8
                local alto = (e.tiros % 2 == 0) and (SUELO - 8) or (SUELO - 20)
                EBala.nueva(ecx + e.dir * 46, alto, e.dir * 120, 0, 0, "taladro")
                sonar("dispara")
            else
                e.est, e.t = "aviso", 1.4
                sonar("alarma")
            end
        end
    end
end
-- JEFE 4: CEREBRO ESTELAR (dos manos que aplastan, un laser y drones de ayuda)
function IA.cerebro(e, dt, pcx, ecx)
    local P = G.P
    if not e.manos then
        e.manos = {{x = e.x - 30, y = 100, est = "flota", t = 1.6}, {x = e.x + e.w + 8, y = 100, est = "flota", t = 3.2}}
        e.laserT, e.dronT = 4, 9
    end
    e.dir, e.vx = -1, 0
    local my = 64 + sin(e.fase * 1.3) * 26
    if e.laser then my = e.laser.y - (e.h - 26) end
    e.y = e.y + (my - e.y) * min(1, dt * 2.5)
    e.x = e.x + ((G.arena + W - e.w - 30 + sin(e.fase * 0.7) * 20) - e.x) * min(1, dt * 2)
    for k, m in ipairs(e.manos) do
        m.t = m.t - dt
        if m.est == "flota" then
            local hx = e.x + (k == 1 and -30 or e.w + 8)
            m.x = m.x + (hx - m.x) * min(1, dt * 3)
            m.y = m.y + (e.y + 34 - m.y) * min(1, dt * 3)
            if m.t <= 0 then m.est, m.t = "busca", 0.9 end
        elseif m.est == "busca" then
            m.x = m.x + ((pcx - 11) - m.x) * min(1, dt * 5)
            m.y = m.y + (46 - m.y) * min(1, dt * 5)
            if m.t <= 0 then m.est, m.vy = "cae", 0 end
        elseif m.est == "cae" then
            m.vy = m.vy + 900 * dt
            m.y = m.y + m.vy * dt
            if m.y + 16 >= SUELO then
                m.y = SUELO - 16
                m.est, m.t = "suelo", 0.7
                G.temblor = max(G.temblor, 0.25)
                sonar("puno")
                Fx.chispas(m.x + 11, SUELO - 2, {0.7, 0.7, 0.8}, 6, 60)
            end
        elseif m.est == "suelo" then
            if m.t <= 0 then m.est, m.t = "flota", 2.4 + rnd() * 1.5 - min(1, (G.vuelta - 1) * 0.4) end
        end
        if (m.est == "cae" or m.est == "suelo") and solapa(m.x, m.y, 22, 16, P.x, P.y, P.w, P.h) then Jug.dano(1, m.x + 11) end
    end
    e.laserT = e.laserT - dt
    if e.laserT <= 0 and not e.laser then
        e.laser = {y = P.y + 12, t = 1.0, fase = "carga"}
        sonar("alarma")
    end
    if e.laser then
        local L = e.laser
        L.t = L.t - dt
        if L.fase == "carga" and L.t <= 0 then L.fase, L.t = "dispara", 0.5; sonar("rayo") end
        if L.fase == "dispara" then
            if P.y < L.y + 4 and P.y + P.h > L.y - 4 and P.x < e.x then Jug.dano(1, e.x) end
            if L.t <= 0 then e.laser = nil; e.laserT = 4.5 - min(2, (G.vuelta - 1) * 0.6) end
        end
    end
    e.dronT = e.dronT - dt
    if e.dronT <= 0 then
        e.dronT = 10
        if #G.ene < 3 then Ene.nuevo("dron", G.arena - 10, -20); Ene.nuevo("dron", G.arena + 120, -30) end
    end
end

-- =====================================================================
-- MONEDAS Y POWER-UPS
-- =====================================================================
function Item.moneda(x, y, v)
    if #G.mon >= 60 then Partida.sumarMonedas(v); return end
    G.mon[#G.mon + 1] = {x = x, y = y, vx = rnd(-60, 60), vy = -120 - rnd(0, 80), v = v, t = 9}
end
function Item.nuevo(tipo, x, y)
    if #G.items >= 8 then return end
    G.items[#G.items + 1] = {tipo = tipo, x = x, y = y, vy = -150, t = 12}
end
local function caerItem(m, dt)
    m.vy = m.vy + GRAV * dt
    m.y = m.y + m.vy * dt
    if m.y >= SUELO - 3 and m.vy > 0 and m.y < SUELO + 8 and Nivel.haySuelo(m.x - 1, m.x + 1) then
        m.y = SUELO - 3
        m.vy = (m.vy > 60) and (-m.vy * 0.4) or 0
        if m.vx then m.vx = m.vx * 0.6 end
    end
end
function Item.update(dt)
    local P = G.P
    local pcx, pcy = P.x + P.w / 2, P.y + 12
    local L = G.mon
    for i = #L, 1, -1 do
        local m = L[i]
        m.t = m.t - dt
        local dx, dy = pcx - m.x, pcy - m.y
        if save.iman > 0 and abs(dx) < 80 and abs(dy) < 80 then
            local d = max(1, sqrt(dx * dx + dy * dy))
            m.x = m.x + dx / d * 170 * dt
            m.y = m.y + dy / d * 170 * dt
            m.vy = 0
        else
            m.x = m.x + m.vx * dt
            caerItem(m, dt)
        end
        m.x = max(G.camX + 4, min(G.camX + W - 4, m.x))
        if abs(dx) < 11 and abs(dy) < 16 then
            Partida.sumarMonedas(m.v)
            sonar("moneda")
            m.t = 0
        end
        if m.t <= 0 or m.y > H + 10 then L[i] = L[#L]; L[#L] = nil end
    end
    L = G.items
    for i = #L, 1, -1 do
        local it = L[i]
        it.t = it.t - dt
        caerItem(it, dt)
        if abs(pcx - it.x) < 12 and abs(pcy - it.y) < 18 then
            it.t = 0
            sonar("power")
            if it.tipo == "corazon" then
                P.vida = min(P.vidaMax, P.vida + 2); Fx.texto("+2 CORAZONES", it.x - 24, it.y - 12, C.rojo)
            elseif it.tipo == "estrella" then
                P.estrella = 7; Fx.banner("ESTRELLA!", "NADA TE PUEDE TOCAR", 1.5)
            elseif it.tipo == "energia" then
                for k = 1, 4 do G.en[k] = 100 end; Fx.texto("PODER LLENO!", it.x - 22, it.y - 12, C.cian)
            else
                Partida.sumarMonedas(10); Fx.texto("+10 MONEDAS", it.x - 20, it.y - 12, C.amarillo)
            end
        end
        if it.t <= 0 or it.y > H + 10 then L[i] = L[#L]; L[#L] = nil end
    end
end

-- =====================================================================
-- DIBUJOS DE LOS HEROES (origen = entre los pies, mirando a la derecha)
-- =====================================================================
local function piernas(st, col, pie, x1, x2, y0, w, h)
    local o = (st.anda and not st.aire) and floor(sin(st.t * 14) * 1.6 + 0.5) or 0
    color(col); rect(x1 + o, y0, w, h); rect(x2 - o, y0, w, h)
    color(pie); rect(x1 + o, y0 + h - 2, w + 1, 2); rect(x2 - o, y0 + h - 2, w + 1, 2)
end
local COLV = {pierna = {0.3, 0.38, 0.62}, pie = {0.2, 0.24, 0.4}}
local function dibVolto(st)
    setc(0.45, 0.48, 0.58); rect(-9, -18, 4, 9)
    setc(0.3, 0.33, 0.42); rect(-9, -10, 4, 1)
    if st.vuela or st.aire then
        local f = 3 + floor((tiempo * 30) % 3)
        color(C.naranja); rect(-9, -9, 4, f)
        color(C.amarillo); rect(-8, -9, 2, f - 1)
    end
    piernas(st, COLV.pierna, COLV.pie, -4, 1, -7, 3, 7)
    setc(0.25, 0.5, 0.95); rect(-5, -17, 10, 10)
    setc(0.18, 0.36, 0.75); rect(-5, -9, 10, 2)
    setc(1, 0.9, 0.3, 0.7 + sin(tiempo * 6) * 0.3); rect(-2, -15, 4, 3)
    setc(0.82, 0.86, 0.94); rect(-4, -24, 8, 7)
    setc(0.6, 0.64, 0.74); rect(-4, -18, 8, 1)
    color(C.cian); rect(-1, -22, 5, 2)
    setc(0.6, 0.64, 0.74); rect(-2, -27, 1, 3)
    color(C.rojo); rect(-2, -28, 1, 1)
    if st.ataca then
        setc(0.25, 0.5, 0.95); rect(3, -15, 6, 3)
        setc(0.82, 0.86, 0.94); rect(8, -16, 4, 5)
        color(C.cian); rect(12, -15, 1, 3)
    elseif st.esp then
        setc(0.25, 0.5, 0.95); rect(3, -23, 3, 8)
        setc(0.82, 0.86, 0.94); rect(3, -26, 3, 3)
    else
        setc(0.25, 0.5, 0.95); rect(3, -16, 3, 7)
        setc(0.82, 0.86, 0.94); rect(3, -10, 3, 3)
    end
end
local COLL = {pierna = {0.12, 0.45, 0.48}, pie = {0.5, 0.28, 0.8}}
local function dibLira(st)
    local sw = floor(sin(tiempo * 5) * 1.5 + 0.5)
    setc(0.55, 0.3, 0.85); rect(-7, -23, 3, 2); rect(-8, -21, 3, 5 + sw)
    piernas(st, COLL.pierna, COLL.pie, -3, 0, -7, 3, 7)
    setc(0.2, 0.78, 0.72); rect(-4, -16, 8, 9)
    setc(0.55, 0.3, 0.85); rect(-4, -9, 8, 2)
    setc(1, 0.5, 0.85); rect(-1, -14, 2, 2)
    setc(1, 0.8, 0.65); rect(-3, -22, 6, 6)
    setc(0.55, 0.3, 0.85); rect(-4, -24, 8, 3); rect(-4, -22, 2, 4)
    setc(0.15, 0.1, 0.2); rect(1, -20, 1, 2)
    local ax = st.ataca and 7 or 5
    color(C.rosa); rect(ax, -23, 2, 2); rect(ax + 1, -21, 1, 10); rect(ax, -11, 2, 2)
    setc(1, 0.85, 0.95, 0.75); rect(ax - (st.ataca and 3 or 0), -21, 1, 10)
    setc(1, 0.8, 0.65); rect(2, -16, ax - 1, 2)
    if st.esp then color(C.rosa, 0.5 + sin(tiempo * 20) * 0.5); rect(ax + 3, -18, 3, 3) end
end
local COLR = {piedra = {0.62, 0.56, 0.5}, osc = {0.42, 0.38, 0.35}, musgo = {0.35, 0.62, 0.3}, pie = {0.32, 0.29, 0.27}}
local function dibRoco(st)
    color(COLR.osc); rect(-14, -21, 5, 8)
    piernas(st, COLR.osc, COLR.pie, -8, 2, -9, 6, 9)
    color(COLR.piedra); rect(-10, -25, 20, 17)
    color(COLR.osc); rect(-4, -21, 1, 5); rect(2, -14, 5, 1); rect(-8, -12, 3, 1)
    color(COLR.musgo); rect(-10, -25, 6, 2); rect(5, -11, 4, 2); rect(-9, -23, 2, 1)
    setc(0.7, 0.64, 0.58); rect(-6, -32, 12, 8)
    color(COLR.osc); rect(-6, -25, 12, 1)
    local g = 0.7 + sin(tiempo * 5) * 0.3
    setc(1, 0.55 * g + 0.2, 0.15); rect(0, -29, 2, 2); rect(4, -29, 2, 2)
    if st.esp then
        color(COLR.piedra); rect(-13, -39, 7, 8); rect(6, -39, 7, 8)
    elseif st.ataca then
        color(COLR.piedra); rect(8, -21, 6, 5)
        setc(0.7, 0.64, 0.58); rect(13, -23, 9, 9)
        color(COLR.osc); rect(13, -15, 9, 1)
    else
        color(COLR.piedra); rect(9, -22, 5, 8)
        setc(0.7, 0.64, 0.58); rect(9, -15, 6, 6)
    end
end
local function dibChispa(st)
    local o = (st.anda and not st.aire) and floor(sin(st.t * 14) * 1.2 + 0.5) or 0
    setc(0.15, 0.22, 0.65); lg.polygon("fill", -6 - o, 0, 6 + o, 0, 4, -16, -4, -16)
    color(C.amarillo); rect(-6 - o, -2, 12 + o * 2, 1)
    rect(0, -14, 2, 2); rect(-1, -12, 2, 2); rect(0, -10, 2, 2)
    setc(1, 0.82, 0.68); rect(-3, -21, 6, 5)
    setc(0.1, 0.1, 0.2); rect(1, -19, 1, 1)
    setc(0.2, 0.3, 0.8); lg.polygon("fill", -6, -20, 6, -20, 0, -31)
    color(C.amarillo); rect(-5, -21, 10, 2); rect(-1, -33, 2, 2)
    local bx = st.ataca and 8 or 6
    setc(0.55, 0.36, 0.2); rect(bx, -24, 1, 24)
    setc(1, 0.82, 0.68); rect(2, -14, bx - 2, 2)
    local g = st.ataca and 1 or (0.6 + sin(tiempo * 6) * 0.3)
    setc(0.4 + 0.5 * g, 0.95, 1, 0.5); lg.circle("fill", bx + 0.5, -26, 4)
    setc(0.9, 1, 1); lg.circle("fill", bx + 0.5, -26, 2)
end
local DIBH = {volto = dibVolto, lira = dibLira, roco = dibRoco, chispa = dibChispa}
local ST = {anda = false, aire = false, ataca = false, esp = false, vuela = false, t = 0}
function Dib.heroe(id, x, y, dir, s, st)
    lg.push()
    lg.translate(floor(x), floor(y))
    lg.scale(dir * s, s)
    if not st.aire then setc(0, 0, 0, 0.3); lg.ellipse("fill", 0, 0, id == "roco" and 11 or 7, 2) end
    DIBH[id](st)
    lg.pop()
end
-- un heroe quieto que a veces ataca (titulo, heroes, final)
function Dib.heroePose(k, x, y, dir, s, salta)
    ST.anda, ST.vuela = false, false
    ST.aire = salta or false
    ST.ataca = (tiempo + k * 0.8) % 3 < 0.3
    ST.esp = false
    ST.t = 0
    Dib.heroe(HEROES[k].id, x, y, dir, s, ST)
end

-- =====================================================================
-- DIBUJOS DE LOS ROBOTS
-- =====================================================================
local DIBE = {}
function DIBE.patas(e)
    local o = (e.vx ~= 0) and floor(sin(e.fase * 14) * 2 + 0.5) or 0
    setc(0.3, 0.28, 0.38); rect(-5 + o, -8, 2, 8); rect(3 - o, -8, 2, 8)
    setc(0.2, 0.2, 0.28); rect(-6 + o, -1, 4, 1); rect(2 - o, -1, 4, 1)
    setc(0.48, 0.42, 0.62); rect(-6, -18, 12, 10)
    setc(0.36, 0.3, 0.5); rect(-6, -10, 12, 2)
    if e.est == "carga" then setc(1, 0.3, 0.3) else setc(0.4, 1, 0.5) end
    rect(0, -16, 5, 3)
    setc(1, 1, 1); rect(3, -16, 1, 1)
    setc(0.3, 0.28, 0.38); rect(-3, -21, 1, 3); rect(2, -21, 1, 3)
    setc(0.4, 1, 0.5); rect(-3, -22, 1, 1); rect(2, -22, 1, 1)
    setc(0.36, 0.3, 0.5)
    if e.est == "carga" then rect(6, -14 - floor(sin(tiempo * 30) + 0.5), 4, 2)
    elseif e.est == "descansa" and e.t > 0.6 then rect(6, -13, 8, 2)
    else rect(5, -12, 3, 4) end
end
function DIBE.saltarin(e)
    local comp = (e.suelo and e.t < 0.3) and 2 or 0
    setc(0.7, 0.7, 0.75)
    rect(-3, -2, 6, 1); rect(-2, -4 + comp * 0.5, 4, 1); rect(-3, -6 + comp, 6, 1)
    setc(0.8, 0.3, 0.6); lg.circle("fill", 0, -10 + comp, 5)
    setc(0.6, 0.2, 0.45); rect(-5, -9 + comp, 10, 1)
    setc(0.4, 1, 0.5); rect(1, -12 + comp, 3, 2)
    setc(0.3, 0.28, 0.38); rect(-1, -16 + comp, 1, 2)
end
function DIBE.dron(e)
    setc(0.55, 0.95, 0.6, 0.55); lg.ellipse("fill", 0, -7, 5, 4)
    setc(0.2, 0.9, 0.4); rect(-1, -8, 3, 2)
    setc(0.55, 0.55, 0.65); lg.ellipse("fill", 0, -4, 9, 3)
    setc(0.35, 0.35, 0.45); rect(-9, -4, 18, 1)
    local b = floor(tiempo * 8) % 3
    for k = 0, 2 do
        if k == b then setc(1, 0.9, 0.3) else setc(0.5, 0.3, 0.3) end
        rect(-6 + k * 5, -2, 2, 1)
    end
end
function DIBE.escudo(e)
    local o = (e.vx ~= 0) and floor(sin(e.fase * 10) * 1.5 + 0.5) or 0
    setc(0.35, 0.25, 0.2); rect(-6 + o, -8, 4, 8); rect(2 - o, -8, 4, 8)
    setc(0.62, 0.42, 0.3); rect(-8, -21, 15, 13)
    setc(0.5, 0.32, 0.22); rect(-8, -10, 15, 2)
    if e.est == "carga" then setc(1, 0.3, 0.3) else setc(0.4, 1, 0.5) end
    rect(1, -18, 4, 3)
    setc(0.35, 0.25, 0.2); rect(-4, -24, 6, 3)
    if not e.roto then
        setc(0.35, 0.75, 1, 0.85); rect(7, -23, 3, 21)
        setc(0.8, 0.95, 1); rect(8, -21, 1, 6)
    else
        setc(0.35, 0.75, 1, 0.6); rect(7, -10, 2, 5)
    end
end
function DIBE.lanza(e)
    local o = (e.vx ~= 0) and floor(sin(e.fase * 12) * 1.5 + 0.5) or 0
    setc(0.2, 0.32, 0.35); rect(-4 + o, -8, 3, 8); rect(1 - o, -8, 3, 8)
    setc(0.28, 0.55, 0.55); rect(-5, -18, 10, 10)
    setc(0.4, 1, 0.5); rect(0, -16, 4, 2)
    setc(0.2, 0.32, 0.35); rect(-6, -17, 2, 8)
    if e.t < 0.5 then
        setc(0.2, 0.2, 0.25); lg.circle("fill", 0, -23, 4)
        if floor(tiempo * 10) % 2 == 0 then setc(1, 0.3, 0.3) else setc(1, 0.8, 0.3) end
        rect(0, -27, 1, 1)
    end
end
function DIBE.arana(e)
    lg.setLineWidth(3)
    setc(0.32, 0.22, 0.32)
    for k = -1, 1, 2 do
        for j = 0, 1 do
            local bx = k * (10 + j * 14)
            local paso = (e.vx ~= 0) and sin(e.fase * 10 + j * 2 + k) * 4 or 0
            local kx = k * (26 + j * 10)
            lg.line(bx, -26, kx + paso * 0.5, -38, kx + k * 6 + paso, 0)
        end
    end
    lg.setLineWidth(1)
    setc(0.55, 0.2, 0.32); rect(-30, -40, 60, 18)
    setc(0.65, 0.26, 0.4); rect(-22, -46, 44, 7)
    setc(0.4, 0.14, 0.24); rect(-26, -24, 52, 3)
    setc(0.75, 0.35, 0.5); rect(-30, -40, 60, 2)
    setc(0.4, 1, 0.5); rect(14, -36, 4, 3); rect(20, -36, 4, 3); rect(17, -31, 4, 3)
    setc(0.3, 0.3, 0.4); rect(26, -30, 14, 5)
    if e.est == "apunta" and floor(tiempo * 12) % 2 == 0 then color(C.amarillo); rect(40, -31, 3, 7) end
end
function DIBE.halcon(e)
    setc(0.4, 0.45, 0.55); lg.polygon("fill", -30, -14, 26, -14, 34, -9, 26, -4, -30, -4)
    setc(0.3, 0.34, 0.44)
    local ala = floor(sin(tiempo * 8) * 3)
    lg.polygon("fill", -10, -14, 10, -14, -6, -26 + ala, -18, -26 + ala)
    lg.polygon("fill", -10, -4, 8, -4, -8, 0, -20, 0)
    setc(0.6, 0.65, 0.75); rect(-30, -14, 50, 1)
    if e.est == "aviso" and floor(tiempo * 10) % 2 == 0 then color(C.amarillo) else color(C.rojo) end
    rect(22, -12, 4, 3)
    color(C.naranja); rect(-34 - floor(tiempo * 30) % 3, -12, 4, 5)
    color(C.amarillo); rect(-32, -11, 2, 3)
end
function DIBE.tren(e)
    local sh = (e.est == "aviso") and floor(sin(tiempo * 60) * 1.5 + 0.5) or 0
    lg.translate(sh, 0)
    setc(0.2, 0.3, 0.28); rect(-30, -44, 8, 8)
    setc(0.25, 0.4, 0.35); rect(-45, -36, 80, 28)
    setc(0.18, 0.3, 0.26); rect(-45, -12, 80, 4)
    setc(0.35, 0.55, 0.48); rect(-45, -36, 80, 3)
    setc(0.9, 0.75, 0.2); rect(-45, -22, 80, 2)
    setc(0.1, 0.12, 0.15); rect(8, -32, 16, 9)
    if e.est == "mareado" then setc(1, 1, 0.3) else setc(1, 0.25, 0.25) end
    rect(16, -29, 5, 4)
    setc(0.75, 0.75, 0.8); lg.polygon("fill", 35, -34, 35, -10, 52, -22)
    setc(0.5, 0.5, 0.55)
    local k = floor(tiempo * 20) % 2
    rect(37 + k * 4, -29, 2, 14); rect(45 + k * 2, -25, 2, 6)
    setc(0.15, 0.15, 0.18)
    for r = 0, 3 do lg.circle("fill", -36 + r * 22, -5, 5) end
    setc(0.6, 0.6, 0.65)
    for r = 0, 3 do rect(-37 + r * 22, -6, 2, 2) end
    if e.est == "mareado" then
        color(C.amarillo)
        for r = 1, 3 do rect(floor(cos(tiempo * 4 + r * 2.1) * 16), -50 + floor(sin(tiempo * 4 + r * 2.1) * 3), 2, 2) end
    end
end
function DIBE.cerebro(e)
    setc(0.4, 0.42, 0.52); rect(-18, -10, 36, 10)
    setc(0.3, 0.32, 0.4); rect(-12, -4, 24, 4)
    setc(0.6, 0.95, 1, 0.25); lg.circle("fill", 0, -30, 24)
    setc(0.95, 0.5, 0.75); lg.circle("fill", 0, -32, 17)
    setc(0.75, 0.35, 0.6)
    rect(-10, -42, 8, 1); rect(2, -44, 9, 1); rect(-6, -34, 10, 1); rect(4, -38, 7, 1); rect(-13, -26, 6, 1)
    setc(1, 1, 1); lg.circle("fill", 6, -27, 6)
    if e.laser and floor(tiempo * 14) % 2 == 0 then setc(1, 0.2, 0.3) else setc(0.25, 0.1, 0.35) end
    lg.circle("fill", 8, -27, 3)
    setc(0.8, 1, 1, 0.6); rect(-14, -46, 4, 3)
end
function Dib.enemigo(e)
    lg.push()
    lg.translate(floor(e.x + e.w / 2), floor(e.y + e.h))
    lg.scale(e.dir, 1)
    blancoForzado = e.flash > 0 and (not e.T.jefe or floor(tiempo * 30) % 3 == 0)
    DIBE[e.tipo](e)
    blancoForzado = false
    lg.pop()
    if e.atur > 0 then
        color(C.amarillo)
        for r = 1, 3 do rect(floor(e.x + e.w / 2 + cos(tiempo * 6 + r * 2.1) * 8), floor(e.y - 4 + sin(tiempo * 6 + r * 2.1) * 2), 2, 2) end
    end
    if e.tipo == "cerebro" and e.manos then
        for _, m in ipairs(e.manos) do
            if m.est == "busca" and floor(tiempo * 10) % 2 == 0 then
                setc(1, 0.2, 0.2, 0.5); lg.ellipse("fill", m.x + 11, SUELO, 12, 3)
            end
            setc(0.55, 0.58, 0.7); rect(m.x, m.y, 22, 12)
            setc(0.4, 0.42, 0.55)
            for k = 0, 3 do rect(m.x + 1 + k * 6, m.y + 12, 4, 4) end
            setc(0.75, 0.78, 0.9); rect(m.x, m.y, 22, 2)
        end
        if e.laser then
            local L = e.laser
            local ex = e.x + e.w / 2 - 8
            if L.fase == "carga" then
                if floor(tiempo * 14) % 2 == 0 then setc(1, 0.2, 0.3, 0.6); rect(G.arena, L.y, ex - G.arena, 1) end
            else
                setc(1, 0.3, 0.6, 0.8); rect(G.arena, L.y - 3, ex - G.arena, 6)
                setc(1, 1, 1); rect(G.arena, L.y - 1, ex - G.arena, 2)
            end
        end
    end
end

-- =====================================================================
-- FONDOS (se pintan UNA vez en lienzos al empezar)
-- =====================================================================
local ESTRELLAS = {}
local CIELOS = {}
function Fondo.edificios(r, y0, hmin, hmax, wmin, wmax, cols, luz, prob)
    local x = 0
    while x < 640 do
        local w = min(r:random(wmin, wmax), 640 - x)
        local h = r:random(hmin, hmax)
        local c = cols[r:random(1, #cols)]
        lg.setColor(c); rect(x, y0 - h, w - 1, h)
        for wy = y0 - h + 5, y0 - 8, 7 do
            for wx = x + 3, x + w - 6, 5 do
                if r:random() < prob then lg.setColor(luz[1], luz[2], luz[3], 0.4 + r:random() * 0.5); rect(wx, wy, 2, 3) end
            end
        end
        if r:random() < 0.3 and w > 8 then
            lg.setColor(c); rect(x + floor(w / 2), y0 - h - 10, 1, 10)
            lg.setColor(1, 0.3, 0.3); rect(x + floor(w / 2), y0 - h - 11, 1, 1)
        end
        x = x + w
    end
end
function Fondo.pintarLejos(n, r)
    if n == 1 then
        Fondo.edificios(r, 200, 60, 135, 22, 44, {{0.1, 0.1, 0.22}, {0.12, 0.11, 0.25}}, {1, 0.85, 0.4}, 0.3)
    elseif n == 2 then
        Fondo.edificios(r, 200, 70, 150, 20, 40, {{0.36, 0.18, 0.32}, {0.4, 0.2, 0.36}}, {1, 0.7, 0.4}, 0.12)
    elseif n == 3 then
        lg.setColor(0.08, 0.08, 0.11); rect(0, 0, 640, 200)
        lg.setColor(0.5, 0.56, 0.54); rect(0, 40, 640, 112)
        lg.setColor(0.42, 0.48, 0.46)
        for x = 0, 639, 8 do rect(x, 40, 1, 112) end
        for y = 40, 151, 8 do rect(0, y, 640, 1) end
        lg.setColor(0.9, 0.72, 0.2); rect(0, 96, 640, 4)
        for x = 20, 639, 160 do
            lg.setColor(0.12, 0.26, 0.55); rect(x, 64, 70, 16)
            lg.setColor(1, 1, 1); lg.print("MAXIMOT", x + 9, 69, 0, 2, 1)
            local c = ARCOIRIS[r:random(1, 6)]
            lg.setColor(c[1] * 0.8, c[2] * 0.8, c[3] * 0.8); rect(x + 90, 50, 26, 36)
            lg.setColor(1, 1, 1, 0.5); rect(x + 94, 56, 18, 3); rect(x + 94, 62, 12, 2)
        end
        lg.setColor(0.1, 0.1, 0.13); rect(0, 0, 640, 40)
        for x = 30, 639, 80 do
            lg.setColor(1, 0.95, 0.7, 0.12); rect(x - 10, 30, 50, 14)
            lg.setColor(1, 0.95, 0.75); rect(x, 30, 30, 2)
        end
        lg.setColor(0.05, 0.05, 0.07); rect(0, 152, 640, 48)
        lg.setColor(0.45, 0.45, 0.5); rect(0, 186, 640, 2); rect(0, 194, 640, 2)
        lg.setColor(0.25, 0.2, 0.18)
        for x = 0, 639, 12 do rect(x, 188, 6, 6) end
    else
        lg.setColor(0.1, 0.11, 0.18); rect(0, 0, 640, 200)
        for x = 20, 639, 160 do
            lg.setColor(0.3, 0.32, 0.45); rect(x - 3, 27, 116, 76)
            lg.setColor(0.02, 0.02, 0.07); rect(x, 30, 110, 70)
            for _ = 1, 22 do
                lg.setColor(1, 1, 1, 0.4 + r:random() * 0.6); rect(x + r:random(1, 108), 30 + r:random(1, 68), 1, 1)
            end
            if x == 180 then
                lg.setColor(0.35, 0.55, 0.9); lg.circle("fill", x + 70, 70, 20)
                lg.setColor(0.3, 0.75, 0.4); lg.circle("fill", x + 64, 64, 7); lg.circle("fill", x + 78, 78, 5)
            elseif x == 500 then
                lg.setColor(0.9, 0.6, 0.4); lg.circle("fill", x + 30, 60, 10)
            end
            lg.setColor(0.3, 0.32, 0.45); rect(x + 54, 30, 2, 70)
        end
        lg.setColor(0.14, 0.15, 0.24); rect(0, 118, 640, 82)
        lg.setColor(0.2, 0.22, 0.33)
        for y = 124, 199, 14 do rect(0, y, 640, 1) end
        for x = 0, 639, 40 do rect(x, 118, 1, 82) end
    end
end
function Fondo.pintarMedio(n, r)
    if n == 1 then
        local x = 0
        local cols = {{0.3, 0.2, 0.25}, {0.22, 0.24, 0.34}, {0.32, 0.27, 0.22}, {0.24, 0.3, 0.28}}
        while x < 640 do
            local w = min(r:random(40, 70), 640 - x)
            local h = r:random(55, 100)
            local c = cols[r:random(1, #cols)]
            lg.setColor(c); rect(x, 200 - h, w - 2, h)
            lg.setColor(c[1] * 0.7, c[2] * 0.7, c[3] * 0.7); rect(x, 200 - h, w - 2, 3)
            for wy = 200 - h + 8, 160, 12 do
                for wx = x + 5, x + w - 12, 9 do
                    if r:random() < 0.5 then lg.setColor(1, 0.85, 0.45) else lg.setColor(0.12, 0.14, 0.25) end
                    rect(wx, wy, 5, 6)
                end
            end
            local a1, a2 = ARCOIRIS[r:random(1, 6)], ARCOIRIS[r:random(1, 6)]
            for k = 0, w - 6, 4 do
                lg.setColor((k / 4) % 2 == 0 and a1 or a2); rect(x + 2 + k, 172, 4, 5)
            end
            lg.setColor(1, 0.9, 0.6, 0.85); rect(x + 6, 180, w - 14, 12)
            lg.setColor(0.2, 0.15, 0.15); rect(x + floor(w / 2) - 4, 182, 8, 18)
            x = x + w
        end
        for lx = 30, 639, 110 do
            lg.setColor(0.2, 0.2, 0.25); rect(lx, 140, 2, 60); rect(lx, 140, 8, 2)
            lg.setColor(1, 0.9, 0.5); rect(lx + 6, 142, 4, 2)
            lg.setColor(1, 0.9, 0.5, 0.12); lg.polygon("fill", lx + 6, 144, lx + 10, 144, lx + 24, 200, lx - 8, 200)
        end
    elseif n == 2 then
        for x = 10, 639, 130 do
            lg.setColor(0.35, 0.25, 0.2); rect(x, 176, 2, 24); rect(x + 22, 176, 2, 24)
            lg.setColor(0.5, 0.33, 0.22); rect(x - 2, 146, 28, 30)
            lg.setColor(0.4, 0.26, 0.18); rect(x - 2, 154, 28, 2); rect(x - 2, 166, 28, 2)
            lg.setColor(0.45, 0.3, 0.2); lg.polygon("fill", x - 3, 146, x + 27, 146, x + 12, 138)
            lg.setColor(0.45, 0.45, 0.5); rect(x + 50, 180, 22, 20)
            lg.setColor(0.3, 0.3, 0.35); lg.circle("fill", x + 61, 190, 7)
            lg.setColor(0.25, 0.25, 0.3); rect(x + 90, 120, 1, 80); rect(x + 86, 128, 9, 1); rect(x + 87, 136, 7, 1)
        end
        lg.setColor(0.2, 0.18, 0.25); rect(300, 112, 4, 88); rect(376, 112, 4, 88)
        lg.setColor(0.95, 0.85, 0.3); rect(280, 92, 120, 34)
        lg.setColor(0.2, 0.15, 0.35); rect(283, 95, 114, 28)
        lg.setColor(1, 0.5, 0.8); lg.print("MAXIMOT", 290, 102, 0, 3, 3)
    elseif n == 3 then
        for x = 60, 639, 160 do
            lg.setColor(0.28, 0.28, 0.34); rect(x, 0, 16, 200)
            lg.setColor(0.38, 0.38, 0.45); rect(x + 2, 0, 3, 200)
            lg.setColor(0.2, 0.2, 0.25); rect(x - 2, 120, 20, 6)
        end
    else
        lg.setColor(0.3, 0.3, 0.4); rect(0, 108, 640, 5)
        lg.setColor(0.24, 0.24, 0.33); rect(0, 116, 640, 3)
        for x = 0, 639, 120 do
            lg.setColor(0.26, 0.27, 0.38); rect(x + 10, 150, 44, 50)
            lg.setColor(0.18, 0.19, 0.28); rect(x + 14, 154, 36, 18)
            for k = 0, 4 do
                local c = ARCOIRIS[r:random(1, 6)]
                lg.setColor(c); rect(x + 16 + k * 7, 176, 4, 3)
            end
            lg.setColor(0.4, 1, 0.6); rect(x + 17, 157, 20, 1); rect(x + 17, 161, 14, 1); rect(x + 17, 165, 24, 1)
            lg.setColor(0.3, 0.3, 0.42); rect(x + 80, 0, 6, 200)
            lg.setColor(0.4, 0.4, 0.52); rect(x + 81, 0, 1, 200)
        end
    end
end
function Fondo.crear()
    lg.push("all")
    lg.setFont(FUENTE.img)
    for n = 1, 4 do
        local r = love.math.newRandomGenerator(n * 77)
        Fondo.lejos[n] = lg.newCanvas(640, 200)
        lg.setCanvas(Fondo.lejos[n]); lg.clear(0, 0, 0, 0)
        Fondo.pintarLejos(n, r)
        Fondo.medio[n] = lg.newCanvas(640, 200)
        lg.setCanvas(Fondo.medio[n]); lg.clear(0, 0, 0, 0)
        Fondo.pintarMedio(n, r)
    end
    lg.setCanvas()
    lg.pop()
    local r = love.math.newRandomGenerator(5)
    for i = 1, 45 do ESTRELLAS[i] = {r:random(0, 319), r:random(0, 150), r:random()} end
    local arriba = {{0.04, 0.04, 0.14}, {0.38, 0.18, 0.45}}
    local abajo = {{0.24, 0.12, 0.36}, {1, 0.58, 0.3}}
    for n = 1, 2 do
        CIELOS[n] = {}
        for k = 0, 9 do
            local f = k / 9
            local a, b = arriba[n], abajo[n]
            CIELOS[n][k + 1] = {a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f}
        end
    end
end
function Dib.cielo(n, sinLuna)
    if n > 2 then return end
    for k = 1, 10 do lg.setColor(CIELOS[n][k]); rect(0, (k - 1) * 20, W, 20) end
    if n == 1 then
        -- for _, s in ipairs(ESTRELLAS) do   (antes)
        --     lg.setColor(1, 1, 1, 0.4 + 0.5 * abs(sin(tiempo * 1.5 + s[3] * 9))); rect(s[1], s[2], 1, 1)
        -- end
        local E = Fondo.estrellas   -- (2.0) OPTIMIZADO: todas las estrellas en una sola llamada
        if not E then
            E = {}
            for i, s in ipairs(ESTRELLAS) do E[i] = {floor(s[1]) + 0.5, floor(s[2]) + 0.5, 1, 1, 1, 1} end
            Fondo.estrellas = E
        end
        for i, s in ipairs(ESTRELLAS) do E[i][6] = 0.4 + 0.5 * abs(sin(tiempo * 1.5 + s[3] * 9)) end
        lg.setColor(1, 1, 1, 1); lg.points(E)
        if sinLuna then return end
        setc(1, 0.97, 0.85); lg.circle("fill", 256, 38, 14)
        setc(0.85, 0.82, 0.72); lg.circle("fill", 251, 34, 3); lg.circle("fill", 260, 44, 2)
    else
        setc(1, 0.85, 0.4, 0.3); lg.circle("fill", 70, 120, 30)
        setc(1, 0.8, 0.35); lg.circle("fill", 70, 120, 22)
    end
end
function Dib.platillo(x, y, rayo)
    if rayo then setc(0.6, 1, 0.6, 0.12); lg.polygon("fill", x - 4, y + 2, x + 4, y + 2, x + 16, SUELO, x - 16, SUELO) end
    setc(0.55, 0.95, 0.6, 0.6); lg.ellipse("fill", x, y - 3, 5, 3)
    setc(0.55, 0.55, 0.65); lg.ellipse("fill", x, y, 11, 3)
    if floor(tiempo * 6) % 2 == 0 then setc(1, 0.9, 0.3) else setc(1, 0.4, 0.4) end
    rect(x - 6, y + 1, 2, 1); rect(x + 4, y + 1, 2, 1)
end
function Dib.capas(n, cx)
    lg.setColor(1, 1, 1)
    local ox = -floor((cx * 0.25) % 640)
    lg.draw(Fondo.lejos[n], ox, 0); lg.draw(Fondo.lejos[n], ox + 640, 0)
    if n == 3 then
        -- el tren del metro pasa por atras
        local tx = ((tiempo * 170) % 1500) - 500
        if tx > -320 and tx < W then
            setc(0.75, 0.75, 0.8); rect(tx, 150, 320, 40)
            setc(0.2, 0.45, 0.8); rect(tx, 172, 320, 5)
            for k = 0, 9 do setc(0.95, 0.95, 0.7); rect(tx + 8 + k * 31, 156, 18, 11) end
            setc(0.4, 0.4, 0.45); for k = 0, 3 do rect(tx + k * 80, 150, 2, 40) end
        end
    end
    ox = -floor((cx * 0.5) % 640)
    lg.setColor(1, 1, 1)
    lg.draw(Fondo.medio[n], ox, 0); lg.draw(Fondo.medio[n], ox + 640, 0)
    if n == 2 then
        for k = 1, 2 do
            local x = ((tiempo * (14 + k * 6) + k * 170) % 420) - 50
            Dib.platillo(x, 30 + k * 16 + sin(tiempo * 2 + k) * 3, false)
        end
    end
end
local SUELOS = {
    {{0.55, 0.55, 0.6}, {0.2, 0.2, 0.24}, {0.45, 0.45, 0.5}},
    {{0.58, 0.5, 0.5}, {0.38, 0.32, 0.36}, {0.3, 0.24, 0.3}},
    {{1, 0.85, 0.2}, {0.5, 0.5, 0.48}, {0.4, 0.4, 0.38}},
    {{0.4, 0.9, 1}, {0.28, 0.3, 0.4}, {0.2, 0.22, 0.3}},
}
function Dib.suelo(n, cx)
    local S = SUELOS[n]
    local fx = floor(cx)
    color(S[2]); rect(0, SUELO, W, H - SUELO)
    color(S[1]); rect(0, SUELO, W, 3)
    if G.TEX then G.TEX.suelo(fx) end   -- (texturas) grano, grietas y piedritas del suelo (ya horneado)
    local o = fx % 16
    color(S[3])
    for k = 0, 21 do
        local x = k * 16 - o
        if n == 1 then
            rect(x, SUELO + 3, 1, 6)
            setc(0.6, 0.6, 0.66); rect(x, SUELO + 8, 16, 2)
            if (k + floor(fx / 16)) % 3 == 0 then setc(1, 0.85, 0.3); rect(x + 2, SUELO + 22, 10, 2) end
            color(S[3])
        elseif n == 2 then
            rect(x + 4, SUELO + 12, 6, 7); rect(x + 4, SUELO + 26, 6, 7)
        elseif n == 3 then
            rect(x, SUELO + 3, 1, H - SUELO); setc(0.3, 0.3, 0.3); rect(x + 6, SUELO + 1, 2, 1); color(S[3])
        else
            rect(x, SUELO + 3, 1, H - SUELO); rect(x, SUELO + 14, 16, 1)
        end
    end
    if n == 1 then
        -- carros por la calle de enfrente
        for k = 1, 2 do
            local dir = (k == 1) and 1 or -1
            local x = ((tiempo * (60 + k * 25) + k * 230) % 560) - 120
            if dir < 0 then x = W - x end
            local y = (k == 1) and 226 or 218
            color((k == 1) and C.rojo or C.azul); rect(x - 16, y, 32, 8); rect(x - 9, y - 6, 18, 6)
            setc(0.7, 0.9, 1); rect(x - 7, y - 5, 6, 4); rect(x + 1, y - 5, 6, 4)
            setc(0.1, 0.1, 0.12); lg.circle("fill", x - 9, y + 9, 3); lg.circle("fill", x + 9, y + 9, 3)
            setc(1, 1, 0.7); rect(dir > 0 and (x + 15) or (x - 16), y + 2, 1, 2)
        end
    end
    for _, g in ipairs(G.huecos) do
        local x0 = g.x0 - fx
        if x0 < W and g.x1 - fx > 0 then
            setc(0.06, 0.03, 0.1); rect(x0, SUELO, g.x1 - g.x0, H - SUELO)
            setc(1, 0.8, 0.4, 0.6); rect(x0 + 6, SUELO + 20, 2, 2); rect(x0 + 20, SUELO + 30, 2, 2)
            setc(0.7, 0.62, 0.62); rect(x0 - 2, SUELO - 2, 2, H - SUELO + 2); rect(x0 + g.x1 - g.x0, SUELO - 2, 2, H - SUELO + 2)
        end
    end
end
function Dib.plataformas(n)
    local fx = G.camX
    for _, p in ipairs(G.plats) do
        if p.x + p.w > fx and p.x < fx + W then
            if n == 1 then
                setc(0.45, 0.42, 0.52); rect(p.x, p.y, p.w, 5)
                setc(0.6, 0.58, 0.68); rect(p.x, p.y, p.w, 1)
                setc(0.3, 0.28, 0.35); rect(p.x + 2, p.y + 5, 2, SUELO - p.y - 5); rect(p.x + p.w - 4, p.y + 5, 2, SUELO - p.y - 5)
            elseif n == 2 then
                setc(0.55, 0.38, 0.25); rect(p.x, p.y, p.w, 5)
                setc(0.7, 0.5, 0.32); rect(p.x, p.y, p.w, 1)
                setc(0.4, 0.28, 0.2); for k = 6, p.w - 2, 8 do rect(p.x + k, p.y + 1, 1, 4) end
            elseif n == 3 then
                setc(0.4, 0.42, 0.45); rect(p.x, p.y, p.w, 5)
                setc(1, 0.85, 0.2); rect(p.x, p.y, p.w, 1)
                setc(0.3, 0.3, 0.33); rect(p.x + 4, p.y + 5, 2, SUELO - p.y - 5); rect(p.x + p.w - 6, p.y + 5, 2, SUELO - p.y - 5)
            else
                setc(0.3, 0.32, 0.45); rect(p.x, p.y, p.w, 4)
                setc(0.4, 0.9, 1, 0.8); rect(p.x, p.y, p.w, 1)
                setc(0.4, 0.9, 1, 0.25 + 0.15 * sin(tiempo * 6)); rect(p.x + 4, p.y + 4, p.w - 8, 3)
            end
        end
    end
end

-- =====================================================================
-- DIBUJO DEL JUEGO
-- =====================================================================
function Dib.parts()
    for _, p in ipairs(G.parts) do color(p.col, min(1, p.vida * 3)); rect(floor(p.x), floor(p.y), 2, 2) end
end
function Dib.corazon(x, y, lleno)
    if lleno then setc(1, 0.25, 0.35) else setc(0.25, 0.2, 0.28) end
    rect(x + 1, y, 2, 1); rect(x + 4, y, 2, 1); rect(x, y + 1, 7, 2); rect(x + 1, y + 3, 5, 1); rect(x + 2, y + 4, 3, 1); rect(x + 3, y + 5, 1, 1)
    if lleno then setc(1, 0.7, 0.75); rect(x + 1, y + 1, 1, 1) end
end
function Dib.moneda(x, y, fase)
    local w = max(1, floor(abs(sin(tiempo * 6 + fase)) * 5 + 0.5))
    setc(0.85, 0.6, 0.1); rect(x - floor(w / 2), y - 3, w, 6)
    setc(1, 0.9, 0.3); rect(x - floor(w / 2), y - 3, max(1, w - 1), 5)
end
function Dib.item(it)
    local x, y = floor(it.x), floor(it.y - 4 + sin(tiempo * 5) * 1.5)
    if it.t < 2 and floor(tiempo * 10) % 2 == 0 then return end
    if it.tipo == "corazon" then Dib.corazon(x - 3, y - 3, true)
    elseif it.tipo == "estrella" then
        local c = ARCOIRIS[floor(tiempo * 10) % 6 + 1]
        color(c); rect(x - 1, y - 5, 3, 11); rect(x - 5, y - 1, 11, 3); rect(x - 3, y - 3, 7, 7)
    elseif it.tipo == "energia" then
        setc(0.2, 0.3, 0.5); rect(x - 4, y - 5, 9, 11)
        color(C.cian); rect(x, y - 4, 2, 3); rect(x - 1, y - 1, 3, 2); rect(x - 1, y + 1, 2, 3)
    else
        setc(0.55, 0.38, 0.2); rect(x - 4, y - 3, 9, 8); rect(x - 2, y - 5, 5, 2)
        texto("$", x - 1, y - 1, 1, C.amarillo)
    end
end
function Dib.jugador()
    local P = G.P
    if P.inv > 0 and P.estrella <= 0 and G.estado == "juego" and floor(tiempo * 20) % 2 == 0 then return end
    local h = HEROES[P.heroe]
    ST.anda = P.mueve and P.suelo
    ST.aire = not P.suelo
    ST.ataca = P.ataT > 0
    ST.esp = P.espT > 0
    ST.vuela = P.vuela
    ST.t = P.anim
    blancoForzado = P.estrella > 0 and floor(tiempo * 12) % 2 == 0
    Dib.heroe(h.id, P.x + P.w / 2, P.y + P.h, P.dir, 1, ST)
    blancoForzado = false
    if P.escudo > 0 and (P.escudo > 1 or floor(tiempo * 10) % 2 == 0) then
        setc(0.5, 0.85, 1, 0.22); lg.circle("fill", P.x + P.w / 2, P.y + 11, 19)
        setc(0.7, 0.95, 1, 0.8); lg.circle("line", P.x + P.w / 2, P.y + 11, 19 + sin(tiempo * 10))
    end
    if P.estrella > 0 and rnd() < 0.4 then Fx.chispas(P.x + rnd(0, P.w), P.y + rnd(0, P.h), ARCOIRIS[rnd(1, 6)], 1, 30) end
    if P.cambioT > 0 then textoCentroEn(h.nombre, P.x + P.w / 2, P.y - 16 - (1 - P.cambioT) * 6, 1, h.col) end
end
function Dib.balas()
    for _, b in ipairs(G.balas) do
        if b.tipo == "plasma" then
            setc(0.4, 0.9, 1, 0.5); rect(b.x - 4, b.y - 2, 8, 4)
            setc(1, 1, 1); rect(b.x - 2, b.y - 1, 4, 2)
        elseif b.tipo == "flecha" then
            color(C.rosa); lg.line(b.x - b.vx * 0.03, b.y - b.vy * 0.03, b.x, b.y)
            setc(1, 1, 1); rect(b.x - 1, b.y - 1, 2, 2)
        else
            color(C.naranja); rect(b.x - 1, b.y - 10 - rnd(0, 2), 2, 4)
            setc(0.85, 0.85, 0.9); rect(b.x - 1.5, b.y - 6, 3, 6)
            color(C.rojo); rect(b.x - 1.5, b.y, 3, 2)
        end
    end
    for _, b in ipairs(G.ebalas) do
        if b.tipo == "bola" then
            setc(1, 0.4, 0.9, 0.6); lg.circle("fill", b.x, b.y, 4)
            setc(1, 1, 1); lg.circle("fill", b.x, b.y, 1.5)
        elseif b.tipo == "bomba" then
            setc(0.15, 0.15, 0.2); lg.circle("fill", b.x, b.y, 4)
            if floor(tiempo * 10) % 2 == 0 then color(C.rojo) else color(C.amarillo) end
            rect(b.x, b.y - 5, 1, 2)
        else
            local d = b.vx > 0 and 1 or -1
            setc(0.75, 0.75, 0.8); lg.polygon("fill", b.x - d * 6, b.y - 4, b.x - d * 6, b.y + 4, b.x + d * 6, b.y)
            setc(0.45, 0.45, 0.5); rect(b.x - d * 6 - 1, b.y - 1, 6, 2)
        end
    end
end
function Dib.escena()
    local n = G.nivel
    local cx = G.camX
    local sx, sy = 0, 0
    if G.temblor > 0 then sx = floor(sin(tiempo * 70) * 2 + 0.5); sy = floor(cos(tiempo * 55) * 2 + 0.5) end
    lg.push()
    lg.translate(sx, sy)
    Dib.cielo(n)
    Dib.capas(n, cx)
    Dib.suelo(n, cx)
    lg.push()
    lg.translate(-floor(cx), 0)
    -- laseres de la nave
    for _, L in ipairs(G.laseres) do
        if L.x > cx - 10 and L.x < cx + W + 10 then
            setc(0.35, 0.35, 0.45); rect(L.x - 5, 22, 10, 7); rect(L.x - 5, SUELO - 5, 10, 5)
            if L.on then
                setc(1, 0.2, 0.4, 0.75); rect(L.x - 2, 29, 4, SUELO - 34)
                setc(1, 0.9, 0.95); rect(L.x - 0.5, 29, 1, SUELO - 34)
            elseif L.aviso and floor(tiempo * 12) % 2 == 0 then
                setc(1, 0.3, 0.4, 0.5); rect(L.x - 0.5, 29, 1, SUELO - 34)
            end
            if L.on or L.aviso then color(C.rojo) else color(C.verde) end
            rect(L.x - 2, 26, 4, 2)
        end
    end
    Dib.plataformas(n)
    for _, o in ipairs(G.ondas) do
        setc(0.75, 0.62, 0.45, 0.8); rect(o.x - 5, SUELO - 6, 10, 6); rect(o.x - 3, SUELO - 10, 6, 4)
    end
    for _, m in ipairs(G.mon) do
        if m.t > 2 or floor(tiempo * 10) % 2 == 0 then Dib.moneda(floor(m.x), floor(m.y), m.x * 0.1) end
    end
    for _, it in ipairs(G.items) do Dib.item(it) end
    for _, e in ipairs(G.ene) do Dib.enemigo(e) end
    Dib.jugador()
    Dib.balas()
    for _, r in ipairs(G.rayos) do
        lg.setLineWidth(3); setc(0.5, 0.8, 1, 0.5); lg.line(r.pts)
        lg.setLineWidth(1); setc(1, 1, 0.7); lg.line(r.pts)
    end
    Dib.parts()
    for _, f in ipairs(G.flot) do texto(f.s, f.x + 1, f.y + 1, 1, C.negro, 0.7); texto(f.s, f.x, f.y, 1, f.col) end
    lg.pop()
    lg.pop()
    -- avisos encima
    if G.sigue > 0 and floor(tiempo * 4) % 2 == 0 then
        textoSombra("SIGUE", W - 48, 96, 1, C.amarillo)
        textoSombra(">>", W - 22, 96, 1, C.amarillo)
    end
    if G.aviso then textoCentro(G.aviso.s, 40, 1, G.aviso.col) end
    if G.banner then
        local b = G.banner
        color(C.negro, 0.55); rect(0, 78, W, 46)
        textoBaila(b.s1, W / 2, 84, 3, ARCOIRIS, 2)
        textoCentro(b.s2, 110, 1, C.crema)
    end
    -- el aviso del halcon y del tren
    local j = G.jefe
    if j and not j.muerto and j.est == "aviso" and floor(tiempo * 8) % 2 == 0 then
        local ax = floor(j.x + j.w / 2 - cx)
        ax = max(8, min(W - 14, ax))
        textoSombra("!", ax, SUELO - 60, 3, C.rojo)
    end
end
function Dib.hud()
    local P = G.P
    local h = HEROES[P.heroe]
    setc(0, 0, 0, 0.6); rect(0, 0, W, 20)
    for i = 1, P.vidaMax do Dib.corazon(3 + (i - 1) * 9, 3, i <= P.vida) end
    texto(G.txtPts, 4, 12, 1, C.crema)
    for k = 1, 4 do
        local x = 92 + (k - 1) * 17
        local sel = k == P.heroe
        local hk = HEROES[k]
        color(hk.col, sel and 1 or 0.35); rect(x, 2, 13, 9)
        texto(hk.ini, x + 5, 4, 1, C.negro)
        if sel then color(C.blanco); lg.rectangle("line", x - 0.5, 1.5, 14, 10) end
        setc(0.2, 0.2, 0.3); rect(x, 13, 13, 3)
        if G.en[k] >= hk.costo then color(C.amarillo) else color(C.cian, 0.8) end
        rect(x, 13, floor(13 * G.en[k] / 100), 3)
    end
    texto("L", 84, 5, 1, C.gris); texto("R", 161, 5, 1, C.gris)
    texto(h.nombre, 170, 3, 1, h.col)
    if G.en[P.heroe] >= h.costo then
        if floor(tiempo * 3) % 2 == 0 then texto("Y LISTO!", 170, 12, 1, C.amarillo) end
    else
        setc(0.2, 0.2, 0.3); rect(170, 13, 30, 3)
        color(C.cian); rect(170, 13, floor(30 * G.en[P.heroe] / h.costo), 3)
    end
    Dib.moneda(W - 74, 6, 0)
    texto(G.txtMon, W - 68, 4, 1, C.amarillo)
    color(h.col); rect(W - 30, 3, 6, 6)
    texto(VTXT[max(0, min(9, P.vidas))], W - 22, 4, 1, C.crema)
    if h.id == "volto" and not P.suelo then
        setc(0.2, 0.2, 0.3); rect(W - 74, 13, 40, 3)
        color(C.naranja); rect(W - 74, 13, floor(40 * max(0, P.fuel) / 1.4), 3)
    end
    local j = G.jefe
    if j and not j.muerto then
        panel(60, 22, 200, 14, C.rojo)
        textoCentro(G.niv.jefeNombre, 24, 1, C.crema)
        setc(0.3, 0.1, 0.1); rect(63, 31, 194, 3)
        color(C.rojo); rect(63, 31, floor(194 * max(0, j.vida) / j.vidaMax), 3)
    end
end
function Dib.intro()
    color(C.negro, 0.55); rect(0, 0, W, H)
    panel(30, 66, 260, 104, HEROES[(floor(tiempo * 2) % 4) + 1].col)
    textoCentro(G.txtNivel, 76, 1, C.gris)
    textoBaila(G.niv.nombre, W / 2, 90, 3, ARCOIRIS, 2)
    for i, l in ipairs(G.niv.lineas) do textoCentro(l, 116 + (i - 1) * 8, 1, C.crema) end
    -- textoCentro("JEFE: " .. G.niv.jefeNombre, 140, 1, C.rojo)   (antes)
    if not G.niv.txtJefe then G.niv.txtJefe = "JEFE: " .. G.niv.jefeNombre end   -- (2.0) se arma una vez
    textoCentro(G.niv.txtJefe, 140, 1, C.rojo)
    if G.introT > 0.6 and floor(tiempo * 3) % 2 == 0 then textoCentro("A: A PELEAR!", 156, 1, C.amarillo) end
end
-- local PAUSA_OPS = {"SEGUIR", "SALIR AL TITULO"}   (antes)
-- local PAUSA_OPS = {"SEGUIR", "LOGROS", "SALIR AL TITULO"}   -- (logros)   (antes)
local PAUSA_OPS = {"SEGUIR", "FORJA", "LOGROS", "SALIR AL TITULO"}   -- (2.0) la FORJA
-- local AYUDA = {"A: SALTAR    B: ATACAR    Y: PODER", "L / R: CAMBIAR DE HEROE", "ABAJO + A: BAJAR DE UNA PLATAFORMA", "VOLTO: MANTEN A EN EL AIRE PARA VOLAR"}   (antes)
local AYUDA = {"A: SALTAR    B: ATACAR    Y: PODER", "L / R: CAMBIAR DE HEROE", "ABAJO + A: BAJAR DE UNA PLATAFORMA", "VOLTO: MANTEN A EN EL AIRE PARA VOLAR",
    "X: GRANADA   ABAJO/ARRIBA + X: BLOQUES"}   -- (2.0) lo de la FORJA
function Dib.pausa()
    color(C.negro, 0.6); rect(0, 0, W, H)
    panel(50, 46, 220, 150, C.amarillo)
    textoBaila("PAUSA", W / 2, 54, 3, ARCOIRIS, 1)
    for i, op in ipairs(PAUSA_OPS) do
        local sel = i == G.psel
        -- local y = 78 + (i - 1) * 18   (antes)
        -- local y = 75 + (i - 1) * 16   -- (logros) 3 opciones: un poco mas juntas   (antes)
        local y = 72 + (i - 1) * 14   -- (2.0) 4 opciones
        -- panel(90, y, 140, 14, sel and C.amarillo or C.oscuro, sel and C.oscuro or C.panel)   (antes)
        panel(90, y, 140, 12, sel and C.amarillo or C.oscuro, sel and C.oscuro or C.panel)
        if sel then
            local b = floor(tiempo * 4) % 2
            texto(">", 95 + b, y + 4, 1, C.amarillo); texto("<", 222 - b, y + 4, 1, C.amarillo)
        end
        if op == "LOGROS" then op = G.LG.textoMenu() end   -- (logros)
        if op == "FORJA" then op = G.V4.FJ.textoMenu() end   -- (2.0) "FORJA !" si ya puedes fabricar algo
        textoCentro(op, y + 4, 1, sel and C.amarillo or C.blanco)
    end
    -- for i, l in ipairs(AYUDA) do textoCentro(l, 122 + (i - 1) * 10, 1, C.crema) end   (antes)
    -- for i, l in ipairs(AYUDA) do textoCentro(l, 127 + (i - 1) * 10, 1, C.crema) end   -- (logros) un poco mas abajo   (antes)
    for i, l in ipairs(AYUDA) do textoCentro(l, 130 + (i - 1) * 9, 1, C.crema) end   -- (2.0) 5 renglones
    textoCentro(G.niv.nombre, 176, 1, C.gris)
    textoCentro(G.txtNivel, 184, 1, C.gris)
    G.V4.dibujarAviso(201)   -- (2.0) EVENTO DOOMSDAY: QUEDAN N DIAS
end
function Dib.listo()
    color(C.negro, 0.5); rect(0, 0, W, H)
    panel(30, 60, 260, 100, C.verde)
    textoBaila("NIVEL COMPLETO!", W / 2, 70, 2, ARCOIRIS, 2)
    -- textoCentro(G.niv.jefeNombre .. " SE APAGO", 92, 1, C.crema)   (antes)
    if not G.niv.txtApago then G.niv.txtApago = G.niv.jefeNombre .. " SE APAGO" end   -- (2.0) se arma una vez
    textoCentro(G.niv.txtApago, 92, 1, C.crema)
    textoCentro(G.txtBono, 106, 1, C.amarillo)
    textoCentro("PUNTOS " .. G.txtPts, 118, 1, C.crema)
    for k = 1, 4 do Dib.heroePose(k, 100 + (k - 1) * 40, 152 - abs(sin(tiempo * 5 + k)) * 6, 1, 1, true) end
    if G.listoT2 > 1.2 and floor(tiempo * 3) % 2 == 0 then textoCentro("A: SEGUIR", 166, 1, C.amarillo) end
end
function Dib.perdio()
    color(C.negro, 0.6); rect(0, 0, W, H)
    panel(40, 66, 240, 96, C.rojo)
    textoBaila("OH NO!", W / 2, 74, 3, COLS_OH, 2)
    textoCentro("LA LIGA SE CANSO... PERO NO SE RINDE", 98, 1, C.crema)
    textoCentro("TUS MONEDAS Y MEJORAS SE QUEDAN", 110, 1, C.amarillo)
    if G.perdioT > 1 then
        textoCentro("A: OTRA VEZ ESTE NIVEL", 128, 1, C.verde)
        textoCentro("B: IR AL TITULO", 140, 1, C.gris)
    end
end

-- =====================================================================
-- TITULO
-- =====================================================================
local TXT_SONIDO = {[true] = "SONIDO: SI", [false] = "SONIDO: NO"}
function Titulo.abrir()
    G.estado = "titulo"
    G.confirmar = false
    G.camX = 0
    G.parts, G.flot, G.huecos = {}, {}, {}
    Titulo.ops = {"JUGAR"}
    if save.partida then Titulo.ops[#Titulo.ops + 1] = "CONTINUAR" end
    Titulo.ops[#Titulo.ops + 1] = "HEROES"
    Titulo.ops[#Titulo.ops + 1] = "LOGROS"   -- (logros)
    Titulo.ops[#Titulo.ops + 1] = "SONIDO"
    G.tsel = save.partida and 2 or 1
    Titulo.txtRec = "RECORD " .. save.record .. "    MONEDAS " .. save.monedas
    if save.ganadas > 0 then Titulo.txtRec = Titulo.txtRec .. "    CIUDAD SALVADA x" .. save.ganadas end
end
function Titulo.update(dt)
    local n = #Titulo.ops
    if IN.pres.arriba then G.tsel = (G.tsel - 2) % n + 1; G.confirmar = false; sonar("menu") end
    if IN.pres.abajo then G.tsel = G.tsel % n + 1; G.confirmar = false; sonar("menu") end
    if IN.pres.esc and #IN.js == 0 then guardar(); love.event.quit(); return end
    if IN.pres.a or IN.pres.start then
        local op = Titulo.ops[G.tsel]
        if op == "JUGAR" then
            if save.partida and not G.confirmar then G.confirmar = true; sonar("menu")
            else sonar("power"); Partida.nueva() end
        elseif op == "CONTINUAR" then
            sonar("power"); Partida.continuar()
        elseif op == "HEROES" then
            G.estado, G.hver = "heroes", 1; sonar("menu")
        elseif op == "LOGROS" then G.LG.pantalla()   -- (logros) la pantalla de LOGROS
        elseif op == "SONIDO" then
            save.sonido = not save.sonido
            if save.sonido then Son.musica:play() else Son.musica:pause() end
            guardar(); sonar("menu")
        end
    end
end
function Titulo.dibujar()
    Dib.cielo(1)
    Dib.capas(1, tiempo * 18)
    for k = 1, 3 do
        local x = (tiempo * (16 + k * 7) + k * 140) % 420 - 50
        Dib.platillo(x, 52 + k * 16 + sin(tiempo * 2 + k) * 4, k == 2)
    end
    G.huecos = G.huecos or {}
    Dib.suelo(1, tiempo * 40)
    -- los cuatro heroes
    Dib.heroePose(1, 32, SUELO, 1, 2)
    Dib.heroePose(2, 76, SUELO, 1, 2)
    Dib.heroePose(3, 246, SUELO, -1, 2)
    Dib.heroePose(4, 290, SUELO, -1, 2)
    -- logo con sombra
    color(C.negro, 0.45); rect(0, 4, W, 70)
    textoBaila("LIGA DE", W / 2, 8, 3, COLS_LIGA, 1)
    textoBaila("HEROES", W / 2, 27, 5, ARCOIRIS, 2)
    local bx = floor((W - textoAncho("MAXIMOT", 2)) / 2)
    color(C.rojo); rect(bx - 6, 59, textoAncho("MAXIMOT", 2) + 12, 14)
    textoSombra("MAXIMOT", bx, 61, 2, C.amarillo)
    -- opciones
    for i, op in ipairs(Titulo.ops) do
        local sel = i == G.tsel
        local t = op
        if op == "SONIDO" then t = TXT_SONIDO[save.sonido] end
        if op == "LOGROS" then t = G.LG.textoMenu() end   -- (logros) "LOGROS  120 PM"
        if op == "FORJA" then t = G.V4.FJ.textoMenu() end   -- (2.0) "FORJA !" si ya puedes fabricar algo
        if op == "JUGAR" and sel and G.confirmar then t = "SEGURO? A OTRA VEZ" end
        local y = 84 + (i - 1) * 17
        panel(104, y, 112, 14, sel and C.amarillo or C.oscuro, sel and C.oscuro or C.panel, 0.95)
        if sel then
            local b = floor(tiempo * 4) % 2
            texto(">", 109 + b, y + 5, 1, C.amarillo); texto("<", 208 - b, y + 5, 1, C.amarillo)
        end
        textoCentro(t, y + 5, 1, sel and C.amarillo or C.blanco)
    end
    color(C.negro, 0.65); rect(0, 207, W, 11)
    textoCentro(Titulo.txtRec, 210, 1, C.amarillo)
    botones(BOT_TITULO, 226)
    texto(VERSION, W - 19, 3, 1, C.negro, 0.7); texto(VERSION, W - 20, 2, 1, C.blanco)
end

-- =====================================================================
-- HEROES: conoce a la liga
-- =====================================================================
function HeroesVer.update(dt)
    if IN.pres.der or IN.pres.r then G.hver = G.hver % 4 + 1; sonar("cambio") end
    if IN.pres.izq or IN.pres.l then G.hver = (G.hver - 2) % 4 + 1; sonar("cambio") end
    if IN.pres.b or IN.pres.a or IN.pres.start or IN.pres.esc then sonar("menu"); Titulo.abrir(); G.tsel = save.partida and 3 or 2 end
end
function HeroesVer.dibujar()
    local k = G.hver
    local h = HEROES[k]
    Dib.cielo(k <= 2 and k or 1)
    Dib.capas(k, tiempo * 15)
    color(C.negro, 0.45); rect(0, 0, W, H)
    textoBaila("LA LIGA", W / 2, 8, 3, ARCOIRIS, 1)
    panel(12, 32, 296, 170, h.col)
    -- el heroe grande, en un pedestal
    setc(0.2, 0.2, 0.3); rect(30, 160, 90, 10)
    color(h.col, 0.6); rect(30, 160, 90, 2)
    ST.anda, ST.aire, ST.vuela, ST.t = false, false, false, 0
    local c = tiempo % 2.4
    ST.ataca = c > 1.6 and c < 1.9
    ST.esp = c > 2.0
    if h.id == "volto" and c < 1.2 then ST.aire, ST.vuela = true, true end
    local yv = (ST.vuela) and (-8 - sin(tiempo * 3) * 4) or 0
    Dib.heroe(h.id, 75, 160 + yv, 1, 3, ST)
    -- efecto del ataque
    if c > 1.6 and c < 2.4 then
        local f = (c - 1.6) / 0.8
        if h.id == "volto" then setc(0.4, 0.9, 1); rect(110 + f * 60, 112 + yv, 8, 4)
        elseif h.id == "lira" then color(C.rosa); lg.line(105 + f * 60, 112, 117 + f * 60, 112 - f * 10)
        elseif h.id == "roco" then setc(0.7, 0.6, 0.45, 1 - f); rect(110, 150 - f * 8, 30 * f + 4, 10)
        else
            setc(1, 1, 0.6)
            lg.line(95, 80, 110, 90, 102, 100, 125, 110, 118, 120, 140, 130)
        end
    end
    -- datos
    textoSombra(h.nombre, 140, 44, 3, h.col)
    texto(h.tipo, 140, 64, 1, C.crema)
    texto(h.txtB, 140, 80, 1, C.rojo)
    texto(h.txtY, 140, 92, 1, C.amarillo)
    for i, l in ipairs(h.lineas) do texto(l, 140, 108 + (i - 1) * 9, 1, C.crema) end
    if h.id == "chispa" then texto("SU PODER SE LLENA MAS RAPIDO", 140, 166, 1, C.cian) end
    -- puntitos
    for i = 1, 4 do
        if i == k then color(HEROES[i].col) else color(C.gris, 0.4) end
        rect(W / 2 - 26 + (i - 1) * 14, 186, 8, 4)
    end
    local b = floor(tiempo * 4) % 2
    texto("<", 18 - b, 110, 2, C.amarillo); texto(">", W - 18 + b, 110, 2, C.amarillo)
    botones(BOT_HEROES, 222)
end

-- =====================================================================
-- TALLER DE LA LIGA (tienda entre niveles)
-- =====================================================================
local TIENDA = {
    {id = "vida", nombre = "+1 CORAZON", desc = "TODOS LOS HEROES AGUANTAN MAS GOLPES", max = 3, base = 40},
    {id = "fuerza", nombre = "MAS FUERZA", desc = "TODOS LOS ATAQUES PEGAN MAS FUERTE", max = 3, base = 50},
    {id = "recarga", nombre = "RECARGA RAPIDA", desc = "EL PODER Y SE LLENA MAS RAPIDO", max = 3, base = 40},
    {id = "iman", nombre = "IMAN DE MONEDAS", desc = "LAS MONEDAS VIENEN SOLITAS HACIA TI", max = 1, base = 60},
    {id = "vidas", nombre = "VIDA EXTRA", desc = "UNA VIDA MAS PARA ESTA PARTIDA", max = 9, base = 30},
    {id = "salir", nombre = "SIGUIENTE NIVEL >", desc = "A PELEAR CONTRA LOS ROBOTS!"},
}
function Tienda.nivelDe(it)
    if it.id == "vidas" then return G.P.vidas end
    return save[it.id] or 0
end
function Tienda.precio(it)
    if it.id == "vidas" then return it.base end
    return it.base + Tienda.nivelDe(it) * it.base
end
function Tienda.refrescar()
    for _, it in ipairs(TIENDA) do
        if it.base then
            if Tienda.nivelDe(it) >= it.max then it.txt = "MAXIMO" else it.txt = "$" .. Tienda.precio(it) end
        end
    end
end
function Tienda.abrir(n, v)
    G.estado, G.tsel2 = "tienda", 1
    G.sigNivel, G.sigVuelta = n, v
    save.partida, save.pnivel, save.pvuelta, save.pvidas, save.ppuntos = true, n, v, G.P.vidas, G.puntos
    guardar()
    Tienda.msg, Tienda.msgT = nil, 0
    Tienda.refrescar()
end
function Tienda.update(dt)
    Tienda.msgT = max(0, (Tienda.msgT or 0) - dt)
    local n = #TIENDA
    if IN.pres.arriba then G.tsel2 = (G.tsel2 - 2) % n + 1; sonar("menu") end
    if IN.pres.abajo then G.tsel2 = G.tsel2 % n + 1; sonar("menu") end
    local it = TIENDA[G.tsel2]
    if IN.pres.b or IN.pres.start or (IN.pres.a and it.id == "salir") then
        sonar("power")
        save.pvidas = G.P.vidas
        G.vuelta = G.sigVuelta
        Nivel.empezar(G.sigNivel)
        return
    end
    if IN.pres.a then
        if Tienda.nivelDe(it) >= it.max then
            sonar("error"); Tienda.msg, Tienda.msgT = "YA ESTA AL MAXIMO", 1.5
        elseif save.monedas < Tienda.precio(it) then
            sonar("error"); Tienda.msg, Tienda.msgT = "TE FALTAN MONEDAS", 1.5
        else
            Partida.sumarMonedas(-Tienda.precio(it))
            if it.id == "vidas" then G.P.vidas = G.P.vidas + 1 else save[it.id] = save[it.id] + 1 end
            save.pvidas = G.P.vidas
            guardar()
            sonar("power")
            Tienda.msg, Tienda.msgT = "LISTO! " .. it.nombre, 1.5
            Tienda.refrescar()
        end
    end
end
function Tienda.dibujar()
    Dib.cielo(1)
    Dib.capas(4, tiempo * 6)
    color(C.negro, 0.5); rect(0, 0, W, H)
    textoBaila("TALLER DE LA LIGA", W / 2, 8, 2, ARCOIRIS, 1)
    Dib.moneda(W / 2 - 30, 29, 0)
    texto(G.txtMon, W / 2 - 22, 27, 1, C.amarillo)
    texto("MONEDAS", W / 2 + 4, 27, 1, C.crema)
    for i, it in ipairs(TIENDA) do
        local sel = i == G.tsel2
        local y = 38 + (i - 1) * 21
        panel(40, y, 240, 18, sel and C.amarillo or C.oscuro, sel and C.panel2 or C.panel)
        if sel then texto(">", 44 + floor(tiempo * 4) % 2, y + 7, 1, C.amarillo) end
        texto(it.nombre, 52, y + 4, 1, sel and C.amarillo or C.blanco)
        if it.base then
            local lv = Tienda.nivelDe(it)
            if it.id == "vidas" then
                texto(VTXT[min(9, lv)], 52, y + 11, 1, C.crema)
            else
                for k = 1, it.max do
                    if k <= lv then color(C.verde) else color(C.gris, 0.4) end
                    rect(52 + (k - 1) * 8, y + 11, 6, 3)
                end
            end
            local c = (it.txt ~= "MAXIMO" and save.monedas < Tienda.precio(it)) and C.rojo or C.amarillo
            texto(it.txt, 272 - textoAncho(it.txt), y + 7, 1, c)
        end
    end
    -- un heroe de muestra que cambia
    Dib.heroePose(floor(tiempo / 2) % 4 + 1, 20, 160, 1, 1.5)
    Dib.heroePose(floor(tiempo / 2 + 2) % 4 + 1, 300, 160, -1, 1.5)
    local it = TIENDA[G.tsel2]
    if Tienda.msgT > 0 and Tienda.msg then textoCentro(Tienda.msg, 206, 1, C.verde)
    else textoCentro(it.desc, 206, 1, C.crema) end
    botones(BOT_TIENDA, 224)
end

-- =====================================================================
-- FINAL: salvaste la ciudad
-- =====================================================================
local Final = {}
function Final.update(dt)
    G.finalT = G.finalT + dt
    if rnd() < 0.08 then
        local x, y = rnd(30, W - 30), rnd(20, 100)
        Fx.chispas(x, y, ARCOIRIS[rnd(1, 6)], 18, 110, 40)
        if rnd() < 0.5 then sonar("boom2") end
    end
    if G.finalT > 2 and (IN.pres.a or IN.pres.start) then
        sonar("power")
        G.parts = {}
        Tienda.abrir(1, G.vuelta + 1)
    end
end
function Final.dibujar()
    Dib.cielo(1)
    Dib.capas(1, 0)
    Dib.suelo(1, 0)
    Dib.parts()
    color(C.negro, 0.45); rect(0, 14, W, 74)
    textoBaila("SALVASTE", W / 2, 20, 4, ARCOIRIS, 2)
    textoBaila("LA CIUDAD!", W / 2, 46, 4, ARCOIRIS, 2)
    textoCentro("LOS ROBOTS SE FUERON A SU PLANETA", 76, 1, C.crema)
    for k = 1, 4 do
        Dib.heroePose(k, 70 + (k - 1) * 60, SUELO - abs(sin(tiempo * 4 + k)) * 14, (k <= 2) and 1 or -1, 2, true)
    end
    textoCentro("PUNTOS " .. G.txtPts, 206, 1, C.amarillo)
    if G.finalT > 2 and floor(tiempo * 3) % 2 == 0 then
        textoCentro("A: SEGUIR. VUELVEN MAS FUERTES!", 222, 1, C.verde)
    end
end

-- =====================================================================
-- LOVE
-- =====================================================================
local Juego = {}
function Juego.update(dt)
    if IN.pres.start or IN.pres.esc then G.estado, G.psel = "pausa", 1; sonar("menu"); return end
    Jug.update(dt)
    Ene.update(dt)
    Bala.update(dt)
    EBala.update(dt)
    Onda.update(dt)
    Item.update(dt)
    Nivel.update(dt)
    G.sigue = max(0, G.sigue - dt)
end
function love.load()
    lg.setDefaultFilter("nearest", "nearest")
    lg.setLineStyle("rough")
    love.mouse.setVisible(false)
    canvas = lg.newCanvas(W, H)
    crearFuente()
    for _, h in ipairs(HEROES) do h.lineas = envolver(h.extra, 140) end
    cargarPartida()
    Son.cargar()
    Fondo.crear()
    Titulo.abrir()
    if save.sonido then Son.musica:play() end
    love.resize(lg.getDimensions())
end
function love.resize(w, h)
    escala = min(w / W, h / H)
    if escala >= 1 and floor(escala) >= escala * 0.85 then escala = floor(escala) end
    offX = floor((w - W * escala) / 2)
    offY = floor((h - H * escala) / 2)
end
function love.keypressed(k)
    if k == "f11" then love.window.setFullscreen(not love.window.getFullscreen()); love.resize(lg.getDimensions()) end
end
function love.update(dt)
    dt = min(dt, 1 / 20)
    tiempo = tiempo + dt
    IN.leer(dt)
    if IN.salir then guardar(); love.event.quit(); return end
    Fx.update(dt)
    local e = G.estado
    if e == "titulo" then Titulo.update(dt)
    elseif e == "heroes" then HeroesVer.update(dt)
    elseif e == "intro" then
        G.introT = G.introT + dt
        if (G.introT > 0.6 and (IN.pres.a or IN.pres.start or IN.pres.b)) or G.introT > 5 then
            G.estado = "juego"
            Fx.aviso("A LA DERECHA! >>", 2, C.amarillo)
        end
    elseif e == "juego" then Juego.update(dt)
    elseif e == "pausa" then
        -- if IN.pres.arriba or IN.pres.abajo then G.psel = 3 - G.psel; sonar("menu") end   (antes)
        -- (logros) ahora son 3 opciones (SEGUIR, LOGROS, SALIR AL TITULO)
        if IN.pres.arriba then G.psel = (G.psel - 2) % #PAUSA_OPS + 1; sonar("menu") end
        if IN.pres.abajo then G.psel = G.psel % #PAUSA_OPS + 1; sonar("menu") end
        local op = PAUSA_OPS[G.psel]
        -- if IN.pres.start or IN.pres.b or IN.pres.esc or (IN.pres.a and G.psel == 1) then   (antes)
        if IN.pres.start or IN.pres.b or IN.pres.esc or (IN.pres.a and op == "SEGUIR") then
            G.estado = "juego"; sonar("menu")
        elseif IN.pres.a and op == "LOGROS" then G.LG.pantalla()   -- (logros)
        elseif IN.pres.a and op == "FORJA" then sonar("menu"); G.V4.FJ.pantalla()   -- (2.0)
        -- elseif IN.pres.a and G.psel == 2 then   (antes)
        elseif IN.pres.a and op == "SALIR AL TITULO" then
            guardar(); sonar("menu"); Titulo.abrir()
        end
    elseif e == "listo" then
        G.listoT2 = G.listoT2 + dt
        if rnd() < 0.06 then Fx.chispas(G.camX + rnd(20, W - 20), rnd(30, 90), ARCOIRIS[rnd(1, 6)], 12, 90, 40) end
        if G.listoT2 > 1.2 and (IN.pres.a or IN.pres.start) then
            sonar("menu")
            if G.nivel >= #NIVELES then
                save.ganadas = save.ganadas + 1
                guardar()
                G.estado, G.finalT, G.camX, G.parts = "final", 0, 0, {}
                sonar("gana")
            else
                Tienda.abrir(G.nivel + 1, G.vuelta)
            end
        end
    elseif e == "tienda" then Tienda.update(dt)
    elseif e == "perdio" then
        G.perdioT = G.perdioT + dt
        if G.perdioT > 1 then
            if IN.pres.a then sonar("power"); G.P.vidas = 3; Nivel.empezar(G.nivel)
            elseif IN.pres.b or IN.pres.start then sonar("menu"); Titulo.abrir() end
        end
    elseif e == "final" then Final.update(dt)
    end
    G.temblor = max(0, G.temblor - dt)
end
function love.draw()
    lg.setCanvas(canvas)
    lg.clear(0, 0, 0, 1)
    lg.setColor(1, 1, 1, 1)
    local e = G.estado
    if e == "titulo" then Titulo.dibujar()
    elseif e == "heroes" then HeroesVer.dibujar()
    elseif e == "tienda" then Tienda.dibujar()
    elseif e == "final" then Final.dibujar()
    else
        Dib.escena()
        Dib.hud()
        if e == "intro" then Dib.intro()
        elseif e == "pausa" then Dib.pausa()
        elseif e == "listo" then Dib.listo()
        elseif e == "perdio" then Dib.perdio() end
    end
    lg.setCanvas()
    lg.clear(0, 0, 0, 1)
    lg.setColor(1, 1, 1, 1)
    lg.draw(canvas, offX, offY, 0, escala, escala)
end
function love.quit()
    guardar()
end

-- =====================================================================
-- (texturas) (idea de Maximo) TEXTURAS NUEVAS
--   * SUELO: una calcomania transparente (grano, grietas con su orilla clara y piedritas) que se hornea
--     UNA vez y se dibuja con un solo Quad que se repite. Sirve para los 4 niveles (es negro y blanco).
--   * FONDOS: a los edificios de atras se les multiplica una textura de ladrillos y motitas, una sola
--     vez al crear los fondos (no cuesta nada por cuadro).
--   * HEROES: luz del lado izquierdo y sombra del derecho (unos rectangulitos encima).
-- =====================================================================
G.TEX = {}
function G.TEX.hash(x, y) return (x * 92821 + y * 68917 + (x * y) % 13 * 7919) % 997 end
function G.TEX.crear()
    local T = G.TEX
    local aw, ah = 96, H - SUELO - 3
    local d = love.image.newImageData(aw, ah)
    for y = 0, ah - 1 do
        for x = 0, aw - 1 do
            local h = T.hash(x, y)
            if h % 9 == 0 then d:setPixel(x, y, 0, 0, 0, 0.2)
            elseif h % 14 == 0 then d:setPixel(x, y, 1, 1, 1, 0.1) end
        end
    end
    -- grietas: raya oscura con su orilla clara abajo
    local function grieta(x0, y0, pasos)
        local x, y = x0, y0
        for k = 1, pasos do
            if x >= 0 and x < aw and y >= 0 and y < ah - 1 then
                d:setPixel(x, y, 0, 0, 0, 0.42)
                d:setPixel(x, y + 1, 1, 1, 1, 0.16)
            end
            x = x + 1
            if T.hash(k, y0) % 3 == 0 then y = y + 1 elseif T.hash(k, x0) % 4 == 0 then y = y - 1 end
        end
    end
    grieta(6, 12, 11); grieta(52, 26, 9); grieta(70, 6, 6)
    -- piedritas: luz arriba a la izquierda y sombra abajo a la derecha
    for _, p in ipairs({{30, 20}, {84, 30}, {16, 31}, {62, 15}}) do
        d:setPixel(p[1], p[2], 1, 1, 1, 0.3); d:setPixel(p[1] + 1, p[2], 1, 1, 1, 0.15)
        d:setPixel(p[1] + 1, p[2] + 1, 0, 0, 0, 0.35); d:setPixel(p[1] + 2, p[2] + 1, 0, 0, 0, 0.25)
    end
    T.img = lg.newImage(d)
    T.img:setFilter("nearest", "nearest")
    T.img:setWrap("repeat", "clamp")
    T.aw, T.ah = aw, ah
    T.q = lg.newQuad(0, 0, W + aw, ah, aw, ah)
    -- la textura de los edificios (gris que se multiplica: solo oscurece, solo donde hay edificio)
    local f = love.image.newImageData(640, 200)
    for y = 0, 199 do
        for x = 0, 639 do
            local v = 1
            local h = T.hash(x, y)
            if y % 4 == 3 then v = 0.9                                         -- junta de ladrillos
            elseif (x + (math.floor(y / 4) % 2) * 4) % 8 == 0 then v = 0.93 end  -- junta de lado
            if h % 7 == 0 then v = v * 0.88 elseif h % 31 == 0 then v = v * 0.75 end
            f:setPixel(x, y, v, v, v, 1)
        end
    end
    T.muro = lg.newImage(f)
    for x = 0, 639 do for y = 0, 199 do
        local h = T.hash(x + 7, y + 3)
        local v = (h % 6 == 0) and 0.86 or ((h % 23 == 0) and 0.72 or 1)
        f:setPixel(x, y, v, v, v, 1)
    end end
    T.grano = lg.newImage(f)
end
function G.TEX.suelo(fx)
    local T = G.TEX
    if not T.img then return end
    lg.setColor(1, 1, 1, 1)
    lg.draw(T.img, T.q, -(fx % T.aw), SUELO + 3)
end
-- los fondos: se les multiplica la textura una sola vez, despues de crearlos
G.TEX.fondoCrear = Fondo.crear
function Fondo.crear()
    G.TEX.fondoCrear()
    G.TEX.crear()
    lg.push("all")
    lg.origin()
    lg.setColor(1, 1, 1, 1)
    lg.setBlendMode("multiply", "premultiplied")
    for n = 1, 4 do
        lg.setCanvas(Fondo.lejos[n]); lg.draw(G.TEX.grano, 0, 0)
        lg.setCanvas(Fondo.medio[n]); lg.draw((n <= 2) and G.TEX.muro or G.TEX.grano, 0, 0)
    end
    lg.setCanvas()
    lg.pop()
end
-- los heroes: luz y sombra encima del dibujo de siempre
G.TEX.LUZ = {
    volto = {{-5, -17, 1, 8, 1}, {4, -17, 1, 8, 0}, {-4, -24, 1, 6, 1}, {3, -24, 1, 6, 0}},
    lira = {{-4, -16, 1, 7, 1}, {3, -16, 1, 7, 0}, {-3, -22, 1, 1, 1}},
    roco = {{-10, -25, 1, 17, 1}, {9, -25, 1, 17, 0}, {-6, -32, 1, 7, 1}, {5, -32, 1, 7, 0}, {-3, -18, 2, 1, 1}, {4, -20, 1, 2, 0}},
    chispa = {{-3, -21, 1, 5, 1}, {2, -21, 1, 5, 0}},
}
for id, f in pairs(DIBH) do
    local L = G.TEX.LUZ[id]
    DIBH[id] = function(st)
        f(st)
        if blancoForzado then return end
        for k = 1, #L do
            local r = L[k]
            if r[5] == 1 then lg.setColor(1, 1, 1, 0.28) else lg.setColor(0, 0, 0, 0.28) end
            rect(r[1], r[2], r[3], r[4])
        end
    end
end
-- (texturas) fin

-- =====================================================================
-- (logros) (idea de Maximo) LOGROS: GANA PUNTOS MAXIMOT
--   El modulo comun es logros.lua (el mismo en todos los juegos). Aqui esta la lista de LIGA DE HEROES
--   y donde se ganan. Todo vive en G.LG y G.LGX (no gasta locales).
-- =====================================================================
G.LGX = {usados = {}}
G.LGX.LISTA = {
    -- apagar robots
    {id = "robot_1",       nombre = "PRIMER APAGON",      txt = "APAGA A TU PRIMER ROBOT",          pts = 10,  cuenta = "robots", meta = 1},
    {id = "robots_100",    nombre = "CAZAROBOTS",         txt = "APAGA 100 ROBOTS",                 pts = 25,  cuenta = "robots", meta = 100},
    {id = "robots_1000",   nombre = "DEFENSOR DE LA CIUDAD", txt = "APAGA 1000 ROBOTS",             pts = 50,  cuenta = "robots", meta = 1000},
    {id = "robots_5000",   nombre = "LEYENDA DE LA LIGA", txt = "APAGA 5000 ROBOTS",                pts = 100, cuenta = "robots", meta = 5000},
    {id = "escudo",        nombre = "ROMPESCUDOS",        txt = "APAGA A UN ROBOT CON ESCUDO",      pts = 10},
    -- poderes y heroes
    {id = "poder_1",       nombre = "PODER DESATADO",     txt = "USA UN PODER ESPECIAL",            pts = 10,  cuenta = "poderes", meta = 1},
    {id = "poderes_100",   nombre = "SUPERPODEROSO",      txt = "USA 100 PODERES ESPECIALES",       pts = 25,  cuenta = "poderes", meta = 100},
    {id = "equipo",        nombre = "EQUIPO COMPLETO",    txt = "JUEGA CON LOS 4 HEROES",           pts = 10},
    -- jefes
    {id = "jefe_arana",    nombre = "SIN PATAS",          txt = "APAGA AL TANQUE ARANA",            pts = 25},
    {id = "jefe_halcon",   nombre = "ALAS ROTAS",         txt = "APAGA AL HALCON DE HIERRO",        pts = 25},
    {id = "jefe_tren",     nombre = "FIN DEL RECORRIDO",  txt = "APAGA AL TREN TALADRO",            pts = 50},
    {id = "jefe_cerebro",  nombre = "MENTE APAGADA",      txt = "APAGA AL CEREBRO ESTELAR",         pts = 50},
    -- avance
    {id = "nivel_1",       nombre = "PRIMERA MISION",     txt = "COMPLETA UN NIVEL",                pts = 10},
    {id = "ciudad",        nombre = "CIUDAD SALVADA",     txt = "GANA EL JUEGO",                    pts = 100},
    {id = "vuelta_2",      nombre = "OTRA VUELTA",        txt = "LLEGA A LA VUELTA 2",              pts = 50},
    {id = "ganadas_3",     nombre = "HEROE ETERNO",       txt = "SALVA LA CIUDAD 3 VECES",          pts = 100, meta = 3},
    -- monedas y puntos
    {id = "monedas_100",   nombre = "ALCANCIA",           txt = "JUNTA 100 MONEDAS",                pts = 10,  cuenta = "monedas", meta = 100},
    {id = "monedas_1000",  nombre = "COFRE DE LA LIGA",   txt = "JUNTA 1000 MONEDAS",               pts = 25,  cuenta = "monedas", meta = 1000},
    {id = "monedas_10000", nombre = "BANCO DE HEROES",    txt = "JUNTA 10000 MONEDAS",              pts = 50,  cuenta = "monedas", meta = 10000},
    {id = "puntos_25000",  nombre = "BUENA PUNTUACION",   txt = "HAZ 25000 PUNTOS",                 pts = 25,  meta = 25000},
    {id = "puntos_150000", nombre = "PUNTUACION ESTELAR", txt = "HAZ 150000 PUNTOS",                pts = 50,  meta = 150000},
    -- taller
    {id = "mejora_1",      nombre = "PRIMERA MEJORA",     txt = "COMPRA UNA MEJORA EN EL TALLER",   pts = 10},
    {id = "mejora_max",    nombre = "A TOPE",             txt = "SUBE UNA MEJORA AL MAXIMO",        pts = 25},
    {id = "taller",        nombre = "TALLER COMPLETO",    txt = "TODAS LAS MEJORAS AL MAXIMO",      pts = 100},
    -- secretos
    -- (2.0) DOOMSDAY, FORJA, COFRES y BARRICADAS
    {id = "choque",        nombre = "CHOQUE DE PLANETAS", txt = "MIRA COMO CHOCAN LOS PLANETAS",    pts = 25},
    {id = "rey_fin",       nombre = "ADIOS REY DEL FIN",  txt = "VENCE AL REY DEL FIN",             pts = 50},
    {id = "forja_1",       nombre = "PRIMERA FORJA",      txt = "FABRICA ALGO EN LA FORJA",         pts = 10,  meta = 1},
    {id = "forja_10",      nombre = "HERRERO DE LA LIGA", txt = "FABRICA 10 COSAS EN LA FORJA",     pts = 25,  meta = 10},
    {id = "armadura_ds",   nombre = "ARMADURA DEL FIN",   txt = "FABRICA LA ARMADURA DOOMSITA",     pts = 50},
    {id = "cofre_ds",      nombre = "COFRE DEL FIN",      txt = "ABRE UN COFRE DOOMSITA",           pts = 25},
    {id = "muralla",       nombre = "LA GRAN MURALLA",    txt = "TEN 3 BARRICADAS PUESTAS A LA VEZ", pts = 25, secreto = true},
    {id = "intocable",     nombre = "INTOCABLE",          txt = "GANA UN NIVEL SIN UN GOLPE",       pts = 50,  secreto = true},
    {id = "cansado",       nombre = "NO SE RINDE",        txt = "PIERDE UNA PARTIDA",               pts = 10,  secreto = true},
    {id = "tesoro",        nombre = "MONTANA DE MONEDAS", txt = "TEN 1000 MONEDAS GUARDADAS",       pts = 25,  secreto = true},
}
-- cada robot que se apaga (y los jefes)
G.LGX.apagar = Ene.apagar
function Ene.apagar(e)
    local nuevo = not e.muerto
    G.LGX.apagar(e)
    if nuevo and G.LG and e.muerto then
        G.LG.sumar("robots", 1)
        if e.tipo == "escudo" then G.LG.ganar("escudo") end
        if e.T and e.T.jefe then G.LG.ganar("jefe_" .. e.tipo) end
    end
end
-- cada poder especial (Y)
G.LGX.especial = Jug.especial
function Jug.especial(h)
    if G.LG then G.LG.sumar("poderes", 1) end
    return G.LGX.especial(h)
end
-- las monedas que ganas (las que gastas en el taller no cuentan)
G.LGX.monedas = Partida.sumarMonedas
function Partida.sumarMonedas(n)
    if G.LG and n > 0 then G.LG.sumar("monedas", n) end
    return G.LGX.monedas(n)
end
-- un golpe: el nivel ya no es "intocable"
G.LGX.dano = Jug.dano
function Jug.dano(n, desdeX, forzar)
    local antes = G.P.vida
    G.LGX.dano(n, desdeX, forzar)
    if G.P.vida ~= antes then G.LGX.golpe = true end
end
G.LGX.empezar = Nivel.empezar
function Nivel.empezar(n)
    G.LGX.golpe = false
    return G.LGX.empezar(n)
end
G.LGX.terminar = Nivel.terminar
function Nivel.terminar()
    G.LGX.terminar()
    if G.LG then
        G.LG.ganar("nivel_1")
        if not G.LGX.golpe then G.LG.ganar("intocable") end
    end
end
-- cada medio segundo: lo que el juego ya guarda
function G.LGX.revisar()
    local LG = G.LG
    if not save then return end
    if G.estado == "juego" and G.P.heroe then G.LGX.usados[G.P.heroe] = true end
    local n = 0
    for k = 1, 4 do if G.LGX.usados[k] then n = n + 1 end end
    if n >= 4 then LG.ganar("equipo") end
    if (save.ganadas or 0) >= 1 then LG.ganar("ciudad") end
    LG.progreso("ganadas_3", save.ganadas or 0)
    if (G.vuelta or 1) >= 2 and G.estado ~= "titulo" then LG.ganar("vuelta_2") end
    local rec = math.max(save.record or 0, G.puntos or 0)
    LG.progreso("puntos_25000", rec)
    LG.progreso("puntos_150000", rec)
    local una, tope, todas = false, false, true
    for _, it in ipairs(TIENDA) do
        if it.base and it.id ~= "vidas" then
            local v = save[it.id] or 0
            if v > 0 then una = true end
            if v >= it.max then tope = true else todas = false end
        end
    end
    if una then LG.ganar("mejora_1") end
    if tope then LG.ganar("mejora_max") end
    if todas then LG.ganar("taller") end
    if G.estado == "perdio" then LG.ganar("cansado") end
    if (save.monedas or 0) >= 1000 then LG.ganar("tesoro") end
    if G.V4 then G.V4.revisarLogros(LG) end   -- (2.0) FORJA
end
-- el fondo de la pantalla de LOGROS: la ciudad del titulo con los platillos
function G.LGX.fondo()
    Dib.cielo(1)
    Dib.capas(1, tiempo * 18)
    for k = 1, 3 do
        local x = (tiempo * (16 + k * 7) + k * 140) % 420 - 50
        Dib.platillo(x, 52 + k * 16 + sin(tiempo * 2 + k) * 4, k == 2)
    end
    G.LGX.huecos = G.huecos
    G.huecos = {}
    Dib.suelo(1, tiempo * 40)
    G.huecos = G.LGX.huecos
end
G.LG = require("logros")
G.LG.iniciar({
    juego = "ligadeheroes", ancho = W, alto = H,
    lista = G.LGX.LISTA,
    fondo = G.LGX.fondo,
    actualizarFondo = function(dt) tiempo = tiempo + dt end,   -- los platillos siguen volando
    revisar = G.LGX.revisar,
    sonarMenu = function() sonar("menu") end,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.panel2, fondo = C.panel},
})
G.LG.enganchar()
-- (la opcion LOGROS esta en Titulo.abrir y en PAUSA_OPS)
-- (logros) fin
-- =====================================================================
-- (2.0) ACTUALIZACION 2.0 "DOOMSDAY: CHOQUE DE PLANETAS"  (ideas de Maximo)
--   * DOOMSDAY (por tiempo limitado, hasta el 28 de febrero de 2027): cada 5 a 9 minutos de juego
--     dos planetas CHOCAN en el cielo y llega el REY DEL FIN (mascara de metal y traje azul).
--     50 segundos de LLUVIA DE PEDAZOS DE PLANETA con robots mas fuertes y al final pelea contra el
--     REY DEL FIN con su barra de vida. Suelta DOOMSITA (lo nuevo que se guarda).
--   * LA FORJA (forja.lua): con DOOMSITA, MONEDAS y PIEZAS DE ROBOT fabricas armas, armaduras,
--     granadas, pilas, BARRICADAS y TORRETAS que pones en la calle (como en los juegos de bloques).
--     Esta en el TITULO, en la PAUSA y en el TALLER DE LA LIGA.
--   * COFRES de MADERA, HIERRO, ORO y DOOMSITA en la calle (se abren al tocarlos).
--   * NUEVO: el DRON DOOMSITA (enemigo), los cristales de DOOMSITA y las PIEZAS DE ROBOT.
--   Todo vive en G.V4 (asi no se gastan nombres locales).
-- =====================================================================
G.V4 = {
    EV = require("evento"),
    dd = {activo = false, fase = nil, t = 0},
    ddT = 0, ddProx = 300 + rnd(0, 240),          -- minutos de juego hasta el siguiente DOOMSDAY (5 a 9)
    cofres = {}, muros = {}, torres = {}, cache = {},
    COLS_DS = {{0.7, 0.2, 1}, {1, 0.15, 0.3}, {1, 0.7, 1}},
    PIEZA = {0.7, 0.74, 0.82},
    DS = {0.75, 0.3, 1},
}
-- la partida guardada: campos nuevos (las partidas viejas los toman en 0)
DEF.doomsita, DEF.doomsdays, DEF.reyesFin = 0, 0, 0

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
-- OPTIMIZADO: los corazones del HUD se hornean (antes eran 6 rectangulos por corazon en cada cuadro)
function G.V4.hornearHUD()
    local V4 = G.V4
    local base = Dib.corazon
    local c = lg.newCanvas(16, 6)
    c:setFilter("nearest", "nearest")
    lg.push("all"); lg.origin(); lg.setCanvas(c); lg.clear(0, 0, 0, 0)
    base(0, 0, true); base(8, 0, false)
    lg.setCanvas(); lg.pop()
    local lleno, vacio = lg.newQuad(0, 0, 7, 6, 16, 6), lg.newQuad(8, 0, 7, 6, 16, 6)
    function Dib.corazon(x, y, si)
        lg.setColor(1, 1, 1, 1)
        lg.draw(c, si and lleno or vacio, x, y)
    end
end
function G.V4.ponerCofre(tipo, x)
    local V4 = G.V4
    if #V4.cofres >= 5 then return end
    for _ = 1, 6 do   -- que no quede en un hueco
        if Nivel.lejosDeHueco(x + 7) then break end
        x = x + 24
    end
    V4.cofres[#V4.cofres + 1] = {x = x, y = SUELO - 11, w = 14, h = 11, tipo = tipo, abierto = false, t = 0}
end
function G.V4.abrirCofre(cf)
    local V4 = G.V4
    cf.abierto, cf.t = true, 0
    local cx, cy = cf.x + 7, cf.y + 2
    local mon, pz, ds = 0, 0, 0
    if cf.tipo == 1 then mon, pz = rnd(8, 14), rnd(1, 2)
    elseif cf.tipo == 2 then mon, pz = rnd(14, 22), rnd(2, 3)
    elseif cf.tipo == 3 then mon, pz = rnd(24, 34), rnd(3, 4); if rnd() < 0.3 then ds = 1 end
    else mon, pz, ds = rnd(10, 16), rnd(3, 5), rnd(4, 6) end
    for _ = 1, mon do Item.moneda(cx, cy - 4, 1) end   -- las monedas saltan del cofre
    V4.FJ.agregar("piezas", pz)
    if ds > 0 then save.doomsita = min(999, save.doomsita + ds) end
    guardar()
    if cf.tipo == 4 then
        Fx.chispas(cx, cy, V4.DS, 20, 90); Fx.chispas(cx, cy, C.rosa, 10, 70)
        Fx.texto("+" .. ds .. " DOOMSITA", cx - 24, cy - 22, C.rosa)
        if G.LG then G.LG.ganar("cofre_ds") end
        sonar("power")
    else
        Fx.chispas(cx, cy, C.amarillo, 12, 80)
        sonar("moneda")
    end
    Fx.texto("COFRE DE " .. V4.NOMBRE_COFRE[cf.tipo] .. "!", cx - 34, cy - 14, C.amarillo)
    Fx.texto("+" .. pz .. " PIEZAS" .. ((ds > 0 and cf.tipo ~= 4) and " +1 DOOMSITA" or ""), cx - 24, cy - 30, V4.PIEZA)
end
function G.V4.dibujarCofres()
    local V4 = G.V4
    local fx = G.camX
    for _, cf in ipairs(V4.cofres) do
        if cf.x + 20 > fx and cf.x - 20 < fx + W then
            local x, y, t = cf.x, cf.y, cf.tipo
            if not cf.abierto then
                if t == 4 then setc(0.8, 0.25, 1, 0.2 + 0.1 * sin(tiempo * 5)); lg.circle("fill", x + 7, y + 6, 12) end
                lg.setColor(1, 1, 1, 1)
                lg.draw(V4.imgCofre, V4.qCofre[t], x, y)
                if floor(tiempo * 2 + x) % 5 == 0 then lg.setColor(1, 1, 1, 0.85); rect(x + 1 + floor(tiempo * 12) % 12, y + 1, 1, 1) end
            else
                local p = min(1, cf.t)
                local a = (p > 0.7) and (1 - (p - 0.7) / 0.3) * 0.6 + 0.4 or 1
                if p < 1 then
                    lg.setBlendMode("add")
                    if t == 4 then setc(0.8, 0.25, 1, (1 - p) * 0.45) else setc(1, 0.85, 0.3, (1 - p) * 0.45) end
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

-- ---------------------------------------------------------------- BARRICADAS y TORRETAS (se ponen en la calle)
function G.V4.ponerMuro()
    local V4, P = G.V4, G.P
    local x = (P.dir > 0) and (P.x + P.w + 2) or (P.x - 16)
    if not P.suelo or P.sobrePlat or not Nivel.haySuelo(x, x + 14) or not Nivel.lejosDeHueco(x + 7) then
        sonar("error"); Fx.texto("AQUI NO SE PUEDE", P.x - 24, P.y - 12, C.gris); return
    end
    if #V4.muros >= 4 then sonar("error"); Fx.texto("MAXIMO 4 BARRICADAS", P.x - 30, P.y - 12, C.gris); return end
    local m = {x = x, y = SUELO - 18, w = 14, h = 18, hp = 8 + 2 * (G.vuelta - 1), golpeT = 0}
    m.plat = {x = x, y = SUELO - 18, w = 14, muro = true}
    G.plats[#G.plats + 1] = m.plat   -- te puedes subir encima
    V4.muros[#V4.muros + 1] = m
    V4.FJ.usar("barricada", 1)
    sonar("puno")
    Fx.chispas(x + 7, SUELO - 9, {0.6, 0.5, 0.4}, 8, 60)
    if #V4.muros >= 3 and G.LG then G.LG.ganar("muralla") end
end
function G.V4.quitarMuro(i)
    local V4 = G.V4
    local m = V4.muros[i]
    for k = #G.plats, 1, -1 do if G.plats[k] == m.plat then table.remove(G.plats, k) end end
    table.remove(V4.muros, i)
    Fx.chispas(m.x + 7, m.y + 9, {0.6, 0.5, 0.4}, 12, 90)
    sonar("boom2")
end
function G.V4.ponerTorre()
    local V4, P = G.V4, G.P
    if not P.suelo then sonar("error"); return end
    if #V4.torres >= 2 then sonar("error"); Fx.texto("MAXIMO 2 TORRETAS", P.x - 28, P.y - 12, C.gris); return end
    V4.torres[#V4.torres + 1] = {x = P.x, y = P.y + P.h - 14, w = 12, h = 14, t = 25, tiro = 0.5, dir = P.dir}
    V4.FJ.usar("torreta", 1)
    sonar("listo")
    Fx.chispas(P.x + 6, P.y + P.h - 6, C.cian, 8, 60)
end
function G.V4.pasoBloques(dt)
    local V4 = G.V4
    -- los robots no pasan las BARRICADAS: les pegan hasta romperlas
    for i = #V4.muros, 1, -1 do
        local m = V4.muros[i]
        m.golpeT = m.golpeT - dt
        for _, e in ipairs(G.ene) do
            if not e.muerto and not e.T.vuela and not e.T.jefe and e.x < m.x + m.w and e.x + e.w > m.x and e.y + e.h > m.y + 2 then
                if e.x + e.w / 2 < m.x + m.w / 2 then e.x = m.x - e.w else e.x = m.x + m.w end
                if m.golpeT <= 0 then
                    m.golpeT = 0.7
                    m.hp = m.hp - ((e.tipo == "rey") and 4 or 1)
                    Fx.chispas(m.x + 7, m.y + 6, {0.7, 0.6, 0.45}, 3, 40)
                    sonar("golpe")
                end
            end
        end
        -- los disparos de los robots se quedan en la barricada
        local L = G.ebalas
        for k = #L, 1, -1 do
            local b = L[k]
            if b.x > m.x and b.x < m.x + m.w and b.y > m.y and b.y < SUELO then
                L[k] = L[#L]; L[#L] = nil
                Fx.chispas(b.x, b.y, C.naranja, 3, 40)
                m.hp = m.hp - 0.5
            end
        end
        if m.hp <= 0 then V4.quitarMuro(i) end
    end
    -- las TORRETAS disparan solas al robot mas cercano
    for i = #V4.torres, 1, -1 do
        local t = V4.torres[i]
        t.t = t.t - dt
        t.tiro = t.tiro - dt
        if t.tiro <= 0 then
            local mejor, md = nil, 170
            local tx, ty = t.x + 6, t.y + 4
            for _, e in ipairs(G.ene) do
                if not e.muerto then
                    local d = abs(e.x + e.w / 2 - tx) + abs(e.y + e.h / 2 - ty) * 0.5
                    if d < md then mejor, md = e, d end
                end
            end
            if mejor then
                t.tiro = 0.65
                local dx, dy = mejor.x + mejor.w / 2 - tx, mejor.y + mejor.h / 2 - ty
                local d = max(1, sqrt(dx * dx + dy * dy))
                t.dir = dx > 0 and 1 or -1
                Bala.nueva("plasma", tx + t.dir * 6, ty, dx / d * 240, dy / d * 240, Jug.fuerza())
                sonar("plasma")
            else
                t.tiro = 0.3
            end
        end
        if t.t <= 0 then
            Fx.chispas(t.x + 6, t.y + 7, C.cian, 10, 70)
            table.remove(V4.torres, i)
        end
    end
end
function G.V4.dibujarBloques()
    local V4 = G.V4
    for _, m in ipairs(V4.muros) do
        local x, y = floor(m.x), floor(m.y)
        setc(0.36, 0.3, 0.26); rect(x, y, 14, 18)
        for f = 0, 2 do   -- ladrillos de piedra
            local o = (f % 2) * 4
            for c = -1, 2 do
                local bx = x + c * 7 + o
                local x1, x2 = max(x + 1, bx + 1), min(x + 13, bx + 6)
                if x2 > x1 then
                    setc(0.62, 0.55, 0.46); rect(x1, y + 1 + f * 6, x2 - x1, 5)
                    setc(0.75, 0.69, 0.58); rect(x1, y + 1 + f * 6, x2 - x1, 1)
                end
            end
        end
        if m.hp <= 4 then setc(0.15, 0.12, 0.1); rect(x + 4, y + 3, 1, 5); rect(x + 5, y + 7, 1, 4); rect(x + 9, y + 10, 1, 5) end
    end
    for _, t in ipairs(V4.torres) do
        if t.t > 3 or floor(tiempo * 10) % 2 == 0 then
            local x, y = floor(t.x), floor(t.y)
            setc(0.3, 0.32, 0.42); rect(x + 1, y + 8, 10, 6)
            setc(0.45, 0.48, 0.6); rect(x + 2, y + 2, 8, 7)
            color(C.cian); rect(x + 4, y + 4, 4, 2)
            setc(0.6, 0.62, 0.72); if t.dir > 0 then rect(x + 9, y + 4, 5, 2) else rect(x - 2, y + 4, 5, 2) end
            setc(0.2, 0.9, 1, 0.4 + 0.3 * sin(tiempo * 8)); rect(x + 5, y, 2, 2)
        end
    end
end

-- ---------------------------------------------------------------- EL DOOMSDAY
G.V4.FRASES = {
    entra = {"LOS PLANETAS VAN A CHOCAR!", "SOY EL REY DEL FIN!", "LA LIGA NO PODRA PARARME!"},
    habla = {"AGUANTARON LA LLUVIA?", "AHORA PELEEN CONMIGO!"},
    cae = {"NOOO! MI MASCARA!", "VOLVERE EN OTRO DOOMSDAY!"},
}
function G.V4.verCine(modo, titulo, dur, alFin)
    G.V4.cine = {modo = modo, titulo = titulo, frases = G.V4.FRASES[modo], t = 0, dur = dur, alFin = alFin}
    G.estado = "ddcine"
end
function G.V4.puedeDD()
    return G.V4.EV.activo() and G.estado == "juego" and not G.jefeActivo and not G.oleadaAct and not G.listoT
        and G.camX < G.arena - 260 and not G.V4.dd.activo
end
function G.V4.empezarDD()
    local V4 = G.V4
    local dd = V4.dd
    dd.activo, dd.fase, dd.t, dd.spawn, dd.met = true, "cine", 0, 1, 1.5
    V4.ddT, V4.ddProx = 0, 300 + rnd(0, 240)
    V4.EV.limpiarLluvia()
    sonar("alarma")
    V4.verCine("entra", "CHOQUE DE PLANETAS", 5.5, function()
        dd.fase, dd.t = "lluvia", 50
        dd.bloqueo = G.camX
        Fx.banner("DOOMSDAY!", "AGUANTA LA LLUVIA DE PLANETAS", 2.6)
        V4.ponerCofre(4, G.camX + W - 60)   -- un COFRE DOOMSITA para el que aguante
    end)
end
function G.V4.meteoro(x)
    EBala.nueva(x + rnd(-10, 10), -12, rnd(-25, 25), 60, 300, "bomba")
    local b = G.ebalas[#G.ebalas]
    if b and b.y < 0 then b.meteoro = true end
end
function G.V4.paso(dt)
    local V4 = G.V4
    local dd = V4.dd
    local F = V4.FJ
    -- el reloj del DOOMSDAY (solo cuenta jugando)
    if not dd.activo then
        V4.ddT = V4.ddT + dt
        if (V4.ddT >= V4.ddProx or V4.forzarDD) and V4.puedeDD() then V4.forzarDD = nil; V4.empezarDD(); return end
    end
    if dd.activo then
        if dd.bloqueo then G.bloqueo = dd.bloqueo end   -- la camara se queda quieta
        if dd.fase == "lluvia" then
            dd.t = dd.t - dt
            dd.spawn = dd.spawn - dt
            if dd.spawn <= 0 and #G.ene < 5 then
                dd.spawn = 1.1 + rnd() * 0.8
                local tipo = (rnd() < 0.25) and "drondoom" or G.niv.pool[rnd(1, #G.niv.pool)]
                local T = TIPOS[tipo]
                local lado = rnd() < 0.5 and 1 or -1
                local x = lado > 0 and (G.bloqueo + W + 6) or (G.bloqueo - 6 - T.w)
                Ene.nuevo(tipo, x, T.vuela and -20 or nil)
            end
            dd.met = dd.met - dt
            if dd.met <= 0 then dd.met = 0.9 + rnd() * 0.6; V4.meteoro(G.camX + rnd(20, W - 20)) end
            if dd.t <= 0 then
                dd.fase = "rey"
                G.ebalas = {}
                V4.verCine("habla", "REY DEL FIN", 3.4, function()
                    local x = G.camX + W - 70
                    if not Nivel.lejosDeHueco(x + 13) then x = G.camX + W / 2 end
                    V4.rey = Ene.nuevo("rey", x, -50)
                    Fx.banner("REY DEL FIN!", "APAGALE LA MASCARA", 2.2)
                    sonar("jefe")
                end)
            end
        elseif dd.fase == "rey" then
            local r = V4.rey
            if r and r.muerto and not r.vencido then   -- se cayo por un hueco: regresa desde arriba
                r.muerto, r.y, r.vy, r.x = false, -50, 0, G.camX + W / 2
                local esta = false
                for _, e in ipairs(G.ene) do if e == r then esta = true end end
                if not esta then G.ene[#G.ene + 1] = r end
            end
        end
        V4.EV.lluvia(dt, (dd.fase == "lluvia" or dd.fase == "rey") and 22 or 0)
    else
        V4.EV.lluvia(dt, 0)
    end
    -- COFRES: se abren al tocarlos
    local P = G.P
    for _, cf in ipairs(V4.cofres) do
        if cf.abierto then cf.t = cf.t + dt
        elseif solapa(P.x, P.y, P.w, P.h, cf.x, cf.y, cf.w, cf.h) then V4.abrirCofre(cf) end
    end
    V4.pasoBloques(dt)
    -- botones de la FORJA: X granada, ABAJO + X barricada, ARRIBA + X torreta
    if IN.pres.x and F then
        if IN.act.abajo then
            if F.cantidad("barricada") > 0 then V4.ponerMuro() else sonar("error"); Fx.texto("SIN BARRICADAS: VE A LA FORJA", P.x - 50, P.y - 12, C.gris) end
        elseif IN.act.arriba then
            if F.cantidad("torreta") > 0 then V4.ponerTorre() else sonar("error"); Fx.texto("SIN TORRETAS: VE A LA FORJA", P.x - 46, P.y - 12, C.gris) end
        elseif F.cantidad("granadas") > 0 then
            F.usar("granadas", 1)
            local b = Bala.nueva("cohete", P.x + P.w / 2 + P.dir * 6, P.y + 6, P.dir * 170, 70, 4 * Jug.fuerza())
            if b then b.granada = true end
            sonar("cohete")
        else
            sonar("error"); Fx.texto("SIN GRANADAS: VE A LA FORJA", P.x - 46, P.y - 12, C.gris)
        end
    end
end
function G.V4.reyVencido(e)
    local V4 = G.V4
    local dd = V4.dd
    e.vencido = true
    V4.rey = nil
    save.doomsdays = save.doomsdays + 1
    save.reyesFin = save.reyesFin + 1
    local n = 8 + 2 * G.vuelta
    save.doomsita = min(999, save.doomsita + n)
    V4.FJ.agregar("piezas", 6)
    guardar()
    if G.LG then G.LG.ganar("rey_fin") end
    G.ebalas = {}
    G.temblor = 0.8
    local cx = e.x + e.w / 2
    for _ = 1, 6 do Item.nuevo("doomsita", cx + rnd(-20, 20), e.y + 10) end
    V4.verCine("cae", "REY DEL FIN VENCIDO", 3.4, function()
        dd.activo, dd.fase, dd.bloqueo = false, nil, nil
        G.bloqueo = G.oleadaAct and max(G.camX, G.oleadaAct.x - W / 2) or nil
        G.P.inv = max(G.P.inv, 2)
        Fx.banner("SOBREVIVISTE!", "+" .. n .. " DOOMSITA  +6 PIEZAS", 2.8)
        sonar("gana")
        V4.ponerCofre(4, min(G.arena - 40, G.camX + W / 2 + 20))
    end)
end

-- el REY DEL FIN (enemigo nuevo): camina, salta y hace ondas, dispara en abanico y llama meteoros
TIPOS.rey = {vida = 110, vel = 32, w = 26, h = 40, puntos = 5000, monedas = 25}
TIPOS.drondoom = {vida = 4, vel = 55, w = 18, h = 10, puntos = 250, monedas = 4, vuela = true}
function IA.rey(e, dt, pcx, ecx)
    local V4 = G.V4
    if not e.ini then e.ini, e.saltoT, e.tiroT, e.metT = true, 3, 2, 5 end
    e.kx = 0
    local enojado = e.vida < e.vidaMax * 0.4
    e.dir = pcx > ecx and 1 or -1
    if e.suelo then
        if e.enSalto then
            e.enSalto = false
            Onda.nueva(ecx, 1); Onda.nueva(ecx, -1)
            G.temblor = max(G.temblor, 0.35)
            sonar("boom2")
        end
        local v = (abs(pcx - ecx) < 14) and 0 or e.dir * (enojado and 46 or 30)
        e.vx = adelanteHueco(e, v) and 0 or v
        e.saltoT = e.saltoT - dt
        if e.saltoT <= 0 then
            e.saltoT = enojado and 2.4 or 3.6
            if Nivel.haySuelo(pcx - 13, pcx + 13) then
                e.vy, e.vx, e.enSalto = -270, (pcx - ecx) * 0.9, true
                sonar("salto")
            end
        end
    end
    e.tiroT = e.tiroT - dt
    if e.tiroT <= 0 then
        e.tiroT = enojado and 1.5 or 2.3
        local P = G.P
        local a0 = math.atan2((P.y + 12) - (e.y + 12), pcx - ecx)
        for k = -2, 2 do EBala.nueva(ecx, e.y + 12, cos(a0 + k * 0.22) * 95, sin(a0 + k * 0.22) * 95, 0, "bola") end
        sonar("dispara")
    end
    e.metT = e.metT - dt
    if e.metT <= 0 then
        e.metT = enojado and 3.2 or 5
        for _ = 1, 3 do V4.meteoro(pcx + rnd(-70, 70)) end
    end
    tocaJugador(e, ecx)
end
function DIBE.rey(e)
    local V4 = G.V4
    local modo = (e.vida < e.vidaMax * 0.4) and "furia" or (e.enSalto and "risa" or "parado")
    V4.EV.dibujarVillano(0, -e.h + 4, 1, tiempo, modo, e.flash > 0)
end
-- DRON DOOMSITA: como el dron, pero morado y dispara 3 bolas
function IA.drondoom(e, dt, pcx, ecx)
    if not e.baseY then e.baseY = 56 + rnd(0, 40); e.lado = rnd() < 0.5 and -1 or 1; e.t = 1.2 + rnd() end
    local tx = max(G.camX + 10, min(G.camX + W - 28, pcx + e.lado * 80 - e.w / 2))
    e.vx = max(-e.T.vel, min(e.T.vel, (tx - e.x) * 1.5))
    e.y = e.y + (e.baseY + sin(e.fase * 2.4) * 9 - e.y) * min(1, dt * 3)
    e.dir = pcx > ecx and 1 or -1
    if e.t <= 0 then
        e.t = 2.6
        local P = G.P
        local a0 = math.atan2((P.y + 12) - (e.y + e.h), pcx - ecx)
        for k = -1, 1 do EBala.nueva(ecx, e.y + e.h, cos(a0 + k * 0.3) * 80, sin(a0 + k * 0.3) * 80, 0, "bola") end
        sonar("dispara")
    end
end
function DIBE.drondoom(e)
    setc(0.8, 0.3, 1, 0.55); lg.ellipse("fill", 0, -7, 5, 4)
    setc(1, 0.25, 0.4); rect(-1, -8, 3, 2)
    setc(0.38, 0.18, 0.5); lg.ellipse("fill", 0, -4, 9, 3)
    setc(0.7, 0.3, 1); rect(-9, -4, 18, 1)
    local b = floor(tiempo * 10) % 3
    for k = 0, 2 do
        if k == b then setc(1, 0.6, 1) else setc(0.4, 0.15, 0.4) end
        rect(-6 + k * 5, -2, 2, 1)
    end
end
NIVELES[3].pool[#NIVELES[3].pool + 1] = "drondoom"   -- (2.0) el DRON DOOMSITA sale en el METRO y en la NAVE
NIVELES[4].pool[#NIVELES[4].pool + 1] = "drondoom"

-- ---------------------------------------------------------------- enganches al juego
-- al empezar un nivel: cofres nuevos y nada del DOOMSDAY a medias
G.V4.empezarBase = Nivel.empezar
function Nivel.empezar(n)
    local V4 = G.V4
    V4.dd.activo, V4.dd.fase, V4.dd.bloqueo = false, nil, nil
    V4.rey, V4.cine = nil, nil
    V4.cofres, V4.muros, V4.torres = {}, {}, {}
    V4.EV.limpiarLluvia()
    G.V4.empezarBase(n)
    -- 2 cofres por nivel (3 desde la vuelta 2), entre las oleadas
    local k = 0
    for i, o in ipairs(G.oleadas) do
        if i >= 2 and k < ((G.vuelta > 1) and 3 or 2) and (i % 2 == 0 or i == #G.oleadas) then
            k = k + 1
            local r = rnd()
            local tipo = (n >= 3) and ((r < 0.5) and 2 or 3) or ((r < 0.7) and 1 or 2)
            if V4.forzarCofres then tipo = k end
            V4.ponerCofre(tipo, o.x - 160)
        end
    end
    if V4.forzarCofres then V4.ponerCofre(3, 180); V4.ponerCofre(4, 220) end
end
-- cristales de DOOMSITA: se recogen al tocarlos (antes que los demas premios)
G.V4.itemUpdate = Item.update
function Item.update(dt)
    local P, L = G.P, G.items
    for i = #L, 1, -1 do
        local it = L[i]
        if it.tipo == "doomsita" and abs(P.x + P.w / 2 - it.x) < 12 and abs(P.y + 12 - it.y) < 18 then
            L[i] = L[#L]; L[#L] = nil
            save.doomsita = min(999, save.doomsita + 1)
            sonar("ting")
            Fx.texto("+1 DOOMSITA", it.x - 20, it.y - 12, C.rosa)
        end
    end
    G.V4.itemUpdate(dt)
end
-- cada cuadro jugando
G.V4.juegoBase = Juego.update
function Juego.update(dt)
    local P = G.P
    local F = G.V4.FJ
    -- PILAS DE PODER: si no te alcanza el poder, se usa una pila sola
    if IN.pres.y and F and G.en[P.heroe] < HEROES[P.heroe].costo and F.cantidad("pilas") > 0 then
        F.usar("pilas", 1)
        G.en[P.heroe] = 100
        Fx.texto("PILA DE PODER!", P.x - 20, P.y - 20, C.cian)
    end
    G.V4.juegoBase(dt)
    if G.estado == "juego" then G.V4.paso(dt) end
end
-- la escena de cine del DOOMSDAY (el juego se queda quieto)
G.V4.updateBase = love.update
function love.update(dt)
    G.V4.updateBase(dt)
    local c = G.V4.cine
    if G.estado == "ddcine" and c then
        c.t = c.t + min(dt, 1 / 20)
        if c.t > 2 and G.LG and c.modo == "entra" then G.LG.ganar("choque") end
        if c.t >= c.dur or (c.t > 2.2 and (IN.pres.a or IN.pres.start)) then
            G.estado, G.V4.cine = "juego", nil
            if c.alFin then c.alFin() end
        end
    elseif G.estado == "ddcine" then
        G.estado = "juego"
    end
end
-- el REY DEL FIN vencido (no es un jefe del nivel: no termina el nivel)
G.V4.apagarBase = Ene.apagar
function Ene.apagar(e)
    local V4 = G.V4
    local nuevo = not e.muerto
    V4.apagarBase(e)
    if not nuevo or not e.muerto then return end
    local cx, cy = e.x + e.w / 2, e.y + e.h / 2
    if e.tipo == "rey" then
        Fx.chispas(cx, cy, V4.DS, 40, 170); Fx.chispas(cx, cy, C.rojo, 20, 120)
        sonar("boom")
        V4.reyVencido(e)
        return
    end
    -- PIEZAS DE ROBOT (con el IMAN DOOMSITA salen mas)
    local F = V4.FJ
    local prob = (F and F.tiene("iman_ds")) and 0.3 or 0.12
    if e.T.jefe then
        F.agregar("piezas", 5); Fx.texto("+5 PIEZAS", cx - 16, cy - 22, V4.PIEZA)
    elseif rnd() < prob then
        F.agregar("piezas", 1); Fx.texto("+1 PIEZA", cx - 14, cy - 18, V4.PIEZA)
    end
    -- en el DOOMSDAY los robots sueltan cristales de DOOMSITA
    if V4.dd.activo and rnd() < 0.35 then Item.nuevo("doomsita", cx, cy) end
end
-- en el DOOMSDAY los robots son mas fuertes
G.V4.nuevoBase = Ene.nuevo
function Ene.nuevo(tipo, x, y)
    local e = G.V4.nuevoBase(tipo, x, y)
    if G.V4.dd.activo and tipo ~= "rey" and not e.T.jefe then
        e.vida, e.vidaMax, e.dd = e.vida * 1.6, e.vidaMax * 1.6, true
    end
    return e
end
-- FORJA: PUNO TALADRO de ROCO
G.V4.fuerzaBase = Jug.fuerza
function Jug.fuerza()
    local f = G.V4.fuerzaBase()
    local F = G.V4.FJ
    if F and F.tiene("taladro") and HEROES[G.P.heroe].id == "roco" then f = f * 1.5 end
    return f
end
-- FORJA: CANON DE PLASMA (VOLTO dispara doble) y ARCO DOOMSITA (flechas mas fuertes)
G.V4.atacarBase = Jug.atacar
function Jug.atacar(h)
    G.V4.atacarBase(h)
    local F = G.V4.FJ
    local P = G.P
    if h.id == "volto" and F.tiene("plasma2") then
        Bala.nueva("plasma", P.x + P.w / 2 + P.dir * 9, P.y + 4, P.dir * 230, -18, Jug.fuerza())
        Bala.nueva("plasma", P.x + P.w / 2 + P.dir * 9, P.y + 14, P.dir * 230, 18, Jug.fuerza())
    end
end
G.V4.balaBase = Bala.nueva
function Bala.nueva(tipo, x, y, vx, vy, dmg)
    local F = G.V4.FJ
    if tipo == "flecha" and F and F.tiene("arco_ds") then dmg = dmg * 1.6 end
    local b = G.V4.balaBase(tipo, x, y, vx, vy, dmg)
    if b and tipo == "flecha" and F and F.tiene("arco_ds") then b.ds = true end
    return b
end
-- FORJA: ARMADURA DE ROBOT (+2 corazones) y ARMADURA DOOMSITA (escudo al empezar y al revivir)
G.V4.resetBase = Jug.reset
function Jug.reset(x)
    G.V4.resetBase(x)
    G.V4.armadura(true)
end
function G.V4.armadura(empezar)
    local F, P = G.V4.FJ, G.P
    if not F then return end
    P.vidaMax = 5 + save.vida + (F.tiene("armadura") and 2 or 0)
    if empezar then P.vida = P.vidaMax end
    if F.tiene("armadura_ds") and empezar then P.escudo = max(P.escudo, 4) end
end
G.V4.danoBase = Jug.dano
function Jug.dano(n, desdeX, forzar)
    local P = G.P
    local vidas = P.vidas
    G.V4.danoBase(n, desdeX, forzar)
    if P.vidas < vidas and G.estado == "juego" and G.V4.FJ.tiene("armadura_ds") then P.escudo = max(P.escudo, 4) end
end
-- FORJA: BOTAS COHETE (doble salto para todos)
G.V4.jugBase = Jug.update
function Jug.update(dt)
    local P = G.P
    local F = G.V4.FJ
    local antes = P.vy
    G.V4.jugBase(dt)
    if P.suelo then P.doble = false
    elseif F and F.tiene("botas") and IN.pres.a and not IN.act.abajo and not P.doble and P.vy >= antes - 1 then
        P.doble = true
        P.vy = -HEROES[P.heroe].salto * 0.9
        sonar("salto")
        Fx.chispas(P.x + 7, P.y + P.h, C.naranja, 8, 60, 200)
    end
end
-- dibujos: COFRES, BARRICADAS y TORRETAS (detras de los robots), METEOROS y cristales
G.V4.platBase = Dib.plataformas
function Dib.plataformas(n)
    G.V4.platBase(n)
    G.V4.dibujarCofres()
    G.V4.dibujarBloques()
end
G.V4.balasBase = Dib.balas
function Dib.balas()
    G.V4.balasBase()
    for _, b in ipairs(G.ebalas) do
        if b.meteoro then   -- pedazo de planeta en llamas (y su sombra en el piso)
            setc(0, 0, 0, 0.3); lg.ellipse("fill", b.x, SUELO - 1, 6 - min(4, max(0, (SUELO - b.y) / 50)), 2)
            setc(1, 0.45, 0.1, 0.5); lg.circle("fill", b.x - b.vx * 0.03, b.y - 7, 4)
            setc(1, 0.6, 0.15); lg.circle("fill", b.x, b.y, 5)
            setc(0.35, 0.18, 0.12); lg.circle("fill", b.x, b.y, 3.5)
            setc(1, 0.9, 0.4); rect(b.x - 1, b.y - 2, 1, 1)
        end
    end
    for _, b in ipairs(G.balas) do
        if b.granada then setc(0.3, 0.9, 0.4); lg.circle("fill", b.x, b.y, 3); setc(1, 1, 1); rect(b.x - 1, b.y - 2, 1, 1)
        elseif b.ds then setc(0.8, 0.3, 1, 0.6); lg.circle("fill", b.x, b.y, 2.5) end
    end
end
G.V4.itemBase = Dib.item
function Dib.item(it)
    if it.tipo ~= "doomsita" then return G.V4.itemBase(it) end
    local x, y = floor(it.x), floor(it.y - 4 + sin(tiempo * 5) * 1.5)
    if it.t < 2 and floor(tiempo * 10) % 2 == 0 then return end
    setc(0.8, 0.3, 1, 0.3); lg.circle("fill", x, y, 6)
    setc(0.55, 0.15, 0.85); lg.polygon("fill", x, y - 6, x + 4, y, x, y + 5, x - 4, y)
    setc(0.9, 0.6, 1); lg.polygon("fill", x, y - 6, x + 2, y - 1, x, y + 2, x - 1, y - 1)
end
-- los robots del DOOMSDAY brillan en rojo
G.V4.eneBase = Dib.enemigo
function Dib.enemigo(e)
    if e.dd then setc(1, 0.15, 0.35, 0.18 + 0.08 * sin(tiempo * 9)); lg.circle("fill", e.x + e.w / 2, e.y + e.h / 2, max(e.w, e.h) * 0.75) end
    G.V4.eneBase(e)
end
-- HUD: lluvia de pedazos de planeta, la cuenta del DOOMSDAY, la barra del REY y la escena de cine
G.V4.hudBase = Dib.hud
function Dib.hud()
    local V4 = G.V4
    local dd = V4.dd
    if G.estado ~= "ddcine" then
        lg.push(); lg.translate(0, 20); V4.EV.dibujarLluvia(W, H - 20); lg.pop()
    end
    V4.hudBase()
    local F = V4.FJ
    -- lo que traes de la FORJA (abajo a la izquierda)
    if F and G.estado ~= "ddcine" then
        local x = 4
        local K = V4.cache
        local g, b, t = F.cantidad("granadas"), F.cantidad("barricada"), F.cantidad("torreta")
        if g + b + t > 0 then
            if K.g ~= g or K.b ~= b or K.t ~= t then
                K.g, K.b, K.t = g, b, t
                K.txt = "X:GRANADA " .. g .. "  ABAJO+X:MURO " .. b .. "  ARRIBA+X:TORRE " .. t
            end
            color(C.negro, 0.55); rect(0, H - 11, textoAncho(K.txt) + 8, 11)
            texto(K.txt, x, H - 8, 1, V4.PIEZA)
        end
    end
    if dd.activo and dd.fase == "lluvia" and G.estado == "juego" then
        local s = math.ceil(dd.t)
        if V4.cache.ddS ~= s then V4.cache.ddS = s; V4.cache.ddTxt = "DOOMSDAY: AGUANTA " .. s end
        color(C.negro, 0.55); rect(W / 2 - 50, 22, 100, 11)
        textoCentro(V4.cache.ddTxt, 25, 1, (floor(tiempo * 3) % 2 == 0) and C.rojo or C.amarillo)
    end
    local r = V4.rey
    if r and not r.muerto and G.estado == "juego" then
        panel(60, 22, 200, 14, C.morado)
        textoCentro("REY DEL FIN", 24, 1, C.rosa)
        setc(0.2, 0.05, 0.25); rect(63, 31, 194, 3)
        color(C.morado); rect(63, 31, floor(194 * max(0, r.vida) / r.vidaMax), 3)
    end
    if G.estado == "ddcine" and V4.cine then V4.dibujarCine(V4.cine) end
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
G.V4.NOVEDAD = {"NUEVO 2.0: DOOMSDAY CON EL REY DEL FIN!", "FORJA, COFRES, BARRICADAS Y TORRETAS!"}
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
        col = (fase == 1) and C.naranja or V4.PIEZA
    end
    local w = textoAncho(s)
    color(C.negro, 0.65); rect(floor((W - w) / 2) - 4, y - 2, w + 8, 9)
    textoCentro(s, y, 1, col)
end
-- TITULO: la opcion FORJA y el aviso del evento
G.V4.tituloAbrir = Titulo.abrir
function Titulo.abrir()
    G.V4.tituloAbrir()
    for i, op in ipairs(Titulo.ops) do
        if op == "LOGROS" then table.insert(Titulo.ops, i, "FORJA"); break end
    end
    G.V4.dd.activo, G.V4.cine, G.V4.rey = false, nil, nil
end
G.V4.tituloUpdate = Titulo.update
function Titulo.update(dt)
    if (IN.pres.a or IN.pres.start) and Titulo.ops[G.tsel] == "FORJA" then
        sonar("menu"); G.V4.FJ.pantalla(); return
    end
    G.V4.tituloUpdate(dt)
end
G.V4.tituloDib = Titulo.dibujar
function Titulo.dibujar()
    G.V4.tituloDib()
    G.V4.dibujarAviso(195)
end
-- TALLER DE LA LIGA: la entrada a la FORJA
table.insert(TIENDA, #TIENDA, {id = "forja", nombre = "LA FORJA >", desc = "FABRICA ARMAS, ARMADURAS Y BLOQUES"})
G.V4.tiendaUpdate = Tienda.update
function Tienda.update(dt)
    if IN.pres.a and TIENDA[G.tsel2].id == "forja" then sonar("menu"); G.V4.FJ.pantalla(); return end
    G.V4.tiendaUpdate(dt)
end

-- ---------------------------------------------------------------- LOGROS de la 2.0 (los revisa G.LGX.revisar)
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
    local function torni(x, y) setc(0.72, 0.78, 0.88); rect(x, y + 1, 4, 2); rect(x + 1, y, 2, 4) end
    I.taladro = function(x, y)
        setc(0.62, 0.5, 0.38); rect(x + 1, y + 5, 6, 7)
        setc(0.75, 0.75, 0.82); lg.polygon("fill", x + 7, y + 4, x + 7, y + 13, x + 15, y + 8)
        setc(0.45, 0.45, 0.55); rect(x + 8, y + 6, 1, 5); rect(x + 11, y + 7, 1, 3)
    end
    I.plasma2 = function(x, y)
        setc(0.35, 0.6, 1); rect(x + 1, y + 6, 9, 5)
        setc(0.4, 0.9, 1, 0.6); rect(x + 10, y + 3, 5, 3); rect(x + 10, y + 11, 5, 3)
        setc(1, 1, 1); rect(x + 11, y + 4, 3, 1); rect(x + 11, y + 12, 3, 1)
    end
    I.arco_ds = function(x, y)
        setc(0.8, 0.3, 1, 0.3); lg.circle("fill", x + 8, y + 8, 8)
        setc(0.55, 0.15, 0.85); lg.setLineWidth(2); lg.arc("line", "open", x + 5, y + 8, 7, -1.2, 1.2); lg.setLineWidth(1)
        setc(1, 0.45, 0.8); lg.line(x + 5, y + 2, x + 5, y + 14); lg.line(x + 3, y + 8, x + 15, y + 8)
    end
    local function peto(x, y, r, g, b)
        setc(r * 0.6, g * 0.6, b * 0.6); rect(x + 1, y + 2, 4, 4); rect(x + 11, y + 2, 4, 4)
        setc(r, g, b); lg.polygon("fill", x + 3, y + 2, x + 13, y + 2, x + 13, y + 11, x + 8, y + 15, x + 3, y + 11)
        setc(1, 1, 1, 0.45); rect(x + 4, y + 3, 2, 6)
    end
    I.armadura = function(x, y) peto(x, y, 0.72, 0.78, 0.88); color(C.cian); rect(x + 7, y + 5, 2, 6) end
    I.armadura_ds = function(x, y) peto(x, y, 0.55, 0.15, 0.8); color(C.rojo); rect(x + 7, y + 5, 2, 6) end
    I.botas = function(x, y)
        setc(0.35, 0.6, 1); rect(x + 2, y + 3, 4, 8); rect(x + 9, y + 3, 4, 8); rect(x + 2, y + 9, 6, 3); rect(x + 9, y + 9, 6, 3)
        color(C.naranja); rect(x + 3, y + 13, 3, 2); rect(x + 10, y + 13, 3, 2)
        color(C.amarillo); rect(x + 4, y + 15, 1, 1); rect(x + 11, y + 15, 1, 1)
    end
    I.granadas = function(x, y)
        for k = 0, 1 do
            setc(0.25, 0.75, 0.35); lg.circle("fill", x + 5 + k * 6, y + 10 - k * 3, 4)
            setc(0.6, 0.6, 0.65); rect(x + 4 + k * 6, y + 4 - k * 3, 3, 2)
        end
    end
    I.pilas = function(x, y)
        setc(0.2, 0.3, 0.5); rect(x + 3, y + 2, 10, 13)
        color(C.cian); rect(x + 5, y + 4, 6, 9)
        setc(0.6, 0.6, 0.65); rect(x + 6, y, 4, 2)
        color(C.amarillo); rect(x + 7, y + 5, 2, 3); rect(x + 6, y + 8, 3, 2); rect(x + 6, y + 10, 2, 2)
    end
    I.barricada = function(x, y)
        setc(0.36, 0.3, 0.26); rect(x + 1, y + 2, 14, 13)
        setc(0.62, 0.55, 0.46); rect(x + 2, y + 3, 5, 3); rect(x + 8, y + 3, 6, 3); rect(x + 2, y + 7, 3, 3); rect(x + 6, y + 7, 6, 3)
        rect(x + 2, y + 11, 6, 3); rect(x + 9, y + 11, 5, 3)
    end
    I.torreta = function(x, y)
        setc(0.3, 0.32, 0.42); rect(x + 3, y + 9, 10, 6)
        setc(0.45, 0.48, 0.6); rect(x + 4, y + 3, 8, 7)
        color(C.cian); rect(x + 6, y + 5, 4, 2)
        setc(0.6, 0.62, 0.72); rect(x + 11, y + 5, 5, 2)
    end
    I.iman_ds = function(x, y)
        setc(0.75, 0.25, 0.9); lg.setLineWidth(3); lg.arc("line", "open", x + 8, y + 7, 5, 0, math.pi); lg.setLineWidth(1)
        setc(0.85, 0.85, 0.9); rect(x + 2, y + 3, 3, 4); rect(x + 11, y + 3, 3, 4)
        torni(x + 6, y + 1)
    end
end
G.V4.RECETAS = {
    {id = "taladro", nombre = "PUNO TALADRO", cat = "ARMAS", txt = "ROCO PEGA 50% MAS FUERTE",
     costo = {monedas = 120, piezas = 6}},
    {id = "plasma2", nombre = "CANON DE PLASMA", cat = "ARMAS", txt = "VOLTO DISPARA 3 PLASMAS",
     costo = {monedas = 160, piezas = 8}},
    {id = "arco_ds", nombre = "ARCO DOOMSITA", cat = "ARMAS", txt = "LAS FLECHAS DE LIRA PEGAN MAS",
     costo = {doomsita = 25, piezas = 8}},
    {id = "armadura", nombre = "ARMADURA DE ROBOT", cat = "ARMADURAS", txt = "+2 CORAZONES PARA TODOS",
     costo = {monedas = 150, piezas = 8}},
    {id = "armadura_ds", nombre = "ARMADURA DOOMSITA", cat = "ARMADURAS", txt = "ESCUDO AL EMPEZAR Y AL REVIVIR",
     costo = {doomsita = 30, piezas = 10}, requiere = "armadura"},
    {id = "botas", nombre = "BOTAS COHETE", cat = "ARMADURAS", txt = "DOBLE SALTO PARA TODOS",
     costo = {monedas = 100, piezas = 5}},
    {id = "granadas", nombre = "GRANADAS DE PULSO", cat = "MUNICION", txt = "X: LANZA UNA QUE EXPLOTA",
     costo = {monedas = 40, piezas = 2}, cuantos = 3, max = 9},
    {id = "pilas", nombre = "PILAS DE PODER", cat = "MUNICION", txt = "Y SIN PODER: SE USA UNA SOLA",
     costo = {monedas = 60, piezas = 3}, cuantos = 2, max = 6},
    {id = "barricada", nombre = "BARRICADAS", cat = "BLOQUES", txt = "ABAJO+X: UN MURO QUE TAPA ROBOTS",
     costo = {monedas = 30, piezas = 2}, cuantos = 3, max = 9},
    {id = "torreta", nombre = "TORRETA DOOMSITA", cat = "BLOQUES", txt = "ARRIBA+X: DISPARA SOLA 25 SEG",
     costo = {doomsita = 15, piezas = 6}, cuantos = 1, max = 3},
    {id = "iman_ds", nombre = "IMAN DOOMSITA", cat = "OBJETOS", txt = "LOS ROBOTS SUELTAN MAS PIEZAS",
     costo = {doomsita = 10, piezas = 4}},
}
for _, r in ipairs(G.V4.RECETAS) do r.icono = G.V4.ICONO[r.id] end
G.V4.FJ = require("forja")
G.V4.FJ.iniciar({
    juego = "ligadeheroes", ancho = W, alto = H,
    materiales = {
        {id = "doomsita", nombre = "DOOMSITA", corto = "DOOMSITA", col = {0.75, 0.3, 1},
         tener = function() return save and save.doomsita or 0 end,
         gastar = function(n) save.doomsita = max(0, save.doomsita - n); guardar() end},
        {id = "piezas", nombre = "PIEZAS DE ROBOT", corto = "PIEZAS", col = G.V4.PIEZA},   -- las guarda la FORJA
        {id = "monedas", nombre = "MONEDAS", corto = "MONEDAS", col = C.amarillo,
         tener = function() return save and save.monedas or 0 end,
         gastar = function(n) Partida.sumarMonedas(-n); guardar() end},
    },
    recetas = G.V4.RECETAS,
    sonarMenu = function() sonar("menu") end,
    alFabricar = function(id)
        if G.estado ~= "titulo" then G.V4.armadura(false) end   -- la ARMADURA se nota de una vez
        Tienda.refrescar()
        guardar()
    end,
    colores = {amarillo = C.amarillo, panel = C.panel2, oscuro = C.oscuro, fondo = C.panel},
})
G.V4.FJ.enganchar()
G.V4.cargaBase = love.load
function love.load()
    G.V4.cargaBase()
    G.V4.hornearCofres()
    G.V4.hornearHUD()
end
-- (2.0) fin

require("menurapido").poner({nombre = "LIGA DE HEROES", guardar = function() guardar() end})
