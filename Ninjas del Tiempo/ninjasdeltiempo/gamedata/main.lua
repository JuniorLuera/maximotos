-- =====================================================================
-- NINJAS DEL TIEMPO  -  juego original para MaximotOS (LOVE 11.5)
-- (idea de Maximo y su papa) cuatro AJOLOTES NINJA de colores viajan en el
-- tiempo por un PORTAL para detener al DOCTOR TIC TAC, un robot reloj que
-- manda a sus robots a desordenar la historia.
--   FRESITA  (rosa)      ESPADA DE MADERA      poder Y: GIRO REMOLINO
--   CHAPUZON (azul)      BASTON LARGO          poder Y: OLA GIGANTE
--   MANGO    (amarillo)  ESTRELLAS DE GOMA     poder Y: LLUVIA DE ESTRELLAS
--   UVITA    (morado)    NUNCHAKUS DE MADERA   poder Y: TORBELLINO
--   (pedido de Maximo) los nunchakus son de MADERA.
-- Eras: DINOSAURIOS, CASTILLOS, VIEJO OESTE y EL FUTURO, cada una con su jefe.
-- Los robots no se rompen: se APAGAN y se van en chispas.
-- Consola: cruceta mueve, A salta, B ataca, X se desliza, Y poder especial,
--          L1/R1 cambian de ajolote, START pausa, SELECT menu rapido, SELECT+START salir
-- PC:      flechas/WASD, Z = A, X = B, C = X, V = Y, Q/E = L1/R1,
--          Enter = START, Esc = atras, F1 = menu rapido, F11 pantalla completa
-- Todo (dibujos, musica y sonidos) sale de este codigo: nada copiado.
--   * (2.0) DOOMSDAY CON CHOQUE DE PLANETAS, EL FIN DEL TIEMPO Y EL REY DEL FIN (hasta el 28 de febrero de 2027),
--     LA FORJA, COFRES, NINJA DE METAL, AJOLOTITO, BLOQUES (ABAJO+X), BOMBAS (ABAJO+B), RELOJ (ABAJO+Y) y TORRETAS (ARRIBA+X)
--     (OPTIMIZADO: color({r, g, b}) (antes) hacia una tablita en cada cuadro; ahora es lg.setColor(r, g, b))
--   * (logros) LOGROS: GANA PUNTOS MAXIMOT (PM). 28 logros con cartel, sonido y su pantalla (TITULO y PAUSA).
--   * (texturas) TEXTURAS NUEVAS: el piso con piedritas, grietas y grano (8 dibujos que se alternan),
--     tablas con veta de madera, fondos con grano y los ajolotes con luz, sombra y manchitas.
-- =====================================================================
local W, H = 320, 240
local canvas
local escala, offX, offY = 2, 0, 0
local tiempo = 0
local floor, min, max, sin, cos, abs, sqrt, pi = math.floor, math.min, math.max, math.sin, math.cos, math.abs, math.sqrt, math.pi
local lg = love.graphics
local rnd = love.math.random
local G = {}          -- (solo para las pruebas en la PC)
local Z = {}          -- los dibujos y las funciones de cada pantalla (asi no pasamos el tope de 200 nombres de Lua)
-- local VERSION = "V1.0"   (antes)
local VERSION = "V2.0"   -- (2.0)

local C = {
    negro = {0, 0, 0}, blanco = {1, 1, 1}, gris = {0.6, 0.6, 0.68}, oscuro = {0.1, 0.08, 0.16},
    panel = {0.12, 0.09, 0.2}, panel2 = {0.3, 0.22, 0.45}, fondo = {0.06, 0.04, 0.1},
    rojo = {1, 0.32, 0.32}, naranja = {1, 0.62, 0.2}, amarillo = {1, 0.88, 0.3}, verde = {0.4, 0.9, 0.4},
    azul = {0.35, 0.6, 1}, azulC = {0.55, 0.85, 1}, cian = {0.45, 0.95, 1}, morado = {0.72, 0.5, 1},
    rosa = {1, 0.55, 0.75}, rosaC = {1, 0.45, 0.55}, crema = {1, 0.95, 0.82},
    cafe = {0.62, 0.4, 0.2}, cafeC = {0.82, 0.6, 0.35}, cafeO = {0.38, 0.22, 0.1},
    oro = {1, 0.82, 0.2}, oroO = {0.75, 0.5, 0.08}, corcho = {0.85, 0.65, 0.4},
}
-- los 4 colores del equipo (se usan en el logo)
local ARCOIRIS = {{1, 0.55, 0.75}, {0.45, 0.75, 1}, {1, 0.85, 0.3}, {0.75, 0.52, 1}}
local function color(c, a) lg.setColor(c[1], c[2], c[3], a or 1) end
local function rect(x, y, w, h) lg.rectangle("fill", x, y, w, h) end
local function overlap(ax, ay, aw, ah, bx, by, bw, bh)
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
local ANCHOS = {}
local function textoAncho(s, t)
    s = tostring(s)
    local w = ANCHOS[s]
    if not w then
        w = 0
        for i = 1, #s do w = w + #glifo(s:sub(i, i))[1] + 1 end
        w = max(0, w - 1)
        ANCHOS[s] = w
    end
    return w * (t or 1)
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
local function textoSombraCentro(s, y, t, col) textoSombra(s, floor((W - textoAncho(s, t)) / 2), y, t, col) end
-- letras de colores que se mueven (los 4 colores del equipo)
local function textoEquipo(s, y, t, ondula, cx)
    local x = floor((cx or W / 2) - textoAncho(s, t) / 2)
    for i = 1, #s do
        local dy = ondula and floor(sin(tiempo * 3 + i * 0.7) * 2) or 0
        local ch = s:sub(i, i)
        texto(ch, x + t, y + dy + t, t, C.negro, 0.6)
        texto(ch, x, y + dy, t, ARCOIRIS[(i - 1) % 4 + 1])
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
-- numeros a texto sin hacer basura en cada cuadro
local NUMS = {}
local function num(n)
    n = floor(n)
    local s = NUMS[n]
    if not s then s = tostring(n); NUMS[n] = s end
    return s
end

-- texto + numero, guardado para no armarlo en cada cuadro
local CAT = {}
local function txtNum(pre, n)
    n = floor(n)
    local t = CAT[pre]
    if not t then t = {}; CAT[pre] = t end
    local s = t[n]
    if not s then s = pre .. n; t[n] = s end
    return s
end

local function panel(x, y, w, h, borde, fondo, a)
    color(fondo or C.panel, a or 0.94)
    rect(x + 1, y + 1, w - 2, h - 2)
    color(borde or C.oscuro)
    rect(x + 1, y, w - 2, 1); rect(x + 1, y + h - 1, w - 2, 1)
    rect(x, y + 1, 1, h - 2); rect(x + w - 1, y + 1, 1, h - 2)
end

local COL_BOTON = {A = C.verde, B = C.rojo, X = C.azul, Y = C.amarillo, START = C.amarillo}
local function botones(lista, y)
    local ancho = 0
    for k, b in ipairs(lista) do
        ancho = ancho + textoAncho(b[1]) + 4 + 3 + textoAncho(b[2]) + ((k > 1) and 9 or 0)
    end
    local x = floor((W - ancho) / 2)
    for k, b in ipairs(lista) do
        if k > 1 then x = x + 9 end
        local wb = textoAncho(b[1]) + 4
        local cb = COL_BOTON[b[1]] or C.gris
        lg.setColor(cb[1] * 0.45, cb[2] * 0.45, cb[3] * 0.45); rect(x, y, wb, 8)
        color(cb); rect(x, y - 1, wb, 8)
        texto(b[1], x + 2, y + 1, 1, C.fondo)
        x = x + wb + 3
        texto(b[2], x, y + 1, 1, C.blanco)
        x = x + textoAncho(b[2])
    end
end
local BOT_TITULO = {{"A", "ELEGIR"}}
local BOT_HEROES = {{"<>", "VER"}, {"A", "PROBAR"}, {"B", "ATRAS"}}
-- local BOT_PORTAL = {{"A", "VIAJAR"}, {"X", "TIENDA"}, {"B", "TITULO"}}   (antes)
-- local BOT_TIENDA = {{"A", "COMPRAR"}, {"B", "SALIR"}}   (antes)
local BOT_PORTAL = {{"A", "VIAJAR"}, {"X", "TIENDA"}, {"Y", "FORJA"}, {"B", "TITULO"}}   -- (2.0)
local BOT_TIENDA = {{"A", "COMPRAR"}, {"X", "FORJA"}, {"B", "SALIR"}}   -- (2.0)
local BOT_SEGUIR = {{"A", "SEGUIR"}}
local BOT_PERDIDO = {{"A", "OTRA VEZ"}, {"B", "PORTAL"}}
local BOT_PAUSA = {{"A", "ELEGIR"}, {"START", "SEGUIR"}}

-- =====================================================================
-- DATOS GUARDADOS
-- =====================================================================
local D
local DEF = {hay = false, nivel = 1, monedas = 0, corazones = 5, fuerza = 0, energia = 0, vidas = 3,
    record = 0, sonido = true, jefes = "0000", ganado = false, heroe = 1,
    doomsita = 0, doomsdays = 0, reyes = 0}   -- (2.0)
