-- Interfaz: titulo, intro, ayuda, HUD, dialogos, pausa (objetos/mapa/opciones), tienda, estaciones, fin
local UI = {}
PA.UI = UI
local lg = love.graphics
local F = require("fuente")
local D = require("dibujo3d")
local Dt = require("datos")
local G = require("g3d")
local Snd = require("sonido")
local Sala = require("sala")
local Mo = require("modelos")
local Ent = require("entidades")
local Juego = require("juego")
local Sav = require("guardar")
local Hi = require("historia")
local sin, cos, floor, min, max, pi = math.sin, math.cos, math.floor, math.min, math.max, math.pi
local H = D.hex
local W, HH = 640, 480
local utf8 = require("utf8")
local function largoU(t) return utf8.len(t) or #t end

local BLANCO = {1, 1, 1, 1}
local AMARILLO = {1, 0.88, 0.3, 1}
local GRIS = {0.7, 0.72, 0.8, 1}
local ROJO = {1, 0.45, 0.4, 1}
local VERDE = {0.5, 1, 0.5, 1}

-- ===================================================== utilidades de dibujo
local function caja(x, y, w, h, alfa)
    lg.setColor(0.05, 0.04, 0.14, alfa or 0.88)
    lg.rectangle("fill", x, y, w, h, 6, 6)
    lg.setColor(1, 0.85, 0.45, 1)
    lg.setLineWidth(2)
    lg.rectangle("line", x + 1, y + 1, w - 2, h - 2, 6, 6)
    lg.setColor(0.55, 0.4, 0.9, 1)
    lg.rectangle("line", x + 4, y + 4, w - 8, h - 8, 4, 4)
    lg.setLineWidth(1)
end
UI.caja = caja

local function textoLineas(txt, x, y, ancho, c, s)
    local lineas = F.partir(txt, ancho / s)
    for i, l in ipairs(lineas) do F.t(l, x, y + (i - 1) * 11 * s, c, s) end
    return #lineas
end

local function tiempoTxt(t)
    t = floor(t or 0)
    return string.format("%d:%02d", floor(t / 3600), floor(t / 60) % 60)
end

local function boton(txt, x, y, c)
    -- circulo con letra del boton
    lg.setColor(c or {0.2, 0.2, 0.3, 1})
    lg.circle("fill", x, y, 10)
    lg.setColor(1, 1, 1, 0.9)
    lg.circle("line", x, y, 10)
    F.tc(txt, x + 1, y - 7, BLANCO, 2, false)
end

-- ===================================================== estado inicial
function UI.iniciar()
    UI.c3d = lg.newCanvas(320, 240)
    UI.c3d:setFilter("linear", "linear")
    UI.pantalla = lg.newCanvas(W, HH)
    UI.pantalla:setFilter("nearest", "nearest")
    local o = Sav.cargarOpciones()
    PA.opciones = o
    Snd.ponerMusica(o.musica ~= false)
    Snd.sonidoOn = (o.sonido ~= false)
    UI.irTitulo()
end

-- escena 3D de fondo para titulo / final
local function escena(sx, sy, era, estacion)
    PA.save = PA.save or Juego.saveNueva()
    if estacion then PA.save.estaciones[Dt.region(sx, sy)] = estacion end
    PA.save.era = era or "presente"
    local s = Sala.mundo(sx, sy)
    Juego.prepararSala(s)
    Juego.nuevoJugador(9.5 * 16, 9 * 16, 0)
    PA.jug.ang = 0
end

function UI.irTitulo()
    PA.estado = "titulo"
    PA.menu = {sub = "inicio", sel = 1, t = 0}
    PA.dlg = nil
    PA.premio = nil
    PA.trans = nil
    PA.fijo = nil
    PA.save = Juego.saveNueva()
    PA.ranura = nil
    escena(3, 3, "presente")
    Juego.extra3D = function()
        Mo.sombra(11 / 1, 9, 0.3)
        Mo.dibujarHumanoide(Mo.persona("aurora"), {x = 10.9, z = 9.1, yaw = -0.4, t = G.tiempo, anda = false})
    end
    Snd.musica("titulo")
end

-- ===================================================== dialogos
function UI.dialogo(lineas, nombre, alTerminar)
    PA.dlg = {lineas = lineas, i = 1, n = 0, nombre = nombre, fn = alTerminar}
end

local function dlgBoton(b)
    local d = PA.dlg
    if b ~= "a" and b ~= "b" then return end
    local largo = largoU(d.lineas[d.i])
    if d.n < largo then d.n = largo; return end
    d.i = d.i + 1
    d.n = 0
    Snd.sonar("texto", 1.2)
    if d.i > #d.lineas then
        PA.dlg = nil
        if d.fn then d.fn() end
    end
end

