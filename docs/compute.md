# Compute — StudentBudget Cloud


## 1. Ressources créées

| Ressource | Nom | Rôle |
|---|---|---|
| Azure Container Registry (Basic) | `acrstudentbudgetprod` | Stockage des deux images Docker |
| Container Apps Environment | `cae-studentbudget-prod` | Environnement de calcul partagé |
| Azure Container App | `app-studentbudget-prod` | Exécution de l'application Flask |
| Azure Container Apps Job | `job-studentbudget-prod` | Génération des rapports CSV mensuels |

Le compte `ststudentbudgetfnprod`, initialement prévu pour Azure Functions, reste provisionné mais n'est plus utilisé par les composants de calcul.

## 2. Choix d'architecture

### Architecture initiale et contraintes

L'architecture initiale reposait sur Azure App Service et Azure Functions, avec un plan Linux B1 partagé.

Le déploiement a échoué en raison des restrictions de quotas de l'abonnement Azure for Students. Le quota disponible pour le plan B1 était nul. La demande d'augmentation du quota n'a pas abouti automatiquement.

L'équipe a donc adopté Azure Container Apps et Azure Container Apps Job avec le profil Consumption.

### Azure Container Apps

L'application Flask est exécutée dans un conteneur Docker avec Gunicorn.

- CPU : 0,5 vCPU.
- Mémoire : 1 Gio.
- Nombre minimal de réplicas : 0.
- Nombre maximal de réplicas : 2.
- Port du conteneur : 8000.
- Point d'entrée public HTTPS.
- Sondes de santé sur `/health`.

La mise à l'échelle automatique permet d'adapter les ressources à la charge et de limiter les coûts pendant les périodes d'inactivité.

### Azure Container Apps Job

Le job génère automatiquement un rapport CSV pour le mois précédent.

- CPU : 0,5 vCPU.
- Mémoire : 1 Gio.
- Déclenchement : `0 6 1 * *`.
- Exécution programmée le premier jour de chaque mois à 06 h 00 UTC.
- Durée maximale d'exécution : 300 secondes.
- Une nouvelle tentative autorisée en cas d'échec.

Le job peut également être déclenché manuellement.

### Alternatives

Azure Kubernetes Service (AKS) a été écarté en raison de sa complexité pour un prototype de cette taille.

Azure Container Apps permet de conserver une architecture conteneurisée sans administrer directement un cluster Kubernetes.

## 3. Sécurité et accès au stockage

Les deux composants utilisent des identités managées distinctes.

| Identité | Rôle RBAC | Utilisation |
|---|---|---|
| `id-studentbudget-web-prod` | AcrPull | Récupération de l'image Docker |
| `id-studentbudget-web-prod` | Storage Table Data Contributor | Lecture et écriture des dépenses et budgets |
| `id-studentbudget-web-prod` | Key Vault Secrets User | Récupération du secret Flask |
| `id-studentbudget-function-prod` | AcrPull | Récupération de l'image du job |
| `id-studentbudget-function-prod` | Storage Table Data Reader | Lecture des dépenses |
| `id-studentbudget-function-prod` | Storage Blob Data Contributor | Génération des rapports CSV |

Le compte administrateur ACR est désactivé.

L'application utilise `DefaultAzureCredential` et la variable `AZURE_CLIENT_ID` pour accéder au stockage sans clé d'accès codée en dur.

Le secret Flask est conservé dans Azure Key Vault et référencé par Container Apps.

## 4. Intégration réseau

Les deux composants sont déployés dans un environnement Container Apps intégré au réseau virtuel `vnet-studentbudget-prod`.

Le sous-réseau dédié `snet-container-apps` utilise la plage `10.0.3.0/24`.

Un Network Security Group est associé à ce sous-réseau. L'accès public à l'application est assuré par l'ingress HTTPS de Container Apps.

## 5. Supervision

Les journaux des conteneurs sont centralisés dans Azure Log Analytics.

L'application Flask est instrumentée avec Azure Monitor OpenTelemetry et Application Insights.

Les indicateurs collectés comprennent :

- Le nombre de requêtes HTTP.
- Le temps de réponse moyen.
- Les requêtes en échec.
- Les appels aux dépendances externes.

Deux alertes techniques et une alerte budgétaire sont configurées. Un tableau de bord Azure Monitor permet de visualiser les métriques.

## 6. Publication des images Docker

Depuis le dépôt `studentbudget-app` :

```bash
az acr login --name acrstudentbudgetprod

docker build -t acrstudentbudgetprod.azurecr.io/studentbudget-web:monitoring-v2 .

docker push acrstudentbudgetprod.azurecr.io/studentbudget-web:monitoring-v2

docker build -t acrstudentbudgetprod.azurecr.io/studentbudget-report:latest ./function

docker push acrstudentbudgetprod.azurecr.io/studentbudget-report:latest
```

Le registre ACR doit être provisionné avant la publication des images.

## 7. Déploiement Terraform

Depuis le dépôt `studentbudget-infra`, après configuration du backend, des variables et du secret Key Vault :

```bash
terraform init
terraform fmt -check -recursive
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
```

L'opérateur de déploiement doit disposer des permissions nécessaires à la création des ressources et aux attributions de rôles RBAC.

## 8. Vérifications

### Application web

```powershell
$url = terraform output -raw web_app_url
Invoke-RestMethod "$url/health"
```

Résultat attendu : `status: ok`.

### Job de génération des rapports

```bash
az containerapp job start --name job-studentbudget-prod --resource-group rg-studentbudget-prod

az containerapp job execution list --name job-studentbudget-prod --resource-group rg-studentbudget-prod -o table
```

Résultat attendu : `Succeeded`.

### Vérification du stockage

```bash
az storage blob list --account-name ststudentbudgetprod --container-name reports --auth-mode login -o table
```

Cette commande nécessite une permission de lecture des blobs.

Les tests réalisés ont confirmé le fonctionnement de l'application, du job, de la génération des rapports CSV et de la collecte des métriques.

## 9. Maîtrise des coûts

Le profil Consumption permet une facturation liée à l'utilisation des ressources de calcul.

Le registre ACR Basic, le stockage et les services de supervision peuvent également générer des coûts.

Un budget de 30 € est configuré pour le groupe de ressources applicatif, avec des notifications aux seuils de 50 %, 80 % et 100 %.

Le budget constitue un mécanisme d'alerte et non un plafond bloquant les dépenses.