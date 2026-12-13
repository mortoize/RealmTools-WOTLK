# Mortoize's Realm Tools · frFR

## Démarrage

Realm Tools 0.5.0-alpha1 fournit un espace ElvUI compact pour WotLK3.3.5a/12340. /mrealm ou l’icône bleue/dorée l’ouvre; clic droit ouvre les réglages. La connexion et les modules sont vérifiés une fois automatiquement à la connexion. GM mode envoie .gm on/off directement; le serveur confirme la case. Apply/OK exécute sans seconde confirmation.  Les noms existants sont saisis; Class d’un nouveau personnage est une liste déroulante.

## Fonctions GM

714 commandes natives vérifiées avec recherche locale, formulaires, favoris et aide ; outils Item, Level/Talent et argent protégés. La configuration de métier combine rang, Skill actuel/maximal et recettes de trainer activées par défaut. Choisissez le catalogue serveur vérifié.1477 Spells de trainer sont chargés par métier ; les prérequis inconnus sont ignorés. Le Spellbook d’un autre joueur est inaccessible. Il s’agit d’un enseignement GM. Toutes les recettes + Skill maximal est une action native séparée incluant les recettes Quest/drop/vendeur valides. Riding limité à300. SELF emploie le clic matériel sécurisé original et la preuve guid. Stop, changement de cible/formulaire/page, combat, erreur ou timeout arrêtent les étapes suivantes sans répétition ; les résultats partiels restent. La cible précédente nécessite un clic séparé. Summon/Appear vers soi est bloqué. Les résultats s’adaptent au contenu et montrent la réponse native exacte ; les erreurs restent dans leur espace. RBAC natif conservé.

## Playerbots et équipes

Playerbots sépare commandes, liste, équipe, outils avancés, InspectData/GearLens, invitations et comptes/bots du monde. Six profils modifiables Party 5/Raid 10/Raid 25 comptent les membres déjà présents. Vérifiez quotas de Class, rôles et Specs prévus. Chaque addclass attend une GUID/Class correspondante et une liste native récente. Une composition prévue ne prouve pas sa préparation. FastForward optionnel prépare uniquement les nouveaux bots et attend chaque fin native. Stop/timeout ne répète rien; une admission incertaine reste récupérable après un reload normal. InspectData possède inspect/cache, GearLens calcule GS/GLS séparément et RaidCooldowns optionnel possède les invitations. Aucune reprise implicite. Certains résultats des bots du monde figurent uniquement dans le journal serveur.

## FastForward

FastForward 0.5.0-alpha1 : nom existant ou personnage propre, Level/équipement/Spec puis Apply. Pour un nouveau personnage, compte/Class/Spec puis Prepare ; créez-le vous-même, sa première connexion compatible lance la préparation. Les réservations n’expirent pas. Une liste unifiée lit automatiquement tous les états à l’ouverture (fraîcheur30s), filtres serveur personnage/état/Class/compte/origine,20 lignes par page. Cancel/Retry/Restore actualisent Status au besoin puis envoient une seule opération identifiée. Aucun changement répété après timeout. Les anciennes réservations expirées attendent Restore explicite. UTC, révision, essais et historique paginé sont conservés.32 suivis locaux maximum ; rapprochement des requêtes non confirmées par ID exact, Forget ne supprime que le suivi local. Les nouveaux bots gardent Preview/GUID.

## Dungeon Master et modules

Dungeon Master sépare Expédition, Roguelike, session actuelle, NPC/records et Administration. Chef, Party5/Raid10/Raid25 et Normal/Heroic/Mythic. Profil vérifié non temps réel :6 plages de difficulté nommées,9 thèmes et aléatoire0 ; ID personnalisés explicites. Le tier progresse séparément, seuils Affix3/7/10. Status donne des totaux globaux, pas de liste ni preuve de configuration. In/Out conserve la session, Leave termine votre expédition ; Inspect/End d’une autre session exige son ID exact. La dernière observation n’est pas un état en direct. NPC/records exige le dialogue ouvert et le même GUID/menu. Suppression du Cooldown pour tous les membres du groupe en ligne, sinon soi-même. Aucun changement GM automatique. Instance Tools suit les prix NPC ; Treasure propose5 commandes.

## Données et récupération

Les réglages par personnage et le journal FF du compte (32 entrées maximum) restent séparés. Noms de compte, commandes/réponses et100 lignes d’historique restent en RAM. Les schémas futurs et conflits sont préservés. Reload/déconnexion sauvegarde; un plantage peut perdre les données non sauvegardées. Stop n’annule pas une opération envoyée. Résultats privés effacés après60s ou fermeture. Aucune SavedVariables étrangère n’est modifiée. Le rendu natif, combat et résultats réels exigent une validation distincte.
