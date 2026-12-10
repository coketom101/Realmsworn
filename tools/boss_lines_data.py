"""Written lines for bosses (2026-12-08, Thomas: "written once should be fine"): no audio, shown in a speech bubble.

BOSSES holds the base game's bosses by stop name: intro (when the battle opens), phase (at half health), defeat (the
boss loses) and win (the boss wins). Each value is a list; the game picks one by a hash of the run, so a list of one
is fine. SETS holds pools for a region or Worlds Beyond set, used for bosses with no lines of their own; "{name}" is
replaced by the boss's name. DEFAULT is the last fallback. All text is original, in the game's own world; never
quote or echo another game, film or book.
"""

BOSSES = {
    # The Ashen Road
    "The Ember Sentinel": {
        "intro": ["The road is closed. It has been closed since the fire.", "Turn back, or burn where you stand."],
        "phase": ["You scorch me? I was born in the scorching."],
        "defeat": ["Go on, then... the road remembers who walked it."],
        "win": ["Ash to ash. Next traveller."]},
    "The Iron Warden": {
        "intro": ["Every wisp on this road answers to me. Every one.", "You have no warrant to pass."],
        "phase": ["More wisps! Light the whole road if you must!"],
        "defeat": ["The gate... is yours. Mind the keys."],
        "win": ["Another name for the warden's ledger."]},
    "The Cinder Pretender": {
        "intro": ["Kneel. This crown is only a little warm.", "A king needs subjects. You will do."],
        "phase": ["The crown slips? Then I'll hold it with both hands!"],
        "defeat": ["It was never a real crown, was it..."],
        "win": ["Long live me."]},
    "The Cinder Pretender, Crowned": {
        "intro": ["I found a real crown. Bow properly this time.", "The cinders listen to me now."],
        "phase": ["A true king does not bleed. Watch me not bleed!"],
        "defeat": ["Heavy... it was always so heavy..."],
        "win": ["Your bones will make a fine footstool."]},
    # Frostmere Crossing
    "The Frost Herald": {
        "intro": ["The Matron asks one question of every traveller. I am that question.", "State your name before the ice takes it."],
        "phase": ["Colder, then. The Matron likes them cold."],
        "defeat": ["Pass. She will not be as gentle as I was."],
        "win": ["The lake keeps you now."]},
    "The Rime Matron": {
        "intro": ["My thralls never tire, child. Do you?", "Come in from the snow. Stay forever."],
        "phase": ["Enough. Let the whole lake hold you still."],
        "defeat": ["The thaw... I had forgotten how it feels."],
        "win": ["Another statue for my hall."]},
    "The Pale Sovereign": {
        "intro": ["Two guards fell to find me. You will not be the third thing to fall?", "My throne is ice. So is my patience."],
        "phase": ["You crack the ice. The ice remembers."],
        "defeat": ["Winter ends... even mine."],
        "win": ["Rest. The cold is kind to the still."]},
    # Gearhaven Undercity
    "The Gatekeeper": {
        "intro": ["Toll's due. Every round, in blood or brass.", "No pass, no passage."],
        "phase": ["Raising the toll. Pay up."],
        "defeat": ["Gate's open. Don't tell the Foreman."],
        "win": ["Paid in full."]},
    "The Valve Master": {
        "intro": ["One turn of this wheel and the whole undercity screams.", "Feel that? That's pressure."],
        "phase": ["Opening every valve. Hold your breath."],
        "defeat": ["Hiss... out goes the steam."],
        "win": ["Pressure always wins."]},
    "The Brass Foreman": {
        "intro": ["Shift's started. You're on the line now.", "My machines don't stop for lunch. Or for you."],
        "phase": ["Repair crew! Double time!"],
        "defeat": ["Clock out, lads. We're done."],
        "win": ["Scrap that one and bring the next."]},
    "The Clockless Saint": {
        "intro": ["I stopped every clock below. Mine still ticks.", "You are late. Everyone down here is late."],
        "phase": ["Tick... tick... you will not wind me down."],
        "defeat": ["So that is what an ending sounds like."],
        "win": ["Your clock stops here."]},
    # The Rift Below
    "The Seer Below": {
        "intro": ["I saw you coming three rounds ago.", "Your next card is a mistake."],
        "phase": ["This was not in the vision..."],
        "defeat": ["I never saw my own ending. Strange."],
        "win": ["As foretold."]},
    "The Rift Herald": {
        "intro": ["The King speaks through me. He says: kneel.", "Listen to the dark. It is listening to you."],
        "phase": ["The King is not pleased. Neither am I."],
        "defeat": ["My voice... goes quiet..."],
        "win": ["The King will hear of this."]},
    "The Hollow King": {
        "intro": ["My dead stand up again. Yours will join them.", "Welcome to my court. No one leaves it."],
        "phase": ["Let the rot take your army too."],
        "defeat": ["Even a hollow crown can fall."],
        "win": ["Rise, new servant."]},
    "The Crown Beneath": {
        "intro": ["Under the throne there is always another throne.", "You carried a curse all this way. How thoughtful."],
        "phase": ["Deeper. Always deeper."],
        "defeat": ["Then let the rift close over me."],
        "win": ["The throne beneath has room for one more."]},
    # Crown of Ash
    "The Duelist of Ash": {
        "intro": ["One blade, one banner, one of us walks away.", "Salute, then draw."],
        "phase": ["A worthy cut. Now mine."],
        "defeat": ["Well fought. Take the banner."],
        "win": ["You held your blade too low."]},
    "The Feast Lord": {
        "intro": ["Pull up a chair. You are on the menu.", "My army feeds me. I feed on my army."],
        "phase": ["Second course! Bring everything!"],
        "defeat": ["Too... full..."],
        "win": ["Delicious."]},
    "The Castellan": {
        "intro": ["The inner wall has never fallen. Not once.", "Keys, gates, walls. All mine."],
        "phase": ["Bar the doors! Every door!"],
        "defeat": ["The wall... has a first time after all."],
        "win": ["The wall stands."]},
    "The Ash Tyrant": {
        "intro": ["Everything I make is bigger than you.", "Kneel in the ash with the rest."],
        "phase": ["A Colossus to crush a gnat. Fitting."],
        "defeat": ["The keep... will burn without me..."],
        "win": ["Sweep them into the ash pile."]},
    "The Last Ember": {
        "intro": ["The keep burned down. I did not.", "One spark is all a fire needs."],
        "phase": ["Blow on me and I only grow."],
        "defeat": ["Finally... dark."],
        "win": ["Still burning."]},
    "The Last Ember, Rekindled": {
        "intro": ["You put me out once. Try again.", "I came back hotter."],
        "phase": ["Feed me! Feed the flame!"],
        "defeat": ["Twice... no one has done that twice."],
        "win": ["Rekindled, and you are the kindling."]},
    "The Ember Marshal": {
        "intro": ["For the Tyrant! Shields up!", "My loyalty burns hotter than your courage."],
        "phase": ["Hold the line! Hold it!"],
        "defeat": ["Forgive me, my lord..."],
        "win": ["Report to the Tyrant: another one fell."]},
    # Nightmare: The Ashen Road
    "The Smoke Matron": {
        "intro": ["My cart burns, the hills burn, and soon so will you.", "Breathe deep. That is my smoke."],
        "phase": ["The hills burn back! Let them!"],
        "defeat": ["The smoke clears... how bright it is."],
        "win": ["Lost in the smoke, like the rest."]},
    "The Grey Reeve": {
        "intro": ["You owe the road. I collect.", "Every debt is paid on my road. Every one."],
        "phase": ["Interest is due."],
        "defeat": ["Debt... forgiven..."],
        "win": ["Account settled."]},
    # Thornwild Ramble
    "The Hedge Witch": {
        "intro": ["A pinch of thistle, a drop of you...", "My cauldron is hungry, dear."],
        "phase": ["Stronger brew! Stir faster!"],
        "defeat": ["Oh, bother. Off you go, then."],
        "win": ["Into the pot with you."]},
    "The Bramble Warden": {
        "intro": ["Mind the shrews. Mind the thorns. Mind me.", "This glade is under my care."],
        "phase": ["Shrews, to me! Protect the glade!"],
        "defeat": ["Be gentle with the hedges on your way out."],
        "win": ["Rest in the brambles, traveller."]},
    "The Thorn Regent": {
        "intro": ["Two travellers. The old hedge opens for pairs.", "My crown is thorns. My court is roots."],
        "phase": ["The hedge closes. Both of you, stay."],
        "defeat": ["Grow well, then... both of you."],
        "win": ["Feed the roots."]},
    # Saltspire Shallows
    "The Harbourmaster": {
        "intro": ["Papers. Stamp. Signature. Then we'll talk.", "Nobody leaves my harbour unsigned."],
        "phase": ["Fine. A fine, then! A big one!"],
        "defeat": ["Signed, sealed... sunk."],
        "win": ["Impounded."]},
    "The Drowned Bell": {
        "intro": ["Hear that? The bell rings for you.", "My sailors rise when the tide turns."],
        "phase": ["The tide is coming in. Something comes with it."],
        "defeat": ["The bell... falls silent..."],
        "win": ["Ring it again. Another soul for the deep."]},
    "The Storm Lantern": {
        "intro": ["The lighthouse burns, and lightning answers it.", "Every flash is meant for you."],
        "phase": ["Feel the storm break!"],
        "defeat": ["The lamp... goes out."],
        "win": ["Struck down. The light guides no one tonight."]},
    # Hollowfen Vigil
    "The Lantern Widow": {
        "intro": ["I sing for the living and the dead. Which are you?", "Follow my lantern, little traveller."],
        "phase": ["The song grows louder now."],
        "defeat": ["Sing for me, then... when I am gone."],
        "win": ["Hush now. Hush."]},
    "The Lantern Widow, Drowned": {
        "intro": ["I walk deeper in the marsh now. Come deeper.", "My lantern is full of water. Still it burns."],
        "phase": ["The marsh rises to meet you."],
        "defeat": ["The water... lets me go."],
        "win": ["Stay with me, under the reeds."]},
    "The Peat Cutter": {
        "intro": ["I cut the bog. And what lies in it.", "Spade's sharp. Bog's deep."],
        "phase": ["Deeper cut, then."],
        "defeat": ["Leave me where I lie."],
        "win": ["One more for the peat."]},
    "The Moor Shepherd": {
        "intro": ["My hounds have your scent. They never lose it.", "Every flock needs a shepherd. Every nightmare too."],
        "phase": ["Let them howl! Let every dream turn to fear!"],
        "defeat": ["Go home, hounds. Go home."],
        "win": ["The herd grows by one."]},
    "The Mist Bride": {
        "intro": ["I have waited at this altar so long. Is it you?", "The fog is my veil."],
        "phase": ["Do not leave me at the altar again!"],
        "defeat": ["Not you, then... not you either."],
        "win": ["Till the mist do us part."]},
    # Starweald Observatory
    "The Glass Adept": {
        "intro": ["Glass protects. Glass reflects. Glass cuts.", "Look closely. You may see yourself lose."],
        "phase": ["You crack the glass? I have more glass."],
        "defeat": ["Shattered. How very clear."],
        "win": ["A flawless pane."]},
    "The Lens Keeper": {
        "intro": ["I bend the light. You will not see me coming.", "Close one eye. It hurts less."],
        "phase": ["Focus... focus... burn."],
        "defeat": ["Out of focus..."],
        "win": ["Blind, like the others."]},
    "The Star Reader": {
        "intro": ["Your stars are badly placed tonight.", "I have read this battle in the sky. It ends well. For me."],
        "phase": ["A new star rises. Not yours."],
        "defeat": ["The sky was wrong. That has never happened."],
        "win": ["Written in the stars."]},
    "The Glass Choir": {
        "intro": ["We sing only to the gifted. Sing with us.", "Every mirror holds a voice."],
        "phase": ["Higher! Until the glass breaks!"],
        "defeat": ["The song... cracks..."],
        "win": ["Your echo joins the choir."]},
    # The Iron March
    "The Legion Prefect": {
        "intro": ["Legion! Form ranks. We march over them.", "Discipline beats talent. Watch."],
        "phase": ["Tighten the line! No gaps!"],
        "defeat": ["Fall back... fall back..."],
        "win": ["March on."]},
    "The Oath Marshal": {
        "intro": ["I swore an oath to grind you down. I keep my oaths.", "Every round, a little less of you."],
        "phase": ["My oath holds. Does yours?"],
        "defeat": ["Released... from my oath."],
        "win": ["Oath fulfilled."]},
    "The War Engineer": {
        "intro": ["My siege lines are drawn. You are inside them.", "Trebuchets loaded. Smile."],
        "phase": ["Reinforce the earthworks!"],
        "defeat": ["The lines... break."],
        "win": ["The siege holds."]},
    "The Iron Chancellor": {
        "intro": ["The Dominion does not lose. It only reorganises.", "Recruits! Here is your first lesson."],
        "phase": ["Every soldier, charge! Now!"],
        "defeat": ["The Dominion... will remember your name."],
        "win": ["Add them to the roll of the fallen."]},
    "The Unbroken Column": {
        "intro": ["Six victories. And now the column turns.", "We marched behind you. Now we march through you."],
        "phase": ["The column never breaks!"],
        "defeat": ["Broken... at last."],
        "win": ["Forward, column."]},
    # The Deep Forge
    "The Kiln Scholar": {
        "intro": ["I study what burns. Let us study you.", "Note the temperature. Rising."],
        "phase": ["Fascinating. More heat."],
        "defeat": ["My notes... unfinished..."],
        "win": ["Thesis proven."]},
    "The Crucible Keeper": {
        "intro": ["Nothing enters the crucible and leaves the same.", "Step in. Be reforged."],
        "phase": ["Melt it all down!"],
        "defeat": ["Let it cool."],
        "win": ["Smelted."]},
    "The Iron Bride": {
        "intro": ["I am wed to the forge. You are not invited.", "Forged at the altar of the anvil."],
        "phase": ["Till rust do us part!"],
        "defeat": ["The vows... break."],
        "win": ["The forge keeps what it loves."]},
    "The Forge Sovereign": {
        "intro": ["Every blade here bows to me.", "Welcome to my furnace."],
        "phase": ["Open the furnace! Let the Colossus walk!"],
        "defeat": ["The fires... go out..."],
        "win": ["Quench them."]},
    "The Unquenched Flame": {
        "intro": ["I have never gone out. I never will.", "My fallen rise in my light."],
        "phase": ["Burn brighter, all of you! Holy fire!"],
        "defeat": ["So even I can be quenched."],
        "win": ["Unquenched. Always."]},
    # The Blood Pits
    "The Pit Matron": {
        "intro": ["My fighters bleed to grow. Bleed with them.", "The pit loves a good wound."],
        "phase": ["Open your veins, children!"],
        "defeat": ["The pit... has a new favourite."],
        "win": ["Drag that one out."]},
    "The Ash Ferryman": {
        "intro": ["One coin per round. That's the fare.", "Everybody rides my ferry eventually."],
        "phase": ["Fare's gone up."],
        "defeat": ["Free passage, this once."],
        "win": ["All aboard."]},
    "The Beastmaster": {
        "intro": ["My beasts go first. I go last.", "Sit. Stay. Bite."],
        "phase": ["Off the leash! All of them!"],
        "defeat": ["Good beasts... go home."],
        "win": ["Feeding time."]},
    "The Crimson Champion": {
        "intro": ["The crowd wants blood. I always give them some.", "Every hit makes me stronger. Hit me."],
        "phase": ["Drink deep, pit! Drink it all!"],
        "defeat": ["The crowd... cheers for you now."],
        "win": ["Champion, still."]},
    "The Pit Mother": {
        "intro": ["The crowd calls my name only for the cursed. Hear them?", "Come, cursed one. Mother is here."],
        "phase": ["The crowd roars! Louder!"],
        "defeat": ["Hush, crowd... hush..."],
        "win": ["Mother keeps her children."]},
    # Nightmare: The Ninefold Gauntlet
    "The Pass Warden": {
        "intro": ["The high pass is the last thing you will see.", "None pass the pass."],
        "phase": ["The snow will bury us both!"],
        "defeat": ["The pass is open."],
        "win": ["Turned back, like all the rest."]},
    "The Loom Mother": {
        "intro": ["Every thread becomes a soldier. Watch my loom.", "I weave. You unravel."],
        "phase": ["Faster, loom! Faster!"],
        "defeat": ["The thread... is cut."],
        "win": ["Woven in."]},
    "The Herald's Echo": {
        "intro": ["I speak with the Herald's voice... voice... voice...", "Listen. The masks are talking."],
        "phase": ["The echo grows louder..."],
        "defeat": ["...fading..."],
        "win": ["...and again... and again..."]},
    "The Banner Knight": {
        "intro": ["Nine banners. I fight for every one.", "Each banner is a battle. This is yours."],
        "phase": ["Raise the next banner!"],
        "defeat": ["Lower the banners."],
        "win": ["Another banner for my lance."]},
    "The Masked Herald": {
        "intro": ["I wear a new face every few rounds. Which one will end you?", "Nine trials, and this is the last."],
        "phase": ["Answer my call, ancient one!"],
        "defeat": ["Every mask... slips."],
        "win": ["Your face will make a fine mask."]},
    "The Mask Beneath": {
        "intro": ["Under the last mask, there is always another face.", "You took his mask. Now take mine."],
        "phase": ["You see me now. Do you like it?"],
        "defeat": ["No more faces..."],
        "win": ["Wear my face. I insist."]},
}

