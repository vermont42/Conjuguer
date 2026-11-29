# Sentence Redrafts for Phase 9

**For:** Josh, to approve or reword. **Written:** 2026-11-29 by Phase 9 of
[`pedagogy_fixes.md`](pedagogy_fixes.md). Each entry gives the sentence as it was and as it is now,
with the conjugation in bold. All 43 sentences and both choice items are drafts until approved, so a
debug build asks them marked as drafts and a release build does not ask them. Every one passes
`GapSentenceTests` or `ChoiceQuestionTests` and the scripts' `check`.

Two subjonctif sentences changed tense, because their verbs take a thing for a subject and no
third-person subjonctif of a first-group verb differs from its présent: `concerner` became a
conditionnel passé (its group of tenses, as a top-25 verb, allows one) and `fonctionner` a
conditionnel présent. Every other first-group verb moved to nous or vous, the only persons whose
subjonctif is not also the présent. Those forms are also the imparfait, a tense a learner is
unlikely to reach for after il faut que; D11 (d) left the 20 such sentences already there alone. `rendre` and `mourir` keep a singular person, whose subjonctif differs.

To approve all: `python3 scripts/gap_sentences.py approve --all` and
`python3 scripts/choice_questions.py approve --all`. To approve some, name their ids.

**Approved by Josh on 2026-11-29**, all 45, with both commands above.

## The subjonctif présent, told apart from the indicatif (F16, D11 (d))

- `donner.subjonctifPrésent.1`
  - was (subjonctif présent, il/elle): Je voudrais que ta mère te **donne** ce livre.  
    *I would like your mother to give you this book.*
  - now (subjonctif présent, nous): Il faut que nous **donnions** à manger au chat avant de partir.  
    *We have to feed the cat before we leave.*
- `passer.subjonctifPrésent.1`
  - was (subjonctif présent, tu): Il faut que tu **passes** par la banque.  
    *You have to stop by the bank.*
  - now (subjonctif présent, vous): Ça me ferait plaisir que vous **passiez** me voir demain.  
    *I'd love it if you came by to see me tomorrow.*
- `rendre.subjonctifPrésent.1`
  - was (subjonctif présent, ils/elles): Le prof veut que les élèves **rendent** leurs devoirs lundi.  
    *The teacher wants the students to hand in their homework on Monday.*
  - now (subjonctif présent, je): Il faut que je **rende** ce livre à la bibliothèque avant samedi.  
    *I have to take this book back to the library before Saturday.*
- `concerner.conditionnelPassé.1` (was `concerner.subjonctifPrésent.1`)
  - was (subjonctif présent, il/elle): Bien que cela ne nous **concerne** pas, nous écoutons.  
    *Although it doesn't concern us, we are listening.*
  - now (conditionnel passé, il/elle): Si cette règle avait été votée, elle **aurait concerné** tous les élèves.  
    *If this rule had been passed, it would have affected every student.*
- `assurer.subjonctifPrésent.1`
  - was (subjonctif présent, tu): Il faut que tu **assures** la sécurité des enfants.  
    *You have to ensure the children's safety.*
  - now (subjonctif présent, vous): Pendant la sortie, il faut que vous **assuriez** la sécurité des enfants.  
    *During the outing, you have to keep the children safe.*
- `souhaiter.subjonctifPrésent.1`
  - was (subjonctif présent, tu): Maman veut que tu **souhaites** bon anniversaire à ton cousin.  
    *Mom wants you to wish your cousin a happy birthday.*
  - now (subjonctif présent, nous): Il est temps que nous **souhaitions** bonne nuit à nos invités.  
    *It's time for us to say good night to our guests.*
- `constituer.subjonctifPrésent.1`
  - was (subjonctif présent, ils/elles): Il faut que ces élèves **constituent** une équipe.  
    *These students have to form a team.*
  - now (subjonctif présent, vous): Le professeur demande que vous **constituiez** des groupes de quatre.  
    *The teacher is asking you to form groups of four.*
- `lier.subjonctifPrésent.1`
  - was (subjonctif présent, tu): Il faut que tu **lies** les deux cordes ensemble.  
    *You have to tie the two ropes together.*
  - now (subjonctif présent, nous): Le guide a exigé que nous **liions** solidement les deux cordes.  
    *The guide insisted that we tie the two ropes together securely.*
