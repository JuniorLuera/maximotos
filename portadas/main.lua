-- =====================================================================
-- PORTADAS de Maximoto Games: dibuja una portada original para cada juego
-- (200x200 pixeles, se guarda a 1200x1200). Todo sale de este codigo.
-- Uso:  love portadas            -> guarda todas y se cierra
-- Se guardan en la carpeta de LOVE "prueba-maximot-portadas" (se copian despues).
-- =====================================================================
local W, H, ESC = 200, 200, 6
local G = love.graphics

local function hex(h, a)
    h = h:gsub("#", "")
    return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255, a or 1 }
end
local function col(c) G.setColor(c) end
local function R(x, y, w, h, c) if c then col(c) end G.rectangle("fill", math.floor(x), math.floor(y), math.floor(w), math.floor(h)) end
local function P(x, y, c) R(x, y, 1, 1, c) end
local function circ(x, y, r, c) if c then col(c) end G.circle("fill", x, y, r, 40) end

-- ---------------------------------------------------------- letra 5x7
local GL = {
A={".###.","#...#","#...#","#####","#...#","#...#","#...#"}, B={"####.","#...#","#...#","####.","#...#","#...#","####."},
C={".###.","#...#","#....","#....","#....","#...#",".###."}, D={"####.","#...#","#...#","#...#","#...#","#...#","####."},
E={"#####","#....","#....","####.","#....","#....","#####"}, F={"#####","#....","#....","####.","#....","#....","#...."},
G={".###.","#...#","#....","#.###","#...#","#...#",".####"}, H={"#...#","#...#","#...#","#####","#...#","#...#","#...#"},
I={"#####","..#..","..#..","..#..","..#..","..#..","#####"}, J={"..###","...#.","...#.","...#.","#..#.","#..#.",".##.."},
K={"#...#","#..#.","#.#..","##...","#.#..","#..#.","#...#"}, L={"#....","#....","#....","#....","#....","#....","#####"},
M={"#...#","##.##","#.#.#","#.#.#","#...#","#...#","#...#"}, N={"#...#","##..#","#.#.#","#..##","#...#","#...#","#...#"},
O={".###.","#...#","#...#","#...#","#...#","#...#",".###."}, P={"####.","#...#","#...#","####.","#....","#....","#...."},
Q={".###.","#...#","#...#","#...#","#.#.#","#..#.",".##.#"}, R={"####.","#...#","#...#","####.","#.#..","#..#.","#...#"},
S={".####","#....","#....",".###.","....#","....#","####."}, T={"#####","..#..","..#..","..#..","..#..","..#..","..#.."},
U={"#...#","#...#","#...#","#...#","#...#","#...#",".###."}, V={"#...#","#...#","#...#","#...#","#...#",".#.#.","..#.."},
W={"#...#","#...#","#...#","#.#.#","#.#.#","##.##","#...#"}, X={"#...#","#...#",".#.#.","..#..",".#.#.","#...#","#...#"},
Y={"#...#","#...#",".#.#.","..#..","..#..","..#..","..#.."}, Z={"#####","....#","...#.","..#..",".#...","#....","#####"},
["0"]={".###.","#...#","#..##","#.#.#","##..#","#...#",".###."}, ["1"]={"..#..",".##..","..#..","..#..","..#..","..#..",".###."},
["2"]={".###.","#...#","....#","...#.","..#..",".#...","#####"}, ["3"]={"####.","....#","....#",".###.","....#","....#","####."},
["4"]={"#..#.","#..#.","#..#.","#####","...#.","...#.","...#."}, ["5"]={"#####","#....","####.","....#","....#","#...#",".###."},
["6"]={".###.","#....","#....","####.","#...#","#...#",".###."}, ["7"]={"#####","....#","...#.","..#..",".#...",".#...",".#..."},
["8"]={".###.","#...#","#...#",".###.","#...#","#...#",".###."}, ["9"]={".###.","#...#","#...#",".####","....#","....#",".###."},
["!"]={"..#..","..#..","..#..","..#..","..#..",".....","..#.."}, ["."]={".....",".....",".....",".....",".....",".....","..#.."},
[" "]={".....",".....",".....",".....",".....",".....","....."},
}
-- ancho de cada letra: hasta su ultima columna pintada (la L o la I no dejan hueco)
local function anchoLetra(ch)
    if ch == " " then return 3 end
    local g = GL[ch] or GL[" "]; local m = 0
    for fy = 1, 7 do for fx = 1, 5 do if g[fy]:sub(fx, fx) == "#" and fx > m then m = fx end end end
    return m
end
local function anchoTexto(t, s) local w = 0 for i = 1, #t do w = w + anchoLetra(t:sub(i, i)) + 1 end return (w - 1) * s end
local function texto(t, x, y, s, c)
    col(c)
    local cx = 0
    for i = 1, #t do
        local ch = t:sub(i, i)
        local g = GL[ch] or GL[" "]
        for fy = 1, 7 do
            local fila = g[fy]
            for fx = 1, 5 do
                if fila:sub(fx, fx) == "#" then G.rectangle("fill", x + (cx + fx - 1) * s, y + (fy - 1) * s, s, s) end
            end
        end
        cx = cx + anchoLetra(ch) + 1
    end
