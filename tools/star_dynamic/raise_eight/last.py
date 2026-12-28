"""The last star sets below 8 (28 December 2026), each short for a reason found by playing its lost battles again.

steady: they lost a whole road to one foe. The Long Night Frostbites every unit each Round Start, so a set that wins by
striking stood there until its Nexus was gone, however strong its units were. A unit with Titanic can't be Frostbitten.

guard: they lost to a rush in Rounds 1 to 4 (the Crown's last boss is one), before healing counts for anything."""
from star_dynamic.raise_core import at, body, champion, freeze, hit, it_gives, on, spare


def steady(says):
    return on("ally_summoned", says, it_gives("titanic"))


champion("beyond:daigo", s3=steady("the beat keeps it warm"))
champion("beyond:chiyo", s6=steady("it bows to no frost"))
champion("beyond:kaz", s3=steady("the heater is on"))
spare("base:rhoswen", 3, s1=steady("the dead don't feel the cold"))
spare("beyond:daigo", 3, s5=steady("drummers stand close together"))
spare("beyond:chiyo", 2, s3=steady("old roots hold through winter"))
spare("beyond:odessa", 2, s3=steady("nothing here is slow in the cold"))
spare("beyond:takumi", 2, s1=steady("somebody packed antifreeze"))
spare("beyond:tokiko", 2, s4=steady("it has already been winter"))
spare("beyond:tokiko", 3, s1=steady("last time it brought a coat"))
spare("expansion1:hilde", 2, s1=steady("the boilers are lit"))

champion("base:specimen_v", s2=at("A tank swings open", body("vat_automaton"), freeze))
champion("beyond:tavi", s2=at("A sister lands in front of her", body("shieldscale_drake"), freeze))
champion("beyond:kethra", s1=at("Something large sits down in the way", body("sleeping_hill"), freeze))
spare("forgotten:juleth", 3, s2=at("Not on a clean floor", hit(3), freeze))
