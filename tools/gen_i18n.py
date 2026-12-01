#!/usr/bin/env python3
# Regenerates lib/core/i18n/translations.dart. Edit the FR / EN lists below, then run:
#   python3 tools/gen_i18n.py && dart format lib/core/i18n/translations.dart
import re, sys
# Source language of the app is English. FR: English text -> French.
FR = [
# modules
("Books","Livres"),("Reading list and progress","Liste de lecture et progression"),
("Journal","Journal"),("Daily notes and reflection","Notes quotidiennes et réflexion"),
("Vision & Goals","Vision et objectifs"),("Where you are heading","Où tu vas"),
("Learning","Apprentissage"),("Track study sessions","Suis tes sessions d'étude"),
("Music","Musique"),("Practice and listening sessions","Sessions de pratique et d'écoute"),
("Health","Santé"),("Sleep, exercise and food check-ins","Suivi du sommeil, du sport et de l'alimentation"),
("Quit tracker","Suivi d'arrêt"),("Days without a habit you want to stop","Jours sans l'habitude que tu veux arrêter"),
("Spiritual","Spirituel"),("Daily practices and reflection","Pratiques quotidiennes et réflexion"),
("Monthly AI recap","Bilan mensuel IA"),("A written review of your month","Un bilan écrit de ton mois"),
("Choose modules","Choisir les modules"),("Modules","Modules"),
("Only keep what is useful to you. Dashboard and Planning are always on. Switching a module off hides it; your data is kept.",
 "Ne garde que ce qui t'est utile. Le tableau de bord et le planning sont toujours actifs. Désactiver un module le masque ; tes données sont conservées."),
("Couldn't save: {0}","Échec de l'enregistrement : {0}"),
# books models
("Getting unstuck","Se débloquer"),("Understanding people","Comprendre les gens"),("Building yourself","Se construire"),
("Understanding systems","Comprendre les systèmes"),("Political theory","Théorie politique"),("Advanced strategy","Stratégie avancée"),
("Biographies","Biographies"),("To read","À lire"),("Reading","En cours"),("Finished","Terminé"),("Paused","En pause"),("Abandoned","Abandonné"),
# learning / music / vision models
("Programming","Programmation"),("Network","Réseau"),("AI","IA"),("Other","Autre"),
("Confused","Confus"),("Unclear","Flou"),("Ok","Correct"),("Good","Bien"),("Mastered","Maîtrisé"),("Level {0}","Niveau {0}"),
("Writing","Écriture"),("Production","Production"),("Listening","Écoute"),("Recording","Enregistrement"),
("3 months","3 mois"),("1 year","1 an"),("3 years","3 ans"),("5 years","5 ans"),
# lock / security
("Confirm your fingerprint to enable it","Confirme ton empreinte pour l'activer"),("Unlock Personal OS","Déverrouiller Personal OS"),
("Too many attempts. Try again in {#0}s.","Trop de tentatives. Réessaie dans {#0} s."),
("Wrong PIN. Try again in {#0}s.","Code PIN incorrect. Réessaie dans {#0} s."),
("Wrong PIN. {#0} attempt(s) left.","Code PIN incorrect. {#0} tentative(s) restante(s)."),
("Sign in with password?","Te connecter avec ton mot de passe ?"),
("This removes the PIN from this device. You can set a new one after signing in.","Cela supprime le code PIN de cet appareil. Tu pourras en définir un nouveau après la connexion."),
("Cancel","Annuler"),("Continue","Continuer"),("Enter your PIN","Saisis ton code PIN"),
("Forgot PIN? Sign in with password","PIN oublié ? Connecte-toi avec ton mot de passe"),
# login
("Connected.","Connecté."),("Can't reach this server.","Impossible de joindre ce serveur."),
("That does not look like a valid address.","Cette adresse ne semble pas valide."),
("Something went wrong. Please try again.","Une erreur est survenue. Réessaie."),
("Create your account.","Crée ton compte."),("Build your life with intention.","Construis ta vie avec intention."),
("Username","Nom d'utilisateur"),("Enter your username","Saisis ton nom d'utilisateur"),
("3–32 characters: letters, digits, _ . -","3 à 32 caractères : lettres, chiffres, _ . -"),
("Password","Mot de passe"),("Enter your password","Saisis ton mot de passe"),("At least 8 characters","Au moins 8 caractères"),
("Confirm password","Confirme le mot de passe"),("Passwords do not match","Les mots de passe ne correspondent pas"),
("What do you want to use?","Que veux-tu utiliser ?"),
("{#0} of {#1} optional modules · change anytime","{#0} modules facultatifs sur {#1} · modifiable à tout moment"),
("Create account","Créer le compte"),("Log in","Se connecter"),("I already have an account","J'ai déjà un compte"),
("Create an account","Créer un compte"),("Server","Serveur"),("Server address","Adresse du serveur"),
("Leave empty to use the default server.","Laisse vide pour utiliser le serveur par défaut."),("Save & test","Enregistrer et tester"),
# pin setup
("Too easy to guess. Pick another PIN.","Trop facile à deviner. Choisis un autre code."),
("PINs didn't match. Start again.","Les codes ne correspondent pas. Recommence."),
("Fingerprint not enabled. You can retry in More → Security.","Empreinte non activée. Tu peux réessayer dans Plus → Sécurité."),
("Confirm your PIN","Confirme ton code PIN"),("Choose a {#0}-digit PIN","Choisis un code PIN à {#0} chiffres"),
("You will use it instead of your password.","Tu l'utiliseras à la place de ton mot de passe."),
("Skip for now","Passer pour l'instant"),("Unlock with your fingerprint?","Déverrouiller avec ton empreinte ?"),
("The PIN stays available as a fallback.","Le code PIN reste disponible en secours."),
("Enable fingerprint","Activer l'empreinte"),("Not now","Pas maintenant"),
# books
("Book","Livre"),("Could not load this book.","Impossible de charger ce livre."),("Retry","Réessayer"),
("Could not update status: {0}","Impossible de mettre à jour le statut : {0}"),
("Status","Statut"),("Quotes","Citations"),("Summary","Résumé"),
("Could not add this quote: {0}","Impossible d'ajouter cette citation : {0}"),
("Could not delete this quote: {0}","Impossible de supprimer cette citation : {0}"),
("New quote","Nouvelle citation"),("Source (optional)","Source (facultatif)"),("Add quote","Ajouter la citation"),
("No quotes yet.","Aucune citation pour l'instant."),("All","Tous"),
("Could not load your books.","Impossible de charger tes livres."),
("{#0} done · {#1} reading · {#2} total","{#0} terminés · {#1} en cours · {#2} au total"),
("No books here yet.","Aucun livre ici pour l'instant."),("Title is required.","Le titre est obligatoire."),
("Could not add this book.","Impossible d'ajouter ce livre."),("Add a book","Ajouter un livre"),
("Title","Titre"),("Author","Auteur"),("Phase","Phase"),("Add book","Ajouter le livre"),
# dashboard
("Dashboard","Tableau de bord"),("Log out","Se déconnecter"),("Could not load your dashboard.","Impossible de charger ton tableau de bord."),
("Hello.","Bonjour."),
("{#0} block(s) left · {#1} completed","{#0} bloc(s) restant(s) · {#1} terminé(s)"),
("{#0} blocks left · {#1} completed","{#0} bloc(s) restant(s) · {#1} terminé(s)"),
("{#0} block left · {#1} completed","{#0} bloc(s) restant(s) · {#1} terminé(s)"),
("Streak","Série"),("Projects","Projets"),("Today's blocks","Blocs du jour"),
("Sleep","Sommeil"),("Exercise","Sport"),("Food","Alimentation"),
("CURRENT","EN COURS"),("NOW","MAINTENANT"),("No blocks scheduled for today.","Aucun bloc prévu aujourd'hui."),
("Could not save: {0}","Échec de l'enregistrement : {0}"),
# health
("Could not load today's health log.","Impossible de charger le suivi santé du jour."),
("{#0}/{#1} today","{#0}/{#1} aujourd'hui"),
("Did you get a good night's sleep?","As-tu bien dormi cette nuit ?"),("Did you move your body today?","As-tu bougé aujourd'hui ?"),
("Did you eat well today?","As-tu bien mangé aujourd'hui ?"),
# journal
("What happened today?","Que s'est-il passé aujourd'hui ?"),("What did you notice or learn?","Qu'as-tu remarqué ou appris ?"),
("What do you want for tomorrow?","Que veux-tu pour demain ?"),("Write","Écrire"),("Entries","Entrées"),
("Back to today","Retour à aujourd'hui"),("Write freely...","Écris librement..."),("{#0} characters","{#0} caractères"),
("●  Saving...","●  Enregistrement..."),("✓  Saved","✓  Enregistré"),("Could not save","Échec de l'enregistrement"),
("Could not load your journal entries.","Impossible de charger tes entrées de journal."),("No entries yet.","Aucune entrée pour l'instant."),
("{#0} chars","{#0} car."),
("Monday","lundi"),("Tuesday","mardi"),("Wednesday","mercredi"),("Thursday","jeudi"),("Friday","vendredi"),("Saturday","samedi"),("Sunday","dimanche"),
("January","janvier"),("February","février"),("March","mars"),("April","avril"),("May","mai"),("June","juin"),
("July","juillet"),("August","août"),("September","septembre"),("October","octobre"),("November","novembre"),("December","décembre"),
("Mon","Lun"),("Tue","Mar"),("Wed","Mer"),("Thu","Jeu"),("Fri","Ven"),("Sat","Sam"),("Sun","Dim"),
("Jan","janv."),("Feb","févr."),("Mar","mars"),("Apr","avr."),("Jun","juin"),("Jul","juil."),("Aug","août"),("Sep","sept."),("Oct","oct."),("Nov","nov."),("Dec","déc."),
# learning / music
("Could not load your learning sessions.","Impossible de charger tes sessions d'apprentissage."),
("{0} total · mostly {1}","{0} au total · surtout {1}"),("{0} total","{0} au total"),
("{0} total · {#1} sessions","{0} au total · {#1} session(s)"),("{0} total · {#1} session","{0} au total · {#1} session(s)"),
("No sessions logged yet.","Aucune session enregistrée pour l'instant."),
("Enter a valid duration in minutes.","Saisis une durée valide en minutes."),
("Could not add this session: {0}","Impossible d'ajouter cette session : {0}"),
("Log a session","Enregistrer une session"),("Sub-topic (optional)","Sous-thème (facultatif)"),
("Duration (minutes)","Durée (minutes)"),("Date","Date"),
("What did you work on? (optional)","Sur quoi as-tu travaillé ? (facultatif)"),("Resource (optional)","Ressource (facultatif)"),
("Level","Niveau"),("Save session","Enregistrer la session"),
("Could not load your music sessions.","Impossible de charger tes sessions de musique."),
("By type","Par type"),("Recent projects","Projets récents"),("Project (optional)","Projet (facultatif)"),("Notes (optional)","Notes (facultatif)"),
# more
("More","Plus"),("Network","Réseau"),("Send test notification","Envoyer une notification de test"),
("Send test notification sent.","Notification de test envoyée."),
("SECURITY","SÉCURITÉ"),("Change PIN","Changer le code PIN"),("Set a PIN","Définir un code PIN"),
("Fingerprint unlock","Déverrouillage par empreinte"),("Fingerprint could not be changed.","Impossible de modifier l'empreinte."),
("Lock now","Verrouiller maintenant"),("Remove PIN","Supprimer le code PIN"),("Remove PIN?","Supprimer le code PIN ?"),
("The app will open without asking for a PIN or fingerprint.","L'app s'ouvrira sans demander de code PIN ni d'empreinte."),
("Remove","Supprimer"),("Language","Langue"),("System default","Langue du téléphone"),
# quit tracker
("Archive","Archiver"),("Restore","Restaurer"),("Delete for good","Supprimer définitivement"),
("Could not load: {0}","Impossible de charger : {0}"),("I'm having a craving","J'ai une envie"),("I slipped","J'ai craqué"),
("History","Historique"),("Nothing logged yet.","Rien d'enregistré pour l'instant."),
("Delete for good?","Supprimer définitivement ?"),
("This removes the counter and all its history. It cannot be undone.","Cela supprime le compteur et tout son historique. Action irréversible."),
("Delete","Supprimer"),("day","jour"),("days","jours"),("hour","heure"),("hours","heures"),
("{0} clean","{0} sans rechute"),
("Next milestone: {#0} days · {#1} to go","Prochain jalon : {#0} jours · encore {#1}"),
("🏆 Every milestone reached","🏆 Tous les jalons atteints"),("Best run","Meilleure série"),("{#0} d","{#0} j"),
("Slips","Rechutes"),("Cravings held","Envies surmontées"),("Saved","Économisé"),("Slip","Rechute"),
("Craving held","Envie surmontée"),("Craving held · intensity {#0}/5","Envie surmontée · intensité {#0}/5"),
("Trigger: {0}","Déclencheur : {0}"),
("A craving. You are still here.","Une envie. Tu es toujours là."),
("Cravings pass, usually within minutes. Logging it counts as a win.","Les envies passent, souvent en quelques minutes. L'enregistrer compte comme une victoire."),
("Log it · I held on","Enregistrer · j'ai tenu bon"),("A slip is not the end.","Une rechute n'est pas la fin."),
("The counter restarts now, but your best run ({#0} days) and everything you built stay. If it keeps being hard to handle alone, talking to someone you trust or a professional can help.",
 "Le compteur repart maintenant, mais ta meilleure série ({#0} jours) et tout ce que tu as construit restent. Si c'est trop dur à gérer seul(e), en parler à une personne de confiance ou à un professionnel peut aider."),
("Log it and restart","Enregistrer et repartir"),("How strong? (optional)","Quelle intensité ? (facultatif)"),
("What set it off? (optional)","Qu'est-ce qui l'a déclenchée ? (facultatif)"),("Note (optional)","Note (facultatif)"),
("Add","Ajouter"),("Archived","Archivés"),("Nothing tracked yet","Rien de suivi pour l'instant"),
("Add something you want to stop. You get a counter of days without a slip, milestones, and a place to log cravings — slips included, with no judgment.",
 "Ajoute ce que tu veux arrêter. Tu obtiens un compteur de jours sans rechute, des jalons, et un endroit pour noter tes envies — rechutes comprises, sans jugement."),
("Next: {#0} days · {#1} to go","Prochain : {#0} jours · encore {#1}"),
("Give it a name.","Donne-lui un nom."),("What do you want to stop?","Que veux-tu arrêter ?"),("Name","Nom"),
("Days already clean (optional)","Jours déjà tenus (facultatif)"),("Leave empty to start counting now.","Laisse vide pour commencer à compter maintenant."),
("Cost per day (optional)","Coût par jour (facultatif)"),("To see how much you save.","Pour voir combien tu économises."),
("Start tracking","Commencer le suivi"),
# notifications / streaks
("Big streak milestones","Grands jalons de série"),("Streak milestones","Jalons de série"),
("A big celebration every 28 days of streak.","Une grande célébration tous les 28 jours de série."),
("A congratulation every 7 days of streak.","Des félicitations tous les 7 jours de série."),
("Couldn't mark \"{0}\" as done","Impossible de marquer « {0} » comme fait"),
("Open the app to validate it manually.","Ouvre l'app pour le valider à la main."),
("Block reminders","Rappels de blocs"),("Reminds you 5 minutes before each scheduled block starts.","Te rappelle 5 minutes avant le début de chaque bloc."),
("Done","Fait"),("🏆 Milestone reached","🏆 Jalon atteint"),
("One full day. This is how it starts.","Une journée complète. C'est comme ça que ça commence."),
("{#0} days. Keep going.","{#0} jours. Continue."),
("Quit tracker milestones","Jalons du suivi d'arrêt"),
("Celebrates each milestone of your quit tracker, the moment it is reached.","Célèbre chaque jalon de ton suivi d'arrêt à l'instant où il est atteint."),
("Test notification","Notification de test"),("If you can see this, notifications are working.","Si tu vois ça, les notifications fonctionnent."),
("🏆 {#0} days. Incredible.","🏆 {#0} jours. Incroyable."),("🔥 {#0}-day streak!","🔥 Série de {#0} jours !"),
("{#0} weeks without breaking the chain. This is no longer a streak, it is who you are now.","{#0} semaines sans casser la chaîne. Ce n'est plus une série, c'est devenu ce que tu es."),
("One full week of showing up. Keep going.","Une semaine complète de présence. Continue."),
("{#0} weeks in a row. The habit is real.","{#0} semaines d'affilée. L'habitude est bien installée."),
("Legend mode","Mode légende"),("Keep going","Continue"),
("Freeze used this week — it comes back on Monday.","Freeze utilisé cette semaine — il revient lundi."),
("Streak freeze ready — one missed day this week won't break your streak.","Freeze de série prêt — un jour manqué cette semaine ne cassera pas ta série."),
# schedule
("Planning","Planning"),("Today","Aujourd'hui"),("Week","Semaine"),("Edit","Modifier"),
("Tap a block to edit it. Hold and drag the handle to reorder.","Touche un bloc pour le modifier. Maintiens et fais glisser la poignée pour réordonner."),
("Add block","Ajouter un bloc"),("Copy day","Copier le jour"),("Import","Importer"),("Copy as sheet","Copier en feuille"),
("No blocks for this day.","Aucun bloc pour ce jour."),("Could not save the new order: {0}","Impossible d'enregistrer le nouvel ordre : {0}"),
("Week copied. Paste it into Google Sheets or Excel.","Semaine copiée. Colle-la dans Google Sheets ou Excel."),
("Name is required.","Le nom est obligatoire."),("End must be after start.","La fin doit être après le début."),
("Could not save changes.","Impossible d'enregistrer les modifications."),
("Delete \"{0}\"?","Supprimer « {0} » ?"),
("This block and its completion history will be removed. This cannot be undone.","Ce bloc et son historique seront supprimés. Action irréversible."),
("Could not delete the block.","Impossible de supprimer le bloc."),("New block · {0}","Nouveau bloc · {0}"),("Edit block","Modifier le bloc"),
("Description","Description"),("Start","Début"),("End","Fin"),("Save","Enregistrer"),("Delete block","Supprimer le bloc"),
("Paste some rows first.","Colle d'abord quelques lignes."),("Could not import the schedule.","Impossible d'importer le planning."),
("Import schedule","Importer un planning"),
("Copy the cells from Google Sheets / Excel (or the text of a CSV), then paste.\nColumns: Day, Start, End, Name, Description (a header row is optional).\nDay accepts Mon, Mon-Fri, Mon/Wed/Fri, Daily, Weekdays or Weekend. Times: 6:30, 18:00, 6h30 or 6:30 PM.",
 "Copie les cellules depuis Google Sheets / Excel (ou le texte d'un CSV), puis colle.\nColonnes : Day, Start, End, Name, Description (la ligne d'en-tête est facultative).\nDay accepte Mon, Mon-Fri, Mon/Wed/Fri, Daily, Weekdays ou Weekend. Heures : 6:30, 18:00, 6h30 ou 6:30 PM."),
("Paste from clipboard","Coller depuis le presse-papiers"),("Add to existing","Ajouter à l'existant"),("Replace days","Remplacer les jours"),
("Replace only affects the days present in your file. Their current blocks and completion history are deleted.","Remplacer n'affecte que les jours présents dans ton fichier. Leurs blocs actuels et leur historique sont supprimés."),
("Ready: {#0} block(s) will be created ({1}).\nThis deletes {#2} existing block(s) and their history.","Prêt : {#0} bloc(s) seront créés ({1}).\nCela supprime {#2} bloc(s) existant(s) et leur historique."),
("Ready: {#0} block(s) will be created ({1}).","Prêt : {#0} bloc(s) seront créés ({1})."),
("Preview","Aperçu"),("Import {#0} block(s)","Importer {#0} bloc(s)"),("Could not copy the day.","Impossible de copier le jour."),
("Copy {0} to…","Copier {0} vers…"),("All other days","Tous les autres jours"),("Replace existing","Remplacer l'existant"),
("Replacing deletes the selected days' current blocks together with their completion history.","Remplacer supprime les blocs actuels des jours sélectionnés ainsi que leur historique."),
("Select days","Choisis des jours"),("Copy to {#0} day(s)","Copier vers {#0} jour(s)"),
("Could not load your history.","Impossible de charger ton historique."),("day streak","jours de série"),("No history yet.","Aucun historique pour l'instant."),
("Could not load today's schedule.","Impossible de charger le planning du jour."),
("No blocks defined yet. Add some from the Edit tab.","Aucun bloc défini. Ajoutes-en depuis l'onglet Modifier."),
("Could not load the week template.","Impossible de charger le planning de la semaine."),
("Could not update this block: {0}","Impossible de mettre à jour ce bloc : {0}"),("Partial","Partiel"),("Skipped","Ignoré"),("To do","À faire"),
("Could not initialize today's blocks.","Impossible d'initialiser les blocs du jour."),
("Stats","Stats"),("Coming soon","Bientôt disponible"),
# spiritual
("Practices","Pratiques"),("Could not load today's practices.","Impossible de charger les pratiques du jour."),
("No active practices yet — add one in the Practices tab.","Aucune pratique active — ajoutes-en une dans l'onglet Pratiques."),
("Add a note for today...","Ajoute une note pour aujourd'hui..."),("Add a note","Ajouter une note"),
("Could not add this practice: {0}","Impossible d'ajouter cette pratique : {0}"),("Could not load your practices.","Impossible de charger tes pratiques."),
("No practices yet — add your first one below.","Aucune pratique — ajoute la première ci-dessous."),
("Add a practice (e.g. Méditation)","Ajouter une pratique (ex. Méditation)"),
# vision
("My vision","Ma vision"),("Goals","Objectifs"),("Could not load your vision.","Impossible de charger ta vision."),
("What are you building, and why?","Que construis-tu, et pourquoi ?"),("Write your vision...","Écris ta vision..."),
("Could not load your goals.","Impossible de charger tes objectifs."),("No goals for this horizon yet.","Aucun objectif pour cet horizon pour l'instant."),
("Add a goal for {0}","Ajouter un objectif pour {0}"),("Could not add this goal: {0}","Impossible d'ajouter cet objectif : {0}"),
# stats
("Could not load your stats.","Impossible de charger tes statistiques."),
("Current streak","Série en cours"),("Best streak","Meilleure série"),("Perfect days","Journées parfaites"),("Blocks done","Blocs terminés"),
("Last {#0} weeks","{#0} dernières semaines"),
("Your stats appear after your first days. Keep going!","Tes statistiques apparaîtront après tes premiers jours. Continue !"),
("Tap a day to see its details.","Touche un jour pour voir le détail."),
("{0} · no blocks planned","{0} · aucun bloc prévu"),("{0} · {#1}/{#2} blocks","{0} · {#1}/{#2} blocs"),
("Completion","Réussite"),("Last 7 days","7 derniers jours"),("Last 30 days","30 derniers jours"),
("By weekday","Par jour de la semaine"),("Less","Moins"),
("A perfect day means every planned block was done.","Une journée parfaite = tous les blocs prévus sont faits."),
# onboarding
("Skip","Passer"),("Next","Suivant"),("Review my week","Voir ma semaine"),("How it works","Comment ça marche"),
("Your day, in blocks","Ta journée, en blocs"),
("Your week is a set of time blocks: morning routine, focus time, exercise... We prepared a starter week for you. Make it yours in Planning → Edit, or import a schedule you already have in a spreadsheet.",
 "Ta semaine est un ensemble de blocs horaires : routine du matin, temps de concentration, sport... Nous avons préparé une semaine type pour toi. Adapte-la dans Planning → Modifier, ou importe un planning que tu as déjà dans un tableur."),
("Reminders that find you","Des rappels qui te trouvent"),
("You get a notification 5 minutes before each block, even when the app is closed. Tap Done right from the notification.",
 "Tu reçois une notification 5 minutes avant chaque bloc, même quand l'app est fermée. Appuie sur Fait directement depuis la notification."),
("Send a test notification","Envoyer une notification de test"),
("Keep your streak","Garde ta série"),
("Complete at least one block a day to grow your streak. Missed a day? One freeze per week protects it. You will celebrate every 7 days.",
 "Termine au moins un bloc par jour pour faire grandir ta série. Un jour manqué ? Un freeze par semaine la protège. Tu fêteras chaque tranche de 7 jours."),
("Make it yours","Fais-en ton app"),
("Pick what you want to use. You can change this anytime in More → Choose modules.",
 "Choisis ce que tu veux utiliser. Tu pourras changer à tout moment dans Plus → Choisir les modules."),
# offline, sign-up hints, import hint
("Offline — {#0} change(s) saved on this phone. They sync when you are back online.","Hors ligne — {#0} modification(s) enregistrée(s) sur ce téléphone. Elles seront envoyées dès le retour de la connexion."),
("Offline — showing your saved data.","Hors ligne — affichage de tes données enregistrées."),
("{#0} change(s) waiting to sync.","{#0} modification(s) en attente de synchronisation."),
("Sync now","Synchroniser"),("Saved offline","Enregistré hors ligne"),
("\"{0}\" will sync when you are back online.","« {0} » sera synchronisé dès que tu seras en ligne."),
("This server is out of date: update the API to allow sign-ups.","Ce serveur n'est pas à jour : mets l'API à jour pour autoriser les inscriptions."),
("This server does not offer sign-ups yet (the API needs an update).","Ce serveur ne propose pas encore les inscriptions (l'API doit être mise à jour)."),
("Sign-ups are by invitation only on this server.","Les inscriptions se font uniquement sur invitation sur ce serveur."),
("Sign-ups are closed on this server.","Les inscriptions sont fermées sur ce serveur."),
("Already have your schedule in a spreadsheet?","Tu as déjà ton planning dans un tableur ?"),
("Import it from Google Sheets, Excel or a CSV: copy the cells, then Edit → Import.","Importe-le depuis Google Sheets, Excel ou un CSV : copie les cellules, puis Modifier → Importer."),
("Show me","Montre-moi"),("Dismiss","Fermer"),
# books: groups, move, delete
("Unsorted","Sans catégorie"),("Organize","Organiser"),("Organize your books","Organiser tes livres"),
("Group your books your way: phases, shelves, levels...","Regroupe tes livres à ta façon : phases, étagères, niveaux..."),
("Create groups","Créer des groupes"),("Group","Groupe"),("None","Aucun"),
("Group name (e.g. Phase, Shelf, Level)","Nom des groupes (ex. Phase, Étagère, Niveau)"),
("Leave empty to show only the names.","Laisse vide pour n'afficher que les noms."),
("No groups yet. Add the first one below.","Aucun groupe pour l'instant. Ajoute le premier ci-dessous."),
("New group","Nouveau groupe"),("Rename group","Renommer le groupe"),("Add a group","Ajouter un groupe"),
("Books in a deleted group become Unsorted.","Les livres d'un groupe supprimé passent dans « Sans catégorie »."),
("Could not save the groups: {0}","Impossible d'enregistrer les groupes : {0}"),
("Move to…","Déplacer vers…"),("Delete book","Supprimer le livre"),("Delete this book?","Supprimer ce livre ?"),
("It will be removed with its quotes. This cannot be undone.","Il sera supprimé avec ses citations. Action irréversible."),
("Could not delete this book.","Impossible de supprimer ce livre."),
]
# Generic compositions: identity, but their parts get translated.
FR_COMPOSE = ["{0} · {1} · {2}","{0} · {1}","{0}, {1}","{0} {#1}","Phase {0} · {1}"]

