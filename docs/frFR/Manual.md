# Mortoize's Realm Tools · frFR

## Démarrage

Mortoize's Realm Tools 0.3.0-alpha4 : espace ElvUI compact (900 x 560), WotLK 3.3.5a/12340 original. /mrealm ou clic gauche sur la minicarte ouvre la dernière page sans requête ; clic droit : réglages ElvUI. GM mode envoie .gm on/off ; la coche suit la réussite du serveur et ne donne aucun droit au compte. /mrealm gm ouvre les outils séparément. Le bouton de connexion vérifie serveur et modules ; relancer ensuite les actions bloquées. Result affiche la réponse et les erreurs. Choisir le module, puis sa tâche à gauche. Cible seulement si nécessaire ; noms saisis, nouvelle Class par liste. More -> Modules : détection manuelle. /mrealm botbar commande seulement les bots du groupe explicitement cochés. /mrealm help : manuel ; history/stop restent disponibles. Validation native du rendu, curseur, combat et performances distincte.

## Fonctions GM

Le catalogue couvre 709 routes natives vérifiées:665 Core et 44 enregistrements de modules. Recherche, catégories, favoris et formulaires typés donnent accès aux commandes GM. La recherche d'Items est explicite; ID/lien reste utilisable sans cache complet. Les opérations sur la sélection vérifient son identité. Pour un métier, choisissez et enseignez un rang parmi 88 Spells vérifiés, puis réglez current/max séparément. Recettes, all-crafts et unlearn sont distincts; Riding s'arrête 300. L'argent est une variation Gold/Silver/Copper. Un défaut natif de plafond bloque les dons directs aux autres joueurs et les montants personnels risqués; utilisez l'envoi postal. Le serveur décide des droits et règles.

## Playerbots et équipes

Playerbots sépare commandes, liste, équipe, outils avancés, InspectData/GearLens, invitations et comptes/bots du monde. Six profils modifiables Party 5/Raid 10/Raid 25 comptent les membres déjà présents. Vérifiez quotas de Class, rôles et Specs prévus. Chaque addclass attend une GUID/Class correspondante et une liste native récente. Une composition prévue ne prouve pas sa préparation. FastForward optionnel prépare uniquement les nouveaux bots et attend chaque fin native. Stop/timeout ne répète rien; une admission incertaine reste récupérable après un reload normal. InspectData possède inspect/cache, GearLens calcule GS/GLS séparément et RaidCooldowns optionnel possède les invitations. Aucune reprise implicite. Certains résultats des bots du monde figurent uniquement dans le journal serveur.

## FastForward

FastForward 0.3.0-alpha4 propose l’aperçu et Apply pour un personnage existant, ainsi que réservation, Status et Cancel. Lire Specs et choisir la paire rôle/Spec du serveur. Apply exige un aperçu correspondant de moins de 30 secondes. Pour un nouveau personnage, saisir le compte, choisir Class dans la liste et réserver (Administrator). Créer soi-même le personnage ; la préparation commence à sa première connexion. Aucun aperçu complet de son équipement avant cela. Le serveur recalcule le plan lors d’Apply ; un hash différent est signalé après acceptation. Les identifiants de requête survivent au rechargement. Status est manuel ; aucune répétition automatique après expiration. Cancel exige un état queued/reserved récemment confirmé. Oublier efface uniquement le suivi local. Les noms de compte et réponses complètes ne sont pas enregistrés. L’aperçu structuré affiche équipement, Talents, améliorations et caps natifs. L’horloge visible suit les 30 secondes de validité; des champs modifiés exigent un nouvel aperçu correspondant. Les caps ne prouvent pas la préparation de l’AI.

## Dungeon Master et modules

Dungeon Master sépare voyage/menu NPC du joueur et administration GM. In/Out conservent l'expédition; Leave demande sa fin selon les règles serveur. Parlez au NPC pour créer une expédition et consulter ses choix/statistiques. Un choix explicitement vérifié est envoyé une fois, avec la même GUID NPC et le même menu. Le Status global n'est pas votre état personnel. Inspect exige une sessionID; Gear analyse un personnage en ligne nommé. Une expédition active observée bloque l'équipe même après une sortie temporaire; reparlez au NPC après sa fin. Instance Tools suit seulement le dialogue Reset/VoA ouvert, avec prix et limites natifs. Treasure expose cinq commandes réelles.

## Données et récupération

Une requête native limitée est active à la fois. Succès du handler ne prouve pas l'effet; timeout reste incertain, sans répétition automatique. Stop n'annule pas les tâches acceptées. Les réglages du personnage gardent favoris, fenêtre, au plus 32 tâches FF et une récupération d'équipe. Brouillons, réponses et 100 entrées d'historique restent en RAM. Les secrets sont masqués; les réponses privées expirent après 60 secondes ou fermeture et ne sont pas exportées normalement. Un crash avant la sauvegarde WoW peut perdre la récupération. Données inspect anciennes, réponses partielles et caps ne prouvent pas la préparation d'un encounter. Les propriétaires natifs et SavedVariables externes restent respectés.
