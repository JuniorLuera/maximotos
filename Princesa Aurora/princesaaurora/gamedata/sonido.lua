-- Sonidos y musica chiptune hechos en codigo (melodias originales)
local S = {sfx = {}, mus = {}, actual = nil, musicaOn = true, sonidoOn = true}
local RATE = 22050
local sin, floor, random, pi = math.sin, math.floor, math.random, math.pi

local function frec(n)
    local nombres = {C = 0, D = 2, E = 4, F = 5, G = 7, A = 9, B = 11}
    local letra, alt, oct = n:match("^(%a)([#b]?)(%d)$")
    if not letra then return nil end
    local s = nombres[letra:upper()] + (alt == "#" and 1 or (alt == "b" and -1 or 0))
    local midi = (tonumber(oct) + 1) * 12 + s
    return 440 * 2 ^ ((midi - 69) / 12)
end
S.frec = frec

local semilla = 12345
local function ruido()
    semilla = (semilla * 1103515245 + 12345) % 2147483648
    return (semilla / 1073741824) - 1
end

local function onda(tipo, fase)
    local f = fase % 1
    if tipo == "cuad" then return f < 0.5 and 1 or -1
    elseif tipo == "cuad25" then return f < 0.25 and 1 or -1
    elseif tipo == "cuad12" then return f < 0.125 and 1 or -1
    elseif tipo == "tri" then return f < 0.5 and (4 * f - 1) or (3 - 4 * f)
    elseif tipo == "sierra" then return 2 * f - 1
    elseif tipo == "seno" then return sin(f * 2 * pi)
    end
    return 0
end

-- efecto: lista de tramos {dur, f0, f1, tipo, vol, ruido}
local function efecto(tramos, volGlobal)
    local total = 0
    for _, t in ipairs(tramos) do total = total + t[1] end
    local n = floor(total * RATE)
    local sd = love.sound.newSoundData(n, RATE, 16, 1)
    local i, fase = 0, 0
    for _, t in ipairs(tramos) do
        local m = floor(t[1] * RATE)
        for k = 0, m - 1 do
            if i >= n then break end
            local p = k / m
            local f = t[2] + (t[3] - t[2]) * p
            fase = fase + f / RATE
            local v
            if t[4] == "ruido" then v = ruido() else v = onda(t[4], fase) end
            local env = (t[5] or 1) * (1 - p) ^ (t[6] or 1)
            if k < 40 then env = env * k / 40 end
            sd:setSample(i, v * env * (volGlobal or 0.35))
            i = i + 1
        end
    end
    return love.audio.newSource(sd, "static")
end

