-- MaximotOS: MENU RAPIDO (el mismo en todos los juegos Maximot)
-- Se abre con SELECT en la consola (soltandolo solo, sin START) o con F1 / TAB en la PC.
-- Seguir jugando, Guardar partida, Cargar partida, Brillo, Volumen, Salir a la lista, Apagar consola.
--
-- Cada juego lo pone en la ULTIMA linea de su main.lua:
--   require("menurapido").poner({nombre = "KARTS MAXIMOT", guardar = function() ... end})
-- Envuelve love.update / love.draw / las teclas y botones del juego: mientras esta abierto
-- el juego se queda congelado y no recibe botones.

-- local MR = {abierto = false, sel = 1, brillo = 100, volumen = 100, base = 1, t = 0}   (antes)
-- (idea de Maximo) OPTIMIZACION: modo ahorro (30 FPS), ver FPS y temperatura, y si la consola se calienta
-- mucho baja sola a 30 FPS hasta que se enfrie. La basura de memoria se limpia poquito en cada cuadro.
local MR = {abierto = false, sel = 1, brillo = 100, volumen = 100, base = 1, t = 0, ahorro = false, verFps = false, caliente = false, temp = nil}
local lg = love.graphics

-- ---------------------------------------------------------------- letras 5x7
local LETRAS = {
    A = "01110100011000111111100011000110001", B = "11110100011000111110100011000111110",
    C = "01110100011000010000100001000101110", D = "11110100011000110001100011000111110",
    E = "11111100001000011110100001000011111", F = "11111100001000011110100001000010000",
    G = "01110100011000010111100011000101111", H = "10001100011000111111100011000110001",
    I = "01110001000010000100001000010001110", J = "00111000100001000010000101001001100",
    K = "10001100101010011000101001001010001", L = "10000100001000010000100001000011111",
    M = "10001110111010110101100011000110001", N = "10001100011100110101100111000110001",
    O = "01110100011000110001100011000101110", P = "11110100011000111110100001000010000",
    Q = "01110100011000110001101011001001101", R = "11110100011000111110101001001010001",
    S = "01111100001000001110000010000111110", T = "11111001000010000100001000010000100",
    U = "10001100011000110001100011000101110", V = "10001100011000110001100010101000100",
    W = "10001100011000110101101011010101010", X = "10001100010101000100010101000110001",
    Y = "10001100010101000100001000010000100", Z = "11111000010001000100010001000011111",
    ["0"] = "01110100011001110101110011000101110", ["1"] = "00100011000010000100001000010001110",
    ["2"] = "01110100010000100010001000100011111", ["3"] = "11111000100010000010000011000101110",
    ["4"] = "00010001100101010010111110001000010", ["5"] = "11111100001111000001000011000101110",
    ["6"] = "00110010001000011110100011000101110", ["7"] = "11111000010001000100010000100001000",
    ["8"] = "01110100011000101110100011000101110", ["9"] = "01110100011000101111000010001001100",
    ["%"] = "11000110010001000100010001001100011", ["<"] = "00010001000100010000010000010000010",
    [">"] = "01000001000001000001000100010001000", ["?"] = "01110100010000100010001000000000100",
    ["!"] = "00100001000010000100001000000000100", ["."] = "00000000000000000000000000110001100",
    [":"] = "00000011000110000000011000110000000", ["-"] = "00000000000000011111000000000000000",
    [","] = "00000000000000000000011000010001000",
}
local ORDEN = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789%<>?!.:-,"
local fuente, quads

local function hacerFuente()
    local n = #ORDEN
    local img = love.image.newImageData(n * 6, 7)
    quads = {}
    for i = 1, n do
        local ch = ORDEN:sub(i, i)
        local bits = LETRAS[ch]
        for p = 1, 35 do
            if bits:sub(p, p) == "1" then img:setPixel((i - 1) * 6 + (p - 1) % 5, math.floor((p - 1) / 5), 1, 1, 1, 1) end
        end
        quads[ch] = lg.newQuad((i - 1) * 6, 0, 5, 7, n * 6, 7)
    end
    fuente = lg.newImage(img)
    fuente:setFilter("nearest", "nearest")