local function guardarDatos()
    if not D then return end
    local p = {"return {"}
    for k, v in pairs(D) do
        if type(v) == "string" then p[#p + 1] = k .. "=" .. string.format("%q", v) .. ","
        else p[#p + 1] = k .. "=" .. tostring(v) .. "," end
    end
    p[#p + 1] = "}"
    love.filesystem.write("partida.lua", table.concat(p, "\n"))
end
local function cargarDatos()
    local ok, t = pcall(function()
        if not love.filesystem.getInfo("partida.lua") then return nil end
        local f = love.filesystem.load("partida.lua")
        setfenv(f, {})
        return f()
    end)
    if not ok or type(t) ~= "table" then t = {} end
    D = {}
    -- si falta un dato (o esta mal) se usa el de siempre
    for k, v in pairs(DEF) do
        if type(t[k]) == type(v) then D[k] = t[k] else D[k] = v end
    end
    local function lim(k, a, b) D[k] = floor(max(a, min(b, D[k]))) end
    lim("nivel", 1, 4); lim("monedas", 0, 99999); lim("corazones", 5, 8); lim("fuerza", 0, 3)
    lim("energia", 0, 2); lim("vidas", 3, 5); lim("record", 0, 9999999); lim("heroe", 1, 4)
    lim("doomsita", 0, 999); lim("doomsdays", 0, 99999); lim("reyes", 0, 99999)   -- (2.0)
    if not D.jefes:match("^[01][01][01][01]$") then D.jefes = "0000" end
end
local function jefeVencido(i) return D.jefes:sub(i, i) == "1" end
local function erasVencidas()
    local n = 0
    for i = 1, 4 do if jefeVencido(i) then n = n + 1 end end
    return n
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
local function tri(f, t) local p = (f * t) % 1; return 4 * abs(p - 0.5) - 1 end
local function ruido() return rnd() * 2 - 1 end
function Son.cargar()
    local s = Son.sfx
    s.salto    = generar(0.12, function(t, p) return cuadrada(320 + p * 520, t) end, 0.08)
    s.swish    = generar(0.09, function(t, p) return ruido() * (1 - p) * 0.8 + tri(900 - p * 500, t) * 0.2 end, 0.12)
    s.golpe    = generar(0.1, function(t, p) return cuadrada(260 - p * 160, t) * 0.5 + ruido() * 0.5 end, 0.17)
    s.apaga    = generar(0.35, function(t, p) return cuadrada(700 - p * 600, t) * 0.6 + ruido() * 0.2 * (1 - p) end, 0.12)
    s.moneda   = generar(0.12, function(t) return cuadrada(t < 0.05 and 988 or 1319, t) end, 0.07)
    s.dano     = generar(0.28, function(t, p) return cuadrada(240 - p * 140, t) end, 0.17)
    s.especial = generar(0.5, function(t, p) return cuadrada(300 + p * 900, t) * 0.5 + tri(150 + p * 450, t) * 0.5 end, 0.13)
    s.cambio   = generar(0.14, function(t) return tri(500 + sin(t * 80) * 200, t) end, 0.16)
    s.menu     = generar(0.04, function(t) return cuadrada(700, t) end, 0.07)
    s.error    = generar(0.15, function(t) return cuadrada(130, t) end, 0.13)
    s.compra   = generar(0.35, function(t) local n = {659, 784, 988, 1319}; return cuadrada(n[min(4, floor(t / 0.08) + 1)], t) end, 0.1)
    s.vida     = generar(0.3, function(t) local n = {523, 784, 1047}; return tri(n[min(3, floor(t / 0.1) + 1)], t) end, 0.2)
    s.jefe     = generar(0.9, function(t) return cuadrada(80 + sin(t * 18) * 25, t) * 0.7 + ruido() * 0.3 end, 0.2)
    s.bloqueo  = generar(0.12, function(t) return cuadrada(1500, t) * 0.5 + cuadrada(2210, t) * 0.5 end, 0.06)
    s.laser    = generar(0.4, function(t) return cuadrada(1200 + sin(t * 90) * 300, t) * 0.6 + ruido() * 0.2 end, 0.07)
    s.portal   = generar(0.8, function(t, p) return tri(200 + p * 800 + sin(t * 40) * 60, t) end, 0.18)
    s.gana     = generar(1.4, function(t) local n = {523, 659, 784, 1047, 784, 1047, 1319}; return cuadrada(n[min(7, floor(t / 0.18) + 1)], t) end, 0.13)
    s.pierde   = generar(1.0, function(t) local n = {523, 440, 349, 262}; return tri(n[min(4, floor(t / 0.25) + 1)], t) end, 0.2)
    s.pum      = generar(0.5, function(t, p) return ruido() * (1 - p) + cuadrada(60, t) * 0.3 end, 0.2)
    -- musica: cancion ninja (original) en escala pentatonica, cuadrada + bajo triangular + tambores
    local sr, bpm = 22050, 140
    local paso = 60 / bpm / 2
    local mel = {69, 0, 72, 74, 76, 0, 74, 72, 69, 0, 67, 69, 72, 0, 0, 0,
                 76, 0, 79, 76, 74, 72, 74, 0, 72, 69, 67, 64, 69, 0, 0, 0}
    local baj = {45, 45, 48, 43, 45, 45, 40, 45}
    local function hz(m) return 440 * 2 ^ ((m - 69) / 12) end
    local melHz, bajHz = {}, {}
    for i = 1, #mel do melHz[i] = mel[i] > 0 and hz(mel[i]) or 0 end
    for i = 1, #baj do bajHz[i] = hz(baj[i]) end
    local n = floor(#mel * paso * sr)
    local sd = love.sound.newSoundData(n, sr, 16, 1)
    for i = 0, n - 1 do
        local t = i / sr
        local k = floor(t / paso)
        local tt = t - k * paso
        local v = 0
        local f = melHz[k % #mel + 1]
        if f > 0 then v = v + (((tt * f) % 1 < 0.5) and 1 or -1) * 0.13 * max(0, 1 - tt / (paso * 1.2)) end
        local fb = bajHz[floor(k / 4) % #baj + 1]
        v = v + (4 * abs((t * fb) % 1 - 0.5) - 1) * 0.22
        if k % 2 == 1 and tt < 0.025 then v = v + (rnd() * 2 - 1) * 0.07 end
        if k % 4 == 0 and tt < 0.08 then v = v + sin(2 * pi * (70 - tt * 300) * tt) * 0.35 * (1 - tt / 0.08) end
        sd:setSample(i, max(-1, min(1, v)))
    end
    Son.musica = love.audio.newSource(sd, "static")
    Son.musica:setLooping(true)
    Son.musica:setVolume(0.45)
end
local function sonar(id)
    if not D or not D.sonido then return end
    local s = Son.sfx[id]
    if s then s:stop(); s:play() end
end
local function musicaSegunAjuste()
    if not Son.musica then return end
    if D.sonido then if not Son.musica:isPlaying() then Son.musica:play() end
    else Son.musica:pause() end
end

-- =====================================================================
-- LOS HEROES Y LAS ERAS
-- =====================================================================
local HEROES = {
    {nombre = "FRESITA", col = {1, 0.6, 0.74}, osc = {0.86, 0.34, 0.5}, panza = {1, 0.82, 0.88}, branq = {0.92, 0.22, 0.42},
     cinta = {1, 1, 1}, capucha = false, tipo = "espada", vel = 96,
     arma = "ESPADA DE MADERA", poder = "GIRO REMOLINO", habil = "COMBO DE 3 GOLPES",
     cuento = "LA LIDER DEL EQUIPO. SIEMPRE TIENE UN PLAN Y UNA SONRISA. SU TERCER GOLPE PEGA DOBLE."},
    {nombre = "CHAPUZON", col = {0.48, 0.72, 1}, osc = {0.22, 0.42, 0.82}, panza = {0.78, 0.9, 1}, branq = {0.2, 0.32, 0.85},
     cinta = {0.22, 0.22, 0.34}, capucha = true, tipo = "baston", vel = 86,
     arma = "BASTON LARGO", poder = "OLA GIGANTE", habil = "PEGA LEJOS Y EMPUJA",
     cuento = "EL MAS TRANQUILO. LE ENCANTA NADAR Y DORMIR SIESTAS. SU BASTON LLEGA MUY LEJOS."},
    {nombre = "MANGO", col = {1, 0.86, 0.32}, osc = {0.86, 0.6, 0.1}, panza = {1, 0.95, 0.7}, branq = {1, 0.52, 0.14},
     cinta = {0.2, 0.82, 0.8}, capucha = false, tipo = "estrellas", vel = 100,
     arma = "ESTRELLAS DE GOMA", poder = "LLUVIA DE ESTRELLAS", habil = "DOBLE SALTO",
     cuento = "EL MAS CHISTOSO. SALTA DOS VECES. SI MANTIENES ARRIBA LANZA LAS ESTRELLAS HACIA ARRIBA."},
    {nombre = "UVITA", col = {0.74, 0.52, 1}, osc = {0.46, 0.28, 0.76}, panza = {0.9, 0.82, 1}, branq = {0.9, 0.34, 0.86},
     cinta = {0.55, 1, 0.35}, capucha = false, tipo = "nunchakus", vel = 114,
     arma = "NUNCHAKUS DE MADERA", poder = "TORBELLINO", habil = "LA MAS RAPIDA",
     cuento = "LA MAS VELOZ. SUS NUNCHAKUS DE MADERA GIRAN COMO UN VENTILADOR."},
}

local ERAS = {
    {nombre = "VALLE JURASICO", corto = "DINOSAURIOS", jefe = "REX-O-MATIC", sombrero = "pinchos",
     borde = {0.38, 0.78, 0.3}, borde2 = {0.62, 0.92, 0.42}, suelo = {0.5, 0.32, 0.2}, suelo2 = {0.38, 0.23, 0.14},
     plat = {0.62, 0.4, 0.22}, plat2 = {0.42, 0.26, 0.13},
     ene1 = {0.46, 0.64, 0.42}, ene2 = {0.28, 0.42, 0.3}, ojo = {1, 0.85, 0.2}, bala = {0.6, 0.5, 0.4}, pitch = 1},
    {nombre = "CASTILLO DE LAS TORRES", corto = "CASTILLOS", jefe = "SIR TORNILLO", sombrero = "casco",
     borde = {0.62, 0.62, 0.7}, borde2 = {0.82, 0.82, 0.88}, suelo = {0.4, 0.4, 0.48}, suelo2 = {0.26, 0.26, 0.33},
     plat = {0.56, 0.56, 0.64}, plat2 = {0.34, 0.34, 0.42},
     ene1 = {0.64, 0.62, 0.74}, ene2 = {0.4, 0.38, 0.5}, ojo = {0.4, 1, 1}, bala = {0.9, 0.35, 0.35}, pitch = 0.94},
    {nombre = "PUEBLO POLVORIENTO", corto = "VIEJO OESTE", jefe = "BIGOTES BRONCO", sombrero = "vaquero",
     borde = {0.95, 0.76, 0.46}, borde2 = {1, 0.9, 0.62}, suelo = {0.78, 0.5, 0.3}, suelo2 = {0.62, 0.38, 0.22},
     plat = {0.6, 0.38, 0.2}, plat2 = {0.42, 0.25, 0.12},
     ene1 = {0.76, 0.56, 0.36}, ene2 = {0.5, 0.33, 0.2}, ojo = {1, 0.95, 0.4}, bala = {0.9, 0.75, 0.5}, pitch = 1.06},
    {nombre = "CIUDAD NEON 3000", corto = "EL FUTURO", jefe = "DOCTOR TIC TAC", sombrero = "antena",
     borde = {0.3, 0.95, 1}, borde2 = {0.85, 1, 1}, suelo = {0.2, 0.2, 0.3}, suelo2 = {0.12, 0.12, 0.2},
     plat = {0.36, 0.36, 0.52}, plat2 = {1, 0.4, 0.8},
     ene1 = {0.56, 0.56, 0.72}, ene2 = {0.3, 0.3, 0.46}, ojo = {1, 0.3, 0.8}, bala = {1, 0.4, 0.85}, pitch = 1.12},
}

local TIENDA = {
    {id = "corazones", n = "CORAZON EXTRA", d = "UN CORAZON MAS DE VIDA", base = 5, precios = {25, 45, 70}},
    {id = "fuerza", n = "FUERZA NINJA", d = "TUS ARMAS PEGAN MAS FUERTE", base = 0, precios = {30, 60, 95}},
    {id = "energia", n = "ENERGIA RAPIDA", d = "EL PODER Y SE LLENA MAS RAPIDO", base = 0, precios = {30, 60}},
    {id = "vidas", n = "VIDA EXTRA", d = "EMPIEZAS CADA ERA CON MAS VIDAS", base = 3, precios = {40, 80}},
}

-- =====================================================================
-- CONTROLES (se leen en cada cuadro: el control y el teclado juntos)
-- =====================================================================
local IN = {act = {}, ant = {}, pres = {}, t = {}, ultimo = 0}
local TECLAS = {izq = {"left", "a"}, der = {"right", "d"}, arriba = {"up", "w"}, abajo = {"down", "s"},
    a = {"z", "space"}, b = {"x"}, x = {"c"}, y = {"v"}, l1 = {"q"}, r1 = {"e"}, start = {"return", "kpenter"},
    atras = {"escape", "backspace"}}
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
        if not d and BOTONES[id] then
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
-- para los menus: se repite si lo dejas apretado
function IN.rep(id)
    if IN.pres[id] then return true end
    local t = IN.t[id] or 0
    return t > 0.35 and floor((t - 0.35) / 0.09) ~= floor((t - 0.35 - love.timer.getDelta()) / 0.09)
end
local function atras() return IN.pres.b or IN.pres.atras end

-- =====================================================================
-- EFECTOS: particulas (con tope), letreros que flotan y avisos
-- =====================================================================
local PMAX = 140
local PART = {}
for i = 1, PMAX do PART[i] = {v = 0, v0 = 1, x = 0, y = 0, vx = 0, vy = 0, c = C.blanco, g = 0, t = 1} end
local pIdx = 0
local function particula(x, y, vx, vy, vida, c, g, t)
    pIdx = pIdx % PMAX + 1
    local p = PART[pIdx]
    p.x, p.y, p.vx, p.vy, p.v, p.v0, p.c, p.g, p.t = x, y, vx, vy, vida, vida, c, g or 0, t or 1
end
local function chispas(x, y, c, n, vel, g)
    for _ = 1, n do
        local a = rnd() * pi * 2
        local v = (vel or 60) * (0.4 + rnd() * 0.6)
        particula(x, y, cos(a) * v, sin(a) * v, 0.3 + rnd() * 0.4, c, g or 0, rnd() < 0.3 and 2 or 1)
    end
end
local function limpiarParticulas() for i = 1, PMAX do PART[i].v = 0 end end
function Z.actualizarParticulas(dt)
    for i = 1, PMAX do
        local p = PART[i]
        if p.v > 0 then
            p.v = p.v - dt
            p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt
            p.vy = p.vy + p.g * dt
        end
    end
end
function Z.dibParticulas(cx)
    for i = 1, PMAX do
        local p = PART[i]
        if p.v > 0 then
            color(p.c, min(1, p.v * 3))
            rect(floor(p.x - cx), floor(p.y), p.t, p.t)
        end
    end
end

local TXT = {}
for i = 1, 14 do TXT[i] = {v = 0, s = "", x = 0, y = 0, c = C.blanco} end
local tIdx = 0
local function flotante(s, x, y, c)
    tIdx = tIdx % #TXT + 1
    local t = TXT[tIdx]
    t.s, t.x, t.y, t.c, t.v = s, x, y, c or C.blanco, 0.8
end
function Z.dibFlotantes(cx, dt)
    for i = 1, #TXT do
        local t = TXT[i]
        if t.v > 0 then
            texto(t.s, floor(t.x - cx - textoAncho(t.s) / 2 + 1), floor(t.y + 1), 1, C.negro, min(1, t.v * 2) * 0.7)
            texto(t.s, floor(t.x - cx - textoAncho(t.s) / 2), floor(t.y), 1, t.c, min(1, t.v * 2))
        end
    end
end
function Z.actualizarFlotantes(dt)
    for i = 1, #TXT do
        local t = TXT[i]
        if t.v > 0 then t.v = t.v - dt; t.y = t.y - 22 * dt end
    end
end

local Fx = {aviso = nil, avisoT = 0, avisoC = C.blanco}
local function aviso(s, t, c) Fx.aviso, Fx.avisoT, Fx.avisoC = s, t or 2, c or C.blanco end
local PUMS = {"PUM!", "ZAS!", "PAF!", "TOING!"}

-- =====================================================================
-- DIBUJOS: ajolotes, armas, robots, jefes y cositas
-- =====================================================================
local FLASH = false   -- el jefe brilla blanco cuando le pegas
local function cj(c, a) if FLASH then lg.setColor(1, 1, 1, a or 1) else color(c, a) end end

function Z.dibEstrella(x, y, rot, c, a, s)
    s = s or 1
    lg.push(); lg.translate(floor(x), floor(y)); lg.rotate(rot or 0); lg.scale(s, s)
    color(c, a)
    rect(-1, -4, 3, 9); rect(-4, -1, 9, 3)
    rect(-3, -3, 2, 2); rect(2, -3, 2, 2); rect(-3, 2, 2, 2); rect(2, 2, 2, 2)
    lg.setColor(1, 1, 1, (a or 1) * 0.8); rect(0, 0, 1, 1)
    lg.pop()
end

function Z.dibCorazon(x, y, lleno)
    if lleno then color(C.rojo) else lg.setColor(0.25, 0.12, 0.2) end
    rect(x + 1, y, 2, 1); rect(x + 4, y, 2, 1); rect(x, y + 1, 7, 2); rect(x + 1, y + 3, 5, 1); rect(x + 2, y + 4, 3, 1); rect(x + 3, y + 5, 1, 1)
    if lleno then lg.setColor(1, 0.8, 0.8); rect(x + 1, y + 1, 1, 1) end
end

function Z.dibMoneda(x, y, t)
    local w = floor(abs(cos(t * 4)) * 3) + 1
    color(C.oroO); rect(x - w, y - 2, w * 2, 6)
    color(C.oro); rect(x - w, y - 3, w * 2, 5)
    if w > 1 then lg.setColor(1, 1, 0.8); rect(x - w + 1, y - 2, 1, 2) end
end

-- las armas (dentro del dibujo del ajolote: ya volteado y en su lugar)
function Z.dibArma(tipo, pose, at, combo, a, anim, bob)
    local hx, hy = 4, -8 + bob
    if tipo == "espada" then
        local ang = -0.9
        if pose == "ataca" then
            local p = at or 0
            if combo == 2 then ang = 1.3 - p * 2.6 else ang = -1.9 + p * 2.6 end
            if p > 0.15 and p < 0.8 then   -- el "zas" de la espada
                lg.setColor(1, 1, 1, 0.45 * a)
                for k = 0, 3 do
                    local aa = ang - (combo == 2 and -1 or 1) * k * 0.22
                    rect(hx + cos(aa) * 13 - 1, hy + sin(aa) * 13 - 1, 2, 2)
                end
            end
        elseif pose == "especial" then ang = anim * 25 end
        lg.push(); lg.translate(hx, hy); lg.rotate(ang)
        color(C.cafe, a); rect(0, -1, 14, 3)
        color(C.cafeC, a); rect(1, -1, 12, 1)
        color(C.cafeO, a); rect(-3, -1, 3, 3); rect(2, -3, 1, 7)
        lg.pop()
    elseif tipo == "baston" then
        local off, ang = 0, -1.1
        if pose == "ataca" then off = sin((at or 0) * pi) * 12; ang = 0
        elseif pose == "especial" then ang = anim * 20 end
        lg.push(); lg.translate(hx + off, hy); lg.rotate(ang)
        color(C.cafe, a); rect(-12, -1, 26, 2)
        color(C.cafeC, a); rect(-12, -1, 26, 1)
        color(C.cafeO, a); rect(-13, -1, 2, 2); rect(13, -1, 2, 2)
        lg.pop()
    elseif tipo == "estrellas" then
        local p = (pose == "ataca") and (at or 0) or 1
        if pose ~= "ataca" or p > 0.6 then Z.dibEstrella(hx + 2, hy - 1, anim * 6, C.cian, a, 0.7) end
        color(HEROES[3].col, a); rect(hx, hy - 1, 3, 3)   -- la manita
    elseif tipo == "nunchakus" then
        local ang = pi / 2 + sin(anim * 4) * 0.3
        if pose == "ataca" then ang = -pi / 2 + (at or 0) * pi * 4
        elseif pose == "especial" then ang = anim * 30 end
        color(C.cafe, a); rect(hx - 1, hy - 5, 2, 7)
        color(C.cafeC, a); rect(hx - 1, hy - 5, 1, 7)
        lg.push(); lg.translate(hx, hy - 5); lg.rotate(ang)
        color(C.gris, a); rect(0, 0, 1, 1); rect(2, 0, 1, 1)
        color(C.cafe, a); rect(3, -1, 7, 2)
        color(C.cafeC, a); rect(3, -1, 7, 1)
        lg.pop()
    end
end

-- un ajolote ninja: x, y son los pies (al centro). Mira a la derecha con dir = 1.
function Z.dibAjolote(k, x, y, dir, anim, pose, s, at, combo, alfa)
    local h = HEROES[k]
    s = s or 1
    local a = alfa or 1
    lg.push(); lg.translate(floor(x), floor(y)); lg.scale(dir * s, s)
    local bob = 0
    if pose == "quieto" then bob = (sin(anim * 5) > 0.3) and 1 or 0 end
    local pierna = (pose == "corre") and (floor(anim * 12) % 2) or 0
    -- cola de ajolote
    local ct = floor(sin(anim * 6) * 1.5 + 0.5)
    color(h.osc, a); rect(-10, -8 + ct, 3, 3); rect(-12, -11 + ct, 3, 4)
    color(h.col, a); rect(-8, -8, 4, 4)
    -- piernas
    color(h.osc, a)
    if pose == "salta" or pose == "especial" then rect(-4, -4, 3, 3); rect(2, -5, 3, 3)
    else rect(-4, -3 - pierna, 3, 3); rect(1, -3 - (1 - pierna), 3, 3) end
    -- cuerpo y panza
    color(h.col, a); rect(-5, -11 + bob, 10, 8)
    color(h.panza, a); rect(-1, -10 + bob, 5, 6)
    color(h.cinta, a); rect(-5, -6 + bob, 10, 1)          -- cinturon ninja
    -- cabeza grande y redondita
    local hy = -20 + bob
    color(h.col, a); rect(-6, hy, 13, 9); rect(-5, hy - 1, 11, 1); rect(-5, hy + 9, 11, 1)
    if G.TEX then G.TEX.ajolote(h, hy, bob, a) end   -- (texturas) luz, sombra y manchitas
    -- branquias de ajolote (3 de cada lado, se mueven)
    local bw = floor(sin(anim * 7) + 0.5)
    color(h.branq, a)
    rect(-9, hy - 2 + bw, 3, 2); rect(-10, hy + 2, 4, 2); rect(-9, hy + 6 - bw, 3, 2)
    rect(7, hy - 2 + bw, 3, 2); rect(7, hy + 2, 4, 2); rect(7, hy + 6 - bw, 3, 2)
    if h.capucha then
        -- capucha ninja (la cara queda libre)
        color(h.cinta, a); rect(-6, hy - 1, 13, 3); rect(-6, hy + 2, 3, 6); rect(-8, hy + 1, 2, 6)
        lg.setColor(1, 1, 1, 0.15 * a); rect(-4, hy - 1, 8, 1)
    else
        -- cinta en la frente con puntas que vuelan
        local ond = floor(sin(anim * 10) * 1.5 + 0.5)
        color(h.cinta, a); rect(-6, hy, 13, 2)
        rect(-9, hy, 3, 1); rect(-12, hy + ond, 3, 1); rect(-10, hy + 1, 2, 1); rect(-13, hy + 2 + ond, 3, 1)
    end
    -- ojos
    if pose == "golpeado" then
        color(C.negro, a); rect(1, hy + 4, 2, 1); rect(5, hy + 4, 2, 1)
    else
        color(C.negro, a); rect(1, hy + 3, 2, 3); rect(5, hy + 3, 2, 3)
        color(C.blanco, a); rect(1, hy + 3, 1, 1); rect(5, hy + 3, 1, 1)
    end
    -- sonrisa y cachetes
    color(h.osc, a); rect(3, hy + 7, 3, 1)
    color(C.rosaC, 0.5 * a); rect(0, hy + 6, 1, 1); rect(7, hy + 6, 1, 1)
    Z.dibArma(h.tipo, pose, at, combo, a, anim, bob)
    lg.pop()
end

-- solo la cabecita (para el marcador)
function Z.dibCabeza(k, x, y)
    local h = HEROES[k]
    color(h.branq); rect(x, y + 1, 2, 2); rect(x, y + 5, 2, 2); rect(x + 11, y + 1, 2, 2); rect(x + 11, y + 5, 2, 2)
    color(h.col); rect(x + 2, y, 9, 8)
    if h.capucha then color(h.cinta); rect(x + 2, y, 9, 2) else color(h.cinta); rect(x + 2, y + 1, 9, 1) end
    color(C.negro); rect(x + 4, y + 3, 1, 2); rect(x + 8, y + 3, 1, 2)
    color(h.osc); rect(x + 5, y + 6, 3, 1)
end

function Z.dibSombrero(tipo, ty, c)
    if tipo == "pinchos" then
        cj(c)
        lg.polygon("fill", -6, ty + 1, -4, ty - 3, -2, ty + 1)
        lg.polygon("fill", -2, ty + 1, 0, ty - 4, 2, ty + 1)
        lg.polygon("fill", 2, ty + 1, 4, ty - 3, 6, ty + 1)
    elseif tipo == "casco" then
        cj(C.gris); rect(-5, ty - 2, 10, 3)
        cj(C.rojo); rect(-1, ty - 5, 2, 3); rect(-4, ty - 6, 4, 1)
    elseif tipo == "vaquero" then
        cj(C.cafeO); rect(-7, ty, 14, 1); rect(-4, ty - 3, 8, 3)
        cj(C.rojo); rect(-4, ty - 1, 8, 1)
    elseif tipo == "antena" then
        cj(C.gris); rect(0, ty - 4, 1, 4)
        if floor(tiempo * 4) % 2 == 0 then cj(C.cian) else cj(C.rosa) end
        rect(-1, ty - 6, 3, 2)
    end
end

-- =====================================================================
-- EL NIVEL
-- =====================================================================
local N = nil              -- el nivel que se esta jugando
local P = {w = 10, h = 17} -- el ajolote del jugador
local camX = 0
local estado = "titulo"
local estadoT = 0
local menu = {titulo = 1, portal = 1, tienda = 1, heroe = 1, pausa = 1, confirmar = false, msg = nil, msgT = 0}
local TITULO_OPS = {}
local FONDO = {}

local function sueloEn(x)
    local ss = N.solidos
    for k = 1, #ss do
        local s = ss[k]
        if x >= s.x and x < s.x + s.w then return s.y end
    end
end
local function chocaSolido(x, y, w, h)
    local ss = N.solidos
    for k = 1, #ss do
        local s = ss[k]
        if x < s.x + s.w and x + w > s.x and y < s.y + s.h and y + h > s.y then return s end
    end
end
-- mueve un cuerpo (jugador o robot) chocando con el suelo y las plataformas
local function mover(o, dt)
    o.x = o.x + o.vx * dt
    o.pared = false
    local s = chocaSolido(o.x, o.y, o.w, o.h)
    if s then
        if o.x + o.w / 2 < s.x + s.w / 2 then o.x = s.x - o.w else o.x = s.x + s.w end
        o.pared = true
    end
    local yAntes = o.y
    o.y = o.y + o.vy * dt
    o.suelo, o.enPlat = false, false
    s = chocaSolido(o.x, o.y, o.w, o.h)
    if s then
        if o.vy > 0 then o.y = s.y - o.h; o.suelo = true else o.y = s.y + s.h end
        o.vy = 0
    elseif o.vy >= 0 and (o.bajar or 0) <= 0 then
        local ps = N.plats
        for k = 1, #ps do
            local p = ps[k]
            if o.x + o.w > p.x and o.x < p.x + p.w and yAntes + o.h <= p.y + 0.5 and o.y + o.h >= p.y then
                o.y = p.y - o.h; o.vy = 0; o.suelo = true; o.enPlat = true
                break
            end
        end
    end
end

local function tipoAzar(r, i)
    local v = r and r:random() or rnd()
    if i == 1 then return v < 0.25 and "vuela" or "camina" end
    if i == 2 then return (v < 0.5 and "camina") or (v < 0.72 and "vuela") or "lanza" end
    return (v < 0.4 and "camina") or (v < 0.7 and "vuela") or "lanza"
end
local ITEMS_AZAR = {"corazon", "corazon", "corazon", "reloj", "burbuja", "estrella"}

local function crearNivel(i)
    local r = love.math.newRandomGenerator(4100 + i * 97)
    N = {i = i, era = ERAS[i], solidos = {}, plats = {}, monedas = {}, items = {}, enem = {}, balas = {}, misBalas = {},
        pendientes = {}, oleadas = {}, lock = nil, ola = nil, jefe = nil, jefeIntro = 0, temblor = 0, fin = nil,
        puntos = 0, monedasNivel = 0, t = 0, congela = 0, sigue = 0}
    local largo = 2500 + i * 250
    N.largo = largo
    local nOle = (i == 1) and 3 or 4
    local zonas = {}
    for k = 1, nOle do
        local ax = floor(440 + (k - 1) * (largo - 1150) / (nOle - 1))
        N.oleadas[k] = {x = ax, total = 3 + i + floor(k / 2), salen = 0, hecha = false, t = 0}
        zonas[k] = {ax - 40, ax + W + 40}
    end
    zonas[#zonas + 1] = {largo - W - 60, largo + 80}
    N.jefeX = largo - W
    -- el piso: pedazos con hoyos chiquitos y escalones de 16
    local x, y = -40, 200
    while x < largo do
        local x1 = x + r:random(150, 300)
        for _, z in ipairs(zonas) do if x1 > z[1] and x < z[2] then x1 = max(x1, z[2]) end end
        local seg = {x = x, y = y, w = x1 - x, h = 400, zona = false}
        for _, z in ipairs(zonas) do if x <= z[1] and x1 >= z[2] then seg.zona = true end end
        N.solidos[#N.solidos + 1] = seg
        x = x1
        if x > 200 and x < largo - W - 100 then
            if r:random() < 0.45 then x = x + r:random(24 + i * 2, 32 + i * 3) end
            y = max(168, min(208, y + 16 * r:random(-1, 1)))
        end
    end
    N.jefeY = sueloEn(N.jefeX + 20) or 200
    -- plataformas, monedas, cosas y robots que pasean
    for k, s in ipairs(N.solidos) do
        if not s.zona and s.w >= 170 and s.x > 100 then
            if r:random() < 0.75 then
                local pw = r:random(44, 70)
                local px = s.x + r:random(30, s.w - pw - 30)
                local py = s.y - r:random(38, 46)
                N.plats[#N.plats + 1] = {x = px, y = py, w = pw}
                for q = 0, floor(pw / 14) - 1 do N.monedas[#N.monedas + 1] = {x = px + 7 + q * 14, y = py - 10} end
                if r:random() < 0.3 then N.items[#N.items + 1] = {x = px + pw / 2, y = py - 12, tipo = ITEMS_AZAR[r:random(1, #ITEMS_AZAR)]} end
            else
                for q = 0, 3 do N.monedas[#N.monedas + 1] = {x = s.x + s.w / 2 - 21 + q * 14, y = s.y - 12} end
            end
            if s.x > 300 and r:random() < 0.4 + i * 0.12 then
                N.pendientes[#N.pendientes + 1] = {x = s.x + s.w * 0.7, tipo = tipoAzar(r, i)}
            end
        end
        -- monedas en arco sobre los hoyos
        local sig = N.solidos[k + 1]
        if sig and sig.x > s.x + s.w then
            local mx = (s.x + s.w + sig.x) / 2
            local my = min(s.y, sig.y) - 30
            N.monedas[#N.monedas + 1] = {x = mx - 12, y = my + 6}
            N.monedas[#N.monedas + 1] = {x = mx, y = my}
            N.monedas[#N.monedas + 1] = {x = mx + 12, y = my + 6}
        end
    end
    -- antes del jefe: un corazon y una estrella de energia
    N.items[#N.items + 1] = {x = N.jefeX - 30, y = (sueloEn(N.jefeX - 30) or 200) - 12, tipo = "corazon"}
    N.items[#N.items + 1] = {x = N.jefeX - 60, y = (sueloEn(N.jefeX - 60) or 200) - 12, tipo = "estrella"}
end

local function nuevoEnemigo(tipo, x, y)
    local i = N.i
    local e = {tipo = tipo, x = x, y = y, vx = 0, vy = 0, dir = -1, t = 1 + rnd(), golpeT = 0, anim = rnd() * 6,
        golpeId = -1, espId = -1, aviso = 0}
    if tipo == "vuela" then e.w, e.h, e.vida = 12, 11, 1 + i
    elseif tipo == "lanza" then e.w, e.h, e.vida = 11, 17, 2 + i
    else e.w, e.h, e.vida = 12, 15, 2 + i end
    e.vmax = e.vida
    e.vel = 26 + i * 7
    e.baseY = y
    N.enem[#N.enem + 1] = e
    return e
end

-- =====================================================================
-- LOS FONDOS (se pintan UNA vez al empezar cada era)
-- =====================================================================
function Z.degradado(c1, c2, w)
    for k = 0, 23 do
        local t = k / 23
        lg.setColor(c1[1] + (c2[1] - c1[1]) * t, c1[2] + (c2[2] - c1[2]) * t, c1[3] + (c2[3] - c1[3]) * t)
        rect(0, k * 10, w, 10)
    end
end
function Z.silueta(y0, a1, f1, a2, f2, c)
    color(c)
    for x = 0, 639, 4 do
        local y = floor(y0 + sin(x / 640 * 2 * pi * f1) * a1 + sin(x / 640 * 2 * pi * f2 + 1.3) * a2)
        rect(x, y, 4, H - y)
    end
end
function Z.palmera(x, y)
    lg.setColor(0.48, 0.32, 0.18)
    for k = 0, 9 do rect(x + floor(sin(k * 0.3) * 4), y - k * 8, 5, 9) end
    local tx, ty = x + floor(sin(2.7) * 4) + 2, y - 80
    lg.setColor(0.2, 0.55, 0.25)
    lg.polygon("fill", tx, ty, tx - 26, ty + 6, tx - 22, ty + 12)
    lg.polygon("fill", tx, ty, tx + 26, ty + 6, tx + 22, ty + 12)
    lg.polygon("fill", tx, ty, tx - 16, ty - 10, tx - 20, ty - 4)
    lg.polygon("fill", tx, ty, tx + 16, ty - 10, tx + 20, ty - 4)
    lg.setColor(0.3, 0.68, 0.3)
    lg.polygon("fill", tx, ty, tx - 8, ty + 16, tx - 3, ty + 16)
    lg.polygon("fill", tx, ty, tx + 8, ty + 16, tx + 3, ty + 16)
end
function Z.cactus(x, y)
    lg.setColor(0.28, 0.6, 0.3)
    rect(x, y, 6, 200 - y + 40); rect(x - 6, y + 12, 6, 3); rect(x - 6, y + 4, 3, 10); rect(x + 6, y + 18, 6, 3); rect(x + 9, y + 9, 3, 12)
    lg.setColor(0.4, 0.75, 0.4); rect(x + 1, y, 1, 40)
end
function Z.edificioOeste(x, w, alto, letrero)
    local y = 200 - alto
    lg.setColor(0.5, 0.32, 0.18); rect(x, y, w, alto + 40)
    lg.setColor(0.42, 0.26, 0.14); for k = x + 5, x + w - 1, 6 do rect(k, y, 1, alto + 40) end
    lg.setColor(0.6, 0.4, 0.22); rect(x - 2, y - 3, w + 4, 4)
    lg.setColor(0.2, 0.12, 0.08); rect(x + 8, y + 22, 10, 10); rect(x + w - 18, y + 22, 10, 10); rect(x + w / 2 - 6, y + alto - 26, 12, 26)
    color({1, 0.85, 0.4}, 0.8); rect(x + 9, y + 23, 8, 4)
    if letrero then
        lg.setColor(0.85, 0.7, 0.45); rect(x + w / 2 - textoAncho(letrero) / 2 - 3, y + 6, textoAncho(letrero) + 6, 9)
        texto(letrero, x + w / 2 - textoAncho(letrero) / 2, y + 8, 1, {0.35, 0.18, 0.08})
    end
end
function Z.pintarFondo(i)
    local r = love.math.newRandomGenerator(77 + i)
    lg.push("all")
    lg.origin()
    -- lejos
    lg.setCanvas(FONDO.lejos); lg.clear(0, 0, 0, 1)
    if i == 1 then
        Z.degradado({0.98, 0.6, 0.42}, {1, 0.88, 0.6}, 640)
        lg.setColor(1, 0.95, 0.7); lg.circle("fill", 470, 60, 24)
        lg.setColor(0.5, 0.3, 0.32); lg.polygon("fill", 40, 200, 130, 90, 160, 90, 260, 200); lg.polygon("fill", 340, 200, 420, 110, 445, 110, 540, 200)
        lg.setColor(1, 0.45, 0.2); rect(131, 90, 28, 4); rect(421, 110, 23, 3)
        color({0.62, 0.52, 0.52}, 0.7); lg.circle("fill", 150, 76, 9); lg.circle("fill", 162, 60, 12); lg.circle("fill", 440, 96, 7); lg.circle("fill", 448, 84, 9)
        Z.silueta(168, 10, 3, 5, 7, {0.55, 0.62, 0.38})
        -- un dinosaurio de cuello largo, a lo lejos (de los buenos)
        lg.setColor(0.4, 0.5, 0.32)
        lg.ellipse("fill", 580, 156, 22, 10); lg.polygon("fill", 590, 152, 600, 112, 606, 112, 600, 156)
        rect(598, 108, 12, 6); rect(566, 160, 5, 12); rect(590, 160, 5, 12)
        lg.polygon("fill", 560, 152, 530, 166, 560, 162)
    elseif i == 2 then
        Z.degradado({0.06, 0.07, 0.2}, {0.24, 0.2, 0.44}, 640)
        for _ = 1, 70 do lg.setColor(1, 1, 0.9, 0.4 + r:random() * 0.6); rect(r:random(0, 639), r:random(0, 140), 1, 1) end
        lg.setColor(0.95, 0.93, 0.8); lg.circle("fill", 500, 50, 16)
        lg.setColor(0.8, 0.78, 0.68); lg.circle("fill", 495, 46, 3); lg.circle("fill", 505, 56, 2)
        Z.silueta(160, 20, 2, 9, 5, {0.16, 0.16, 0.32})
    elseif i == 3 then
        Z.degradado({0.98, 0.55, 0.4}, {1, 0.86, 0.56}, 640)
        lg.setColor(1, 0.95, 0.6); lg.circle("fill", 320, 130, 30)
        lg.setColor(0.72, 0.36, 0.26)
        lg.polygon("fill", 30, 200, 50, 118, 170, 118, 190, 200)
        lg.polygon("fill", 380, 200, 400, 140, 470, 140, 490, 200)
        lg.polygon("fill", 520, 200, 535, 108, 600, 108, 620, 200)
        lg.setColor(0.82, 0.46, 0.32); rect(48, 130, 124, 3); rect(398, 152, 74, 2); rect(534, 122, 68, 3)
        Z.silueta(178, 6, 4, 3, 9, {0.82, 0.52, 0.34})
    else
        Z.degradado({0.04, 0.02, 0.12}, {0.3, 0.08, 0.4}, 640)
        for _ = 1, 60 do lg.setColor(1, 1, 1, 0.3 + r:random() * 0.7); rect(r:random(0, 639), r:random(0, 120), 1, 1) end
        lg.setColor(0.9, 0.5, 0.7); lg.circle("fill", 150, 50, 16)
        lg.setColor(1, 0.8, 0.9, 0.7); lg.setLineWidth(1); lg.ellipse("line", 150, 50, 28, 5)
        local x = 0
        while x < 640 do
            local bw, bh = r:random(16, 30), r:random(40, 110)
            lg.setColor(0.13, 0.08, 0.26); rect(x, 200 - bh, bw, bh + 40)
            for wy = 200 - bh + 4, 196, 6 do
                for wx = x + 3, x + bw - 4, 5 do
                    if r:random() < 0.4 then
                        if r:random() < 0.5 then lg.setColor(0.4, 0.95, 1, 0.6) else lg.setColor(1, 0.5, 0.85, 0.6) end
                        rect(wx, wy, 2, 2)
                    end
                end
            end
            x = x + bw + r:random(0, 6)
        end
    end
    -- medio (transparente, se mueve mas rapido)
    lg.setCanvas(FONDO.medio); lg.clear(0, 0, 0, 0)
    if i == 1 then
        Z.silueta(178, 8, 5, 4, 11, {0.24, 0.5, 0.26})
        for _, x in ipairs({60, 230, 400, 545}) do Z.palmera(x, 182) end
        lg.setColor(0.18, 0.42, 0.2)
        for x = 10, 630, 37 do lg.polygon("fill", x, 190, x + 6, 172, x + 12, 190) end
    elseif i == 2 then
        lg.setColor(0.3, 0.3, 0.42); rect(0, 140, 640, 100)
        for x = 0, 639, 16 do rect(x, 132, 9, 8) end
        lg.setColor(0.24, 0.24, 0.35)
        for y = 148, 238, 10 do rect(0, y, 640, 1) end
        for y = 140, 230, 10 do for x = ((y / 10) % 2) * 10, 639, 20 do rect(x, y, 1, 10) end end
        for _, tx in ipairs({110, 430}) do
            lg.setColor(0.34, 0.34, 0.48); rect(tx, 70, 50, 170)
            for k = 0, 3 do rect(tx + k * 14, 62, 8, 8) end
            lg.setColor(0.2, 0.18, 0.3); rect(tx + 19, 88, 12, 16)
            lg.setColor(1, 0.85, 0.4); rect(tx + 21, 90, 8, 12)
            lg.setColor(0.75, 0.2, 0.28); rect(tx - 16, 150, 10, 26); lg.polygon("fill", tx - 16, 176, tx - 11, 170, tx - 6, 176)
            lg.setColor(1, 0.8, 0.3); rect(tx - 16, 150, 10, 2)
            lg.setColor(0.75, 0.2, 0.28); rect(tx + 56, 150, 10, 26); lg.polygon("fill", tx + 56, 176, tx + 61, 170, tx + 66, 176)
            lg.setColor(1, 0.8, 0.3); rect(tx + 56, 150, 10, 2)
        end
    elseif i == 3 then
        Z.edificioOeste(30, 80, 78, "HOTEL")
        Z.edificioOeste(180, 90, 92, "TIENDA")
        Z.edificioOeste(360, 70, 70, nil)
        lg.setColor(0.5, 0.32, 0.18); rect(500, 110, 6, 90); rect(540, 110, 6, 90)
        lg.setColor(0.6, 0.4, 0.22); rect(492, 86, 62, 26)
        lg.setColor(0.45, 0.28, 0.15); rect(492, 96, 62, 2)
        for _, x in ipairs({140, 300, 450, 600}) do Z.cactus(x, 150) end
    else
        local x = 0
        while x < 640 do
            local bw, bh = r:random(30, 52), r:random(60, 140)
            lg.setColor(0.07, 0.05, 0.16); rect(x, 200 - bh, bw, bh + 40)
            if r:random() < 0.5 then lg.setColor(0.4, 0.95, 1, 0.8) else lg.setColor(1, 0.45, 0.85, 0.8) end
            rect(x, 200 - bh, bw, 1); rect(x, 200 - bh, 1, bh); rect(x + bw - 1, 200 - bh, 1, bh)
            for wy = 200 - bh + 6, 196, 9 do
                lg.setColor(1, 0.9, 0.5, 0.35); rect(x + 4, wy, bw - 8, 2)
            end
            if r:random() < 0.4 then color(C.gris); rect(x + bw / 2, 200 - bh - 10, 1, 10); color(C.rojo); rect(x + bw / 2 - 1, 200 - bh - 12, 3, 2) end
            x = x + bw + r:random(8, 20)
        end
        -- la torre del reloj del Doctor Tic Tac
        lg.setColor(0.1, 0.06, 0.22); rect(300, 60, 40, 180)
        lg.setColor(1, 0.45, 0.85); lg.setLineWidth(1); lg.circle("line", 320, 84, 14)
        lg.setColor(0.4, 0.95, 1); rect(319, 74, 2, 10); rect(320, 83, 8, 2)
    end
    -- el suelo (cuadrito de 32x32 que se repite)
    local e = ERAS[i]
    lg.setCanvas(FONDO.suelo); lg.clear(0, 0, 0, 1)
    if i == 1 then
        color(e.suelo); rect(0, 0, 32, 32)
        color(e.suelo2); for _ = 1, 10 do rect(r:random(0, 30), r:random(0, 30), 2, 2) end
        color(C.crema, 0.8); rect(10, 20, 6, 1); rect(9, 19, 2, 1); rect(9, 21, 2, 1); rect(15, 19, 2, 1); rect(15, 21, 2, 1)
    elseif i == 2 then
        color(e.suelo2); rect(0, 0, 32, 32)
        color(e.suelo)
        for row = 0, 3 do
            local o = (row % 2) * 8
            for col = -1, 2 do rect(col * 16 + o + 1, row * 8 + 1, 15, 7) end
        end
    elseif i == 3 then
        color(e.suelo); rect(0, 0, 32, 32)
        color(e.suelo2); rect(0, 6, 32, 2); rect(0, 18, 32, 1); rect(0, 26, 32, 2)
        color(e.borde); rect(4, 12, 2, 1); rect(20, 22, 2, 1); rect(26, 3, 1, 1)
    else
        color(e.suelo); rect(0, 0, 32, 32)
        color(e.suelo2); rect(0, 0, 32, 1); rect(0, 0, 1, 32)
        color(C.gris); rect(3, 3, 1, 1); rect(28, 3, 1, 1); rect(3, 28, 1, 1); rect(28, 28, 1, 1)
        lg.setColor(0.3, 0.95, 1, 0.35); rect(0, 16, 32, 1)
    end
    lg.pop()
end

-- cositas que se mueven en el fondo
function Z.dibExtras(i)
    if i == 1 then
        for k = 0, 1 do
            local x = W + 40 - (tiempo * (22 + k * 8) + k * 190) % (W + 80)
            local y = 40 + k * 22 + floor(sin(tiempo * 2 + k) * 3)
            local al = (floor(tiempo * 5 + k) % 2 == 0) and -3 or 2
            lg.setColor(0.4, 0.22, 0.3)
            rect(x - 2, y, 6, 2); rect(x + 4, y - 1, 3, 2)
            lg.polygon("fill", x, y, x - 8, y + al, x + 2, y + 1); lg.polygon("fill", x + 2, y, x + 10, y + al, x, y + 1)
        end
    elseif i == 2 then
        for k = 0, 2 do
            local x = (tiempo * (6 + k * 3) + k * 140) % (W + 120) - 60
            lg.setColor(0.6, 0.6, 0.8, 0.25); rect(x, 30 + k * 26, 40, 6); rect(x + 8, 26 + k * 26, 22, 5)
        end
    elseif i == 3 then
        local x = W + 30 - (tiempo * 70) % (W + 200)
        local y = 186 + abs(sin(tiempo * 6)) * -10
        lg.setColor(0.6, 0.42, 0.22); lg.setLineWidth(1)
        lg.circle("line", x, y, 6); lg.circle("line", x + 1, y - 1, 3)
    else
        for k = 0, 2 do
            local d = (k % 2 == 0) and 1 or -1
            local x = (d > 0) and ((tiempo * (60 + k * 20) + k * 100) % (W + 60) - 30) or (W + 30 - (tiempo * (50 + k * 15) + k * 80) % (W + 60))
            local y = 50 + k * 28
            lg.setColor(0.3, 0.3, 0.45); rect(x - 5, y, 10, 3)
            if d > 0 then color(C.amarillo); rect(x + 5, y + 1, 2, 1); color(C.rojo); rect(x - 6, y + 1, 1, 1)
            else color(C.amarillo); rect(x - 7, y + 1, 2, 1); color(C.rojo); rect(x + 5, y + 1, 1, 1) end
        end
    end
end

local SUELO_QUAD
function Z.dibFondo(cx)
    lg.setColor(1, 1, 1)
    local o1 = (-floor(cx * 0.15)) % 640
    lg.draw(FONDO.lejos, o1 - 640, 0); lg.draw(FONDO.lejos, o1, 0)
    Z.dibExtras(N.i)
    lg.setColor(1, 1, 1)
    local o2 = (-floor(cx * 0.45)) % 640
    lg.draw(FONDO.medio, o2 - 640, 0); lg.draw(FONDO.medio, o2, 0)
end

function Z.dibSuelo(cx)
    local e = N.era
    for _, s in ipairs(N.solidos) do
        local a, b = max(s.x, cx), min(s.x + s.w, cx + W)
        if b > a then
            a, b = floor(a), floor(b)
            lg.setColor(1, 1, 1)
            -- SUELO_QUAD:setViewport(a, 0, b - a, H - s.y, 32, 32)   (antes)
            SUELO_QUAD:setViewport(a, 0, b - a, H - s.y, FONDO.suelo:getDimensions())   -- (texturas) el piso nuevo es mas grande
            lg.draw(FONDO.suelo, SUELO_QUAD, a - cx, s.y + 4)
            color(e.borde); rect(a - cx, s.y, b - a, 4)
            color(e.borde2); rect(a - cx, s.y, b - a, 1)
            if N.i == 1 and not N.dd then   -- pastito
                color(e.borde)
                -- for gx = a - a % 7, b, 7 do rect(gx - cx, s.y - 1, 1, 1) end   (antes)
                G.V4.pasto(a, b, cx, s.y - 1)   -- (2.0) OPTIMIZADO: una sola tira
            end
            -- orillas
            color(e.suelo2)
            if s.x >= cx and s.x < cx + W then rect(s.x - cx, s.y, 2, H - s.y) end
            if s.x + s.w > cx and s.x + s.w <= cx + W then rect(s.x + s.w - cx - 2, s.y, 2, H - s.y) end
        end
    end
    for _, p in ipairs(N.plats) do
        if p.x + p.w > cx and p.x < cx + W then
            local x = floor(p.x - cx)
            color(e.plat); rect(x, p.y, p.w, 5)
            color(e.plat2); rect(x, p.y + 5, p.w, 2)
            color(e.borde2, 0.7); rect(x, p.y, p.w, 1)
            if N.i == 1 then color(e.plat2); rect(x + 3, p.y + 2, 2, 1); rect(x + p.w - 6, p.y + 2, 2, 1) end
            if G.TEX then G.TEX.tabla(p, x) end   -- (texturas) veta y clavitos
            if N.i == 4 then lg.setColor(1, 0.4, 0.85, 0.35 + sin(tiempo * 6) * 0.15); rect(x + 4, p.y + 8, p.w - 8, 2) end
        end
    end
end

-- =====================================================================
-- EL JUGADOR
-- =====================================================================
local ARMAS = {
    espada = {dur = 0.22, a0 = 0.04, a1 = 0.16, alc = 20, alto = 20, dmg = 1, emp = 90, cd = 0.06},
    baston = {dur = 0.32, a0 = 0.08, a1 = 0.22, alc = 31, alto = 14, dmg = 2, emp = 210, cd = 0.1},
    estrellas = {dur = 0.2, dmg = 1, cd = 0.08},
    nunchakus = {dur = 0.15, a0 = 0.02, a1 = 0.12, alc = 18, alto = 20, dmg = 1, emp = 60, cd = 0},
}
local function heroe() return HEROES[P.heroe] end

local function cajaAtaque()
    if P.ataque <= 0 or P.muerto then return nil end
    local h = heroe()
    local a = ARMAS[h.tipo]
    if not a.alc then return nil end
    local t = P.ataqueDur - P.ataque
    if t < a.a0 or t > a.a1 then return nil end
    local alc = a.alc + ((h.tipo == "espada" and P.combo == 3) and 6 or 0)
    local x = P.dir > 0 and (P.x + P.w - 2) or (P.x + 2 - alc)
    return x, P.y + P.h / 2 - a.alto / 2 - 2, alc, a.alto
end
local function danoArma()
    local h = heroe()
    local a = ARMAS[h.tipo]
    local d = a.dmg + D.fuerza
    local emp = a.emp or 80
    if h.tipo == "espada" and P.combo == 3 then d = d + 1; emp = emp * 2 end
    return d, emp
end

local function soltarMonedas(x, y, n)
    for _ = 1, n do
        N.monedas[#N.monedas + 1] = {x = x, y = y, vx = rnd(-70, 70), vy = -120 - rnd() * 80, suelta = true, t = 9}
    end
end

local function golpear(e, d, emp)
    if e.muere then return end
    e.vida = e.vida - d
    e.golpeT = 0.22
    e.vx = emp or 0
    e.aviso = 0; e.carga = false; e.picada = nil
    if e.tipo ~= "vuela" then e.vy = -70 end
    P.energia = min(100, P.energia + 6 + D.energia * 3)
    chispas(e.x + e.w / 2, e.y + e.h / 2, C.blanco, 5, 70)
    sonar("golpe")
    N.congela = 0.035
    if e.vida <= 0 then
        e.muere = 0.45
        sonar("apaga")
        N.puntos = N.puntos + 100
        if G.LG then G.LG.sumar("robots", 1) end   -- (logros) un robot apagado mas
        flotante("SE APAGO!", e.x + e.w / 2, e.y - 6, C.amarillo)
    else
        flotante(PUMS[rnd(1, #PUMS)], e.x + e.w / 2, e.y - 6, C.blanco)
    end
end

local function jefeVencidoAhora(j)
    j.muere = 2.2
    j.vx, j.vy = 0, 0
    N.balas = {}
    for _, e in ipairs(N.enem) do if not e.muere then e.muere = 0.45 end end
    sonar("pum")
    N.puntos = N.puntos + 2000
    aviso(N.era.jefe .. " SE APAGO!", 3, C.amarillo)
    if G.LG and not N.dd then G.LG.ganar("jefe_" .. N.i) end   -- (logros) (2.0) el REY DEL FIN tiene el suyo
end

local function golpearJefe(d, fuente, fx)
    local j = N.jefe
    if not j or j.muere or N.jefeIntro > 0 then return end
    -- SIR TORNILLO se tapa con el escudo (los poderes especiales lo atraviesan)
    if j.tipo == 2 and j.escudo and fuente ~= "especial" then
        local jc = j.x + j.w / 2
        if (fx > jc) == (j.dir > 0) then
            sonar("bloqueo")
            chispas(jc + j.dir * 12, j.y + j.h / 2, C.amarillo, 6, 70)
            flotante("CLINK!", jc, j.y - 6, C.amarillo)
            if fuente == "normal" then P.vx = (fx > jc) and 140 or -140 end
            if not N.pistaEscudo then N.pistaEscudo = true; aviso("PEGALE CUANDO ESTE MAREADO!", 3, C.cian) end
            return
        end
    end
    j.vida = j.vida - d
    j.golpeT = 0.12
    P.energia = min(100, P.energia + 5 + D.energia * 3)
    chispas(j.x + j.w / 2, j.y + j.h / 2, C.blanco, 6, 80)
    sonar("golpe")
    N.congela = 0.03
    flotante(PUMS[rnd(1, #PUMS)], j.x + j.w / 2, j.y - 6, C.blanco)
    if j.vida <= 0 then jefeVencidoAhora(j) end
end

-- pega a todo lo que toca un area (los poderes especiales)
local function golpeArea(x, y, w, h, d)
    local pc = P.x + P.w / 2
    for _, e in ipairs(N.enem) do
        if not e.muere and e.espId ~= P.espId and overlap(x, y, w, h, e.x, e.y, e.w, e.h) then
            e.espId = P.espId
            golpear(e, d, ((e.x + e.w / 2 > pc) and 1 or -1) * 150)
        end
    end
    local j = N.jefe
    if j and j.espId ~= P.espId and overlap(x, y, w, h, j.x, j.y, j.w, j.h) then
        j.espId = P.espId
        golpearJefe(d, "especial", pc)
    end
    for k = #N.balas, 1, -1 do
        local b = N.balas[k]
        if overlap(x, y, w, h, b.x - b.r, b.y - b.r, b.r * 2, b.r * 2) then
            chispas(b.x, b.y, C.blanco, 4, 50)
            table.remove(N.balas, k)
        end
    end
end

local function herirJugador(d, fx)
    if P.inv > 0 or P.burbuja > 0 or P.esp > 0 or P.muerto or N.fin then return end
    P.cor = P.cor - d
    if G.LGX then G.LGX.herido = true end   -- (logros) para el logro de una era sin un rasguno
    P.inv = 1.3
    P.vy = -160
    P.vx = (P.x + P.w / 2 < fx) and -140 or 140
    P.ataque = 0; P.desliz = 0
    sonar("dano")
    N.temblor = 0.2
    chispas(P.x + P.w / 2, P.y + 6, C.rojo, 8, 70)
    if P.cor <= 0 then
        P.cor = 0
        P.vidas = P.vidas - 1
        P.muerto = 1.6
        sonar("pierde")
    end
end

local function empezarAtaque()
    local h = heroe()
    local a = ARMAS[h.tipo]
    P.ataqueDur = a.dur; P.ataque = a.dur; P.cd = a.dur + a.cd
    P.golpeId = P.golpeId + 1
    if h.tipo == "espada" then
        if P.comboT > 0 then P.combo = P.combo % 3 + 1 else P.combo = 1 end
        P.comboT = a.dur + 0.3
        if G.LG and P.combo == 3 then G.LG.ganar("combo") end   -- (logros)
    end
    if h.tipo == "estrellas" then
        local n = 0
        for _, b in ipairs(N.misBalas) do if not b.atraviesa and not b.aliada then n = n + 1 end end   -- (2.0) aliada
        if n < 3 then
            local arriba = IN.act.arriba
            N.misBalas[#N.misBalas + 1] = {x = P.x + P.w / 2 + P.dir * 6, y = P.y + 6, vx = P.dir * (arriba and 120 or 230),
                vy = arriba and -220 or 0, g = arriba and 120 or 0, hw = 3, hh = 3, vida = 0.9, dmg = 1 + D.fuerza}
        end
    end
    sonar("swish")
end

local function especial()
    if P.esp > 0 then return end
    if P.energia < 50 then sonar("error"); flotante("FALTA ENERGIA", P.x + P.w / 2, P.y - 10, C.gris); return end
    P.energia = P.energia - 50
    P.espId = P.espId + 1
    if G.LG then G.LG.ganar("poder_" .. heroe().tipo) end   -- (logros) cada poder Y
    sonar("especial")
    N.temblor = 0.12
    local h = heroe()
    P.ataque = 0
    if h.tipo == "espada" then
        P.esp, P.espTipo, P.espTick = 0.75, "giro", 0
        flotante("GIRO REMOLINO!", P.x + P.w / 2, P.y - 16, h.col)
    elseif h.tipo == "baston" then
        P.esp, P.espTipo = 0.3, "ola"
        N.misBalas[#N.misBalas + 1] = {x = P.x + P.w / 2 + P.dir * 10, y = P.y + P.h - 13, vx = P.dir * 170, vy = 0, hw = 11, hh = 13,
            vida = 1.7, dmg = 3 + D.fuerza, ola = true, atraviesa = true, hits = {}}
        flotante("OLA GIGANTE!", P.x + P.w / 2, P.y - 16, h.col)
    elseif h.tipo == "estrellas" then
        P.esp, P.espTipo = 0.35, "lluvia"
        for k = -3, 3 do
            local ang = k * 0.24 - 0.15
            N.misBalas[#N.misBalas + 1] = {x = P.x + P.w / 2, y = P.y + 4, vx = cos(ang) * 230 * P.dir, vy = sin(ang) * 230,
                hw = 4, hh = 4, vida = 1.1, dmg = 2 + D.fuerza, atraviesa = true, hits = {}, grande = true}
        end
        flotante("LLUVIA DE ESTRELLAS!", P.x + P.w / 2, P.y - 16, h.col)
    else
        P.esp, P.espTipo, P.espTick = 0.45, "torbellino", 0
        P.vy = 0
        flotante("TORBELLINO!", P.x + P.w / 2, P.y - 16, h.col)
    end
end

local function resetJugador()
    P.vx, P.vy, P.dir = 0, 0, 1
    P.heroe = D.heroe
    P.corMax = D.corazones; P.cor = P.corMax
    P.vidas = D.vidas
    P.energia = 0
    P.ataque, P.ataqueDur, P.cd, P.combo, P.comboT = 0, 1, 0, 0, 0
    P.inv, P.esp, P.espTipo, P.espTick, P.desliz, P.deslizCd, P.saltos = 0, 0, nil, 0, 0, 0, 0
    P.lento, P.burbuja, P.golpeId, P.espId, P.muerto, P.anim, P.bajar, P.cambioCd = 0, 0, 0, 0, nil, 0, 0, 0
    P.suelo, P.enPlat = false, false
end

local function cambiarHeroe(d)
    P.heroe = (P.heroe - 1 + d) % 4 + 1
    D.heroe = P.heroe
    P.ataque = 0
    P.cambioCd = 0.15
    sonar("cambio")
    local h = heroe()
    chispas(P.x + P.w / 2, P.y + 8, h.col, 12, 60)
    flotante(h.nombre, P.x + P.w / 2, P.y - 14, h.col)
end

function Z.actualizarJugador(dt)
    local h = heroe()
    P.anim = P.anim + dt
    P.inv = max(0, P.inv - dt); P.cd = P.cd - dt; P.comboT = P.comboT - dt; P.deslizCd = P.deslizCd - dt
    P.cambioCd = P.cambioCd - dt; P.lento = max(0, P.lento - dt); P.burbuja = max(0, P.burbuja - dt); P.bajar = P.bajar - dt
    if P.cambioCd <= 0 and P.esp <= 0 and (IN.pres.l1 or IN.pres.r1) then
        cambiarHeroe(IN.pres.r1 and 1 or -1)
        h = heroe()
    end
    local vel = h.vel
    local mx = (IN.act.izq and -1 or 0) + (IN.act.der and 1 or 0)
    if P.esp > 0 then
        P.esp = P.esp - dt
        if P.espTipo == "giro" then
            P.vx = mx * vel * 0.6
            P.espTick = P.espTick - dt
            if P.espTick <= 0 then
                P.espTick = 0.14; P.espId = P.espId + 1
                golpeArea(P.x + P.w / 2 - 34, P.y + P.h / 2 - 24, 68, 42, 2 + D.fuerza)
            end
        elseif P.espTipo == "torbellino" then
            P.vx = P.dir * 300; P.vy = 0
            P.espTick = P.espTick - dt
            if P.espTick <= 0 then
                P.espTick = 0.1; P.espId = P.espId + 1
                golpeArea(P.x - 8, P.y - 6, P.w + 16, P.h + 10, 3 + D.fuerza)
            end
            if rnd() < 0.6 then particula(P.x + P.w / 2, P.y + rnd(2, 14), -P.dir * 40, 0, 0.3, h.col) end
        else
            P.vx = P.vx * 0.8
        end
        if P.esp <= 0 then P.espTipo = nil end
    elseif P.desliz > 0 then
        P.desliz = P.desliz - dt
        P.vx = P.dir * 210
        if P.suelo and rnd() < 0.5 then particula(P.x + P.w / 2, P.y + P.h, -P.dir * 30, -20, 0.3, C.crema) end
    else
        if mx ~= 0 and (P.ataque <= 0 or not P.suelo) then P.dir = mx end
        local objetivo = mx * vel
        if P.ataque > 0 and P.suelo then objetivo = objetivo * 0.25 end
        P.vx = P.vx + (objetivo - P.vx) * min(1, dt * 14)
        if IN.pres.a then
            if IN.act.abajo and P.suelo and P.enPlat then
                P.bajar = 0.25
            elseif P.suelo then
                P.vy = -275; P.saltos = 1; sonar("salto")
                for _ = 1, 4 do particula(P.x + P.w / 2, P.y + P.h, rnd(-30, 30), -rnd(5, 25), 0.3, C.crema) end
            elseif h.tipo == "estrellas" and P.saltos < 2 then
                P.vy = -245; P.saltos = 2; sonar("salto")
                if G.LG then G.LG.ganar("doble_salto") end   -- (logros)
                chispas(P.x + P.w / 2, P.y + P.h, C.cian, 6, 40)
            end
        end
        if IN.pres.b and P.cd <= 0 then empezarAtaque() end
        if IN.pres.x and P.deslizCd <= 0 then
            P.desliz = 0.25; P.deslizCd = 0.6; P.inv = max(P.inv, 0.28); P.ataque = 0; sonar("swish")
            if G.LG then G.LG.ganar("deslizar") end   -- (logros)
        end
        if IN.pres.y then especial() end
    end
    if not IN.act.a and P.vy < -100 and P.esp <= 0 then P.vy = P.vy + 900 * dt end   -- salto chico si sueltas A
    if P.ataque > 0 then P.ataque = P.ataque - dt end
    if P.espTipo ~= "torbellino" then P.vy = min(P.vy + 760 * dt, 420) end
    mover(P, dt)
    -- no sale de la pantalla
    local lo, hi = 0, N.largo - P.w
    if N.lock then lo, hi = N.lock[1], N.lock[2] - P.w end
    if P.x < lo then P.x = lo; if P.vx < 0 then P.vx = 0 end end
    if P.x > hi then P.x = hi; if P.vx > 0 then P.vx = 0 end end
    if P.suelo then
        P.saltos = 0
        if not P.enPlat and sueloEn(P.x - 8) and sueloEn(P.x + P.w + 8) then P.seguroX, P.seguroY = P.x, P.y end
    end
    -- se cayo a un hoyo
    if P.y > H + 16 then
        P.cor = P.cor - 1
        sonar("dano")
        P.x, P.y, P.vx, P.vy = P.seguroX, P.seguroY, 0, 0
        P.esp, P.desliz = 0, 0
        if P.cor <= 0 then
            P.cor = 0; P.vidas = P.vidas - 1; P.muerto = 1.6; sonar("pierde")
        else
            P.inv = 1.5
            aviso("CUIDADO CON LOS HOYOS!", 1.8, C.naranja)
        end
    end
end

-- =====================================================================
-- LOS ROBOTS RELOJ
-- =====================================================================
function Z.actualizarEnemigos(dt)
    local i = N.i
    local fac = (P.lento > 0) and 0.4 or 1
    local bx, by, bw, bh = cajaAtaque()
    local px = P.x + P.w / 2
    for k = #N.enem, 1, -1 do
        local e = N.enem[k]
        e.anim = e.anim + dt * fac
        if e.muere then
            e.muere = e.muere - dt
            if rnd() < 0.35 then particula(e.x + rnd() * e.w, e.y + rnd() * e.h, rnd(-30, 30), -rnd(20, 60), 0.4, (rnd() < 0.5) and C.amarillo or C.gris, 120) end
            if e.tipo ~= "vuela" then e.vy = min(e.vy + 760 * dt, 420); mover(e, dt) else e.y = e.y + 30 * dt end
            if e.muere <= 0 then
                chispas(e.x + e.w / 2, e.y + e.h / 2, N.era.ojo, 10, 80)
                if e.y < H then
                    soltarMonedas(e.x + e.w / 2, e.y + e.h / 2, rnd(1, 2))
                    if P.cor < P.corMax and rnd() < 0.1 then N.items[#N.items + 1] = {x = e.x + e.w / 2, y = e.y + e.h - 12, tipo = "corazon"} end
                end
                table.remove(N.enem, k)
            end
        else
            local cx = e.x + e.w / 2
            local dx = px - cx
            local visible = e.x > camX + 4 and e.x + e.w < camX + W - 4
            if e.golpeT > 0 then
                e.golpeT = e.golpeT - dt
                e.vx = e.vx * (1 - min(1, dt * 6))
            elseif e.tipo == "camina" then
                if abs(dx) < 260 then e.dir = dx > 0 and 1 or -1 end
                if e.aviso > 0 then
                    e.aviso = e.aviso - dt * fac
                    e.vx = 0
                    if e.aviso <= 0 then e.vx = e.dir * 150; e.vy = -140 end
                elseif e.suelo then
                    e.vx = e.dir * e.vel * fac
                    e.t = e.t - dt * fac
                    if abs(dx) < 42 and abs(P.y - e.y) < 24 and e.t <= 0 then e.aviso = 0.45; e.t = 1.6 - i * 0.15 end
                    if visible and not sueloEn(cx + e.dir * 10) then e.vx = 0 end
                end
            elseif e.tipo == "vuela" then
                e.t = e.t - dt * fac
                if e.picada then
                    e.picada = e.picada - dt * fac
                    e.vy = (e.picada > 0.5) and 120 or -120
                    e.vx = e.dir * 60 * fac
                    if e.picada <= 0 then e.picada = nil end
                else
                    e.dir = dx > 0 and 1 or -1
                    e.vx = (abs(dx) > 20) and (e.dir * e.vel * 0.9 * fac) or 0
                    e.vy = (e.baseY + sin(e.anim * 3) * 8 - e.y) * 3
                    if e.t <= 0 and abs(dx) < 90 then e.picada = 1.0; e.t = 2.6 - i * 0.3 end
                end
            elseif e.tipo == "lanza" then
                e.dir = dx > 0 and 1 or -1
                if not visible or abs(dx) > 110 then e.vx = e.dir * e.vel * 0.8 * fac
                elseif abs(dx) < 70 then
                    e.vx = -e.dir * e.vel * 0.6 * fac
                    if e.x + e.vx * 0.3 < camX + 4 or e.x + e.w + e.vx * 0.3 > camX + W - 4 then e.vx = 0 end
                else e.vx = 0 end
                if visible and e.suelo and not sueloEn(cx + (e.vx > 0 and 8 or -8)) then e.vx = 0 end
                e.t = e.t - dt * fac
                e.carga = e.t <= 0.45
                if e.t <= 0 then
                    if visible and abs(dx) < 220 then
                        local vx = max(-160, min(160, dx / 0.9))
                        N.balas[#N.balas + 1] = {x = cx, y = e.y + 3, vx = vx, vy = -200, g = 450, r = 3, tipo = "bola", vida = 4}
                        sonar("swish")
                        e.t = 2.4 - i * 0.25
                    else
                        e.t = 0.5
                    end
                end
            end
            if e.tipo == "vuela" then
                e.x = e.x + e.vx * dt
                e.y = e.y + (e.golpeT > 0 and 0 or e.vy * dt)
                e.y = max(24, min((sueloEn(cx) or 200) - e.h - 4, e.y))
            else
                e.vy = min(e.vy + 760 * dt, 420)
                mover(e, dt)
            end
            if e.y > H + 30 then
                table.remove(N.enem, k)
            else
                -- golpe del ajolote
                if bx and e.golpeId ~= P.golpeId and overlap(bx, by, bw, bh, e.x, e.y, e.w, e.h) then
                    local d, emp = danoArma()
                    e.golpeId = P.golpeId
                    golpear(e, d, emp * P.dir)
                end
                -- te toca
                if not e.muere and e.golpeT <= 0 and overlap(P.x + 1, P.y + 2, P.w - 2, P.h - 2, e.x + 1, e.y + 1, e.w - 2, e.h - 1) then
                    herirJugador(1, cx)
                end
            end
        end
    end
end

-- =====================================================================
-- LOS JEFES
-- =====================================================================
local JEFES = {{vida = 26, w = 50, h = 40}, {vida = 36, w = 22, h = 36}, {vida = 46, w = 22, h = 36}, {vida = 58, w = 46, h = 26}}
local CICLO_DOCTOR = {"laser", "baja", "robots", "baja"}
local function crearJefe(i)
    local d = JEFES[i]
    local j = {tipo = i, w = d.w, h = d.h, vida = d.vida, vmax = d.vida, vx = 0, vy = 0, dir = -1, t = 1.5, est = "camina",
        golpeT = 0, golpeId = -1, espId = -1, anim = 0, ciclo = 0}
    j.x = N.largo - 70 - j.w
    if i == 4 then j.y = -40; j.baseY = 50 else j.y = N.jefeY - j.h end
    return j
end
local function ondas(j)
    local y = N.jefeY - 5
    N.balas[#N.balas + 1] = {x = j.x, y = y, vx = -150, vy = 0, r = 5, tipo = "onda", vida = 3}
    N.balas[#N.balas + 1] = {x = j.x + j.w, y = y, vx = 150, vy = 0, r = 5, tipo = "onda", vida = 3}
end
function Z.actualizarJefe(dt)
    local j = N.jefe
    if not j then return end
    j.anim = j.anim + dt
    if j.golpeT > 0 then j.golpeT = j.golpeT - dt end
    if j.muere then
        j.muere = j.muere - dt
        if rnd() < 0.5 then chispas(j.x + rnd() * j.w, j.y + rnd() * j.h, ARCOIRIS[rnd(1, 4)], 4, 80) end
        if floor(j.muere * 4) ~= floor((j.muere + dt) * 4) then sonar("pum"); N.temblor = 0.15 end
        if j.tipo == 4 then j.y = j.y + 20 * dt end
        if j.muere <= 0 then
            chispas(j.x + j.w / 2, j.y + j.h / 2, C.amarillo, 30, 140)
            soltarMonedas(j.x + j.w / 2, min(j.y + j.h / 2, N.jefeY - 20), 20)
            N.jefe = nil
            N.fin = 3
            sonar("gana")
        end
        return
    end
    if N.jefeIntro > 0 then
        N.jefeIntro = N.jefeIntro - dt
        if j.tipo == 4 then j.y = j.y + (j.baseY - j.y) * min(1, dt * 3) end
        return
    end
    local fac = (P.lento > 0) and 0.5 or 1
    local px = P.x + P.w / 2
    local jc = j.x + j.w / 2
    local dx = px - jc
    local lo, hi = N.lock[1], N.lock[2]
    j.t = j.t - dt * fac
    local fase2 = j.vida <= j.vmax / 2
    local aterriza = false
    if j.tipo == 1 then
        ---------------------------------------------- REX-O-MATIC
        if j.est == "camina" then
            j.dir = dx > 0 and 1 or -1
            j.vx = j.dir * (32 + (fase2 and 14 or 0))
            if j.t <= 0 then j.est = "aviso"; j.t = 0.7; j.vx = 0; sonar("jefe") end
        elseif j.est == "aviso" then
            j.vx = 0
            if j.t <= 0 then j.est = "carga" end
        elseif j.est == "carga" then
            j.vx = j.dir * (190 + (fase2 and 40 or 0))
            if rnd() < 0.5 then particula(jc - j.dir * 20, j.y + j.h, -j.dir * 40, -20, 0.4, C.crema) end
        elseif j.est == "mareado" then
            j.vx = 0
            if j.t <= 0 then
                if fase2 and rnd() < 0.6 then j.est = "pisoton"; j.vy = -330; j.vx = max(-120, min(120, dx)); j.enAire = true
                else j.est = "camina"; j.t = 2 end
            end
        end
    elseif j.tipo == 2 then
        ---------------------------------------------- SIR TORNILLO
        if j.est == "camina" then
            j.escudo = true
            j.dir = dx > 0 and 1 or -1
            j.vx = j.dir * (28 + (fase2 and 12 or 0))
            if j.t <= 0 then j.est = "aviso"; j.t = 0.6; sonar("jefe") end
        elseif j.est == "aviso" then
            j.vx = 0
            if j.t <= 0 then j.est = "carga" end
        elseif j.est == "carga" then
            j.vx = j.dir * (200 + (fase2 and 40 or 0))
            if rnd() < 0.5 then particula(jc - j.dir * 10, j.y + j.h, -j.dir * 40, -20, 0.4, C.gris) end
        elseif j.est == "mareado" then
            j.escudo = false
            j.vx = 0
            if j.t <= 0 then j.est = "pisoton"; j.vy = -320; j.vx = max(-150, min(150, dx / 0.85)); j.enAire = true end
        end
    elseif j.tipo == 3 then
        ---------------------------------------------- BIGOTES BRONCO
        if j.est == "camina" then
            j.dir = dx > 0 and 1 or -1
            j.vx = (abs(dx) < 80) and (-j.dir * 40) or (j.dir * 40)
            if j.t <= 0 then
                local v = rnd()
                if v < 0.45 then j.est = "dispara"; j.t = 1.0; j.disparo = false
                elseif v < 0.8 then j.est = "barril"; j.t = 0.8; j.disparo = false
                else
                    j.est = "pisoton"; j.vy = -340; j.enAire = true
                    local mitad = (lo + hi) / 2
                    j.vx = max(-200, min(200, (mitad + ((jc < mitad) and 100 or -100) - jc) / 0.9))
                end
            end
        elseif j.est == "dispara" then
            j.vx = 0
            j.dir = dx > 0 and 1 or -1
            if j.t < 0.5 and not j.disparo then
                j.disparo = true
                local n = fase2 and 5 or 3
                local base = math.atan2((P.y + P.h / 2) - (j.y + 16), dx)
                for q = 1, n do
                    local a = base + (q - (n + 1) / 2) * 0.2
                    N.balas[#N.balas + 1] = {x = jc + j.dir * 14, y = j.y + 16, vx = cos(a) * 150, vy = sin(a) * 150, r = 2, tipo = "tapon", vida = 3}
                end
                sonar("bloqueo")
            end
            if j.t <= 0 then j.est = "camina"; j.t = fase2 and 1.0 or 1.5 end
        elseif j.est == "barril" then
            j.vx = 0
            j.dir = dx > 0 and 1 or -1
            if j.t < 0.4 and not j.disparo then
                j.disparo = true
                N.balas[#N.balas + 1] = {x = jc + j.dir * 14, y = j.y + 10, vx = j.dir * (110 + (fase2 and 30 or 0)), vy = -60, g = 760, r = 6, tipo = "barril", vida = 6}
                sonar("swish")
            end
            if j.t <= 0 then j.est = "camina"; j.t = 1.4 end
        end
    else
        ---------------------------------------------- DOCTOR TIC TAC (vuela)
        if j.est == "camina" then   -- flota arriba
            j.y = j.y + (j.baseY + sin(j.anim * 2) * 6 - j.y) * min(1, dt * 3)
            j.vx = max(-60, min(60, dx * 1.5)) * fac
            j.dir = dx > 0 and 1 or -1
            if j.t <= 0 then
                j.ciclo = j.ciclo % 4 + 1
                local sig = CICLO_DOCTOR[j.ciclo]
                j.est = sig
                if sig == "laser" then
                    j.t = 1.4; j.lx = px; j.lx2 = fase2 and (px + ((px > (lo + hi) / 2) and -70 or 70)) or nil; j.disparo = false
                elseif sig == "baja" then j.t = 3.2
                else j.t = 0.8; j.disparo = false end
            end
        elseif j.est == "laser" then
            j.vx = 0
            if j.t < 0.6 then
                if not j.disparo then j.disparo = true; sonar("laser"); N.temblor = 0.1 end
                if abs(px - j.lx) < 8 or (j.lx2 and abs(px - j.lx2) < 8) then herirJugador(1, px + 1) end
            end
            if j.t <= 0 then j.est = "camina"; j.t = fase2 and 1.6 or 2.2 end
        elseif j.est == "baja" then
            local obj = (j.t > 0.6) and (N.jefeY - j.h - 2) or j.baseY
            j.y = j.y + (obj - j.y) * min(1, dt * 4)
            j.vx = max(-40, min(40, dx)) * fac
            if j.t <= 0 then j.est = "camina"; j.t = 2 end
        elseif j.est == "robots" then
            j.vx = 0
            if not j.disparo then
                j.disparo = true
                local vivos = 0
                for _, e in ipairs(N.enem) do if not e.muere then vivos = vivos + 1 end end
                if vivos < 3 then
                    for q = -1, 1, 2 do
                        local e = nuevoEnemigo("camina", jc + q * 12 - 6, j.y + j.h)
                        e.vy = 0
                    end
                    sonar("portal")
                end
            end
            if j.t <= 0 then j.est = "camina"; j.t = 2 end
        end
        j.x = j.x + j.vx * dt
        if j.x < lo then j.x = lo elseif j.x + j.w > hi then j.x = hi - j.w end
    end
    -- fisica de los jefes que caminan
    if j.tipo ~= 4 then
        j.vy = min(j.vy + 760 * dt, 500)
        j.x = j.x + j.vx * dt * fac
        j.y = j.y + j.vy * dt
        if j.y + j.h >= N.jefeY then
            j.y = N.jefeY - j.h
            if j.vy > 0 and j.enAire then aterriza = true; j.enAire = false end
            j.vy = 0
        end
        j.pared = false
        if j.x < lo then j.x = lo; j.pared = true elseif j.x + j.w > hi then j.x = hi - j.w; j.pared = true end
        if j.est == "carga" and j.pared then
            j.est = "mareado"; j.t = (j.tipo == 2) and 1.8 or 1.7; j.vx = 0
            N.temblor = 0.35; sonar("pum")
            chispas(j.dir > 0 and hi or lo, j.y + j.h / 2, C.crema, 12, 90)
            if j.tipo == 1 then
                for q = 1, (fase2 and 5 or 3) do
                    N.balas[#N.balas + 1] = {x = lo + 20 + rnd() * (W - 40), y = -10 - q * 28, vx = 0, vy = 0, g = 280, r = 5, tipo = "roca", vida = 5}
                end
            end
        end
        if aterriza then
            N.temblor = 0.3; sonar("pum")
            if j.tipo ~= 3 or fase2 then ondas(j) end
            j.est = "camina"; j.t = (j.tipo == 2) and 2.2 or 1.6; j.vx = 0
        end
    end
    -- el ajolote le pega
    local bx, by, bw, bh = cajaAtaque()
    if bx and j.golpeId ~= P.golpeId and overlap(bx, by, bw, bh, j.x, j.y, j.w, j.h) then
        j.golpeId = P.golpeId
        golpearJefe(danoArma(), "normal", px)
    end
    -- te toca
    if N.jefe and not j.muere and overlap(P.x + 1, P.y + 2, P.w - 2, P.h - 2, j.x + 3, j.y + 3, j.w - 6, j.h - 3) then herirJugador(1, jc) end
end

-- =====================================================================
-- BALAS, PREMIOS Y OLEADAS
-- =====================================================================
function Z.actualizarBalas(dt)
    local f = (P.lento > 0) and 0.5 or 1
    local bx, by, bw, bh = cajaAtaque()
    for k = #N.balas, 1, -1 do
        local b = N.balas[k]
        b.vy = b.vy + (b.g or 0) * dt * f
        b.x = b.x + b.vx * dt * f
        b.y = b.y + b.vy * dt * f
        b.vida = b.vida - dt
        local quitar = b.vida <= 0 or b.y > H + 20 or b.x < camX - 40 or b.x > camX + W + 40
        local s = sueloEn(b.x)
        if b.tipo == "roca" or b.tipo == "bola" then
            if s and b.y + b.r >= s then quitar = true; chispas(b.x, s - 2, N.era.bala, 6, 60) end
        elseif b.tipo == "barril" then
            if s and b.y + b.r >= s then b.y = s - b.r; b.vy = 0 end
            b.rot = (b.rot or 0) + b.vx * dt * 0.15
            if N.lock and (b.x < N.lock[1] + 4 or b.x > N.lock[2] - 4) then quitar = true; chispas(b.x, b.y, C.cafe, 10, 70); sonar("golpe") end
        elseif b.tipo == "onda" then
            if rnd() < 0.5 then particula(b.x, b.y + 3, -b.vx * 0.1, -30, 0.25, C.crema) end
            if N.lock and (b.x < N.lock[1] or b.x > N.lock[2]) then quitar = true end
        elseif b.tipo == "tapon" then
            if s and b.y >= s then quitar = true end
        end
        if not quitar and overlap(P.x + 1, P.y + 2, P.w - 2, P.h - 2, b.x - b.r, b.y - b.r, b.r * 2, b.r * 2) then
            herirJugador(1, b.x)
            quitar = true
        end
        if not quitar and bx and b.tipo ~= "onda" and overlap(bx, by, bw, bh, b.x - b.r, b.y - b.r, b.r * 2, b.r * 2) then
            quitar = true
            chispas(b.x, b.y, C.amarillo, 6, 60); sonar("bloqueo")
            flotante("REBOTE!", b.x, b.y - 8, C.amarillo)
        end
        if quitar then table.remove(N.balas, k) end
    end
    -- las estrellas y la ola del equipo
    local j = N.jefe
    for k = #N.misBalas, 1, -1 do
        local b = N.misBalas[k]
        b.vida = b.vida - dt
        b.vy = b.vy + (b.g or 0) * dt
        b.x = b.x + b.vx * dt
        b.y = b.y + b.vy * dt
        if b.ola then
            local s = sueloEn(b.x)
            if s then b.y = s - b.hh end
            if rnd() < 0.7 then particula(b.x + rnd(-10, 10), b.y - b.hh + 2, rnd(-20, 20), -rnd(20, 60), 0.35, (rnd() < 0.5) and C.blanco or C.azulC, 200) end
        end
        local quitar = b.vida <= 0 or b.x < camX - 20 or b.x > camX + W + 20 or b.y < -30 or b.y > H + 10
        if not b.ola and not quitar and chocaSolido(b.x - 1, b.y - 1, 2, 2) then quitar = true; chispas(b.x, b.y, C.cian, 4, 40) end
        if not quitar then
            for _, e in ipairs(N.enem) do
                if not e.muere and overlap(b.x - b.hw, b.y - b.hh, b.hw * 2, b.hh * 2, e.x, e.y, e.w, e.h) and not (b.hits and b.hits[e]) then
                    golpear(e, b.dmg, (b.vx > 0 and 1 or -1) * 80)
                    if b.atraviesa then b.hits[e] = true else quitar = true; break end
                end
            end
        end
        if not quitar and j and not j.muere and N.jefeIntro <= 0 and overlap(b.x - b.hw, b.y - b.hh, b.hw * 2, b.hh * 2, j.x, j.y, j.w, j.h)
            and not (b.hits and b.hits[j]) then
            golpearJefe(b.dmg, b.atraviesa and "especial" or "estrella", b.x - b.vx * 0.05)
            if b.atraviesa then b.hits[j] = true else quitar = true end
        end
        if quitar then table.remove(N.misBalas, k) end
    end
end

local function tomarItem(tipo)
    if G.LG then G.LG.ganar("item_" .. tipo) end   -- (logros) reloj, burbuja y estrella
    if tipo == "corazon" then
        if P.cor < P.corMax then P.cor = P.cor + 1 end
        aviso("+1 CORAZON", 1.5, C.rojo); sonar("vida")
    elseif tipo == "reloj" then
        P.lento = 7; aviso("RELOJ LENTO: LOS ROBOTS VAN DESPACIO!", 2.2, C.azulC); sonar("portal")
    elseif tipo == "burbuja" then
        P.burbuja = 8; aviso("BURBUJA PROTECTORA!", 2, C.cian); sonar("vida")
    elseif tipo == "estrella" then
        P.energia = 100; aviso("ENERGIA LLENA: USA Y!", 2, C.amarillo); sonar("especial")
    end
    N.puntos = N.puntos + 50
end

function Z.actualizarPremios(dt)
    local pc = P.x + P.w / 2
    for k = #N.monedas, 1, -1 do
        local m = N.monedas[k]
        local quitar = false
        if N.fin and N.fin < 2.4 then
            -- ya gano: las monedas vuelan solas hacia el ajolote
            local dx, dy = pc - m.x, (P.y + 8) - m.y
            local d = max(1, sqrt(dx * dx + dy * dy))
            m.suelta = false
            m.x = m.x + dx / d * 220 * dt
            m.y = m.y + dy / d * 220 * dt
        elseif m.suelta then
            m.vy = m.vy + 500 * dt
            m.x = m.x + m.vx * dt
            m.y = m.y + m.vy * dt
            local s = sueloEn(m.x)
            if s and m.y > s - 4 and m.y < s + 8 then
                m.y = s - 4; m.vy = -m.vy * 0.35; m.vx = m.vx * 0.7
                if abs(m.vy) < 30 then m.vy = 0 end
            end
            if N.lock then m.x = max(N.lock[1] + 4, min(N.lock[2] - 4, m.x)) end
            m.t = m.t - dt
            if m.t <= 0 or m.y > H + 10 then quitar = true end
        end
        if not quitar and not P.muerto and abs(m.x - pc) < 9 and m.y > P.y - 6 and m.y < P.y + P.h + 4 then
            quitar = true
            D.monedas = D.monedas + 1
            N.monedasNivel = N.monedasNivel + 1
            N.puntos = N.puntos + 10
            sonar("moneda")
            particula(m.x, m.y, 0, -30, 0.3, C.oro)
        end
        if quitar then table.remove(N.monedas, k) end
    end
    for k = #N.items, 1, -1 do
        local it = N.items[k]
        if not P.muerto and abs(it.x - pc) < 10 and it.y + 10 > P.y and it.y < P.y + P.h + 2 then
            tomarItem(it.tipo)
            chispas(it.x, it.y + 4, C.amarillo, 10, 60)
            table.remove(N.items, k)
        end
    end
end

function Z.actualizarOleadas(dt)
    if N.fin then return end
    if not N.lock then
        for _, o in ipairs(N.oleadas) do
            if not o.hecha and P.x + P.w / 2 > o.x + W / 2 - 10 then
                N.lock = {o.x, o.x + W}; N.ola = o; o.t = 0.5
                aviso("PELEA!", 1.2, C.amarillo); sonar("cambio")
                break
            end
        end
        if not N.lock and not N.jefeVisto and P.x + P.w / 2 > N.jefeX + 60 then
            N.lock = {N.jefeX, N.largo}
            N.jefe = crearJefe(N.i); N.jefeIntro = 2.2; N.jefeVisto = true
            sonar("jefe")
            if Son.musica then Son.musica:setPitch(N.era.pitch * 1.08) end
        end
        -- los robots que pasean
        for k = #N.pendientes, 1, -1 do
            local p = N.pendientes[k]
            if p.x < camX + W + 20 then
                local e = nuevoEnemigo(p.tipo, p.x, 0)
                if p.tipo == "vuela" then e.y = 90 else e.y = (sueloEn(p.x + 6) or 200) - e.h end
                e.baseY = e.y
                table.remove(N.pendientes, k)
            end
        end
    elseif N.ola then
        local o = N.ola
        local vivos = 0
        for _, e in ipairs(N.enem) do if e.ola == o then vivos = vivos + 1 end end
        o.t = o.t - dt
        if o.salen < o.total and vivos < 2 + min(3, N.i) and o.t <= 0 then
            o.salen = o.salen + 1; o.t = 0.7
            local lado = (o.salen % 2 == 0) and 1 or -1
            local tipo = tipoAzar(nil, N.i)
            local x = (lado > 0) and (N.lock[2] + 2) or (N.lock[1] - 14)
            local e = nuevoEnemigo(tipo, x, 0)
            if tipo == "vuela" then e.y = 70 + rnd() * 30 else e.y = (sueloEn(x + 6) or 200) - e.h end
            e.baseY = e.y
            e.ola = o; e.dir = -lado
        elseif o.salen >= o.total and vivos == 0 then
            o.hecha = true; N.lock = nil; N.ola = nil
            N.puntos = N.puntos + 250
            N.sigue = 3
            aviso("MUY BIEN! SIGUE ADELANTE", 1.8, C.verde); sonar("vida")
        end
    end
end

function Z.actualizarCamara(dt, brusco)
    local obj = P.x + P.w / 2 - W / 2 + P.dir * 20
    local lo, hi = 0, N.largo - W
    if N.lock then lo, hi = N.lock[1], N.lock[2] - W end
    obj = max(lo, min(hi, obj))
    if brusco then camX = obj else camX = camX + (obj - camX) * min(1, dt * 6) end
end

-- =====================================================================
-- EMPEZAR Y TERMINAR UNA ERA
-- =====================================================================
local introT = 0
local function iniciarNivel(i)
    if G.LGX then G.LGX.herido = false end   -- (logros)
    crearNivel(i)
    resetJugador()
    P.x = 40
    P.y = (sueloEn(45) or 200) - P.h
    P.seguroX, P.seguroY = P.x, P.y
    limpiarParticulas()
    Z.pintarFondo(i)
    Z.actualizarCamara(0, true)
    estado = "intro"; introT = 0
    sonar("portal")
    if Son.musica then Son.musica:setPitch(ERAS[i].pitch) end
end

local function terminarNivel()
    estado = "nivelFin"; estadoT = 0
    local i = N.i
    N.primeraVez = not jefeVencido(i)
    D.jefes = D.jefes:sub(1, i - 1) .. "1" .. D.jefes:sub(i + 1)
    D.nivel = max(D.nivel, min(4, i + 1))
    N.puntos = N.puntos + 1000
    N.nuevoRecord = N.puntos > D.record
    D.record = max(D.record, N.puntos)
    guardarDatos()
    if G.LG then G.LGX.finEra() end   -- (logros)
end

local function armarTitulo()
    TITULO_OPS = {"JUGAR"}
    if D.hay then TITULO_OPS[#TITULO_OPS + 1] = "CONTINUAR" end
    TITULO_OPS[#TITULO_OPS + 1] = "HEROES"
    TITULO_OPS[#TITULO_OPS + 1] = "LOGROS"   -- (logros)
    TITULO_OPS[#TITULO_OPS + 1] = "SONIDO"
    TITULO_OPS[#TITULO_OPS + 1] = "SALIR"
    menu.titulo = min(menu.titulo, #TITULO_OPS)
end
local RECORD_TXT = ""
local function irTitulo()
    estado = "titulo"; estadoT = 0
    menu.confirmar = false
    armarTitulo()
    RECORD_TXT = "RECORD " .. num(D.record) .. "   MONEDAS " .. num(D.monedas) .. "   ERAS " .. erasVencidas() .. "/4"
    limpiarParticulas()
    if Son.musica then Son.musica:setPitch(1) end
end
local function irPortal(sel)
    estado = "portal"; estadoT = 0
    menu.portal = max(1, min(4, sel or D.nivel))
    limpiarParticulas()
    if Son.musica then Son.musica:setPitch(1) end
end
local function nuevaPartida()
    D.hay = true; D.nivel = 1; D.monedas = 0; D.corazones = 5; D.fuerza = 0; D.energia = 0; D.vidas = 3
    D.jefes = "0000"; D.ganado = false; D.heroe = 1
    guardarDatos()
    irPortal(1)
end

-- =====================================================================
-- ACTUALIZAR CADA PANTALLA
-- =====================================================================
function Z.actualizarJuego(dt)
    N.t = N.t + dt
    N.temblor = max(0, N.temblor - dt)
    N.sigue = max(0, N.sigue - dt)
    if estado == "intro" then
        introT = introT + dt
        P.anim = P.anim + dt
        if introT > 1.7 then estado = "juego"; aviso(ERAS[N.i].corto .. ": A LA CARGA!", 1.5, C.amarillo) end
        return
    end
    if IN.pres.start or IN.pres.atras then estado = "pausa"; menu.pausa = 1; sonar("menu"); return end
    if N.congela > 0 then N.congela = N.congela - dt; return end
    if P.muerto then
        P.muerto = P.muerto - dt
        P.anim = P.anim + dt
        P.vx = P.vx * 0.9
        P.vy = min(P.vy + 760 * dt, 420)
        mover(P, dt)
        if P.y > H then P.y = P.seguroY; P.x = P.seguroX; P.vy = 0 end
        if P.muerto <= 0 then
            if P.vidas > 0 then
                P.muerto = nil; P.cor = P.corMax; P.inv = 2; P.esp = 0; P.espTipo = nil
                aviso("VAMOS OTRA VEZ! VIDAS: " .. P.vidas, 2, C.verde)
                sonar("vida")
            else
                estado = "perdido"; estadoT = 0
                D.record = max(D.record, N.puntos)
                guardarDatos()
                return
            end
        end
    else
        Z.actualizarJugador(dt)
    end
    Z.actualizarEnemigos(dt)
    Z.actualizarJefe(dt)
    Z.actualizarBalas(dt)
    Z.actualizarPremios(dt)
    Z.actualizarOleadas(dt)
    Z.actualizarCamara(dt)
    if N.fin then
        N.fin = N.fin - dt
        if N.fin <= 0 then terminarNivel() end
    end
end

function Z.actualizarTitulo(dt)
    if IN.rep("arriba") then menu.titulo = (menu.titulo - 2) % #TITULO_OPS + 1; menu.confirmar = false; sonar("menu") end
    if IN.rep("abajo") then menu.titulo = menu.titulo % #TITULO_OPS + 1; menu.confirmar = false; sonar("menu") end
    if rnd() < 0.15 then
        local a = rnd() * pi * 2
        particula(160 + cos(a) * 20, 122 + sin(a) * 20, cos(a) * 60, sin(a) * 60, 0.8, ARCOIRIS[rnd(1, 4)])
    end
    if IN.pres.a or IN.pres.start then
        local op = TITULO_OPS[menu.titulo]
        sonar("menu")
        if op == "JUGAR" then
            if D.hay and not menu.confirmar then menu.confirmar = true
            else nuevaPartida() end
        elseif op == "CONTINUAR" then irPortal()
        elseif op == "HEROES" then estado = "heroes"; estadoT = 0; menu.heroe = D.heroe
        elseif op == "LOGROS" then G.LG.pantalla()   -- (logros)
        elseif op == "SONIDO" then D.sonido = not D.sonido; musicaSegunAjuste(); guardarDatos()
        elseif op == "SALIR" then guardarDatos(); love.event.quit() end
    end
    if atras() then menu.confirmar = false end
end

function Z.actualizarHeroes(dt)
    if IN.rep("izq") then menu.heroe = (menu.heroe - 2) % 4 + 1; estadoT = 0; sonar("cambio") end
    if IN.rep("der") then menu.heroe = menu.heroe % 4 + 1; estadoT = 0; sonar("cambio") end
    if IN.pres.a then estadoT = 0; sonar("swish") end
    if atras() then irTitulo(); sonar("menu") end
end

function Z.actualizarPortal(dt)
    if IN.rep("izq") then menu.portal = (menu.portal - 2) % 4 + 1; sonar("menu") end
    if IN.rep("der") then menu.portal = menu.portal % 4 + 1; sonar("menu") end
    if rnd() < 0.3 then
        local k = menu.portal
        particula(20 + (k - 1) * 76 + 32 + rnd(-20, 20), 90 + rnd(-30, 30), 0, -20, 0.6, ARCOIRIS[rnd(1, 4)])
    end
    if IN.pres.a or IN.pres.start then
        if menu.portal <= D.nivel then iniciarNivel(menu.portal)
        else sonar("error"); menu.msg = "PRIMERO SALVA LA ERA ANTERIOR"; menu.msgT = 2 end
    elseif IN.pres.x then estado = "tienda"; estadoT = 0; menu.tienda = 1; menu.msg = nil; sonar("menu")
    elseif atras() then irTitulo(); sonar("menu") end
end

function Z.actualizarTienda(dt)
    if IN.rep("arriba") then menu.tienda = (menu.tienda - 2) % #TIENDA + 1; sonar("menu") end
    if IN.rep("abajo") then menu.tienda = menu.tienda % #TIENDA + 1; sonar("menu") end
    if IN.pres.a then
        local it = TIENDA[menu.tienda]
        local nv = D[it.id] - it.base
        local precio = it.precios[nv + 1]
        if not precio then menu.msg = "YA ESTA AL MAXIMO"; sonar("error")
        elseif D.monedas < precio then menu.msg = "TE FALTAN MONEDAS"; sonar("error")
        else
            D.monedas = D.monedas - precio
            D[it.id] = D[it.id] + 1
            guardarDatos()
            menu.msg = "GRACIAS, NINJA!"; sonar("compra")
            chispas(160, 120, C.oro, 16, 90)
        end
        menu.msgT = 1.6
    end
    if atras() then irPortal(menu.portal); sonar("menu") end
end

-- local PAUSA_OPS = {"SEGUIR", "SALIR AL PORTAL"}   (antes)
-- local PAUSA_OPS = {"SEGUIR", "LOGROS", "SALIR AL PORTAL"}   -- (logros)   (antes)
local PAUSA_OPS = {"SEGUIR", "FORJA", "LOGROS", "SALIR AL PORTAL"}   -- (2.0) la FORJA
function Z.actualizarPausa(dt)
    -- if IN.rep("arriba") or IN.rep("abajo") then menu.pausa = 3 - menu.pausa; sonar("menu") end   (antes)
    -- (logros) ahora son 3 opciones
    if IN.rep("arriba") then menu.pausa = (menu.pausa - 2) % #PAUSA_OPS + 1; sonar("menu") end
    if IN.rep("abajo") then menu.pausa = menu.pausa % #PAUSA_OPS + 1; sonar("menu") end
    if IN.pres.start or atras() then estado = "juego"; sonar("menu"); return end
    if IN.pres.a then
        sonar("menu")
        -- if menu.pausa == 1 then estado = "juego"   (antes)
        -- else D.record = max(D.record, N.puntos); guardarDatos(); irPortal(N.i) end   (antes)
        local op = PAUSA_OPS[menu.pausa]   -- (logros) por nombre
        if op == "SEGUIR" then estado = "juego"
        elseif op == "LOGROS" then G.LG.pantalla()
        elseif op == "FORJA" then G.V4.FJ.pantalla()   -- (2.0)
        else D.record = max(D.record, N.puntos); guardarDatos(); irPortal(N.i) end
    end
end

-- =====================================================================
-- DIBUJAR EL JUEGO
-- =====================================================================
function Z.dibEnemigo(e, cx)
    local era = N.era
    if e.muere and floor(e.muere * 20) % 2 == 0 then return end
    FLASH = e.golpeT > 0.12
    local ojo = e.muere and C.gris or ((e.aviso > 0 or e.carga or e.picada) and C.rojo or era.ojo)
    lg.push(); lg.translate(floor(e.x + e.w / 2 - cx), floor(e.y + e.h)); lg.scale(e.dir, 1)
    if e.muere then lg.rotate(e.muere * 3 - 1.35) end
    if e.aviso > 0 then lg.translate(floor(sin(tiempo * 60)), 0) end
    if e.tipo == "camina" then
        local p = floor(e.anim * 8) % 2
        cj(era.ene2); rect(-5, -3 - p, 3, 3); rect(2, -3 - (1 - p), 3, 3)
        cj(era.ene1); rect(-6, -14, 12, 11)
        cj(C.crema); rect(-3, -11, 6, 6)
        if not FLASH then
            lg.push(); lg.translate(0, -8); lg.rotate(e.anim * 4)
            color(C.negro); rect(0, -0.5, 3, 1)
            lg.pop()
            color(C.negro); rect(0, -10, 1, 2)
        end
        cj(era.ene2); rect(-5, -18, 10, 5)
        cj(ojo); rect(1, -17, 3, 2)
        Z.dibSombrero(era.sombrero, -18, era.ene2)
    elseif e.tipo == "vuela" then
        cj(era.ene1); lg.circle("fill", 0, -6, 6)
        cj(C.crema); lg.circle("fill", 0, -6, 3.5)
        if not FLASH then color(C.negro); rect(0, -8, 1, 2); rect(0, -6, 2, 1) end
        cj(ojo); rect(3, -9, 2, 2)
        cj(C.gris); local pw = floor(abs(sin(e.anim * 30)) * 7) + 1; rect(-pw, -14, pw * 2, 1); rect(0, -13, 1, 2)
        cj(era.ene2); rect(-8, -7, 2, 3)
    else
        local p = floor(e.anim * 6) % 2
        cj(era.ene2); rect(-5, -3, 3, 3); rect(2, -3, 3, 3)
        cj(era.ene1); rect(-5, -15, 10, 12)
        cj(C.crema); rect(-3, -12, 5, 5)
        cj(era.ene2); rect(-4, -19, 8, 5)
        cj(ojo); rect(1, -18, 2, 2)
        -- brazo con la bola lista para lanzar
        if e.carga then
            cj(era.ene2); rect(-7, -20, 2, 7)
            cj(era.bala); lg.circle("fill", -6, -21, 3)
        else
            cj(era.ene2); rect(4, -11 + p, 4, 2)
        end
        Z.dibSombrero(era.sombrero, -19, era.ene2)
    end
    lg.pop()
    FLASH = false
    if e.vida < e.vmax and not e.muere then
        local x = floor(e.x - cx)
        lg.setColor(0, 0, 0, 0.6); rect(x, floor(e.y) - 5, e.w, 2)
        color(C.verde); rect(x, floor(e.y) - 5, floor(e.w * max(0, e.vida) / e.vmax), 2)
    end
end

-- ---------------------------------------------- dibujos de los jefes (pies al centro, mirando a la derecha)
function Z.dibRex(j)
    local verde, verdeO, verdeC = {0.36, 0.56, 0.42}, {0.24, 0.38, 0.3}, {0.6, 0.78, 0.55}
    local p = (abs(j.vx) > 1) and (floor(j.anim * 8) % 2) or 0
    cj(verdeO); rect(-14, -10 - p, 9, 10); rect(4, -10 - (1 - p), 9, 10)
    cj(C.crema); rect(-14, -1, 2, 1); rect(-10, -1, 2, 1); rect(4, -1, 2, 1); rect(8, -1, 2, 1)
    cj(verde); lg.polygon("fill", -18, -32, -40, -24, -42, -20, -18, -14)
    rect(-20, -34, 34, 24)
    cj(verdeC); rect(-12, -26, 20, 14)
    cj(verdeO)
    for k = 0, 3 do lg.polygon("fill", -18 + k * 8, -34, -14 + k * 8, -41, -10 + k * 8, -34) end
    cj(C.crema); lg.circle("fill", -2, -21, 6)
    if not FLASH then
        lg.push(); lg.translate(-2, -21); lg.rotate(j.anim * 6); color(C.negro); rect(0, -0.5, 5, 1); lg.pop()
        color(C.negro); rect(-2.5, -25, 1, 4)
    end
    local jo = (j.est == "aviso" or N.jefeIntro > 0) and 4 or 0
    cj(verde); rect(6, -46, 24, 13); rect(8, -33 + jo, 22, 4)
    cj(C.blanco); for k = 0, 4 do rect(10 + k * 4, -34, 2, 2); rect(11 + k * 4, -34 + jo, 2, 1) end
    cj(C.rojo); rect(22, -43, 4, 3)
    cj(verdeO); rect(20, -45, 8, 1); rect(14, -27, 6, 2); rect(19, -27, 1, 3)
    cj(C.gris); rect(-16, -31, 1, 1); rect(10, -31, 1, 1); rect(8, -44, 1, 1)
end
function Z.dibCaballero(j)
    local acero, aceroO = {0.66, 0.68, 0.76}, {0.42, 0.44, 0.52}
    local p = (abs(j.vx) > 1) and (floor(j.anim * 8) % 2) or 0
    cj(aceroO); rect(-6, -9 - p, 5, 9); rect(1, -9 - (1 - p), 5, 9)
    cj(acero); rect(-8, -26, 16, 17)
    cj(C.cafe); rect(-8, -12, 16, 2)
    cj(C.crema); lg.circle("fill", 0, -19, 4)
    if not FLASH then color(C.negro); rect(0, -22, 1, 3); rect(0, -19, 3, 1) end
    cj(acero); rect(-7, -36, 14, 11)
    cj(aceroO); rect(-7, -36, 14, 2)
    cj(C.negro); rect(-5, -32, 12, 2)
    cj(C.cian); rect(2, -32, 2, 1); rect(5, -32, 2, 1)
    cj(C.rojo); rect(-2, -40, 4, 4); rect(-6, -42, 6, 2)
    if j.est == "carga" or j.est == "aviso" then
        cj(C.cafeC); rect(4, -22, 26, 3)
        cj(C.rojo); lg.circle("fill", 31, -20.5, 3)    -- la lanza tiene la punta de goma
    end
    if j.escudo then
        cj(C.cafe); rect(8, -28, 6, 19)
        cj(C.oro); rect(8, -28, 6, 1); rect(8, -10, 6, 1); rect(8, -28, 1, 19); rect(13, -28, 1, 19)
        cj(C.gris); rect(10, -21, 3, 4)
    else
        cj(C.cafe); rect(-14, -8, 12, 5)
        cj(C.oro); rect(-14, -8, 12, 1)
    end
end
function Z.dibVaquero(j)
    local metal, cafe = {0.72, 0.62, 0.52}, {0.5, 0.3, 0.15}
    local p = (abs(j.vx) > 1) and (floor(j.anim * 8) % 2) or 0
    cj(cafe); rect(-6, -9 - p, 5, 9); rect(1, -9 - (1 - p), 5, 9)
    cj(C.cafeO); rect(-7, -2, 6, 2); rect(1, -2, 6, 2)
    cj(metal); rect(-7, -26, 14, 17)
    cj(C.cafe); rect(-7, -26, 4, 17); rect(3, -26, 4, 17)
    cj(C.rojo); rect(-6, -27, 12, 3); lg.polygon("fill", -6, -26, -10, -21, -4, -24)
    cj(metal); rect(-6, -36, 13, 10)
    cj(C.amarillo); rect(1, -33, 2, 2); rect(5, -33, 2, 2)
    cj(C.negro); rect(0, -29, 9, 2); rect(-1, -28, 2, 2); rect(8, -28, 2, 2)   -- los BIGOTES
    cj(cafe); rect(-11, -37, 23, 2); rect(-6, -43, 13, 6)
    cj(C.rojo); rect(-6, -39, 13, 1)
    cj(C.gris); rect(6, -20, 10, 3)
    cj(C.corcho); rect(16, -20, 2, 3)
end
function Z.dibDoctor(j)
    lg.setColor(0.4, 0.95, 1, 0.3 + sin(tiempo * 20) * 0.1); rect(-10, -2, 20, 3)
    cj({0.32, 0.2, 0.5}); lg.ellipse("fill", 0, -8, 23, 6)
    cj({0.52, 0.36, 0.78}); lg.ellipse("fill", 0, -10, 21, 4)
    for k = 0, 5 do
        if (floor(tiempo * 6) + k) % 3 == 0 then color(ARCOIRIS[k % 4 + 1]) else color(C.oscuro) end
        rect(-18 + k * 7, -8, 2, 2)
    end
    cj(C.amarillo); lg.circle("fill", -5, -23, 2); lg.circle("fill", 5, -23, 2)
    cj(C.crema); lg.circle("fill", 0, -17, 6)
    if not FLASH then
        lg.push(); lg.translate(0, -17); lg.rotate(tiempo * 4); color(C.negro); rect(0, -0.5, 4, 1); lg.pop()
        color(C.negro); rect(-4, -21, 3, 1); rect(2, -21, 3, 1)
        color(C.rojo); rect(-3, -19, 2, 1); rect(2, -19, 2, 1)
        color(C.gris); rect(-4, -14, 8, 1)
    end
    lg.setColor(0.6, 0.9, 1, 0.3); lg.ellipse("fill", 0, -16, 12, 9)
end
function Z.dibJefe(j, cx)
    if j.tipo == 4 and j.est == "laser" then
        local suelo = N.jefeY
        for q = 1, 2 do
            local lx = (q == 1) and j.lx or j.lx2
            if lx then
                local x = floor(lx - cx)
                local y0 = floor(j.y + j.h)
                if j.t > 0.6 then
                    if floor(tiempo * 12) % 2 == 0 then
                        lg.setColor(1, 0.3, 0.4, 0.6)
                        for yy = y0, suelo, 8 do rect(x - 1, yy, 3, 4) end
                    end
                else
                    lg.setColor(1, 0.4, 0.85, 0.8); rect(x - 5, y0, 10, suelo - y0)
                    lg.setColor(1, 1, 1, 0.9); rect(x - 2, y0, 4, suelo - y0)
                    if rnd() < 0.5 then particula(lx + rnd(-6, 6), suelo - 2, rnd(-40, 40), -rnd(20, 60), 0.3, C.rosa) end
                end
            end
        end
    end
    FLASH = j.golpeT > 0.04 or (j.muere and floor(j.muere * 12) % 2 == 0)
    local sh = (j.est == "aviso") and floor(sin(tiempo * 60) * 2) or 0
    lg.push(); lg.translate(floor(j.x + j.w / 2 - cx) + sh, floor(j.y + j.h)); lg.scale(j.dir, 1)
    if j.tipo == 1 then Z.dibRex(j) elseif j.tipo == 2 then Z.dibCaballero(j) elseif j.tipo == 3 then Z.dibVaquero(j) else Z.dibDoctor(j) end
    lg.pop()
    FLASH = false
    if j.est == "mareado" and not j.muere then
        for k = 0, 2 do
            local a = tiempo * 6 + k * 2.1
            Z.dibEstrella(j.x + j.w / 2 - cx + cos(a) * 10, j.y - 6 + sin(a) * 3, 0, C.amarillo, 1, 0.5)
        end
    end
end

function Z.dibBalas(cx)
    for _, b in ipairs(N.balas) do
        local x, y = floor(b.x - cx), floor(b.y)
        if b.tipo == "roca" then
            local s = sueloEn(b.x)
            if s then lg.setColor(0, 0, 0, 0.35); lg.ellipse("fill", x, s, 6, 2) end
            color(N.era.bala); lg.circle("fill", x, y, b.r)
            lg.setColor(0.4, 0.3, 0.25); rect(x - 2, y + 1, 3, 2)
        elseif b.tipo == "bola" then
            color(N.era.bala); lg.circle("fill", x, y, b.r)
            lg.setColor(1, 1, 1, 0.6); rect(x - 1, y - 2, 1, 1)
        elseif b.tipo == "tapon" then
            color(C.corcho); rect(x - 2, y - 1, 4, 3)
            color(C.cafe); rect(x - 2, y - 1, 1, 3)
        elseif b.tipo == "barril" then
            color(C.cafe); lg.circle("fill", x, y, b.r)
            lg.push(); lg.translate(x, y); lg.rotate(b.rot or 0)
            color(C.cafeO); rect(-6, -1, 12, 2); rect(-1, -6, 2, 12)
            lg.pop()
        elseif b.tipo == "onda" then
            color(C.crema, 0.8); rect(x - 4, y - 2, 8, 5); rect(x - 2, y - 6, 4, 4)
            color(N.era.borde); rect(x - 5, y + 2, 10, 1)
        end
    end
    for _, b in ipairs(N.misBalas) do
        local x, y = floor(b.x - cx), floor(b.y)
        if b.ola then
            local d = b.vx > 0 and 1 or -1
            lg.setColor(0.3, 0.6, 1, 0.85); rect(x - b.hw, y - b.hh + 8, b.hw * 2, b.hh * 2 - 8)
            lg.setColor(0.55, 0.85, 1, 0.9); rect(x - b.hw + 2, y - b.hh + 3, b.hw * 2 - 4, 6)
            color(C.blanco); rect(x - b.hw + 4, y - b.hh + 2, b.hw * 2 - 8, 2); rect(x + d * (b.hw - 4), y - b.hh, 3, 3)
        else
            Z.dibEstrella(x, y, tiempo * 20, b.grande and C.amarillo or C.cian, 1, b.grande and 1 or 0.8)
        end
    end
end

function Z.dibItem(it, cx)
    local x, y = floor(it.x - cx), floor(it.y + sin(tiempo * 4 + it.x) * 2)
    if it.tipo == "corazon" then Z.dibCorazon(x - 3, y, true)
    elseif it.tipo == "reloj" then
        color(C.azul); lg.circle("fill", x, y + 3, 5)
        color(C.crema); lg.circle("fill", x, y + 3, 3.5)
        color(C.negro); rect(x, y + 1, 1, 3); rect(x, y + 3, 2, 1)
    elseif it.tipo == "burbuja" then
        lg.setColor(0.5, 0.9, 1, 0.5); lg.circle("fill", x, y + 3, 5)
        lg.setColor(1, 1, 1, 0.9); rect(x - 3, y, 2, 2)
    elseif it.tipo == "estrella" then
        Z.dibEstrella(x, y + 3, tiempo * 3, C.amarillo, 1, 1)
    end
end

function Z.dibPremios(cx)
    for _, m in ipairs(N.monedas) do
        if m.x > cx - 8 and m.x < cx + W + 8 and not (m.suelta and m.t < 2 and floor(m.t * 10) % 2 == 0) then
            Z.dibMoneda(floor(m.x - cx), floor(m.y), tiempo + m.x * 0.05)
        end
    end
    for _, it in ipairs(N.items) do
        if it.x > cx - 10 and it.x < cx + W + 10 then Z.dibItem(it, cx) end
    end
end

function Z.dibJugador(cx)
    local k = P.heroe
    local x, y = P.x + P.w / 2 - cx, P.y + P.h
    if P.muerto then
        Z.dibAjolote(k, x, y, P.dir, P.anim, "golpeado")
        for q = 0, 2 do
            local a = tiempo * 5 + q * 2.1
            color(C.amarillo); rect(floor(x + cos(a) * 8), floor(y - 25 + sin(a) * 2), 2, 2)
        end
        return
    end
    if P.burbuja > 0 then
        lg.setColor(0.5, 0.9, 1, 0.3 + sin(tiempo * 8) * 0.1); lg.circle("fill", floor(x), floor(y - 10), 16)
        lg.setColor(1, 1, 1, 0.6); rect(floor(x) - 8, floor(y) - 21, 3, 2)
    end
    if P.inv > 0 and P.esp <= 0 and P.desliz <= 0 and floor(P.inv * 14) % 2 == 0 then return end
    local pose = "quieto"
    if P.esp > 0 then pose = "especial"
    elseif P.ataque > 0 then pose = "ataca"
    elseif not P.suelo or P.desliz > 0 then pose = "salta"
    elseif abs(P.vx) > 15 then pose = "corre" end
    if P.espTipo == "torbellino" then
        for q = 1, 3 do Z.dibAjolote(k, x - P.dir * q * 9, y, P.dir, P.anim, "especial", 1, nil, nil, 0.4 - q * 0.1) end
    end
    local at = (P.ataque > 0) and (1 - P.ataque / P.ataqueDur) or 0
    Z.dibAjolote(k, x, y, P.dir, P.anim, pose, 1, at, P.combo)
    if P.espTipo == "giro" then
        for q = 0, 7 do
            local a = P.anim * 18 + q * pi / 4
            if q % 2 == 0 then lg.setColor(1, 1, 1, 0.75) else color(HEROES[1].col, 0.75) end
            rect(floor(x + cos(a) * 26) - 1, floor(y - 9 + sin(a) * 15) - 1, 3, 3)
        end
    end
end

function Z.dibHud()
    lg.setColor(0, 0, 0, 0.55); rect(0, 0, W, 16)
    local h = heroe()
    Z.dibCabeza(P.heroe, 2, 3)
    texto(h.nombre, 17, 2, 1, h.col)
    texto(txtNum("VIDAS ", P.vidas), 17, 9, 1, C.crema)
    for q = 1, P.corMax do Z.dibCorazon(64 + (q - 1) * 8, 1, q <= P.cor) end
    -- energia para el poder Y
    lg.setColor(0.2, 0.15, 0.3); rect(64, 10, 64, 4)
    if P.energia >= 50 then color(ARCOIRIS[floor(tiempo * 8) % 4 + 1]) else color(C.amarillo) end
    rect(64, 10, floor(64 * P.energia / 100), 4)
    color(C.blanco); rect(96, 9, 1, 6)
    if P.energia >= 50 and floor(tiempo * 4) % 2 == 0 then texto("Y!", 131, 9, 1, C.amarillo) end
    Z.dibMoneda(150, 6, tiempo)
    texto(num(D.monedas), 156, 4, 1, C.oro)
    local pts = num(N.puntos)
    texto(pts, W - 3 - textoAncho(pts), 2, 1, C.blanco)
    texto(N.era.corto, W - 3 - textoAncho(N.era.corto), 9, 1, C.cian)
    -- el equipo abajo (L/R para cambiar)
    lg.setColor(0, 0, 0, 0.45); rect(0, H - 13, 76, 13)
    texto("L", 2, H - 9, 1, C.gris)
    for q = 1, 4 do
        local x = 7 + (q - 1) * 16
        if q == P.heroe then color(C.blanco); rect(x - 1, H - 12, 15, 11) end
        Z.dibCabeza(q, x, H - 11)
    end
    texto("R", 71, H - 9, 1, C.gris)
    if P.lento > 0 then texto(txtNum("LENTO ", math.ceil(P.lento)), 82, H - 9, 1, C.azulC) end
    if P.burbuja > 0 then texto(txtNum("BURBUJA ", math.ceil(P.burbuja)), 130, H - 9, 1, C.cian) end
end

function Z.dibPortalGiro(cx, cy, r, t, alfa)
    alfa = alfa or 1
    lg.setColor(0.4, 0.9, 1, 0.18 * alfa); lg.circle("fill", cx, cy, r)
    lg.setColor(0.8, 0.5, 1, 0.22 * alfa); lg.circle("fill", cx, cy, r * 0.65)
    lg.setColor(1, 1, 1, 0.3 * alfa); lg.circle("fill", cx, cy, r * 0.3)
    for anillo = 1, 4 do
        local rr = r * anillo / 4
        local n = 6 + anillo * 3
        local sentido = (anillo % 2 == 0) and 1 or -1
        color(ARCOIRIS[anillo], alfa)
        for q = 0, n - 1 do
            local a = q / n * pi * 2 + t * sentido * (1.6 - anillo * 0.2)
            rect(floor(cx + cos(a) * rr) - 1, floor(cy + sin(a) * rr) - 1, 2, 2)
        end
    end
end

function Z.dibujarJuego()
    local cx = floor(camX)
    local sx, sy = 0, 0
    if N.temblor > 0 then sx = floor(sin(tiempo * 70) * 2); sy = floor(cos(tiempo * 60) * 2) end
    lg.push(); lg.translate(sx, sy)
    Z.dibFondo(cx)
    Z.dibSuelo(cx)
    Z.dibPremios(cx)
    for _, e in ipairs(N.enem) do Z.dibEnemigo(e, cx) end
    if N.jefe then Z.dibJefe(N.jefe, cx) end
    if estado == "intro" then
        local r = (introT < 1.2) and min(1, introT * 2) * 22 or max(0, 22 - (introT - 1.2) * 50)
        Z.dibPortalGiro(P.x + P.w / 2 - cx, P.y + 2, r, tiempo * 3)
        if introT > 0.5 then Z.dibJugador(cx) end
    else
        Z.dibJugador(cx)
    end
    Z.dibBalas(cx)
    Z.dibParticulas(cx)
    Z.dibFlotantes(cx)
    lg.pop()
    Z.dibHud()
    -- barra del jefe
    local j = N.jefe
    if j then
        panel(60, 18, W - 120, 13, C.rojo, C.panel, 0.9)
        textoCentro(N.era.jefe, 20, 1, C.crema)
        lg.setColor(0.25, 0.1, 0.15); rect(63, 27, W - 126, 2)
        color(C.rojo); rect(63, 27, floor((W - 126) * max(0, j.vida) / j.vmax), 2)
    end
    if N.jefeIntro > 0 and j then
        lg.setColor(0, 0, 0, 0.5); rect(0, 84, W, 40)
        textoSombraCentro("JEFE", 88, 2, C.rojo)
        textoSombraCentro(N.era.jefe, 104, 2, C.amarillo)
    end
    if estado == "intro" then
        lg.setColor(0, 0, 0, 0.55); rect(0, 64, W, 56)
        textoSombraCentro("ERA " .. N.i, 70, 2, C.cian)
        textoEquipo(N.era.nombre, 86, 2, true)
        textoCentro("JEFE: " .. N.era.jefe, 106, 1, C.crema)
    end
    if N.sigue > 0 and floor(tiempo * 4) % 2 == 0 then
        texto("SIGUE", W - 34, 110, 1, C.verde); texto(">", W - 12, 104, 3, C.verde)
    end
    if Fx.aviso and estado ~= "intro" then
        local w = textoAncho(Fx.aviso) + 8
        lg.setColor(0, 0, 0, 0.55); rect((W - w) / 2, 37, w, 11)
        textoCentro(Fx.aviso, 40, 1, Fx.avisoC)
    end
end

-- ---------------------------------------------- pantallas de encima
function Z.dibPausa()
    lg.setColor(0, 0, 0, 0.55); rect(0, 0, W, H)
    -- panel(60, 40, 200, 150, C.cian, C.panel, 0.96)   (antes)
    -- textoEquipo("PAUSA", 50, 3, true)   (antes)
    panel(52, 34, 216, 156, C.cian, C.panel, 0.96)   -- (2.0) mas lugar: FORJA y los controles nuevos
    textoEquipo("PAUSA", 42, 3, true)
    for q, op in ipairs(PAUSA_OPS) do
        local sel = q == menu.pausa
        local t = op
        if op == "LOGROS" then t = G.LG.textoMenu() end   -- (logros)
        -- local y = 78 + (q - 1) * 18   (antes)
        -- panel(90, y, 140, 14, sel and C.amarillo or C.oscuro, sel and C.oscuro or C.panel2, 0.95)   (antes)
        if op == "FORJA" then t = G.V4.FJ.textoMenu() end   -- (2.0) "FORJA !" si ya puedes fabricar algo
        -- local y = 74 + (q - 1) * 15   -- (logros) 3 opciones: un poco mas juntas   (antes)
        local y = 64 + (q - 1) * 14   -- (2.0) 4 opciones
        panel(90, y, 140, 13, sel and C.amarillo or C.oscuro, sel and C.oscuro or C.panel2, 0.95)
        if sel then
            local b = floor(tiempo * 4) % 2
            -- texto(">", 95 + b, y + 5, 1, C.amarillo); texto("<", 222 - b, y + 5, 1, C.amarillo)   (antes)
            texto(">", 95 + b, y + 4, 1, C.amarillo); texto("<", 222 - b, y + 4, 1, C.amarillo)
        end
        -- textoCentro(op, y + 5, 1, sel and C.amarillo or C.blanco)   (antes)
        textoCentro(t, y + 4, 1, sel and C.amarillo or C.blanco)
    end
    -- (2.0) los mismos renglones un poco mas juntos (antes: y = 124, 134, 144, 154 y los botones en 174)
    textoCentro("A SALTAR   B ATACAR", 124, 1, C.crema)
    textoCentro("X DESLIZARSE   Y PODER", 133, 1, C.crema)
    textoCentro("L Y R: CAMBIAR DE AJOLOTE", 142, 1, C.crema)
    textoCentro("ABAJO + A: BAJAR DE UNA TABLA", 151, 1, C.gris)
    textoCentro("ABAJO+X: BLOQUE   ARRIBA+X: TORRETA", 160, 1, G.V4.ENG)
    textoCentro("ABAJO+B: BOMBA   ABAJO+Y: RELOJ", 168, 1, G.V4.ENG)
    botones(BOT_PAUSA, 179)
    G.V4.dibujarAviso(197)   -- EVENTO DOOMSDAY: QUEDAN N DIAS
end

function Z.dibNivelFin()
    lg.setColor(0, 0, 0, 0.55); rect(0, 0, W, H)
    panel(40, 44, 240, 150, C.amarillo, C.panel, 0.96)
    textoEquipo("ERA SALVADA!", 54, 3, true)
    textoCentro(N.era.nombre, 80, 1, C.cian)
    textoCentro(N.era.jefe .. " SE QUEDO SIN CUERDA", 92, 1, C.crema)
    Z.dibMoneda(118, 110, tiempo)
    texto(txtNum("MONEDAS +", N.monedasNivel), 126, 108, 1, C.oro)
    textoCentro(txtNum("PUNTOS ", N.puntos), 122, 1, C.blanco)
    if N.nuevoRecord and floor(tiempo * 3) % 2 == 0 then textoCentro("NUEVO RECORD!", 134, 1, C.amarillo) end
    if N.primeraVez and N.i < 4 then textoCentro("SE ABRIO LA ERA " .. (N.i + 1) .. ": " .. ERAS[N.i + 1].corto, 148, 1, C.verde) end
    for q = 1, 4 do
        Z.dibAjolote(q, 100 + (q - 1) * 40, 186 - floor(abs(sin(tiempo * 6 + q)) * 6), 1, tiempo + q, "salta")
    end
    if estadoT > 1 then botones(BOT_SEGUIR, 200) end
end

function Z.dibPerdido()
    lg.setColor(0, 0, 0, 0.6); rect(0, 0, W, H)
    panel(50, 60, 220, 110, C.rojo, C.panel, 0.96)
    textoSombraCentro("SE ACABARON LAS VIDAS", 72, 1, C.rojo)
    textoCentro("NO PASA NADA, NINJA:", 90, 1, C.crema)
    textoCentro("TUS MONEDAS SE GUARDARON", 100, 1, C.oro)
    textoCentro("COMPRA MEJORAS EN LA TIENDA", 110, 1, C.crema)
    textoCentro("E INTENTALO OTRA VEZ!", 120, 1, C.crema)
    Z.dibAjolote(P.heroe, 160, 158, 1, tiempo, "golpeado", 1)
    if estadoT > 1 then botones(BOT_PERDIDO, 178) end
end

-- =====================================================================
-- DIBUJAR LOS MENUS
-- =====================================================================
local ESTR = {}
local function fondoMorado()
    for k = 0, 23 do lg.setColor(0.08 + k * 0.008, 0.04 + k * 0.004, 0.18 + k * 0.012); rect(0, k * 10, W, 10) end
    for _, s in ipairs(ESTR) do
        local x = (s.x - tiempo * s.v) % W
        lg.setColor(1, 1, 1, s.a); rect(floor(x), s.y, 1, 1)
    end
end

local TITULO_POS = {{36, 1}, {72, 1}, {250, -1}, {286, -1}}
function Z.dibujarTitulo()
    fondoMorado()
    Z.dibPortalGiro(160, 122, 70, tiempo)
    Z.dibParticulas(0)
    -- piso del dojo
    lg.setColor(0.35, 0.2, 0.15); rect(0, 192, W, 48)
    lg.setColor(0.5, 0.32, 0.2); rect(0, 192, W, 2)
    lg.setColor(0.28, 0.16, 0.12); for x = 0, W, 24 do rect(x, 194, 1, 46) end
    -- los 4 ajolotes, dos de cada lado
    local quien = floor(tiempo / 1.2) % 4 + 1
    local at = (tiempo % 1.2) / 0.35
    local POS = TITULO_POS
    for q = 1, 4 do
        local ataca = q == quien and at < 1
        Z.dibAjolote(q, POS[q][1], 192, POS[q][2], tiempo + q * 0.7, ataca and "ataca" or "quieto", 2, ataca and at or 0, 1)
        if ataca and q == 3 and at > 0.5 then Z.dibEstrella(POS[q][1] - 20 - at * 30, 168, tiempo * 20, C.cian, 1, 1) end
    end
    -- logo
    textoEquipo("NINJAS", 8, 5, true)
    textoEquipo("DEL TIEMPO", 38, 3, true)
    lg.setColor(0, 0, 0, 0.5); rect(70, 58, 180, 9)
    textoCentro("4 AJOLOTES NINJA CONTRA EL RELOJ", 60, 1, C.crema)
    -- opciones
    for q, op in ipairs(TITULO_OPS) do
        local sel = q == menu.titulo
        local t = op
        if op == "SONIDO" then t = D.sonido and "SONIDO: SI" or "SONIDO: NO" end
        if op == "JUGAR" and sel and menu.confirmar then t = "SEGURO? A OTRA VEZ" end
        if op == "LOGROS" then t = G.LG.textoMenu() end   -- (logros) "LOGROS  120 PM"
        -- local y = 76 + (q - 1) * 21   (antes)
        -- panel(104, y, 112, 16, sel and C.amarillo or C.oscuro, sel and C.oscuro or C.panel, 0.95)   (antes)
        -- (logros) hasta 6 opciones: un poco mas juntas para que no tapen el RECORD
        -- local y = 75 + (q - 1) * 17   (antes)
        if op == "FORJA" then t = G.V4.FJ.textoMenu() end   -- (2.0)
        local y = 72 + (q - 1) * 15   -- (2.0) hasta 7 opciones
        panel(104, y, 112, 14, sel and C.amarillo or C.oscuro, sel and C.oscuro or C.panel, 0.95)
        if sel then
            local b = floor(tiempo * 4) % 2
            -- texto(">", 109 + b, y + 6, 1, C.amarillo); texto("<", 208 - b, y + 6, 1, C.amarillo)   (antes)
            texto(">", 109 + b, y + 5, 1, C.amarillo); texto("<", 208 - b, y + 5, 1, C.amarillo)
        end
        -- textoCentro(t, y + 6, 1, sel and C.amarillo or C.blanco)   (antes)
        textoCentro(t, y + 5, 1, sel and C.amarillo or C.blanco)
    end
    if menu.confirmar then textoCentro("EMPIEZAS DESDE LA ERA 1", 180, 1, C.rojo) end
    -- lg.setColor(0, 0, 0, 0.65); rect(0, 203, W, 11)   (antes)
    -- textoCentro(RECORD_TXT, 206, 1, C.amarillo)   (antes)
    lg.setColor(0, 0, 0, 0.65); rect(0, 197, W, 11)   -- (2.0) mas arriba: abajo va el aviso del evento
    textoCentro(RECORD_TXT, 200, 1, C.amarillo)
    G.V4.dibujarAviso(212)
    botones(BOT_TITULO, 224)
    texto(VERSION, W - 19, 3, 1, C.negro, 0.7); texto(VERSION, W - 20, 2, 1, C.cian)
end

function Z.dibujarHeroes()
    fondoMorado()
    local k = menu.heroe
    local h = HEROES[k]
    textoEquipo("LOS HEROES", 8, 3, true)
    -- el heroe grande en su portal
    Z.dibPortalGiro(78, 120, 48, tiempo, 0.8)
    lg.setColor(0.35, 0.2, 0.15); rect(28, 186, 100, 6)
    lg.setColor(0.5, 0.32, 0.2); rect(28, 186, 100, 1)
    local at = estadoT % 2
    local pose, prog = "quieto", 0
    if at < 0.4 then pose = "ataca"; prog = at / 0.4 elseif at > 1.3 and at < 1.75 then pose = "especial" end
    Z.dibAjolote(k, 78, 186, 1, tiempo, pose, 4, prog, 1 + floor(estadoT / 2) % 3)
    -- la ficha
    panel(146, 34, 166, 152, h.col, C.panel, 0.95)
    texto(h.nombre, 154, 42, 2, h.col)
    texto("ARMA:", 154, 60, 1, C.gris); texto(h.arma, 154, 68, 1, C.blanco)
    texto("PODER (Y):", 154, 80, 1, C.gris); texto(h.poder, 154, 88, 1, C.amarillo)
    texto("ESPECIAL:", 154, 100, 1, C.gris); texto(h.habil, 154, 108, 1, C.cian)
    local lineas = envolver(h.cuento, 150)
    for q, l in ipairs(lineas) do texto(l, 154, 122 + (q - 1) * 9, 1, C.crema) end
    -- los 4 abajo
    for q = 1, 4 do
        local x = 200 + (q - 1) * 26
        if q == k then color(C.blanco); rect(x - 2, 192, 17, 12) end
        Z.dibCabeza(q, x, 194)
    end
    local b = floor(tiempo * 4) % 2
    texto("<", 186 - b, 196, 1, C.amarillo); texto(">", 304 + b, 196, 1, C.amarillo)
    botones(BOT_HEROES, 222)
end

function Z.dibEraIcono(k, cx, cy, gris)
    local function c(col) if gris then lg.setColor(0.3, 0.28, 0.36) else color(col) end end
    if k == 1 then
        c({0.5, 0.3, 0.32}); lg.polygon("fill", cx - 24, cy + 14, cx - 10, cy - 10, cx - 4, cy - 10, cx + 8, cy + 14)
        c({1, 0.45, 0.2}); rect(cx - 10, cy - 10, 6, 2)
        c({0.4, 0.62, 0.36}); lg.ellipse("fill", cx + 10, cy + 6, 9, 5); rect(cx + 14, cy - 8, 3, 12); rect(cx + 14, cy - 10, 7, 3)
        rect(cx + 5, cy + 9, 2, 5); rect(cx + 13, cy + 9, 2, 5)
    elseif k == 2 then
        c({0.45, 0.45, 0.6}); rect(cx - 10, cy - 12, 20, 26)
        for q = 0, 2 do rect(cx - 10 + q * 8, cy - 16, 5, 4) end
        c({1, 0.85, 0.4}); rect(cx - 2, cy - 4, 4, 6)
        c({0.8, 0.25, 0.3}); rect(cx + 6, cy - 26, 1, 10); rect(cx + 7, cy - 26, 7, 4)
    elseif k == 3 then
        c({1, 0.85, 0.5}); lg.circle("fill", cx + 12, cy - 10, 7)
        c({0.3, 0.62, 0.32}); rect(cx - 6, cy - 12, 6, 26); rect(cx - 12, cy - 4, 6, 3); rect(cx - 12, cy - 10, 3, 8)
        rect(cx, cy, 6, 3); rect(cx + 3, cy - 6, 3, 8)
    else
        c({0.2, 0.14, 0.38}); rect(cx - 20, cy - 6, 12, 20); rect(cx - 6, cy - 18, 12, 32); rect(cx + 8, cy - 10, 12, 24)
        c({0.4, 0.95, 1}); for q = 0, 3 do rect(cx - 3, cy - 14 + q * 7, 6, 2) end
        c({1, 0.45, 0.85}); rect(cx - 17, cy - 2, 6, 2); rect(cx + 11, cy - 4, 6, 2)
    end
end

function Z.dibujarPortal()
    fondoMorado()
    textoEquipo("PORTAL DEL TIEMPO", 8, 2, true)
    textoCentro("ELIGE A QUE ERA VIAJAR", 24, 1, C.crema)
    for k = 1, 4 do
        local x, y, w, h = 20 + (k - 1) * 76, 36, 64, 96
        local abierto = k <= D.nivel
        local sel = k == menu.portal
        local salto = sel and floor(abs(sin(tiempo * 5)) * 3) or 0
        y = y - salto
        panel(x, y, w, h, sel and C.amarillo or C.panel2, C.oscuro, 0.95)
        if abierto then
            Z.dibPortalGiro(x + 32, y + 40, sel and 28 or 22, tiempo * (sel and 2 or 0.6), sel and 1 or 0.6)
            Z.dibEraIcono(k, x + 32, y + 44, false)
        else
            Z.dibEraIcono(k, x + 32, y + 44, true)
            texto("?", x + 26, y + 30, 3, C.gris)
        end
        if jefeVencido(k) then
            Z.dibEstrella(x + w - 8, y + 8, tiempo * 2, C.amarillo, 1, 1)
            textoCentroEn("LISTO", x + 32, y + h - 10, 1, C.verde)
        elseif not abierto then
            textoCentroEn("CERRADO", x + 32, y + h - 10, 1, C.gris)
        end
        textoCentroEn(txtNum("ERA ", k), x + 32, y + h + 4, 1, sel and C.amarillo or C.crema)
    end
    local e = ERAS[menu.portal]
    panel(30, 148, 260, 40, C.cian, C.panel, 0.92)
    if menu.portal <= D.nivel then
        textoCentro(e.nombre, 154, 1, C.amarillo)
        textoCentro("EPOCA: " .. e.corto, 164, 1, C.crema)
        textoCentro("JEFE: " .. e.jefe, 174, 1, C.rojo)
    else
        textoCentro("ESTA ERA ESTA CERRADA", 158, 1, C.gris)
        textoCentro("PRIMERO SALVA LA ERA " .. (menu.portal - 1), 170, 1, C.crema)
    end
    Z.dibMoneda(118, 200, tiempo)
    texto(txtNum("MONEDAS ", D.monedas), 126, 198, 1, C.oro)
    if menu.msg and menu.msgT > 0 then textoCentro(menu.msg, 210, 1, C.rojo) end
    botones(BOT_PORTAL, 224)
    Z.dibParticulas(0)
end

function Z.dibCaracol(x, y)
    local bob = floor(sin(tiempo * 2) * 1.5)
    lg.setColor(0.75, 0.9, 0.6); rect(x - 22, y - 6, 40, 6); rect(x + 12, y - 22 + bob, 8, 18)
    lg.setColor(0.6, 0.78, 0.5); rect(x - 22, y - 2, 40, 2)
    lg.setColor(0.75, 0.9, 0.6); rect(x + 13, y - 30 + bob, 2, 8); rect(x + 18, y - 30 + bob, 2, 8)
    color(C.negro); rect(x + 12, y - 32 + bob, 3, 3); rect(x + 17, y - 32 + bob, 3, 3)
    color(C.blanco); rect(x + 12, y - 32 + bob, 1, 1); rect(x + 17, y - 32 + bob, 1, 1)
    color(C.rojo); rect(x + 12, y - 20 + bob, 8, 2)   -- su cinta ninja
    lg.setColor(0.5, 0.3, 0.15); rect(x + 15, y - 14 + bob, 3, 1)
    lg.setColor(0.9, 0.55, 0.25); lg.circle("fill", x - 4, y - 16, 14)
    lg.setColor(0.75, 0.4, 0.15); lg.setLineWidth(2); lg.circle("line", x - 4, y - 16, 9); lg.circle("line", x - 4, y - 16, 4); lg.setLineWidth(1)
    lg.setColor(1, 0.75, 0.45); rect(x - 12, y - 26, 4, 2)
end

function Z.dibujarTienda()
    for k = 0, 23 do lg.setColor(0.2 + k * 0.006, 0.12 + k * 0.004, 0.1 + k * 0.006); rect(0, k * 10, W, 10) end
    textoEquipo("TIENDA DE DON CARACOL", 8, 2, true)
    Z.dibCaracol(46, 150)
    panel(8, 34, 76, 70, C.cafeC, C.panel, 0.92)
    local l = envolver("HOLA, NINJA! TODO SE PAGA CON MONEDAS DEL TIEMPO.", 66)
    for q, s in ipairs(l) do texto(s, 13, 40 + (q - 1) * 9, 1, C.crema) end
    for k, it in ipairs(TIENDA) do
        local sel = k == menu.tienda
        local y = 34 + (k - 1) * 38
        panel(92, y, 220, 34, sel and C.amarillo or C.oscuro, sel and C.oscuro or C.panel, 0.95)
        local nv = D[it.id] - it.base
        local mx = #it.precios
        -- icono
        local ix, iy = 104, y + 12
        if it.id == "corazones" then Z.dibCorazon(ix - 3, iy, true)
        elseif it.id == "fuerza" then lg.push(); lg.translate(ix - 6, iy + 8); lg.rotate(-0.8); color(C.cafe); rect(0, -1, 14, 3); color(C.cafeO); rect(-3, -1, 3, 3); lg.pop()
        elseif it.id == "energia" then Z.dibEstrella(ix, iy + 3, tiempo * 2, C.amarillo, 1, 1)
        else Z.dibCabeza(1, ix - 6, iy) end
        if sel then texto(">", 96 + floor(tiempo * 4) % 2, y + 14, 1, C.amarillo) end
        texto(it.n, 116, y + 5, 1, sel and C.amarillo or C.blanco)
        texto(it.d, 116, y + 14, 1, C.crema)
        for q = 1, mx do
            if q <= nv then color(C.verde) else lg.setColor(0.3, 0.3, 0.4) end
            rect(116 + (q - 1) * 9, y + 24, 7, 4)
        end
        local precio = it.precios[nv + 1]
        if precio then
            Z.dibMoneda(270, y + 26, tiempo)
            texto(num(precio), 276, y + 24, 1, D.monedas >= precio and C.oro or C.rojo)
        else
            texto("MAXIMO", 270, y + 24, 1, C.verde)
        end
    end
    Z.dibMoneda(20, 186, tiempo)
    texto(num(D.monedas), 27, 184, 1, C.oro)
    if menu.msg and menu.msgT > 0 then textoCentro(menu.msg, 196, 1, (menu.msg == "GRACIAS, NINJA!") and C.verde or C.rojo) end
    botones(BOT_TIENDA, 224)
    Z.dibParticulas(0)
end

function Z.dibujarFinal()
    fondoMorado()
    Z.dibPortalGiro(160, 100, 80, tiempo, 0.7)
    Z.dibParticulas(0)
    textoEquipo("SALVARON", 16, 4, true)
    textoEquipo("EL TIEMPO!", 40, 4, true)
    textoCentro("EL DOCTOR TIC TAC SE QUEDO SIN CUERDA", 66, 1, C.crema)
    textoCentro("Y LA HISTORIA VOLVIO A SU LUGAR", 76, 1, C.crema)
    lg.setColor(0.35, 0.2, 0.15); rect(0, 170, W, 70)
    lg.setColor(0.5, 0.32, 0.2); rect(0, 170, W, 2)
    for q = 1, 4 do
        local y = 170 - floor(abs(sin(tiempo * 5 + q * 0.8)) * 14)
        Z.dibAjolote(q, 70 + (q - 1) * 60, y, (q % 2 == 0) and -1 or 1, tiempo + q, (y < 166) and "salta" or "ataca", 2, (tiempo * 2) % 1, 1)
    end
    textoCentro(txtNum("RECORD ", D.record), 190, 1, C.amarillo)
    textoCentro("UNA IDEA DE MAXIMO Y SU PAPA", 202, 1, C.cian)
    if estadoT > 2 then botones(BOT_SEGUIR, 224) end
end

-- =====================================================================
-- LOVE
-- =====================================================================
function love.load()
    lg.setDefaultFilter("nearest", "nearest")
    lg.setLineStyle("rough")
    love.mouse.setVisible(false)
    canvas = lg.newCanvas(W, H)
    FONDO.lejos = lg.newCanvas(640, H)
    FONDO.medio = lg.newCanvas(640, H)
    FONDO.suelo = lg.newCanvas(32, 32)
    FONDO.suelo:setWrap("repeat", "repeat")
    SUELO_QUAD = lg.newQuad(0, 0, 32, 32, 32, 32)
    for k = 1, 50 do ESTR[k] = {x = rnd(0, W), y = rnd(0, 190), v = 2 + rnd() * 8, a = 0.3 + rnd() * 0.7} end
    crearFuente()
    cargarDatos()
    Son.cargar()
    musicaSegunAjuste()
    irTitulo()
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

function love.update(dt)
    dt = min(dt, 1 / 20)
    tiempo = tiempo + dt
    estadoT = estadoT + dt
    IN.leer(dt)
    if IN.salir then guardarDatos(); love.event.quit(); return end
    if estado ~= "pausa" then Z.actualizarParticulas(dt); Z.actualizarFlotantes(dt) end
    if Fx.aviso then Fx.avisoT = Fx.avisoT - dt; if Fx.avisoT <= 0 then Fx.aviso = nil end end
    if menu.msgT > 0 then menu.msgT = menu.msgT - dt end
    if estado == "titulo" then Z.actualizarTitulo(dt)
    elseif estado == "heroes" then Z.actualizarHeroes(dt)
    elseif estado == "portal" then Z.actualizarPortal(dt)
    elseif estado == "tienda" then Z.actualizarTienda(dt)
    elseif estado == "intro" or estado == "juego" then Z.actualizarJuego(dt)
    elseif estado == "pausa" then Z.actualizarPausa(dt)
    elseif estado == "nivelFin" then
        if rnd() < 0.2 then chispas(camX + rnd(20, W - 20), rnd(30, 120), ARCOIRIS[rnd(1, 4)], 8, 70) end
        if estadoT > 1 and (IN.pres.a or IN.pres.start) then
            sonar("menu")
            if erasVencidas() == 4 and not D.ganado then
                D.ganado = true; guardarDatos()
                estado = "final"; estadoT = 0; limpiarParticulas(); sonar("gana")
            else
                irPortal(min(4, N.i + 1))
            end
        end
    elseif estado == "perdido" then
        if estadoT > 1 then
            if IN.pres.a or IN.pres.start then iniciarNivel(N.i)
            elseif atras() then irPortal(N.i); sonar("menu") end
        end
    elseif estado == "final" then
        if rnd() < 0.15 then chispas(rnd(20, W - 20), rnd(20, 120), ARCOIRIS[rnd(1, 4)], 14, 80, 30) end
        if estadoT > 2 and (IN.pres.a or IN.pres.start) then irTitulo(); sonar("menu") end
    end
end

function love.draw()
    lg.setCanvas(canvas)
    lg.clear(0, 0, 0, 1)
    lg.setColor(1, 1, 1, 1)
    if estado == "titulo" then Z.dibujarTitulo()
    elseif estado == "heroes" then Z.dibujarHeroes()
    elseif estado == "portal" then Z.dibujarPortal()
    elseif estado == "tienda" then Z.dibujarTienda()
    elseif estado == "final" then Z.dibujarFinal()
    elseif estado == "ddcine" and G.V4.cine then G.V4.dibujarCine(G.V4.cine)   -- (2.0) la escena del DOOMSDAY
    elseif N then
        Z.dibujarJuego()
        if estado == "pausa" then Z.dibPausa()
        elseif estado == "nivelFin" then Z.dibNivelFin()
        elseif estado == "perdido" then Z.dibPerdido() end
    end
    lg.setCanvas()
    lg.clear(0, 0, 0, 1)
    lg.setColor(1, 1, 1, 1)
    lg.draw(canvas, offX, offY, 0, escala, escala)
end

function love.quit()
    guardarDatos()
end

-- solo para las pruebas en la PC (en la consola no existe MAXIMOT_PRUEBA y no hace nada)
if rawget(_G, "MAXIMOT_PRUEBA") then
    G.D = function() return D end
    G.N = function() return N end
    G.P = P
    G.estado = function() return estado end
    G.setEstado = function(s) estado = s; estadoT = 0 end
    G.iniciarNivel = iniciarNivel
    G.nuevaPartida = nuevaPartida
    G.irPortal = irPortal
    G.irTitulo = irTitulo
    G.terminarNivel = terminarNivel
    G.golpearJefe = golpearJefe
    G.dibAjolote = Z.dibAjolote
    G.dibPortalGiro = Z.dibPortalGiro
    G.dibEstrella = Z.dibEstrella
    G.textoEquipo = textoEquipo
    G.texto = texto
    G.textoCentro = textoCentro
    G.dibRex = Z.dibRex
    G.dibDoctor = Z.dibDoctor
    G.menu = menu
    G.HEROES = HEROES
    G.crearFuente = crearFuente
    MAXIMOT_PRUEBA.juego = G
end

-- =====================================================================
-- (texturas) (idea de Maximo) TEXTURAS NUEVAS (todo se hornea UNA vez al empezar la era)
--   * PISO: antes era un cuadrito de 32x32 repetido. Ahora es de 128x64: el mismo dibujo de la era
--     con grano, piedritas con luz y sombra, grietas con su orilla clara (en el futuro: tornillos y
--     rayones). Cada cuadrito lleva otra cosa (semilla fija: no parpadea).
--   * FONDO DE EN MEDIO: grano multiplicado una vez.
--   * TABLAS: veta de madera y clavitos (unos rectangulitos).
--   * AJOLOTES: luz arriba, sombra abajo y manchitas en la cabeza (3 rectangulitos).
-- =====================================================================
G.TEX = {calcos = {}}
function G.TEX.hash(x, y) return (x * 92821 + y * 68917 + (x * y) % 13 * 7919) % 997 end
function G.TEX.calco(i)
    if G.TEX.calcos[i] then return G.TEX.calcos[i] end
    local d = love.image.newImageData(128, 64)
    local function px(x, y, blanco, al)
        if x < 0 or y < 0 or x > 127 or y > 63 then return end
        local v = blanco and 1 or 0
        d:setPixel(x, y, v, v, v, al)
    end
    for y = 0, 63 do
        for x = 0, 127 do
            local h = G.TEX.hash(x + i * 7, y)
            if h % 9 == 0 then px(x, y, false, 0.16)
            elseif h % 13 == 0 then px(x, y, true, 0.1) end
        end
    end
    for cy = 0, 1 do
        for cx = 0, 3 do
            local h = G.TEX.hash(cx * 5 + i, cy * 3 + 1)
            local ox, oy = cx * 32, cy * 32
            if i == 4 then
                -- el futuro: tornillitos y rayones
                if h % 3 ~= 0 then
                    local x, y = ox + 6 + h % 18, oy + 6 + (h * 7) % 18
                    px(x, y, true, 0.45); px(x + 1, y, false, 0.3); px(x, y + 1, false, 0.3); px(x + 1, y + 1, false, 0.45)
                end
                if h % 2 == 0 then
                    local x, y = ox + 4 + (h * 3) % 20, oy + 10 + h % 14
                    for k = 0, 5 do px(x + k, y + floor(k / 3), true, 0.18) end
                end
            else
                -- piedritas (luz arriba a la izquierda, sombra abajo a la derecha)
                for n = 0, h % 3 do
                    local x, y = ox + 3 + (h * (n + 3)) % 25, oy + 4 + (h * (n + 5)) % 24
                    px(x, y, true, 0.38); px(x + 1, y, true, 0.22)
                    px(x, y + 1, true, 0.12); px(x + 1, y + 1, false, 0.22)
                    px(x + 2, y + 1, false, 0.38); px(x + 1, y + 2, false, 0.38); px(x + 2, y + 2, false, 0.3)
                end
                -- una grieta en algunos cuadritos (oscura, con su orilla clara abajo)
                if h % 4 == 1 then
                    local x, y = ox + 6 + h % 14, oy + 8 + (h * 3) % 14
                    for k = 0, 7 do
                        local yy = y + floor(k / 2) + ((k % 3 == 2) and -1 or 0)
                        px(x + k, yy, false, 0.5); px(x + k, yy + 1, true, 0.16)
                    end
                end
            end
        end
    end
    local img = lg.newImage(d)
    img:setFilter("nearest", "nearest")
    G.TEX.calcos[i] = img
    return img
end
G.TEX.pintar = Z.pintarFondo
function Z.pintarFondo(i)
    if G.TEX.chico then FONDO.suelo = G.TEX.chico end   -- el dibujo de siempre se pinta en su cuadrito de 32x32
    G.TEX.pintar(i)
    G.TEX.chico = FONDO.suelo
    if not G.TEX.grande then
        G.TEX.grande = lg.newCanvas(128, 64)
        G.TEX.grande:setFilter("nearest", "nearest")
        G.TEX.grande:setWrap("repeat", "repeat")
        local f = love.image.newImageData(640, H)
        for y = 0, H - 1 do
            for x = 0, 639 do
                local h = G.TEX.hash(x + 3, y + 11)
                local v = 1
                if h % 7 == 0 then v = 0.9 elseif h % 31 == 0 then v = 0.8 end
                f:setPixel(x, y, v, v, v, 1)
            end
        end
        G.TEX.grano = lg.newImage(f)
    end
    lg.push("all")
    lg.origin()
    lg.setCanvas(G.TEX.grande)
    lg.clear(0, 0, 0, 0)
    lg.setColor(1, 1, 1, 1)
    for ty = 0, 1 do
        for tx = 0, 3 do lg.draw(G.TEX.chico, tx * 32, ty * 32) end
    end
    lg.draw(G.TEX.calco(i), 0, 0)
    lg.setCanvas(FONDO.medio)
    lg.setBlendMode("multiply", "premultiplied")
    lg.draw(G.TEX.grano, 0, 0)
    lg.setCanvas()
    lg.pop()
    FONDO.suelo = G.TEX.grande
end
function G.TEX.tabla(p, x)
    local w = p.w
    lg.setColor(0, 0, 0, 0.18)
    local h = G.TEX.hash(floor(p.x), floor(p.y))
    for k = 6 + h % 5, w - 4, 11 do rect(x + k, p.y + 1 + (k % 3), 3, 1) end
    lg.setColor(1, 1, 1, 0.22); rect(x + 2, p.y + 1, 1, 1); rect(x + w - 3, p.y + 1, 1, 1)
end
function G.TEX.ajolote(h, hy, bob, a)
    lg.setColor(1, 1, 1, 0.22 * a); rect(-5, hy, 7, 1); rect(-6, hy + 1, 1, 3)
    lg.setColor(0, 0, 0, 0.14 * a); rect(-5, hy + 8, 11, 1); rect(-5, -4 + bob, 10, 1)
    color(h.osc, 0.6 * a); rect(-4, hy + 4, 1, 1); rect(-2, hy + 6, 1, 1); rect(4, hy + 2, 1, 1)
end
-- (texturas) fin

-- =====================================================================
-- (logros) (idea de Maximo) LOGROS: GANA PUNTOS MAXIMOT
--   El modulo comun es logros.lua (el mismo en todos los juegos). Aqui esta la lista de
--   NINJAS DEL TIEMPO y donde se ganan. Todo vive en G.LG y G.LGX (no gasta locales).
-- =====================================================================
G.LGX = {usados = {}}
G.LGX.LISTA = {
    -- robots
    {id = "robot_1",        nombre = "PRIMER ROBOT",        txt = "APAGA A TU PRIMER ROBOT",          pts = 10,  cuenta = "robots", meta = 1},
    {id = "robots_100",     nombre = "SIN CUERDA",          txt = "APAGA 100 ROBOTS",                 pts = 25,  cuenta = "robots", meta = 100},
    {id = "robots_500",     nombre = "APAGADOR OFICIAL",    txt = "APAGA 500 ROBOTS",                 pts = 50,  cuenta = "robots", meta = 500},
    -- movimientos ninja
    {id = "combo",          nombre = "TRES GOLPES",         txt = "HAZ EL COMBO DE 3 CON FRESITA",    pts = 10},
    {id = "doble_salto",    nombre = "DOBLE SALTO",         txt = "SALTA DOS VECES CON MANGO",        pts = 10},
    {id = "deslizar",       nombre = "RESBALOSO",           txt = "DESLIZATE CON X",                  pts = 10},
    {id = "poder_espada",   nombre = "GIRO REMOLINO",       txt = "USA EL PODER DE FRESITA",          pts = 10},
    {id = "poder_baston",   nombre = "OLA GIGANTE",         txt = "USA EL PODER DE CHAPUZON",         pts = 10},
    {id = "poder_estrellas", nombre = "LLUVIA DE ESTRELLAS", txt = "USA EL PODER DE MANGO",           pts = 10},
    {id = "poder_nunchakus", nombre = "TORBELLINO",         txt = "USA EL PODER DE UVITA",            pts = 10},
    {id = "equipo",         nombre = "EQUIPO COMPLETO",     txt = "JUEGA CON LOS 4 AJOLOTES",         pts = 10},
    -- premios
    {id = "item_reloj",     nombre = "TIEMPO LENTO",        txt = "AGARRA UN RELOJ",                  pts = 10},
    {id = "item_burbuja",   nombre = "BURBUJA",             txt = "AGARRA UNA BURBUJA PROTECTORA",    pts = 10},
    {id = "item_estrella",  nombre = "ENERGIA LLENA",       txt = "AGARRA UNA ESTRELLA",              pts = 10},
    -- jefes y eras
    {id = "jefe_1",         nombre = "ADIOS REX-O-MATIC",   txt = "APAGA AL JEFE DE LOS DINOSAURIOS", pts = 25},
    {id = "jefe_2",         nombre = "ADIOS SIR TORNILLO",  txt = "APAGA AL JEFE DEL CASTILLO",       pts = 25},
    {id = "jefe_3",         nombre = "ADIOS BIGOTES",       txt = "APAGA AL JEFE DEL VIEJO OESTE",    pts = 50},
    {id = "jefe_4",         nombre = "SIN TIC NI TAC",      txt = "APAGA AL DOCTOR TIC TAC",          pts = 50},
    {id = "era_1",          nombre = "VIAJERO DEL TIEMPO",  txt = "SALVA UNA ERA",                    pts = 10},
    {id = "final",          nombre = "SALVARON EL TIEMPO",  txt = "GANA EL JUEGO",                    pts = 100},
    -- monedas, tienda y record
    {id = "monedas_100",    nombre = "BOLSITA",             txt = "JUNTA 100 MONEDAS",                pts = 10,  cuenta = "monedas", meta = 100},
    {id = "monedas_1000",   nombre = "COFRE NINJA",         txt = "JUNTA 1000 MONEDAS",               pts = 25,  cuenta = "monedas", meta = 1000},
    {id = "mejora_1",       nombre = "DE COMPRAS",          txt = "COMPRA ALGO EN LA TIENDA",         pts = 10},
    {id = "mejoras_todas",  nombre = "MAESTRO NINJA",       txt = "TODO EN LA TIENDA AL MAXIMO",      pts = 100},
    {id = "record",         nombre = "RECORD NINJA",        txt = "HAZ 20000 PUNTOS EN UNA ERA",      pts = 50},
    -- (2.0) DOOMSDAY, FORJA, COFRES y BLOQUES
    {id = "choque",         nombre = "CHOQUE DE PLANETAS",  txt = "MIRA COMO CHOCAN LOS PLANETAS",    pts = 25},
    {id = "rey_fin",        nombre = "ADIOS REY DEL FIN",   txt = "VENCE AL REY DEL FIN",             pts = 50},
    {id = "forja_1",        nombre = "PRIMERA FORJA",       txt = "FABRICA ALGO EN LA FORJA",         pts = 10,  meta = 1},
    {id = "forja_10",       nombre = "HERRERO NINJA",       txt = "FABRICA 10 COSAS EN LA FORJA",     pts = 25,  meta = 10},
    {id = "armadura_ds",    nombre = "ARMADURA DEL FIN",    txt = "FABRICA LA ARMADURA DOOMSITA",     pts = 50},
    {id = "cofre_ds",       nombre = "COFRE DEL FIN",       txt = "ABRE UN COFRE DOOMSITA",           pts = 25},
    {id = "torre_bambu",    nombre = "TORRE DE BAMBU",      txt = "APILA 4 BLOQUES DE BAMBU",         pts = 25,  secreto = true},
    -- secretos
    {id = "sin_dano",       nombre = "NI UN RASGUNO",       txt = "SALVA UNA ERA SIN QUE TE PEGUEN",  pts = 50,  secreto = true},
    {id = "clink",          nombre = "CLINK!",              txt = "PEGALE AL ESCUDO DE SIR TORNILLO", pts = 10,  secreto = true},
    {id = "perdido",        nombre = "A LA SIESTA",         txt = "PIERDE TODAS LAS VIDAS",           pts = 10,  secreto = true},
}
function G.LGX.finEra()
    G.LG.ganar("era_1")
    if not G.LGX.herido then G.LG.ganar("sin_dano") end
end
-- cada medio segundo: lo que el juego ya guarda
function G.LGX.revisar()
    local LG = G.LG
    if not D then return end
    -- las monedas que juntas (las compras y una partida nueva no restan)
    local m = D.monedas or 0
    if G.LGX.monedas and m > G.LGX.monedas then LG.sumar("monedas", m - G.LGX.monedas) end
    G.LGX.monedas = m
    if estado == "juego" and P.heroe then G.LGX.usados[P.heroe] = true end
    local n = 0
    for k = 1, 4 do if G.LGX.usados[k] then n = n + 1 end end
    if n >= 4 then LG.ganar("equipo") end
    if D.ganado then LG.ganar("final") end
    if (D.record or 0) >= 20000 or (N and estado == "juego" and (N.puntos or 0) >= 20000) then LG.ganar("record") end
    local una, todas = false, true
    for _, it in ipairs(TIENDA) do
        local v = (D[it.id] or it.base) - it.base
        if v > 0 then una = true end
        if v < #it.precios then todas = false end
    end
    if una then LG.ganar("mejora_1") end
    if todas then LG.ganar("mejoras_todas") end
    if N and N.pistaEscudo then LG.ganar("clink") end
    if estado == "perdido" then LG.ganar("perdido") end
    if G.V4 then G.V4.revisarLogros(LG) end   -- (2.0) FORJA
end
-- el fondo de la pantalla de LOGROS: el del titulo (el portal y los 4 ajolotes)
function G.LGX.fondo()
    fondoMorado()
    Z.dibPortalGiro(160, 122, 70, tiempo)
    lg.setColor(0.35, 0.2, 0.15); rect(0, 192, W, 48)
    lg.setColor(0.5, 0.32, 0.2); rect(0, 192, W, 2)
    for q = 1, 4 do Z.dibAjolote(q, TITULO_POS[q][1], 192, TITULO_POS[q][2], tiempo + q * 0.7, "quieto", 2, 0, 1) end
end
G.LG = require("logros")
G.LG.iniciar({
    juego = "ninjasdeltiempo", ancho = W, alto = H,
    lista = G.LGX.LISTA,
    fondo = G.LGX.fondo,
    actualizarFondo = function(dt) tiempo = tiempo + dt end,   -- el portal sigue girando
    revisar = G.LGX.revisar,
    sonarMenu = function() sonar("menu") end,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.oscuro, fondo = C.fondo},
})
G.LG.enganchar()
-- Este juego se ve en 320x240 con escala ENTERA y bordes negros (en 800x800 se ve a x2 en medio).
-- logros.lua llena toda la ventana; aqui (solo mientras se dibuja el cartel o la pantalla de LOGROS)
-- se le dice el tamano y el lugar del juego para que caigan justo encima del juego.
-- Es lo mismo que hace L.enganchar en love.draw, mas eso. (no se cambia logros.lua)
love.draw = function()
    local LG = G.LG
    if not LG.abierta and LG.juego.draw then LG.juego.draw() end
    if not LG.abierta and not LG.cartel then return end
    local gd, d0 = lg.getDimensions, lg.draw
    lg.getDimensions = function() return W * escala, H * escala end
    lg.draw = function(o, x, y, ...)
        if (o == LG.lienzo or o == LG.grande) and not lg.getCanvas() then return d0(o, (x or 0) + offX, (y or 0) + offY, ...) end
        return d0(o, x, y, ...)
    end
    local ok, err = pcall(LG.dibujar)
    lg.getDimensions, lg.draw = gd, d0
    if not ok then error(err, 0) end
end
-- (la opcion LOGROS esta en armarTitulo y en PAUSA_OPS)
-- (logros) fin

-- =====================================================================
-- (2.0) ACTUALIZACION 2.0 "DOOMSDAY: CHOQUE DE PLANETAS"  (ideas de Maximo)
--   * DOOMSDAY (por tiempo limitado, hasta el 28 de febrero de 2027): cada 5 a 9 minutos de juego dos
--     planetas CHOCAN y el REY DEL FIN (mascara de metal y traje azul) se lleva a los ninjas a
--     EL FIN DEL TIEMPO (lugar nuevo con relojes rotos): 50 segundos de lluvia de pedazos con robots mas
--     fuertes y al final la pelea contra el REY. Suelta DOOMSITA y regresas justo a donde estabas.
--   * LA FORJA (forja.lua): con DOOMSITA, MONEDAS y ENGRANES fabricas armas, armaduras, bombas, BLOQUES
--     DE BAMBU que pones donde quieras, TORRETAS y un AJOLOTITO. Esta en el TITULO, la PAUSA, el PORTAL (Y)
--     y la TIENDA (X).
--   * COFRES de MADERA, HIERRO, ORO y DOOMSITA. NINJA DE METAL (robot nuevo en las eras 2, 3 y 4).
--   * OPTIMIZADO: el marcador se hornea y solo se vuelve a hacer cuando algo cambia, el cielo morado, las
--     estrellas y el portal van en pocas llamadas, y los textos que se parten se guardan.
--   Todo vive en G.V4 (no gasta locales). La DOOMSITA se guarda en partida.lua y no se pierde al empezar
--   otra partida. Varias funciones "local" de arriba se envuelven aqui (se guarda la de antes en G.V4).
-- =====================================================================
G.V4 = {
    EV = require("evento"),
    dd = {activo = false}, ddT = 0, ddProx = 300 + rnd(0, 240),
    escT = 0, cache = {}, hud = {}, masc = {x = 0, y = 0, dir = 1, tiro = 1, anim = 0},
    ENG = {1, 0.78, 0.4}, DS = {0.75, 0.3, 1}, BAMBU = {0.62, 0.78, 0.34},
}
function G.V4.sumarDS(n) D.doomsita = min(999, D.doomsita + n) end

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
-- pone un cofre sobre piso firme, lo mas cerca posible de x
function G.V4.ponerCofre(tipo, x)
    local mejor, md
    for _, s in ipairs(N.solidos) do
        if s.w >= 60 then
            local c = floor(max(s.x + 14, min(s.x + s.w - 28, x)))
            local libre = c > 4 and c < N.largo - 20
            for _, k in ipairs(N.cofres) do if abs(k.x - c) < 22 then libre = false end end
            local d = abs(c - x)
            if libre and (not md or d < md) then mejor, md = {x = c, y = s.y - 11, w = 14, h = 11, tipo = tipo, abierto = false, t = 0}, d end
        end
    end
    if mejor then N.cofres[#N.cofres + 1] = mejor end
    return mejor
end
function G.V4.abrirCofre(cf)
    local V4 = G.V4
    cf.abierto, cf.t = true, 0
    local cx, cy = cf.x + 7, cf.y + 2
    local mon, en, ds = 0, 0, 0
    if cf.tipo == 1 then mon, en = rnd(4, 6), rnd(1, 2)
    elseif cf.tipo == 2 then mon, en = rnd(7, 10), rnd(2, 3)
    elseif cf.tipo == 3 then mon, en = rnd(11, 15), rnd(3, 4); if rnd() < 0.3 then ds = 1 end
    else mon, en, ds = rnd(6, 10), rnd(3, 5), rnd(4, 6) end
    soltarMonedas(cx, cy - 8, mon)
    V4.FJ.agregar("engranes", en)
    if ds > 0 then V4.sumarDS(ds) end
    guardarDatos()
    if cf.tipo == 4 then
        chispas(cx, cy, V4.DS, 20, 110)
        flotante("+" .. ds .. " DOOMSITA", cx, cy - 34, C.rosa)
        if G.LG then G.LG.ganar("cofre_ds") end
        sonar("gana")
    else
        chispas(cx, cy, C.amarillo, 12, 90)
        sonar("vida")
    end
    flotante("COFRE DE " .. V4.NOMBRE_COFRE[cf.tipo] .. "!", cx, cy - 14, C.amarillo)
    flotante("+" .. en .. " ENGRANES" .. ((ds > 0 and cf.tipo ~= 4) and " +1 DOOMSITA" or ""), cx, cy - 24, V4.ENG)
end
function G.V4.dibujarCofres()
    local V4 = G.V4
    local fx = camX
    for _, cf in ipairs(N.cofres) do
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
-- ---------------------------------------------------------------- BLOQUES DE BAMBU, TORRETAS y BOMBAS
G.V4.VIDA_BLOQUE = 30   -- se deshacen solos: asi nunca tapan el camino
G.V4.chocaBase = chocaSolido
chocaSolido = function(x, y, w, h)   -- los bloques son piso y pared para todos
    local s = G.V4.chocaBase(x, y, w, h)
    if s then return s end
    local bs = N.bloques
    for k = 1, #bs do
        local b = bs[k]
        if x < b.x + 16 and x + w > b.x and y < b.y + 16 and y + h > b.y then return b end
    end
end
function G.V4.ponerBloque()
    local V4 = G.V4
    local x, y
    if P.suelo then
        x = floor(((P.dir > 0) and (P.x + P.w + 2) or (P.x - 3)) / 16) * 16
        if overlap(x, 0, 16, 10, P.x, 0, P.w, 10) then x = x + P.dir * 16 end
        y = floor(P.y + P.h - 16 + 0.5)
        for _ = 1, 3 do if chocaSolido(x + 0.5, y + 0.5, 15, 15) then y = y - 16 else break end end   -- encima: escaleras
    else   -- en el aire: abajo de tus pies (puentes y torres)
        x = floor((P.x + P.w / 2) / 16) * 16
        local base = sueloEn(x + 8) or (P.seguroY + P.h)
        y = base - floor((base - (P.y + P.h)) / 16) * 16
    end
    local mal = y < 20 or y > H or x < 0 or x + 16 > N.largo or chocaSolido(x + 0.5, y + 0.5, 15, 15) or overlap(x, y, 16, 16, P.x, P.y, P.w, P.h)
    for _, e in ipairs(N.enem) do if overlap(x, y, 16, 16, e.x, e.y, e.w, e.h) then mal = true end end
    for _, c in ipairs(N.cofres) do if not c.abierto and overlap(x, y, 16, 16, c.x, c.y, c.w, c.h) then mal = true end end
    if N.jefe and overlap(x, y, 16, 16, N.jefe.x, N.jefe.y, N.jefe.w, N.jefe.h) then mal = true end
    if mal then sonar("error"); flotante("AQUI NO CABE", P.x + 5, P.y - 10, C.gris); return false end
    if #N.bloques >= 12 then table.remove(N.bloques, 1) end
    N.bloques[#N.bloques + 1] = {x = x, y = y, w = 16, h = 16, t = V4.VIDA_BLOQUE}
    V4.FJ.usar("bloques", 1)
    sonar("golpe")
    chispas(x + 8, y + 8, V4.BAMBU, 6, 50)
    -- secreto: una torre de 4 bloques
    local n, sigue = 1, true
    while sigue do
        sigue = false
        for _, b in ipairs(N.bloques) do if b.x == x and abs(b.y - (y + n * 16)) < 1 then n = n + 1; sigue = true; break end end
    end
    if n >= 4 and G.LG then G.LG.ganar("torre_bambu") end
    return true
end
function G.V4.ponerTorre()
    local V4 = G.V4
    if not P.suelo then sonar("error"); return end
    if #N.torres >= 2 then sonar("error"); flotante("MAXIMO 2", P.x + 5, P.y - 10, C.gris); return end
    local x, y = P.x - 1, P.y + P.h - 16
    local nx = x + P.dir * 15   -- enfrente de ti si cabe
    if not chocaSolido(nx, y, 12, 15) and chocaSolido(nx + 2, y + 17, 8, 2) then x = nx end
    N.torres[#N.torres + 1] = {x = x, y = y, t = 25, tiro = 0.4, dir = P.dir}
    V4.FJ.usar("torreta", 1)
    sonar("compra")
    chispas(P.x + 5, P.y + 8, C.cian, 8, 60)
end
function G.V4.explotar(b)
    sonar("pum")
    N.temblor = 0.2
    chispas(b.x, b.y, C.naranja, 14, 140); chispas(b.x, b.y, C.amarillo, 8, 90)
    P.espId = P.espId + 1
    golpeArea(b.x - 36, b.y - 36, 72, 72, 4 + D.fuerza)
end
-- el robot (o jefe) mas cercano a x, y
function G.V4.cercano(x, y, radio)
    local mejor, md = nil, radio
    for _, e in ipairs(N.enem) do
        if not e.muere then
            local d = abs(e.x + e.w / 2 - x) + abs(e.y + e.h / 2 - y) * 0.6
            if d < md then mejor, md = e, d end
        end
    end
    local j = N.jefe
    if not mejor and j and not j.muere and N.jefeIntro <= 0 and abs(j.x + j.w / 2 - x) < radio + 40 then mejor = j end
    return mejor
end
function G.V4.tirar(x, y, o, dmg)   -- estrella de un aliado (torreta o ajolotito)
    local dx, dy = o.x + o.w / 2 - x, o.y + o.h / 2 - y
    local d = max(1, sqrt(dx * dx + dy * dy))
    N.misBalas[#N.misBalas + 1] = {x = x, y = y, vx = dx / d * 220, vy = dy / d * 220, g = 0, hw = 3, hh = 3, vida = 1.1, dmg = dmg, aliada = true}
    sonar("swish")
    return dx > 0 and 1 or -1
end
function G.V4.pasoCosas(dt)
    local V4 = G.V4
    for i = #N.bloques, 1, -1 do
        local b = N.bloques[i]
        b.t = b.t - dt
        -- un bloque tambien te tapa de las balas (pero se gasta)
        for k = #N.balas, 1, -1 do
            local q = N.balas[k]
            if overlap(b.x, b.y, 16, 16, q.x - q.r, q.y - q.r, q.r * 2, q.r * 2) then
                chispas(q.x, q.y, V4.BAMBU, 6, 60); sonar("bloqueo")
                table.remove(N.balas, k); b.t = b.t - 5
            end
        end
        if b.t < 3 and rnd() < 0.08 then particula(b.x + rnd() * 16, b.y + 14, 0, 20, 0.4, V4.BAMBU) end
        if b.t <= 0 then chispas(b.x + 8, b.y + 8, V4.BAMBU, 6, 60); table.remove(N.bloques, i) end
    end
    for i = #N.torres, 1, -1 do
        local t = N.torres[i]
        t.t = t.t - dt; t.tiro = t.tiro - dt
        if t.tiro <= 0 then
            local e = V4.cercano(t.x + 6, t.y + 4, 180)
            t.tiro = e and 0.7 or 0.3
            if e then t.dir = V4.tirar(t.x + 6, t.y + 4, e, 1 + D.fuerza) end
        end
        if t.t <= 0 then chispas(t.x + 6, t.y + 8, C.cian, 10, 70); table.remove(N.torres, i) end
    end
    for i = #N.bombas, 1, -1 do
        local b = N.bombas[i]
        b.t = b.t - dt
        b.vy = b.vy + 600 * dt
        b.x, b.y = b.x + b.vx * dt, b.y + b.vy * dt
        local pega = b.t <= 0 or chocaSolido(b.x - 3, b.y - 3, 6, 6)
        if not pega then
            for _, e in ipairs(N.enem) do if not e.muere and overlap(b.x - 4, b.y - 4, 8, 8, e.x, e.y, e.w, e.h) then pega = true; break end end
            local j = N.jefe
            if j and not j.muere and overlap(b.x - 4, b.y - 4, 8, 8, j.x, j.y, j.w, j.h) then pega = true end
        end
        if pega then table.remove(N.bombas, i); if b.y < H + 10 then V4.explotar(b) end end
    end
    -- IMAN DE MONEDAS
    if V4.FJ.tiene("iman_ds") and not N.fin then
        local px, py = P.x + P.w / 2, P.y + 8
        for _, m in ipairs(N.monedas) do
            local dx, dy = px - m.x, py - m.y
            local d = dx * dx + dy * dy
            if d < 4900 and d > 1 then
                d = sqrt(d)
                m.x, m.y = m.x + dx / d * 170 * dt, m.y + dy / d * 170 * dt
                if m.suelta then m.vy = 0 end
            end
        end
    end
    -- AJOLOTITO: te sigue flotando y tira estrellas
    if V4.FJ.tiene("mascota") then
        local m = V4.masc
        local ox, oy = P.x + P.w / 2 - P.dir * 18, P.y - 2
        if abs(m.x - ox) > 200 then m.x, m.y = ox, oy end
        m.x, m.y = m.x + (ox - m.x) * min(1, dt * 5), m.y + (oy + sin(tiempo * 3) * 4 - m.y) * min(1, dt * 5)
        m.anim, m.tiro = m.anim + dt, m.tiro - dt
        if m.tiro <= 0 then
            local e = not P.muerto and V4.cercano(m.x, m.y, 130)
            m.tiro = e and 1.6 or 0.4
            if e then m.dir = V4.tirar(m.x, m.y - 4, e, 1) else m.dir = P.dir end
        end
    end
end
function G.V4.dibujarCosas(cx)
    local V4 = G.V4
    for _, b in ipairs(N.bloques) do
        if b.x + 16 > cx and b.x < cx + W and (b.t > 3 or floor(tiempo * 10) % 2 == 0) then
            lg.setColor(1, 1, 1, 1); lg.draw(V4.imgBambu, floor(b.x - cx), floor(b.y))
        end
    end
    for _, t in ipairs(N.torres) do
        if t.t > 3 or floor(tiempo * 10) % 2 == 0 then
            local x, y = floor(t.x - cx), floor(t.y)
            color(C.cafeO); rect(x + 1, y + 11, 11, 5)
            color(C.oroO); lg.circle("fill", x + 6, y + 6, 6); color(C.crema); lg.circle("fill", x + 6, y + 6, 4)
            color(C.negro); rect(x + 6, y + 3, 1, 4); rect(t.dir > 0 and x + 6 or x + 3, y + 6, 4, 1)
            color(C.cian); rect(t.dir > 0 and x + 12 or x - 2, y + 5, 3, 3)
        end
    end
    for _, b in ipairs(N.bombas) do
        local x, y = floor(b.x - cx), floor(b.y)
        lg.setColor(0.2, 0.16, 0.26); lg.circle("fill", x, y, 4)
        lg.setColor(0.5, 0.45, 0.6); rect(x - 2, y - 2, 2, 1)
        color(floor(tiempo * 14) % 2 == 0 and C.amarillo or C.rojo); rect(x, y - 6, 2, 2)
    end
    if V4.FJ.tiene("mascota") then
        local m = V4.masc
        lg.setColor(0.8, 0.4, 1, 0.22); lg.circle("fill", floor(m.x - cx), floor(m.y - 5), 10)
        Z.dibAjolote(P.heroe % 4 + 1, m.x - cx, m.y + 2, m.dir, m.anim, "salta", 0.6)
    end
end

-- ---------------------------------------------------------------- EL DOOMSDAY (en EL FIN DEL TIEMPO)
G.V4.FRASES = {
    entra = {"LOS PLANETAS VAN A CHOCAR!", "SOY EL REY DEL FIN!", "YO VOY A PARAR EL TIEMPO!"},
    habla = {"AGUANTARON LA LLUVIA?", "AHORA PELEEN CONMIGO!"},
    cae = {"NOOO! MI MASCARA!", "VOLVERE EN OTRO DOOMSDAY!"},
}
G.V4.ERA_FIN = {nombre = "EL FIN DEL TIEMPO", corto = "DOOMSDAY", jefe = "REY DEL FIN", sombrero = "antena",
    borde = {0.75, 0.3, 1}, borde2 = {1, 0.7, 1}, suelo = {0.2, 0.2, 0.3}, suelo2 = {0.12, 0.1, 0.2},
    plat = {0.36, 0.26, 0.52}, plat2 = {0.7, 0.25, 1},
    ene1 = {0.5, 0.42, 0.66}, ene2 = {0.28, 0.2, 0.42}, ojo = {1, 0.4, 0.3}, bala = {1, 0.5, 0.15}, pitch = 1.16}
function G.V4.verCine(modo, titulo, dur, alFin)
    G.V4.cine = {modo = modo, titulo = titulo, frases = G.V4.FRASES[modo], t = 0, dur = dur, alFin = alFin}
    estado = "ddcine"
end
function G.V4.puedeDD()
    return G.V4.EV.activo() and estado == "juego" and not G.V4.dd.activo and not N.lock and not N.jefe and not N.jefeVisto
        and not N.fin and not P.muerto and P.suelo and P.esp <= 0
end
-- guarda el nivel como esta y arma EL FIN DEL TIEMPO (una pantalla)
function G.V4.irFin()
    local V4 = G.V4
    V4.mundo, V4.mundoX, V4.mundoY, V4.mundoCam = N, P.seguroX, P.seguroY, camX
    N = {i = N.i, era = V4.ERA_FIN, solidos = {{x = -40, y = 200, w = 400, h = 400, zona = true}},
        plats = {{x = 36, y = 158, w = 62}, {x = 222, y = 158, w = 62}, {x = 130, y = 120, w = 60}},
        monedas = {}, items = {{x = 160, y = 108, tipo = "corazon"}}, enem = {}, balas = {}, misBalas = {}, pendientes = {}, oleadas = {},
        cofres = {}, bloques = {}, torres = {}, bombas = {}, lock = {0, W}, jefeIntro = 0, jefeVisto = true, temblor = 0,
        puntos = N.puntos, monedasNivel = N.monedasNivel, t = 0, congela = 0, sigue = 0, largo = W, jefeX = 0, jefeY = 200, dd = true}
    P.x, P.y, P.vx, P.vy = 60, 200 - P.h, 0, 0
    P.seguroX, P.seguroY, P.inv, P.desliz, P.ataque = P.x, P.y, 1.5, 0, 0
    camX = 0
    limpiarParticulas()
    -- el cielo: los planetas chocando y los relojes rotos, dibujados UNA vez
    Z.pintarFondo(4)
    lg.push("all"); lg.origin(); lg.setCanvas(FONDO.lejos); lg.clear(0, 0, 0, 1)
    V4.EV.dibujarChoque(3.2, 0, 0, W, H, 0.9)
    lg.setCanvas(FONDO.medio); lg.clear(0, 0, 0, 0)
    for k = 0, 4 do
        local x, h = 20 + k * 72, 44 + (k * 37) % 40
        lg.setColor(0.13, 0.06, 0.2); rect(x - 9, 200 - h, 18, h + 40); rect(x - 13, 200 - h - 4, 26, 5)
        lg.circle("fill", x, 188 - h, 15)
        lg.setColor(0.42, 0.3, 0.5); lg.circle("fill", x, 188 - h, 11)
        lg.setColor(0.13, 0.06, 0.2)
        lg.push(); lg.translate(x, 188 - h); lg.rotate(k * 1.7); rect(-1, -9, 2, 10); rect(0, -1, 7, 2); lg.pop()
        lg.polygon("fill", x + 2, 176 - h, x + 12, 186 - h, x + 13, 176 - h)   -- el pedazo que le falta
    end
    lg.pop()
end
function G.V4.volver()
    local V4 = G.V4
    local m = V4.mundo
    if not m then return end
    m.puntos, m.monedasNivel = N.puntos, N.monedasNivel
    N = m
    N.balas, N.congela, N.temblor = {}, 0, 0
    P.x, P.y, P.vx, P.vy = V4.mundoX, V4.mundoY, 0, 0
    P.seguroX, P.seguroY, P.inv, P.esp, P.espTipo, P.ataque, P.desliz = P.x, P.y, 2.5, 0, nil, 0, 0
    camX = V4.mundoCam
    V4.mundo = nil
    limpiarParticulas()
    Z.pintarFondo(N.i)
    if Son.musica then Son.musica:setPitch(N.era.pitch) end
end
-- si sales o pierdes a la mitad
function G.V4.cancelar()
    local V4 = G.V4
    V4.dd.activo, V4.dd.fase, V4.mundo, V4.cine = false, nil, nil, nil
    V4.EV.limpiarLluvia()
end
function G.V4.empezarDD()
    local V4 = G.V4
    local dd = V4.dd
    dd.activo, dd.fase, dd.t, dd.spawn, dd.met = true, "cine", 0, 1, 1.5
    V4.ddT, V4.ddProx = 0, 300 + rnd(0, 240)
    V4.EV.limpiarLluvia()
    sonar("jefe")
    V4.verCine("entra", "CHOQUE DE PLANETAS", 5.5, function()
        V4.irFin()
        dd.fase, dd.t = "lluvia", 50
        aviso("AGUANTA LA LLUVIA DE PEDAZOS!", 2.8, C.amarillo)
        if Son.musica then Son.musica:setPitch(V4.ERA_FIN.pitch) end
    end)
end
function G.V4.meteoro(x) N.balas[#N.balas + 1] = {x = x, y = -12, vx = rnd(-20, 20), vy = 30, g = 150, r = 5, tipo = "roca", vida = 6, meteoro = true} end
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
        if dd.spawn <= 0 and #N.enem < 4 then
            dd.spawn = 1.4 + rnd() * 0.9
            local r = rnd()
            local tipo = (r < 0.28 and "sombra") or (r < 0.52 and "vuela") or (r < 0.8 and "camina") or "lanza"
            local x = (P.x > W / 2) and -13 or (W + 1)   -- llegan del lado contrario a ti
            local e = nuevoEnemigo(tipo, x, 0)
            e.y = (tipo == "vuela") and (70 + rnd() * 30) or (200 - e.h)
            e.baseY = e.y
        end
        dd.met = dd.met - dt
        if dd.met <= 0 then dd.met = 1 + rnd() * 0.6; V4.meteoro(rnd(16, W - 16)) end
        if dd.t <= 0 and not P.muerto then
            dd.fase = "rey"
            N.balas, N.enem = {}, {}
            V4.verCine("habla", "REY DEL FIN", 3.4, function()
                local v = 30 + 6 * N.i
                N.jefe = {tipo = 5, w = 26, h = 40, vida = v, vmax = v, x = 230, y = -40, vx = 0, vy = 0, dir = -1, t = 1, est = "salta", enAire = true,
                    golpeT = 0, golpeId = -1, espId = -1, anim = 0, saltoT = 3, tiroT = 2, metT = 5}
                aviso("QUITALE LA MASCARA!", 2.2, C.amarillo)
                sonar("jefe")
            end)
        end
    end
    V4.EV.lluvia(dt, 22)
end
function G.V4.reyVencido()
    local V4 = G.V4
    V4.dd.fase = "fin"
    N.jefe = nil
    D.doomsdays, D.reyes = D.doomsdays + 1, D.reyes + 1
    local n = 8 + 2 * N.i
    V4.sumarDS(n)
    V4.FJ.agregar("engranes", 6)
    local m = #N.monedas + 12   -- las monedas tiradas se juntan solas (ya nos vamos)
    D.monedas, N.monedasNivel = min(99999, D.monedas + m), N.monedasNivel + m
    if G.LG then G.LG.ganar("rey_fin") end
    guardarDatos()
    V4.verCine("cae", "REY DEL FIN VENCIDO", 3.4, function()
        V4.volver()
        V4.dd.activo, V4.dd.fase = false, nil
        V4.EV.limpiarLluvia()
        V4.ponerCofre(4, P.x + 34)
        V4.premio = {t = 3.2, s = "+" .. n .. " DOOMSITA  +6 ENGRANES  +" .. m .. " MONEDAS"}
        sonar("gana")
    end)
end
-- el REY DEL FIN: camina, salta (ondas), dispara en abanico y llama pedazos de planeta
function G.V4.moverRey(j, dt)
    local V4 = G.V4
    j.anim = j.anim + dt
    if j.golpeT > 0 then j.golpeT = j.golpeT - dt end
    if j.muere then
        j.muere = j.muere - dt
        if rnd() < 0.5 then chispas(j.x + rnd() * j.w, j.y + rnd() * j.h, V4.DS, 4, 80) end
        if j.muere <= 1.2 and not P.muerto then V4.reyVencido() end
        return
    end
    local fac = (P.lento > 0) and 0.5 or 1
    local r = (j.vida <= j.vmax / 2) and 1.35 or 1   -- a la mitad se enoja
    local px, jc = P.x + P.w / 2, j.x + j.w / 2
    local dx = px - jc
    if j.est == "camina" then
        j.dir = dx > 0 and 1 or -1
        j.vx = (abs(dx) < 12) and 0 or j.dir * 34 * r
        j.saltoT = j.saltoT - dt * fac
        if j.saltoT <= 0 then
            j.saltoT = 3.6 / r
            j.est, j.enAire, j.vy, j.vx = "salta", true, -350, max(-170, min(170, dx * 1.1))
            sonar("salto")
        end
        j.tiroT = j.tiroT - dt * fac
        if j.tiroT <= 0 then
            j.tiroT = 2.7 / r
            local a0 = math.atan2((P.y + 8) - (j.y + 14), dx)
            for k = -1, 1 do
                N.balas[#N.balas + 1] = {x = jc, y = j.y + 14, vx = cos(a0 + k * 0.28) * 115, vy = sin(a0 + k * 0.28) * 115, r = 3, tipo = "bolafin", vida = 4}
            end
            sonar("laser")
        end
    end
    j.metT = j.metT - dt * fac
    if j.metT <= 0 then
        j.metT = 4.8 / r
        for _ = 1, 3 do V4.meteoro(max(10, min(W - 10, px + rnd(-70, 70)))) end
    end
    j.vy = min(j.vy + 760 * dt, 500)
    j.x, j.y = max(0, min(W - j.w, j.x + j.vx * dt * fac)), j.y + j.vy * dt
    if j.y + j.h >= N.jefeY then
        j.y = N.jefeY - j.h
        if j.enAire and j.vy > 0 then
            j.enAire, j.est = false, "camina"
            N.temblor = 0.3; sonar("pum"); ondas(j)
        end
        j.vy = 0
    end
    local bx, by, bw, bh = cajaAtaque()
    if bx and j.golpeId ~= P.golpeId and overlap(bx, by, bw, bh, j.x, j.y, j.w, j.h) then
        j.golpeId = P.golpeId
        golpearJefe(danoArma(), "normal", px)
    end
    if not j.muere and overlap(P.x + 1, P.y + 2, P.w - 2, P.h - 2, j.x + 4, j.y + 4, j.w - 8, j.h - 4) then herirJugador(1, jc) end
end
G.V4.jefeBase = Z.actualizarJefe
function Z.actualizarJefe(dt)
    local j = N.jefe
    if j and j.tipo == 5 then return G.V4.moverRey(j, dt) end
    return G.V4.jefeBase(dt)
end
G.V4.dibJefeBase = Z.dibJefe
function Z.dibJefe(j, cx)
    if j.tipo ~= 5 then return G.V4.dibJefeBase(j, cx) end
    local modo = j.muere and "derrota" or ((j.vida <= j.vmax / 2) and "furia" or ((j.est == "salta") and "risa" or "parado"))
    G.V4.EV.dibujarVillano(floor(j.x + j.w / 2 - cx), floor(j.y), 1, j.anim, modo, j.golpeT > 0.04)
end

-- ---------------------------------------------------------------- NINJA DE METAL (robot nuevo): desaparece en humo y sale atras de ti
G.V4.eneNuevo = nuevoEnemigo
nuevoEnemigo = function(tipo, x, y)
    local V4 = G.V4
    local e = V4.eneNuevo(tipo, x, y)
    if tipo == "camina" and N.i >= 2 and not N.dd and not N.jefe and rnd() < 0.25 then e.tipo = "sombra" end
    if e.tipo == "sombra" then e.h, e.t = 16, 1.2 + rnd() end
    if N.dd then e.vida = math.ceil(e.vida * 1.6); e.vmax, e.dd = e.vida, true end   -- en el DOOMSDAY son mas fuertes
    return e
end
function G.V4.pasoSombra(e, dt)
    if e.muere or e.golpeT > 0 then e.humo = nil; return end
    local fac = (P.lento > 0) and 0.4 or 1
    local c = e.x + e.w / 2
    local dx = P.x + P.w / 2 - c
    e.dir = dx > 0 and 1 or -1
    if e.humo then
        e.humo = e.humo - dt * fac
        e.vx = 0
        if rnd() < 0.5 then particula(c + rnd(-6, 6), e.y + rnd(0, 14), 0, -20, 0.4, C.morado, 0, 2) end
        if e.humo <= 0 then
            e.humo = nil
            local lo, hi = N.lock and N.lock[1] or camX, N.lock and N.lock[2] or (camX + W)
            local nx = P.x + ((P.dir > 0) and -28 or (P.w + 16))
            nx = max(lo + 2, min(hi - e.w - 2, nx))
            local s = sueloEn(nx + e.w / 2)
            if s and abs(s - (P.y + P.h)) < 70 and not chocaSolido(nx, s - e.h - 1, e.w, e.h) then
                chispas(c, e.y + 8, C.morado, 8, 60)
                e.x, e.y, e.vy = nx, s - e.h - 0.5, 0
                chispas(nx + e.w / 2, e.y + 8, C.morado, 10, 70)
                sonar("cambio")
            end
        end
    else
        e.t = e.t - dt * fac
        e.vx = (abs(dx) < 4) and 0 or e.dir * e.vel * 1.25 * fac
        if e.suelo and not sueloEn(c + e.dir * 10) then e.vx = 0 end
        if e.t <= 0 and abs(dx) < 150 and abs(dx) > 24 and e.suelo then e.t = 2.8; e.humo = 0.45 end
    end
end
G.V4.eneUpdate = Z.actualizarEnemigos
function Z.actualizarEnemigos(dt)
    for _, e in ipairs(N.enem) do if e.tipo == "sombra" then G.V4.pasoSombra(e, dt) end end
    G.V4.eneUpdate(dt)
end
G.V4.eneDibujar = Z.dibEnemigo
function Z.dibEnemigo(e, cx)
    if e.dd and not e.muere then
        lg.setColor(1, 0.15, 0.35, 0.2 + 0.08 * sin(tiempo * 9)); lg.circle("fill", floor(e.x + e.w / 2 - cx), floor(e.y + e.h / 2), 12)
    end
    if e.tipo ~= "sombra" then return G.V4.eneDibujar(e, cx) end
    if e.muere and floor(e.muere * 20) % 2 == 0 then return end
    if e.humo and floor(e.humo * 24) % 2 == 0 then return end
    FLASH = e.golpeT > 0.12
    lg.push(); lg.translate(floor(e.x + e.w / 2 - cx), floor(e.y + e.h)); lg.scale(e.dir, 1)
    if e.muere then lg.rotate(e.muere * 3 - 1.35) end
    local p = floor(e.anim * 10) % 2
    cj(G.V4.SOM2); rect(-5, -3 - p, 3, 3); rect(2, -3 - (1 - p), 3, 3); rect(-6, -18, 12, 8)
    cj(G.V4.SOM1); rect(-5, -11, 10, 8); rect(-5, -17, 10, 2)
    cj(C.gris); rect(-4, -15, 9, 3)
    cj(e.muere and C.negro or C.rojo); rect(0, -14, 2, 1); rect(3, -14, 2, 1)
    cj(C.morado); rect(-5, -7, 10, 1); rect(-9, -16 + p, 3, 1); rect(-11, -15 - p, 3, 1)
    lg.push(); lg.translate(5, -8); lg.rotate(-0.8 + sin(e.anim * 5) * 0.2)
    cj(C.gris); rect(0, -1, 9, 2); cj(C.cafeO); rect(-2, -1, 2, 2); lg.pop()
    lg.pop()
    FLASH = false
    if e.vida < e.vmax and not e.muere then
        local x = floor(e.x - cx)
        lg.setColor(0, 0, 0, 0.6); rect(x, floor(e.y) - 5, e.w, 2)
        color(C.verde); rect(x, floor(e.y) - 5, floor(e.w * max(0, e.vida) / e.vmax), 2)
    end
end
G.V4.SOM1, G.V4.SOM2 = {0.28, 0.24, 0.4}, {0.15, 0.12, 0.24}
-- las bolas moradas del REY
G.V4.dibBalasBase = Z.dibBalas
function Z.dibBalas(cx)
    G.V4.dibBalasBase(cx)
    for _, b in ipairs(N.balas) do
        local x, y = floor(b.x - cx), floor(b.y)
        if b.tipo == "bolafin" then
            lg.setColor(0.8, 0.25, 1, 0.4); lg.circle("fill", x, y, 5)
            lg.setColor(1, 0.7, 1); lg.circle("fill", x, y, 2.5)
        elseif b.meteoro then
            lg.setColor(1, 0.45, 0.1, 0.55); lg.circle("fill", x - b.vx * 0.04, y - 7, 4)
        end
    end
end
-- ENGRANES y DOOMSITA al apagar robots
G.V4.golpearBase = golpear
golpear = function(e, d, emp)
    local V4 = G.V4
    local vivo = not e.muere
    V4.golpearBase(e, d, emp)
    if vivo and e.muere then
        local x = e.x + e.w / 2
        if rnd() < 0.3 then V4.FJ.agregar("engranes", 1); flotante("+1 ENGRANE", x, e.y - 16, V4.ENG) end
        if (e.dd and rnd() < 0.35) or (e.tipo == "sombra" and rnd() < 0.4) then
            V4.sumarDS(1); flotante("+1 DOOMSITA", x, e.y - 25, C.rosa); chispas(x, e.y, V4.DS, 8, 90)
        end
    end
end

-- ---------------------------------------------------------------- lo que fabricas en la FORJA, funcionando
G.V4.danoBase = danoArma
danoArma = function()
    local d, emp = G.V4.danoBase()
    local h, F = heroe().tipo, G.V4.FJ
    if h == "espada" and F.tiene("espada_ds") then d = d + 2 end
    if h == "baston" and F.tiene("baston") then d = d + 1 end
    return d, emp
end
G.V4.golpearJefeBase = golpearJefe
golpearJefe = function(d, fuente, fx)
    -- el BASTON TALADRO atraviesa el escudo
    if fuente == "normal" and heroe().tipo == "baston" and G.V4.FJ.tiene("baston") then fuente = "especial" end
    return G.V4.golpearJefeBase(d, fuente, fx)
end
G.V4.ataqueBase = empezarAtaque
empezarAtaque = function()
    local n = #N.misBalas
    G.V4.ataqueBase()
    if #N.misBalas > n and heroe().tipo == "estrellas" and G.V4.FJ.tiene("estrellas3") then   -- ESTRELLAS TRIPLES
        local b = N.misBalas[#N.misBalas]
        for s = -1, 1, 2 do
            N.misBalas[#N.misBalas + 1] = {x = b.x, y = b.y, vx = b.vx + ((b.g > 0) and s * 50 or 0), vy = b.vy + ((b.g > 0) and 0 or s * 55),
                g = b.g, hw = 3, hh = 3, vida = b.vida, dmg = b.dmg, aliada = true}
        end
    end
end
G.V4.especialBase = especial
especial = function()
    local F = G.V4.FJ
    if P.esp <= 0 and P.energia < 50 and F.cantidad("te") > 0 then   -- TE DE ENERGIA: se toma solo
        F.usar("te", 1); P.energia = 100
        flotante("TE DE ENERGIA!", P.x + P.w / 2, P.y - 26, C.verde)
    end
    G.V4.especialBase()
end
G.V4.resetBase = resetJugador
resetJugador = function()
    G.V4.resetBase()
    if G.V4.FJ.tiene("traje") then P.corMax = P.corMax + 1; P.cor = P.corMax end
    G.V4.escT, G.V4.premio = 0, nil
end
G.V4.herirBase = herirJugador
herirJugador = function(d, fx)
    local V4 = G.V4
    if P.inv > 0 or P.burbuja > 0 or P.esp > 0 or P.muerto or N.fin then return end
    if V4.escT <= 0 and V4.FJ.tiene("armadura_ds") then   -- ARMADURA DOOMSITA: cada 20 segundos detiene un golpe
        V4.escT = 20
        P.inv = 1.3
        sonar("bloqueo")
        chispas(P.x + P.w / 2, P.y + 8, V4.DS, 18, 110)
        flotante("ESCUDO DOOMSITA!", P.x + P.w / 2, P.y - 12, C.rosa)
        return
    end
    return V4.herirBase(d, fx)
end
function G.V4.aplicar()   -- NUNCHAKUS DE VIENTO: llegan mas lejos
    local largos = G.V4.FJ.tiene("nunchakus")
    ARMAS.nunchakus.alc = largos and 30 or 18
    ARMAS.nunchakus.alto = largos and 26 or 20
end
G.V4.jugadorBase = Z.actualizarJugador
function Z.actualizarJugador(dt)
    local V4, F = G.V4, G.V4.FJ
    local libre = P.esp <= 0 and P.desliz <= 0
    if libre and IN.act.abajo then
        if IN.pres.b and F.cantidad("bombas") > 0 then
            IN.pres.b = false
            F.usar("bombas", 1)
            N.bombas[#N.bombas + 1] = {x = P.x + P.w / 2 + P.dir * 8, y = P.y + 4, vx = P.dir * 120, vy = -150, t = 1.6}
            sonar("swish")
        end
        if IN.pres.x and F.cantidad("bloques") > 0 then IN.pres.x = false; V4.ponerBloque() end
        if IN.pres.y and F.cantidad("reloj") > 0 then
            IN.pres.y = false
            F.usar("reloj", 1); P.lento = 9
            aviso("RELOJ DE ARENA: TODO VA LENTO!", 2, C.azulC); sonar("portal")
        end
    elseif libre and IN.act.arriba and IN.pres.x and F.cantidad("torreta") > 0 then
        IN.pres.x = false; V4.ponerTorre()
    end
    local pa, suelo = IN.pres.a and libre, P.suelo
    V4.jugadorBase(dt)
    -- SANDALIAS NINJA: doble salto para todos
    if pa and not suelo and not P.suelo and P.saltos < 2 and heroe().tipo ~= "estrellas" and F.tiene("sandalias") and not P.muerto then
        P.saltos, P.vy = 2, -245
        sonar("salto"); chispas(P.x + P.w / 2, P.y + P.h, C.naranja, 6, 40)
    end
end
G.V4.dibJugadorBase = Z.dibJugador
function Z.dibJugador(cx)
    G.V4.dibJugadorBase(cx)
    if G.V4.escT <= 0 and not P.muerto and G.V4.FJ.tiene("armadura_ds") then
        lg.setColor(0.8, 0.3, 1, 0.45 + 0.2 * sin(tiempo * 4)); lg.circle("line", floor(P.x + P.w / 2 - cx), floor(P.y + 7), 15)
    end
end

-- ---------------------------------------------------------------- enganches al juego
G.V4.crearBase = crearNivel
crearNivel = function(i)
    local V4 = G.V4
    V4.crearBase(i)
    N.cofres, N.bloques, N.torres, N.bombas = {}, {}, {}, {}
    for k = 1, 3 do   -- 3 cofres por era, repartidos
        local r = rnd()
        local tipo = (i == 1) and ((r < 0.65) and 1 or 2) or ((r < 0.35) and 1 or (r < 0.75) and 2 or 3)
        if V4.forzarCofres then tipo = k end
        V4.ponerCofre(tipo, (N.largo - 500) * k / 3.3 + rnd(-60, 60))
    end
    if V4.forzarCofres then V4.ponerCofre(4, 260) end
end
G.V4.iniciarBase = iniciarNivel
iniciarNivel = function(i) G.V4.cancelar(); G.V4.iniciarBase(i) end
G.V4.portalBase = irPortal
irPortal = function(sel) G.V4.cancelar(); G.V4.portalBase(sel) end
G.V4.juegoBase = Z.actualizarJuego
function Z.actualizarJuego(dt)
    local V4 = G.V4
    V4.juegoBase(dt)
    if estado == "juego" then
        V4.escT = max(0, V4.escT - dt)
        V4.pasoCosas(dt)
        for _, cf in ipairs(N.cofres) do
            if cf.abierto then cf.t = cf.t + dt
            elseif not P.muerto and overlap(P.x, P.y, P.w, P.h, cf.x, cf.y, cf.w, cf.h) then V4.abrirCofre(cf) end
        end
        if V4.premio then V4.premio.t = V4.premio.t - dt; if V4.premio.t <= 0 then V4.premio = nil end end
        V4.pasoDD(dt)
    end
end
G.V4.premiosBase = Z.dibPremios
function Z.dibPremios(cx)
    if #N.cofres > 0 then
        lg.push(); lg.translate(-cx, 0); G.V4.dibujarCofres(); lg.pop()
    end
    G.V4.premiosBase(cx)
    G.V4.dibujarCosas(cx)
end
G.V4.extrasBase = Z.dibExtras
function Z.dibExtras(i) if not N.dd then G.V4.extrasBase(i) end end

-- ---------------------------------------------------------------- OPTIMIZADO: dibujo
-- el marcador se hornea; solo se vuelve a dibujar cuando cambia algo (antes: unas 70 llamadas por cuadro)
G.V4.hudBase = Z.dibHud
function Z.dibHud()
    local V4, K = G.V4, G.V4.hud
    local F = V4.FJ
    local b, o, t, r = F.cantidad("bloques"), F.cantidad("bombas"), F.cantidad("torreta"), F.cantidad("reloj")
    if K.he ~= P.heroe or K.vi ~= P.vidas or K.cm ~= P.corMax or K.co ~= P.cor or K.mo ~= D.monedas or K.pu ~= N.puntos or K.era ~= N.era
        or K.ds ~= D.doomsita or K.b ~= b or K.o ~= o or K.t ~= t or K.r ~= r then
        K.he, K.vi, K.cm, K.co, K.mo, K.pu, K.era = P.heroe, P.vidas, P.corMax, P.cor, D.monedas, N.puntos, N.era
        K.ds, K.b, K.o, K.t, K.r = D.doomsita, b, o, t, r
        if not K.cv then
            K.cv = lg.newCanvas(W, 29); K.cv:setFilter("nearest", "nearest")
            K.q1, K.q2 = lg.newQuad(0, 0, W, 16, W, 29), lg.newQuad(0, 16, W, 13, W, 29)
        end
        local antes = lg.getCanvas()
        lg.push("all"); lg.origin(); lg.setCanvas(K.cv); lg.clear(0, 0, 0, 0)
        lg.setColor(0, 0, 0, 0.55); rect(0, 0, W, 16)
        local h = heroe()
        Z.dibCabeza(P.heroe, 2, 3)
        texto(h.nombre, 17, 2, 1, h.col)
        texto(txtNum("VIDAS ", P.vidas), 17, 9, 1, C.crema)
        for q = 1, P.corMax do Z.dibCorazon(64 + (q - 1) * 8, 1, q <= P.cor) end
        lg.setColor(0.2, 0.15, 0.3); rect(64, 10, 64, 4)
        texto(num(D.monedas), 156, 4, 1, C.oro)
        color(V4.DS); lg.polygon("fill", 194, 2, 198, 6, 194, 11, 190, 6); lg.setColor(1, 0.75, 1); rect(193, 4, 1, 3)
        texto(num(D.doomsita), 201, 4, 1, C.rosa)
        local pts = num(N.puntos)
        texto(pts, W - 3 - textoAncho(pts), 2, 1, C.blanco)
        texto(N.era.corto, W - 3 - textoAncho(N.era.corto), 9, 1, C.cian)
        -- el equipo (va abajo en la pantalla)
        lg.setColor(0, 0, 0, 0.45); rect(0, 16, 76, 13)
        texto("L", 2, 20, 1, C.gris); texto("R", 71, 20, 1, C.gris)
        for q = 1, 4 do
            local x = 7 + (q - 1) * 16
            if q == P.heroe then color(C.blanco); rect(x - 1, 17, 15, 11) end
            Z.dibCabeza(q, x, 18)
        end
        -- lo que traes de la FORJA
        if b + o + t + r > 0 then
            local s = "BLOQUE " .. b .. "  BOMBA " .. o .. "  TORRE " .. t .. "  RELOJ " .. r
            local w = textoAncho(s)
            lg.setColor(0, 0, 0, 0.45); rect(W - w - 6, 19, w + 6, 10)
            texto(s, W - w - 3, 22, 1, V4.ENG)
        end
        lg.setCanvas(antes)
        lg.pop()
    end
    lg.setColor(1, 1, 1, 1)
    lg.setBlendMode("alpha", "premultiplied"); lg.draw(K.cv, K.q1, 0, 0); lg.draw(K.cv, K.q2, 0, H - 13); lg.setBlendMode("alpha")
    -- lo que se mueve: la energia y la moneda
    if P.energia >= 50 then color(ARCOIRIS[floor(tiempo * 8) % 4 + 1]) else color(C.amarillo) end
    rect(64, 10, floor(64 * P.energia / 100), 4)
    color(C.blanco); rect(96, 9, 1, 6)
    if P.energia >= 50 and floor(tiempo * 4) % 2 == 0 then texto("Y!", 131, 9, 1, C.amarillo) end
    Z.dibMoneda(150, 6, tiempo)
    if P.lento > 0 then texto(txtNum("LENTO ", math.ceil(P.lento)), 82, H - 9, 1, C.azulC) end
    if P.burbuja > 0 then texto(txtNum("BURBUJA ", math.ceil(P.burbuja)), 120, H - 9, 1, C.cian) end
    if V4.dd.activo then
        V4.EV.dibujarLluvia(W, H)
        if V4.dd.fase == "lluvia" then
            color(C.negro, 0.55); rect(W / 2 - 50, 18, 100, 11)
            textoCentro(txtNum("DOOMSDAY: AGUANTA ", math.ceil(V4.dd.t)), 21, 1, (floor(tiempo * 3) % 2 == 0) and C.rojo or C.amarillo)
        end
    elseif V4.premio then
        lg.setColor(0, 0, 0, 0.55); rect(0, 70, W, 46)
        textoSombraCentro("SOBREVIVISTE!", 76, 3, C.amarillo)
        textoCentro(V4.premio.s, 96, 1, C.rosa)
        textoCentro("HAY UN COFRE DOOMSITA CERCA", 106, 1, C.crema)
    end
end
-- el cielo morado: 24 franjas en una imagen y las 50 estrellas en una sola llamada
fondoMorado = function()
    local K = G.V4.hud
    if not K.cielo then
        local d = love.image.newImageData(1, 24)
        for k = 0, 23 do d:setPixel(0, k, 0.08 + k * 0.008, 0.04 + k * 0.004, 0.18 + k * 0.012, 1) end
        K.cielo = lg.newImage(d); K.cielo:setFilter("nearest", "nearest")
        K.est = {}
        for i, s in ipairs(ESTR) do K.est[i] = {0, s.y + 0.5, 1, 1, 1, s.a} end
    end
    lg.setColor(1, 1, 1, 1); lg.draw(K.cielo, 0, 0, 0, W, 10)
    for i, s in ipairs(ESTR) do K.est[i][1] = floor((s.x - tiempo * s.v) % W) + 0.5 end
    lg.points(K.est)
end
-- los puntitos del portal: 4 llamadas en vez de 54
function Z.dibPortalGiro(cx, cy, r, t, alfa)
    alfa = alfa or 1
    local K = G.V4.hud
    if not K.anillo then K.anillo = {{}, {}, {}, {}} end
    lg.setColor(0.4, 0.9, 1, 0.18 * alfa); lg.circle("fill", cx, cy, r)
    lg.setColor(0.8, 0.5, 1, 0.22 * alfa); lg.circle("fill", cx, cy, r * 0.65)
    lg.setColor(1, 1, 1, 0.3 * alfa); lg.circle("fill", cx, cy, r * 0.3)
    lg.setPointSize(2)
    for anillo = 1, 4 do
        local rr, n = r * anillo / 4, 6 + anillo * 3
        local giro = t * ((anillo % 2 == 0) and 1 or -1) * (1.6 - anillo * 0.2)
        local q = K.anillo[anillo]
        for k = 0, n - 1 do
            local a = k / n * pi * 2 + giro
            q[k * 2 + 1], q[k * 2 + 2] = floor(cx + cos(a) * rr), floor(cy + sin(a) * rr)
        end
        color(ARCOIRIS[anillo], alfa); lg.points(q)
    end
    lg.setPointSize(1)
end
-- los textos partidos en renglones se guardan
G.V4.envolverBase = envolver
envolver = function(s, ancho)
    local M = G.V4.cache
    M.env = M.env or {}
    local t = M.env[s]
    if not t then t = G.V4.envolverBase(s, ancho); M.env[s] = t end
    return t
end
-- el pastito de la era 1: una tira en vez de 46 rectangulitos
function G.V4.pasto(a, b, cx, y)
    local K = G.V4.hud
    if not K.pasto then
        local d = love.image.newImageData(336, 1)
        for x = 0, 335, 7 do d:setPixel(x, 0, 1, 1, 1, 1) end
        K.pasto = lg.newImage(d); K.pasto:setFilter("nearest", "nearest")
        K.qp = lg.newQuad(0, 0, 320, 1, 336, 1)
    end
    K.qp:setViewport(a % 7, 0, b - a, 1, 336, 1)
    lg.draw(K.pasto, K.qp, a - cx, y)
end

-- ---------------------------------------------------------------- escenas, TITULO, PORTAL y TIENDA
G.V4.updateBase = love.update
function love.update(dt)
    G.V4.updateBase(dt)
    local c = G.V4.cine
    if estado == "ddcine" and c then
        c.t = c.t + min(dt, 1 / 20)
        if c.t > 2 and c.modo == "entra" and G.LG then G.LG.ganar("choque") end
        if c.t >= c.dur or (c.t > 2.2 and (IN.pres.a or IN.pres.start)) then
            estado, G.V4.cine = "juego", nil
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
G.V4.NOVEDAD = {"NUEVO 2.0: DOOMSDAY CON EL REY DEL FIN!", "FORJA, COFRES, BLOQUES Y AJOLOTITO!"}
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
        col = (fase == 1) and C.naranja or V4.ENG
    end
    local w = textoAncho(s)
    color(C.negro, 0.65); rect(floor((W - w) / 2) - 4, y - 2, w + 8, 9)
    textoCentro(s, y, 1, col)
end
G.V4.armarBase = armarTitulo
armarTitulo = function()
    G.V4.armarBase()
    for i, op in ipairs(TITULO_OPS) do if op == "LOGROS" then table.insert(TITULO_OPS, i, "FORJA"); break end end
end
G.V4.tituloUpdate = Z.actualizarTitulo
function Z.actualizarTitulo(dt)
    if (IN.pres.a or IN.pres.start) and TITULO_OPS[menu.titulo] == "FORJA" then sonar("menu"); G.V4.FJ.pantalla(); return end
    G.V4.tituloUpdate(dt)
end
G.V4.portalUpdate = Z.actualizarPortal
function Z.actualizarPortal(dt)
    if IN.pres.y then sonar("menu"); G.V4.FJ.pantalla(); return end
    G.V4.portalUpdate(dt)
end
G.V4.tiendaUpdate = Z.actualizarTienda
function Z.actualizarTienda(dt)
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
    I.espada_ds = function(x, y)
        sc(0.8, 0.3, 1, 0.35); lg.circle("fill", x + 9, y + 7, 7)
        lg.push(); lg.translate(x + 3, y + 13); lg.rotate(-0.8)
        sc(0.6, 0.2, 0.9); rect(2, -2, 14, 4); sc(1, 0.75, 1); rect(2, -2, 13, 1); color(C.cafeO); rect(-3, -1, 4, 3); color(C.oro); rect(1, -4, 2, 8)
        lg.pop()
    end
    I.baston = function(x, y)
        lg.push(); lg.translate(x + 2, y + 14); lg.rotate(-0.8)
        color(C.cafe); rect(0, -1, 12, 3); color(C.cafeC); rect(0, -1, 12, 1)
        sc(0.7, 0.75, 0.85); lg.polygon("fill", 11, -4, 11, 5, 19, 0); sc(1, 1, 1); rect(12, -2, 1, 4); rect(15, -1, 1, 2)
        lg.pop()
    end
    I.estrellas3 = function(x, y)
        Z.dibEstrella(x + 5, y + 5, 0.3, C.cian, 1, 0.8); Z.dibEstrella(x + 11, y + 7, 0.9, C.amarillo, 1, 0.8); Z.dibEstrella(x + 6, y + 12, 0, C.rosa, 1, 0.8)
    end
    I.nunchakus = function(x, y)
        color(C.cafe); rect(x + 2, y + 4, 3, 10); rect(x + 10, y + 4, 3, 10); color(C.cafeC); rect(x + 2, y + 4, 1, 10); rect(x + 10, y + 4, 1, 10)
        color(C.gris); rect(x + 4, y + 2, 2, 1); rect(x + 7, y + 1, 2, 1); rect(x + 10, y + 2, 2, 1)
        sc(0.7, 0.95, 1, 0.8); rect(x + 6, y + 6, 3, 1); rect(x + 14, y + 8, 2, 1); rect(x, y + 11, 2, 1); rect(x + 6, y + 10, 3, 1)
    end
    local function peto(x, y, r, g, b)
        sc(r * 0.6, g * 0.6, b * 0.6); rect(x + 1, y + 2, 4, 4); rect(x + 11, y + 2, 4, 4)
        sc(r, g, b); lg.polygon("fill", x + 3, y + 2, x + 13, y + 2, x + 13, y + 11, x + 8, y + 15, x + 3, y + 11)
        sc(1, 1, 1, 0.45); rect(x + 4, y + 3, 2, 6)
    end
    I.traje = function(x, y) peto(x, y, 0.3, 0.42, 0.72); color(C.blanco); rect(x + 3, y + 9, 10, 1) end
    I.armadura_ds = function(x, y) peto(x, y, 0.55, 0.15, 0.8); color(C.rojo); rect(x + 7, y + 5, 2, 6) end
    I.sandalias = function(x, y)
        color(C.cafe); rect(x + 1, y + 10, 14, 3); color(C.cafeC); rect(x + 1, y + 10, 14, 1); color(C.cafeO); rect(x + 3, y + 13, 2, 2); rect(x + 10, y + 13, 2, 2)
        color(C.rojo); lg.polygon("fill", x + 8, y + 4, x + 4, y + 10, x + 6, y + 10, x + 9, y + 6, x + 12, y + 10, x + 14, y + 10)
        sc(1, 1, 1); rect(x + 1, y + 5, 3, 1); rect(x, y + 7, 3, 1)
    end
    I.bombas = function(x, y)
        sc(0.2, 0.16, 0.26); lg.circle("fill", x + 7, y + 10, 5); sc(0.5, 0.45, 0.6); rect(x + 4, y + 7, 3, 2)
        color(C.cafeC); rect(x + 9, y + 3, 1, 3); color(C.amarillo); rect(x + 10, y + 1, 3, 3); color(C.rojo); rect(x + 11, y + 2, 1, 1)
    end
    I.te = function(x, y)
        color(C.verde); rect(x + 2, y + 6, 10, 8); rect(x + 12, y + 7, 3, 1); rect(x + 14, y + 8, 1, 3); rect(x + 12, y + 11, 3, 1)
        sc(0.75, 1, 0.6); rect(x + 3, y + 6, 8, 2); sc(1, 1, 1, 0.8); rect(x + 4, y + 2, 1, 3); rect(x + 7, y + 1, 1, 4); rect(x + 10, y + 2, 1, 3)
    end
    I.reloj = function(x, y)
        color(C.cafe); rect(x + 2, y + 1, 12, 2); rect(x + 2, y + 13, 12, 2)
        sc(0.75, 0.92, 1); lg.polygon("fill", x + 3, y + 3, x + 13, y + 3, x + 8, y + 8); lg.polygon("fill", x + 3, y + 13, x + 13, y + 13, x + 8, y + 8)
        color(C.oro); lg.polygon("fill", x + 5, y + 5, x + 11, y + 5, x + 8, y + 8); rect(x + 5, y + 11, 6, 2)
    end
    I.bloques = function(x, y) sc(1, 1, 1); lg.draw(G.V4.imgBambu, x, y) end
    I.torreta = function(x, y)
        color(C.cafeO); rect(x + 3, y + 12, 11, 3); color(C.oroO); lg.circle("fill", x + 8, y + 7, 6); color(C.crema); lg.circle("fill", x + 8, y + 7, 4)
        color(C.negro); rect(x + 8, y + 4, 1, 4); rect(x + 8, y + 7, 3, 1); color(C.cian); rect(x + 13, y + 6, 3, 3)
    end
    I.iman_ds = function(x, y)
        sc(0.75, 0.25, 0.9); lg.setLineWidth(3); lg.arc("line", "open", x + 8, y + 7, 5, 0, math.pi); lg.setLineWidth(1)
        sc(0.85, 0.85, 0.9); rect(x + 2, y + 3, 3, 4); rect(x + 11, y + 3, 3, 4); color(C.oro); rect(x + 7, y + 2, 3, 3)
    end
    I.mascota = function(x, y) sc(0.8, 0.4, 1, 0.3); lg.circle("fill", x + 8, y + 8, 8); Z.dibCabeza(1, x + 2, y + 4) end
end
G.V4.RECETAS = {
    {id = "estrellas3", nombre = "ESTRELLAS TRIPLES", cat = "ARMAS", txt = "MANGO LANZA 3 ESTRELLAS", costo = {monedas = 25, engranes = 3}},
    {id = "nunchakus", nombre = "NUNCHAKUS DE VIENTO", cat = "ARMAS", txt = "UVITA PEGA MUCHO MAS LEJOS", costo = {monedas = 30, engranes = 4}},
    {id = "baston", nombre = "BASTON TALADRO", cat = "ARMAS", txt = "CHAPUZON PASA ESCUDOS Y PEGA +1", costo = {monedas = 40, engranes = 6}},
    {id = "espada_ds", nombre = "ESPADA DOOMSITA", cat = "ARMAS", txt = "FRESITA PEGA +2 EN CADA GOLPE", costo = {doomsita = 25, engranes = 8}},
    {id = "traje", nombre = "TRAJE ACOLCHADO", cat = "ARMADURAS", txt = "+1 CORAZON EN CADA ERA", costo = {monedas = 40, engranes = 5}},
    {id = "sandalias", nombre = "SANDALIAS NINJA", cat = "ARMADURAS", txt = "DOBLE SALTO PARA TODOS", costo = {monedas = 35, engranes = 5}},
    {id = "armadura_ds", nombre = "ARMADURA DOOMSITA", cat = "ARMADURAS", txt = "PARA UN GOLPE CADA 20 SEGUNDOS",
     costo = {doomsita = 30, engranes = 10}, requiere = "traje"},
    {id = "bombas", nombre = "BOMBAS PUM", cat = "MUNICION", txt = "ABAJO+B: EXPLOTA EN GRANDE", costo = {monedas = 12, engranes = 2}, cuantos = 3, max = 9},
    {id = "te", nombre = "TE DE ENERGIA", cat = "MUNICION", txt = "Y SIN ENERGIA: SE TOMA SOLO", costo = {monedas = 12, engranes = 2}, cuantos = 2, max = 6},
    {id = "reloj", nombre = "RELOJ DE ARENA", cat = "MUNICION", txt = "ABAJO+Y: TODO LENTO 9 SEGUNDOS", costo = {doomsita = 10, engranes = 3}, cuantos = 2, max = 6},
    {id = "bloques", nombre = "BLOQUES DE BAMBU", cat = "BLOQUES", txt = "ABAJO+X: PON UNO DONDE QUIERAS", costo = {monedas = 8, engranes = 1}, cuantos = 8, max = 48},
    {id = "torreta", nombre = "TORRETA RELOJ", cat = "BLOQUES", txt = "ARRIBA+X: DISPARA SOLA 25 SEG", costo = {doomsita = 12, engranes = 5}, cuantos = 1, max = 3},
    {id = "iman_ds", nombre = "IMAN DE MONEDAS", cat = "OBJETOS", txt = "LAS MONEDAS VUELAN HACIA TI", costo = {doomsita = 10, engranes = 4}},
    {id = "mascota", nombre = "AJOLOTITO", cat = "OBJETOS", txt = "TE SIGUE Y TIRA ESTRELLAS", costo = {doomsita = 20, engranes = 6}},
}
for _, r in ipairs(G.V4.RECETAS) do r.icono = G.V4.ICONO[r.id] end
do   -- BLOQUE DE BAMBU: horneado una vez (antes de la FORJA, que lo usa de icono)
    local d = love.image.newImageData(16, 16)
    for y = 0, 15 do
        for x = 0, 15 do
            local c = x % 4
            local v = (c == 0 and 0.62) or (c == 1 and 1.12) or (c == 2 and 1) or 0.84
            if (y + floor(x / 4) * 5) % 8 == 0 then v = v * 0.66 elseif (y + floor(x / 4) * 5) % 8 == 1 then v = v * 1.14 end
            local r, g, b = 0.62 * v, 0.76 * v, 0.34 * v
            if y == 3 or y == 12 then r, g, b = 0.55, 0.36, 0.18 end   -- las cuerdas
            if x == 0 or y == 0 or x == 15 or y == 15 then r, g, b = 0.2, 0.26, 0.1 end
            d:setPixel(x, y, min(1, r), min(1, g), min(1, b), 1)
        end
    end
    G.V4.imgBambu = lg.newImage(d); G.V4.imgBambu:setFilter("nearest", "nearest")
end
G.V4.FJ = require("forja")
G.V4.FJ.iniciar({
    juego = "ninjasdeltiempo", ancho = W, alto = H,
    materiales = {
        {id = "doomsita", nombre = "DOOMSITA", corto = "DOOMSITA", col = G.V4.DS,
         tener = function() return D and D.doomsita or 0 end,
         gastar = function(n) D.doomsita = max(0, D.doomsita - n); guardarDatos() end},
        {id = "engranes", nombre = "ENGRANES DE ROBOT", corto = "ENGRANES", col = G.V4.ENG},   -- los guarda la FORJA
        {id = "monedas", nombre = "MONEDAS", corto = "MONEDAS", col = C.oro,
         tener = function() return D and D.monedas or 0 end,
         gastar = function(n) D.monedas = max(0, D.monedas - n); guardarDatos() end},
    },
    recetas = G.V4.RECETAS,
    sonarMenu = function() sonar("menu") end,
    alFabricar = function(id)
        G.V4.aplicar()
        if id == "traje" and estado == "pausa" then P.corMax = P.corMax + 1; P.cor = P.cor + 1 end   -- se nota de una vez
    end,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.oscuro, fondo = C.panel},
})
G.V4.FJ.enganchar()
G.V4.cargaBase = love.load
function love.load()
    G.V4.cargaBase()
    G.V4.hornearCofres()
    G.V4.aplicar()
end
-- (2.0) fin

-- MaximotOS: MENU RAPIDO (SELECT en la consola, F1 en la PC): seguir, guardar, cargar, brillo, volumen, salir, apagar
require("menurapido").poner({nombre = "NINJAS DEL TIEMPO", guardar = function() guardarDatos() end})
