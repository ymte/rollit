using GLMakie

GLMakie.activate!()

# ==================================================
# ROLLIT - OFFICIELE SPELREGELS
# Julia + GLMakie
# ==================================================

const N = 6

# Spelersvolgorde volgens de handleiding
const NAMEN = ["Rood", "Groen", "Geel", "Blauw"]

const KLEUREN = [
    :tomato,
    :limegreen,
    :gold,
    :dodgerblue
]

# ==================================================
# SPELGEGEVENS
# ==================================================

bord = zeros(Int, N, N)

aantal_spelers = Ref(2)
beurt = Ref(1)
afgelopen = Ref(false)
geschiedenis = NamedTuple[]

# ==================================================
# SPELREGELS: BALLEN VERO VEREN
# ==================================================

function te_draaien(r, c, speler)

    bord[r,c] == 0 || return Tuple{Int,Int}[]

    resultaat = Tuple{Int,Int}[]

    richtingen = [
        (-1,-1), (-1,0), (-1,1),
        ( 0,-1),          ( 0,1),
        ( 1,-1), ( 1,0), ( 1,1)
    ]

    for (dr,dc) in richtingen

        rr = r + dr
        cc = c + dc

        tijdelijk = Tuple{Int,Int}[]

        # Zoek ballen van andere kleuren
        while 1 <= rr <= N &&
              1 <= cc <= N &&
              bord[rr,cc] != 0 &&
              bord[rr,cc] != speler

            push!(tijdelijk, (rr,cc))

            rr += dr
            cc += dc
        end

        # De reeks moet eindigen bij eigen kleur
        if !isempty(tijdelijk) &&
           1 <= rr <= N &&
           1 <= cc <= N &&
           bord[rr,cc] == speler

            append!(resultaat, tijdelijk)
        end
    end

    return resultaat
end

# ==================================================
# CONTROLEREN OF EEN VAKJE AANSLUIT OP EEN BAL
# ==================================================

function heeft_buur(r,c)

    for dr in -1:1, dc in -1:1

        dr == 0 && dc == 0 && continue

        rr = r + dr
        cc = c + dc

        if 1 <= rr <= N && 1 <= cc <= N

            if bord[rr,cc] != 0
                return true
            end
        end
    end

    return false
end

# ==================================================
# ALLE GELDIGE ZETTEN BEPALEN
# ==================================================

function geldige_zetten(speler)

    zetten = Tuple{Int,Int,Vector{Tuple{Int,Int}}}[]

    for r in 1:N, c in 1:N

        if bord[r,c] == 0 && heeft_buur(r,c)

            omdraaien = te_draaien(r,c,speler)

            push!(zetten, (r,c,omdraaien))
        end
    end

    # Veroveren is verplicht als dat mogelijk is
    veroveringen = filter(
        zet -> !isempty(zet[3]),
        zetten
    )

    return isempty(veroveringen) ? zetten : veroveringen
end

# ==================================================
# SCORE
# ==================================================

score(speler) = count(==(speler), bord)

# ==================================================
# LAATSTE ZET ONGEDAAN MAKEN
# ==================================================

function ontspeel!()

    if isempty(geschiedenis)
        statustekst[] = "Er zijn geen zetten om terug te draaien."
        return
    end

    # Haal de vorige toestand uit de geschiedenis
    vorige = pop!(geschiedenis)

    # Herstel het bord
    copyto!(bord, vorige.bord)

    # Herstel de spelstatus
    beurt[] = vorige.beurt
    afgelopen[] = vorige.afgelopen

    # Werk het scherm bij
    ververs!()

    statustekst[] = "Laatste zet ongedaan gemaakt."

end


# ==================================================
# GRAFISCHE INTERFACE
# ==================================================

fig = Figure(
    size = (1150,850),
    backgroundcolor = :white
)

ax = Axis(
    fig[1,1],
    aspect = DataAspect(),
    width = 650,
    height = 650,
    backgroundcolor = :darkseagreen,
    title = "ROLLIT",
    titlesize = 28
)

hidedecorations!(ax)
hidespines!(ax)
deregister_interaction!(ax, :rectanglezoom)

xlims!(ax, 0.5, 6.5)
ylims!(ax, 0.5, 6.5)

# ==================================================
# SPEELBORD TEKENEN
# ==================================================

# Rasterlijnen

for k in 0.5:1.0:6.5

    lines!(
        ax,
        [k,k], [0.5,6.5],
        color = :black,
        linewidth = 2
    )

    lines!(
        ax,
        [0.5,6.5], [k,k],
        color = :black,
        linewidth = 2
    )
end

# Alle 36 posities

xs = [c for r in 1:N for c in 1:N]
ys = [7-r for r in 1:N for c in 1:N]

# Lege posities worden als donkere gaten getoond

scatter!(
    ax,
    xs, ys,
    color = :gray35,
    markersize = 55,
    strokecolor = :black,
    strokewidth = 1.5
)

# De geplaatste ballen

bal_x = Observable(Float64[])
bal_y = Observable(Float64[])
bal_kleur = Observable(Symbol[])

scatter!(
    ax,
    bal_x,
    bal_y,
    color = bal_kleur,
    markersize = 82,
    strokecolor = :black,
    strokewidth = 2
)

# ==================================================
# BEDIENINGSPANEEL
# ==================================================