end

local function ancho(txt, s) return (#txt * 6 - 1) * s end

local function texto(txt, x, y, s)
    x = math.floor(x + 0.5); y = math.floor(y + 0.5)
    for i = 1, #txt do
        local q = quads[txt:sub(i, i)]
        if q then lg.draw(fuente, q, x + (i - 1) * 6 * s, y, 0, s, s) end
    end
end

-- ---------------------------------------------------------------- colores (los del dibujo de Maximo)
local function hex(h) return {tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255} end
local COL = {
    panel = hex("12112a"), fila = hex("1b1a38"), amarillo = hex("ffd93a"), oscuro = hex("0b0b18"),
    letra = hex("f4f2ff"), gris = hex("8f8bb3"), barra = hex("2c2a55"), cian = hex("5ee7ff"),
    verde = hex("4be38a"), rojo = hex("ff5a6e"), rosa = hex("ff8a98"), suave = hex("b9b6d6"),
}
local function color(c, a) lg.setColor(c[1], c[2], c[3], a or 1) end

-- ---------------------------------------------------------------- opciones
local esConsola = love.system.getOS() == "Linux"
local OPS = {
    {id = "seguir", txt = "SEGUIR JUGANDO"},
    {id = "guardar", txt = "GUARDAR PARTIDA"},
    {id = "cargar", txt = "CARGAR PARTIDA"},
    {id = "brillo", txt = "BRILLO"},
    {id = "volumen", txt = "VOLUMEN"},
    {id = "ahorro", txt = "MODO AHORRO"},   -- (optimizacion) 30 FPS: menos calor y mas pila
    {id = "fps", txt = "VER FPS"},          -- (optimizacion) cuadros por segundo y temperatura
    -- {id = "salir", txt = "SALIR A LA LISTA"},   (antes)
    {id = "salir", txt = "SALIR DEL JUEGO"},   -- (idea de Maximo) que se entienda que es para salir
}
-- apagar solo en la consola (en la PC no se apaga la computadora)
if esConsola then OPS[#OPS + 1] = {id = "apagar", txt = "APAGAR CONSOLA"} end

-- ---------------------------------------------------------------- brillo y volumen guardados
-- en la consola se comparten entre todos los juegos (archivo junto a las carpetas de los juegos)
local COMPARTIDO = "../.menurapido.txt"

local function leerAjustes()
    local txt
    if esConsola then
        local f = io.open(COMPARTIDO, "r")
        if f then txt = f:read("*a"); f:close() end
    end
    if not txt and love.filesystem.getInfo("menurapido.txt") then txt = love.filesystem.read("menurapido.txt") end
    if not txt then return end
    local b = tonumber(txt:match("brillo=(%d+)"))
    local v = tonumber(txt:match("volumen=(%d+)"))
    if b then MR.brillo = math.max(30, math.min(100, math.floor(b / 10 + 0.5) * 10)) end
    if v then MR.volumen = math.max(0, math.min(100, math.floor(v / 10 + 0.5) * 10)) end
    MR.ahorro = txt:match("ahorro=1") ~= nil
    MR.verFps = txt:match("fps=1") ~= nil
end

local function guardarAjustes()
    -- local txt = "brillo=" .. MR.brillo .. "\nvolumen=" .. MR.volumen .. "\n"   (antes)
    local txt = "brillo=" .. MR.brillo .. "\nvolumen=" .. MR.volumen .. "\nahorro=" .. (MR.ahorro and 1 or 0) .. "\nfps=" .. (MR.verFps and 1 or 0) .. "\n"
    pcall(love.filesystem.write, "menurapido.txt", txt)
    if esConsola then
        pcall(function() local f = io.open(COMPARTIDO, "w"); if f then f:write(txt); f:close() end end)
    end
end

-- el juego sigue poniendo su volumen (sonido si/no); el menu lo multiplica por el VOLUMEN
local setVolumeReal = love.audio.setVolume
love.audio.setVolume = function(v)
    MR.base = v or 1
    setVolumeReal(MR.base * MR.volumen / 100)
end
local function aplicarVolumen() setVolumeReal(MR.base * MR.volumen / 100) end

-- un "bip" para oir el volumen al moverlo
local bip
local function sonarBip()
    if not bip then
        local n = math.floor(44100 * 0.07)
        local sd = love.sound.newSoundData(n, 44100, 16, 1)
        for i = 0, n - 1 do
            local t = i / 44100
            sd:setSample(i, ((t * 880) % 1 < 0.5 and 0.25 or -0.25) * (1 - i / n))
        end
        bip = love.audio.newSource(sd, "static")
    end
    bip:stop(); bip:play()
end

-- ---------------------------------------------------------------- abrir y cerrar
local pausados
local function abrir()
    if MR.abierto then return end
    MR.abierto, MR.sel, MR.pregunta, MR.aviso = true, 1, nil, nil
    pausados = love.audio.pause()
end

local function cerrar()
    MR.abierto, MR.pregunta = false, nil
    if pausados then love.audio.play(pausados) end
    pausados = nil
    guardarAjustes()
end

local function avisar(txt) MR.aviso, MR.avisoT = txt, 1.6 end

local function guardarJuego()
    if MR.cfg.guardar then
        local ok = pcall(MR.cfg.guardar)
        return ok
    end
    return false
end

local function hacer(id)
    if id == "seguir" then cerrar()
    elseif id == "guardar" then
        if guardarJuego() then avisar("PARTIDA GUARDADA!") else avisar("NO SE PUDO GUARDAR") end
    elseif id == "cargar" then MR.pregunta = "cargar"
    elseif id == "salir" then MR.pregunta = "salir"
    elseif id == "apagar" then MR.pregunta = "apagar"
    end
end

local function confirmar(id)
    MR.pregunta = nil
    if id == "cargar" then
        -- se vuelve a abrir el juego SIN guardar: carga la ultima partida guardada
        guardarAjustes(); MR.sinGuardar = true
        love.event.quit("restart")
    elseif id == "salir" then
        guardarJuego(); guardarAjustes()
        love.event.quit()
    elseif id == "apagar" then
        guardarJuego(); guardarAjustes()
        os.execute("(sleep 1; sync; sudo -n poweroff || poweroff) >/dev/null 2>&1 &")
        love.event.quit()
    end
end

local PREGUNTAS = {
    cargar = {"CARGAR LA ULTIMA PARTIDA?", "LO QUE NO GUARDASTE SE PIERDE"},
    salir = {"SALIR A LA LISTA DE JUEGOS?", "TU PARTIDA SE GUARDA SOLA"},
    apagar = {"APAGAR LA CONSOLA?", "TU PARTIDA SE GUARDA SOLA"},
}

-- acciones: arriba, abajo, izq, der, a, b
local function accion(a)
    if not MR.abierto then return end
    if MR.pregunta then
        if a == "a" then confirmar(MR.pregunta)
        elseif a == "b" then MR.pregunta = nil end
        return
    end
    local op = OPS[MR.sel]
    if a == "arriba" then MR.sel = (MR.sel - 2) % #OPS + 1
    elseif a == "abajo" then MR.sel = MR.sel % #OPS + 1
    elseif a == "izq" or a == "der" then
        local d = (a == "der") and 10 or -10
        if op.id == "brillo" then MR.brillo = math.max(30, math.min(100, MR.brillo + d))
        elseif op.id == "volumen" then MR.volumen = math.max(0, math.min(100, MR.volumen + d)); aplicarVolumen(); sonarBip()
        elseif op.id == "ahorro" then MR.ahorro = not MR.ahorro
        elseif op.id == "fps" then MR.verFps = not MR.verFps end
    elseif a == "a" then
        if op.id == "brillo" or op.id == "volumen" or op.id == "ahorro" or op.id == "fps" then accion("der") else hacer(op.id) end
    elseif a == "b" then cerrar()
    end
end
MR.accion, MR.abrir, MR.cerrar = accion, abrir, cerrar

-- el mismo boton llega dos veces en la consola (el mando y la tecla que manda gptokeyb): una sola cuenta
local ultima = {}
local function entrada(a, origen)
    local t = love.timer.getTime()
    local u = ultima[a]
    if u and u.origen ~= origen and t - u.t < 0.15 then return end
    ultima[a] = {origen = origen, t = t}
    accion(a)
end

local TECLA = {up = "arriba", w = "arriba", down = "abajo", s = "abajo", left = "izq", a = "izq", right = "der", d = "der",
    z = "a", ["return"] = "a", kpenter = "a", space = "a", x = "b", escape = "b", backspace = "b"}
local BOTON = {dpup = "arriba", dpdown = "abajo", dpleft = "izq", dpright = "der", a = "a", b = "b", start = "b", back = "b"}

-- ---------------------------------------------------------------- dibujo
local function dibujarMenu()
    local w, h = lg.getDimensions()
    local u = math.min(w, h) / 800
    local s = math.max(1, math.floor(3 * u + 0.5))          -- tamano de las letras
    local st = math.max(2, math.floor(4.2 * u + 0.5))       -- letras del titulo
    local ss = math.max(1, math.floor(2 * u + 0.5))         -- letras chicas
    color(COL.oscuro, 0.75); lg.rectangle("fill", 0, 0, w, h)

    local pw = math.floor(math.min(w * 0.9, 520 * u * (w > h and 1.15 or 1)))
    local pad, filaH, gap = math.floor(26 * u), math.floor(50 * u), math.floor(9 * u)
    local cabeza = math.floor(st * 7 + 16 * u)
    local ph = pad * 2 + cabeza + #OPS * filaH + (#OPS - 1) * gap
    local pie = math.floor(60 * u)
    if ph + pie > h * 0.98 then   -- pantallas bajitas (640x480): filas mas juntas
        local sobra = ph + pie - h * 0.98
        filaH = math.floor(filaH - sobra / #OPS); ph = pad * 2 + cabeza + #OPS * filaH + (#OPS - 1) * gap
    end
    local px, py = math.floor((w - pw) / 2), math.floor((h - pie - ph) / 2)
    local r = math.floor(18 * u)

    color(COL.panel); lg.rectangle("fill", px, py, pw, ph, r, r)
    color(COL.amarillo); lg.setLineWidth(math.max(2, math.floor(3 * u))); lg.rectangle("line", px, py, pw, ph, r, r)

    -- MENU y el nombre del juego
    local ix, iw = px + pad, pw - pad * 2
    color(COL.amarillo); texto("MENU", ix, py + pad, st)
    local nombre = MR.cfg.nombre or ""
    color(COL.gris); texto(nombre, ix + iw - ancho(nombre, ss), py + pad + (st * 7 - ss * 7) / 2, ss)

    local y = py + pad + cabeza
    for i, op in ipairs(OPS) do
        local elegido = (i == MR.sel)
        color(elegido and COL.amarillo or COL.fila); lg.rectangle("fill", ix, y, iw, filaH, 10 * u, 10 * u)
        local ty = y + (filaH - 7 * s) / 2
        local cl = elegido and COL.oscuro or ((op.id == "apagar") and COL.rosa or COL.letra)
        color(cl); texto(op.txt, ix + 16 * u, ty, s)
        if op.id == "brillo" or op.id == "volumen" then
            local v = (op.id == "brillo") and MR.brillo or MR.volumen
            local bx = ix + 16 * u + ancho("VOLUMEN", s) + 26 * u
            local pct = v .. "%"
            local bw = ix + iw - 16 * u - ancho("100%", ss) - 18 * u - bx
            local bh = math.max(4, math.floor(10 * u))
            local by = y + (filaH - bh) / 2
            color(elegido and COL.oscuro or COL.barra, elegido and 0.35 or 1); lg.rectangle("fill", bx, by, bw, bh, bh / 2, bh / 2)
            color((op.id == "brillo") and COL.cian or COL.verde)
            if v > 0 then lg.rectangle("fill", bx, by, math.max(bh, bw * v / 100), bh, bh / 2, bh / 2) end
            color(elegido and COL.oscuro or COL.suave); texto(pct, ix + iw - 16 * u - ancho(pct, ss), y + (filaH - 7 * ss) / 2, ss)
        elseif op.id == "ahorro" or op.id == "fps" then
            local on = (op.id == "ahorro") and MR.ahorro or MR.verFps
            local v = on and "SI" or "NO"
            if op.id == "ahorro" and MR.caliente and not MR.ahorro then v = "SOLO: CALIENTE" end
            color(elegido and COL.oscuro or (on and COL.verde or COL.suave)); texto(v, ix + iw - 16 * u - ancho(v, s), ty, s)
        end
        y = y + filaH + gap
    end

    -- abajo: A elegir, B cerrar, < > ajustar
    local fy = py + ph + math.floor(22 * u)
    local rb = math.floor(14 * u + 0.5)
    local partes = {{"A", COL.verde, "ELEGIR"}, {"B", COL.rojo, "CERRAR"}, {"< >", COL.gris, "AJUSTAR"}}
    local total, anchos = 0, {}
    for i, p in ipairs(partes) do
        local bw = (#p[1] == 1) and rb * 2 or ancho(p[1], ss) + 20 * u
        anchos[i] = bw
        total = total + bw + 8 * u + ancho(p[3], ss) + ((i < #partes) and 26 * u or 0)
    end
    local x = (w - total) / 2
    for i, p in ipairs(partes) do
        local bw = anchos[i]
        color(p[2]); lg.rectangle("fill", x, fy, bw, rb * 2, rb, rb)
        color(COL.oscuro); texto(p[1], x + (bw - ancho(p[1], ss)) / 2, fy + rb - 7 * ss / 2, ss)
        x = x + bw + 8 * u
        color(COL.letra); texto(p[3], x, fy + rb - 7 * ss / 2, ss)
        x = x + ancho(p[3], ss) + 26 * u
    end

    -- aviso (PARTIDA GUARDADA!)
    if MR.aviso then
        local tw = ancho(MR.aviso, s) + 40 * u
        local ay = py - 7 * s - 30 * u
        if ay < 4 then ay = py + ph - 7 * s - 30 * u end
        color(COL.verde); lg.rectangle("fill", (w - tw) / 2, ay, tw, 7 * s + 20 * u, 8 * u, 8 * u)
        color(COL.oscuro); texto(MR.aviso, (w - ancho(MR.aviso, s)) / 2, ay + 10 * u, s)
    end

    -- pregunta (seguro?)
    if MR.pregunta then
        local p = PREGUNTAS[MR.pregunta]
        local qw = math.min(w * 0.94, math.max(ancho(p[1], s), ancho(p[2], ss)) + 60 * u)
        local qh = 7 * s + 7 * ss * 2 + 70 * u
        local qx, qy = (w - qw) / 2, (h - qh) / 2
        color(COL.oscuro, 0.5); lg.rectangle("fill", 0, 0, w, h)
        color(COL.panel); lg.rectangle("fill", qx, qy, qw, qh, r, r)
        color((MR.pregunta == "apagar") and COL.rosa or COL.amarillo); lg.rectangle("line", qx, qy, qw, qh, r, r)
        color(COL.letra); texto(p[1], (w - ancho(p[1], s)) / 2, qy + 20 * u, s)
        color(COL.suave); texto(p[2], (w - ancho(p[2], ss)) / 2, qy + 20 * u + 7 * s + 12 * u, ss)
        local l = "A: SI     B: NO"
        color(COL.amarillo); texto(l, (w - ancho(l, ss)) / 2, qy + qh - 20 * u - 7 * ss, ss)
    end
end

-- ---------------------------------------------------------------- poner en el juego
function MR.poner(cfg)
    MR.cfg = cfg or {}
    hacerFuente()
    leerAjustes()
    aplicarVolumen()

    local juego = {
        update = love.update, draw = love.draw, quit = love.quit,
        keypressed = love.keypressed, keyreleased = love.keyreleased, textinput = love.textinput,
        gamepadpressed = love.gamepadpressed, gamepadreleased = love.gamepadreleased, gamepadaxis = love.gamepadaxis,
        joystickpressed = love.joystickpressed, joystickreleased = love.joystickreleased,
        joystickaxis = love.joystickaxis, joystickhat = love.joystickhat,
        mousepressed = love.mousepressed, mousereleased = love.mousereleased,
    }
    MR.juego = juego
    local selectSolo, selectT = false, -1

    -- (optimizacion) la memoria se limpia poquito a poquito, sin tirones (y la consola usa menos RAM)
    -- collectgarbage("setpause", 120)   (antes: la limpieza trabajaba de mas y gastaba procesador)
    -- collectgarbage("setstepmul", 200)   (antes)
    local tempT, fpsCuenta, fpsT = 0, 0, 0
    local function leerTemp()
        if not esConsola then return end
        local f = io.open("/sys/class/thermal/thermal_zone0/temp", "r")
        if not f then return end
        local v = tonumber(f:read("*l") or "")
        f:close()
        if v then MR.temp = (v > 1000) and math.floor(v / 1000) or v end
        -- si se calienta mucho baja sola a 30 FPS; vuelve cuando se enfria
        if MR.temp then
            -- if MR.temp >= 72 and not MR.caliente then MR.caliente = true; avisar("CONSOLA CALIENTE: MODO AHORRO")   (antes: 72 era muy poco y se sentia lento)
            -- elseif MR.temp <= 64 then MR.caliente = false end   (antes)
            if MR.temp >= 82 and not MR.caliente then MR.caliente = true; avisar("CONSOLA CALIENTE: MODO AHORRO")
            elseif MR.temp <= 74 then MR.caliente = false end
        end
    end
    MR.leerTemp = leerTemp

    function love.update(dt)
        if MR.aviso then MR.avisoT = MR.avisoT - dt; if MR.avisoT <= 0 then MR.aviso = nil end end
        tempT = tempT - dt
        if tempT <= 0 then tempT = 2; leerTemp() end
        fpsCuenta, fpsT = fpsCuenta + 1, fpsT + dt
        if fpsT >= 1 then MR.fps = math.floor(fpsCuenta / fpsT + 0.5); fpsCuenta, fpsT = 0, 0 end
        if MR.abierto then return end
        -- (optimizacion) despues de un tiron (cargar, guardar) el juego no da un salto gigante
        if dt > 1 / 15 then dt = 1 / 15 end
        if juego.update then juego.update(dt) end
        -- collectgarbage("step", 1)   (antes: limpiar cada cuadro gastaba procesador)
    end

    -- (optimizacion) FPS: 60 normal, 30 en MODO AHORRO o si esta caliente, 20 con el menu abierto
    local proximo = 0
    local function limitar()
        local fps = MR.abierto and 20 or ((MR.ahorro or MR.caliente) and 30 or 60)
        -- a 60 no se frena: la pantalla (vsync) ya lo hace. Frenar aqui hacia que a veces se saltara cuadros (lag)
        if fps >= 60 then proximo = love.timer.getTime(); return end
        local ahora = love.timer.getTime()
        if proximo - ahora > 0.2 then proximo = ahora end
        if proximo > ahora then love.timer.sleep(proximo - ahora); ahora = proximo end
        proximo = math.max(proximo + 1 / fps, ahora)
    end

    function love.draw()
        if juego.draw then juego.draw() end
        lg.push("all")
        lg.origin(); lg.setCanvas(); lg.setScissor(); lg.setShader(); lg.setBlendMode("alpha")
        local w, h = lg.getDimensions()
        if MR.brillo < 100 then lg.setColor(0, 0, 0, 1 - MR.brillo / 100); lg.rectangle("fill", 0, 0, w, h) end
        if MR.abierto then dibujarMenu() end
        if MR.verFps then
            local u = math.min(w, h) / 800
            local s2 = math.max(1, math.floor(2 * u + 0.5))
            local t = (MR.fps or 0) .. " FPS" .. (MR.temp and ("  " .. MR.temp .. "C") or "") .. ((MR.ahorro or MR.caliente) and "  AHORRO" or "")
            local tw = ancho(t, s2)
            color(COL.oscuro, 0.7); lg.rectangle("fill", w - tw - 8 * s2, 2 * s2, tw + 6 * s2, 11 * s2)
            color((MR.temp and MR.temp >= 82) and COL.rosa or COL.verde); texto(t, w - tw - 5 * s2, 4 * s2, s2)
        end
        -- avisos con el juego corriendo (CONSOLA CALIENTE)
        if MR.aviso and not MR.abierto then
            local u = math.min(w, h) / 800
            local s2 = math.max(1, math.floor(2 * u + 0.5))
            local tw = ancho(MR.aviso, s2)
            color(COL.oscuro, 0.8); lg.rectangle("fill", (w - tw) / 2 - 6 * s2, h - 18 * s2, tw + 12 * s2, 12 * s2)
            color(COL.amarillo); texto(MR.aviso, (w - tw) / 2, h - 15 * s2, s2)
        end
        lg.pop()
        limitar()
    end

    -- function love.quit()   (antes)
    --     if MR.sinGuardar then return false end   -- CARGAR PARTIDA: no guardar lo de ahorita
    --     if juego.quit then return juego.quit() end
    -- end
    function love.quit()
        if MR.sinGuardar then return false end   -- CARGAR PARTIDA: no guardar lo de ahorita
        if juego.quit and juego.quit() then return true end   -- el juego pidio no cerrar
        -- (arreglo, lo encontro Maximo) en la consola el sonido a veces se traba al cerrar
        -- (ALSA "Broken pipe") y LOVE se queda esperando para siempre: pantalla negra.
        -- La partida ya se guardo arriba, asi que se cierra el juego de golpe y se regresa a la lista.
        if esConsola then
            pcall(love.audio.stop)
            os.execute("sync; kill -9 $PPID")
        end
        return false
    end

    function love.keypressed(k, sc, rep)
        if k == "f1" or k == "tab" then
            if MR.abierto then cerrar() else abrir() end
            return
        end
        -- la tecla ESC que manda gptokeyb junto con SELECT: no le llega al juego
        if k == "escape" and love.timer.getTime() - selectT < 0.3 then return end
        if MR.abierto then
            if TECLA[k] then entrada(TECLA[k], "tecla") end
            return
        end
        if juego.keypressed then juego.keypressed(k, sc, rep) end
    end
    function love.keyreleased(...) if not MR.abierto and juego.keyreleased then juego.keyreleased(...) end end
    function love.textinput(...) if not MR.abierto and juego.textinput then juego.textinput(...) end end

    function love.gamepadpressed(js, b)
        if b == "back" then
            -- SELECT: el menu se abre al soltarlo (si no se apreto START: SELECT+START es salir)
            selectSolo, selectT = true, love.timer.getTime()
            if MR.abierto then entrada("b", "mando"); selectSolo = false end
            return
        end
        selectSolo = false
        if MR.abierto then
            if BOTON[b] then entrada(BOTON[b], "mando") end
            return
        end
        if juego.gamepadpressed then juego.gamepadpressed(js, b) end
    end
    function love.gamepadreleased(js, b)
        if b == "back" then
            selectT = love.timer.getTime()
            if selectSolo then selectSolo = false; abrir() end
            return
        end
        if not MR.abierto and juego.gamepadreleased then juego.gamepadreleased(js, b) end
    end
    local function pasar(nombre)
        return function(...) if not MR.abierto and juego[nombre] then juego[nombre](...) end end
    end
    for _, n in ipairs({"gamepadaxis", "joystickpressed", "joystickreleased", "joystickaxis", "joystickhat", "mousepressed", "mousereleased"}) do
        love[n] = pasar(n)
    end
    -- los juegos que leen love.handlers directo tambien usan las nuevas
    if love.handlers then
        for _, n in ipairs({"keypressed", "keyreleased", "textinput", "gamepadpressed", "gamepadreleased", "gamepadaxis",
            "joystickpressed", "joystickreleased", "joystickaxis", "joystickhat", "mousepressed", "mousereleased"}) do
            love.handlers[n] = function(...) if love[n] then return love[n](...) end end
        end
    end
    return MR
end

return MR
