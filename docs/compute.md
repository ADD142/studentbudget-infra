# Compute — StudentBudget Cloud

Responsable : Akram EL HASSNAOUI (Application et Compute)

## 1. Ressources créées (`compute.tf`)

| Ressource | Nom | Rôle |
|---|---|---|
| Azure Container Registry (Basic) | `acrstudentbudgetprod` | Stocke l'image Docker de l'application Flask |
| App Service Plan Linux (B1) | `asp-studentbudget-prod` | Puissance de calcul partagée Web App + Function |
| Web App for Containers | `app-studentbudget-prod` | Exécute l'image Flask depuis ACR |
| Function App Python 3.12 | `func-studentbudget-prod` | Génère les rapports CSV mensuels |
| Storage Account | `ststudentbudgetfnprod` | Stockage technique du runtime Functions |
| Diagnostic setting | `diag-app-studentbudget-prod` | Envoie les journaux de la Web App vers Log Analytics |

## 2. Choix d'architecture

**Web App for Containers plutôt que Container Apps ou AKS.**
Une seule application conteneurisée, sans besoin d'orchestration : App Service
est le service le plus simple, compatible Azure for Students, avec HTTPS,
health check et intégration Application Insights natifs. AKS serait
surdimensionné et coûteux pour ce prototype.

**Function App sur le même plan B1.**
Le plan Consumption (Y1) peut avoir un quota de 0 sur certains abonnements
Azure for Students. Réutiliser le plan B1 évite ce risque et n'ajoute aucun
coût. `always_on` garantit l'exécution du déclencheur Timer.

**Aucun secret pour l'image et les données.**
- Le compte admin ACR est désactivé.
- La Web App tire l'image avec son identité managée `id-studentbudget-web-prod`
  (rôle `AcrPull`, créé dans `compute.tf`).
- L'accès aux tables et blobs de données passe par les identités managées
  (rôles `Storage Table Data Contributor`, `Storage Table Data Reader`,
  `Storage Blob Data Contributor`), via `DefaultAzureCredential` et la variable
  `AZURE_CLIENT_ID`.

**Supervision.**
La chaîne de connexion Application Insights (`monitoring.tf`) est injectée dans
la Web App et la Function. Les journaux HTTP, console et applicatifs de la Web
App sont envoyés vers le Log Analytics Workspace.

## 3. Lien avec la partie Storage

La variable `data_storage_account_name` reçoit le nom du compte de stockage des
données (tables `expenses`, `budgets` et conteneur `reports`) :

- vide (par défaut) : l'application tourne en mode démonstration, en mémoire,
  avec des données fictives ;
- renseignée : les attributions de rôles RBAC sont créées et l'application
  utilise Azure Table Storage.

Quand `storage.tf` sera fusionné, la variable pourra être remplacée par une
référence directe à la ressource de stockage.

## 4. Déploiement

Pré-requis : les attributions de rôles (`azurerm_role_assignment`) exigent
Owner ou User Access Administrator. Le `terraform apply` est donc exécuté par
l'opérateur de déploiement (propriétaire de l'abonnement).

```bash
terraform plan
terraform apply
```

Publication de l'image (build effectué dans Azure, Docker local non requis),
depuis le dépôt `studentbudget-app` :

```bash
az acr build --registry acrstudentbudgetprod --image studentbudget-web:latest .
az webapp restart --name app-studentbudget-prod --resource-group rg-studentbudget-prod
```

Vérification :

```bash
curl https://app-studentbudget-prod.azurewebsites.net/health
```

## 5. Coût estimé

| Ressource | Coût mensuel approximatif |
|---|---|
| App Service Plan B1 | ~13 € |
| ACR Basic | ~5 € |
| Storage (Functions) | < 1 € |

Le budget Azure de 30 €/mois (`governance.tf`) couvre ces ressources. Le plan
peut être supprimé après la soutenance pour économiser les crédits.
