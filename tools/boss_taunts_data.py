"""Boss taunts, second batch (2026-12-24, Thomas: written banter and boss taunts), read by tools/boss_lines.py.

OWN     bosses that used to borrow their region's lines, one row each with everything they say:
        name | intro | intro 2 | phase | defeat | win | hit | fell
TAUNTS  what the bosses of boss_lines_data.BOSSES say in the middle of a fight:  name | hit | fell
SETS    the same for a region or set, for bosses with no lines of their own, and for moments every boss shares:
        region | hit | fell | guard | back | beaten       ("DEFAULT" is the last fallback)

  hit     it has just struck a heavy blow against your Nexus
  fell    your champion has just fallen ("{you}" = your champion's name)
  guard   you have just broken its guard
  back    its opening line when it beat you the last time you met
  beaten  its opening line when you have beaten it before

A name with a title after a comma ("Kaz Moreno, No Brakes") uses the lines of the name before it. "{name}" is the
boss's name. All text is original; never quote or echo another game, film or book. At most 90 characters a line.
"""

OWN = """
Ayame of the Committee | You are late. That is one page. | I have a chair ready for you in the quiet room. | Two pages, then. Both sides. | Very well. I will cross your name out. | Detention. Every afternoon. Forever. | That goes on your permanent record. | {you} has been sent home.
President Reiko | The council will now discuss you. | I have cleared four minutes for this. | Emergency session! All members, on your feet! | The motion... fails. How novel. | Carried. Unanimously. | Let the minutes show that it hurt. | {you} has lost the floor.
The Girl Who Lived Today Twice | You open with your left. You always do. | Hi again. You don't remember. You never do. | That's new. That has never happened before! | Oh. So this is what Wednesday feels like. | Same as last Tuesday. | I told you to duck. Eleven times. | {you} falls right there. Every time.
Brakka Holt | Everything you can see on me is paid off. Hit it. | Safety limits? I sold those first. | Ha! There go the regulators! NOW I'm awake! | Ow. That one was original. | Parts, anyone? Fresh parts! | Feel that? That's the left. The right's newer. | {you} should have upgraded.
Halden Crane's Product Line | Congratulations! You've been chosen for testing. | Version one is out now. Version two is behind you. | Pushing the update early. Nobody panic. | Recall them. Recall all of them. | Five stars. Would crush again. | That's a feature. | {you} is out of warranty.
Ines Tamura | I'd rather patch you up. You're making it hard. | Half this street walks because of me. Think about that. | Everybody I ever fixed, on your feet! | All right. Mind the stitches on the way out. | Lie still. I'll see to you when I'm done. | Keep pressure on that. | Get {you} to a table. Somebody!
Juno Kessler | Your doors are open. All of them. Were they not? | I read your plan. Two typos. | Fine. I'm shutting off the whole city. | Kicked from my own server. Rude. | You've been logged out. | Found a back door. Used it. | {you} has disconnected.
Kaz Moreno | Clock's running. I'm already winning. | You brought an army. I brought a head start. | Right. Taking the brakes off! | Caught. Huh. So that's what it's like. | Didn't even see me go, did you? | In, out, gone. You'll feel it in a second. | {you} was standing still. Never stand still.
Lumen Rae | Good evening! This one goes out to whoever's losing! | You're trending. Not in a good way. | Encore! Lights! ALL the lights! | Thank you... you've been... a lovely... crowd... | That's my show! Get home safe! | Did you feel the bass on that? | Somebody help {you} off the stage.
Nyx-7 | Forty of me are here. One of me is bored. | Hit any of us. The rest will learn. | Bringing the others online. | Thirty-nine... twelve... one... | We have finished with you. We are thinking of something else. | All of us felt that go in. | {you} had only the one body? How careless.
The Seventh Copy | The first six made mistakes. I kept notes. | I am the best of her. Ask her. | Sharing the pain among the others. | An eighth will know better. | Copy seven: success. | That was learned from copy three. | {you} should have made a spare.
Ozzie Pell | See that cloud? That's not a cloud. | Bet you can't swat a hundred. | Everybody up! Even the toaster one! | Aw. That's three weeks of bins. | We win! Good job, little guys! | Buzz buzz, mate. | They got {you}! They actually got one!
Sev Arkady | I sent you something this morning. You opened it. | It's a short poem. It ends with you. | Second stanza. This is where it turns. | Hm. Doesn't scan. | End of file. | Slow, isn't it? That's the metre. | {you} was already infected. I'm sorry. I'm not.
Warden-77 | HALT. THIS GATE IS CLOSED. IT HAS ALWAYS BEEN CLOSED. | YOU ARE TRESPASSER NUMBER 4,016. | LETHAL FORCE NOW AUTHORISED. IT WAS BEFORE. | GATE... UNATTENDED... PLEASE... WAIT... | GATE SECURE. | WARNING SHOT COMPLETE. | INTRUDER {you} REMOVED.
Aurelian the Lightbringer | Stand in the Light, and let it look at you. | I take no joy in judgement. I take care. | Then let the whole dawn answer! | The scale tips. The Light finds you worthy. | Rest in the Light. It was always going to be so. | So falls the verdict. | {you} fought well. The Light saw it.
Halvard the Hammer | I've one wall left, and you're not having it. | See this banner? Go through me first. | On your feet, knights! We've stood on less! | Take the banner... don't let it... touch the ground. | The wall holds. This time it holds. | That's for the last wall! | Stay down, {you}. There's no shame in it.
Mother Celestine | Come here, child. You look so lost. | I bless everyone I fight. It seems only fair. | Hush now, all of you. Mother is cross. | There. You didn't need my blessing after all. | Sleep. Someone will wake you. | That was for your own good. | Poor {you}. Nobody anointed them.
Seraphine Unveiled | Oh, you came close enough to see me. I'm sorry. | I will try to be gentle. I have never managed it. | I can't hold it in! Shade your eyes! | It's dimmer now. How restful. | I gave you too much. I always do. | Did that burn? It was meant to be kind. | {you} looked straight at me. They always look.
Sister Mirabel | I've nothing to steal, dear. But you may try. | Have some bread first. It's a long fight. | Then I'll give them everything! Every crumb! | Take it. Take it all. I'll be lighter. | I've given you a rest. You needed one. | Here. That one was a gift. | Give {you} my cloak. They'll be cold.
Brask the Warden | You're early. Sit. I start when you're tired. | Nothing personal. It's on the list. | That's the bell. Working hours are over. | Good. I can put it down. | Next. | Clean. That's all I ever ask. | {you} was tired. I waited.
Grizelda of the Cauldron | Ooh, just what the recipe asks for. | I hexed you on the way in. Mind the step, too. | It's boiling over! Lovely! | Pfah. Too much salt. | Down to the dregs with you. | That's Tuesday's curse. Wait till you get Friday's. | {you}'s in the pot! Give it a stir!
Lady Sorrowyn's Grief | Don't mind the vials. They weep on their own. | You have such sad eyes. May I keep that? | Break them. Break every vial. Let them all weep! | There. I had one tear left. It was mine. | A lovely vintage. | Yes. Let that one fall. I'll catch it. | I've a shelf ready for {you}.
Malachar, King of Torment | You climbed all this way to learn how small you are. | Every scream in this hall is a vote for me. | You drew blood. Now you will learn what it costs. | This throne... will hurt you... too. | Chain it to the foot of the throne. | There. That is what obedience feels like. | {you} broke beautifully. Bring me another.
Ysgarde the Headsman | Strike me. I would like it in writing. | I've a page with your family name on it. | That is every slight repaid. With interest! | I had so much... still to repay... | Crossed out. | That was for the first blow. | {you} owed me that.
Grady Burke | You hear a hiss? That's lunch. | I only know one way to open a door. | Ah, light all of 'em! | Well. There goes the hill. And my eyebrows. | Ha! Went off right on time! | BOOM! Heh! Get you every time! | Anybody find {you}'s hat?
Jed's Mother Lode | Forty years I dug for this. You ain't touching it. | That's gold you're smellin'. And dynamite. | She's rich all the way down! Dig, boys! | Aw, take it. I'd only spend it. | Struck gold and struck you. Good day. | Pick's still sharp! | {you} hit bedrock.
Odessa Wick | Come closer. They're short-sighted. | Forty snakes and one of me. Guess which one bites. | I'm done playing the flute! | They're gone quiet. You've scared them, you brute. | No antidote. I did say so. | Slow one, that. It'll reach your knees by noon. | They liked {you}. They got a taste.
Silas Crowe | Say when. Doesn't matter what you say. | You're number... no. I'd sooner not tell you. | Reloading. That's the only warnin' you get. | Faster than me. Took thirty years. | Bury 'em with the rest of the fast ones. | One. | That's {you} counted.
Broodmother Vashka | You walk past my eggs with a drawn blade? | I am old enough to have eaten your maps. | They're hatching! Oh, they're all hatching! | Go. Step carefully around the little ones. | There, my loves. Mother's cleared the nest. | A mother's slap. You'll have others. | {you} is feeding seven tonight.
Durga at the Scale-Forge | You've walked into a workshop. Mind the hot bits. | I'll have those scraps when we're done. You're the scraps. | Everything on the racks! Get it on! | Good workmanship, that. Yours, I mean. | I'll get two breastplates out of this. | Felt that in the wrist. Good sign. | {you} will make a lovely shield.
Glimmerscale | I counted my coins this morning. I'll count them after you. | You smell of an empty purse. | MINE! Every last one of them, MINE! | Take one coin. ONE. I'll know. | I'll add your buttons to the pile. | That cost you more than you've got. | I'm keeping whatever {you} was wearing.
Glimmerscale's Hoard Court | Entry is one of everything you own. | The court is in session. It's a very shiny court. | Wake the hoard! It bites! | Bankrupt! ...Don't tell the others. | Case closed. Lid closed. | Fined! | {you} has been repossessed.
Kestrel of the High Winds | You're fighting uphill. The hill's made of air. | Ashwing says you go first. She's polite. | Higher! They can't throw that far! | Set us down gently, girl. We're beaten. | Back to the Aerie! Supper's hot! | Out of the sun! Never gets old! | {you} never looked up.
Kestrel on the Wind | You again! The wind said you'd come! | Today we don't land. | Ride the storm, all wings! | That's the wind for you. It changes. | Blown clean off the mountain! | Dive! And away! | We took {you} on the turn.
Pip and Cinder | Halt! This is OUR mountain! Sort of! | She's only little! But she's been practising! | Cinder, do the thing! DO THE THING! | Okay! Okay, you win! Don't be mean to her! | We did it! Did you SEE that? | That was her biggest one ever! | Oh no. Is {you} all right? ...Keep going, Cinder!
Rangva of the Clans | Three chiefs said what you're about to say. | The Iron Crag does not open. It falls on you. | Every clan! Every wing! WITH ME! | You broke my scales. The clans will follow that. | Nail their banner under the others. | That's how you break a scale! | {you} was a good chief. Past tense.
Tavi the Egg Thief | It's not stealing if I'm faster! | You want the egg? It's behind you! Made you look! | Fine! No more going easy! I was going easy! | You CAUGHT me? Nobody tell Kestrel! | Got the egg, got your lunch, bye! | Tag! | {you} blinked!
Thorvaxis Unbound | A thousand years I slept. You lasted an hour. | Say why you woke me. Be brief. | NOW I am awake. | Good. I was tired. Close the snow behind you. | Quiet. At last. | That was a yawn. | The one called {you} is ash. Go home.
Thorvaxis the Mountain | You have been climbing me for an hour. | That was not thunder. That was me, turning over. | Shake off the snow. | Mind the slope on your way down. | Snow, settle. | You shouted near an avalanche. | I felt {you} stop moving. Good.
Vyrrith the Shedding | Seven skins on that wall, and none of them lost. | Wait a moment. This one is nearly off. | There. Fresh. Now you may begin again. | That one was my favourite. | Fold them up with my old skins. | New claws. Do you like them? | {you} had nothing underneath.
Vyrrith | I had a skin like yours once. It split. | You'll wound this one. I have others. | It's too tight now. Let it tear. | No skin beneath this one. How strange. How cold. | I'll leave you here with the old skins. | You've only the one hide, haven't you? | {you} forgot to shed.
Ysra's Firestorm | You can hear them breathing in, can't you? | I sang once and the forest left. | The high note! All of you! BURN! | My voice... they can't hear me... | Rest there. That's the end of the verse. | Every drake on that one! | {you} was in the chorus. Briefly.
Ysra | I speak for the Moot. The Moot says no. | They won't move until I sing. I'm about to. | The whole Moot, together! From the top! | The song passes to you. Don't rush it. | So say the clans. | In key, and on target. | The Moot has heard {you}. It disagreed.
Azrakel the Herald | I've practised this announcement. You're the subject. | All rise. Then all stop. | The second reading. It is worse. | The verdict is... overturned? | Read, heard and finished. | So noted. In the stone. | {you} has been read out.
Eternus | I have already paid for your ending. | Everything has a last price. I only wait for it. | The cost of everything is nothing. Now. | Then there is... something... after. | It ends. As agreed. | Cheap. | {you} was always going to cost nothing.
Ilyth, the Last Seed | Step softly. There's a whole world under this shell. | I've waited longer than your sun. | It's coming early! You frightened it! | Then plant it for me. Somewhere warm. | You'll be soil in the next one. Good soil. | It kicked. Did you feel that? | {you} will wake in another world. Perhaps.
Morvath the Patient | I don't hurry. I've never needed to. | Stone, star, you. In that order, usually. | You feel it now. Everyone does by this point. | How odd. I had not thought of after me. | There. It's quiet. | That was only time passing. | {you} went first. It was always one of you.
Thessilune the Upturned | Look down. That is the sky. | How strong you must be. How sad for you. | Fall with me. Up. Up! | Oh. The ground. I had forgotten it. | Heavy things rest. So rest. | You felt your own weight, didn't you? | {you} was too strong to stand.
Vaeth of the Void | I've seen you leave this room. You were carried. | You're on time. That's the sad part. | This is the hour I told you about. | I saw this too. I hoped I'd misread it. | As it was. As it will be. | Three, two. There. | {you}, at this exact moment. I had it written down.
Jalena Goldcrest | I'm going to explain this once. Then again. | You've picked the wrong house to argue in. | Right. Now I'm raising my voice. | Fine. You made your point. Doesn't make you right. | I told you so. | And another thing. | {you} should have listened the first time.
Jarek's Last Game | Shoes off, sleeves up. You're not getting past me. | My lot are in there. You're out here. | Now you've gone and trodden on the good rug. | Fair play. Mind how you go. | And stay off my floor. | Laid you flat. It's what I do. | {you}'s down. Nobody else needs to be.
Juleth Hearthwell | I've just mopped. | You're trailing something across my clean step. | Out comes the big brush. | Well. At least you wiped your feet. | Spotless. | You missed a bit. I didn't. | Somebody sweep up {you}.
Professor Hearthwell | Ah, the control sample. Do come in. | I've written down everything you did on the way here. | A new variable! Splendid! Double the dose! | A flawed method. Mine. I'll revise it. | Conclusion: as expected. | Precisely the predicted reaction. | {you}: dissolved. Note the time.
Tamlin Hearthwell | Hi. Sorry about this. Really sorry. | We don't have to do this. We could have a sandwich. | I said I was SORRY! | It's okay. I'm okay. Are you okay? | Oh no. I've done it again. | Sorry! Sorry. That was a big one. | I didn't mean to hit {you} that hard!
Dr. Ignatius Pike | You've brought your own organs. How thoughtful. | Do sit. The straps are only a formality. | More voltage! It's what the heart wants! | Remarkable. I'd love to see your notes. | The patient is stable. In several jars. | Pulse: excited. Mine, that is. | I can save {you}! Parts of {you}!
Grimwald's Vigil | Six hundred years, and you use the front door. | The roof has eyes. They are mine. | Stone wakes slowly. It is awake now. | Watch... the city... for me. | Back to my ledge. | That was one wing. | {you} fell a long way. I watched.
Linnet Hargreave | Oh, a customer! She's been asking for you. | They're only dolls, dear. Say it to yourself. | All of you, off the shelves! | Take them home with you. You'll have to, now. | You'll look lovely in the window. | They pinch, don't they? | I've begun a doll of {you}. I'm on the eyes.
Madame Ottilie | A shilling, dear. In advance, for obvious reasons. | Someone here says you'll join them by midnight. | Everybody through! Never mind the queue! | They've all gone quiet. How rude. | Now then. Knock once for yes. | That was your great-uncle. He's cross. | {you} is with us now. Say hello, {you}.
Morwen Ashgrave | You're terribly late. We've started without your pulse. | Do dance. The last partner is still in the corner. | Musicians! The fast one! The very fast one! | The candles... are they going out? | I shall write you in for every waltz. | Mind the claws, darling. | {you} has accepted my invitation.
Ourin the Timekeeper | You arrive with eleven grains left. | Everything here wakes on the hour. | I turn the glass over. | My last grain. I kept it so long. | Time. | That cost you a year. | {you} has run out.
Queen Nefrekka | Forgive the bandages. I've only just got up. | I have died twice. It bored me twice. | Unwrap me. Let them see. | Oh, not the box again. | Bring linen. A great deal of linen. | I've waited centuries to do that. | Wrap {you} up. We'll wake them later.
Takharu of the Scarabs | Mind your feet. They're all somebody. | They went out this morning. They're coming home through you. | Every one of you, home! Now! | One... didn't come back. It was me. | Off you go, little ones. Dinner. | They go for the ankles. | {you} is being carried home. In pieces.
The Riddle of Hekau | What walks in proud and is carried out? Take your time. | Answer me, and I may let you be wrong. | A harder one, then. | Correct. | The answer was 'you'. | Wrong. | What was here, and is not? Ah. {you}.
Vizier Teremun | Welcome. That will be nine coins. | I have buried eleven masters. I invoiced each. | The rate has gone up. | An audit? Of me? | Paid in full, and then some. | A small deduction. | {you} could not afford it.
Cressida's Last Trial | You didn't read the form. Nobody reads the form. | Subject is upright and hostile. Excellent. | Triple the dose. In me. Do it! | The results... are they good? | Trial complete. Bin the subject. | Pain response: normal. Pity. | {you} was a promising sample.
Gorrow, the Last Train | THIS IS THE LAST TRAIN. IT IS ALWAYS THE LAST TRAIN. | PLEASE STAND ON THE LINE. | THIS SERVICE WILL NOW BE FASTER. | END... OF... THE... LINE... | ALL SEATS FILLED. | MIND THE TEETH. | {you} HAS BOARDED.
Harrow Crane | You smell of the hunt. So did I. | Run if you like. I'd have to be sure to miss. | It's... coming through. Get away from me. No. STAY. | Thank you. It was a long hunt. | Good stag. Bad day. | Forty years. I don't miss. | {you} should have run downwind.
Vaultmaw | I bought your debt this morning. It was a bargain. | Everyone who comes here thinks they came to fight. | I am calling it in. All of it. From everyone. | Insolvent...? Me? | Foreclosed. | A partial payment. | {you} has been collected.
Velvetine | You don't remember coming in, do you, sweetheart? | This next one's about you. It's a sad one. | Smoke. Lights. Now you'll do as I sing. | The music stopped. Who stopped the music? | You were a wonderful audience. | Hit the low note, felt it in your ribs. | {you}'s with the band now.
Barnaby and the Menagerie | Shh. The big one's only pretending to be asleep. | You're exactly on time. It's feeding. | Open the last cage. Yes, that one. | Back in your wagons, my dears. Show's over. | Good girls. Good boys. Lick the bars clean. | She only meant to play. | They've got {you}. Let them finish.
Barnaby's Night Menagerie | They're different at night. So am I. | No keys tonight. No cages. | The moon's up, my dears! | Dawn already? Home, then. Home. | Not a bone left. They're so tidy. | Did you hear that crunch? | {you} went round the back. Oh dear.
Calliope's Last Verse | There's one verse nobody's heard twice. | Listen. The organ is breathing in. | All the pipes! ALL the pipes! | Silence. I had forgotten how it goes. | Now you know how it ends. | On the beat, darling. | {you} got off while it was moving.
Calliope | Round you go. Up and down. Isn't it nice? | You'll know the words by the end. | Faster! The horses want to run! | The ride's stopped. I feel giddy. | One more go? You can't say no. | Feel that in the brass? | {you} fell off the carousel.
Gutterlamp the Fire-Eater | A penny a look. A pound for a scorch. | I've been saving this mouthful since spring. | Here comes the lot of it! | Pfff. Smoke. That's all that's left. | Well done. Crispy. | Careful, that's hot. | {you} wanted a closer look.
Iron Otto | Otto will lift you. Then Otto will put you down. Fast. | You may punch Otto once. For the crowd. | Now Otto takes off jacket. | The belt! Do not look at Otto without the belt! | Otto bows. | Hup! | {you} was light. Eat more.
Madame Zell | Sit. I've been dreading your visit. | Cut the deck. It won't help. | The Tower of cards falls! Look out below! | I drew my own. I shouldn't have looked. | It's never a happy one, is it? | That was the second card. | I turned over {you}'s card. I'm sorry.
Madame Zell's Last Reading | This is my last reading. It's also yours. | Three cards. You won't like the middle one. | Then I'll deal the whole deck! | Blank. The last card is blank. How lovely. | It was all there in the first card. | Face up. As I said. | {you} was the middle card.
Moxie and the Balloons | You came! I made you a balloon! Don't touch it! | There's one here for every one of you! | ALL the balloons! At once! | Aww. You popped my favourite. | Yay! Bye-bye! Mind the string! | POP! Hee hee! | That one was {you}! Did you hear it go?
Ringmaster Corvo Lurch | Ladies and gentlemen! For one night, and every night! | We've been one act short for a century. | Bring up the lights! The FINAL final act! | Is that... the exit? I've never seen the exit. | Same time tomorrow. You haven't a choice. | A round of applause for that one! | {you} has joined the company!
The Ringmaster's Encore | You clapped. That means we have to do it again. | They bought tickets for this. With what, I shan't say. | The band plays on! Louder! | No more bows. No more. Thank you. | And that's why we never close. | They're on their feet! Well, some of them. | {you} exits, stage below.
The Mirthmaker | Somebody left the toy box open. In you get. | Stand up straight. I'm painting your smile. | Wind them all! Tighter! | The key. It's gone in the wrong way. | On the shelf with the others. | Squeak. | {you}'s spring has gone. Tut tut.
Tilda the Tumbler | Look up! I'm over here! No, here! | No net tonight! For you, either! | Triple turn! Nobody's ever lived through it! | Missed the bar. Knew I would, one day. | Ta-da! | Both feet! Did it look good? | {you} forgot to let go!
Vesper Knell | The wheel's empty. Hop on. | I'll call out where I'm aiming. It won't matter. | Blindfold, please. | I missed. So that's how it sounds. | Every outline tells a story. Yours is short. | Left ear. | I said hold still, {you}.
Vesper at the Knife Wheel | Round and round. Say stop. I won't. | Twelve knives. Eleven are for show. | Spin it faster! I'm getting bored! | You caught it? By the blade? | Give the wheel a wipe. Next! | I was aiming there. | {you} leaned the wrong way.
Hayato Kirisame | You have come up in the rain. So we both have wet sleeves. | I will not draw first. Please hurry. | Then I will draw. Forgive me. | The rain stopped. I did not notice when. | You were quick. That was the trouble. | One cut. The rest was rain. | {you} moved first.
The Gardener Who Prunes | Ah. An overgrown one. | I'll need the ladder and the small shears. | A hard cut, then. It's for the shape. | You have cut me back. I may grow better. | There. Much tidier. | Just above the bud. | {you} was drawing strength from the rest.
Tomoe at the Bridge | One at a time across this bridge. You first. | Tell me your name. I bow to every name. | Both hands, now. You have earned both hands. | A good bridge. A good day. Cross. | I will say your name at the shrine. | That was the distance between us. | Rest, {you}. That was honourably done.
Tsubaki of the Foxfire | You followed the lanterns. How sweet. How silly. | We're one guest short for the wedding. | Every lantern! Let the whole wood burn blue! | It's raining. The sun has gone. I must go too. | You'll carry a lantern now. | It only burns if you look at it. | {you} is in the procession. See? Third from the end.
Aunee Ascended | You are looking for my body. I left it. | I'd lift you up as well, if you'd stop fighting. | Let go of the last of it. Rise. | Down again. How heavy it all is. | One day you'll outgrow this too. | That was light. Only light. | {you} was not ready to rise. So {you} fell.
Quorra-Vel | You'll be labelled by evening. | Two legs. Bad temper. Local. Yes, I want it. | Open the hull. Take everything. | Uncatalogued. Let it stay so. | Sealed, labelled, shelved. | Handling damage. Acceptable. | {you}: acquired. Slightly chipped.
Seskra the Seeder | You walked here through my garden. Check your shoes. | It doesn't hurt until it flowers. | Bloom! Everything! All at once! | A late frost. It happens to gardeners. | You've taken beautifully. | Just turning the soil. | I've planted three in {you} already.
Vrell of the Hive | You're speaking to one. All are listening. | You have brought so few. | The hive wakes. The whole hive. | Nine thousand. Four hundred. Us. Me. | You'll be remembered. By ten thousand. | Every sting in one place. | {you} thought alone. {you} fell alone.
Aethurion | Six blades, four thousand years, no defeats. Begin. | I'll salute you once. Now is when. | The seventh blade is the sun. | Lower the blades. Let them sing for the winner. | You fell facing the light. That's something. | The third blade. She is the eldest. | {you} earned the salute.
Nethryx | You decided to come here. I decided that. | Shh. You're thinking too loudly. | All of you. All at once. Now. | It's so quiet. Is this what you hear? | Sleep. I'll hold the thought for you. | You let that through. I asked you to. | {you} stopped when I asked.
Ostrag | Go on, hit the reactor. Everyone wants to. | I walked out of a collapse. I'll walk out of this. | Core's going critical. Finally, some warmth. | Cooling down... first time in years... | Still burning. You're not. | That's your own hit. I gave it back. | {you} stood too near the exhaust.
Perfect Adaptation | You brought what beat the last one. I am not the last one. | I have been waiting for something I hadn't seen. | Adaptation complete. | No answer... to... you. | You had one idea. | Your weakness was the first thing I learned. | {you} worked once.
Vorath | Smell you. | You brought food. You are food. | MORE. | Full... never... full... | Ate. | Bone. Good. | Ate {you}. Kept the claws.
Brunhar Ironhoof | You're on my road. | I hit a wall this morning. It was better than you. | Straight through! No slowing! | Stopped. Huh. Never been stopped. | Knew you'd move. In pieces. | THROUGH! | Didn't see {you}. Felt a bump.
Gaurok | HRRRAAAH! That's hello! | You climbed well! Now go down fast! | TWICE! I ROAR TWICE! | Hoarse... Well roared... little one. | HA! Listen to that echo! | FELT THAT IN YOUR TEETH! | {you}'s ears went first!
Grenna Splitstone | Which side were you on? Never mind. That war's over. | Chip me and meet the chips. | That's a deep one. Up you get, all of you! | Too many pieces. Nobody left to be me. | You broke once. I've done it a thousand times. | That was just my elbow. | {you} doesn't get back up in halves, then?
Grenna Splitstone's Quarry | Every stone you stepped over was one of us. | This is where I was cut. Mind the edges. | The quarry's getting up! | Let the dust settle on me. | You'll fit in that corner. | Rockfall! | {you} is under there somewhere.
Hrafa Stormstride | YOU HEARD ME COMING! EVERYONE DOES! | I'LL STAND STILL! IT'S ONLY FAIR! NO, IT ISN'T! | NOW I'M RUNNING! | Quiet. Listen. You can hear birds. | SORRY! WERE YOU UNDER THERE? | STEP! | I STEPPED ON {you}! I THINK!
Kethra | They're bigger than you. They're with me. | Say hello to the mountain behind you. | One long note. That's all of them. | Go home, great ones. I lost my horn. | Good giants. Mind the villages on the way back. | That's a foot. She's got another one. | {you} didn't move when I waved!
Ommu | Mmm. Is it spring already? | You are standing on my hand. | Now I'm up. Oh, everything is so small. | Mmm. Back to sleep. Lovely fight. | I rolled over. Was that you? | Mind... my elbow. | I'll grow a forest over {you}. A nice one.
Ommu Awake | I have been awake for a whole day. It's dreadful. | I put the villages down first. You I shall not put down. | Both hands, then. Mind the clouds. | Now may I sleep? Please? | Shh. All flat. All quiet. | That was my little finger. | I didn't see {you}. I was looking at the horizon.
Gaurok the Roaring Peak | THIS WHOLE PEAK IS MY THROAT! | Hear that echo? It got here before you! | AGAIN! LET THE VALLEY HEAR! | The peak... goes quiet... Good fight! | HA! Even the echo's laughing! | THAT WAS ONLY THE ECHO! | {you} is halfway down the mountain!
Ragna Hornbreaker | I've been saving this peak for someone nice. | Stand by that rock. No, the round one. Perfect. | Forget the rocks! I'll throw the RIDGE! | Nothing left to throw. Good match! | Bullseye! | Three hundred years of practice! | I aimed at {you}! I actually aimed!
The Unfinished Colossus | NO... FACE... YET... | WHO... HOLDS... THE CHISEL? | FINISH... ME... WITH... THEM. | FINISHED... NOW... | STILL... HOLLOW. | HAND... WORKS. | {you}... STOPPED. LIKE... STATUE.
Tiko | I'm not supposed to fight. Don't tell Ommu! | Are you a doll? You're the right size! | I'm growing! Right now! Look! | Ow! That's not fair! I'm only three hundred! | I won! I won! Do you want to be friends now? | Oops! | I only poked {you}!
Uvvu | Light. Put it out. | You came down. Nobody comes down. | Deeper. Now you are deeper. | Too bright... back... down... | Dark now. Good. | Teeth. | {you} went into the dark. Uvvu is the dark.
Vellka Stonewright | I need a model for the feet. Hold still. | They were blocks last week. Aren't they coming on? | Never mind the polish, wake them all! | Cracked in the firing. I'll start again. | I'll use the rubble. I always do. | He's got my father's hands. | {you} would've made a fine gargoyle.
Almer of the Turning Wheel | I've turned to today. It doesn't look good for you. | It was summer when you walked in. | Four seasons, one afternoon! | The last page. I never read ahead. | And so ends the year. | A cold snap. It was forecast. | It's {you}'s winter. It comes to all of us.
Corisande Pike | You'll open cautiously. There you go. | I've written down your next three moves. Want to see? | Ah. You read me. Then I'll stop being readable. | I didn't predict that. Isn't it wonderful? | Page two, line four. | Yes, I thought you'd leave that open. | You'd have lost {you} two rounds later anyway.
Dorrit Glasswright | Look in the pane. Which of you came to fight me? | I've made a window for every way you lose. | Shatter it. Shatter all of it! | A clean break. I can use that. | You'll look lovely with the light behind you. | Mind the splinters. | There are nine {you}s in this glass. All cracked.
Wenna Hushfoot | Oh no. No, no. You'll wake it. | Whisper your war cry. Please. | It's awake! IT'S AWAKE! | Shh... let it sleep... | Told you. Too loud. | Sorry! You were about to sneeze! | {you} trod on a twig. I heard it. So did it.
"""