- `apporter.subjonctifPrésent.1`
  - was (subjonctif présent, il/elle): Je veux qu’elle **apporte** du pain pour le dîner.  
    *I want her to bring bread for dinner.*
  - now (subjonctif présent, vous): Pour le dîner, il faudrait que vous **apportiez** du pain.  
    *For dinner, you should bring some bread.*
- `changer.subjonctifPrésent.1`
  - was (subjonctif présent, ils/elles): Bien que les temps **changent**, les traditions restent.  
    *Although times change, traditions remain.*
  - now (subjonctif présent, nous): Je propose que nous **changions** de place pour mieux voir.  
    *I suggest we switch seats so we can see better.*
- `disposer.subjonctifPrésent.1`
  - was (subjonctif présent, je): Il faut que je **dispose** de plus de temps.  
    *I need to have more time available.*
  - now (subjonctif présent, vous): Pour que vous **disposiez** de plus de temps, nous avons repoussé la date.  
    *So that you have more time, we have pushed back the date.*
- `fixer.subjonctifPrésent.1`
  - was (subjonctif présent, il/elle): Je veux que le directeur **fixe** un rendez-vous.  
    *I want the director to set an appointment.*
  - now (subjonctif présent, nous): Il est urgent que nous **fixions** une date pour la réunion.  
    *We urgently need to set a date for the meeting.*
- `préparer.subjonctifPrésent.1`
  - was (subjonctif présent, ils/elles): Il faut que les enfants **préparent** leurs sacs.  
    *The children need to get their bags ready.*
  - now (subjonctif présent, vous): Je préfère que vous **prépariez** vos sacs dès ce soir.  
    *I'd rather you pack your bags tonight.*
- `éviter.subjonctifPrésent.1`
  - was (subjonctif présent, tu): Il faut que tu **évites** le sucre le soir.  
    *You need to avoid sugar in the evening.*
  - now (subjonctif présent, nous): Il vaut mieux que nous **évitions** l’autoroute à cette heure-ci.  
    *We'd better stay off the highway at this time of day.*
- `préciser.subjonctifPrésent.1`
  - was (subjonctif présent, il/elle): Il faut que le professeur **précise** la date de l’examen.  
    *The teacher has to specify the date of the exam.*
  - now (subjonctif présent, vous): Les élèves aimeraient que vous **précisiez** la date de l’examen.  
    *The students would like you to give the exact date of the exam.*
- `limiter.subjonctifPrésent.1`
  - was (subjonctif présent, ils/elles): Il faut que les élèves **limitent** leur temps d’écran.  
    *Students have to limit their screen time.*
  - now (subjonctif présent, nous): Le médecin souhaite que nous **limitions** notre temps d’écran.  
    *The doctor wants us to cut down on our screen time.*
- `rédiger.subjonctifPrésent.1`
  - was (subjonctif présent, ils/elles): Le prof veut que les élèves **rédigent** un court texte.  
    *The teacher wants the students to write a short text.*
  - now (subjonctif présent, vous): Le professeur veut que vous **rédigiez** un court texte pour lundi.  
    *The teacher wants you to write a short text for Monday.*
- `inviter.subjonctifPrésent.1`
  - was (subjonctif présent, je): Il faut que j’**invite** Marc à la fête.  
    *I have to invite Marc to the party.*
  - now (subjonctif présent, nous): Ce serait dommage que nous n’**invitions** pas Marc à la fête.  
    *It would be a shame if we didn't ask Marc to the party.*
- `garder.subjonctifPrésent.1`
  - was (subjonctif présent, tu): Il faut que tu **gardes** ton calme.  
    *You need to keep your cool.*
  - now (subjonctif présent, vous): Quoi qu’il arrive, il faut que vous **gardiez** votre calme.  
    *Whatever happens, you need to stay calm.*
- `améliorer.subjonctifPrésent.1`
  - was (subjonctif présent, ils/elles): Il faut que les joueurs **améliorent** leur jeu d’équipe.  
    *The players need to improve their teamwork.*
  - now (subjonctif présent, nous): L’entraîneur veut que nous **améliorions** notre jeu d’équipe d’ici samedi.  
    *The coach wants us to improve our teamwork by Saturday.*
- `citer.subjonctifPrésent.1`
  - was (subjonctif présent, il/elle): Il faut que le professeur **cite** ses sources.  
    *The teacher has to cite his sources.*
  - now (subjonctif présent, vous): Le professeur exige que vous **citiez** vos sources.  
    *The teacher insists that you list your sources.*
