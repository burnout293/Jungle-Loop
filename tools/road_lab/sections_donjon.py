# The dungeon's sections, a sign per beat (see draw.py). Under a vault there is no first floor: the ground, the ball's
# rail, and the vault's top. Under it, something at nearly every beat: a tap, a wall, up, down.
#   Under a vault begun at beat 2, nothing before beat 4 (who runs off the gangway lands in between); a section
#   ends with its vault (who runs, or leaps, off its top lands before the next one). A vault is never cut.

# ---- level 1 (beats of 0.9 s): each new thing alone, the way over always offered
sec("la première herse", 1, 9, "H.H..A..HA..H", "<=>",  vault="  <=H=r=H=H==>",  rail=".......V...V.")
sec("les murs fissurés", 1, 9, "H.H..W.HWs.W", "<=>",  vault="  <=H=r=H=H=>", rail="..........v.")
sec("les deux paliers", 1, 9, "H.sr..H.sr.H",      "<==H> <==H>")
sec("le champignon pâle", 1, 9, "H.M..HrHr",  "   <==H=>",      "  {=H>")
sec("la galerie basse", 1, 9, "HrsrHrs..H",     "<H=s=H=>")
sec("sous la voûte",    1, 9, "H.H.HW.sH.s",   "<=>",  vault="  <=D=H=H=r=>", rail=".........V.")

# ---- level 2 (beats of 0.8 s): the rail and the ground in turn, three ways
sec("le slalom",        2, 8, "H.H.rA.A.sA.A", "<=>", vault="  <=H=D=HrH=H=>", rail="......V.V..V.")
sec("la brèche et la herse", 2, 8, "H.H.rW.HA.sW.H", "<=>", vault="  <=H=H=H=DrH=H=>", rail=".........V..V.")
sec("le plafond piqué", 2, 8, "H.H..Www...ww..H", "<=>", vault="  <=H=H=HrH=H=D=H=>", rail=".........v....v.")
sec("le bond",          2, 8, "H.M.rW.A.sW.s", "",   vault="  {=H=D=HrH=H=>", rail="........V..V.")
sec("les chaînes",      2, 8, "HrHrsrHr",    "<H=s|H=>", " <H=H|=>")
sec("la fosse de fer",  2, 8, "H.wwwwww.Hr", "<=|=H|=H==>")
sec("l'archer",         2, 8, "HrHDs.HDH",      "<D=H=D=>")
sec("les gradins",      2, 8, "HrHr.srHr",   "<H=s|=H=>", " <=H|=H>")
sec("le tremplin de pierre", 2, 8, "H.MrsrHr",  "   <=H=>",   "  {=H=D>")
sec("la passe d'armes", 2, 8, "HDrHrsDrH",   "<H=r|D=H>")
sec("les deux herses",  2, 8, "HrHr..rA.A.sA.H",  "<H=H>", vault="    <=H=r=H=H=H=>", rail="........V.V..V.")

sec("le tuyau",         2, 8, "H.T.H..rWH.WsA",   "<=H==>", vault="     <=H=r=H=H=>", rail="..........V...")
sec("la trappe",        2, 8, "HrHr..rWH.A...HrH",    "<H=>", vault="   <=H=H=t=>", rail=".........V.......")

# ---- level 3 (beats of 0.7 to 0.8 s): the beat quickens, everything at once
sec("l'horloge",        3, 7, "H.H.rA.A.A.AsW.H", "<=>", vault="  <=H=H=DHrH=r=H=>", rail="......V.V.V...V.")
sec("le pilon",         3, 7, "H.H.rW.AW.sA.WH", "<=>", vault="  <=H=D=HrH=HH=r=>", rail=".........V..V..")
sec("la herse et les pointes", 3, 7, "H.H...A..wwwA.sA", "<=>", vault="  <=HrH=D=H=HrH=H=H=>", rail=".......V.....v..")
sec("le grand escalier", 3, 7, "H.M.wwwwww...H.Hr", "<==H=|=H==|=H=>", "  {=H=|=H=H=D>")
sec("la volée de fer",  3, 7, "HrsrHrsrHr",  "<H=s=H|==>", " <==H|==H>")
sec("le cœur du donjon", 3, 7, "HrM..rA.AHW.A", "<H>", vault="  {=HrH=D=H=HH=>", rail=".......V...V.")

sec("le marteau",       3, 7, "H.H.rW.sA.A.WsW", "<=>", vault="  <=D=HrD=H=HrH=H=>", rail=".........V.V..")
sec("les enclumes",     3, 8, "HrsrH..rA.A.WHW.A", "<H=s=>", vault="     <=D=HH=r=H=H=>", rail=".........V..V..V")
sec("les trois ponts",  3, 8, "H.wwwwwwwwwww.H", "<=|==H=|==H=|=>", "  <=H=|=H==|=H=>")
sec("la double voûte",  3, 7, "H.H..WHA..H.H.rWHA.s", "<=>       <=>", vault="  <=HrH=>   <=H=D=H=H=>", rail="..................V.")

# ---- short ones, only where no other fits (before a Pano, a talk)
sec("raccord, la dalle",  1, 8, "H.H",    "<H>",  link=True)
sec("raccord, les pointes", 1, 8, "s.s..H",  "<H=>", link=True)
sec("raccord, le saut",   1, 8, "HrH",    "<=>",  link=True)
sec("raccord, la flèche", 1, 8, "H.D.H",  "<H=>", link=True)
sec("raccord, le trou",   2, 8, "H.wws",   "<=|=>", link=True)
sec("raccord, la cage",   2, 8, "HrHr",  "<H=s>", link=True)

# ---- in front of the big scenes (Panos), which stay free of any walkway: the ground alone, tight
sec("devant, le pas",      1, 8, "HrsrH", link=True)
sec("devant, les pièges",  1, 8, "H.sHr", link=True)
sec("devant, la flèche",   2, 8, "HDrsH", link=True)
sec("devant, les pointes", 2, 8, "srsHrs", link=True)
sec("devant, la rafale",   3, 7, "HDrDHrs", link=True)
sec("devant, le tambour",  3, 7, "sHrsHrH", link=True)