local function dibujarDialogo()
    local d = PA.dlg
    if not d then return end
    local y = HH - 132
    caja(16, y, W - 32, 120)
    if d.nombre then
        local w = F.ancho(d.nombre, 2) + 24
        caja(28, y - 24, w, 30)
        F.t(d.nombre, 40, y - 16, AMARILLO, 2)
    end
    local txt = d.lineas[d.i] or ""
    local lineas = F.partir(txt, (W - 72) / 2)
    local resto = floor(d.n)
    for i, l in ipairs(lineas) do
        if resto <= 0 then break end
        local n = utf8.len(l) or #l
        local parte = l
        if resto < n then parte = l:sub(1, (utf8.offset(l, resto + 1) or (#l + 1)) - 1) end
        if i <= 4 then F.t(parte, 36, y + 18 + (i - 1) * 24, BLANCO, 2) end
        resto = resto - n - 1
    end
    if d.n >= largoU(txt) and floor(G.tiempo * 3) % 2 == 0 then
        lg.setColor(1, 0.85, 0.3, 1)
        lg.polygon("fill", W - 46, y + 98, W - 34, y + 98, W - 40, y + 106)
    end
end

-- ===================================================== botones
function UI.boton(b)
    local e = PA.estado
    if e == "cine" then if not PA.trans then Hi.boton(b) end; return end
    if PA.dlg and e ~= "titulo" then dlgBoton(b); return end
    if PA.trans then return end
    local f = UI["boton_" .. e]
    if f then f(b) end
end

-- ----- titulo
function UI.boton_titulo(b)
    local m = PA.menu
    if m.sub == "inicio" then
        if b == "a" or b == "start" then m.sub = "ranuras"; m.sel = 1; Snd.sonar("acepta") end
        return
    end
    if b == "arriba" then m.sel = (m.sel - 2) % 4 + 1; m.borrar = nil; Snd.sonar("menu")
    elseif b == "abajo" then m.sel = m.sel % 4 + 1; m.borrar = nil; Snd.sonar("menu")
    elseif b == "b" then m.sub = "inicio"; m.borrar = nil
    elseif m.sel == 4 then
        if b == "a" or b == "izq" or b == "der" then
            PA.opciones.musica = not (PA.opciones.musica ~= false)
            Snd.ponerMusica(PA.opciones.musica)
            Sav.guardarOpciones(PA.opciones)
            Snd.sonar("menu")
        end
    elseif b == "x" then
        if Sav.info(m.sel) then
            if m.borrar == m.sel then Sav.borrar(m.sel); m.borrar = nil; Snd.sonar("romper")
            else m.borrar = m.sel; Snd.sonar("error") end
        end
    elseif b == "a" or b == "start" then
        m.borrar = nil
        Snd.sonar("acepta")
        Juego.extra3D = nil
        if Sav.cargar(m.sel) then
            Juego.fundido(function()
                PA.estado = "juego"
                Juego.empezarPartida()
            end, 0.8)
        else
            PA.save = Juego.saveNueva()
            PA.ranura = m.sel
            Sav.guardar()
            Juego.fundido(function()
                Hi.intro(function()
                    PA.estado = "ayuda"
                    PA.menu = {t = 0, despues = "juego"}
                end)
            end, 0.8)
        end
    end
end

-- ----- intro
local INTRO = {
    "En el Reino de las Cuatro Estaciones, la primavera, el verano, el otoño y el invierno llegaban siempre a tiempo.",
    "Pero un día el malvado REY ECLIPSE robó los Cristales de Estación y congeló el tiempo.",
    "Y se llevó a la PRINCESA AURORA a su castillo oscuro, al noreste del reino.",
    "Máximo, el chico de la gorra roja, tomó su mochila y dijo: ¡Yo la voy a rescatar!",
}
function UI.boton_intro(b)
    if b == "a" or b == "start" or b == "b" then
        local m = PA.menu
        m.pag = m.pag + 1
        Snd.sonar("texto")
        if m.pag > #INTRO or b == "start" then
            PA.estado = "ayuda"
            PA.menu = {t = 0, despues = "juego"}
        end
    end
end

-- ----- ayuda
function UI.boton_ayuda(b)
    if b == "a" or b == "start" or b == "b" then
        Snd.sonar("acepta")
        if PA.menu.despues == "juego" then
            Juego.fundido(function()
                PA.estado = "juego"
                PA.save.ayuda = true
                Juego.empezarPartida()
                UI.dialogo({"¡Estamos en la plaza! Habla con el Abuelo Tomás (botón A) para recibir la espada."}, "Chispa")
            end, 0.8)
        else
            PA.estado = "pausa"
            PA.menu = PA.menu.volver
        end
    end
end

-- ----- juego
function UI.boton_juego(b)
    if PA.premio then return end
    local j = PA.jug
    if j and (j.cayendo or j.jalado) then return end
    local sv = PA.save
    if b == "a" then
        if not Juego.interactuar() then Juego.atacar() end
    elseif b == "b" then Juego.usarItem(sv.eqB)
    elseif b == "x" then Juego.usarItem(sv.eqX)
    elseif b == "y" then Juego.magia()
    elseif b == "l1" then Juego.fijar()
    elseif b == "r1" then Juego.centrar = true; PA.fijo = nil
    elseif b == "start" then
        PA.estado = "pausa"
        PA.menu = {tab = 1, sel = 1, t = 0}
        Snd.sonar("menu")
    end
end

-- ----- pausa
local TABS = {"OBJETOS", "MAPA", "OPCIONES", "DIARIO"}
local OPC = {"Guardar partida", "Música", "Sonido", "Controles", "Salir al título"}
function UI.boton_pausa(b)
    local m = PA.menu
    local sv = PA.save
    if b == "start" or (b == "b" and m.tab ~= 1) then PA.estado = "juego"; Snd.sonar("menu"); m.msg = nil; return end
    if b == "l1" or (b == "izq" and m.tab ~= 1) then m.tab = (m.tab - 2) % 4 + 1; m.sel = 1; Snd.sonar("menu"); return end
    if b == "r1" or (b == "der" and m.tab ~= 1) then m.tab = m.tab % 4 + 1; m.sel = 1; Snd.sonar("menu"); return end
    if m.tab == 1 then
        local n = #Dt.ORDEN_ITEMS
        if b == "izq" then
            if (m.sel - 1) % 4 == 0 then m.tab = 4; m.sel = 1 else m.sel = m.sel - 1 end
            Snd.sonar("menu")
        elseif b == "der" then
            if m.sel % 4 == 0 then m.tab = 2; m.sel = 1 else m.sel = m.sel + 1 end
            Snd.sonar("menu")
        elseif b == "arriba" then m.sel = (m.sel > 4) and m.sel - 4 or m.sel + 4; Snd.sonar("menu")
        elseif b == "abajo" then m.sel = (m.sel > 4) and m.sel - 4 or m.sel + 4; Snd.sonar("menu")
        elseif b == "b" or b == "x" or b == "a" then
            local id = Dt.ORDEN_ITEMS[m.sel]
            if sv.items[id] and Dt.ASIGNABLES[id] then
                if b == "x" then
                    if sv.eqB == id then sv.eqB = sv.eqX end
                    sv.eqX = id
                else
                    if sv.eqX == id then sv.eqX = sv.eqB end
                    sv.eqB = id
                end
                Snd.sonar("acepta")
            elseif b == "b" then PA.estado = "juego"; Snd.sonar("menu")
            else Snd.sonar("error") end
        end
    elseif m.tab == 3 then
        if b == "arriba" then m.sel = (m.sel - 2) % #OPC + 1; Snd.sonar("menu")
        elseif b == "abajo" then m.sel = m.sel % #OPC + 1; Snd.sonar("menu")
        elseif b == "a" then
            if m.sel == 1 then
                Juego.guardarPos()
                if Sav.guardar() then m.msg = "¡Partida guardada!"; Snd.sonar("acepta") else m.msg = "No se pudo guardar"; Snd.sonar("error") end
            elseif m.sel == 2 then
                PA.opciones.musica = not (PA.opciones.musica ~= false)
                Snd.ponerMusica(PA.opciones.musica)
                Sav.guardarOpciones(PA.opciones)
            elseif m.sel == 3 then
                PA.opciones.sonido = not (PA.opciones.sonido ~= false)
                Snd.sonidoOn = PA.opciones.sonido
                Sav.guardarOpciones(PA.opciones)
                Snd.sonar("menu")
            elseif m.sel == 4 then
                PA.estado = "ayuda"
                PA.menu = {t = 0, despues = "pausa", volver = m}
            elseif m.sel == 5 then
                Juego.guardarPos()
                Sav.guardar()
                Juego.fundido(function() UI.irTitulo() end, 0.8)
            end
        end
    end
end

-- ----- selector de estacion
local ESTS = {"primavera", "verano", "otono", "invierno"}
local NOMBRE_EST = {primavera = "PRIMAVERA", verano = "VERANO", otono = "OTOÑO", invierno = "INVIERNO"}
function UI.boton_estacion(b)
    local m = PA.menu
    if b == "izq" then m.sel = (m.sel - 2) % 4 + 1; Snd.sonar("menu")
    elseif b == "der" then m.sel = m.sel % 4 + 1; Snd.sonar("menu")
    elseif b == "b" then PA.estado = "juego"
    elseif b == "a" or b == "y" then
        PA.estado = "juego"
        local e = ESTS[m.sel]
        if e ~= PA.sala.estacion then Juego.cambiarEstacion(e) end
    end
end

-- ----- tienda
function UI.abrirTienda(lista, titulo)
    PA.estado = "tienda"
    PA.menu = {lista = lista, titulo = titulo, sel = 1, t = 0}
end
function UI.boton_tienda(b)
    local m = PA.menu
    local n = #m.lista + 1
    if b == "arriba" then m.sel = (m.sel - 2) % n + 1; Snd.sonar("menu")
    elseif b == "abajo" then m.sel = m.sel % n + 1; Snd.sonar("menu")
    elseif b == "b" or (b == "a" and m.sel == n) then PA.estado = "juego"; Snd.sonar("menu")
    elseif b == "a" then
        local it = m.lista[m.sel]
        local sv = PA.save
        if it.id == "piezaTienda" and sv.tiendaPieza then Snd.sonar("error"); m.msg = "¡Ya no quedan!"; return end
        if sv.gemas < it.precio then Snd.sonar("error"); m.msg = "No tienes gemas suficientes"; return end
        sv.gemas = sv.gemas - it.precio
        if it.id == "piezaTienda" then sv.tiendaPieza = true end
        Juego.dar(it.id, it.id ~= "piezaTienda")
        m.msg = "¡Gracias por tu compra!"
        Snd.sonar("gema")
    end
end

-- ----- game over
function UI.boton_gameover(b)
    local m = PA.menu
    if m.t < 1 then return end
    if b == "arriba" or b == "abajo" then m.sel = 3 - m.sel; Snd.sonar("menu")
    elseif b == "a" or b == "start" then
        local sv = PA.save
        sv.vida = 6
        PA.fijo = nil
        if m.sel == 1 then
            Juego.fundido(function()
                PA.estado = "juego"
                Juego.mazActual, Juego.regionActual = nil, nil
                Juego.empezarPartida()
            end, 0.8)
        else
            Sav.guardar()
            Juego.fundido(function() UI.irTitulo() end, 0.8)
        end
    end
end

-- ----- final
local FINAL = {
    "¡El Rey Eclipse fue vencido! Los Cristales de Estación volvieron a brillar.",
    "La Princesa Aurora era libre. -¡Gracias, Máximo! ¡Eres muy valiente!",
    "La primavera llegó a todo el reino, y el tiempo volvió a caminar.",
    "Y Máximo volvió a la Aldea Brisa... listo para la próxima aventura.",
}
function UI.empezarFinal()
    PA.fijo = nil
    PA.jefe = nil
    Hi.final(function() UI.creditos() end)
end
function UI.creditos()
    PA.estado = "final"
    PA.menu = {pag = #FINAL + 1, t = 1, creditos = true, ct = 0}
    PA.fijo = nil
    PA.jefe = nil
    escena(3, 2, "presente", "primavera")
    Juego.extra3D = function()
        Mo.sombra(10.9, 9.1, 0.3)
        Mo.dibujarHumanoide(Mo.persona("aurora"), {x = 10.9, z = 9.1, yaw = -0.6, t = G.tiempo, anda = false, brazoArriba = floor(G.tiempo) % 2 == 0})
    end
    Snd.musica("final")
end
function UI.boton_final(b)
    local m = PA.menu
    if m.t < 0.8 then return end
    if b ~= "a" and b ~= "start" then return end
    if not m.creditos then
        m.pag = m.pag + 1
        m.t = 0
        Snd.sonar("texto")
        if m.pag > #FINAL then m.creditos = true; m.ct = 0 end
    elseif m.ct > 6 then
        Juego.extra3D = nil
        Juego.fundido(function() UI.irTitulo() end, 1)
    end
end

-- ===================================================== actualizar
function UI.actualizar(dt)
    local e = PA.estado
    local m = PA.menu
    if m then m.t = (m.t or 0) + dt end
    if PA.trans then
        local tr = PA.trans
        tr.t = tr.t + dt
        if not tr.hecho and tr.t >= tr.dur / 2 then tr.hecho = true; tr.accion() end
        if tr.t >= tr.dur then PA.trans = nil end
        if PA.estado == "juego" and PA.jug then
            G.tiempo = G.tiempo + dt
            Juego.camara(dt)
            return
        end
        e = PA.estado
    end
    if PA.dlg then
        local d = PA.dlg
        local antes = floor(d.n)
        d.n = min(largoU(d.lineas[d.i] or ""), d.n + dt * 50)
        if floor(d.n) ~= antes and floor(d.n) % 3 == 0 then Snd.sonar("texto", 1.5) end
    end
    if e == "juego" then
        if PA.dlg then
            G.tiempo = G.tiempo + dt
            Juego.camara(dt)
            return
        end
        Juego.actualizar(dt)
    elseif e == "titulo" or e == "intro" or e == "ayuda" or e == "final" then
        G.tiempo = G.tiempo + dt
        if PA.estado ~= e then return end
        -- camara en orbita
        local a = G.tiempo * 0.15
        local cx, cz = 10, 8
        G.camara(cx + sin(a) * 9, 4.5, cz + cos(a) * 9, cx, 0.8, cz)
        if e == "final" then
            local mm = PA.menu
            if mm.creditos then mm.ct = (mm.ct or 0) + dt end
            if love.math.random() < dt * 3 then
                local x, y = love.math.random(40, 280), love.math.random(40, 200)
                local c = ({{1, 0.4, 0.6}, {1, 0.9, 0.3}, {0.5, 0.8, 1}, {0.6, 1, 0.5}})[love.math.random(1, 4)]
                for i = 1, 18 do
                    local ang = i / 18 * 2 * pi
                    Ent.particula(x, y, cos(ang) * 50, sin(ang) * 50 - 80, 1.2, c, 2, 30)
                end
                Snd.sonar("cristal", 1 + love.math.random() * 0.5)
            end
            Ent.actualizarParticulas(dt)
        end
    elseif e == "cine" then
        G.tiempo = G.tiempo + dt
        Hi.actualizar(dt)
        Ent.actualizarParticulas(dt)
    elseif e == "gameover" or e == "pausa" or e == "estacion" or e == "tienda" then
        G.tiempo = G.tiempo + dt
    end
end

-- ===================================================== HUD
local function hud()
    local sv = PA.save
    -- fondo para que se lean corazones y gemas sobre el cielo
    local filas = floor((sv.vidaMax - 1) / 8) + 1
    lg.setColor(0.05, 0.04, 0.14, 0.55)
    local anchoInf = 100 + (sv.items.bombas and 60 or 0) + ((PA.sala and PA.sala.tipo == "maz") and 80 or 0)
    lg.rectangle("fill", 6, 6, max(anchoInf, min(8, sv.vidaMax) * 24 + 12), filas * 22 + 38, 6, 6)
    -- corazones
    local n = sv.vidaMax
    for i = 1, n do
        local fila = floor((i - 1) / 8)
        local col = (i - 1) % 8
        local frac = max(0, min(1, (sv.vida - (i - 1) * 2) / 2))
        D.corazon(22 + col * 24, 20 + fila * 22, frac, 1.6)
    end
    -- gemas
    local gy = 20 + (floor((n - 1) / 8) + 1) * 22 + 2
    D.gema(22, gy + 4, H("4ad04a"), 1.4)
    F.t(tostring(sv.gemas), 36, gy - 4, BLANCO, 2)
    local xx = 110
    if sv.items.bombas then
        D.icono("bombas", xx, gy + 3, 1.1)
        F.t(tostring(sv.bombas), xx + 14, gy - 4, BLANCO, 2)
        xx = xx + 60
    end
    local s = PA.sala
    if s and s.tipo == "maz" then
        D.icono("llave", xx, gy + 3, 1.1)
        F.t(tostring(sv.llaves[s.maz] or 0), xx + 12, gy - 4, BLANCO, 2)
        if sv.llaveJefe[s.maz] then D.icono("llavejefe", xx + 48, gy + 3, 1.1) end
    end
    -- casillas de objetos
    local slots = {{"B", sv.eqB, {0.75, 0.25, 0.25, 1}}, {"X", sv.eqX, {0.25, 0.35, 0.8, 1}}, {"Y", (sv.items.cetro or sv.items.reloj) and "magia" or nil, {0.25, 0.6, 0.3, 1}}}
    for i, sl in ipairs(slots) do
        local x = W - 186 + (i - 1) * 60
        lg.setColor(0.05, 0.04, 0.14, 0.75)
        lg.rectangle("fill", x - 24, 10, 48, 44, 6, 6)
        lg.setColor(1, 0.85, 0.45, 0.9)
        lg.rectangle("line", x - 24, 10, 48, 44, 6, 6)
        local id = sl[2]
        if id == "magia" then
            if sv.items.cetro then D.icono("cetro", x - (sv.items.reloj and 8 or 0), 32, 1.3) end
            if sv.items.reloj then D.icono("reloj", x + (sv.items.cetro and 9 or 0), 32, 1.2) end
        elseif id then
            D.icono(id, x, 32, 1.6)
            if id == "bombas" then F.t(tostring(sv.bombas), x + 6, 38, BLANCO, 1) end
        end
        boton(sl[1], x - 22, 12, sl[3])
    end
    -- minimapa
    local mx, my = W - 92, 64
    if s and s.tipo == "mundo" then
        lg.setColor(0, 0, 0, 0.5)
        lg.rectangle("fill", mx - 2, my - 2, 8 * 10 + 4, 5 * 7 + 4)
        for y = 0, 4 do for x = 0, 7 do
            local r = Dt.region(x, y)
            local c = D.REGION_COLOR and D.REGION_COLOR[r] or UI.colorRegion(r)
            local visto = sv.visto["m:" .. x .. "," .. y]
            lg.setColor(c[1], c[2], c[3], visto and 0.95 or 0.25)
            lg.rectangle("fill", mx + x * 10, my + y * 7, 9, 6)
        end end
        if floor(G.tiempo * 4) % 2 == 0 then
            lg.setColor(1, 0.2, 0.2, 1)
            lg.rectangle("fill", mx + s.sx * 10 + 2, my + s.sy * 7 + 1, 5, 4)
        end
    elseif s and s.tipo == "maz" then
        UI.mapaMaz(s.maz, mx + 10, my, 12, 9, true)
    end
    -- jefe
    local jf = PA.jefe
    local intro = Juego.introJefe
    if jf and not jf.muerto and intro then
        -- presentacion: franjas de cine, subtitulo y nombre grande
        local k = intro.max - intro.t
        local a = min(1, k * 2, intro.t * 2)
        local barra = min(1, k * 3) * 44
        lg.setColor(0, 0, 0, 0.85)
        lg.rectangle("fill", 0, 0, W, barra)
        lg.rectangle("fill", 0, HH - barra, W, barra)
        local sub = PA.Jefes.TITULOS[jf.tipo] or ""
        F.tc(sub, W / 2, HH - 150, {1, 0.9, 0.7, a}, 2, {0, 0, 0, a})
        local nom = PA.Jefes.NOMBRES[jf.tipo] or ""
        local s = (F.ancho(nom, 5) > W - 40) and 4 or 5
        F.bordec(nom, W / 2, HH - 126, {1, 0.35, 0.35, a}, s, {0.12, 0.02, 0.08, a})
        lg.setColor(1, 0.8, 0.4, a)
        local lw = min(1, k * 1.5) * (F.ancho(nom, s) / 2 + 20)
        lg.rectangle("fill", W / 2 - lw, HH - 126 + s * 12 + 6, lw * 2, 2)
    elseif jf and not jf.muerto then
        local w = 300
        local x = (W - w) / 2
        F.tc(PA.Jefes.NOMBRES[jf.tipo] or "", W / 2, HH - 50, ROJO, 2)
        -- (antes) barra sencilla
        -- barra con marco dorado; lo que se pierde queda un momento en blanco
        local f = max(0, jf.hp / jf.hpMax)
        jf.hpVis = jf.hpVis or f
        if jf.hpVis > f then jf.hpVis = max(f, jf.hpVis - 0.01) else jf.hpVis = f end
        lg.setColor(0.05, 0.02, 0.08, 0.85)
        lg.rectangle("fill", x - 4, HH - 30, w + 8, 18, 4, 4)
        lg.setColor(1, 0.8, 0.35, 1)
        lg.rectangle("line", x - 4, HH - 30, w + 8, 18, 4, 4)
        lg.setColor(1, 1, 1, 0.9)
        lg.rectangle("fill", x, HH - 26, w * jf.hpVis, 10)
        lg.setColor(0.85, 0.15, 0.3, 1)
        lg.rectangle("fill", x, HH - 26, w * f, 10)
        lg.setColor(1, 0.55, 0.6, 1)
        lg.rectangle("fill", x, HH - 26, w * f, 3)
        if jf.tipo == "rey" then
            for i = 1, 3 do
                lg.setColor(i <= (jf.fase or 1) and {1, 0.8, 0.3, 1} or {0.3, 0.3, 0.3, 1})
                lg.circle("fill", x + w + 14 + (i - 1) * 14, HH - 21, 5)
            end
        end
    end
    -- fijar
    if PA.fijo and not PA.fijo.muerto then
        lg.setColor(0, 0, 0, 0.45)
        lg.rectangle("fill", 0, 0, W, 6)
        lg.rectangle("fill", 0, HH - 6, W, 6)
        F.t("FIJAR", 12, HH - 28, AMARILLO, 2)
    end
    -- aviso y nombre de la zona
    if Juego.avisoT > 0 and Juego.avisoTxt then
        local a = min(1, Juego.avisoT * 2)
        local w = F.ancho(Juego.avisoTxt, 2) + 30
        lg.setColor(0.05, 0.04, 0.14, 0.7 * a)
        lg.rectangle("fill", (W - w) / 2, 300, w, 30, 6, 6)
        F.tc(Juego.avisoTxt, W / 2, 308, {1, 1, 0.8, a}, 2, {0, 0, 0, a})
    end
    local bn = Juego.banner
    if bn then
        local a = min(1, bn.t, (2.8 - bn.t) * 3)
        F.bordec(bn.txt or "", W / 2, 120, {1, 0.95, 0.75, a}, 3, {0.1, 0.05, 0.2, a})
        if bn.sub and bn.sub ~= "" then F.tc(bn.sub, W / 2, 156, {0.85, 0.9, 1, a}, 2, {0, 0, 0, a}) end
    end
end

local COLREG = {bosque = H("3f8a3a"), montana = H("c8d8e8"), castillo = H("6a5a8a"), aldea = H("e0c070"), lago = H("4a8ae0"), desierto = H("e8b860"), costa = H("f0e0a0")}
function UI.colorRegion(r) return COLREG[r] or {0.5, 0.5, 0.5} end

-- mapa de mazmorra (cuartos visitados o todos con el mapa)
function UI.mapaMaz(d, x0, y0, cw, ch, chico)
    local m = Dt.MAZMORRAS[d]
    local sv = PA.save
    local tieneMapa = sv.mapas[d]
    local s = PA.sala
    for key, spec in pairs(m.salas) do
        local rx, ry = key:match("(%d+),(%d+)")
        rx, ry = tonumber(rx), tonumber(ry)
        local visto = sv.visto[d .. ":" .. key]
        if visto or tieneMapa then
            local x, y = x0 + rx * cw, y0 + ry * ch
            if spec.jefe then lg.setColor(0.8, 0.25, 0.3, visto and 0.95 or 0.5)
            else lg.setColor(0.55, 0.6, 0.8, visto and 0.95 or 0.45) end
            lg.rectangle("fill", x, y, cw - 2, ch - 2)
            if not chico and spec.cofre and not sv.cofres[d .. ":" .. key] and tieneMapa then
                lg.setColor(1, 0.8, 0.3, 1)
                lg.rectangle("fill", x + cw / 2 - 4, y + ch / 2 - 3, 7, 5)
            end
            if s and s.tipo == "maz" and s.maz == d and s.key == key and floor(G.tiempo * 4) % 2 == 0 then
                lg.setColor(1, 0.2, 0.2, 1)
                lg.rectangle("fill", x + cw / 2 - 3, y + ch / 2 - 3, 5, 5)
            end
        end
    end
end

-- ===================================================== pantallas
local function dibujarTitulo()
    local m = PA.menu
    lg.setColor(0, 0, 0.1, 0.35)
    lg.rectangle("fill", 0, 0, W, HH)
    local bounce = sin(G.tiempo * 2) * 3
    F.bordec("LAS AVENTURAS DE MÁXIMO", W / 2, 46 + bounce, {1, 0.92, 0.5, 1}, 4, {0.35, 0.08, 0.1, 1})
    F.bordec("Y LA PRINCESA AURORA", W / 2, 98 + bounce, {1, 0.75, 0.9, 1}, 4, {0.25, 0.05, 0.3, 1})
    if m.sub == "inicio" then
        if floor(G.tiempo * 2) % 2 == 0 then F.bordec("PULSA START", W / 2, 300, BLANCO, 3) end
        F.bordec("MAXIMOTO GAMES", W / 2, 392, {1, 0.4, 0.35, 1}, 3)
        F.tc("Desarrollado por la división Paumaxtech Games", W / 2, 432, {0.9, 0.9, 1, 1}, 2)
        return
    end
    for i = 1, 3 do
        local y = 152 + (i - 1) * 74
        local sel = (m.sel == i)
        caja(70, y, W - 140, 66, sel and 0.95 or 0.7)
        if sel then
            lg.setColor(1, 0.85, 0.3, 1)
            lg.polygon("fill", 54, y + 26, 54, y + 42, 64, y + 34)
        end
        local inf = Sav.info(i)
        F.t("PARTIDA " .. i, 90, y + 12, sel and AMARILLO or BLANCO, 2)
        if inf then
            for k = 1, min(inf.vidaMax, 10) do D.corazon(100 + (k - 1) * 18, y + 48, 1, 1.1) end
            F.t(tiempoTxt(inf.tiempo), 290, y + 12, GRIS, 2)
            D.gema(300, y + 46, H("4ad04a"), 1.1)
            F.t(tostring(inf.gemas), 312, y + 39, BLANCO, 2)
            D.gema(390, y + 46, H("c88aff"), 1.1)
            F.t(inf.cristales .. "/5", 402, y + 39, BLANCO, 2)
            if inf.completado then F.t("¡FIN!", 480, y + 39, AMARILLO, 2) end
            if m.borrar == i then F.t("¿Borrar? X otra vez", 300, y + 12, ROJO, 2) end
        else
            F.t("Nueva partida", 290, y + 30, GRIS, 2)
        end
    end
    local y = 380
    local sel = m.sel == 4
    F.tc("Música: " .. ((PA.opciones.musica ~= false) and "SÍ" or "NO"), W / 2, y, sel and AMARILLO or BLANCO, 2)
    if sel then lg.setColor(1, 0.85, 0.3, 1); lg.polygon("fill", 200, y + 2, 200, y + 14, 208, y + 8) end
    F.tc("A: Jugar    X: Borrar    B: Volver", W / 2, 440, GRIS, 2)
end

local function dibujarIntro()
    local m = PA.menu
    lg.setColor(0, 0, 0.05, 0.55)
    lg.rectangle("fill", 0, 0, W, HH)
    local txt = INTRO[min(m.pag, #INTRO)]
    caja(40, 150, W - 80, 170)
    textoLineas(txt, 64, 176, W - 128, BLANCO, 2)
    F.tc(m.pag .. " / " .. #INTRO, W / 2, 290, GRIS, 2)
    if floor(G.tiempo * 2) % 2 == 0 then F.tc("A: seguir", W / 2, 420, AMARILLO, 2) end
end

local CONTROLES = {
    {"CRUZ", "Caminar"},
    {"A", "Espada / Hablar / Abrir"},
    {"B", "Objeto en B"},
    {"X", "Objeto en X"},
    {"Y", "Cetro y Reloj (tocón / portal)"},
    {"L1", "FIJAR enemigo"},
    {"R1", "Centrar cámara"},
    {"L2 R2", "Girar cámara"},
    {"START", "Pausa: objetos, mapa, guardar"},
    {"SELECT", "Menú rápido"},
}
local function dibujarAyuda()
    lg.setColor(0, 0, 0.05, 0.7)
    lg.rectangle("fill", 0, 0, W, HH)
    caja(40, 30, W - 80, 420)
    F.tc("CONTROLES", W / 2, 46, AMARILLO, 3)
    for i, c in ipairs(CONTROLES) do
        local y = 92 + (i - 1) * 30
        F.t(c[1], 76, y, {0.6, 0.85, 1, 1}, 2)
        F.t(c[2], 210, y, BLANCO, 2)
    end
    if floor(G.tiempo * 2) % 2 == 0 then F.tc("A: ¡A jugar!", W / 2, 408, AMARILLO, 2) end
end

local function dibujarPausa()
    local m = PA.menu
    local sv = PA.save
    lg.setColor(0, 0, 0.05, 0.6)
    lg.rectangle("fill", 0, 0, W, HH)
    caja(20, 20, W - 40, HH - 40)
    for i, t in ipairs(TABS) do
        local x = 52 + (i - 1) * 140
        local sel = m.tab == i
        if sel then lg.setColor(0.45, 0.3, 0.8, 1); lg.rectangle("fill", x - 8, 34, 132, 30, 5, 5) end
        F.t(t, x + 6, 41, sel and AMARILLO or GRIS, 2)
    end
    F.t("L1", 30, 42, GRIS, 1); F.t("R1", W - 44, 42, GRIS, 1)
    if m.tab == 1 then
        -- espada y escudo
        local esp = sv.espada or 0
        if esp > 0 then D.icono("espada", 70, 104, 2); F.t(Dt.ESPADAS[esp], 96, 96, BLANCO, 2) end
        if sv.escudo then D.icono("escudo", 380, 104, 2); F.t("Escudo", 406, 96, BLANCO, 2) end
        for i, id in ipairs(Dt.ORDEN_ITEMS) do
            local col, fila = (i - 1) % 4, floor((i - 1) / 4)
            local x, y = 88 + col * 126, 150 + fila * 86
            local sel = m.sel == i
            lg.setColor(0.1, 0.08, 0.22, 1)
            lg.rectangle("fill", x - 40, y - 32, 80, 72, 6, 6)
            lg.setColor(sel and {1, 0.85, 0.3, 1} or {0.4, 0.35, 0.6, 1})
            lg.setLineWidth(sel and 3 or 1)
            lg.rectangle("line", x - 40, y - 32, 80, 72, 6, 6)
            lg.setLineWidth(1)
            if sv.items[id] then
                D.icono(id, x, y, 2.2)
                if sv.eqB == id then boton("B", x + 30, y - 22, {0.75, 0.25, 0.25, 1}) end
                if sv.eqX == id then boton("X", x + 30, y - 22, {0.25, 0.35, 0.8, 1}) end
                if id == "bombas" then F.t("x" .. sv.bombas, x - 34, y + 22, BLANCO, 1) end
            else
                F.tc("?", x, y - 8, {0.4, 0.4, 0.5, 1}, 2)
            end
        end
        local id = Dt.ORDEN_ITEMS[m.sel]
        lg.setColor(0.1, 0.08, 0.22, 1)
        lg.rectangle("fill", 44, 330, W - 88, 66, 6, 6)
        if sv.items[id] then
            F.t(Dt.ITEMS[id].nombre, 56, 338, AMARILLO, 2)
            textoLineas(Dt.ITEMS[id].desc, 56, 362, W - 112, BLANCO, 1)
            if Dt.ASIGNABLES[id] then F.t("Pulsa B o X para ponerlo en ese botón", 56, 380, GRIS, 1) end
        else
            F.t("Aún no lo tienes", 56, 348, GRIS, 2)
        end
        -- cristales y piezas
        for i = 1, 5 do
            local tiene = sv.cristales["d" .. i]
            D.gema(64 + (i - 1) * 26, 424, tiene and H("c88aff") or H("3a3450"), 1.3)
        end
        F.t("Cristales", 50, 438, GRIS, 1)
        D.icono("pieza", 250, 424, 1.4)
        F.t((sv.piezas % 4) .. "/4", 266, 416, BLANCO, 2)
        F.t(tiempoTxt(sv.tiempo), 480, 416, GRIS, 2)
    elseif m.tab == 2 then
        local s = PA.sala
        if s and s.tipo == "maz" then
            local md = Dt.MAZMORRAS[s.maz]
            F.tc(md.nombreLargo, W / 2, 80, AMARILLO, 2)
            UI.mapaMaz(s.maz, 160, 110, 80, 64, false)
            F.t(sv.mapas[s.maz] and "Tienes el mapa" or "Busca el mapa en un cofre", 50, 420, GRIS, 2)
        else
            local x0, y0, cw, ch = 64, 90, 64, 56
            for y = 0, 4 do for x = 0, 7 do
                local r = Dt.region(x, y)
                local c = UI.colorRegion(r)
                local visto = sv.visto["m:" .. x .. "," .. y]
                lg.setColor(c[1], c[2], c[3], visto and 1 or 0.2)
                lg.rectangle("fill", x0 + x * cw, y0 + y * ch, cw - 3, ch - 3)
                local esp = Dt.PANTALLA[x .. "," .. y]
                if visto and esp and esp.entrada then
                    local d = esp.entrada[3]
                    lg.setColor(sv.jefes[d] and {0.4, 1, 0.5, 1} or {0.15, 0.1, 0.2, 1})
                    lg.rectangle("fill", x0 + x * cw + cw / 2 - 8, y0 + y * ch + ch / 2 - 8, 14, 14)
                    F.tc(d:sub(2), x0 + x * cw + cw / 2, y0 + y * ch + ch / 2 - 6, BLANCO, 1, false)
                end
                if visto and esp and esp.portal then
                    lg.setColor(0.6, 0.4, 1, 1)
                    lg.circle("line", x0 + x * cw + 12, y0 + y * ch + 12, 6)
                end
            end end
            if s and s.tipo == "mundo" and floor(G.tiempo * 3) % 2 == 0 then
                lg.setColor(1, 0.15, 0.15, 1)
                lg.circle("fill", x0 + s.sx * cw + (PA.jug.x / 320) * cw, y0 + s.sy * ch + (PA.jug.y / 224) * ch, 5)
            end
            if s and s.region and Dt.NOMBRE_REGION[s.region] then F.t(Dt.NOMBRE_REGION[s.region] .. ((sv.era == "pasado") and " (PASADO)" or ""), 50, 384, AMARILLO, 2) end
            textoLineas("Misión: " .. Juego.mision(), 50, 410, W - 100, BLANCO, 1)
        end
    elseif m.tab == 4 then
        -- DIARIO: capitulo, objetivo y lo que dice Chispa
        F.tc(Hi.capitulo(), W / 2, 80, AMARILLO, 2)
        lg.setColor(0.1, 0.08, 0.22, 1)
        lg.rectangle("fill", 44, 108, W - 88, 112, 6, 6)
        F.t("OBJETIVO", 58, 116, {0.6, 0.85, 1, 1}, 2)
        textoLineas(Juego.mision(), 58, 142, W - 120, BLANCO, 2)
        -- Chispa
        local img = Hi.imgBrillo()
        lg.setBlendMode("add")
        lg.setColor(1, 0.9, 0.55, 1); lg.draw(img, 74, 262 + sin(G.tiempo * 3) * 3, 0, 1.6, 1.6, 16, 16)
        lg.setColor(1, 1, 1, 1); lg.draw(img, 74, 262 + sin(G.tiempo * 3) * 3, 0, 0.7, 0.7, 16, 16)
        lg.setBlendMode("alpha")
        F.t("Chispa dice:", 110, 240, AMARILLO, 2)
        local n = PA.contarCristales()
        local dice
        if (sv.espada or 0) < 1 then dice = "¡El Abuelo Tomás te espera junto a la fuente!"
        elseif n == 0 then dice = "Los arbustos del oeste se cortan con la espada. ¡El bosque está detrás!"
        elseif n < 5 then dice = "¡Llevamos " .. n .. " de 5 cristales! Si te atoras, prueba cambiar la estación o viajar en el tiempo."
        else dice = "¡Tenemos los cinco! La Puerta de los Cristales está al norte del lago." end
        textoLineas(dice, 110, 266, W - 160, BLANCO, 2)
        -- cristales: 5 de estacion + el del tiempo
        for i = 1, 6 do
            local tiene = (i <= 5) and sv.cristales["d" .. i] or (i == 6 and sv.completado)
            D.gema(120 + (i - 1) * 76, 380, tiene and ((i == 6) and H("ffd84a") or H("c88aff")) or H("3a3450"), 2.2)
        end
        F.tc("Cristales de Estación y Cristal del Tiempo", W / 2, 412, GRIS, 2)
    else
        for i, o in ipairs(OPC) do
            local y = 110 + (i - 1) * 50
            local sel = m.sel == i
            local txt = o
            if i == 2 then txt = o .. ": " .. ((PA.opciones.musica ~= false) and "SÍ" or "NO") end
            if i == 3 then txt = o .. ": " .. ((PA.opciones.sonido ~= false) and "SÍ" or "NO") end
            F.t(txt, 120, y, sel and AMARILLO or BLANCO, 2)
            if sel then lg.setColor(1, 0.85, 0.3, 1); lg.polygon("fill", 96, y + 2, 96, y + 14, 106, y + 8) end
        end
        if m.msg then F.tc(m.msg, W / 2, 380, VERDE, 2) end
    end
end

local function dibujarEstacion()
    local m = PA.menu
    lg.setColor(0, 0, 0.05, 0.45)
    lg.rectangle("fill", 0, 0, W, HH)
    caja(60, 120, W - 120, 220)
    F.tc("CETRO DE LAS ESTACIONES", W / 2, 136, AMARILLO, 2)
    local cols = {primavera = H("ff8ac0"), verano = H("ffd23a"), otono = H("e07a2a"), invierno = H("bfe8ff")}
    for i, e in ipairs(ESTS) do
        local x = 120 + (i - 1) * 133
        local sel = m.sel == i
        local c = cols[e]
        local r = sel and 34 + sin(G.tiempo * 6) * 3 or 26
        lg.setColor(c[1], c[2], c[3], 1)
        lg.circle("fill", x, 220, r)
        lg.setColor(1, 1, 1, sel and 1 or 0.4)
        lg.setLineWidth(3)
        lg.circle("line", x, 220, r)
        lg.setLineWidth(1)
        F.tc(NOMBRE_EST[e], x, 266, sel and AMARILLO or GRIS, 2)
        if PA.sala.estacion == e then F.tc("(ahora)", x, 288, GRIS, 1) end
    end
    F.tc("A: cambiar    B: cancelar", W / 2, 314, BLANCO, 2)
end

local function dibujarTienda()
    local m = PA.menu
    local sv = PA.save
    caja(80, 60, W - 160, 300)
    F.tc(m.titulo or "Tienda", W / 2, 76, AMARILLO, 2)
    for i, it in ipairs(m.lista) do
        local y = 120 + (i - 1) * 44
        local sel = m.sel == i
        local agotado = it.id == "piezaTienda" and sv.tiendaPieza
        F.t(it.nombre, 130, y, agotado and GRIS or (sel and AMARILLO or BLANCO), 2)
        D.gema(430, y + 8, H("4ad04a"), 1.2)
        F.t(agotado and "---" or tostring(it.precio), 444, y, BLANCO, 2)
        if sel then lg.setColor(1, 0.85, 0.3, 1); lg.polygon("fill", 108, y + 2, 108, y + 14, 118, y + 8) end
    end
    local y = 120 + #m.lista * 44
    F.t("Salir", 130, y, m.sel == #m.lista + 1 and AMARILLO or BLANCO, 2)
    if m.sel == #m.lista + 1 then lg.setColor(1, 0.85, 0.3, 1); lg.polygon("fill", 108, y + 2, 108, y + 14, 118, y + 8) end
    F.t("Tienes: " .. sv.gemas, 130, 296, GRIS, 2)
    if m.msg then F.tc(m.msg, W / 2, 326, VERDE, 2) end
end

local function dibujarGameOver()
    local m = PA.menu
    lg.setColor(0.15, 0, 0.05, min(0.75, m.t))
    lg.rectangle("fill", 0, 0, W, HH)
    if m.t < 0.6 then return end
    F.bordec("¡AY, NO!", W / 2, 130, ROJO, 5)
    F.tc("Máximo necesita descansar...", W / 2, 200, BLANCO, 2)
    local ops = {"Seguir jugando", "Guardar y salir"}
    for i, o in ipairs(ops) do
        local y = 270 + (i - 1) * 44
        F.tc(o, W / 2, y, m.sel == i and AMARILLO or BLANCO, 2)
        if m.sel == i then lg.setColor(1, 0.85, 0.3, 1); lg.polygon("fill", W / 2 - 140, y + 2, W / 2 - 140, y + 14, W / 2 - 130, y + 8) end
    end
end

local CREDITOS = {
    {"LAS AVENTURAS DE MÁXIMO", 3, AMARILLO}, {"Y LA PRINCESA AURORA", 3, {1, 0.75, 0.9, 1}}, {"", 2},
    {"Un juego de MAXIMOTO GAMES", 2, BLANCO}, {"Desarrollado por la división", 2, GRIS}, {"Paumaxtech Games", 2, GRIS}, {"", 2},
    {"Héroe: Máximo (Maximoto100)", 2, BLANCO}, {"Princesa: Aurora", 2, BLANCO}, {"Villano: Rey Eclipse", 2, BLANCO}, {"", 2},
    {"Música, dibujos y mundo 3D", 2, GRIS}, {"hechos con código", 2, GRIS}, {"", 2},
    {"¡GRACIAS POR JUGAR!", 3, AMARILLO},
}
local function dibujarFinal()
    local m = PA.menu
    if not m.creditos then
        local txt = FINAL[min(m.pag, #FINAL)]
        caja(40, HH - 150, W - 80, 130)
        textoLineas(txt, 64, HH - 126, W - 128, BLANCO, 2)
        if m.t > 0.8 and floor(G.tiempo * 2) % 2 == 0 then F.tc("A", W - 70, HH - 46, AMARILLO, 2) end
        F.bordec("¡FELICIDADES!", W / 2, 40, AMARILLO, 4)
    else
        lg.setColor(0, 0, 0.05, min(0.7, m.ct * 0.5))
        lg.rectangle("fill", 0, 0, W, HH)
        local y = HH - m.ct * 40
        for _, c in ipairs(CREDITOS) do
            if c[1] ~= "" then F.bordec(c[1], W / 2, max(y, -40), c[3], c[2]) end
            y = y + 14 * c[2]
            if y < 40 then y = y end
        end
        if m.ct > 6 and floor(G.tiempo * 2) % 2 == 0 then F.tc("A: volver al título", W / 2, HH - 30, GRIS, 2) end
    end
end

-- ===================================================== dibujar todo
function UI.dibujar()
    G.tris = 0
    local e = PA.estado
    lg.setCanvas({UI.c3d, depth = true})
    lg.clear(0, 0, 0, 1, true, true)
    if PA.sala and PA.jug then Juego.dibujar3D() end
    Hi.dibujarBrillos()
    lg.setCanvas(UI.pantalla)
    lg.clear(0, 0, 0, 1)
    lg.setColor(1, 1, 1, 1)
    lg.draw(UI.c3d, 0, 0, 0, 2, 2)
    -- viñeta: las esquinas un poco mas oscuras (como lente de camara), solo sobre la imagen 3D
    if PA.sala and PA.jug then
        if not UI.vineta then
            local d = love.image.newImageData(80, 60)
            for y = 0, 59 do for x = 0, 79 do
                local dx, dy = (x - 39.5) / 40, (y - 29.5) / 30
                local r = math.sqrt(dx * dx * 0.9 + dy * dy)
                local a = math.max(0, r - 0.62) / 0.6
                d:setPixel(x, y, 0.02, 0.01, 0.06, math.min(0.55, a * a * 1.2))
            end end
            UI.vineta = lg.newImage(d)
            UI.vineta:setFilter("linear", "linear")
        end
        lg.setColor(1, 1, 1, (PA.sala.tipo == "mundo") and 0.8 or 1)
        lg.draw(UI.vineta, 0, 0, 0, W / 80, HH / 60)
        lg.setColor(1, 1, 1, 1)
    end
    if e == "juego" or e == "pausa" or e == "estacion" or e == "tienda" or e == "gameover" then hud() end
    if e == "titulo" then dibujarTitulo()
    elseif e == "intro" then dibujarIntro()
    elseif e == "ayuda" then dibujarAyuda()
    elseif e == "pausa" then dibujarPausa()
    elseif e == "estacion" then dibujarEstacion()
    elseif e == "tienda" then dibujarTienda()
    elseif e == "gameover" then dibujarGameOver()
    elseif e == "final" then dibujarFinal()
    elseif e == "cine" then Hi.dibujar2D() end
    dibujarDialogo()
    if PA.trans then
        local tr = PA.trans
        local a = 1 - math.abs(tr.t / tr.dur * 2 - 1)
        lg.setColor(0, 0, 0, min(1, a * 1.3))
        lg.rectangle("fill", 0, 0, W, HH)
    end
    lg.setCanvas()
    return UI.pantalla
end

return UI
