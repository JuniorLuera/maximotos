-- Letras pixeladas propias (5x7 con espacio para acentos), hechas en codigo
local F = {}
local lg = love.graphics

local B = {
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
local FILAS = {
    ["/"] = {"00001", "00010", "00010", "00100", "01000", "01000", "10000"},
    ["+"] = {"00000", "00100", "00100", "11111", "00100", "00100", "00000"},
    ["="] = {"00000", "00000", "11111", "00000", "11111", "00000", "00000"},
    ["*"] = {"00100", "10101", "01110", "11111", "01110", "10101", "00100"},
    [";"] = {"00000", "01100", "01100", "00000", "01100", "00100", "01000"},
    ["("] = {"00010", "00100", "01000", "01000", "01000", "00100", "00010"},
    [")"] = {"01000", "00100", "00010", "00010", "00010", "00100", "01000"},
    ["'"] = {"00100", "00100", "01000", "00000", "00000", "00000", "00000"},
    ['"'] = {"01010", "01010", "00000", "00000", "00000", "00000", "00000"},
    ["¡"] = {"00100", "00000", "00100", "00100", "00100", "00100", "00100"},
    ["¿"] = {"00100", "00000", "00100", "01000", "10000", "10001", "01110"},
    ["_"] = {"00000", "00000", "00000", "00000", "00000", "00000", "11111"},
    ["#"] = {"01010", "11111", "01010", "01010", "01010", "11111", "01010"},
}
-- acentos: fila de arriba (2 filas libres)
local ACENTO = {agudo = {"00010", "00100"}, tilde = {"01101", "10010"}, dieresis = {"00000", "01010"}}
local ACENTUADAS = {
    {"Á", "A", "agudo"}, {"É", "E", "agudo"}, {"Í", "I", "agudo"}, {"Ó", "O", "agudo"}, {"Ú", "U", "agudo"},
    {"Ñ", "N", "tilde"}, {"Ü", "U", "dieresis"},
    {"á", "A", "agudo"}, {"é", "E", "agudo"}, {"í", "I", "agudo"}, {"ó", "O", "agudo"}, {"ú", "U", "agudo"},
    {"ñ", "N", "tilde"}, {"ü", "U", "dieresis"},
}

local function filasDe(ch)
    if FILAS[ch] then return FILAS[ch] end
    local b = B[ch]
    if not b then return nil end
    local f = {}
    for r = 0, 6 do f[r + 1] = b:sub(r * 5 + 1, r * 5 + 5) end
    return f
end

function F.crear()
    local lista = {}
    local function agregar(nombre, filas, acento)
        -- 9 filas: 2 de acento + 7 de letra
        local m = {}
        for r = 1, 9 do m[r] = "00000" end
        if acento then m[1], m[2] = ACENTO[acento][1], ACENTO[acento][2] end
        for r = 1, 7 do m[r + 2] = filas[r] end
        -- ancho: recortar columnas vacias
        local c0, c1 = 6, 0
        for r = 1, 9 do
            for c = 1, 5 do
                if m[r]:sub(c, c) == "1" then c0 = math.min(c0, c); c1 = math.max(c1, c) end
            end
        end
        if c1 == 0 then c0, c1 = 1, 3 end
        lista[#lista + 1] = {n = nombre, m = m, c0 = c0, c1 = c1, vacio = (nombre == " ")}
    end
    agregar(" ", {"00000", "00000", "00000", "00000", "00000", "00000", "00000"})
    local orden = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789%<>?!.:-,/+=*;()'\"_#"
    for i = 1, #orden do
        local ch = orden:sub(i, i)
        agregar(ch, filasDe(ch))
        if ch:match("%u") then agregar(ch:lower(), filasDe(ch)) end
    end
    agregar("¡", FILAS["¡"]); agregar("¿", FILAS["¿"])
    for _, a in ipairs(ACENTUADAS) do agregar(a[1], filasDe(a[2]), a[3]) end
    local total = 1
    for _, g in ipairs(lista) do total = total + (g.c1 - g.c0 + 1) + 1 end
    local img = love.image.newImageData(total, 9)
    local x = 0
    local glifos = {}
    local function sep() for r = 0, 8 do img:setPixel(x, r, 1, 0, 1, 1) end; x = x + 1 end
    sep()
    for _, g in ipairs(lista) do
        local w = g.c1 - g.c0 + 1
        if not g.vacio then
            for r = 1, 9 do
                for c = g.c0, g.c1 do
                    if g.m[r]:sub(c, c) == "1" then img:setPixel(x + c - g.c0, r - 1, 1, 1, 1, 1) end
                end
            end
        end
        x = x + w
        sep()
        glifos[#glifos + 1] = g.n
    end
    F.fuente = lg.newImageFont(img, table.concat(glifos), 1)
    F.fuente:setFilter("nearest", "nearest")
    F.fuente:setLineHeight(11 / 9)
    lg.setFont(F.fuente)
end

function F.ancho(t, s) return F.fuente:getWidth(t) * (s or 1) end

-- texto con sombra (o borde)
function F.t(txt, x, y, c, s, sombra)
    s = s or 1
    x, y = math.floor(x), math.floor(y)
    if sombra ~= false then
        local so = sombra or {0.05, 0.04, 0.1, 0.85}
        lg.setColor(so)
        lg.print(txt, x + s, y + s, 0, s, s)
        if sombra == "borde" or (type(sombra) == "table" and sombra.borde) then
            lg.print(txt, x - s, y, 0, s, s); lg.print(txt, x + s, y, 0, s, s)
            lg.print(txt, x, y - s, 0, s, s); lg.print(txt, x, y + s, 0, s, s)
        end
    end
    lg.setColor(c or {1, 1, 1, 1})
    lg.print(txt, x, y, 0, s, s)
end
function F.tc(txt, cx, y, c, s, sombra)
    F.t(txt, cx - F.ancho(txt, s) / 2, y, c, s, sombra)
end
-- texto con borde oscuro completo
function F.borde(txt, x, y, c, s, cb)
    s = s or 1
    x, y = math.floor(x), math.floor(y)
    lg.setColor(cb or {0.06, 0.03, 0.12, 1})
    for dx = -1, 1 do for dy = -1, 1 do
        if dx ~= 0 or dy ~= 0 then lg.print(txt, x + dx * s, y + dy * s, 0, s, s) end
    end end
    lg.print(txt, x + s, y + 2 * s, 0, s, s)
    lg.setColor(c or {1, 1, 1, 1})
    lg.print(txt, x, y, 0, s, s)
end
function F.bordec(txt, cx, y, c, s, cb) F.borde(txt, cx - F.ancho(txt, s) / 2, y, c, s, cb) end

-- partir texto en lineas que quepan
function F.partir(txt, ancho)
    local _, lineas = F.fuente:getWrap(txt, ancho)
    return lineas
end

return F
