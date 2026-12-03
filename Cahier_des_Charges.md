# IoT Companion : supervision et contrôle mobile d'objets connectés

## Contexte

La plateforme web de gestion d'objets IoT permet d'administrer un parc de capteurs et d'actionneurs en temps réel, mais les opérateurs sur le terrain et les clients n'ont pas toujours accès à un ordinateur lorsqu'une alerte critique survient ou qu'une intervention rapide est nécessaire. Une application mobile dédiée est nécessaire pour superviser le parc et piloter les équipements en mobilité.

## Objectif

Consulter en un coup d'œil l'état de santé des appareils connectés, visualiser leurs dernières données de télémétrie, recevoir et acquitter les alertes, et envoyer des commandes à distance (RPC) en toute sécurité.

## Utilisateurs

Les utilisateurs sont authentifiés sur le backend existant.

| Profil | Rôle |
|---|---|
| **Opérateur IoT** | Supervision globale du parc, diagnostic, gestion des alertes |
| **Client** | Consultation de ses propres appareils et envoi de commandes selon ses permissions |

## Source de données

API REST du backend existant (.NET / C#), sécurisée par authentification JWT (token d'accès + token de rafraîchissement), connectée à la base de données de télémétrie et au broker MQTT.

Endpoints principaux :

- Authentification et renouvellement de session
- Inventaire et état de santé
- Dernières mesures et historique
- Envoi de commandes RPC
- Liste et acquittement des alertes

## Écrans

1. Connexion
2. Tableau de bord (résumé du parc)
3. Liste des appareils (recherche et filtres)
4. Détail d'un appareil (télémétrie et commandes RPC)
5. Alertes
6. Réglages (profil, thème, déconnexion)

## Besoins fonctionnels

1. S'authentifier avec e-mail et mot de passe via l'API existante, avec stockage sécurisé du token JWT et déconnexion explicite.
2. Afficher sur le tableau de bord un résumé du parc : nombre d'appareils en ligne, hors ligne, en batterie faible et nombre d'alertes actives non acquittées.
3. Lister les appareils accessibles à l'utilisateur avec leur statut (en ligne / hors ligne), leur niveau de batterie et leur dernière mesure ; filtrer par statut ou groupe et rechercher par identifiant ou nom.
4. Consulter le détail d'un appareil : informations générales, statut de connexion, qualité du signal, niveau de batterie et historique des dernières données de télémétrie.
5. Envoyer une commande à distance (RPC) à un actionneur autorisé (ex. activer / désactiver une vanne, redémarrer un capteur) et afficher son statut d'exécution (envoyée, exécutée, échec, expirée).
6. Consulter le journal des alertes classées par sévérité (Critique, Avertissement, Sécurité, Info) et acquitter une alerte.
7. Actualiser les données par glissement vers le bas (*pull-to-refresh*) et afficher les dernières données mises en cache en cas de perte de connexion réseau.
8. Choisir le thème de l'application (clair / sombre) et consulter les informations de son compte (rôle, session) dans les réglages.

## Règles de gestion

- **Stockage sécurisé :** les identifiants et tokens JWT ne sont jamais stockés en clair. Ils sont conservés dans le stockage sécurisé du téléphone (`flutter_secure_storage`) et supprimés à la déconnexion.
- **Expiration de session :** si le token d'accès expire, l'application tente un rafraîchissement automatique. En cas d'échec (401) ou de session révoquée, l'utilisateur est redirigé vers l'écran de connexion.
- **Isolement multi-tenant et RBAC :** un Client ne voit que ses propres appareils. Un utilisateur en lecture seule ne peut pas déclencher de commande RPC.
- **Commandes critiques :** l'envoi d'une commande RPC critique (ex. coupure d'alimentation, redémarrage) demande une confirmation préalable à l'utilisateur.
- **Mode hors connexion :** les dernières valeurs connues sont affichées avec un bandeau indiquant l'horodatage de la dernière synchronisation, et les actions d'écriture (RPC, acquittement) sont désactivées.

## Maquette

La maquette présente trois écrans.

### Connexion

- Titre « IoT Companion », mention « Connexion sécurisée (JWT) »
- Champs E-mail et Mot de passe
- Bouton « Se connecter »
- Mention « Jetons chiffrés sur l'appareil »

### Appareils (après connexion)

- Barre de recherche « Rechercher un appareil… »
- Filtres : Tous, En ligne, Hors ligne
- Exemples de cartes :
  - DEV-A01 · Température · 22,4 °C
  - DEV-A02 · Humidité · 45 %
  - DEV-B01 · Vanne · Hors ligne
- Actualisation en tirant vers le bas

### Réglages (via l'onglet Réglages)

- Profil : Opérateur IoT, session JWT
- Interrupteur « Thème sombre »
- « Synchro : 14:32 · Cache hors ligne »
- Bouton « Se déconnecter »

**Barre de navigation :** Accueil · Appareils · Alertes · Réglages
