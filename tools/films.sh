#!/bin/bash
# films.sh: every hero, mixed play, one sheet each (runs one after another)
for h in ${H:-nihan yaren tomris sera leyl mirsa boran}; do TL=150 /home/user/pipeline2/film.sh ${P:-c}_$h party=$h ${M:-mode=all en=1} every=${E:-.24} cols=4 rows=3 side=${S:-.3} R=800x450 F=25; done
