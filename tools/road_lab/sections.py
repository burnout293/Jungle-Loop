# The sections, a sign per beat (see draw.py).

# ---- level 1 (beats of 0.9 s): the way up always offered, one thing at a time
sec("la fourche",       1, 9, "H.H.H.",  "<H=H>")
sec("le balcon",        1, 9, "HHH.HH",  "<==H=>")
sec("le tremplin",      1, 9, "H.H.HH",  "<H>   ", " <=H=>")
sec("rase-cheveux",     1, 9, "HrHrHr",  "<H=r>", frm=150)
sec("la marche haute",  1, 9, "H.HrHrH", "<H=H=r>", "   <H=>", frm=150)
sec("les deux rives",   1, 9, "HrH.HrH", "<=>H<H>", frm=150)

# ---- level 2 (beats of 0.8 s): three ways, spiders that forbid the jump, walkways cut
sec("la tresse",        2, 8, "HrHHHrH", "<H|r|H>", frm=160)
sec("le chas",          2, 8, "HHHHHrH", "<r=r|H>", frm=160)
sec("deux étages",      2, 8, "HrHrHrHr", "<H=H|H>", " <H=H|>", frm=160)
sec("la pince",         2, 8, "HrHHrH",  "<H=r=>", frm=200)
sec("les pierres de gué", 2, 8, "HrHrHrHr.", "<H=><==H>", " <==> <=>", frm=150)
sec("le saut de l'ange", 2, 8, "HrHrHrHr", "<H=H H>", " <H|=> ", frm=250)

# ---- level 3 (beats of 0.7 s): the beat quickens, two things to read at once
sec("la volière",       3, 7, "HrHrHrHrH", "<H=r|H=r>", frm=350)
sec("le grand huit",    3, 8, "HrHrHrHrH", "<H|H=H|H>", " <H|H=H>", frm=400)
sec("l'étau",           3, 8, "HrHHHrHrH", "<H|r|H|H>", frm=450)
sec("les trois vies",   3, 8, "HrHHHrHrH", "<H=r|H=H>", " <H|H|H>", frm=550)

# ---- 19/12, the second loop: the bouncing mushroom (M), brambles that close the ground (w), flyers along a floor (D)
sec("le champignon",    1, 9, "H.M.H.H", "", "  {=H=>")
sec("les rebonds",      1, 9, "M.H.M.H.H", "    ", "{=H=>{=H>"[:9], frm=180)
sec("les ronces",       2, 8, "H.Hwww..H", "<==H=H>", frm=220)
sec("le pont troué",    2, 8, "H.wwwww..H", "<=|=H|=>", frm=300)
sec("les flèches",      2, 8, "H.HDH.HDH", "<D=H=D=>", frm=260)
sec("par en haut",      2, 8, "H.M.wwww..H", "<==H=|==>", "  {=H==>", frm=280)
sec("l'embuscade",      3, 8, "H.HDHrH.H", "<H|=|H=D>", frm=480)
sec("la fosse",         3, 7, "H..wwwwwww...H", "<==H=|=H=|=>", frm=520)
sec("tout là-haut",     3, 7, "H.M.wwwwww..H", "<==H=|=H==>", "  {=H=|=H=>", frm=560)