- `tenter.subjonctifPrésent.1`
  - was (subjonctif présent, tu): Il vaut mieux que tu **tentes** ta chance.  
    *You had better try your luck.*
  - now (subjonctif présent, nous): Il vaut mieux que nous **tentions** notre chance maintenant.  
    *We had better try our luck now.*
- `contribuer.subjonctifPrésent.1`
  - was (subjonctif présent, il/elle): Il faut que chacun **contribue** au ménage.  
    *Everyone needs to help with the housework.*
  - now (subjonctif présent, nous): Il est normal que nous **contribuions** tous au ménage.  
    *It's only fair that we all help with the housework.*
- `confirmer.subjonctifPrésent.1`
  - was (subjonctif présent, je): Il faut que je **confirme** la réservation aujourd’hui.  
    *I have to confirm the reservation today.*
  - now (subjonctif présent, vous): Il faut que vous **confirmiez** la réservation avant vendredi.  
    *You need to confirm the booking before Friday.*
- `entraîner.subjonctifPrésent.1`
  - was (subjonctif présent, il/elle): Je veux que mon frère t’**entraîne** au tennis.  
    *I want my brother to train you in tennis.*
  - now (subjonctif présent, vous): Je voudrais que vous m’**entraîniez** pour le marathon.  
    *I'd like you to coach me for the marathon.*
- `impliquer.subjonctifPrésent.1`
  - was (subjonctif présent, il/elle): Je ne veux pas que ce travail **implique** trop de risques.  
    *I don't want this job to involve too many risks.*
  - now (subjonctif présent, vous): Je souhaite que vous **impliquiez** les parents dans ce projet.  
    *I want you to get the parents involved in this project.*
- `fonctionner.conditionnelPrésent.1` (was `fonctionner.subjonctifPrésent.1`)
  - was (subjonctif présent, il/elle): Je ne crois pas que cette montre **fonctionne** encore.  
    *I don't think this watch still works.*
  - now (conditionnel présent, il/elle): Si tu changeais la pile, ta montre **fonctionnerait** encore.  
    *If you changed the battery, your watch would still work.*
- `affirmer.subjonctifPrésent.1`
  - was (subjonctif présent, il/elle): Bien qu’elle **affirme** le contraire, je ne la crois pas.  
    *Although she claims the opposite, I don't believe her.*
  - now (subjonctif présent, vous): Bien que vous **affirmiez** le contraire, je ne vous crois pas.  
    *Even though you claim otherwise, I don't believe you.*
- `juger.subjonctifPrésent.1`
  - was (subjonctif présent, tu): Je veux que tu **juges** par toi-même.  
    *I want you to judge for yourself.*
  - now (subjonctif présent, nous): Avant que nous **jugions** ce film, regardons-le jusqu’au bout.  
    *Before we pass judgment on this movie, let's watch it to the end.*
- `fermer.subjonctifPrésent.1`
  - was (subjonctif présent, il/elle): Je voudrais que le magasin **ferme** plus tard.  
    *I wish the store would close later.*
  - now (subjonctif présent, vous): Il fait froid : j’aimerais que vous **fermiez** la fenêtre.  
    *It's cold; I'd like you to shut the window.*
- `quitter.subjonctifPrésent.1`
  - was (subjonctif présent, je): Ma mère m’appelle toujours avant que je **quitte** la maison.  
    *My mother always calls me before I leave the house.*
  - now (subjonctif présent, nous): Il faut que nous **quittions** la maison avant huit heures.  
    *We have to leave the house before eight.*
- `empêcher.subjonctifPrésent.1`
  - was (subjonctif présent, il/elle): Je ferme la fenêtre pour que le bruit ne t’**empêche** pas de dormir.  
    *I'm closing the window so the noise won't keep you from sleeping.*
  - now (subjonctif présent, nous): Comment voulez-vous que nous **empêchions** le chien d’aboyer ?  
    *How do you expect us to stop the dog from barking?*
- `évaluer.subjonctifPrésent.1`
  - was (subjonctif présent, ils/elles): Il faut que les élèves **évaluent** leurs propres progrès.  
    *The students need to assess their own progress.*
  - now (subjonctif présent, vous): Le professeur aimerait que vous **évaluiez** vos propres progrès.  
    *The teacher would like you to assess your own progress.*
- `mourir.subjonctifPrésent.1`
  - was (subjonctif présent, ils/elles): Arrose les plantes avant qu’elles **meurent**.  
    *Water the plants before they die.*
  - now (subjonctif présent, tu): Prends un pull : je ne veux pas que tu **meures** de froid.  
    *Take a sweater; I don't want you to freeze to death.*
