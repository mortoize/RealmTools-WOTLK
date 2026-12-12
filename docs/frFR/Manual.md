# Mortoize's Realm Tools · frFR

## Démarrage

Realm Tools 0.4.0-alpha3 fournit un espace ElvUI compact pour WotLK3.3.5a/12340. /mrealm ou l’icône bleue/dorée l’ouvre; clic droit ouvre les réglages. La connexion et les modules sont vérifiés une fois automatiquement à la connexion. GM mode envoie .gm on/off directement; le serveur confirme la case. Apply/OK exécute sans seconde confirmation.  Les noms existants sont saisis; Class d’un nouveau personnage est une liste déroulante.

## Fonctions GM

Le catalogue couvre 714 routes natives vérifiées:665 Core et 49 enregistrements de modules. Recherche, catégories, favoris et formulaires typés donnent accès aux commandes GM. La recherche d'Items est explicite; ID/lien reste utilisable sans cache complet. Les opérations sur la sélection vérifient son identité. Pour un métier, choisissez et enseignez un rang parmi 88 Spells vérifiés, puis réglez current/max séparément. Recettes, all-crafts et unlearn sont distincts; Riding s'arrête 300. L'argent est une variation Gold/Silver/Copper. Un défaut natif de plafond bloque les dons directs aux autres joueurs et les montants personnels risqués; utilisez l'envoi postal. Le serveur décide des droits et règles. SELF sélectionne votre personnage avec un bouton sécurisé du client original, vérifie la cible serveur via guid puis envoie la commande originale une fois. Ne changez pas de cible pendant ce temps. Le retour à la cible précédente nécessite un clic distinct. Sans modification du serveur, hors combat.

## Playerbots et équipes

Playerbots sépare commandes, liste, équipe, outils avancés, InspectData/GearLens, invitations et comptes/bots du monde. Six profils modifiables Party 5/Raid 10/Raid 25 comptent les membres déjà présents. Vérifiez quotas de Class, rôles et Specs prévus. Chaque addclass attend une GUID/Class correspondante et une liste native récente. Une composition prévue ne prouve pas sa préparation. FastForward optionnel prépare uniquement les nouveaux bots et attend chaque fin native. Stop/timeout ne répète rien; une admission incertaine reste récupérable après un reload normal. InspectData possède inspect/cache, GearLens calcule GS/GLS séparément et RaidCooldowns optionnel possède les invitations. Aucune reprise implicite. Certains résultats des bots du monde figurent uniquement dans le journal serveur.

## FastForward

FastForward 0.4.0-alpha3: FastForward : saisissez un nom existant ou votre personnage, choisissez Level/équipement/Spec puis Apply. Class est déterminée localement ou automatiquement ; Spec fixe le rôle. Preview reste facultatif. Nouveau personnage : compte, Class/Spec puis Prepare ; vous créez le personnage et sa première connexion compatible lance la préparation. Les réservations sont permanentes. La liste serveur filtre compte/personnage/Class/état/origine,20 tâches par page, actualisation manuelle et détails séparés. Status affiche révision, tentatives, utilisation, cibles manquantes et heures UTC. Historique paginé avec signalement des anciennes données incomplètes. Cancel/Retry/Restore exigent les indicateurs récents du serveur, qui vérifie les droits. operationID unique ; après timeout, lecture Status seulement, sans répétition des modifications. Restore explicite pour les anciennes réservations expirées. Suivi local séparé,32 entrées maximum ; Forget ne supprime que ce suivi. Les contrôles internes Preview/GUID des nouveaux bots restent actifs.

## Dungeon Master et modules

Dungeon Master sépare voyage/menu NPC du joueur et administration GM. In/Out conservent l'expédition; Leave demande sa fin selon les règles serveur. Parlez au NPC pour créer une expédition et consulter ses choix/statistiques. Un choix explicitement vérifié est envoyé une fois, avec la même GUID NPC et le même menu. Le Status global n'est pas votre état personnel. Inspect exige une sessionID; Gear analyse un personnage en ligne nommé. Une expédition active observée bloque l'équipe même après une sortie temporaire; reparlez au NPC après sa fin. Instance Tools suit seulement le dialogue Reset/VoA ouvert, avec prix et limites natifs. Treasure expose cinq commandes réelles.

## Données et récupération

Les réglages par personnage et le journal FF du compte (32 entrées maximum) restent séparés. Noms de compte, commandes/réponses et100 lignes d’historique restent en RAM. Les schémas futurs et conflits sont préservés. Reload/déconnexion sauvegarde; un plantage peut perdre les données non sauvegardées. Stop n’annule pas une opération envoyée. Résultats privés effacés après60s ou fermeture. Aucune SavedVariables étrangère n’est modifiée. Le rendu natif, combat et résultats réels exigent une validation distincte.