# EN: texts whose SOURCE is French (a few app screens + API messages) -> English.
EN = [
("Janvier","January"),("Février","February"),("Mars","March"),("Avril","April"),("Mai","May"),("Juin","June"),
("Juillet","July"),("Août","August"),("Septembre","September"),("Octobre","October"),("Novembre","November"),("Décembre","December"),
("Génération du résumé en cours — le modèle relit tout ton mois, ça peut prendre quelques secondes.","Generating your summary — the model is rereading your whole month, this may take a few seconds."),
("Impossible de générer le résumé du mois.","Could not generate the monthly summary."),
("Réessayer","Retry"),("En chiffres","By the numbers"),("Blocs complétés","Completed blocks"),("Streak max","Best streak"),
("{#0}j","{#0}d"),("Santé — {#0} jours loggés","Health — {#0} days logged"),
("sommeil {#0}j · sport {#1}j · alim. {#2}j","sleep {#0}d · exercise {#1}d · food {#2}d"),
("Livres terminés","Finished books"),("En cours de lecture","Currently reading"),("Apprentissage","Learning"),("Musique","Music"),
("Pratiques spirituelles","Spiritual practices"),("Projets","Projects"),("{0} — {#1}j","{0} — {#1}d"),
("Bonjour","Good morning"),("Bon après-midi","Good afternoon"),("Bonsoir","Good evening"),
# API messages
("Identifiants incorrects.","Incorrect username or password."),("Données invalides.","Invalid data."),
("Username et mot de passe requis.","Username and password are required."),("Ce username est déjà utilisé.","This username is already taken."),
("Les inscriptions sont fermées.","Registration is closed."),
("Trop de tentatives. Réessaie dans quelques minutes.","Too many attempts. Try again in a few minutes."),
("Trop de créations de compte depuis cette adresse. Réessaie plus tard.","Too many accounts created from this address. Try again later."),
("Non authentifié — token manquant.","Not signed in — missing token."),("Utilisateur introuvable.","User not found."),
("Session introuvable.","Session not found."),("Projet introuvable.","Project not found."),("Livre introuvable.","Book not found."),
("Objectif introuvable.","Goal not found."),("Bloc introuvable.","Block not found."),("Pratique introuvable.","Practice not found."),
("Note introuvable.","Note not found."),("Entrée introuvable.","Entry not found."),("Citation introuvable.","Quote not found."),
("Jalon introuvable.","Milestone not found."),("Introuvable.","Not found."),("Aucun template actif.","No active schedule."),
("Titre requis.","Title is required."),("Nom requis.","Name is required."),("Durée requise.","Duration is required."),
("Contenu de la citation requis.","Quote text is required."),("Statut invalide.","Invalid status."),
("Aucun champ à modifier.","Nothing to update."),("Aucun bloc pour ce jour.","No blocks for this day."),
("Le jour source ne contient aucun bloc.","The source day has no blocks."),("Import limité à 500 lignes.","Import is limited to 500 rows."),
("Import invalide.","Invalid import."),("Format mois invalide (YYYY-MM).","Invalid month format (YYYY-MM)."),
("Clé API Gemini non configurée.","Gemini API key not configured."),
("Modules non pris en charge (migration manquante).","Modules are not supported yet (missing migration)."),
("Fuseau horaire non pris en charge (migration manquante).","Time zones are not supported yet (missing migration)."),
("timezone : nom IANA invalide.","timezone: invalid IANA name."),("modules : une liste est attendue.","modules: a list is expected."),
("Session expirée, reconnecte-toi.","Session expired, please sign in again."),
("Erreur réseau : impossible de contacter le serveur.","Network error: could not reach the server."),
("Route inconnue.","Unknown route."),
]
EN_COMPOSE = ["{0} · {1}"]