- `mentionner.subjonctifPrésent.1`
  - was (subjonctif présent, il/elle): Bien qu’elle ne le **mentionne** pas, elle est inquiète.  
    *Although she doesn't mention it, she is worried.*
  - now (subjonctif présent, vous): Il est important que vous **mentionniez** vos allergies au serveur.  
    *It's important that you tell the waiter about your allergies.*

## A passé simple that was also the présent (F16)

- `dire.passéSimple.1`
  - was (passé simple, il/elle): Le roi **dit** : « Je reviendrai au printemps. »  
    *The king said, "I will return in the spring."*
  - now (passé simple, ils/elles): Les deux frères **dirent** adieu à leur mère et partirent.  
    *The two brothers said goodbye to their mother and left.*

## Unidiomatic sentences (F21)

- `exercer.imparfait.1`
  - was (imparfait, nous): Chaque matin, nous **exercions** nos doigts au piano.  
    *Every morning we exercised our fingers at the piano.*
  - now (imparfait, je): Quand j’habitais à Lyon, j’**exerçais** la médecine dans un petit cabinet.  
    *When I lived in Lyon, I practiced medicine in a small office.*
- `situer.futurSimple.1`
  - was (futur simple, nous): Demain, nous **situerons** cette histoire dans son époque.  
    *Tomorrow we will place this story in its time period.*
  - now (futur simple, vous): Au prochain cours, vous **situerez** chaque événement sur une frise chronologique.  
    *In the next class, you will place each event on a timeline.*
- `vouloir.passéComposé.1`
  - was (passé composé, il/elle): Elle **a voulu** acheter la robe rouge.  
    *She wanted to buy the red dress.*
  - now (passé composé, je): Hier, j’**ai voulu** t’appeler, mais mon téléphone ne marchait pas.  
    *Yesterday I tried to call you, but my phone wasn't working.*
- `sembler.conditionnelPrésent.1`
  - was (conditionnel présent, il/elle): Vu d’avion, le village **semblerait** minuscule.  
    *Seen from a plane, the village would look tiny.*
  - now (conditionnel présent, tu): Si tu dormais davantage, tu **semblerais** plus en forme.  
    *If you slept more, you would seem more rested.*
- `diffuser.futurSimple.1`
  - was (futur simple, vous): Vous **diffuserez** l’émission demain à vingt heures.  
    *You will broadcast the show tomorrow at eight p.m.*
  - now (futur simple, nous): Demain soir, nous **diffuserons** le concert en direct sur notre site.  
    *Tomorrow night we will stream the concert live on our website.*

## English that spelled the blank (L19), French unchanged

- `assurer.indicatifPrésent.1`
  - was (indicatif présent, je): Je vous **assure** que tout va bien.  
    *I assure you that everything is fine.*
  - now (indicatif présent, je): Je vous **assure** que tout va bien.  
    *Everything is fine, I promise you.*
- `imaginer.indicatifPrésent.1`
  - was (indicatif présent, je): J’**imagine** que tu es fatigué après ce voyage.  
    *I imagine you're tired after this trip.*
  - now (indicatif présent, je): J’**imagine** que tu es fatigué après ce voyage.  
    *I suppose you're tired after this trip.*

## Choice items given a bounding cue (F21)

The reason for each is unchanged. The old other sentence was acceptable in some readings: a habit
over a closed stretch of summers can take the passé composé, and "partaient" can set a scene.

- `partir.passéComposé.1`
  - was: ✓ Samedi dernier, mes cousines **sont parties** en vacances. · ✗ Samedi dernier, mes cousines **partaient** en vacances.  
    *Last Saturday my cousins left on vacation.*
  - now: ✓ Samedi dernier, mes cousines **sont parties** en vacances, et elles rentrent demain. · ✗ Samedi dernier, mes cousines **partaient** en vacances, et elles rentrent demain.  
    *Last Saturday my cousins left on vacation, and they're coming back tomorrow.*
- `aller.imparfait.1`
  - was: ✓ Chaque été, nous **allions** chez nos grands-parents. · ✗ Chaque été, nous **sommes allés** chez nos grands-parents.  
    *Every summer we went to our grandparents' place.*
  - now: ✓ Quand nous étions petits, nous **allions** chez nos grands-parents chaque été. · ✗ Quand nous étions petits, nous **sommes allés** chez nos grands-parents chaque été.  
    *When we were little, we went to our grandparents' place every summer.*