end
-- titulo grande con borde oscuro y sombra; colores = uno o una lista (una por letra)
local function titulo(t, y, s, colores, borde, sombra)
    local x = math.floor((W - anchoTexto(t, s)) / 2)
    borde = borde or hex("1a1030"); sombra = sombra or hex("000000", 0.45)
    texto(t, x + s, y + s + 1, s, sombra)
    for dx = -1, 1 do for dy = -1, 1 do if dx ~= 0 or dy ~= 0 then texto(t, x + dx, y + dy, s, borde) end end end
    if type(colores[1]) == "table" then
        local k, cx = 0, 0
        for i = 1, #t do
            local ch = t:sub(i, i)
            if ch ~= " " then k = k + 1; texto(ch, x + cx * s, y, s, colores[(k - 1) % #colores + 1]) end
            cx = cx + anchoLetra(ch) + 1
        end
    else
        texto(t, x, y, s, colores)
        -- brillo arriba de cada letra
        G.setScissor(0, y * 1, W, s); texto(t, x, y, s, { 1, 1, 1, 0.35 }); G.setScissor()
    end
end
local function subtitulo(t, y, c)
    local x = math.floor((W - anchoTexto(t, 1)) / 2)
    R(x - 4, y - 2, anchoTexto(t, 1) + 8, 11, hex("0e0a1a", 0.55))
    texto(t, x + 1, y + 1, 1, hex("000000", 0.6)); texto(t, x, y, 1, c)
end
-- pie: MAXIMOTO GAMES y abajo, mas chico, la division que lo desarrolla
local function pie(fondo)
    local t, t2 = "MAXIMOTO GAMES", "UNA DIVISION DE PAUMAXTECH GAMES"
    local ancho, x = W, 0   -- franja de lado a lado
    R(x, H - 23, ancho, 21, hex("0e0a1a", 0.94)); R(x, H - 23, ancho, 1, hex("ffd23f"))
    texto(t, math.floor((W - anchoTexto(t, 1)) / 2), H - 21, 1, hex("ffd23f"))
    R(x + 10, H - 13, ancho - 20, 1, hex("ffd23f", 0.35))
    texto(t2, math.floor((W - anchoTexto(t2, 1)) / 2), H - 10, 1, hex("c9d2e8"))
end

-- dibujo con mapa de letras: cada letra es un color de la paleta
local function mapa(filas, pal, x, y, s)
    s = s or 1
    for fy = 1, #filas do
        local f = filas[fy]
        for fx = 1, #f do
            local ch = f:sub(fx, fx)
            if ch ~= "." and pal[ch] then R(x + (fx - 1) * s, y + (fy - 1) * s, s, s, pal[ch]) end
        end
    end
end
local function degradado(y0, y1, c0, c1, pasos)
    pasos = pasos or 12
    for i = 0, pasos - 1 do
        local t = i / (pasos - 1)
        R(0, y0 + (y1 - y0) * i / pasos, W, (y1 - y0) / pasos + 1, { c0[1] + (c1[1] - c0[1]) * t, c0[2] + (c1[2] - c0[2]) * t, c0[3] + (c1[3] - c0[3]) * t, 1 })
    end
end
local function estrellas(n, y0, y1, semilla)
    love.math.setRandomSeed(semilla or 7)
    for i = 1, n do
        local x, y = love.math.random(0, W - 1), love.math.random(y0, y1)
        local c = ({ hex("ffffff"), hex("ffd23f"), hex("8fd8ff"), hex("ff9ad5") })[love.math.random(1, 4)]
        P(x, y, c)
        if love.math.random() < 0.08 then P(x - 1, y, { c[1], c[2], c[3], 0.5 }); P(x + 1, y, { c[1], c[2], c[3], 0.5 }); P(x, y - 1, { c[1], c[2], c[3], 0.5 }); P(x, y + 1, { c[1], c[2], c[3], 0.5 }) end
    end
end
local function rayos(cx, cy, c, n)
    n = n or 12
    col(c)
    for i = 0, n - 1 do
        if i % 2 == 0 then
            local a0, a1 = i / n * math.pi * 2, (i + 1) / n * math.pi * 2
            G.polygon("fill", cx, cy, cx + math.cos(a0) * 300, cy + math.sin(a0) * 300, cx + math.cos(a1) * 300, cy + math.sin(a1) * 300)
        end
    end
end
local function nube(x, y, s, c)
    c = c or hex("ffffff")
    circ(x, y, 6 * s, c); circ(x + 7 * s, y - 3 * s, 7 * s, c); circ(x + 14 * s, y, 6 * s, c); R(x, y, 14 * s, 6 * s, c)
end
local function chispa(x, y, c)
    P(x, y, c); P(x - 1, y, c); P(x + 1, y, c); P(x, y - 1, c); P(x, y + 1, c); P(x, y - 2, c); P(x, y + 2, c)
end

-- ---------------------------------------------------------- personajes
-- MAXI (Saltabot): robotito azul con antena
local MAXI = {
"......y.....",
"......k.....",
"...kkkkkkk..",
"..kbbbbbbbk.",
"..kbccccccbk",
"..kbcwkcwkbk",
"..kbccccccbk",
"..kbbbbbbbk.",
"...kkbbbkk..",
"..kbbbbbbbk.",
".kbkbbbbbkbk",
".kk.kbbbk.kk",
"....kb.bk...",
"...kkk.kkk..",
}
-- VOLTIO: robot grunon gris con ojos rojos
local VOLTIO = {
"..y......y..",
"..k......k..",
".kkkkkkkkkk.",
".kggggggggk.",
".kgrrggrrgk.",
".kggggggggk.",
".kgkkkkkkgk.",
".kggggggggk.",
"..kkkkkkkk..",
}
-- kart rojo visto desde atras
local KART = {
"......kkkkkkkk......",
".....kyyyyyyyyk.....",
".....kyywwwwyyk.....",
"....kkkkkkkkkkkk....",
"..kkrrrrrrrrrrrrkk..",
".kkrrrrrrrrrrrrrrkk.",
"kkkkrwwrrrrrrwwrkkkk",
"kddkrrrrrrrrrrrrkddk",
"kddkkkkkkkkkkkkkkddk",
"kddkoo.kkkkkk.ookddk",
"kkkk...........kkkkk",
}
-- nave de Galaxia (vista desde arriba)
local NAVE = {
".......kk.......",
"......kwwk......",
"......kccK......",
".....kcwwck.....",
".....kcwwck.....",
"....kccbbcck....",
"...kcccbbccck...",
"..kccckbbkccck..",
".kcckkkbbkkkcck.",
"kcck..kbbk..kcck",
"kck...kook...kck",
"kk....kyyk....kk",
".......yy.......",
}
-- platillo enemigo
local PLATO = {
"....kkkk....",
"...kggggk...",
"..kgwggwgk..",
"kkkkkkkkkkkk",
"kppppppppppk",
".kkyykkyykk.",
}
-- EXCAVABOT: robot minero naranja con helice y taladro
local EXCAVA = {
"..wwwwwwwwww..",
"......kk......",
"....kkkkkk....",
"...koooooook..",
"..kooccccook..",
"..kocwkcwkok..",
"..kooccccook..",
"..koooooooook.",
"..kkkkkkkkkk..",
"..kggggggggk..",
"...kgggggk....",
"....kgggk.....",
".....kgk......",
"......k.......",
}
-- ASPIRABOT: robot verde con aspiradora
local ASPIRA = {
"....kkkkkk......",
"...kmmmmmmk.....",
"..kmccccccmk.kk.",
"..kmcwkcwkmkkpk.",
"..kmccccccmkppk.",
"..kmmmmmmmmkppk.",
"...kkkkkkkkkppk.",
"..kmmmmmmmmkkk..",
".kmmmmmmmmmmk...",
".kmmkmmmmkmmk...",
".kk.kmmmmk.kk...",
"....kmk.kmk.....",
"...kkkk.kkkk....",
}
-- NEVABOT: robot blanco-azul con canon de nieve
local NEVA = {
"....kkkkkk......",
"...kwwwwwwk.....",
"..kwccccccwk....",
"..kwcbkcbkwk....",
"..kwccccccwkkkkk",
"..kwwwwwwwwkiiiik",
"...kkkkkkkkkiiik.",
"..kbbbbbbbbkkkk..",
".kbbbbbbbbbbk....",
".kbbkbbbbkbbk....",
".kk.kbbbbk.kk....",
"....kbk.kbk......",
"...kkkk.kkkk.....",
}
-- COMANDO: robot soldado
local COMANDO = {
"....kkkkkk.........",
"...kggggggk........",
"..kgrrrrrrgk.......",
"..kgrwkrwkgk.......",
"..kggggggggk.......",
"...kkkkkkkkkkkkkkk.",
"..kgggggggkddddddyy",
".kgggggggggkkkkkkk.",
".kggkgggggk........",
".kk.kgggk..........",
"....kgk.kgk........",
"...kkkk.kkkk.......",
}
-- MAXI AVENTURA: robot explorador con bufanda roja
local AVENT = {
"....kkkkkk.....",
"...kssssssk....",
"..kscccccsk....",
"..kscwkcwksk...",
"..ksccccccsk...",
"...krrrrrrrrrr.",
"..kssssssskrr..",
".kssssssssk.r..",
".kssksssksk....",
".kk.kssssk.....",
"....ksk.ksk....",
"...kkkk.kkkk...",
}
-- MINERO GALACTICO: robot minero con casco y lampara
local MINERO = {
".....yy.......",
"....kkkkkk....",
"...kaaaaaak...",
"..kaccccccak..",
"..kacwkcwkak..",
"..kaccccccak..",
"...kkkkkkkk...",
"..kaaaaaaaak..",
".kaakaaaakaak.",
".kk.kaaaak.kk.",
"....kak.kak...",
"...kkkk.kkkk..",
}

local PAL = {
    k = hex("1a1030"), w = hex("ffffff"), y = hex("ffd23f"), o = hex("f08a24"), r = hex("e3263b"), d = hex("3a3a4a"),
    b = hex("3f8cff"), c = hex("7fe3ff"), g = hex("8a93a6"), p = hex("b04fe0"), m = hex("3fcf6f"), i = hex("dff6ff"),
    s = hex("c9a46b"), a = hex("6b7fd9"), K = hex("1a1030"),
}
local function pal(cambios) local t = {} for k, v in pairs(PAL) do t[k] = v end for k, v in pairs(cambios or {}) do t[k] = v end return t end

-- ---------------------------------------------------------- portadas
local portadas = {}

-- Maxitron ya tenia su portada: se usa la misma y solo se le pone el pie nuevo
portadas.maxitron = function()
    local img = G.newImage("maxitron-original.png")
    G.setColor(1, 1, 1, 1); G.draw(img, 0, 0, 0, W / img:getWidth(), H / img:getHeight())
    R(0, H - 26, W, 26, hex("1a0a0a", 0.55))
    pie()
end

portadas.kartsmaximot = function()
    degradado(0, 120, hex("2b1055"), hex("ff8a3d"), 14)
    circ(150, 104, 14, hex("ffd23f")); circ(150, 104, 19, hex("ffd23f", 0.25))
    -- montanas
    col(hex("5a2a6a")); G.polygon("fill", 0, 120, 30, 92, 60, 112, 95, 86, 130, 110, 165, 90, 200, 116, 200, 120)
    col(hex("3c1d52")); G.polygon("fill", 0, 120, 20, 106, 50, 118, 140, 104, 180, 112, 200, 106, 200, 120)
    R(0, 120, W, 80, hex("2f8a3a"))
    -- carretera en perspectiva
    col(hex("e3263b")); G.polygon("fill", 92, 120, 108, 120, 210, 200, -10, 200)
    col(hex("ffffff")); G.polygon("fill", 93, 120, 107, 120, 200, 200, 0, 200)
    col(hex("4a4a5a")); G.polygon("fill", 95, 120, 105, 120, 188, 200, 12, 200)
    for i = 0, 6 do local y = 122 + i * i * 2.2; R(99 - i * 0.3, y, 2 + i * 0.6, 2 + i, hex("ffd23f")) end
    -- rivales
    mapa(KART, pal({ r = hex("3f8cff") }), 70, 128, 1)
    mapa(KART, pal({ r = hex("3fcf6f") }), 112, 124, 1)
    -- lineas de velocidad
    for i = 1, 10 do local y = 130 + i * 6; R(4, y, 14 + (i % 3) * 6, 1, hex("ffffff", 0.6)); R(W - 22 - (i % 2) * 6, y + 2, 18, 1, hex("ffffff", 0.6)) end
    -- kart de Maxi
    mapa(KART, PAL, 60, 148, 4)
    R(64, 188, 8, 4, hex("ffd23f", 0.8)); R(128, 188, 8, 4, hex("ffd23f", 0.8))
    titulo("TURBO", 10, 5, { hex("ff8a3d"), hex("ffd23f"), hex("ff5a5a"), hex("ffd23f"), hex("ff8a3d") })
    titulo("KARTS", 48, 5, hex("ffffff"))
    subtitulo("COPA TURBO", 87, hex("ffd23f"))
    pie()
end

portadas.saltomaximot = function()
    degradado(0, 150, hex("4fb0ff"), hex("bfe8ff"), 10)
    nube(14, 92, 1); nube(150, 84, 1.2); nube(80, 110, 0.8)
    -- colinas
    circ(30, 175, 50, hex("5fcf6a")); circ(170, 180, 55, hex("4ab85a")); circ(100, 190, 45, hex("6fdc78"))
    R(0, 172, W, 28, hex("3fae4f")); R(0, 172, W, 3, hex("8af08a"))
    for x = 0, W, 10 do R(x, 180, 6, 3, hex("7a4a2a")) end
    -- bloques y gemas
    mapa({ "kkkkkkkk", "kooookok", "koyyyyok", "koyooyok", "kooyyook", "koooyook", "kooooook", "kkkkkkkk" }, PAL, 24, 118, 2)
    mapa({ "kkkkkkkk", "kooookok", "koyyyyok", "koyooyok", "kooyyook", "koooyook", "kooooook", "kkkkkkkk" }, PAL, 156, 126, 2)
    local gema = { "..k..", ".kck.", "kcwck", ".kck.", "..k.." }
    mapa(gema, PAL, 44, 98, 2); mapa(gema, pal({ c = hex("ff9ad5") }), 150, 102, 2); mapa(gema, pal({ c = hex("8af08a") }), 176, 150, 2)
    for _, s in ipairs({ { 70, 100 }, { 132, 96 }, { 30, 150 }, { 120, 150 } }) do chispa(s[1], s[2], hex("ffd23f")) end
    -- VOLTIO arriba a la derecha con rayos
    mapa(VOLTIO, PAL, 162, 62, 2)
    chispa(158, 70, hex("ffd23f")); chispa(188, 80, hex("ffd23f"))
    -- MAXI saltando
    circ(100, 140, 26, hex("ffffff", 0.35))
    mapa(MAXI, PAL, 76, 108, 4)
    titulo("SALTABOT", 14, 4, { hex("e3263b"), hex("f08a24"), hex("ffd23f"), hex("3fcf6f"), hex("3f8cff"), hex("b04fe0"), hex("ff5ab0"), hex("e3263b") }, hex("1a1030"))
    subtitulo("LA ISLA PIXEL", 48, hex("ffffff"))
    pie()
end

portadas.galaxiamaximot = function()
    R(0, 0, W, H, hex("0b0820"))
    estrellas(160, 0, H, 3)
    -- anillos arcoiris
    local cs = { "e3263b", "f08a24", "ffd23f", "3fcf6f", "3f8cff", "b04fe0" }
    for i, c in ipairs(cs) do col(hex(c, 0.9)); G.setLineWidth(2); G.setLineStyle("rough"); G.circle("line", 100, 122, 62 - i * 7, 60) end
    circ(100, 122, 18, hex("3f8cff", 0.25))
    -- platillos
    mapa(PLATO, PAL, 20, 74, 2); mapa(PLATO, pal({ p = hex("3fcf6f") }), 150, 64, 2); mapa(PLATO, pal({ p = hex("ff5ab0") }), 160, 120, 1)
    -- disparos
    for i = 0, 6 do R(99, 60 + i * 10, 2, 5, hex("7fe3ff")) end
    for i = 0, 3 do R(78, 100 + i * 8, 2, 4, hex("ffd23f")); R(120, 100 + i * 8, 2, 4, hex("ffd23f")) end
    -- explosion
    for i = 0, 10 do local a = i / 11 * math.pi * 2; P(40 + math.cos(a) * 9, 84 + math.sin(a) * 9, hex("ffd23f")) end
    -- nave grande
    mapa(NAVE, PAL, 68, 116, 4)
    R(94, 168, 12, 8, hex("ff8a3d", 0.8)); R(97, 176, 6, 5, hex("ffd23f", 0.8))
    titulo("GALAXIA", 10, 4, hex("7fe3ff"))
    titulo("INFINITA", 42, 4, { hex("e3263b"), hex("f08a24"), hex("ffd23f"), hex("3fcf6f"), hex("3f8cff"), hex("b04fe0"), hex("ff5ab0"), hex("ffd23f") })
    pie()
end

portadas.excavabot = function()
    R(0, 0, W, 70, hex("63b3ff")); nube(20, 30, 0.8); nube(150, 22, 0.9)
    local capas = { { 70, "3fae4f" }, { 76, "7a4a2a" }, { 102, "6a6a78" }, { 128, "5a3a8a" }, { 154, "a8342a" }, { 178, "ffb43a" } }
    for i, c in ipairs(capas) do local y1 = capas[i + 1] and capas[i + 1][1] or H; R(0, c[1], W, y1 - c[1], hex(c[2])) end
    R(0, 70, W, 3, hex("8af08a"))
    love.math.setRandomSeed(11)
    for i = 1, 70 do local x, y = love.math.random(0, W - 6), love.math.random(80, 196); R(x, y, 5, 2, hex("000000", 0.18)) end
    -- minerales
    local mins = { "ffd23f", "7fe3ff", "ff5ab0", "3fcf6f", "e3263b", "ffffff", "b04fe0" }
    for i = 1, 22 do local x, y = love.math.random(4, W - 8), love.math.random(84, 190); local c = hex(mins[love.math.random(1, #mins)]); R(x, y, 4, 4, c); P(x, y, hex("ffffff")) end
    -- tunel y robot
    R(86, 70, 30, 78, hex("1a1030", 0.75))
    mapa(EXCAVA, PAL, 72, 92, 4)
    for i = 0, 8 do local a = i / 9 * math.pi; P(100 + math.cos(a) * 14, 152 + math.sin(a) * 8, hex("c98a4a")) end
    titulo("EXCAVA", 8, 5, { hex("e3263b"), hex("f08a24"), hex("ffd23f"), hex("3fcf6f"), hex("3f8cff"), hex("b04fe0") })
    titulo("BOT", 46, 4, { hex("e3263b"), hex("f08a24"), hex("ffd23f") })
    pie()
end

portadas.minerogalactico = function()
    R(0, 0, W, H, hex("0c0a24")); estrellas(140, 0, 150, 21)
    -- cometa azul
    for i = 0, 30 do circ(30 + i * 2.2, 70 - i * 1.4, 1 + i * 0.12, hex("7fe3ff", 0.05 + i * 0.015)) end
    circ(98, 26, 5, hex("dff6ff")); circ(98, 26, 9, hex("7fe3ff", 0.35))
    -- planeta grande abajo
    circ(100, 300, 160, hex("8a5ad9")); circ(100, 300, 156, hex("6b3fb0"))
    for _, c in ipairs({ { 40, 160, 8 }, { 150, 168, 10 }, { 95, 178, 6 } }) do circ(c[1], c[2], c[3], hex("4a2a80")) end
    -- asteroides
    for _, a in ipairs({ { 24, 110, 7 }, { 176, 96, 9 }, { 160, 136, 4 } }) do circ(a[1], a[2], a[3], hex("8a7a6a")); circ(a[1] - 2, a[2] - 2, a[3] / 3, hex("a89a8a")) end
    -- nave pequena
    mapa(NAVE, pal({ c = hex("ffd23f"), b = hex("f08a24") }), 140, 66, 2)
    -- minero
    mapa(MINERO, PAL, 72, 104, 4)
    R(60, 150, 16, 4, hex("c0c0d0")); R(52, 151, 8, 2, hex("ffd23f"))
    titulo("MINERO", 8, 5, hex("ffd23f"))
    titulo("GALACTICO", 48, 3, hex("7fe3ff"))
    pie()
end

portadas.aspirabot = function()
    degradado(0, 160, hex("ff9a5a"), hex("ffd9a0"), 10)
    -- ciudad
    love.math.setRandomSeed(5)
    for x = 0, W, 18 do local h = love.math.random(30, 70); R(x, 160 - h, 16, h, hex("5a4a8a")); for wy = 160 - h + 4, 154, 8 do for wx = x + 3, x + 12, 6 do R(wx, wy, 3, 4, hex("ffd23f", love.math.random() < 0.6 and 0.9 or 0.2)) end end end
    R(0, 160, W, 40, hex("3a3a4a")); R(0, 160, W, 3, hex("8a8a9a"))
    -- remolino de aspiradora
    col(hex("ffffff", 0.7)); G.setLineWidth(1)
    for i = 0, 3 do G.arc("line", "open", 150, 120, 12 + i * 8, -0.9, 0.9, 20) end
    -- enemigos chupados
    local bicho = { ".kkkk.", "krrrrk", "rwkrwk", "krrrrk", ".k..k." }
    mapa(bicho, PAL, 168, 108, 2); mapa(bicho, pal({ r = hex("b04fe0") }), 180, 132, 1)
    -- bola rodando
    circ(40, 168, 12, hex("b04fe0")); circ(36, 164, 4, hex("ff9ad5"))
    for i = 1, 4 do R(2, 160 + i * 4, 14 - i * 2, 1, hex("ffffff", 0.7)) end
    mapa(ASPIRA, PAL, 70, 110, 4)
    titulo("ASPIRABOT", 14, 3, hex("3fcf6f"))
    subtitulo("ASPIRA Y LANZA", 42, hex("ffffff"))
    pie()
end

portadas.nevabot = function()
    degradado(0, 200, hex("1a2a6a"), hex("6a8ad9"), 10)
    estrellas(40, 0, 80, 9)
    -- pinos nevados
    for _, x in ipairs({ 6, 36, 160, 186 }) do col(hex("1f5a4a")); G.polygon("fill", x, 110, x + 14, 160, x - 14, 160); col(hex("ffffff")); G.polygon("fill", x, 110, x + 5, 126, x - 5, 126) end
    R(0, 160, W, 40, hex("e8f4ff")); R(0, 160, W, 2, hex("ffffff"))
    -- copos
    love.math.setRandomSeed(4)
    for i = 1, 50 do P(love.math.random(0, W), love.math.random(60, 160), hex("ffffff")) end
    -- bola de nieve gigante con enemigo
    circ(152, 146, 18, hex("ffffff")); circ(146, 140, 6, hex("dff6ff"))
    mapa({ "kk..kk", ".rkkr.", "..kk.." }, PAL, 150, 144, 2)
    -- disparos de nieve
    for i = 0, 3 do circ(118 + i * 6, 138, 2, hex("ffffff")) end
    mapa(NEVA, PAL, 42, 108, 4)
    titulo("NEVABOT", 14, 4, hex("dff6ff"), hex("1a1030"))
    subtitulo("50 PISOS DE NIEVE", 48, hex("ffd23f"))
    pie()
end

portadas.comandomaximot = function()
    degradado(0, 200, hex("3a1a1a"), hex("e36a2a"), 10)
    rayos(100, 120, hex("ffffff", 0.06), 16)
    -- jungla de metal
    for x = 0, W, 24 do R(x, 110, 6, 60, hex("2a2a3a")); R(x - 6, 110, 18, 4, hex("4a4a5a")) end
    R(0, 168, W, 32, hex("2a2a3a")); R(0, 168, W, 2, hex("8a8a9a"))
    -- drones
    local dron = { "kkkkkkkk", ".kggggk.", "kgrrrrgk", ".kkkkkk." }
    mapa(dron, PAL, 140, 70, 3); mapa(dron, PAL, 20, 86, 2)
    -- explosion
    for r = 12, 4, -4 do circ(166, 82, r, ({ [12] = hex("ff8a3d"), [8] = hex("ffd23f"), [4] = hex("ffffff") })[r]) end
    -- balas
    for i = 0, 5 do R(124 + i * 7, 118 - i * 5, 4, 2, hex("ffd23f")) end
    mapa(COMANDO, PAL, 46, 110, 4)
    titulo("COMANDO", 10, 4, hex("ff8a3d"))
    titulo("MAXIMOT", 42, 4, hex("ffd23f"))
    pie()
end

portadas.maxiaventura = function()
    degradado(0, 140, hex("2a3a8a"), hex("9ad0ff"), 10)
    -- castillo sombra al fondo
    col(hex("3a2a5a")); R(130, 70, 50, 60); R(126, 60, 10, 20); R(174, 60, 10, 20); R(148, 50, 14, 30)
    for _, x in ipairs({ 126, 131, 174, 179, 148, 153, 158 }) do R(x, x >= 148 and x <= 158 and 46 or 56, 3, 4) end
    R(152, 100, 6, 30, hex("1a1030"))
    -- valle
    circ(40, 200, 80, hex("3fae4f")); circ(170, 210, 90, hex("2f8a3a")); R(0, 160, W, 40, hex("4abf5a"))
    -- arboles
    for _, x in ipairs({ 14, 30, 182 }) do R(x - 1, 150, 3, 12, hex("7a4a2a")); circ(x, 146, 8, hex("1f6a3a")) end
    -- estrellas del valle
    for i, x in ipairs({ 20, 44, 68, 132, 156, 180 }) do chispa(x, 96 + (i % 2) * 8, hex("ffd23f")) end
    -- espada de luz
    R(132, 104, 3, 40, hex("7fe3ff")); R(131, 104, 5, 40, hex("7fe3ff", 0.3)); R(129, 142, 9, 3, hex("8a93a6"))
    mapa(AVENT, PAL, 70, 112, 4)
    titulo("MAXI", 8, 5, hex("ffd23f"))
    titulo("AVENTURA", 46, 4, hex("ffffff"))
    subtitulo("LAS 8 ESTRELLAS DEL VALLE", 80, hex("ffd23f"))
    pie()
end

portadas.princesaaurora = function()
    -- fondo: una foto del propio juego en 3D (Maximo y Aurora en la plaza de la Aldea Brisa)
    local img = G.newImage("princesaaurora-fondo.png")
    G.setColor(1, 1, 1, 1); G.draw(img, 0, 0, 0, W / img:getWidth(), H / img:getHeight())
    -- cielo un poco mas oscuro arriba para que se lea el titulo
    for i = 0, 9 do R(0, i * 9, W, 9, hex("1a1030", 0.42 - i * 0.04)) end
    subtitulo("LAS AVENTURAS DE MAXIMO Y LA", 6, hex("ffe7a8"))
    titulo("PRINCESA", 20, 4, { hex("ff9a7a"), hex("ffb38a"), hex("ffd08a"), hex("ffe08a"), hex("ffd08a"), hex("ffb38a"), hex("ff9a7a"), hex("e88ad8") })
    titulo("AURORA", 52, 5, hex("ffd23f"))
    for i, x in ipairs({ 14, 30, 170, 186 }) do chispa(x, 30 + (i % 2) * 14, hex("fff4c0")) end
    pie()
end

portadas.robofabrica = function()
    -- (idea de Maximo) ROBOFABRICA ESTELAR: estacion espacial de robots
    R(0, 0, W, H, hex("0c0a24")); estrellas(120, 0, 110, 31)
    circ(172, 92, 16, hex("6b3fb0")); circ(168, 88, 11, hex("8a5ad9")); circ(164, 84, 3, hex("b9a0f0"))
    -- pared de la estacion con ventanas
    R(0, 104, W, 56, hex("2a2232")); R(0, 104, W, 2, hex("f08a24"))
    for _, x in ipairs({ 6, 150 }) do
        -- maquina con su ventanita
        R(x, 116, 44, 40, hex("7a4a1a")); R(x, 116, 44, 3, hex("ffb43a"))
        R(x + 12, 123, 20, 16, hex("1a1030"))
        circ(x + 22, 131, 5, (x == 6) and hex("c9d2e8") or hex("7fe3ff")); circ(x + 22, 131, 2, hex("1a1030"))
        R(x + 14, 144, 4, 2, hex("3fcf6f")); R(x + 20, 144, 4, 2, hex("3a3a4a")); R(x + 26, 144, 4, 2, hex("3a3a4a"))
        R(x + 18, 108, 8, 8, hex("8a93a6"))
    end
    -- humo
    for i = 0, 3 do circ(172 + i * 3, 100 - i * 6, 2 + i, hex("c9d2e8", 0.35)) end
    -- piso y cinta
    R(0, 156, W, 22, hex("3a3240")); R(0, 158, W, 7, hex("3a3a4a")); R(0, 158, W, 1, hex("8a93a6"))
    for x = 2, W, 6 do R(x, 159, 2, 5, hex("1a1030")) end
    local cosas = { "ffd23f", "7fe3ff", "ff5ab0", "3fcf6f", "e3263b", "ffffff", "b04fe0" }
    for i, x in ipairs({ 8, 34, 58, 132, 154, 176, 194 }) do R(x, 152, 5, 5, hex(cosas[i])); P(x + 1, 153, hex("ffffff")) end
    -- el robot
    local ROBOT = {
        "....y....",
        "....g....",
        ".ooooooo.",
        ".oKKKKKo.",
        ".oKcKcKo.",
        ".oKKKKKo.",
        ".ooooooo.",
        "..ggggg..",
        "o.ooyoo.o",
        "o.ooooo.o",
        "..ggggg..",
        ".dd...dd.",
    }
    mapa(ROBOT, PAL, 78, 96, 5)
    -- monedas que salen
    for i, c in ipairs({ { 64, 92 }, { 130, 84 }, { 140, 104 }, { 56, 112 } }) do circ(c[1], c[2], 4, hex("ffd23f")); R(c[1] - 1, c[2] - 2, 2, 4, hex("f08a24")) end
    titulo("ROBO", 6, 5, { hex("e3263b"), hex("f08a24"), hex("ffd23f"), hex("3fcf6f") })
    titulo("FABRICA", 44, 4, { hex("3f8cff"), hex("b04fe0"), hex("ff5ab0"), hex("e3263b"), hex("f08a24"), hex("ffd23f"), hex("3fcf6f") })
    titulo("ESTELAR", 80, 2, hex("7fe3ff"))
    pie()
end

portadas.raizprofunda = function()
    -- (idea de Maximo) RAIZ PROFUNDA: arbol gigante hueco, cuevas y raices
    degradado(0, 120, hex("5aa9ec"), hex("bfe3ff"))
    circ(170, 30, 14, hex("fff3b0", 0.35)); circ(170, 30, 10, hex("fff6c8"))
    for x = 0, W, 2 do R(x, 92 - math.sin(x * 0.03) * 10 - math.sin(x * 0.08) * 4, 2, 40, hex("8fa6cf")) end
    nube(20, 40, 1); nube(130, 58, 0.8)
    -- tierra y cueva
    R(0, 118, W, 82, hex("6a4426")); R(0, 116, W, 4, hex("4fae45"))
    for x = 0, W, 3 do R(x, 113 + (x * 7) % 3, 1, 3, hex("5cc24f")) end
    R(0, 150, W, 50, hex("2c2a33"))
    for i, c in ipairs({ { 20, 160 }, { 60, 172 }, { 150, 165 }, { 178, 176 }, { 110, 180 } }) do
        R(c[1] - 3, c[2], 7, 3, hex("55ffd0")); R(c[1], c[2] + 3, 1, 4, hex("e6f5e6")); circ(c[1], c[2] + 1, 6, hex("55ffd0", 0.18))
    end
    -- raices
    for i = 0, 4 do
        local x = 88 + i * 6
        for k = 0, 22 do R(x + math.sin(k * 0.3 + i) * k * 0.9 * ((i % 2) * 2 - 1), 118 + k * 2, 4, 3, hex("a07d4f")) end
    end
    -- el tronco hueco con su cuarto iluminado
    R(70, 30, 60, 88, hex("5a3a20")); R(74, 34, 52, 82, hex("7a5230"))
    R(80, 60, 40, 56, hex("3b2414"))
    R(80, 88, 40, 3, hex("c4915a")); R(84, 74, 4, 4, hex("ffd96a")); R(112, 74, 4, 4, hex("ffd96a"))
    circ(86, 76, 7, hex("ffd96a", 0.25)); circ(114, 76, 7, hex("ffd96a", 0.25))
    for y = 62, 114, 3 do R(98, y, 4, 1, hex("c4915a")) end
    R(97, 60, 1, 56, hex("8a6238")); R(102, 60, 1, 56, hex("8a6238"))
    -- copa redonda
    for _, h in ipairs({ { 100, 26, 36 }, { 62, 40, 20 }, { 138, 40, 20 } }) do circ(h[1], h[2], h[3], hex("2f8a3a")); circ(h[1] - 5, h[2] - 5, h[3] * 0.7, hex("47ac4a")) end
    -- el explorador con su linterna
    local NINO = {
        "..hhh..",
        ".hhhhh.",
        ".ppppp.",
        ".pkpkp.",
        ".ppppp.",
        "..vvv..",
        ".vvvvv.",
        "p.vvv.p",
        "..aaa..",
        "..a.a..",
    }
    mapa(NINO, { h = hex("5a3418"), p = hex("f2c09a"), k = hex("1a1a24"), v = hex("4cb35a"), a = hex("3f63c0") }, 112, 100, 2)
    R(116, 100, 4, 2, hex("fff27a"))
    titulo("RAIZ", 4, 5, { hex("7be05a"), hex("b8e04a"), hex("f0c040"), hex("e08a3a") })
    titulo("PROFUNDA", 42, 3, hex("fff0c8"))
    pie()
end

portadas.cubolandia = function()
    -- (idea de Maximo) CUBOLANDIA MAXIMOT: islitas de cubos flotando entre nubes
    degradado(0, H, hex("6cb4f5"), hex("d8efff"))
    nube(10, 150, 1.2); nube(150, 70, 1); nube(160, 160, 0.9)
    local function cubo(cx, cy, top, lado)
        local l2 = { lado[1] * 0.78, lado[2] * 0.78, lado[3] * 0.78, 1 }
        local l3 = { lado[1] * 0.62, lado[2] * 0.62, lado[3] * 0.62, 1 }
        col(top); G.polygon("fill", cx, cy, cx + 10, cy + 5, cx, cy + 10, cx - 10, cy + 5)
        col(l2); G.polygon("fill", cx - 10, cy + 5, cx, cy + 10, cx, cy + 20, cx - 10, cy + 15)
        col(l3); G.polygon("fill", cx, cy + 10, cx + 10, cy + 5, cx + 10, cy + 15, cx, cy + 20)
    end
    local verde, tierra, piedra = hex("58c24a"), hex("8a5a32"), hex("9aa0ad")
    local ox, oy = 100, 96
    for z = -3, 1 do
        for s = -8, 8 do
            for u = -4, 4 do
                local v = s - u
                if v >= -4 and v <= 4 then
                    local d = u * u + v * v
                    local lim = 18 + z * 4
                    if d <= lim then
                        local x, y = ox + (u - v) * 10, oy + (u + v) * 5 - z * 10
                        if z == 1 then cubo(x, y, verde, tierra) elseif z >= -1 then cubo(x, y, tierra, tierra) else cubo(x, y, piedra, piedra) end
                    end
                end
            end
        end
    end
    -- arbolito, cristales y el cofre
    for z = 2, 4 do cubo(ox - 20, oy - 10 - z * 10 + 10, hex("c9a06a"), hex("7a5230")) end
    for _, c in ipairs({ { -30, -40 }, { -20, -45 }, { -10, -40 }, { -20, -35 }, { -20, -55 } }) do cubo(ox + c[1], oy + c[2] - 10, hex("4fbf55"), hex("3c9a44")) end
    cubo(ox + 24, oy - 18, hex("7fefff"), hex("49c6e6")); cubo(ox + 24, oy - 28, hex("7fefff"), hex("49c6e6"))
    cubo(ox + 4, oy - 6, hex("c08af0"), hex("8a4fc0")); R(ox + 3, oy - 2, 2, 12, hex("ffd23f"))
    -- islitas lejanas
    cubo(30, 120, hex("fffefa"), hex("e0e4ee")); cubo(40, 125, hex("ffd23f"), hex("c99a20"))
    cubo(168, 118, hex("f2dc95"), hex("d8b86a")); cubo(178, 113, hex("7fefff"), hex("49c6e6"))
    titulo("CUBOLANDIA", 6, 3, { hex("ff6b6b"), hex("ffa94d"), hex("ffd23f"), hex("69db7c"), hex("4dabf7"), hex("b197fc") })
    titulo("MAXIMOT", 32, 4, hex("ffffff"))
    pie()
end

-- ---------------------------------------------------------- guardar
-- (antes) local orden = { "maxitron", "kartsmaximot", "saltomaximot", "galaxiamaximot", "excavabot", "minerogalactico", "aspirabot", "nevabot", "comandomaximot", "maxiaventura" }
-- (antes) local orden = { "maxitron", "kartsmaximot", "saltomaximot", "galaxiamaximot", "excavabot", "minerogalactico", "aspirabot", "nevabot", "comandomaximot", "maxiaventura", "princesaaurora" }
-- (antes) local orden = { "maxitron", "kartsmaximot", "saltomaximot", "galaxiamaximot", "excavabot", "minerogalactico", "aspirabot", "nevabot", "comandomaximot", "maxiaventura", "princesaaurora", "robofabrica" }
local orden = { "maxitron", "kartsmaximot", "saltomaximot", "galaxiamaximot", "excavabot", "minerogalactico", "aspirabot", "nevabot", "comandomaximot", "maxiaventura", "princesaaurora", "robofabrica", "raizprofunda", "cubolandia" }
local guardadas = {}

function love.load()
    G.setDefaultFilter("nearest", "nearest")
    G.setLineStyle("rough")
    local chico = G.newCanvas(W, H)
    local grande = G.newCanvas(W * ESC, H * ESC)
    for _, id in ipairs(orden) do
        G.setCanvas(chico); G.clear(0, 0, 0, 1); G.setColor(1, 1, 1, 1); G.setLineWidth(1)
        portadas[id]()
        G.setCanvas(grande); G.clear(0, 0, 0, 1); G.setColor(1, 1, 1, 1)
        G.draw(chico, 0, 0, 0, ESC, ESC)
        G.setCanvas()
        grande:newImageData():encode("png", id .. ".png")
        guardadas[#guardadas + 1] = id
    end
    -- hoja con todas juntas (para revisarlas de un vistazo)
    local hoja = G.newCanvas(4 * W * 2, 3 * H * 2)
    G.setCanvas(hoja); G.clear(0, 0, 0, 1); G.setColor(1, 1, 1, 1)
    for i, id in ipairs(orden) do
        local img = G.newImage(id .. ".png")
        G.draw(img, ((i - 1) % 4) * W * 2, math.floor((i - 1) / 4) * H * 2, 0, 2 / ESC, 2 / ESC)
    end
    G.setCanvas(); hoja:newImageData():encode("png", "todas.png")
    love.filesystem.write("listo.txt", table.concat(guardadas, "\n") .. "\n" .. love.filesystem.getSaveDirectory() .. "\n")
    love.event.quit()
end