TAUNTS = """
The Ember Sentinel | Smell that? That's your roof. | {you} burns like any other traveller.
The Iron Warden | Contraband. Confiscated. | {you} is in the cells. What's left of them.
The Cinder Pretender | A royal decree! Ow, to you! | Did {you} kneel at the end? Say they knelt.
The Cinder Pretender, Crowned | The crown did that. I only nodded. | {you} will be buried without honours.
The Frost Herald | The Matron asked me to pass that on. | {you} did not know the answer.
The Rime Matron | Your fingers will go numb next. | I have put {you} by the window. Such good light.
The Pale Sovereign | A small frost. I have larger ones. | {you} may sleep in my hall.
The Gatekeeper | That's the toll, plus the late fee. | {you} paid for everyone.
The Valve Master | Whoosh. Lovely head of steam. | {you} stood by the wrong pipe.
The Brass Foreman | That's called productivity. | {you}'s clocked off early.
The Clockless Saint | A minute gone. You won't miss it yet. | {you}'s clock is stopped. I have it here.
The Seer Below | I flinched for you yesterday. | I had already mourned {you}.
The Rift Herald | The King felt that. He smiled. | The King asks for {you} by name.
The Hollow King | Listen to how empty that sounded. | {you} will look well in my guard.
The Crown Beneath | There's another floor below that one. | {you} has found the way down.
The Duelist of Ash | First blood. We'll not stop there. | Pick up {you}'s sword. Carry on.
The Feast Lord | Mmm. Crackling. | Who ordered {you}? Rare, was it?
The Castellan | That's how you knock on a door. | {you} never got past the ditch.
The Ash Tyrant | I have smaller hammers. I didn't want them. | Add {you} to the ash. Thinly.
The Last Ember | It only takes one spark on you. | {you} was dry tinder.
The Last Ember, Rekindled | Hotter than last time, isn't it? | {you} burned longer than I did.
The Ember Marshal | Fire by ranks! Again! | {you} is down! Advance over them!
The Legion Prefect | Good order! Again, in step! | {you} broke formation.
The Oath Marshal | One clause fulfilled. | I swore {you} would fall. Tick.
The War Engineer | Range is good. Two notches up. | Direct hit on {you}. I'll frame the plans.
The Iron Chancellor | Consider that a reorganisation. | {you} has been relieved of duty.
The Unbroken Column | Left. Right. Left. | We marched over {you}. We did not stop.
The Kiln Scholar | Note: roof burns before walls. | {you} went at nine hundred degrees. Remarkable.
The Crucible Keeper | You're softening nicely. | {you} melted down to very little.
The Iron Bride | Something borrowed. Something broken. | {you} objected. I heard the clang.
The Forge Sovereign | That was the small hammer. | {you} was poorly tempered.
The Unquenched Flame | You feel the warmth of my dead. | {you} went out. I don't.
The Pit Matron | Oh, that opened up nicely. | {you} bled well. I'll give them that.
The Ash Ferryman | Fare collected. | {you} is sitting at the back of the boat.
The Beastmaster | Good bite! Good girl! | {you} ran. Never run.
The Crimson Champion | Hear them? They loved that! | {you}'s blood is on the sand! Listen to them roar!
The Pit Mother | They're chanting for more. | {you} is one of my children now.
The Smoke Matron | Breathe in. That's it. Deeper. | {you} went to sleep in the smoke.
The Grey Reeve | A lawful seizure. | {you} is struck from the parish.
The Hedge Witch | That was the hawthorn. She's in a mood. | {you} ate the berries, didn't they?
The Bramble Warden | Snagged you. | {you} is in the hedge. The hedge is pleased.
The Thorn Regent | You prick so easily. | {you} shall be mulched with honours.
The Harbourmaster | That's a mooring fee. | {you} is no longer on any crew list.
The Drowned Bell | One toll for that. | A long toll, for {you}.
The Storm Lantern | Did you see it before you felt it? | {you} stood too near the light.
The Lantern Widow | Hold still, the wick's catching. | I've lit one for {you}. It's very small.
The Lantern Widow, Drowned | Cold water, isn't it? Come further. | {you} is down here with us now.
The Peat Cutter | Cuts clean, wet or dry. | {you} will keep a thousand years in this.
The Moor Shepherd | One stray, brought to heel. | {you} has wandered off for good.
The Mist Bride | You felt my hand. It's so cold, they say. | {you} said yes. They all say yes.
The Glass Adept | A splinter. There are more in the air. | {you} cracked along the grain.
The Lens Keeper | In focus at last. | I watched {you} go. In great detail.
The Star Reader | Exactly where the chart said. | {you}'s star was never very bright.
The Glass Choir | That was only the altos. | We've kept {you}'s last note.
The Pass Warden | The pass threw that stone. I only asked. | {you} is under the snow. Turn back.
The Loom Mother | Over, under, and through you. | I've pulled {you}'s thread. See the rest unravel.
The Herald's Echo | Again... again... again... | {you}... {you}... {you}...
The Banner Knight | One banner planted in your wall. | I'll fly {you}'s colours beside the nine.
The Masked Herald | Which face did that? I shan't say. | I've a new mask. Does {you} suit me?
The Mask Beneath | You looked away. I didn't. | {you} had such a good face. Had.
"""

