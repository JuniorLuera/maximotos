-- =====================================================================
-- LAS AVENTURAS DE MÁXIMO Y LA PRINCESA AURORA
-- Juego original de MAXIMOTO GAMES (division Paumaxtech Games) para MaximotOS
-- Aventura 3D en tercera persona (LOVE 11.5): Maximo rescata a la Princesa
-- Aurora del Rey Eclipse. Cetro de las Estaciones + Reloj del Tiempo.
-- Todo (modelos, musica, letras) se genera con codigo al iniciar.
--
-- Consola: cruceta/stick caminar, A espada/hablar, B y X objetos, Y cetro/reloj,
--          L1 FIJAR, R1 centrar camara, L2/R2 girar camara, START pausa,
--          SELECT menu rapido, SELECT+START salir.
-- PC:      flechas, Z (A), X (B), A o C (X), S o V (Y), Shift o Q (L1),
--          E (R1), RePag/AvPag (L2/R2), Enter (START), F1 menu rapido.
-- =====================================================================
PA = {}
local lg = love.graphics
local min, max, floor, abs = math.min, math.max, math.floor, math.abs
local PASO = 1 / 60
local escala, offX, offY = 1, 0, 0
local acum = 0

local F = require("fuente")
local G = require("g3d")
local Snd = require("sonido")
local Dt = require("datos")
PA.Datos = Dt
local Ent = require("entidades")
PA.Ent = Ent
PA.Jefes = require("jefes")
local Juego = require("juego")
local Sav = require("guardar")
local UI = require("interfaz")

-- ===================================================== controles (filtro de eco: mando + gptokeyb)
local TECLA_BOTON = {z = "a", space = "a", x = "b", backspace = "b", a = "x", c = "x", s = "y", v = "y",
    q = "l1", lshift = "l1", rshift = "l1", e = "r1", ["return"] = "start", kpenter = "start",
    up = "arriba", down = "abajo", left = "izq", right = "der"}
local PAD_BOTON = {a = "a", b = "b", x = "x", y = "y", leftshoulder = "l1", rightshoulder = "r1", start = "start",
    dpup = "arriba", dpdown = "abajo", dpleft = "izq", dpright = "der"}
local ECO = {t = {}, via = {}}
local function esEco(id, via)
    local ahora = love.timer.getTime()
    local t = ECO.t[id]
    if t and ECO.via[id] ~= via and ahora - t < 0.12 then ECO.t[id] = nil; return true end
    ECO.t[id] = ahora; ECO.via[id] = via
    return false
end
PA.esEco = esEco

PA.input = {}
local stickAntes = {x = 0, y = 0}
local selectAbajo = false
local kd = love.keyboard.isDown
local function leer()
    local I = PA.input
    local ar, ab, iz, de = kd("up"), kd("down"), kd("left"), kd("right")
    local l2, r2 = kd("pageup") or kd("1"), kd("pagedown") or kd("2")
    local ax, ay = 0, 0
    selectAbajo = false
    for _, js in ipairs(love.joystick.getJoysticks()) do
        if js:isGamepad() then
            ar = ar or js:isGamepadDown("dpup"); ab = ab or js:isGamepadDown("dpdown")
            iz = iz or js:isGamepadDown("dpleft"); de = de or js:isGamepadDown("dpright")
            local x, y = js:getGamepadAxis("leftx"), js:getGamepadAxis("lefty")
            if abs(x) > abs(ax) then ax = x end
            if abs(y) > abs(ay) then ay = y end
            l2 = l2 or js:getGamepadAxis("triggerleft") > 0.5
            r2 = r2 or js:getGamepadAxis("triggerright") > 0.5
            selectAbajo = selectAbajo or js:isGamepadDown("back")
        end
    end
    if abs(ax) < 0.25 then ax = 0 end
    if abs(ay) < 0.25 then ay = 0 end
    I.arriba, I.abajo, I.izq, I.der = ar, ab, iz, de
    I.ax, I.ay = ax, ay
    I.l2, I.r2 = l2, r2
    -- el stick tambien mueve los menus
    if PA.estado ~= "juego" or PA.dlg then
        if ax > 0.6 and stickAntes.x <= 0.6 then UI.boton("der") end
        if ax < -0.6 and stickAntes.x >= -0.6 then UI.boton("izq") end
        if ay > 0.6 and stickAntes.y <= 0.6 then UI.boton("abajo") end
        if ay < -0.6 and stickAntes.y >= -0.6 then UI.boton("arriba") end
    end
    stickAntes.x, stickAntes.y = ax, ay
end

local function boton(id)
    if id == "start" and selectAbajo then
        if PA.save and PA.ranura and PA.estado == "juego" then Sav.guardar() end
        love.event.quit()
        return
    end
    UI.boton(id)
end

function love.keypressed(k)
    local id = TECLA_BOTON[k]
    if not id or esEco(id, "tecla") then return end
    boton(id)
end
function love.gamepadpressed(js, b)
    local id = PAD_BOTON[b]
    if not id or esEco(id, "control") then return end
    boton(id)
end

-- ===================================================== LOVE
function love.load()
    lg.setDefaultFilter("nearest", "nearest")
    lg.setLineStyle("rough")
    F.crear()
    G.iniciar(320, 240)
    Snd.crearEfectos()
    UI.iniciar()
    love.resize(lg.getDimensions())
end

function love.resize(w, h)
    escala = min(w / 640, h / 480)
    if escala >= 1 then escala = floor(escala * 2) / 2 end
    offX = floor((w - 640 * escala) / 2)
    offY = floor((h - 480 * escala) / 2)
end

function love.update(dt)
    dt = min(dt, 0.25)
    acum = acum + dt
    local n = 0
    while acum >= PASO and n < 4 do
        leer()
        UI.actualizar(PASO)
        acum = acum - PASO
        n = n + 1
    end
    if n >= 4 then acum = 0 end
end

function love.draw()
    local p = UI.dibujar()
    lg.setColor(1, 1, 1, 1)
    lg.clear(0, 0, 0, 1)
    lg.draw(p, offX, offY, 0, escala, escala)
end

function love.quit()
    if PA.save and PA.ranura and PA.estado == "juego" then Sav.guardar() end
end

-- MaximotOS: MENU RAPIDO (SELECT en la consola, F1 en la PC): seguir, guardar, cargar, brillo, volumen, salir, apagar
require("menurapido").poner({nombre = "PRINCESA AURORA", guardar = function() if PA.save and PA.ranura and PA.estado ~= "titulo" then Sav.guardar() end end})
