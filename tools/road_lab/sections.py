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
sec("les pierres de gué", 2, 8, "HrHrHrHr", "<H> <H>", " <=> <=>", frm=150)
sec("le saut de l'ange", 2, 8, "HrHrHrHr", "<H=H H>", " <H|=> ", frm=250)

# ---- level 3 (beats of 0.7 s): the beat quickens, two things to read at once
sec("la volière",       3, 7, "HrHrHrHrH", "<H=r|H=r>", frm=350)
sec("le grand huit",    3, 7, "HrHrHrHrH", "<H|H=H|H>", " <H|H=H>", frm=400)
sec("l'étau",           3, 7, "HrHHHrHrH", "<H|r|H|H>", frm=450)
sec("les trois vies",   3, 7, "HrHHHrHrH", "<H=r|H=H>", " <H|H|H>", frm=550)