menu = Menu(
    fig,
    options = [
        "2 spelers",
        "3 spelers",
        "4 spelers"
    ],
    default = "2 spelers",
    width = 220
)

scoretekst = Observable("")
statustekst = Observable("Welkom bij Rollit!")

nieuw_knop = Button(
    fig,
    label = "Nieuw spel",
    width = 220
)

ai_knop = Button(
    fig,
    label = "Laat AI een zet doen",
    width = 220
)

fig[1,2] = vgrid!(
    Label(fig, "INSTELLINGEN", fontsize=22),
    Label(fig, "Aantal spelers:", fontsize=17),
    menu,
    Label(fig, "SCORE", fontsize=22),
    Label(fig, scoretekst, fontsize=18),
    nieuw_knop,
    ai_knop,
    gap = 20,
    tellheight = false,
    width = 270
)

fig[2,1:2] = Label(
    fig,
    statustekst,
    fontsize = 20
)

# ==================================================
# SCHERM VERNIEUWEN
# ==================================================

function ververs!()

    xs = Float64[]
    ys = Float64[]
    kleuren = Symbol[]

    for r in 1:N, c in 1:N

        p = bord[r,c]

        if p != 0

            push!(xs,c)
            push!(ys,7-r)
            push!(kleuren,KLEUREN[p])

        end
    end

    bal_x[] = xs
    bal_y[] = ys
    bal_kleur[] = kleuren

    # Scorebord

    regels = String[]

    for p in 1:aantal_spelers[]

        push!(
            regels,
            "$(NAMEN[p]): $(score(p)) ballen"
        )
    end

    scoretekst[] = join(regels,"\n\n")

    # Status

    if afgelopen[]

        hoogste = maximum(
            score(p) for p in 1:aantal_spelers[]
        )

        winnaars = [
            NAMEN[p]
            for p in 1:aantal_spelers[]
            if score(p) == hoogste
        ]

        statustekst[] =
            "SPEL AFGELOPEN! Winnaar: " *
            join(winnaars," en ")

    else

        statustekst[] =
            "Aan de beurt: $(NAMEN[beurt[]])"
    end
end

# ==================================================
# NIEUW SPEL
# ==================================================

function nieuw_spel!()

    fill!(bord,0)
	empty!(geschiedenis)

    # Officiele beginopstelling uit figuur 1
    # van de handleiding.

    bord[3,3] = 1  # Rood
    bord[3,4] = 3  # Geel
    bord[4,3] = 4  # Blauw
    bord[4,4] = 2  # Groen

    # Bij twee spelers:
    # rood en groen spelen.
    #
    # Bij drie spelers:
    # rood, groen en geel spelen.
    #
    # Bij vier spelers:
    # alle kleuren spelen.
    #
    # De beginopstelling blijft hetzelfde.

    beurt[] = 1
    afgelopen[] = false

    ververs!()
end

# ==================================================
# ZET UITVOEREN
# ==================================================

function speel(r,c)

    afgelopen[] && return false

    speler = beurt[]

    zetten = geldige_zetten(speler)

    gekozen = findfirst(
        zet -> zet[1] == r && zet[2] == c,
        zetten
    )

    if gekozen === nothing

        statustekst[] =
            "Ongeldige zet! Kies een toegestaan vakje."

        return false
    end


	# Bewaar de huidige toestand VOORDAT we iets veranderen

	push!(
		geschiedenis,
		(
			bord = copy(bord),
			beurt = beurt[],
			afgelopen = afgelopen[]
		)
	)

	# Bal plaatsen
	bord[r,c] = speler

    # Alle veroverde ballen omdraaien
    omdraaien = zetten[gekozen][3]

    for (rr,cc) in omdraaien
        bord[rr,cc] = speler
    end

    # Volgende speler

    beurt[] = mod1(
        speler + 1,
        aantal_spelers[]
    )

    # Einde bij een vol bord
    if all(!=(0),bord)
        afgelopen[] = true
    end

	return true
end

# ==================================================
# MUISEVENT
# ==================================================

on(events(fig).mousebutton) do event

    if event.button == Mouse.left &&
       event.action == Mouse.press

        positie = mouseposition(ax)

        c = round(Int,positie[1])
        r = 7 - round(Int,positie[2])

        if 1 <= r <= N && 1 <= c <= N
            speel(r,c)
			ververs!()
        end
    end

    return
end

# ==================================================
# MENU: 2, 3 OF 4 SPELERS
# ==================================================

on(menu.selection) do keuze

    if keuze !== nothing

        aantal_spelers[] =
            parse(Int,first(split(keuze)))

        nieuw_spel!()
    end
end

# ==================================================
# KNOP NIEUW SPEL
# ==================================================

on(nieuw_knop.clicks) do n

    nieuw_spel!()
end

# ==================================================
# KNOP AI
# ==================================================

on(ai_knop.clicks) do n
    speler = beurt[]
    statustekst[] = "denken voor speler $speler..."

	# rij, kolom
	# bord(y,x) = 1 tot 4
	for y=1:6, x=1:6
		if bord[y,x] == 0
			if speel(y,x)
				statustekst[] = "zet gespeeld."
				ontspeel!()
				statustekst[] = "oh nee toch niet."
				ververs!()
				return
			end
		end
	end

	statustekst[] = "niets gedaan."

end

# ==================================================
# START
# ==================================================

nieuw_spel!()

display(fig)

wait(display(fig))