SETS = """
DEFAULT | You felt that. Good. | {you} has fallen. Will you? | My guard...! You'll pay for that opening. | You again. Did it not hurt enough the first time? | You beat me once. I have thought about it since.
Ashfall Keep | The keep has stood through worse than you. | Sweep {you} up with the ash. | You cracked the armour. The fire's still in it. | Back up the hill? Your ashes were barely cold. | You burned me out once. I've laid more wood.
Cinderholt | Hot enough for you? | {you} went into the furnace feet first. | You've knocked the slag off. That's all. | Reheated, are you? You'll crack the same. | You quenched me once. I've been re-forged.
Crimson Reach | Listen to that crowd! | {you} is down! The Reach gets its blood! | First blood to you. The crowd likes that. I don't. | They had already scrubbed you off the sand. | They still talk of the day you beat me. They'll stop.
Frostmere | That's the cold getting in. | {you} will keep till spring. | The ice splits. There is more ice. | You thawed? I must have been careless. | You were the last warm thing I saw. I remember.
Gearhaven | Working as designed. | {you} has stopped ticking. | You've sprung a plate. There's a spare. | Back for repairs? | I rebuilt everything you broke. Twice as thick.
Hikari Academy | That's a point to me. | {you} should go to the nurse. | Hey! That was my good stance! | A retake? Same questions, I'm afraid. | I studied our last match. Every night.
Hollowfen | The fen has got into your walls. | {you} has gone under. The bubbles have stopped. | A light went out. I have others. | I felt you sink. How are you here? | You walked out once. The path has moved.
Iron Dominion | Hold the line and hit again. | {you} has fallen out of rank. | Close that gap! Shields up! | Repeat offenders get less mercy. | The Dominion studied that defeat. In writing.
Neon Verge | Critical hit. Screenshot it. | {you} has dropped from the feed. | Shield's down. Rebooting it. | You respawned? Cute. | I watched the replay of last time. A lot.
Order of the Eternal Light | The Light does not miss. | {you} has been called home. | You pierced the ward. The Light is behind it. | You were judged already. Do you appeal? | You bested me once. I gave thanks for the lesson.
Reign of Torment | Louder. The back rows can't hear. | {you} broke before you did. Interesting. | You opened my armour. Now I can feel it. Wonderful. | You came back. They always learn to like it. | You hurt me last time. I have missed it.
Saltspire | That's a wave. There's a sea behind it. | {you} is lost with all hands. | Hull's breached! Man the pumps! | The tide washed you out. And in again. | You sank me once. I float.
Starweald | It was written there, above you. | A star has gone out. {you}, I think. | My ward is glass today. Mind the pieces. | The stars showed me this twice. You lose twice. | I've redrawn the sky since you beat me.
The Ashfall Frontier | Right between the fence posts. | Somebody close {you}'s eyes. | You shot my hat off. That was my good hat. | Thought I buried you out past the ridge. | You got the drop on me once. Once.
The Drake Clans | From above! It's always from above! | {you} is burning. The clans saw it. | A scale's off! It'll grow back meaner! | You still smell of last time's smoke. | You grounded me once. I've been flying angry since.
The Final Revelation | The page turns. | {you}'s name is no longer written. | A crack in the last wall. How like the prophecy. | You ended here once already. | You were the one line I had not foreseen.
The Forgotten One | That one had your name on it. | {you}'s light just went off. | You found the soft spot. Took you long enough. | You came back? People don't, usually. | You remembered the way. I hoped you would. I hoped you wouldn't.
The Gaslit Veil | Something in the fog has teeth. | {you} is lying very still under the lamp. | You've torn my best coat. | I read your obituary. It was generous. | You left by the front door last time. Few do.
The Gilded Necropolis | A curse was included with that. | A tomb has been set aside for {you}. | The gold peels. The stone does not. | I had your tomb sealed. Who opened it? | You robbed me once. I counted what was left.
The Hellbreak | That's going on your soul's bill. | {you}'s soul just changed hands. | You've cracked the skin. Now meet the rest of me. | Your soul was still warm on my shelf. | Last time you sent me down. I learned the way up.
The Hollow Carnival | Oh, that got a laugh! | {you} won't be back for act two! | Somebody's torn the costume! | An encore! They want to see you lose again! | You walked out before the end last time. So rude.
The Moonward Isles | The wind brought you that. | {you} has fallen with the blossom. | You found the gap in my stance. Well seen. | We have bowed before. You did not rise. | I have practised since you beat me. Every dawn.
The Rift | It goes all the way through. | {you} is on our side now. | The dark has a hole in it. More dark comes out. | You climbed out? I shall have to dig deeper. | You closed me once. Things open again.
The Starfall | Impact recorded. | {you} is no longer transmitting. | Shell breached. The rest of us is inside. | This specimen was marked 'finished'. | You're the one the stars complained about.
The Void War | Direct hit. Next battery. | {you} is off the board. Push forward! | Armour breach! Seal it! Keep firing! | We listed you as destroyed. Clerical error. | You broke my front once. I've dug in since.
The Worldspine | That was a small rock. | {you} is under the scree. | A bit fell off. There's plenty of mountain. | You bounced all the way down. And walked back up? | The mountain remembers where you hit it.
Thornwild | The thorns went deep on that one. | The roots have taken {you}. | You've cut the bark. I've rings and rings to go. | I grew moss over where you fell. | You cut me down once. Look how I grew.
Varrow Marches | That's how we say hello out here. | {you} won't be crossing. | You've broken my fence. | You've your own milestone out there. Didn't you see it? | They still mark the spot where you beat me. I moved it.
"""


def rows(text, columns):
    """The table's rows as {name: [cells]}; a row with the wrong number of cells is an error."""
    out = {}
    for line in text.strip().splitlines():
        cells = [c.strip() for c in line.split("|")]
        if len(cells) != columns + 1 or not all(cells):
            raise ValueError("%d cells wanted, got %d: %s" % (columns + 1, len(cells), line))
        if cells[0] in out:
            raise ValueError("twice in the table: %s" % cells[0])
        out[cells[0]] = cells[1:]
    return out