def check_unique(name, items):
    seen={}
    for k,v in items:
        if k in seen and seen[k]!=v: print("DUP",name,repr(k),file=sys.stderr); sys.exit(1)
        seen[k]=v
    return seen

def dq(s):  # dart single-quoted literal
    return "'" + s.replace("\\","\\\\").replace("'","\\'").replace("$","\\$").replace("\n","\\n") + "'"

def emit(name, items, compose):
    d=check_unique(name,items)
    exact=[(k,v) for k,v in d.items() if '{' not in k]
    pats=[(k,v) for k,v in d.items() if '{' in k]
    pats.sort(key=lambda kv:-len(kv[0]))          # most specific first
    out=[f"const Map<String, String> k{name}Exact = {{"]
    out+= [f"  {dq(k)}: {dq(v)}," for k,v in exact]
    out.append("};\n")
    out.append(f"/// Patterns: `{{0}}` = any text, `{{#0}}` = digits. Longest first.")
    out.append(f"const List<List<String>> k{name}Patterns = [")
    out+= [f"  [{dq(k)}, {dq(v)}]," for k,v in pats]
    out+= [f"  [{dq(c)}, {dq(c)}]," for c in compose]
    out.append("];\n")
    return "\n".join(out), len(exact), len(pats)

a,ne,np_=emit("Fr",FR,FR_COMPOSE); b,ne2,np2=emit("En",EN,EN_COMPOSE)
hdr="// GENERATED by tools/gen_i18n.py — edit the Python lists, not this file.\n// Source language of the app is English; `kFr*` translates it to French,\n// `kEn*` translates the few French source texts (recap screen, API messages).\n\n"
import os
out=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','lib','core','i18n','translations.dart')
open(out,'w').write(hdr+a+"\n"+b)
print("FR exact",ne,"patterns",np_,"| EN exact",ne2,"patterns",np2)
