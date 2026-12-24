"""Written banter between champions (2026-12-24, Thomas: "try the written one first"): no audio, shown as speech bubbles.

CHAMPIONS holds five lines for every champion, one row each:

    id | hail | answer | challenge | retort | retort 2

  hail       said to another of your champions as they meet on the board
  answer     said back to an ally's hail; it has to follow any hail
  challenge  said to an enemy champion (and kept for the boss that ends a road)
  retort     said back to a challenge or a boss's opening line; it has to follow anything hostile

The rows stand under a "## <pack>" heading; the id is what follows "champ_" in the champion's id. "{name}" is the other
one's name. BONDS (banter_bonds_data.py) holds words for champions who know each other; they come before these.

All text is original, in the game's own world; never quote or echo another game, film or book. Keep a line under 90
characters (tools/banter_lines.py checks) and write it the way its champion talks: the play and level-up lines are in
champion_lines_data.py.
"""

CHAMPIONS = """
## base
orla | Your blade's loose at the hilt. Give it here. | There. That'll hold until supper. | Who made that armour? I'd like a word with them. | I've heard anvils complain louder than that. | Talk all you like. The iron's still hot.
hessa | Stand near me. My sparks only bite strangers. | Good. Then we strike together. | Soft steel. I can hear it from here. | You ring hollow. I'd know. | Every blow you land just tempers me.
sefa | I brought a lantern for you too, {name}. | Then neither of us walks in the dark. | It's dark where you stand. Shall I fix that? | I've outlasted louder winds than you. | You blow. The flame leans. It doesn't go out.
vesna | Got anything you don't mind losing? | I'll try not to burn anything of yours. | You look dry. That's a kindness to me. | I'll write that down. Then I'll burn it. | Your threat would make good kindling.
veyra | I won't ask you to bleed. I'll go first. | My oath covers you too, now. | I've made a vow about you. | I've been hurt by better people. | You can't frighten me with something I do before breakfast.
kael | Leave the big one for me. | Fine. But I'm keeping count. | You. In the pit. Now. | Good. I hate it when they beg. | Save your breath. You'll need it in a minute.
grask | You hit good? Hit me. Just to warm up. | HA! I like this one! | You! Hit me! Hit me first! | That all? Grask's mother hits harder. | More! Say more! Then hit!
aldous | Your crossing is paid, friend. It always was. | Kindly said. I'll carry my share. | Everyone pays the river in the end. | I've paid for worse people than you. | A hundred years, and you are not the hardest day.
ysolde | Stand behind the ice. It knows my friends. | The cold will remember that you stood here. | I will have you in the third row. Beside the fountain. | Your breath is showing. You are afraid. | Say that again slowly. I want to freeze it.
rhoswen | There's room on the wall for one more. | Good. Take the left. I'll take everything else. | You'll go no further than this. | Others have said so. They're outside the wall. | I'm still standing. Notice that.
garrow | You may set a stone here, if you like. | Then the watch is two tonight. | This pass is kept. | I have kept colder company than you. | I made three hundred of us a promise. You're one of you.
kettu | Hop up. Plenty of shell to go round. | Mmm. Wake me if it gets interesting. | Little one... you're standing on my foot. | Mmm? Were you shouting? | I have naps older than you.
tamsin | Stay on the beat and we'll be done by noon. | Click. That's the sound of a plan working. | You're running slow. Let me fix that permanently. | I set a spring for exactly that remark. | Tick. Tick. That's yours, not mine.
specimen_v | Ally logged. Do not stand in absorption range. | Acknowledged. Cooperation is efficient. | Useful parts detected. Remain still. | Hostility noted. Adapting. | Insult absorbed. No nutritional value.
skarn | You throwing that away? No? You sure? | Deal. I get the leftovers. | Ooh. You're nearly scrap already. | Called worse by better junk. | Keep talking. I'm pricing your boots.
idris | You're in a good chapter. Try to stay in it. | Noted. In ink. | I've read your last page. It's short. | A bold sentence. It gets cut. | You talk like a footnote.
liesl | Hold still, I'm weaving you in. | Lovely. That thread goes with everything. | You'd look better as a rug. | Oh, that's a loose thread. May I pull it? | My curtains have said ruder things to me.
corvin | Fight well. I've a quiet spot if you don't. | Kind of you. Most people cross the road. | I've already dug. Take your time. | They all say that. Then they rest. | No hurry. You'll come to me.
gorm | Gorm shares. Gorm shares one. One small one. | Good. Friend too bony to eat. | You look like lunch. | Loud food. Gorm likes loud food. | Gorm heard only 'dinner'.
velzhar | You will keep your shape. As a courtesy. | We are agreed. The rot will go around you. | You have already begun to spoil. | Speak on. Your tongue will go last. | I was there when better worlds said that.
rosalind | Do you know the second verse? I'll lead. | Lovely. A duet, then. | I'll play for you either way. Major or minor? | Flat. Try it again with feeling. | I've played for angrier crowds. They were dead.
mordaunt | Don't pet them. They'll follow you home. | Then walk softly. They know your step now. | One of mine has been asking about you. | You'll say that again tonight. Asleep. | Shh. You'll wake the big one.
varek | Try to keep up. It would embarrass me otherwise. | You will do. That is high praise. | Finally. Someone worth unsheathing for. | Are you finished? I was admiring my reflection. | I have scars with more wit.
sorvane | You may stand at my right. Briefly. | It pleases the throne. | Lower your eyes. You address an empire. | Someone write that down. For the trial. | I have buried kings who spoke more politely.
tova | On me, {name}! Shoulder to shoulder! | That's the spirit! Shields together! | Last chance to put that down and go home. | Heard it, soldier. Still here. | Chin up, lads, it's only talking!
nerra | Come on in. The water's murder. | Ha! Hold your breath, then. | Nice coast you've got. I'll take it. | Tide doesn't care what you think. | You sound like a man who can't swim.
hesper | Stay off the wet stones when I say 'now'. | Good. Two hands on the rope. | You're the tallest thing on this field. Unlucky. | Say that again, but hold this copper rod. | I've had worse shouted at me by weather.
corra | I'll remember you helped. I always remember. | Put it on the shelf. We'll settle up later. | You owe me. You just don't know what for yet. | I'll add that to your account. | That'll cost you. Everything does, dear.
anselm | Name? Good. I'll expect you back by the flood. | Signed. Now you have to come home. | You're not on my list. You won't be leaving. | I've logged storms with better manners. | That goes in the book. In red.
oswin | Follow the bell if you lose sight of me. | Aye. I'll ring once for you. | Hear that? It's ringing for you. | Speak up. I've had water in my ears for years. | The sea said that too. I kept ringing.
kaito | We trained for this. Well, I did. Come on. | Then breathe out, and move together. | Your stance is wide. Your temper is wider. | Good. Say it again in your next form. | I climbed a mountain to stop answering that.
mirela | I saw us arrive together. I hoped it was true. | Yes. You said that in the stars, too. | You lose on the ninth. I counted twice. | I knew you would say that. Word for word. | The stars were kinder about you than I'll be.
lio | With me? With me? | Yes. Yes. | Go home. Go home. | I heard you once. That was plenty. | Again? Again?
caius | Stand here. The light improves you. | Clear as glass, my friend. | One tap in the right place and you shatter. | I can see right through that. | A flaw, just there. Thank you for showing me.
ilse | Did you say something kind first today? It matters. | Then today's begun well! | You started your day wrong. I can tell. | I've already rung for this. You're late. | First word was yours. The last one's mine.
oren | Which face would you like beside you today? | Good. This mask likes you. | The wolf wants to meet you. So does the bear. | Careful. I'm not the one listening. | That one you'll say to the boar.
brisa | Stay close, all right? I'll take the hits. | Thanks. I feel braver already. | You can stop. You really can. | I don't want to hurt you. I will, though. | You done? I'm still here.
hollis | Mind the corner. It wasn't there this morning. | Good. I'll build you a bench. | You're standing where a wall goes. | I've cut harder heads than yours. | Hm. That can go in the foundations.
tibbet | Whistle if you need forty friends! | Hear that, Thistlings? We've got company! | Look down. No, further down. All of them. | Ooh, they didn't like that one bit. | Say it louder, the ones at the back missed it!
maren | You first. Sit. Where does it hurt? | Good. I've kept a warm bath for you. | I'll put you down in the ledger under 'cause'. | I've cleaned up after bigger mouths. | That's a fever talking. Yours.

## astra_elight
elight_aurelian | Walk in the Light with me, {name}. | Then the Light has two hands today. | Kneel, and be weighed. | The Light has heard you. It is not moved. | I have judged louder souls than yours.
odile | If you fall, I will ring for you. Do not fall. | Then may the bell stay quiet for us both. | I have a rope in my hand and your name in my mouth. | I have rung for those who said the same. | One toll is all you will need.
benedikt | Take the spare. I always make a spare. | Good. That grip was made for you. | Poor work, that blade. Bad steel, worse hand. | I've quenched hotter tempers. | Save your breath. My bellows need it more.
ysmeine | You take the low part. I'll take the descant. | In time, then. And breathe. | You are painfully out of tune. | Softly, please. We are not in a barn. | A sour note. We shall resolve it.
lumen | The road's lit behind us. Let's light it ahead. | Then we'll both be easy to find. | You walk dark roads. I end them. | I've met worse between two beacons. | You'll want a light where you're going.
celestine | Bow your head, child. There. Now you're ready. | Bless you. Take your time. | You were never anointed. It shows. | I am in no hurry to answer that. | Hush. I've raised harder children than you.
aldwin | Get behind the shield. Ignore the cracks. | Splendid! Between us we've one good shield. | Swing away. It has only broken forty times. | Oh, it'll break. Then it'll be better. | You should have heard the last fellow.
mirabel | Are you hungry? I have half a loaf. Here. | How kind. Now I've something to give away. | You look cold. Take my cloak before we start. | I've nothing left for you to take. | You must be so tired of being cross.
seraphine | Say when. No? Then have all of it. | Oh, good! There's plenty for both of us! | I'm sorry. I don't know how to do this gently. | You cannot spill what never empties. | Too bright? I'm barely trying.
halvard | Hold the other end of this banner. | Aye. Now it takes two to knock it down. | The last wall fell. I learned from it. | I've bled on better battlefields than this. | You'll need more than that. They all did.

## astra_rev
rev_eternus | At the end, even company costs nothing. | Agreed. The price was already falling. | How much are you worth? Less. Now less again. | Everything you say is getting cheaper. | You are paying more for this than I am.
unburdened | You carry so much. Set some of it down. | Thank you. I'll not carry it far. | All that anger. It must be heavy. | I had a grudge like that once. I left it on a hill. | Words weigh nothing. That's why I like them.
null | ... | ...yes. | You were a mistake. Corrected. | What voice? | ...
orvanne | If you fall, I will say your name the way you said it. | I'll remember you said so. | I already remember you losing. | That will not be worth remembering. | I have kept a hundred last words. Yours are thin.
kethra | You get what I get. No more, no less. | Fair. | You have more than your share. Watch it leave. | Heard. Weighed. Light. | I don't take sides. The scale does.
ilyth | Mind the shell. The next world is asleep. | Then you'll have a star in it. | There's no room for you in the next one. | The little ones heard that. Shame on you. | I've been patient for longer than you've been loud.
azrakel | Your verdict can wait. Stand with me. | So ordered. | Rise for the verdict. You won't rise after. | The accused is rambling. | Struck from the record.
vaeth | We're both still here at the end of this. I checked. | I know. I heard you say it tomorrow. | You have an hour. Use it better. | I remember this part. You trip. | Go on. I have all the time you don't.
thessilune | Take my hand. Up is that way now. | Mm. You weigh almost nothing. Good. | How strong you are. How heavy that must be. | Your words fell up. I missed them. | Raise your arm. Oh. You can't.
morvath | You'll crumble too. Not today, though. | That was warm. It will cool. | You're early. Most people come to me later. | I'm not angry. I'm what comes after angry. | Even that echo stops, in time.

## astra_torment
torment_king | You serve or you suffer. Today you may serve. | Good. Pain is lighter when it is shared out. | Crawl to me. I will wait. | Scream it. I hear better that way. | I have had that said to me in better dungeons.
vexis | Stay on this side of the bars and we'll get on. | Then I'll leave your cell unlocked. | I've a cell your size. I measured. | Rattle all you like. | Say that again and I'll shorten the chain.
hollowmaw | You're not on tonight's list. Relax. | The altar thanks you. It thanks everyone. | Lie down. The stone is warm. | Yes, yes. They all pray differently. | A fine voice. The altar has asked for it.
seratha | My children like you. They've promised not to bite. | How sweet. Say hello to them, darlings. | Come here and give my babies a kiss. | Did you hear that, children? Go and play with them. | You sound feverish already.
dreadmaw | Dreadmaw hides under your bed, not in it. Friends. | Nice. Dreadmaw will not visit you tonight. | Dreadmaw knows what you dream. | You said that very quietly. | Louder. The fear must be fresh.
sorrowyn | I've kept an empty vial for you. For good news. | How gentle. I may need a small vial for that. | Look at me. There. That's the first tear. | How brittle that sounded. | Oh, that one goes on the top shelf.
casimir | Break a leg. That's a wish, not an order. | Marvellous! Second billing suits you. | You'll be wonderful as the body in act one. | Dreadful delivery. Again, from the wings. | The critics said that too. They're in the chorus now.
ysgarde | You have never slighted me. Keep it that way. | I noted that. In the good ledger. | Strike first. Please. I'd like to write it down. | Page four hundred. Your line is waiting. | I have forgiven no one. Why start here?
grizelda | Don't drink from the green pot. The other one's soup. | Ta, dearie. No charge for you. | I've had your hair in a jar since Tuesday. | Ooh, a mouth on it! That goes in the pot. | Curse me all you like. I do it professionally.
brask | You swing first. I'll finish up. | Aye. Wake me at the end. | No rush. You'll be tired by evening. | Not angry. Just working. | Sentence is already read.

## beyond
hoshi | I've got a card for this! Probably this one! | Really? Okay! Let's do it! | By the seal of... wait, wrong page. Got it! | That's mean! Cards, did you hear that? | I opened the box. I can put you in it.
haru | Let's go, {name}! I can't do this without you! | That means a lot. Really. | I might lose. But I'm not backing down! | Say what you want. My friends are right behind me. | I get knocked down a lot. Watch what I do next.
kaiden | If anyone asks, I was in the library. | Cool. You didn't see me do anything, okay? | Can we make this quick? I've got a test. | Yeah, yeah. Give me one second to change. | You're going to feel silly about that in a minute.
koharu | I'm open! Whenever you're ready! | Nice pass. I'll take it from here. | You're ball-watching. That's how I score. | Keep talking. You're out of position. | I'm not even running yet.
takumi | There's a second seat. Don't touch the red one. | Great! Strap in, it's not technically finished! | Forty feet tall. You're, what, six? | Rude! The robot's sensitive! | Hold that thought, I'm looking for the big button.
tokiko | Duck in about four seconds. You'll see. | You say that every time. I love it every time. | Last Tuesday you tripped right there. | You were funnier the first three times. | Yes, yes. Then you slip. Then I win.
ayame | Your record is clean. I checked twice. | Noted. In the good column. | You are out of uniform. And out of time. | That's another page. | Louder won't help. It will be written the same size.
kyo | You're nervous. So am I. Don't tell anyone. | You didn't have to say it. But thanks. | You're thinking about your left side. So am I. | That's not what you're really thinking. | You're louder on the inside. It's sad in there.
reiko | You're on the agenda, {name}. Item one: win. | Motion carried. | The council has discussed you. Briefly. | Objection overruled. | Sit down. You haven't got the floor.
rin | You're my gold general. Hold this square. | Good. That covers my flank. | Mate in seven. Six, if you panic. | You moved in anger. Thank you. | I've already taken that piece.
hinako | Um. I'll be right next to you. If that's all right. | Oh! Okay. A hundred more, then. Together! | I practised this one until the shrine steps wore down. | I'm shaking. That's not fear, I think. | Please step back. I don't know how big this gets.
juno | I'm in their cameras. Say hi. | Copy. You've got admin on my heart rate. | Cute firewall. Was that it? | Already read your messages. You're bluffing. | I'll delete that for you.
brakka | Crank it up, {name}. Limits are for warranties. | That's what I like to hear. Turn me up. | I'll pay you for that arm. After. | Hurt my feelings? Sold 'em years ago. | Hit the chrome. It misses you.
nyx | Forty of me agree that you are acceptable. | We vote yes. It was unanimous. | You are one. That is a design flaw. | Nineteen of me laughed. | Repeat that. Some of me were not listening.
ines | Shout if anything falls off. I can put it back. | Good. Keep that bandage dry. | I fix people. You're about to need it. | I've heard worse from people I was stitching. | Blood pressure's up. Yours, not mine.
halden | Love the synergy, {name}. Let's scale it. | Great, great. I'll have someone put that in a slide. | You're being discontinued. | That's valid feedback. It's going nowhere. | We'll patch your attitude overnight.
ozzie | Don't swat the little ones. They're with me! | Sweet! I'll give you a drone. It's mostly a fan. | Look up. No, more up. No, all of up. | Heh. You just got that on forty cameras. | Joke's on you, I built that out of trash.
kaz | Race you to the far side. | Already there. What took you? | Blinked, didn't you? | Sorry, I'd left before you finished. | Tell it to my tail-lights.
lumen | Sing it with me! You know this one! | Aww! You're on the guest list! | Front row seat. You'll hate it. | Boo all you want, I've got a mute button. | Glitches made me. You won't break me.
warden | ALLY TAG CONFIRMED. DO NOT TOUCH THE GATE. | ACKNOWLEDGED. | YOU ARE NOT ON THE LIST. THERE IS NO LIST. | COMPLAINT FILED. COMPLAINT DELETED. | OWNER NOT FOUND. ORDERS STILL FOUND.
sev | Don't open anything I send you. Joke. Mostly. | Sure. I've left you out of the payload. | You've been infected since breakfast. | Nice line. I'll put it in the error message. | Give it until morning.
ezra | Badge or no badge, you ride with me today. | Good. Saves me building a second cell. | Hands where I can see 'em. | Heard that from better outlaws. They're inside. | Twenty years, and that's the best you've got?
grady | When I yell, run. When I run, run faster. | Ha! You got guts. Keep 'em on that side of the rock. | You're standing on it. | Can't hear you! Never can, these days! | Keep yappin'. Fuse is burnin' either way.
jed | Stick with me, partner. Forty years, I've got a feeling. | Then we split it even. Sixty, forty. | You're standin' on my claim. | Been laughed at by bigger rocks than you. | Heh. Fool's gold, every word.
mae | You talk. I'll watch their hands. | Deal. Blink and you'll miss my half. | A dollar for the lesson. Pay up front. | You finished? 'Cause I am. | Your hand moved. Shame.
wren | Run up front with me. They'll follow you too. | Good. Keep loose in the saddle. | You're in the way of four hundred hooves. | I've gentled meaner than you by noon. | Hear that rumble? That's my answer.
odessa | Third basket's asleep. Keep it that way. | Sweet of you. They like you. Don't move. | One of them's already in your boot. | Hissing's a language, darling. You speak it badly. | They heard you. All forty.
hosea | There's a seat for you at the far coast. | Good. Take a hammer. Mile won't lay itself. | You can move, or you can be a level crossing. | Mountains told me no. I went through 'em. | Track's coming. Doesn't stop to argue.
silas | You cover left. I got six for the right. | Obliged. That's one I won't have to count. | Draw when you like. I'll wait. | Thirty years of folks sayin' that. All quiet now. | That's one word too many. I count words, too.
ada | Your face isn't on any of mine. Yet. | Good. I hate working with strangers. | I've priced you. You won't like it. | That's another fifty on the poster. | I spelled your name right. That's all the courtesy you get.
hettie | Swig of this! It's either courage or liniment! | Bless you! Ten percent off, for friends! | I've a tonic for that ugly temper. Ugly face, too. | Oh, I've been run out of nicer towns than you. | Bottle up that spite, I'll sell it by Friday.
vashka | Under my wing, little one. All of you. | Good. Eat something. You're thin. | You came near the nest. | I have hatched fiercer things than you. | My youngest bites harder. She has no teeth.
kestrel | Up you get! A rider on the ground's half a rider! | Good! Ashwing likes you. She never likes anyone. | Try and hit what you can't look at. Sun's behind us. | Shout louder. We're quite high up. | Ashwing yawned. That's your review.
thorvaxis | You may speak. Softly. | Hm. You, I would wake for. | Leave. I will count to a hundred years. | I slept through your whole kingdom. | Something buzzed.
rangva | Fly with the clans or walk behind them. You fly. | Good! That's how a chief talks! | Three chiefs. I kept their scales. Room for a fourth. | You growl like a hatchling. | I've eaten that sort of talk.
glimmerscale | You may look at the hoard. Look. That's enough. | I'll allow it. Touch nothing. | You have something shiny. Had. | I'm worth more than your country. | That insult is worth tuppence. I counted.
ysra | Sing low, {name}. I'll bring the fire in. | Good breath. Again, from the chest. | One word from me and the sky answers. | That's not a song. That's a cough. | They're waiting on my note, not yours.
tavi | Keep up! Ha, you can't! Try anyway! | Yes! Last one there buys supper! | Got your hat. You weren't wearing one? Check again. | Missed me. Missed me. Still missing me. | Sorry, what? I did a lap while you were talking.
durga | Lose a scale, tell me. I'll make it a shield. | Good. Stand there, I'm measuring. | That hide would make a decent apron. | I've hammered softer things than you flat. | Say it to the anvil. It listens better.
pip_and_cinder | This is Cinder! She's friendly! Mostly! | Cinder says yes! I said yes too! | Cinder, that one! Get their boots! | You're not even scary! Cinder's seen a goose! | We're not little! She's big for her age!
vyrrith | That skin suits you. I had one like it. | Then grow beside me a while. | You have worn the same skin all your life. How sad. | I will not remember this skin's quarrels. | Scratch away. There's another underneath.
linnet | Do take a doll. She's been asking for you. | How lovely. She'll sleep at your door, then. | There's one on your pillow already. | Don't raise your voice. They copy it. | She'll remember you said that. She remembers everything.
thale | You've an honest walk. I noticed at the gate. | Quite so. It fits the evidence. | Mud on the left boot. You've been somewhere foolish. | A confession, in its way. | Louder, please. The constable is writing.
edmund | After you. I insist. | Most obliged. Do stay upwind of me later. | Forgive me. I skipped dinner. | How uncivil. The hounds will be so disappointed. | I'd reply politely, but the moon is up.
aisling | I have no song for you yet. That's good news. | Then I'll save my breath for them. | I know your verse. It's a short one. | Hush. I'm finding your key. | Three hundred years, and they always shout first.
lucan | A candle for you, {name}. Keep it lit. | Bless you. Mind the piano. | Out. I won't ask three times. | I've been cursed at by furniture. Go on. | By bell, by book, and by all means keep talking.
nell | They've brought you a button. That means they like you. | Good. Four hundred of us, then. | They've been watching you since Sunday. | They'll repeat that. For years. | Shiny eyes you've got. They've noticed.
grimwald | Six hundred years. It is good to have company. | I will watch your back. I am good at it. | You climbed the wrong roof. | Pigeons have insulted me with more force. | Rain says that. Rain also stops.
morwen | Save me a waltz. The floor's quite full tonight. | Charmed. I'll put you beside someone lively. | You'll stay. They all stay. | Such manners. You'll dance with the footmen. | I never sent you an invitation. How exciting.
ottilie | Your grandmother says stand up straight. | She's nodding. That's a yes. | They're queueing up to meet you, dear. | Someone behind you just laughed at that. | A shilling for that, and I'll tell you how it ends.
pike | Splendid health! Do let me know if that changes. | Capital! Two hearts are better than one! | What a fine pair of lungs. May I? | Hold that expression. I'm sketching. | The last chap said that. He's now several chaps.
mereku | I have a jar with your name on it. No hurry. | Then I'll leave the lid off a while. | I will need the heart separate. | The kings are laughing. It sounds like dust. | Speak into the jar, please.
ashenti | Walk in my wake. The storm knows you. | Then the sand will spare your eyes. | You are standing on a city I buried. | A thousand years of sand said less, and meant it. | They put a stone on me. You are not a stone.
nebkhet | I have left a plinth for you. A tall one. | Then stand there. The light is good. | Hold that pose. Forever. | Chip, chip, chip. That is all I hear. | I have carved over better boasts.
saphiri | Good morning, {name}! It answered me again! | Then we shine twice today. | You turned your back on the dawn. It noticed. | I've some sunrise left. I saved it for you. | Every night says that. Then I climb the steps.
hekau | You answered well, long ago. Walk with me. | Correct. | What falls, and never climbs again? You. | That was not an answer. | Three guesses. You've spent two.
ourin | We have one hour and nine grains. Enough. | On time. Good. | Your glass is nearly empty. | That took you nine grains. You had ten. | I'll wait. You can't.
abaket | Don't move. One's asleep on your foot. | Then they'll hunt for you too. | They're behind you. All hundred. | You hissed first. | Oh, they hated that. Look at the tails.
teremun | I've waived your tax today. Do not make it a habit. | Agreed. Sign here, and here. | There is a fee for standing there. | There is also a fee for that. | I've outlived eleven kings by not answering.
nefrekka | You're not dull. Stay. | Good. Eternity was short of conversation. | I shall have you wrapped. | I've been buried by people who meant it more. | Kill me, then. It never takes.
takharu | One of mine is in your pocket. For luck. | Good. Then you'll find your way home as well. | They go out at dawn. You were on the way. | Step on one. See how many come back. | Little legs. Long memory.
moxie | Look! I made one that looks just like you! | Hooray! Hold this string and don't let go! | This one's got your face. Shall I squeeze it? | Aww, you've gone all red. Like a balloon! | Pop goes the grumpy one!
corvo | You're on after the elephant. Smile. | Marvellous! You're hired. Forever. | A volunteer! How brave! There's no way back! | A heckler! We've a seat for those. It has straps. | Boo louder. It's in the ticket price.
zell | I drew your card. I'll put it back. | The cards nodded. They never nod. | I'd sit down before I turn this over. | I dealt that insult an hour ago. | You've drawn the wrong end of the evening.
otto | You stand there. Otto stands in front. | Good. Otto likes you. You lift the small end. | Otto will bend you. Nicely, into a heart. | Otto has been hit by wagon. Wagon lost. | Words do not bend Otto.
vesper | Stand still. That fly's been bothering you. | Good. Keep your arms in. | You're the right height for the wheel. | I could stop that sentence from here. | One inch left and you'd have been politer.
mirthmaker | Turn, turn. You are wound just right. | Click. Friends. | What a stiff little toy. Let me loosen you. | Tick, tick, tick. You'll run down. | I have a box for the ones that talk back.
tilda | Catch me on the third swing, all right? | Got you! Told you I'd be there! | Look, no net! Look, no you! | Can't hear you, I'm upside down! | I fall better than you stand.
barnaby | Don't look the third one in the eye. | Good. They've eaten, so you're safe till midnight. | Here's supper, my dears. | Shh. You'll put them off their food. | They like it when it shouts. It tenderises.
calliope | Take the harmony, {name}. The organ likes you. | Beautiful. Round and round we go. | You'll be humming this at the end. | You've lost the tune already, poor thing. | Every ride ends. Yours is slowing.
gutterlamp | Got a light? Never mind. I am one. | Ta. I'll save you a mouthful. | Come close. Closer. Say 'ah'. | Spicy. I've swallowed worse. | Penny for that. Now watch what a pound gets you.
hayato | It will rain soon. Stand under the pine. | Then we wait together. | I will not draw first. You will wish I had. | The rain said it better. | You have already moved. That was your mistake.
chiyo | The old tree dropped a petal on you. It approves. | Then you have a place under the branches. | Step lightly. You are treading on spring. | It has blossomed through worse than you. | One breath is all a petal needs.
kuroha | ...with you. | ... | Behind you. | ...no. | You were talking to the wrong shadow.
tomoe | I walk in front. Walk beside me, if you like. | An honour. We bow together. | You and I. Before the rest. Agreed? | Bow first. Then insult me. | My sword is still sheathed. That was patience.
sumi | Hold still, I'm giving you a tiger. | Good. I'll paint you smiling. | One stroke, and you are crossed out. | A blot. I'll work it into the tail. | Mind the scroll. It bites.
daigo | March on my third beat! Doom, doom, NOW! | YES! Feel that in your chest! | The storm knows your name! I drummed it! | WHAT? I CAN'T HEAR YOU OVER THIS! | I hit things for a living. Loud things.
hisoka | Hold my line a moment? Do not let go. | Good. The wind's behind both of us. | You're not tied down. That's a mistake. | Off you go, then. Mind the cliff. | Hot air. Very useful, on a cliff.
tsubaki | Walk between the lanterns with me. Not past them. | Then you'll see the wedding. Few do. | That light over there? Go on. Follow it. | How sweetly you burn. | You looked back. Oh dear.
hanae | Sit a moment. It's just come off the boil. | You're welcome any time. Shoes by the door. | You look dreadful, dear. Tea before or after? | I've seen four wars. You're a draught. | Lower your voice. The kettle's asleep.
kenzo | You've grown well. A little crooked. Good. | Good. Slowly, then. | I would start with that branch. The shouting one. | Snip. | Sixty years taught me not to answer weeds.
ixa | Shh. Listen. They're saying your name. | They heard you. They're very pleased. | They asked for a sample. I volunteered you. | That wasn't on any frequency I respect. | Going to boost that and send it home. They'll laugh.
quorra | You are not for the collection. A pity. | Recorded. Filed under 'pleasant'. | Common. But I haven't one in this condition. | It vocalises. How charming. | Hold still for the label.
nnel | We made a hand like yours this morning. To wave. | We are glad. All of us. Mostly. | You are only one. We are sorry for you. | We grew an ear for that. We are closing it. | We were smaller when you began that sentence.
seskra | You're not soil. I promise. Not yours. | How lovely. I'll plant you something. | Warm. Moist. Slightly angry. Perfect loam. | It wriggles. The good ones do. | You've something behind your ear. It's sprouting.
velorrun | Step where I step. Distances are lying. | You are nearer than you think. Good. | You are already folded. You have not noticed. | That sound reached me yesterday. | Say it to my other side. It is also this side.
oxx | Not eating you. Deciding. No. Not eating you. | Good. Leave me what you don't use. | You are wasting so much. I'll have it. | Mm. Bitter. | Was that all of it? Still hungry.
kessa | I've made four of me to help you. | We'll take it. We. Yes, all of us. | One of you, nine of me. Shall we? | Copy that. No, really, she's copying it down. | You upset her. And her. And me.
ulshen | May I learn you a little? Only a little. | Understood. I do that now too. | You are nearly understood. Say another thing. | I have that phrase now. I say it better. | You learn nothing from me. That is the difference.
vrell | One more thought in the thought. Welcome. | Ten thousand agree. | You are alone in there. How do you stand it? | We forgot that already. On purpose. | One of us was hurt. All of us are cross.
aunee | You're nearly full. I can see the edges glowing. | Then we rise together. | I would not hurt you. I would only outgrow you. | How small that felt. Let it go. | You're holding on so tightly.
ommu | Climb on. Mind the village. | Mmm. Good. Someone small to talk to. | Something is... tickling. | I'll answer that. Give me a century. | Shh. There are people sleeping on my knee.
hrafa | WALK WITH ME! SORRY! WALK WITH ME! | GOOD! COVER YOUR EARS! | FEEL THAT? THAT WAS ONE FOOT! | WHAT? I WAS WALKING! | THUNDER DOESN'T STOP TO ARGUE!
grenna | If a piece of me falls off, it's on your side too. | Good. Every piece of me agrees. | The war I was made for ended. You'll do. | Crack me. There'll be two of us. | I've been broken by better quarrymen.
kethra | Wave at them, {name}! They like it when you wave! | They heard you! Well, they felt you. | Do you see that hill? It's looking at you. | I'm small. My friends aren't. | One more word and I blow the horn.
uvvu | You are... from above. Good. Stay close. | Mm. Uvvu will not eat this one. | Come down. Down is nice. Down is teeth. | Noise. Uvvu follows noise. | Light, and shouting. Uvvu does not like. Uvvu eats.
ragna | You pick it, I'll throw it! | Ha! Hold on tight, I might throw you! | See that peak? Say goodbye to it. | Rude! Have a boulder! | I only miss on purpose!
brunhar | Behind me. I make the road. | Good. Straight ahead, then. | You are in front of me. That's sad. | Didn't hear. Was going through. | A wall said that. Look at it now.
gaurok | ROAR with me, {name}! From the belly! | THAT'S IT! AGAIN! | I ROAR ONCE TO BE POLITE! | THAT WAS A SQUEAK! | HA! HA! No.
tiko | I'm the baby and I can still carry you! | Yay! I'll make you a daisy chain! Of trees! | I'm only little! I'm only this little! | That's not nice. I'm telling Ommu. | You're shorter than my knee and twice as rude.
vellka | Lean on this one. She's bronze right through. | Good. I'll give the next one your chin. | I'll need gravel. Volunteering? | My colossi say please. Learn from them. | I've chiselled off bigger noses than that.

## expansion1
averil | Hurry up and stand still, I'm aiming. | Good. One more, and then I'll rest. I mean it. | I've spent years on this shot. You're worth about a week. | You've got all your years left. Shame. | White hair, steady hands. Try me.
brannoc | You ever drop an ingot on me, tell me first. | Aye. That's settled, then. | I'm going to hit you until you're useful. | Can't hurt this jaw. It's been done. | I keep grudges the way others keep tools. Oiled.
ignatia | Stand back a page. This one's volatile. | Wonderful! I'll dedicate the ashes to you. | You're about to be a very short chapter. | Oh, that line's flammable. | I've been thrown out of libraries by scarier folk.
hadda | Warm yourselves. There's room by the kiln. | Good. I'll bake you a big one. | Bit of water, bit of you. That'll make a pot. | You've not been fired long enough to talk to me. | Cracks under heat, that sort.
caldera | The mountain has been told that you are mine. | It rumbled. That means it likes you. | You are standing in its mouth. | It heard you. I'd run, if I were you. | I speak for a mountain. Who do you speak for?
garn | I'll break your sword for you after. It's a favour. | Hah! Now there's proper temper. | Never been quenched, have you? Hold on. | Hiss all you like. That's how I know it's working. | I've snapped better on my knee.
hulda | Drop anything you're done with. I'll be along. | Good stuff. No waste in you. | Lot of metal on you. I'll take it from here. | Cheap alloy, that. | Into the pot with that and all.
orsolya | Imre says hello! He's holding the bellows! | Good! Imre, one more on our side! | You've one hammer. We've got two. | Imre, did you hear that? Pump harder! | We argue louder than that over breakfast.
wilmot | Sit down. There's tea. We've got a minute. | Splendid. One lump or two? | You've about four minutes. Biscuit? | No need to shout. It's lit already. | You're early. How exhausting for you.
nim | I like your nose. May I try it? | Thank you! I'll keep that smile. It's a good one. | I could be you. I'd be nicer. | That was a scary face. I'll borrow it. | Clay doesn't bruise. I checked.
ruska | Bring rope and an empty sack, {name}! | Ha! You row like a Red Shore girl! | Ring your bells. We've already left with them. | That's a nice gate behind that big mouth. | We'll be home before you finish that.
vexa | The crowd adores a pairing. Wave to them. | Perfect. They'll throw flowers. Or teeth. | You're opening act material, darling. | Oh, boo properly. Give them something! | I've bet against you. Everyone has.
hrodna | Don't stand behind the one I'm hitting. | Good. Plenty of skulls for two. | That a shield? Hold it up. Go on. | Words have thin bones. | I'll swing through you and never notice.
dace | Pick a card. Keep it. You'll want it later. | Middle of the deck, you and me. Safe. | You're watching the wrong hand. | Bluff. I'd know. | That's a low card to lead with.
kragmaw | Hrrm. You. Not small. Stay. | Grrm. | GRRRAAAH. | Hrrh. | Small thing. Loud. Step.
wynn | Bones say we're a good bet. Take the odds. | I'd have wagered on that. I did. | Three to one against you. I'm being kind. | The bones landed on their edge. That's never good for you. | I'll bet you don't say that twice.
dagny | They'll need a second verse for you, {name}! | Ha! Sing it loud when I'm gone past! | You rhyme with 'trampled'. Nearly. | That's going in the comic verse! | My horse has heard better!
kesh | One, two, you're in. Don't rush it. | There it is. Now we've got a groove. | You're off the beat. The pit hates that. | Late. Say it again on the two. | I'll drum over that.
isveig | You may winter with me. | You'll keep. That is the best I say of anyone. | I was here before your mountain. | Warm words. They will not last. | I have had centuries of that. Snow covers it.
brynja | I know a saga with you in it. You do well. | Then I'll sing it twice! | They'll not sing of you. I'll see to it. | I've heard that verse. It ends badly. | Old song. The other fellow lost.
tharald | Hold out your shield. I've room for a rune. | Then it's carved. That means it's kept. | There is a rune for you. It means 'stop'. | Words fade. Bring a chisel. | Five runes say otherwise.
ulla | Tread soft. The big one's only just gone off. | There's a warm spot between the bears. | You woke her. That was unkind of you, and unwise. | Hush now. They're light sleepers. | I've been growled at by family. Try again.
sigrun | Don't step there. In a moment you'll see why. | Yes. The ice said you'd say that. | The ice has you going through it. | It showed me your mouth moving. No sound. Better. | That was yesterday's ice.
thyra | They're dreaming of you. The giants. Fondly. | Then I'll sing a little lower. | I've a space under the glacier. It's very quiet. | Hold that thought. For about an age. | The ice keeps everything. Even that.
halja | If I hand you a shard, don't put it near the others. | Good. Then the door's got two of us to get past. | Behind that door there's something worse than me. Pray. | I've heard knocking scarier than you. | You want a door opened? No, you don't.
odran | The bear says you smell honest. | The hawk's laughing. She likes you. | The wolf wants to know if you can run. | They all want to answer you. Pick one. | That's a small spirit you've got. Loud, though.
raskol | Tell me what you want to stand on. | Good. I'll make you a hill. | Nice valley. Shame. | You're in a lake. Give it a second. | Stamp your foot at me? I do that better.
wenna | Shh. Hi. Walk on the outsides of your feet. | Perfect. Whisper it next time. | Keep yelling. It's right under YOU. | Shhh! No, honestly, shhh! | Say that louder. Let the wyrm hear who said it.
cosimo | We're old friends. I've the receipt here somewhere. | I'm touched. Check your pockets. | The court finds you... wealthy. | Contempt! That's a fine. That's all of your fine things. | I'd be offended, but you've already paid.
tansy | I'll only borrow it. You'll get half back. | Lovely! Is that watch yours? | You left your purse open. And your left flank. | I nicked the end of that sentence. | You're missing a button. Two. Three.
ambrel | I've a case picked out for your statue. | Marvellous. You're one of a kind, you know. | I haven't got one of you. Yet. | A minor piece. Loud, but minor. | Please don't touch anything on your way out.
pell | I improved your boots while you weren't looking! | Great! I'll do version two of you later! | You're last year's model. | That's a bug. I can fix that. | Oh, I built one that says that! Then I improved it.
vosk | What happens if we turn you up to double? | HA! That's the ticket! Loosen that valve! | I took the brakes off for you. | Is that rattling me or you? Never mind! | Warning lights? I thought those were decoration!
hilde | Grab a handle. Any handle. Push. | That's it. Heave on my call. | You're inside the minimum range. Unlucky. | Crew's laughing. Wheel's not even turning yet. | I need nine people to answer that. They're coming.
ondine | Don't mind the vat. It's only bubbling at them. | Good. I'll keep the ladder down for you. | You'll climb out nicer. They all do. | Skim that off the top. | Oh, you'll dissolve beautifully.
ottoline | I packed you a small one. Do not shake it. | Splendid. Synchronise watches. | Quarter past. That's when you happen. | Eleven seconds, and then I'll reply. | How rude. I'd set it to go off later. Not now.
juniper | Hold this! And this! What's this? Hold it! | Brilliant! You're 'that one' now! | Which lever did I say was for you? All of them! | Can't stop! Building your problem! | I'd name this one after you but it works.
gilda | That strap's wrong. That buckle's worse. Come here. | There. Now you look like you'll win. | You went to war in THAT? | I've sent back better-made insults. | Off the shelf, that one. The bottom shelf.
berengar | You may stand in the gap with me. | Good. Mortar holds better with two stones. | Not past me. | Nine days I stood there. You'll not manage nine minutes. | I've been leaned on by armies.
osbert | I painted you a sign. It says BACKUP. Now you've some. | Lovely. I'll add an S. | I've written GONE under your portrait. | Is that with one L or two? | I could fix you with one brushstroke.
ebba | You, by the bread stall! With me! | That's the way! Grab a pitchfork! | I raised this lot in ten minutes. Imagine twenty. | Fishwives have called me worse. I drafted them. | Ring the bell, somebody's volunteering to lose!
annis | I looked for the worse you. She's rather sweet. | Mm. Your reflection said yes first. | The water shows you losing. And enjoying it. | That's just what the other you said. | Lean closer to the bowl. That's it.
sabeth | Hold this candle. No, don't ask which. | Then the ninth burns for both of us. | It's darker where you are. Had you noticed? | I snuffed the last one who said that. | Eight lit. Don't tempt me.
mordecai | You're on file, {name}. I have hidden the file. | Received. Stamped. | I have your form here. It is blank. That's you. | Submit that in triplicate. | I'm sorry, who said that? There's no record.
brea | Third stepping stone's fine. The others aren't. | Good. Walk where I walk, mind. | Look down. Slowly. | You've been stood on it this whole time. | Say what you like. You'll have to step somewhere.
sorrel | A posy for you. That one's safe. Fairly sure. | How nice. I'll take one glove off for you. | You've a little scratch there. Oh dear. | Itching yet? | Weeds shout too. Then I prune.
severine | Read clause nine. No? Nobody ever does. | Then we have an agreement. | You signed already. You just don't remember. | That's a breach. There's a penalty. | I did read it aloud. I always do.
peregrine | I sewed something in your cuff. Don't know what! | Ooh, lucky! Probably! | Your hem's come loose. So has your luck. | Bad charm in that pocket, was there? | I've stitched up ruder customers.
agathe | You followed the light too? Come in, come in. | There's a chair for you by the fire. | Pretty light, isn't it? Come and see. | They all grumble at the door. Then they stay. | You're lost, dear. That's why you're here.
aurenne | When I'm crowned, you'll be seated near me. | I'll remember that, with or without a crown. | Which hand holds my crown? Speak quickly. | I've been robbed by better thieves than you. | Say it again when I'm wearing it.
ottavia | Fall in beside me. Half a pace left. Good. | That's how the Ninth answers. | Your line has a gap. It's you. | Thirty years, and recruits still mutter. | Eyes front. That's for you too.
aldric | I'm on your left! No, my left! Here! | R-right! I mean, yes! With me! | I'm not scared! My knees just do that! | I'd wave a rude flag at you if I had one! | The flag's still up! So I win that bit!
livia | You're in the budget. Just. | Approved. Keep the receipt. | You spend too much. It shows in your army. | That was wasteful. | I've deducted that from what you had left.
hask | GOOD TO SEE YOU! IS THIS TOO LOUD? | THAT'S WHAT I LIKE! LOUDER! | YOU! YES, YOU! ABOUT TURN! | IS THAT A WHISPER, SOLDIER? | MY GRAN SHOUTS LOUDER THAN THAT! IN HER SLEEP!
ulfra | You're big enough. Walk with me. | Strong answer. Good. | Is that all of you? I thought you'd stand up. | Strength is the only argument. You made a noise. | I've got children taller than you.
cyrene | Your spells may stand. I read them twice. | Allowed. | Submit your last words in writing. | Struck out. | Order.
ivo | Bit hot, isn't it? That's me. Sorry. | Good! Tap that gauge for me, would you? | Do you hear whistling? That's bad for you. | Keep going. I run on pressure. | Red line was ages ago!
twins | One guards. One charges. You choose which. | We both say yes. That is rare. | Two of us. You should have brought a brother. | She wants to answer that. He says wait. | We finish each other's battles.
corisande | You'll go left. Good. I was counting on it. | I'd put money on you saying that. I have. | You'll attack on the next bell. Please do. | Called it. | I'm three guesses ahead, and all of them are you.
mudge | Glub. You've a bit of Mudge on you. Keep it. | Oh, lovely. Mudge will squeeze up. | Would you mind sinking? | Sorry. Glub. Was that your boot? | Mudge can't be offended. Mudge is mostly mud.
vessa | They're landing on you! That's good! Hold still! | Wonderful! You're family now. You'll itch. | Don't flap. They hate it when you flap. | Oh dear. The big one heard you. | My wasps have nicer manners. Not much nicer.
maddoc | One's on its way. Should be here Thursday. | Good. Stand well off the lane, then. | Feel that in your feet? That's for you. | I'd call it back, but I never learned how. | Shout all you like. It only follows me.
hallam | Kneel a moment. There. You're in the order. | Well sworn! Someone find them a tabard! | I am bound by oath to give you one warning. | The order has survived worse. I think. | Forty years a knight. You'll not shame me.
aurick | Can you hold a note? Can you hold an oar? | That's it! Now from the chest! | Hear that hum? It's not us. It's under you. | Lads, he's flat! Drown him out! | I've had that shouted at me in better harbours.
marisol | Stand on the high side of the wall. | Good. The more of us, the taller it gets. | Tide's coming in. You're on the wrong side. | The sea's been arguing with me for years. It's bigger. | Not one drop past me. Not one of you.
wrack | Berth's free. Mind the barnacles. | Aye, welcome aboard! Can ye breathe water? | Plenty of room below. | I went down with my ship. What did you do? | Hah! The crabs said that. Ate 'em.
maelis | You're one of mine. Or dressed as one. Good. | Of course. Whoever you are. | Are you sure those are your soldiers? | You just insulted the cook. He's an admiral. | I don't know that name. I don't know mine.
pascal | This one's for {name}! They hate it, sing along! | Same again? Same again! | You'll have this stuck in your head for weeks. | Tough crowd. Good. Those tip better. | Is that a request?
quenna | No bounty on you. I looked. No offence. | Lovely. We'll split the reward on theirs. | They misspelled you on the poster. Still counts. | That's worth another ten. | Hold still, I'm checking the likeness.
dorrit | I made you a window. You're waving in it. | Clear as morning. Mind the edges. | The glass shows you a crack. There. | It looks worse from the other side. | Breathe on it again. I like the fog.
tessaly | Give me your wrist. There. Now we're tied. | Good knot, that. It'll hold. | One tug and you come undone. | You're at the end of your rope. I sold it to you. | Loose talk. Loose ends.
ilvane | Stand by the spire. It never hits friends. Twice. | Then I'll call a small one, just for us. | I know a storm that's been looking for you. | Thunder. Finally someone interesting. No? Only you. | One word. That's all it takes me.
selka | I put a star aside for you. She purrs. | Then follow the bright one. | That gap in the sky? It's walking towards you. | You've very few stars over you. | My least constellation has more teeth than that.
teodric | Speak your spells near the glass. They come back. | And the same to you. Always the same to you. | Do your worst. It will be yours again shortly. | You may have that back. | I kept nothing. Listen to it return.
celandine | I hung a chime for you. Listen, there! | Oh, that rang in tune! | When the wind turns, you'll hear me everywhere. | Even that made them ring. How funny. | You've a clapper and no bell.
ilyo | Stand easy. That's most of it. | Good. Now do less. | One step. Then you fall down. I'm sorry. | You're working very hard at that. | I'll wait until you've finished moving.
mabyn | And then a friend arrived, just in time! See? | Oh, that's good, I'm keeping that line. | And so the villain slipped on a... let me think. | 'They said, wrongly.' There. It's in the book. | Careful. I haven't written how you end.
orrin | Something on the far side just knocked. For you? | Good. A deed like that sets a sigil. | You'd make a poor sigil. A smudge, perhaps. | The door has heard scarier through the keyhole. | I'll answer when it opens.
sabine | Darling! Is that you? Is this me? | Delighted. So is she. | You took off your mask? How dreadful. Put it back. | You've insulted the wrong Sabine. | Which of us was that for?
grenna | Sit a while. There's a root here just your size. | Then you've roots here too, now. | You're standing on something very old. It noticed. | Shouting never felled a tree. | Another ring. I'll outgrow you by spring.
fen | This is Bramble. Let her sniff you. Good. | Bramble's wagging. She doesn't wag. | Bramble, that one's got a rude face. | Oh, now you've done it. She's puffing up. | She's a badger. She's not going to discuss it.
morel | You look well, dear. We'll fix that in time. | Lovely. You'll make a fine patch, one day. | I can smell which bit of you goes first. | That's all right. Mushrooms have no ears. | Everyone's so cross before they soften.
hettle | Room in the huddle. Mind the little damp one. | They've gone all fuzzy. That's happy. | One of you. All by yourself. Oh, love. | You've frightened them. Now they'll clump. | Hush. You'll start them growing.
merrit | You need a pair, {name}. I'll do for now. | There. Two's better. Two's always better. | On your own? In my wood? | Shh. You'll wake both of them. | Nobody taught you to share, did they.
sola | You'd take a graft well. Good strong stem. | Bound tight. That'll hold through winter. | Cut clean, my grandmother said. | That's a dead branch. Off it comes. | Grew up on a bad rootstock, you did.
almer | Turn to your page, {name}. It's a sunny one. | Good. I've pencilled us in for victory. | It says 'frost' beside your name. | That was in last year's almanac. | I'll skip your page.
dominy | See this stone? Don't. Not yet. | Good. You're the one after me. | You're about to be last in a long line. | That's a small push. Try mine. | Shh. I'm counting how many till you.
gudrun | You never charged me to pass. I like that. | Good. Walk through. I'll hold what's left of it. | You're a gate. I can tell. | Closed, are you? We'll see. | I've had worse from hinges.
dain | You're no Ashby. That's enough for me. | Good. I'll hate them for you as well. | Is there Ashby in you? You've the ears. | I'd hate you, but there's a queue. | Nine generations of us could hold a grudge better.
eirlys | Stand where I can see both of you. | We accept. Both of us do. | Which queen did you come for? Wrong one. | She heard you too. She's nearer. | I sat back down. You will not.
wendell | Would you hold this marrow? Support the bottom. | Lovely. Walk between the rows, please. | You're standing on the radishes. | I'm sure you didn't mean that. Please say you didn't. | I can feel one of my evenings coming on.
oriel | I planted something for you. It's the good side. | Then it'll come back stronger in spring. | I've a bed ready for you. The other side. | That'll take root. You won't like the flower. | Pull at me. See what comes up.
seren | You take the stroke. My light will finish it. | Then we leave two reflections. | You've cut at the wrong one of me. | I've parried that already. In the lake. | Look behind the swing.

## forgotten
emberlyn | Stay near us. The dogs like you. | That's kind. Tea when this is done? | Please don't make them bark. | Shush now. You're upsetting Phoenix. | I'm quiet. That isn't the same as scared.
tamlin | You all right? Need a plaster? A snack? | Brilliant. Thanks. Sorry. Thanks. | Could we maybe not? No? Okay. | I'm counting to ten. I'm on eight. | Sorry you feel that way. Really. Last warning, though.
tad | Can I have your helmet for a sec? It's for a rocket. | Yes! You can press the button! | This was a washing machine. Now it's your problem. | So? I built a tank out of a sofa. | That's what the last box said before it flew.
jalena | You'll listen to me. Good. That saves time. | Exactly. That's what I said. | I'm going to say this until you agree. | No. | I heard you. You're wrong. Shall I go again?
jarek | Get behind me, {name}. That goes for everyone. | Good. Knee pads on, let's go. | You're not getting past the doormat. | I've lifted carpets heavier than you. | Say it to me. Not to them.
juleth | Wipe your feet and you can stand with me. | Good. There's a clean chair for you. | You're not coming in here like that. | I've scrubbed worse off the step. | Mind your mouth or I'll wash that too.
professor | Your posture suggests you've a plan. I've six. | A sound result. I'll repeat it. | Subject two is predictable. Write that down. | Interesting. Wrong, but interesting. | I noted that weakness ten minutes ago.
drystan | Partner work today. I'll go with you, {name}. | Good answer. Gold star. | Right. Who can tell me what they did wrong? | See me after the battle. | I've taught last lesson on a Friday. You're nothing.

## hellbreak
sol | Loser buys dinner. I'm thinking ribs. | See, this is why I bring friends! | You're the demon? I pictured taller. | I've had hangovers scarier than you. | Aw, you practised that. It shows.
ambrose | You are the fourth move. Wait for it. | Good. That was the third. | You have two moves left. I've blocked both. | Anticipated. | I'd planned for someone cleverer.
teo | Check it out, this one's got a buzzsaw! | Sick! Hold this wrench! | I've got an arm for exactly your kind of face! | Yeah? Talk to the hand. It's got rockets! | Demon took the last one. I came out ahead!
bridget | I'll cover the door. You cover the weird stuff. | Good. Plugs in, it gets loud. | I cast this one this morning. It's got your blood type. | No powers, no patience. | You talk. I load. See who's done first.
rhea | Heads down! It's on the way back! | Ha! Catch it for me next time! | Here, hold this. In your chest. | Missed me. Mine doesn't miss. Mine comes back. | I threw a car once. Think about that.
vaultmaw | You are paid up. For now. | A sound investment. | Your soul is ninety days overdue. | Interest just went up. | Shout. It goes on the bill either way.
cressida | You've signed the form? Then we're colleagues. | Excellent. I'll log that as consent. | A fresh subject. Do struggle, it helps the data. | Elevated aggression. Good. Good. | You're the control group.
harrow | Stay upwind. It knows my scent. It'll learn yours. | Good. If I turn, you know what to do. | I've tracked your kind for forty years. | Branches are itching. That's a bad sign for you. | It growls back when you do that. Not me. It.
velvetine | There's a table for you. By the stage. | Sweetheart. You're on the list. | One song, darling. Then you'll do anything. | Mm, keep that anger. It dances well. | Nobody leaves my club angry. Or at all.
gorrow | ALL ABOARD. SEAT RESERVED. | TICKET ACCEPTED. | YOU ARE ON THE TRACK. | THIS TRAIN DOES NOT STOP HERE. | COMPLAINTS AT THE TERMINUS.

## voidwar
aethurion | You may walk within the blades. They know you. | The honour guard salutes you. | Six stars died for these. You will not be the seventh. | Four thousand years, and still they shout. | Kneel or don't. The blades are the same height.
vaelkor | You will not see me. Know that I am there. | I had already agreed. Behind you. | You locked the door. I was inside. | Wrong shadow. | You felt that? No. You will.
seralyth | You ring true. That is rare. | I heard that before you said it. In turquoise. | Your future is a very short chord. | Dissonance. | I heard three endings. You lose in the kind one.
malzareth | Stand clear when the next seal goes. | Good. One less vow to keep. | I broke my own god's word. What's yours to me? | Another seal cracked. You did that. | I used to forgive. It was the first seal.
chronvel | We have fought together before. Tomorrow. | Again, then. For the first time. | You lose here. You always lose here. | You will say that nine more times. | The ring turns. You are on the underside.
vorath | Not prey. Pack. | Mm. | Meat. | Good. Angry meat. | I will wear that voice.
xyra | You breathed in some of mine. The nice ones. | We'll bloom together, then. | You've been breathing for a while now, haven't you? | Cough. Go on. | It's in the part of you that said that.
gorvax | Behind shell. | Wall says yes. | Walk into wall. | Wall heard. Wall stays. | Cracked one plate. Now two walls.
nethryx | I thought of you, and you came. | I know. I thought it with you. | That idea you just had was mine. | You didn't say that. I let you. | Look how many eyes are listening.
sythrix | I have kept nothing of you. That is respect. | Agreed. No change needed. | You have shown me one trick. I now have it. | Adapting. | Say it again. I am almost immune.
ostrag | Stand on my warm side. That's all of them. | Good. If I glow, run. | Go on, one free hit. It's an investment. | Forty-one. That's your running total. | Reactor fell on me. You're a light drizzle.
lyss | Four of these are light. Wave at the fifth. | Copy. Marking yours. | You've been painted since dawn. | You're talking to a hologram. | Which one said that? Which one's aiming?
draxon | Got you a spare part. Don't ask from where. | Good. Drone six likes you. | I'm building something out of your left half. | Haven't slept in nine years. You're not why. | Noted. Drones, take his boots.
kaela | On my wing, {name}! Try to stay on it! | Yes! Full burn! | Look up! Too slow, look behind! | Eleven groundings for less than what I'm about to do! | Catch me and say that!
orion | Stay outside this line. It's the horizon. | Good. You carry the light end. | You're about to weigh more than your ship. | Careful. That just bent. | Nothing gets out. Not even that remark.
"""
