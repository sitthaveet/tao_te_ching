#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Generate assets/content.json for the Tao Te Ching app.

Holds the Simplified Chinese text and a simple, easy-to-read English
translation for all 81 chapters, then writes valid JSON.
"""

import json
import os

# Each entry: (chapter_number, chinese_content, english_translation)
CHAPTERS = [
    (
        1,
        "道可道，非常道。名可名，非常名。无名天地之始，有名万物之母。故常无欲，以观其妙；常有欲，以观其徼。此两者同出而异名，同谓之玄。玄之又玄，众妙之门。",
        "The Tao that can be told is not the real Tao. The name that can be named is not the real name. What has no name is the beginning of heaven and earth; what has a name is the mother of all things. So look with no desire, and you see the mystery; look with desire, and you see its surface. These two come from the same source but have different names. This oneness is deep and dark — the doorway to all understanding.",
    ),
    (
        2,
        "天下皆知美之为美，斯恶已；皆知善之为善，斯不善已。故有无相生，难易相成，长短相形，高下相倾，音声相和，前后相随。是以圣人处无为之事，行不言之教；万物作焉而不辞，生而不有，为而不恃，功成而弗居。夫唯弗居，是以不去。",
        "When everyone knows what beauty is, ugliness already exists. When everyone knows what good is, evil already exists. So being and non-being give rise to each other; easy and hard complete each other; long and short shape each other; high and low lean on each other; sound and voice echo each other; before and after follow each other. So the wise one acts without effort and teaches without words. All things arise, and it lets them. It gives life but does not own; it acts but does not hold. When the work is done, it does not stay. Because it does not stay, it is never lost.",
    ),
    (
        3,
        "不尚贤，使民不争；不贵难得之货，使民不为盗；不见可欲，使民心不乱。是以圣人之治，虚其心，实其腹，弱其志，强其骨。常使民无知无欲，使夫智者不敢为也。为无为，则无不治。",
        "Do not praise the gifted, so the people will not compete. Do not treasure hard-to-get goods, so the people will not steal. Do not show what people desire, so their hearts will not be confused. So the wise one rules by emptying the mind and filling the belly, by weakening ambition and strengthening the bones. Keep the people simple and free of desire, so the clever ones dare not act. Acting without effort, all is governed.",
    ),
    (
        4,
        "道冲，而用之或不盈。渊兮似万物之宗。挫其锐，解其纷，和其光，同其尘。湛兮似或存。吾不知谁之子，象帝之先。",
        "The Tao is empty, yet its use is never exhausted. Deep, it is the source of all things. It blunts the sharp, untangles the tangled, softens the light, and joins with the dust. Clear, it seems to remain. I do not know whose child it is — it seems to have been here before the Lord.",
    ),
    (
        5,
        "天地不仁，以万物为刍狗；圣人不仁，以百姓为刍狗。天地之间，其犹橐籥乎？虚而不屈，动而愈出。多言数穷，不如守中。",
        "Heaven and earth are not kind; they treat all things as straw dogs. The wise one is not kind; they treat all people as straw dogs. Between heaven and earth is like a bellows — empty yet never exhausted; the more it moves, the more it gives. Too many words run out. Better to keep to the center.",
    ),
    (
        6,
        "谷神不死，是谓玄牝。玄牝之门，是谓天地根。绵绵若存，用之不勤。",
        "The valley spirit never dies — this is the dark mother. The gate of the dark mother is the root of heaven and earth. It flows on, barely there, and is never used up.",
    ),
    (
        7,
        "天长地久。天地所以能长且久者，以其不自生，故能长生。是以圣人后其身而身先，外其身而身存。非以其无私邪？故能成其私。",
        "Heaven is long and earth is lasting. What makes them long and lasting is that they do not live for themselves, so they can live long. So the wise one puts themself behind and so comes first; sets themself aside and so is preserved. Is it not because they have no self-interest that their own interest is fulfilled?",
    ),
    (
        8,
        "上善若水。水善利万物而不争，处众人之所恶，故几于道。居善地，心善渊，与善仁，言善信，政善治，事善能，动善时。夫唯不争，故无尤。",
        "The highest good is like water. Water benefits all things and does not compete; it dwells in places people dislike, so it is close to the Tao. In dwelling, be near the ground; in heart, be deep; in giving, be kind; in speech, be truthful; in ruling, be orderly; in work, be capable; in action, be timely. Because it does not compete, it has no fault.",
    ),
    (
        9,
        "持而盈之，不如其已。揣而锐之，不可长保。金玉满堂，莫之能守。富贵而骄，自遗其咎。功遂身退，天之道也。",
        "Hold and fill it — better to stop. Sharpen and polish it — it cannot be kept for long. Fill the house with gold and jade — no one can keep it. Rich and proud — you bring trouble on yourself. When the work is done, step back. This is the way of heaven.",
    ),
    (
        10,
        "载营魄抱一，能无离乎？专气致柔，能婴儿乎？涤除玄览，能无疵乎？爱民治国，能无为乎？天门开阖，能为雌乎？明白四达，能无知乎？生之畜之。生而不有，为而不恃，长而不宰，是谓玄德。",
        "Can you keep the spirit and the body together and never part? Can you make the breath soft, like a newborn child? Can you wash the inner vision clean of every flaw? Can you love the people and rule without force? Can the gate of heaven open and close like the female? Can you understand all things and not rely on knowledge? Give life and nurture it. Give life but do not own; act but do not hold; guide but do not control. This is the hidden power of the Tao.",
    ),
    (
        11,
        "三十辐共一毂，当其无，有车之用。埏埴以为器，当其无，有器之用。凿户牖以为室，当其无，有室之用。故有之以为利，无之以为用。",
        "Thirty spokes meet in one hub. It is the empty space in the center that makes the wheel useful. You shape clay to make a vessel, but it is the empty space inside that makes the vessel useful. You cut doors and windows to make a room, but it is the empty space inside that makes the room useful. So what is there gives the benefit, but what is not there makes it useful.",
    ),
    (
        12,
        "五色令人目盲，五音令人耳聋，五味令人口爽，驰骋畋猎令人心发狂，难得之货令人行妨。是以圣人为腹不为目，故去彼取此。",
        "Five colors blind the eye. Five tones deafen the ear. Five tastes dull the mouth. Racing and hunting drive the heart wild. Hard-to-get goods harm one's conduct. So the wise one cares for the belly, not the eye, and lets go of that to keep this.",
    ),
    (
        13,
        "宠辱若惊，贵大患若身。何谓宠辱若惊？宠为下，得之若惊，失之若惊，是谓宠辱若惊。何谓贵大患若身？吾所以有大患者，为吾有身，及吾无身，吾有何患？故贵以身为天下，若可寄天下；爱以身为天下，若可托天下。",
        "Favor and disgrace both startle. The greatest worry is the self. Why do favor and disgrace startle? To win favor is on high, yet getting it startles and losing it startles. That is why favor and disgrace startle. Why is the self the greatest worry? Because I have worries only because I have a self. If I had no self, what would I worry about? So one who treasures the self as the whole world may be entrusted with the world; one who loves the self as the whole world may be given the world.",
    ),
    (
        14,
        "视之不见名曰夷，听之不闻名曰希，搏之不得名曰微。此三者不可致诘，故混而为一。其上不皦，其下不昧，绳绳兮不可名，复归于无物。是谓无状之状，无物之象，是谓惚恍。迎之不见其首，随之不见其后。执古之道，以御今之有，能知古始，是谓道纪。",
        "Look at it and you do not see it — call it the invisible. Listen to it and you do not hear it — call it the inaudible. Touch it and you do not grasp it — call it the intangible. These three cannot be separated; they are one. Above, it is not bright; below, it is not dark. It is endless and cannot be named, returning to nothing. This is the form of the formless, the image of nothing — vague and dark. Meet it and you cannot see its head; follow it and you cannot see its back. Hold the old Tao to rule the present, and you can know the ancient beginning. This is the thread of the Tao.",
    ),
    (
        15,
        "古之善为士者，微妙玄通，深不可识。夫唯不可识，故强为之容：豫兮若冬涉川；犹兮若畏四邻；俨兮其若客；涣兮若冰之将释；敦兮其若朴；旷兮其若谷；混兮其若浊；孰能浊以止，静之徐清？孰能安以久，动之徐生？保此道者不欲盈。夫唯不盈，故能蔽而新成。",
        "The wise masters of old were subtle, mysterious, and deep, beyond comprehension. Because they cannot be understood, I only describe them vaguely: cautious, like one crossing a frozen stream; watchful, like one aware of neighbors; courteous, like a guest; yielding, like ice about to melt; plain, like unworked wood; open, like a valley; mingled, like muddy water. Who can make muddy water still, letting it slowly clear? Who can stir the still and let it slowly come alive? One who keeps the Tao does not want to be full. Because not full, one is worn yet made new.",
    ),
    (
        16,
        "致虚极，守静笃。万物并作，吾以观复。夫物芸芸，各复归其根。归根曰静，复命曰常。知常曰明。不知常，妄作凶。知常容，容乃公，公乃王，王乃天，天乃道，道乃久，没身不殆。",
        "Attain to the utmost emptiness; hold to the deepest stillness. All things arise, and I watch them return. Every thing flourishes and returns to its root. Returning to the root is stillness; returning to life's course is constancy. To know constancy is clarity. Not to know constancy brings chaos and harm. Knowing constancy, one becomes broad; broad, one becomes just; just, one becomes whole; whole, one becomes heaven; heaven, one becomes Tao; Tao, one becomes lasting — and to the end of life one is safe.",
    ),
    (
        17,
        "太上，下知有之；其次，亲而誉之；其次，畏之；其次，侮之。信不足焉，有不信焉。悠兮贵言。功成事遂，百姓皆谓我自然。",
        "The highest rulers — the people barely know they exist. The next — the people love and praise them. The next — the people fear them. The worst — the people despise them. When trust is lacking, there is no trust. The best are quiet and value their words. When the work is done and things are complete, the people say, \"We did this ourselves.\"",
    ),
    (
        18,
        "大道废，有仁义；智慧出，有大伪；六亲不和，有孝慈；国家昏乱，有忠臣。",
        "When the great Tao is lost, there is benevolence and righteousness. When cleverness appears, there is great hypocrisy. When six relatives do not live in harmony, there is filial piety and love. When the state is in chaos, there are loyal ministers.",
    ),
    (
        19,
        "绝圣弃智，民利百倍；绝仁弃义，民复孝慈；绝巧弃利，盗贼无有。此三者以为文不足，故令有所属：见素抱朴，少私寡欲。",
        "Abandon the sage and the clever, and the people gain a hundredfold. Abandon benevolence and righteousness, and the people return to love and filial piety. Abandon craft and profit, and thieves and robbers disappear. These three are not enough as rules, so give the people these to hold: be plain and simple, hold the unworked wood, reduce self-interest and desires.",
    ),
    (
        20,
        "绝学无忧。唯之与阿，相去几何？善之与恶，相去若何？人之所畏，不可不畏。荒兮其未央哉！众人熙熙，如享太牢，如春登台。我独泊兮其未兆，如婴儿之未孩；傫傫兮若无所归。众人皆有余，而我独若遗。我愚人之心也哉，沌沌兮。俗人昭昭，我独昏昏；俗人察察，我独闷闷。澹兮其若海，飂兮若无止。众人皆有以，而我独顽且鄙。我独异于人，而贵食母。",
        "Give up learning, and you have no worries. How much difference is there between yes and yeah? How much difference between good and evil? What people fear, I must also fear. Ah, the emptiness is endless! The crowd is merry, as at a great feast, as climbing a tower in spring. I alone stay calm and unmoved, like a child who has not yet smiled. Drifting, I have nowhere to return. The crowd has more than enough; I alone am left out. I have the heart of a fool — so dim. The crowd is bright; I alone am dark. The crowd is precise; I alone am dull. Open like the sea, I never stop. The crowd all have a use; I alone am stubborn and lowly. I differ from others; I value the mother of all.",
    ),
    (
        21,
        "孔德之容，惟道是从。道之为物，惟恍惟惚。惚兮恍兮，其中有象；恍兮惚兮，其中有物。窈兮冥兮，其中有精；其精甚真，其中有信。自古及今，其名不去，以阅众甫。吾何以知众甫之状哉？以此。",
        "The form of great virtue follows only the Tao. The Tao as a thing is vague and dark. Dark and vague, yet there is a form in it. Vague and dark, yet there is a thing in it. Deep and dim, yet there is a seed in it. The seed is most real; there is truth in it. From ancient times to now, its name never fades, and by it we see the beginning of all things. How do I know the beginning of all things? By this.",
    ),
    (
        22,
        "曲则全，枉则直，洼则盈，敝则新，少则得，多则惑。是以圣人抱一为天下式。不自见，故明；不自是，故彰；不自伐，故有功；不自矜，故长。夫唯不争，故天下莫能与之争。古之所谓曲则全者，岂虚言哉？诚全而归之。",
        "Bend and you will be whole. Twist and you will be straight. Be low and you will be full. Be worn and you will be new. Have little and you will gain. Have much and you will be confused. So the wise one embraces the One as the pattern of the world. Not showing themself, they are seen; not asserting themself, they are clear; not boasting, they have merit; not being proud, they lead. Because they do not compete, no one in the world can compete with them. Is not the old saying, \"bend and be whole,\" truly true? Surely, being whole, all returns to them.",
    ),
    (
        23,
        "希言自然。故飘风不终朝，骤雨不终日。孰为此者？天地。天地尚不能久，而况于人乎？故从事于道者，道者同于道，德者同于德，失者同于失。同于道者，道亦乐得之；同于德者，德亦乐得之；同于失者，失亦乐得之。信不足焉，有不信焉。",
        "Few words come naturally. A whirlwind does not last a morning; a torrential rain does not last a day. Who makes these? Heaven and earth. If even heaven and earth cannot make things last, how can people? So one who follows the Tao is joined with the Tao; one who follows virtue is joined with virtue; one who follows loss is joined with loss. To the Tao, the Tao gladly comes; to virtue, virtue gladly comes; to loss, loss gladly comes. When trust is lacking, there is no trust.",
    ),
    (
        24,
        "企者不立，跨者不行。自见者不明，自是者不彰，自伐者无功，自矜者不长。其在道也，曰余食赘行。物或恶之，故有道者不处。",
        "One who stands on tiptoe does not stand long. One who takes big strides does not go far. What shows itself is not seen; what asserts itself is not clear; what boasts has no merit; what is proud does not last. In the way of the Tao, these are like leftovers and bad habits, hated by all. So one who has the Tao does not dwell in them.",
    ),
    (
        25,
        "有物混成，先天地生。寂兮寥兮，独立而不改，周行而不殆，可以为天地母。吾不知其名，字之曰道，强为之名曰大。大曰逝，逝曰远，远曰反。故道大，天大，地大，人亦大。域中有四大，而人居其一焉。人法地，地法天，天法道，道法自然。",
        "There is a thing formed from confusion, born before heaven and earth. Still and empty, it stands alone and does not change; it moves in circles and does not fail. It may be the mother of heaven and earth. I do not know its name; I call it the Tao. If forced to name it, I call it the Great. The Great moves on; moving on it goes far; going far it returns. So the Tao is great, heaven is great, earth is great, and people are great. There are four great things in the world, and people are one of them. People follow the earth; the earth follows heaven; heaven follows the Tao; the Tao follows what is natural.",
    ),
    (
        26,
        "重为轻根，静为躁君。是以圣人终日行不离辎重。虽有荣观，燕处超然。奈何万乘之主，而以身轻天下？轻则失根，躁则失君。",
        "The heavy is the root of the light; stillness is the master of motion. So the wise one travels all day without leaving the heavy supply. Though there are fine sights, they rest above them. How can a great lord make light of the whole world by caring for self? To be light is to lose the root; to be restless is to lose mastery.",
    ),
    (
        27,
        "善行无辙迹，善言无瑕谪，善数不用筹策，善闭无关楗而不可开，善结无绳约而不可解。是以圣人常善救人，故无弃人；常善救物，故无弃物。是谓袭明。故善人者，不善人之师；不善人者，善人之资。不贵其师，不爱其资，虽智大迷，是谓要妙。",
        "Good walking leaves no tracks. Good speech has no flaws to be found. Good counting uses no counters. Good closing needs no lock, yet cannot be opened. Good tying needs no rope, yet cannot be undone. So the wise one always saves people and never abandons anyone; always saves things and never abandons anything. This is called following the light. So the good person is the teacher of the not-good; the not-good person is the material of the good. One who does not honor the teacher and does not love the material, though clever, is greatly confused. This is the secret essence.",
    ),
    (
        28,
        "知其雄，守其雌，为天下溪。为天下溪，常德不离，复归于婴儿。知其白，守其黑，为天下式。为天下式，常德不忒，复归于无极。知其荣，守其辱，为天下谷。为天下谷，常德乃足，复归于朴。朴散则为器，圣人用之则为官长。故大制不割。",
        "Know the male, keep the female, and be the stream of the world. Being the stream of the world, constant virtue is never lost, and you return to the newborn child. Know the white, keep the black, and be the pattern of the world. Being the pattern of the world, constant virtue is never wrong, and you return to the infinite. Know glory, keep disgrace, and be the valley of the world. Being the valley of the world, constant virtue suffices, and you return to the plain wood. When the plain wood is cut, it becomes vessels. The wise one uses them and becomes the leader of all. So the great making does not cut.",
    ),
    (
        29,
        "将欲取天下而为之，吾见其不得已。天下神器，不可为也。为者败之，执者失之。故物或行或随，或嘘或吹，或强或羸，或挫或隳。是以圣人去甚，去奢，去泰。",
        "One who would take the world and shape it — I see they will not succeed. The world is a sacred thing; do not shape it. One who shapes it ruins it; one who holds it loses it. So things sometimes lead and sometimes follow, sometimes are breathed on and sometimes blow; sometimes are strong and sometimes weak; sometimes are piled and sometimes fall. So the wise one lets go of excess, extravagance, and ease.",
    ),
    (
        30,
        "以道佐人主者，不以兵强天下。其事好还。师之所处，荆棘生焉。大军之后，必有凶年。善有果而已，不敢以取强。果而勿矜，果而勿伐，果而勿骄，果而不得已，果而勿强。物壮则老，是谓不道，不道早已。",
        "One who helps a ruler with the Tao does not use force to dominate the world, for such force turns back on you. Where armies have camped, thorns grow. After a great war, come years of famine. A good result is enough; do not dare to take strength. Get the result but do not boast; get it but do not brag; get it but do not be proud; get it because you must; get it but do not use force. When things grow strong, they grow old. This is against the Tao, and what is against the Tao soon ends.",
    ),
    (
        31,
        "夫佳兵者，不祥之器，物或恶之，故有道者不处。君子居则贵左，用兵则贵右。兵者不祥之器，非君子之器，不得已而用之，恬淡为上。胜而不美，而美之者，是乐杀人。夫乐杀人者，则不可以得志于天下矣。吉事尚左，凶事尚右。偏将军居左，上将军居右，言以丧礼处之。杀人之众，以哀悲泣之；战胜，以丧礼处之。",
        "Sharp weapons are unhappy tools; all things hate them, so one who has the Tao does not use them. A gentleman at home honors the left; at war honors the right. Weapons are unhappy tools, not the tools of a gentleman. When it is unavoidable, one uses them and then holds peace above all. Victory is not beautiful; to call it beautiful is to delight in killing. One who delights in killing cannot succeed in the world. Good affairs use the left; bad affairs use the right. The lower general stands on the left; the upper general stands on the right — that is, they are treated as in a funeral. When many have been killed, weep over them with sorrow. When a battle is won, treat it as a funeral.",
    ),
    (
        32,
        "道常无名，朴虽小，天下莫能臣。侯王若能守之，万物将自宾。天地相合，以降甘露，民莫之令而自均。始制有名，名亦既有，夫亦将知止，知止可以不殆。譬道之在天下，犹川谷之于江海。",
        "The Tao is forever nameless. Its plainness is small, yet no one under heaven dares to command it. If lords and kings could hold it, all things would come to them as guests. Heaven and earth unite to send down sweet dew; no one commands it, and yet it falls evenly on all. When making began, there were names. Once names existed, one must know to stop; knowing to stop, one is safe. The Tao in the world is like rivers and valleys flowing into the sea.",
    ),
    (
        33,
        "知人者智，自知者明。胜人者有力，自胜者强。知足者富，强行者有志。不失其所者久，死而不亡者寿。",
        "Knowing others is wisdom; knowing yourself is enlightenment. Conquering others is power; conquering yourself is strength. Knowing you have enough is wealth. Pushing on is resolve. One who does not lose their place endures. One who dies but is not forgotten lives long.",
    ),
    (
        34,
        "大道泛兮，其可左右。万物恃之而生而不辞，功成不名有。衣养万物而不为主，常无欲，可名于小；万物归焉而不为主，可名为大。以其终不自为大，故能成其大。",
        "The great Tao flows everywhere, to the left and the right. All things depend on it for life, and it does not refuse them. Its work is done, and it claims no credit. It clothes and nourishes all things but does not rule them. With no desire, it may be called small. All things return to it, and it does not rule them; it may be called great. Because it never makes itself great, it accomplishes greatness.",
    ),
    (
        35,
        "执大象，天下往。往而不害，安平太。乐与饵，过客止。道之出口，淡乎其无味。视之不足见，听之不足闻，用之不足既。",
        "Hold the great image, and the whole world comes to you. It comes and is unharmed — safe, peaceful, and calm. Music and food make the traveler stop, but when the Tao is spoken of, it is bland and without flavor. Look at it, and you cannot see it; listen, and you cannot hear it; use it, and you cannot use it up.",
    ),
    (
        36,
        "将欲歙之，必固张之；将欲弱之，必固强之；将欲废之，必固兴之；将欲夺之，必固与之。是谓微明。柔弱胜刚强。鱼不可脱于渊，国之利器不可以示人。",
        "To shrink it, you must first expand it. To weaken it, you must first strengthen it. To discard it, you must first raise it. To take it, you must first give it. This is called subtle wisdom. The soft and weak overcome the hard and strong. Fish should not leave the deep water; the sharp tools of the state must not be shown to the people.",
    ),
    (
        37,
        "道常无为而无不为。侯王若能守之，万物将自化。化而欲作，吾将镇之以无名之朴。无名之朴，夫亦将无欲。不欲以静，天下将自定。",
        "The Tao does nothing, yet nothing is left undone. If lords and kings could hold it, all things would transform themselves. When they transform and stir with desire, I would calm them with the nameless plain. The nameless plain makes them without desire. Without desire and still, the world settles itself.",
    ),
    (
        38,
        "上德不德，是以有德；下德不失德，是以无德。上德无为而无以为；下德为之而有以为。上仁为之而无以为；上义为之而有以为。上礼为之而莫之应，则攘臂而扔之。故失道而后德，失德而后仁，失仁而后义，失义而后礼。夫礼者，忠信之薄，而乱之首。前识者，道之华，而愚之始。是以大丈夫处其厚，不居其薄；处其实，不居其华。故去彼取此。",
        "The highest virtue does not think of being virtuous, so it truly is virtue. The lowest virtue tries not to lose virtue, so it is not virtue. Highest virtue does nothing and has no aim. Lowest virtue does things and has aims. Highest benevolence does things and has no aim. Highest righteousness does things and has aims. Highest propriety does things, and when no one responds, it rolls up its sleeves and forces them. So when the Tao is lost, there is virtue; when virtue is lost, there is benevolence; when benevolence is lost, there is righteousness; when righteousness is lost, there is propriety. Propriety is the thin edge of loyalty and trust, and the beginning of disorder. Foreknowledge is the flower of the Tao and the start of folly. So the great person dwells in the thick, not the thin; stays in the solid, not the flowery. So they let go of that and keep this.",
    ),
    (
        39,
        "昔之得一者：天得一以清，地得一以宁，神得一以灵，谷得一以盈，万物得一以生，侯王得一以为天下贞。其致之也，天无以清将恐裂，地无以宁将恐废，神无以灵将恐歇，谷无以盈将恐竭，万物无以生将恐灭，侯王无以贵高将恐蹶。故贵以贱为本，高以下为基。是以侯王自称孤、寡、不谷。此非以贱为本邪？非乎？故致数誉无誉。不欲琭琭如玉，珞珞如石。",
        "In the past, those who got the One: heaven got the One and became clear; earth got the One and became still; the spirits got the One and became divine; the valley got the One and became full; all things got the One and came to life; lords and kings got the One and became the standard of the world. This is what brought it about. Without the clear, heaven would crack; without the still, earth would fall; without the divine, spirits would fade; without the full, the valley would run dry; without life, all things would die; without honor, lords and kings would fall. So the noble has the lowly as root; the high has the low as base. That is why lords and kings call themselves \"lonely,\" \"poor,\" and \"unworthy.\" Is this not taking the lowly as root? Yes. So to seek many honors is to have no honor. Do not wish to shine like jade; be solid like stone.",
    ),
    (
        40,
        "反者道之动，弱者道之用。天下万物生于有，有生于无。",
        "Returning is the movement of the Tao; yielding is the use of the Tao. All things in the world are born of being, and being is born of non-being.",
    ),
    (
        41,
        "上士闻道，勤而行之；中士闻道，若存若亡；下士闻道，大笑之。不笑不足以为道。故建言有之：明道若昧，进道若退，夷道若颣，上德若谷，大白若辱，广德若不足，建德若偷，质真若渝，大方无隅，大器晚成，大音希声，大象无形，道隐无名。夫唯道，善贷且成。",
        "When the highest hear of the Tao, they eagerly walk it. When the mid-level hear of it, they half believe and half doubt. When the lowest hear of it, they laugh out loud. Without that laughter, it would not be the Tao. So the old saying goes: the bright Tao looks dark; the advancing Tao looks retreating; the level Tao looks rough; the highest virtue looks like a valley; the purest white looks stained; abundant virtue looks lacking; firm virtue looks shiftless; real truth looks changed; the great square has no corners; the great vessel is finished last; the great sound is barely heard; the great image has no form. The Tao is hidden and nameless. Only the Tao gives well and completes.",
    ),
    (
        42,
        "道生一，一生二，二生三，三生万物。万物负阴而抱阳，冲气以为和。人之所恶，唯孤、寡、不谷，而王公以为称。故物或损之而益，或益之而损。人之所教，我亦教之。强梁者不得其死，吾将以为教父。",
        "The Tao gives birth to the One. The One gives birth to Two. The Two gives birth to Three. The Three gives birth to all things. All things carry yin and embrace yang, and the breath of nothing blends them into harmony. What people dislike are \"lonely,\" \"poor,\" and \"unworthy,\" yet lords and kings use them as names. So things are sometimes diminished and then increased, sometimes increased and then diminished. What people teach, I also teach. The violent and stubborn do not die naturally. I take this as the foundation of my teaching.",
    ),
    (
        43,
        "天下之至柔，驰骋天下之至坚。无有入无间，吾是以知无为之有益。不言之教，无为之益，天下希及之。",
        "The softest thing in the world rushes over the hardest. The bodiless enters where there is no gap. By this I know the benefit of doing nothing. The teaching without words, the benefit of doing nothing — few in the world can match this.",
    ),
    (
        44,
        "名与身孰亲？身与货孰多？得与亡孰病？甚爱必大费，多藏必厚亡。故知足不辱，知止不殆，可以长久。",
        "Your name or your body — which is closer? Your body or your goods — which is more? To gain or to lose — which is worse? Great love costs greatly; much hoarding brings much loss. So knowing enough, you are not disgraced; knowing when to stop, you are not in danger, and you can last long.",
    ),
    (
        45,
        "大成若缺，其用不弊。大盈若冲，其用不穷。大直若屈，大巧若拙，大辩若讷。躁胜寒，静胜热。清静为天下正。",
        "Great completion looks lacking, yet its use is never worn. Great fullness looks empty, yet its use never runs out. Great straightness looks bent; great skill looks clumsy; great eloquence sounds stammering. Movement overcomes cold; stillness overcomes heat. Clean and still, one sets the world right.",
    ),
    (
        46,
        "天下有道，却走马以粪；天下无道，戎马生于郊。祸莫大于不知足，咎莫大于欲得。故知足之足，常足矣。",
        "When the world has the Tao, the war horses are let go to plow. When the world has no Tao, war horses are bred at the border. There is no greater disaster than not knowing enough, and no greater fault than wanting more. So knowing enough is always enough.",
    ),
    (
        47,
        "不出户，知天下；不窥牖，见天道。其出弥远，其知弥少。是以圣人不行而知，不见而明，不为而成。",
        "Without going out the door, one knows the world. Without looking through the window, one sees the way of heaven. The farther one goes, the less one knows. So the wise one knows without traveling, sees without looking, and completes without doing.",
    ),
    (
        48,
        "为学日益，为道日损。损之又损，以至于无为。无为而无不为。取天下常以无事，及其有事，不足以取天下。",
        "In learning, one gains daily. In the Tao, one loses daily. Lose and lose again, until one reaches doing nothing. Doing nothing, nothing is left undone. To win the world, always be free of busyness. When you are busy, you cannot win the world.",
    ),
    (
        49,
        "圣人无常心，以百姓心为心。善者，吾善之；不善者，吾亦善之，德善。信者，吾信之；不信者，吾亦信之，德信。圣人在天下，歙歙焉为天下浑其心。百姓皆注其耳目，圣人皆孩之。",
        "The wise one has no fixed mind; it takes the hearts of the people as its own. To the good, I am good. To the not-good, I am also good — this is goodness of virtue. To the truthful, I am true. To the untruthful, I am also true — this is truth of virtue. The wise one is in the world, blending their heart with the many. The people fix their eyes and ears on them, and the wise one treats all as children.",
    ),
    (
        50,
        "出生入死。生之徒十有三，死之徒十有三，人之生动之死地亦十有三。夫何故？以其生生之厚。盖闻善摄生者，陆行不遇兕虎，入军不被甲兵。兕无所投其角，虎无所措其爪，兵无所容其刃。夫何故？以其无死地。",
        "People come out of life and go into death. About three in ten live a full life; about three in ten die young; about three in ten, moving through life, rush toward death. Why? Because they cling hard to life. But I hear that one who knows how to live walks the land without meeting rhino or tiger, and enters battle without armor or weapon. The rhino finds no place to thrust its horn, the tiger no place to plant its claws, the weapon no place to put its blade. Why? Because there is no place in them for death.",
    ),
    (
        51,
        "道生之，德畜之，物形之，势成之。是以万物莫不尊道而贵德。道之尊，德之贵，夫莫之命而常自然。故道生之，德畜之，长之育之，亭之毒之，养之覆之。生而不有，为而不恃，长而不宰，是谓玄德。",
        "The Tao gives them life; virtue nurtures them; things shape them; circumstances complete them. So all things honor the Tao and value virtue. That the Tao is honored and virtue is valued — no one commands it; it is always natural. So the Tao gives life, virtue nurtures, raises and feeds, forms and ripens, nourishes and protects. Giving life but not owning; acting but not holding; raising but not ruling — this is the hidden virtue.",
    ),
    (
        52,
        "天下有始，以为天下母。既得其母，以知其子；既知其子，复守其母，没身不殆。塞其兑，闭其门，终身不勤。开其兑，济其事，终身不救。见小曰明，守柔曰强。用其光，复归其明，无遗身殃，是为袭常。",
        "The world has a beginning, and it is the mother of the world. Once you have the mother, you know the child. Once you know the child, keep to the mother, and to the end of life you are safe. Block the openings and shut the gate, and to the end of life you are not exhausted. Open the openings and busy yourself with matters, and to the end of life you are beyond help. Seeing the small is clarity; keeping the soft is strength. Use the light and return to its brightness; do not bring calamity upon yourself. This is called following the constant.",
    ),
    (
        53,
        "使我介然有知，行于大道，唯施是畏。大道甚夷，而民好径。朝甚除，田甚芜，仓甚虚，服文彩，带利剑，厌饮食，财货有余，是谓盗夸。非道也哉！",
        "If I had even a little understanding, I would walk the great road, and my only fear would be to wander off. The great road is very level, but the people love the side paths. The court is very tidy, the fields are very overgrown, the granaries are very empty. They wear fine clothes, carry sharp swords, gorge on food and drink, and have wealth to spare. This is called leading a robbery. It is not the Tao!",
    ),
    (
        54,
        "善建者不拔，善抱者不脱，子孙以祭祀不辍。修之于身，其德乃真；修之于家，其德乃余；修之于乡，其德乃长；修之于国，其德乃丰；修之于天下，其德乃普。故以身观身，以家观家，以乡观乡，以国观国，以天下观天下。吾何以知天下然哉？以此。",
        "What is well built cannot be uprooted; what is well held cannot be taken away. The descendants sacrifice to it without end. Cultivate it in yourself, and your virtue is real. Cultivate it in the family, and virtue overflows. Cultivate it in the village, and virtue grows long. Cultivate it in the state, and virtue is abundant. Cultivate it in the world, and virtue is universal. So observe yourself through yourself; observe the family through the family; observe the village through the village; observe the state through the state; observe the world through the world. How do I know the world is thus? By this.",
    ),
    (
        55,
        "含德之厚，比于赤子。毒虫不螫，猛兽不据，攫鸟不搏。骨弱筋柔而握固。未知牝牡之合而脧作，精之至也。终日号而不嗄，和之至也。知和曰常，知常曰明。益生曰祥，心使气曰强。物壮则老，谓之不道，不道早已。",
        "One rich in virtue is like a newborn child. Poisonous creatures do not sting it; wild beasts do not attack it; birds of prey do not strike it. Its bones are soft and its sinews weak, yet its grip is firm. It does not yet know the union of male and female, yet it is fully alive — the very peak of essence. It wails all day without becoming hoarse — the very peak of harmony. To know harmony is constancy; to know constancy is clarity. To help life is good fortune; to let the mind drive the breath is force. When things grow strong, they grow old. This is not the Tao, and what is not the Tao soon ends.",
    ),
    (
        56,
        "知者不言，言者不知。塞其兑，闭其门，挫其锐，解其纷，和其光，同其尘，是谓玄同。故不可得而亲，不可得而疏；不可得而利，不可得而害；不可得而贵，不可得而贱。故为天下贵。",
        "One who knows does not speak; one who speaks does not know. Block the openings, shut the gate, blunt the sharp, untangle the tangled, soften the light, join with the dust. This is called the dark union. So you cannot be close or distant from them; cannot be reached by gain or harm; cannot be made honored or lowly. Therefore they are the most honored in the world.",
    ),
    (
        57,
        "以正治国，以奇用兵，以无事取天下。吾何以知其然哉？以此。天下多忌讳，而民弥贫；人多利器，国家滋昏；人多伎巧，奇物滋起；法令滋彰，盗贼多有。故圣人云：我无为而民自化，我好静而民自正，我无事而民自富，我无欲而民自朴。",
        "Rule the state with straightforwardness; use surprise in war; win the world by having nothing to do. How do I know this is so? By this. The more taboos there are in the world, the poorer the people. The more sharp tools the people have, the more disorder in the state. The more cleverness and craft, the more strange things arise. The more laws are proclaimed, the more thieves and robbers appear. So the wise one says: I do nothing, and the people transform themselves. I love quiet, and the people set themselves right. I do nothing, and the people become rich. I have no desire, and the people become simple.",
    ),
    (
        58,
        "其政闷闷，其民淳淳；其政察察，其民缺缺。祸兮福之所倚，福兮祸之所伏。孰知其极？其无正。正复为奇，善复为妖。人之迷，其日固久。是以圣人方而不割，廉而不刿，直而不肆，光而不耀。",
        "When the rule is dim and quiet, the people are simple and honest. When the rule is sharp and exact, the people are shifty and lacking. Misfortune is what good fortune leans on; good fortune is what misfortune hides in. Who knows where it ends? There is no final answer. The right turns into the strange; the good turns into the monstrous. People have been confused for a long time. So the wise one is square but not cutting, edged but not wounding, straight but not wild, bright but not blinding.",
    ),
    (
        59,
        "治人事天莫若啬。夫唯啬，是谓早服。早服谓之重积德，重积德则无不克，无不克则莫知其极，莫知其极可以有国，有国之母可以长久。是谓深根固柢，长生久视之道。",
        "In ruling people and serving heaven, nothing is like being frugal. Only by frugality do you prepare in advance. Preparing in advance means deeply storing virtue. Storing virtue deeply, nothing is not overcome. Nothing not overcome, no one knows your limits. With unknown limits, you can hold a state. Having the mother of the state, you can last long. This is called the deep root and firm base, the way of long life and lasting sight.",
    ),
    (
        60,
        "治大国若烹小鲜。以道莅天下，其鬼不神。非其鬼不神，其神不伤人。非其神不伤人，圣人亦不伤人。夫两不相伤，故德交归焉。",
        "Ruling a great state is like cooking a small fish — do not disturb it. When you face the world with the Tao, the ghosts lose their power. Not that ghosts have no power, but their power does not harm people. Not that their power does not harm, but the wise one also does not harm. When both do not harm, virtue comes home to all.",
    ),
    (
        61,
        "大国者下流，天下之交，天下之牝。牝常以静胜牡，以静为下。故大国以下小国，则取小国；小国以下大国，则取大国。故或下以取，或下而取。大国不过欲兼畜人，小国不过欲入事人。夫两者各得其所欲，大者宜为下。",
        "A great state is like the lowland where the world's waters meet — the female of the world. The female always overcomes the male by stillness, and by being still she is low. So a great state lowers itself to the small state and wins it; a small state lowers itself to the great state and is won. So one is low to win, one is low and is won. A great state wants only to shelter and keep people; a small state wants only to serve people. When both get what they want, the great state should be the one to lower itself.",
    ),
    (
        62,
        "道者万物之奥，善人之宝，不善人之所保。美言可以市尊，美行可以加人。人之不善，何弃之有？故立天子，置三公，虽有拱璧以先驷马，不如坐进此道。古之所以贵此道者何？不曰求以得，有罪以免邪？故为天下贵。",
        "The Tao is the shelter of all things, the treasure of the good, and the refuge of the not-good. Fine words can buy honor; fine deeds can lift people above others. When people are not good, why should they be cast away? So even when the emperor is set up and the three ministers are appointed, though they are given precious jade and a team of horses, it is better to sit and offer this Tao. Why did the ancients treasure this Tao? Is it not because seeking it you can get what you want, and having sinned you can be freed? Therefore it is the most honored thing in the world.",
    ),
    (
        63,
        "为无为，事无事，味无味。大小多少，报怨以德。图难于其易，为大于其细。天下难事必作于易，天下大事必作于细。是以圣人终不为大，故能成其大。夫轻诺必寡信，多易必多难。是以圣人犹难之，故终无难矣。",
        "Do what is not doing; act on what is not acting; taste what is not tasted. Make the small great and the few many. Repay hatred with virtue. Do the difficult while it is easy; do the great while it is small. The hard things of the world begin as easy things; the great things of the world begin as small things. So the wise one never tries to be great, and so accomplishes greatness. Easy promises make for little trust; too much ease makes for much difficulty. So the wise one regards everything as difficult, and so is never faced with difficulty.",
    ),
    (
        64,
        "其安易持，其未兆易谋，其脆易泮，其微易散。为之于未有，治之于未乱。合抱之木，生于毫末；九层之台，起于累土；千里之行，始于足下。为者败之，执者失之。是以圣人无为故无败，无执故无失。民之从事，常于几成而败之。慎终如始，则无败事。是以圣人欲不欲，不贵难得之货；学不学，复众人之所过。以辅万物之自然，而不敢为。",
        "What is still is easy to hold; what is not yet begun is easy to plan; what is brittle is easy to break; what is small is easy to scatter. Deal with it before it exists; set things right before they fall into disorder. A tree that fills a man's arms grows from a tiny sprout. A terrace nine stories high rises from a basket of earth. A journey of a thousand miles begins under one's foot. One who makes ruins it; one who holds loses it. So the wise one, not acting, does not ruin; not holding, does not lose. When people do things, they often fail when close to success. Be as careful at the end as at the start, and you will not fail. So the wise one desires what is not desired and does not value hard-to-get goods; learns what is not learned and turns back to what the many have passed by. Helping all things to be natural, they dare not act.",
    ),
    (
        65,
        "古之善为道者，非以明民，将以愚之。民之难治，以其智多。故以智治国，国之贼；不以智治国，国之福。知此两者亦稽式。常知稽式，是谓玄德。玄德深矣远矣，与物反矣，然后乃至大顺。",
        "The ancient ones who practiced the Tao did not use it to make the people clever, but to keep them simple. The people are hard to rule because they have too much cleverness. So ruling the state with cleverness is a curse to the state; ruling without cleverness is the state's blessing. Knowing these two is also a rule. Always knowing this rule is called the hidden virtue. The hidden virtue is deep and far; it departs from things and reverses, and then all is in great accord.",
    ),
    (
        66,
        "江海所以能为百谷王者，以其善下之，故能为百谷王。是以欲上民，必以言下之；欲先民，必以身后之。是以圣人处上而民不重，处前而民不害。是以天下乐推而不厌。以其不争，故天下莫能与之争。",
        "The rivers and seas are kings of a hundred valleys because they know how to be low. That is how they can be their king. So to lead the people, you must speak to them from below; to go before them, you must place yourself behind them. So the wise one stands above, and the people do not feel the weight; stands before, and the people are not harmed. So the world is happy to raise them up and never tires of them. Because they do not compete, no one in the world can compete with them.",
    ),
    (
        67,
        "天下皆谓我道大，似不肖。夫唯大，故似不肖。若肖，久矣其细也夫！我有三宝，持而保之：一曰慈，二曰俭，三曰不敢为天下先。慈故能勇；俭故能广；不敢为天下先，故能成器长。今舍慈且勇，舍俭且广，舍后且先，死矣！夫慈，以战则胜，以守则固。天将救之，以慈卫之。",
        "All the world says my Tao is great, yet it seems like nothing. Just because it is great, it seems like nothing. If it seemed like something, it would have become small long ago. I hold three treasures and keep them: the first is compassion, the second is frugality, the third is not daring to be first in the world. Compassion makes one brave; frugality makes one generous; not daring to be first makes one the leader of all things. But to leave compassion and be brave, to leave frugality and be generous, to leave the rear and go first — that is death. With compassion, in war you conquer, in defense you stand firm. Heaven will save you and guard you with compassion.",
    ),
    (
        68,
        "善为士者不武，善战者不怒，善胜敌者不与，善用人者为之下。是谓不争之德，是谓用人之力，是谓配天古之极。",
        "A good soldier is not warlike; a good fighter does not get angry; a good conqueror does not fight; a good leader stays below others. This is the virtue of not competing, the strength of using others, the match of heaven, and the pinnacle of the ancients.",
    ),
    (
        69,
        "用兵有言：吾不敢为主而为客，不敢进寸而退尺。是谓行无行，攘无臂，扔无敌，执无兵。祸莫大于轻敌，轻敌几丧吾宝。故抗兵相若，哀者胜矣。",
        "The soldiers say: I dare not be the host; I will be the guest. I dare not advance an inch; I will retreat a foot. This is called marching without marching, rolling up sleeves without an arm, facing no enemy, holding no weapon. There is no greater disaster than making light of the enemy. Making light of the enemy nearly loses my treasure. So when two armies are equal, the one that is sorrowful wins.",
    ),
    (
        70,
        "吾言甚易知，甚易行。天下莫能知，莫能行。言有宗，事有君。夫唯无知，是以不我知。知我者希，则我者贵。是以圣人被褐而怀玉。",
        "My words are very easy to know and very easy to do. Yet no one in the world can know them, and no one can do them. Words have a source; deeds have a master. Because people do not understand this, they do not understand me. Those who understand me are few; those who follow me are honored. So the wise one wears coarse cloth and holds jade in the heart.",
    ),
    (
        71,
        "知不知，上；不知知，病。夫唯病病，是以不病。圣人不病，以其病病，是以不病。",
        "To know that you do not know is the highest. To not know yet think you know is a sickness. Only by treating this sickness as a sickness can you be free of it. The wise one is free of the sickness because they treat it as a sickness.",
    ),
    (
        72,
        "民不畏威，则大威至。无狎其所居，无厌其所生。夫唯不厌，是以不厌。是以圣人自知不自见，自爱不自贵。故去彼取此。",
        "When the people do not fear authority, then great authority comes. Do not crowd their homes; do not despise their lives. Only by not despising them will they not be despised. So the wise one knows themself but does not show themself; loves themself but does not exalt themself. So they let go of that and keep this.",
    ),
    (
        73,
        "勇于敢则杀，勇于不敢则活。此两者或利或害。天之所恶，孰知其故？是以圣人犹难之。天之道，不争而善胜，不言而善应，不召而自来，繟然而善谋。天网恢恢，疏而不失。",
        "Daring to act boldly leads to death; daring not to act leads to life. These two are sometimes profitable and sometimes harmful. What heaven hates — who knows why? Even the wise one sees this as difficult. The way of heaven does not compete, yet is good at winning; does not speak, yet is good at answering; does not call, yet things come on their own; is laid back, yet good at planning. Heaven's net is wide; its mesh is loose, yet nothing slips through.",
    ),
    (
        74,
        "民不畏死，奈何以死惧之？若使民常畏死，而为奇者，吾得执而杀之，孰敢？常有司杀者杀。夫代司杀者杀，是谓代大匠斫。夫代大匠斫者，希有不伤其手矣。",
        "If the people do not fear death, how can you frighten them with death? If the people always feared death, then I could seize the wrongdoer and kill him, and who would dare? But there is always the master of killing who kills. To take the place of the master of killing and kill is like cutting in place of the great carpenter. One who cuts in place of the great carpenter rarely escapes cutting their own hand.",
    ),
    (
        75,
        "民之饥，以其上食税之多，是以饥。民之难治，以其上之有为，是以难治。民之轻死，以其上求生之厚，是以轻死。夫唯无以生为者，是贤于贵生。",
        "The people are hungry because their rulers eat up too much in taxes. That is why they are hungry. The people are hard to rule because their rulers do too much. That is why they are hard to rule. The people make light of death because their rulers cling too hard to life. That is why they make light of death. Only one who does not make life the all-important thing is better than one who treasures life.",
    ),
    (
        76,
        "人之生也柔弱，其死也坚强。草木之生也柔脆，其死也枯槁。故坚强者死之徒，柔弱者生之徒。是以兵强则灭，木强则折。强大处下，柔弱处上。",
        "People are born soft and supple; when dead, they are hard and stiff. Plants are born tender and pliant; when dead, they are dry and brittle. So the hard and strong are the comrades of death; the soft and weak are the comrades of life. Therefore when an army is strong, it is destroyed; when a tree is strong, it is cut down. The strong and great stay below; the soft and weak stay above.",
    ),
    (
        77,
        "天之道，其犹张弓与？高者抑之，下者举之，有余者损之，不足者补之。天之道，损有余而补不足。人之道则不然，损不足以奉有余。孰能有余以奉天下？唯有道者。是以圣人为而不恃，功成而不处，其不欲见贤。",
        "The way of heaven is like drawing a bow: it lowers what is high and raises what is low; it takes from those with too much and gives to those with too little. The way of heaven takes from the abundant and adds to the lacking. The way of people is not so: it takes from the lacking to serve the abundant. Who can have abundance and offer it to the world? Only one who has the Tao. So the wise one acts but does not hold; completes the work but does not stay; they never wish to show their excellence.",
    ),
    (
        78,
        "天下莫柔弱于水，而攻坚强者莫之能胜，以其无以易之。弱之胜强，柔之胜刚，天下莫不知，莫能行。是以圣人云：受国之垢，是谓社稷主；受国不祥，是为天下王。正言若反。",
        "Nothing in the world is softer or weaker than water, yet nothing is better at wearing down the hard and strong, because nothing can change it. The weak overcomes the strong; the soft overcomes the hard. No one in the world does not know this, yet no one can practice it. So the wise one says: to bear the disgrace of the state is to be the lord of the land; to bear the misfortune of the state is to be the king of the world. True words sound like their opposite.",
    ),
    (
        79,
        "和大怨，必有余怨，安可以为善？是以圣人执左契而不责于人。有德司契，无德司彻。天道无亲，常与善人。",
        "Even if you settle a great grudge, there will be resentment left. How can this be good? So the wise one holds the left half of the agreement and does not demand from others. One with virtue keeps the tally; one without virtue keeps the tax collector. The way of heaven is without favorites; it always sides with the good.",
    ),
    (
        80,
        "小国寡民。使有什伯之器而不用，使民重死而不远徙。虽有舟舆，无所乘之；虽有甲兵，无所陈之。使民复结绳而用之。甘其食，美其服，安其居，乐其俗。邻国相望，鸡犬之声相闻，民至老死不相往来。",
        "Let the state be small and the people few. Let there be many tools but let them go unused. Let the people value life and not move far. Though there are boats and wagons, let there be no need to ride them. Though there are armor and weapons, let there be no use to show them. Let the people return to the knotting of cords. Let them find sweetness in their food, beauty in their clothes, comfort in their homes, and joy in their customs. The neighboring states look over at one another, and the sounds of chickens and dogs are heard, yet the people grow old and die without going back and forth.",
    ),
    (
        81,
        "信言不美，美言不信。善者不辩，辩者不善。知者不博，博者不知。圣人不积，既以为人己愈有，既以与人己愈多。天之道，利而不害；圣人之道，为而不争。",
        "True words are not beautiful; beautiful words are not true. The good do not argue; those who argue are not good. The wise are not broad; the broad are not wise. The wise one does not hoard. The more they do for others, the more they have; the more they give to others, the more they gain. The way of heaven benefits and does not harm. The way of the wise one acts and does not compete.",
    ),
]


def build():
    chapters = [
        {
            "chapter": number,
            "chinese_content": chinese,
            "english_translation": english,
        }
        for (number, chinese, english) in CHAPTERS
    ]

    data = {
        "title": "Tao Te Ching",
        "version": 1,
        "chapters": chapters,
    }

    out_path = os.path.join(
        os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
        "assets",
        "content.json",
    )
    with open(out_path, "w", encoding="utf-8") as fh:
        json.dump(data, fh, ensure_ascii=False, indent=2)
        fh.write("\n")
    return out_path, len(chapters)


if __name__ == "__main__":
    path, count = build()
    print(f"Wrote {count} chapters to {path}")