# Pools by region or set for bosses without their own lines ({name} is the boss's name).
SETS = {
    "Crimson Reach": {
        "intro": ["{name} enters the pit to the crowd's roar.", "The Reach wants blood, and {name} delivers."],
        "phase": ["First blood was mine. The last will be too."], "defeat": ["The crowd turns its back on me..."], "win": ["Drag the body out."]},
    "Iron Dominion": {
        "intro": ["By the Dominion's order, you are to be stopped.", "Ranks, form. This one ends here."],
        "phase": ["Discipline! Hold!"], "defeat": ["Report my failure to the Chancellor."], "win": ["Order restored."]},
    "Frostmere": {
        "intro": ["The cold has a voice. It sounds like me.", "Breathe slowly. The air here bites."],
        "phase": ["Let the frost climb higher."], "defeat": ["Thawing..."], "win": ["Frozen where you stood."]},
    "Gearhaven": {
        "intro": ["Gears turning. Targets locked.", "Every machine down here works for {name}."],
        "phase": ["Overclock everything!"], "defeat": ["Winding... down..."], "win": ["Recycle that one."]},
    "Cinderholt": {
        "intro": ["The forge is hot today. So am I.", "Step closer to the fire."],
        "phase": ["Stoke the furnace!"], "defeat": ["Cooling... cracking..."], "win": ["Into the slag."]},
    "Hollowfen": {
        "intro": ["The fen is quiet. Too quiet for you.", "Lights in the marsh mean someone is lost. That someone is you."],
        "phase": ["The mist thickens."], "defeat": ["Back to the bog with me."], "win": ["The fen keeps you."]},
    "Saltspire": {
        "intro": ["Tide's turning, and so is your luck.", "Welcome aboard. Mind the plank."],
        "phase": ["All hands! Bring her about!"], "defeat": ["Abandon ship..."], "win": ["Overboard."]},
    "Starweald": {
        "intro": ["The stars told me you would come.", "Look up. That is where you will be soon."],
        "phase": ["A new constellation rises."], "defeat": ["The stars dim for me."], "win": ["As the heavens wrote."]},
    "Thornwild": {
        "intro": ["The wild does not like trespassers.", "Every root here answers to {name}."],
        "phase": ["Grow! Choke them out!"], "defeat": ["Back to the soil."], "win": ["Feed the roots."]},
    "The Rift": {
        "intro": ["The rift remembers every step you take.", "Below the below, {name} waits."],
        "phase": ["The dark opens wider."], "defeat": ["The rift takes me back."], "win": ["Fall, and keep falling."]},
    "Ashfall Keep": {
        "intro": ["The keep still smoulders. Mind the embers.", "Ash falls on everyone here."],
        "phase": ["Burn the banners! All of them!"], "defeat": ["Only ash left."], "win": ["Another ember gone out."]},
    "The Starfall": {
        "intro": ["Your world is small. Ours fell from the stars.", "Signal received: hostile organism."],
        "phase": ["Adapting. Evolving. Again."], "defeat": ["Signal... lost..."], "win": ["Specimen collected."]},
    "The Moonward Isles": {
        "intro": ["Bow before you draw. Then draw.", "The moon is watching. Fight well."],
        "phase": ["The tide of the duel turns."], "defeat": ["A clean defeat. I accept it."], "win": ["Your blade was honest. Not fast."]},
    "Hikari Academy": {
        "intro": ["Class is in session, and you are late!", "This counts for your final mark!"],
        "phase": ["Okay, now I'm really trying!"], "defeat": ["Ugh, see you after school..."], "win": ["Detention for you!"]},
    "The Ashfall Frontier": {
        "intro": ["This town ain't big enough, stranger.", "Reach for it. Slowly."],
        "phase": ["Reloading. Don't you move."], "defeat": ["Ride on, stranger. Ride on."], "win": ["Somebody fetch the undertaker."]},
    "The Gaslit Veil": {
        "intro": ["The lamps flicker when I am near. Did you notice?", "Do come in. The fog will see you out."],
        "phase": ["The veil grows thin tonight..."], "defeat": ["Into the fog I go..."], "win": ["Another portrait for the hall."]},
    "The Gilded Necropolis": {
        "intro": ["You trespass in a royal tomb.", "The sands remember every name. Yours will be forgotten."],
        "phase": ["Awake, my guardians!"], "defeat": ["Seal the tomb behind you..."], "win": ["Entombed."]},
    "The Drake Clans": {
        "intro": ["The clans fly for {name}. Look up.", "Smell that? That's dragonfire."],
        "phase": ["Take wing! All of you!"], "defeat": ["The hoard is yours... for now."], "win": ["Scorched."]},
    "The Hollow Carnival": {
        "intro": ["Step right up! Tonight's act: you, losing.", "The show must go on. You won't."],
        "phase": ["And now, the grand finale!"], "defeat": ["Curtain... falls..."], "win": ["Thank you, thank you! Same time tomorrow!"]},
    "Neon Verge": {
        "intro": ["You're in my network now.", "Live from the Verge: your last stream."],
        "phase": ["Rerouting everything. Hold on."], "defeat": ["Connection... terminated."], "win": ["Logged off."]},
    "The Worldspine": {
        "intro": ["The mountain shakes when {name} walks.", "You climbed all this way to fall."],
        "phase": ["The Spine awakens!"], "defeat": ["The peak... is yours."], "win": ["Crushed under stone."]},
    "Varrow Marches": {
        "intro": ["The Marches have their own rules. I am one of them.", "Strangers on the Marches don't stay strangers long."],
        "phase": ["Now the Marches show their teeth."], "defeat": ["The Marches let you pass."], "win": ["Lost in the Marches."]},
    "The Hellbreak": {
        "intro": ["Midnight on the Break. Your soul's up for collection.", "Hunters always come. Hunters always fall."],
        "phase": ["Now you see what I really am."], "defeat": ["Back to the pit with me..."], "win": ["Another hunter's soul."]},
    "The Forgotten One": {
        "intro": ["Nobody remembers this town. Nobody will remember you.", "You're a long way off the map."],
        "phase": ["The lights are going out, street by street."], "defeat": ["Somebody... remembered..."],
        "win": ["Forgotten. Like the rest."]},
    "The Void War": {
        "intro": ["Three armies on this world. You picked the wrong one.", "Nobody leaves the Void War. Not even {name}."],
        "phase": ["All fronts: advance!"], "defeat": ["The front line... holds..."],
        "win": ["Another name for the war memorial."]},
    "Order of the Eternal Light": {
        "intro": ["The Light judges you. I am its hand.", "Kneel and be cleansed."],
        "phase": ["Radiance, descend!"], "defeat": ["The Light... forgives..."], "win": ["Purified."]},
    "Reign of Torment": {
        "intro": ["Pain is a gift. Let me give you many.", "Welcome to the Reign."],
        "phase": ["Now the real torment begins."], "defeat": ["Even torment... ends..."], "win": ["Scream for me."]},
    "The Final Revelation": {
        "intro": ["Everything ends. I am how.", "The last page has been written. You are on it."],
        "phase": ["Behold the revelation!"], "defeat": ["This was... not the ending..."], "win": ["It is finished."]},
}

DEFAULT = {
    "intro": ["You have come far. This is as far as you go.", "Turn back while you still can."],
    "phase": ["Enough games!"],
    "defeat": ["Well fought... go on."],
    "win": ["Rest now."],
}