function S.crearEfectos()
    local E = S.sfx
    E.espada = efecto({{0.11, 1400, 300, "ruido", 0.8, 1.5}}, 0.25)
    E.golpe = efecto({{0.09, 260, 70, "cuad", 1, 1}})
    E.dano = efecto({{0.08, 520, 300, "cuad", 1, 0.2}, {0.16, 330, 120, "cuad", 1, 1}})
    E.gema = efecto({{0.05, 1320, 1320, "tri", 1, 0.2}, {0.1, 1760, 1760, "tri", 1, 1}})
    E.corazon = efecto({{0.06, 660, 660, "cuad25", 1, 0.1}, {0.06, 880, 880, "cuad25", 1, 0.1}, {0.12, 1320, 1320, "cuad25", 1, 1}})
    E.item = efecto({{0.12, frec("C5"), frec("C5"), "cuad25", 1, 0.2}, {0.12, frec("E5"), frec("E5"), "cuad25", 1, 0.2},
        {0.12, frec("G5"), frec("G5"), "cuad25", 1, 0.2}, {0.45, frec("C6"), frec("C6"), "cuad25", 1, 1}})
    E.llave = efecto({{0.06, 1500, 1500, "cuad", 0.8, 0.1}, {0.06, 2000, 2000, "cuad", 0.8, 0.1}, {0.12, 2500, 2500, "cuad", 0.8, 1}})
    E.puerta = efecto({{0.3, 120, 60, "ruido", 1, 1}, {0.12, 90, 50, "cuad", 0.6, 1}})
    E.bomba = efecto({{0.6, 200, 40, "ruido", 1, 2}}, 0.5)
    E.mecha = efecto({{0.05, 3000, 3000, "ruido", 0.4, 1}})
    E.honda = efecto({{0.08, 900, 2200, "tri", 1, 1}})
    E.bumeran = efecto({{0.07, 600, 900, "cuad25", 0.6, 0}, {0.07, 900, 600, "cuad25", 0.6, 0}, {0.07, 600, 900, "cuad25", 0.6, 0}, {0.07, 900, 600, "cuad25", 0.6, 1}})
    E.gancho = efecto({{0.03, 2400, 2400, "cuad", 0.7, 1}, {0.03, 0, 0, "tri", 0, 1}, {0.03, 2000, 2000, "cuad", 0.7, 1}, {0.03, 0, 0, "tri", 0, 1}, {0.05, 1600, 1600, "cuad", 0.7, 1}})
    E.salto = efecto({{0.18, 300, 900, "cuad25", 1, 0.6}})
    E.resorte = efecto({{0.08, 200, 600, "tri", 1, 0.2}, {0.2, 600, 1400, "cuad25", 1, 1}})
    local t = {}
    for i, n in ipairs({"C5", "E5", "G5", "B5", "D6", "G6", "B6"}) do t[#t + 1] = {0.07, frec(n), frec(n) * 1.01, "tri", 1, 0.5} end
    t[#t + 1] = {0.4, frec("C7"), frec("C7"), "tri", 1, 1.5}
    E.cetro = efecto(t)
    E.reloj = efecto({{0.05, 1800, 1800, "cuad", 1, 1}, {0.15, 0, 0, "tri", 0, 1}, {0.05, 1200, 1200, "cuad", 1, 1}, {0.15, 0, 0, "tri", 0, 1},
        {0.5, 200, 1600, "sierra", 0.7, 0.5}})
    E.menu = efecto({{0.04, 880, 880, "cuad25", 1, 1}}, 0.25)
    E.acepta = efecto({{0.05, 660, 660, "cuad25", 1, 0.2}, {0.09, 990, 990, "cuad25", 1, 1}}, 0.3)
    E.error = efecto({{0.18, 160, 140, "cuad", 1, 0.5}}, 0.3)
    E.texto = efecto({{0.025, 1100, 1100, "cuad25", 1, 1}}, 0.12)
    E.muere = efecto({{0.05, 800, 400, "cuad", 1, 0.2}, {0.2, 300, 60, "ruido", 1, 1}})
    E.jefe = efecto({{0.25, 150, 40, "cuad", 1, 1}, {0.2, 120, 30, "ruido", 1, 1}}, 0.45)
    E.clink = efecto({{0.07, 2600, 2300, "cuad12", 1, 1}}, 0.25)
    E.caida = efecto({{0.4, 900, 100, "cuad25", 1, 0.6}})
    E.cofre = efecto({{0.1, frec("G4"), frec("G4"), "tri", 1, 0.2}, {0.1, frec("C5"), frec("C5"), "tri", 1, 0.2}, {0.1, frec("E5"), frec("E5"), "tri", 1, 0.2}, {0.3, frec("G5"), frec("G5"), "tri", 1, 1}}, 0.4)
    E.romper = efecto({{0.12, 600, 200, "ruido", 1, 1}}, 0.3)
    E.antorcha = efecto({{0.25, 300, 900, "ruido", 0.8, 1}}, 0.3)
    E.cristal = efecto({{0.1, frec("E6"), frec("E6"), "tri", 1, 0.3}, {0.1, frec("B5"), frec("B5"), "tri", 1, 0.3}, {0.1, frec("G#6"), frec("G#6"), "tri", 1, 0.3}, {0.6, frec("E7"), frec("E7"), "tri", 1, 1}}, 0.35)
    E.interruptor = efecto({{0.06, 1200, 1200, "cuad", 1, 0.1}, {0.1, 1600, 1600, "cuad", 1, 1}}, 0.3)
    E.escudo = efecto({{0.05, 3000, 2500, "cuad12", 1, 1}}, 0.25)
    E.risa = efecto({{0.12, 220, 180, "sierra", 1, 0.3}, {0.12, 200, 160, "sierra", 1, 0.3}, {0.2, 180, 120, "sierra", 1, 1}}, 0.35)
end

function S.sonar(n, tono)
    if not S.sonidoOn then return end
    local s = S.sfx[n]
    if not s then return end
    s:stop()
    s:setPitch(tono or 1)
    s:play()
end

-- ===================================================== musica
-- cada cancion: bpm, acordes (uno por compas de 8 pasos), melodia (tokens por paso de corchea), bateria, ondas
local CANCIONES = {
    titulo = {bpm = 96, onda = "cuad25", acordes = "C Am F G C Am Dm G",
        mel = "E5 - G5 - C6 - B5 A5 G5 - - - E5 - D5 - C5 - E5 - A5 - G5 - E5 - - - . . . . " ..
              "F5 - E5 - D5 - C5 - D5 - E5 - G5 - - - E5 - G5 - C6 - B5 - A5 - G5 - - - D5 - . . " ..
              "E5 - G5 - C6 - B5 A5 G5 - - - E5 - D5 - C5 - E5 - A5 - G5 - E5 - - - . . . . " ..
              "F5 - A5 - G5 - F5 - E5 - D5 - C5 - - - D5 - - - E5 - D5 - B4 - G4 - - - . . . .",
        bat = "k...s...k.k.s...", arp = true},
    aldea = {bpm = 118, onda = "cuad25", acordes = "G Em C D G Em C D",
        mel = "G4 - B4 - D5 - B4 - C5 - E5 - D5 - - - B4 - D5 - G5 - F#5 E5 D5 - - - . . " ..
              "E5 - D5 - C5 - B4 - A4 - B4 - C5 - - - B4 - A4 - F#4 - A4 - D5 - - - . . " ..
              "G4 - B4 - D5 - G5 - E5 - D5 - C5 - - - B4 - C5 - E5 - D5 - C5 B4 A4 - - - . . " ..
              "C5 - B4 - A4 - G4 - E4 - G4 - C5 - - - D5 - C5 - A4 - F#4 - G4 - - - - - . .",
        bat = "k.h.s.h.k.h.s.hh", arp = true},
    bosque = {bpm = 104, onda = "tri", acordes = "Am F C G Am F G E",
        mel = "A4 - C5 - E5 - - D5 C5 - - - B4 - A4 - C5 - - - G4 - E4 - G4 - C5 - - - . . " ..
              "B4 - - - D5 - G5 - F5 - E5 - D5 - - - C5 - B4 - A4 - B4 - C5 - - - E5 - - - " ..
              "A5 - G5 - E5 - - - F5 - E5 - C5 - - - E5 - D5 - C5 - - - G4 - A4 - B4 - D5 - " ..
              "C5 - A4 - C5 - F5 - E5 - - - D5 - . . B4 - G#4 - B4 - E5 - - - - - . . . .",
        bat = "k...h.h.k.h.h...", arp = true},
    lago = {bpm = 92, onda = "seno", acordes = "D Bm G A D Bm Em A",
        mel = "F#5 - - - A5 - - - D6 - C#6 - B5 - - - A5 - - - F#5 - - - D5 - E5 - F#5 - - - " ..
              "G5 - - - B5 - - - A5 - G5 - F#5 - E5 - F#5 - - - - - D5 - E5 - - - . . . . " ..
              "F#5 - - - A5 - - - D6 - - - E6 - - - D6 - B5 - A5 - F#5 - B5 - - - - - . . " ..
              "G5 - F#5 - E5 - D5 - B4 - D5 - E5 - - - E5 - F#5 - G5 - A5 - - - - - . . . .",
        bat = "k.......s.......", arp = true},
    montana = {bpm = 84, onda = "tri", acordes = "Em C G D Em C D B",
        mel = "E5 - - - G5 - - - B5 - - - A5 - G5 - E5 - - - - - D5 - E5 - G5 - D5 - - - " ..
              "B4 - - - D5 - - - G5 - F#5 - E5 - D5 - F#5 - - - A5 - - - D6 - - - . . . . " ..
              "E6 - - - D6 - B5 - G5 - - - A5 - B5 - C6 - - - B5 - A5 - G5 - - - E5 - - - " ..
              "C5 - E5 - G5 - E5 - D5 - F#5 - A5 - - - D#5 - F#5 - B5 - - - - - . . . . . .",
        bat = "k.......k...s...", arp = true},
    desierto = {bpm = 124, onda = "cuad12", acordes = "Dm Dm Bb A Dm Gm A A",
        mel = "D5 - E5 F5 - - A5 - G5 F5 E5 - D5 - - - C#5 - D5 E5 - - G5 - F5 - E5 - D5 - - - " ..
              "Bb4 - D5 - F5 - Bb5 - A5 - G5 - F5 - E5 - E5 - - F5 E5 - C#5 - A4 - - - . . . . " ..
              "D5 - F5 - A5 - D6 - C6 - Bb5 - A5 - G5 - G5 - Bb5 - D6 - Bb5 - A5 - G5 - F5 - E5 - " ..
              "E5 - F5 - G5 - A5 - C#6 - - - A5 - - - E5 - - - A4 - C#5 - E5 - A5 - - - . .",
        bat = "k.hks.h.k.hks.hk", arp = true},
    costa = {bpm = 110, onda = "cuad25", acordes = "F C Dm Bb F C Bb C",
        mel = "A4 - C5 - F5 - - - E5 - D5 - C5 - - - D5 - F5 - A5 - G5 - F5 - - - - - . . " ..
              "D5 - F5 - Bb5 - A5 - G5 - - - E5 - - - F5 - - - G5 - A5 - C6 - - - . . . . " ..
              "C6 - A5 - F5 - A5 - G5 - E5 - C5 - - - D5 - F5 - A5 - C6 - Bb5 - A5 - G5 - - - " ..
              "F5 - D5 - Bb4 - D5 - G5 - - - - - . . E5 - - - G5 - C6 - - - - - . . . .",
        bat = "k.h.s.hkk.h.s.h.", arp = true},
    castillo = {bpm = 100, onda = "cuad", acordes = "Cm Ab Bb G Cm Ab Fm G",
        mel = "C5 - - - Eb5 - D5 - C5 - - - G4 - - - Ab4 - C5 - Eb5 - Ab5 - G5 - - - - - . . " ..
              "F5 - Eb5 - D5 - Bb4 - D5 - F5 - Bb5 - - - G5 - - - D5 - - - B4 - - - G4 - - - " ..
              "C6 - - - Bb5 - Ab5 - G5 - - - Eb5 - - - Ab5 - G5 - F5 - Eb5 - C5 - - - . . . . " ..
              "F5 - Ab5 - C6 - Ab5 - F5 - Eb5 - D5 - - - B4 - D5 - F5 - G5 - - - - - . . . .",
        bat = "k.k.s...k.k.s.ss", arp = true},
    pasado = {bpm = 88, onda = "tri", acordes = "F Dm Bb C F Dm Gm C",
        mel = "C5 - - - F5 - - - A5 - G5 - F5 - - - D5 - - - F5 - - - A5 - - - . . . . " ..
              "Bb4 - - - D5 - F5 - Bb5 - A5 - G5 - - - E5 - - - G5 - - - C6 - - - . . . . " ..
              "A5 - - - C6 - - - A5 - G5 - F5 - - - D5 - - - F5 - - - A5 - G5 - F5 - - - " ..
              "Bb4 - D5 - G5 - - - F5 - - - E5 - C5 - - - E5 - G5 - Bb5 - A5 - - - . . . .",
        bat = "k.......h...h...", arp = true},
    mazmorra = {bpm = 112, onda = "cuad25", acordes = "Am Am G G F F E E",
        mel = "A4 - . A4 C5 - . B4 A4 - . . E4 - . . G4 - . G4 B4 - . A4 G4 - . . D4 - . . " ..
              "F4 - . F4 A4 - . G4 F4 - . . C5 - . . B4 - . G#4 E4 - . . B4 - C5 - D5 - . . " ..
              "E5 - . E5 D5 - . C5 B4 - . . A4 - . . G4 - . B4 D5 - . C5 B4 - . . G4 - . . " ..
              "A4 - C5 - F5 - E5 - D5 - C5 - A4 - . . G#4 - B4 - E5 - D5 - B4 - G#4 - E4 - . .",
        bat = "k..sk.s.k..sk.ss", arp = false},
    cueva = {bpm = 80, onda = "seno", acordes = "Em Em C C Am Am B B",
        mel = "E5 - - - . . G5 - - - . . B5 - - - . . A5 - - - . . G5 - - - . . . . " ..
              "E5 - - - . . C5 - - - . . E5 - - - . . G5 - - - F#5 - - - . . . . . . " ..
              "A5 - - - . . G5 - - - . . E5 - - - . . C5 - - - . . A4 - - - . . . . " ..
              "B4 - - - . . D#5 - - - . . F#5 - - - . . B5 - - - . . . . . . . . . .",
        bat = "k...............", arp = true},
    jefe = {bpm = 148, onda = "cuad", acordes = "Em Em C D Em Em C B",
        mel = "E5 E5 . E5 G5 . E5 . B5 . A5 . G5 . F#5 . E5 E5 . E5 G5 . E5 . C6 . B5 . A5 . G5 . " ..
              "C6 . B5 . G5 . E5 . C5 . E5 . G5 . C6 . D6 . C6 . A5 . F#5 . D5 . F#5 . A5 . D6 . " ..
              "E5 E5 . E5 G5 . E5 . B5 . A5 . G5 . F#5 . E5 E5 . E5 G5 . E5 . C6 . B5 . A5 . G5 . " ..
              "C6 - B5 - A5 - G5 - E5 - G5 - C6 - E6 - D#6 - - - B5 - - - F#5 - - - D#5 - B4 - ",
        bat = "k.skk.s.k.skk.ss", arp = false},
    jefefinal = {bpm = 156, onda = "sierra", acordes = "Cm Cm Ab Bb Cm Cm Ab G",
        mel = "C5 . C5 . Eb5 . G5 . C6 - - Bb5 Ab5 - G5 . C5 . C5 . Eb5 . G5 . D6 - - C6 Bb5 - Ab5 . " ..
              "Ab5 - - - G5 - F5 - Eb5 - - - F5 - G5 - Bb5 - - - Ab5 - G5 - F5 - - - D5 - - - " ..
              "C5 . C5 . Eb5 . G5 . C6 - - Bb5 Ab5 - G5 . C5 . C5 . Eb5 . G5 . Eb6 - - D6 C6 - Bb5 . " ..
              "Ab5 - C6 - Eb6 - C6 - Ab5 - Eb5 - C5 - - - B4 - D5 - F5 - G5 - B5 - D6 - G5 - - - ",
        bat = "kskskksskskskkss", arp = false},
    final = {bpm = 100, onda = "cuad25", acordes = "C G Am Em F C F G C G Am Em F G C C",
        mel = "E5 - - - G5 - - - C6 - - - B5 - - - A5 - - - G5 - - - E5 - - - G5 - - - " ..
              "F5 - - - A5 - - - G5 - E5 - C5 - - - F5 - - - A5 - C6 - B5 - - - D5 - - - " ..
              "E5 - G5 - C6 - - - D6 - B5 - G5 - - - A5 - C6 - E6 - - - D6 - B5 - G5 - E5 - " ..
              "F5 - A5 - C6 - - - B5 - G5 - D5 - - - C6 - - - - - - - - - - - . . . . . . ",
        bat = "k...s...k.k.s...", arp = true},
}
S.CANCIONES = CANCIONES

local function acordeNotas(a)
    local raiz, menor = a:match("^(%a[#b]?)(m?)")
    local base = {C = 0, D = 2, E = 4, F = 5, G = 7, A = 9, B = 11}
    local s = base[raiz:sub(1, 1)]
    if raiz:sub(2, 2) == "#" then s = s + 1 elseif raiz:sub(2, 2) == "b" then s = s - 1 end
    local midi = 48 + s
    local tercera = (menor == "m") and 3 or 4
    local function f(m) return 440 * 2 ^ ((m - 69) / 12) end
    return {f(midi - 12), f(midi), f(midi + tercera), f(midi + 7)}
end

function S.generar(nombre)
    local c = CANCIONES[nombre]
    if not c then return nil end
    local paso = 60 / c.bpm / 2
    local tokens = {}
    for tk in c.mel:gmatch("%S+") do tokens[#tokens + 1] = tk end
    local acordes = {}
    for a in c.acordes:gmatch("%S+") do acordes[#acordes + 1] = a end
    local nPasos = #tokens
    local spp = floor(paso * RATE)
    local N = spp * nPasos
    local buf = {}
    for i = 1, N do buf[i] = 0 end
    -- melodia
    local i = 1
    while i <= nPasos do
        local tk = tokens[i]
        local f = frec(tk)
        local largo = 1
        while i + largo <= nPasos and tokens[i + largo] == "-" do largo = largo + 1 end
        if f then
            local n = spp * largo
            local ini = (i - 1) * spp
            local fase = 0
            for k = 0, n - 1 do
                local t = k / RATE
                local vib = 1 + 0.004 * sin(t * 30) * math.min(1, t * 4)
                fase = fase + f * vib / RATE
                local env = math.min(1, k / 60) * (0.75 + 0.25 * math.max(0, 1 - t * 6))
                if k > n - 300 then env = env * (n - k) / 300 end
                local idx = ini + k + 1
                buf[idx] = buf[idx] + onda(c.onda, fase) * env * 0.16
            end
        end
        i = i + largo
    end
    -- bajo y arpegio por compas (8 pasos)
    local compases = math.ceil(nPasos / 8)
    for b = 0, compases - 1 do
        local ac = acordeNotas(acordes[(b % #acordes) + 1])
        for s = 0, 7 do
            local p = b * 8 + s
            if p >= nPasos then break end
            local ini = p * spp
            local fb = (s % 4 == 2) and ac[1] * 1.5 or ac[1]
            local fase = 0
            local fa = ac[2 + (s % 3)] * 2
            local fase2 = 0
            for k = 0, spp - 1 do
                fase = fase + fb / RATE
                local env = (1 - k / spp) ^ 0.5
                local idx = ini + k + 1
                buf[idx] = buf[idx] + onda("tri", fase) * env * 0.2
                if c.arp then
                    fase2 = fase2 + fa / RATE
                    buf[idx] = buf[idx] + onda("cuad12", fase2) * (1 - k / spp) * 0.045
                end
            end
        end
    end
    -- bateria (patron de 16 pasos)
    local bat = c.bat
    for p = 0, nPasos - 1 do
        local ch = bat:sub((p % #bat) + 1, (p % #bat) + 1)
        local ini = p * spp
        if ch == "k" then
            local fase = 0
            for k = 0, math.min(spp, 2600) - 1 do
                local t = k / RATE
                fase = fase + (150 - 100 * math.min(1, t * 20)) / RATE
                local idx = ini + k + 1
                buf[idx] = buf[idx] + sin(fase * 2 * pi) * (1 - k / 2600) * 0.3
            end
        elseif ch == "s" then
            for k = 0, math.min(spp, 2400) - 1 do
                local idx = ini + k + 1
                buf[idx] = buf[idx] + ruido() * (1 - k / 2400) ^ 2 * 0.13
            end
        elseif ch == "h" then
            for k = 0, math.min(spp, 500) - 1 do
                local idx = ini + k + 1
                buf[idx] = buf[idx] + ruido() * (1 - k / 500) * 0.05
            end
        end
    end
    local sd = love.sound.newSoundData(N, RATE, 16, 1)
    for k = 1, N do
        local v = buf[k]
        if v > 0.98 then v = 0.98 elseif v < -0.98 then v = -0.98 end
        sd:setSample(k - 1, v)
    end
    local src = love.audio.newSource(sd, "static")
    src:setLooping(true)
    return src
end

function S.musica(nombre)
    if S.actual == nombre then
        local m = S.mus[nombre]
        if m and S.musicaOn and not m:isPlaying() then m:play() end
        return
    end
    if S.actual and S.mus[S.actual] then S.mus[S.actual]:stop() end
    S.actual = nombre
    if not nombre then return end
    if not S.mus[nombre] then S.mus[nombre] = S.generar(nombre) end
    local m = S.mus[nombre]
    if m then
        m:setVolume(0.55)
        if S.musicaOn then m:play() end
    end
end

function S.ponerMusica(on)
    S.musicaOn = on
    local m = S.actual and S.mus[S.actual]
    if m then if on then m:play() else m:pause() end end
end

return S
