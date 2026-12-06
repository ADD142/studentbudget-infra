# StudentBudget Cloud - Infrastructure

## Présentation du projet

StudentBudget Cloud est une application web de suivi et d'analyse des dépenses étudiantes.
Ce dépôt contient l'infrastructure Microsoft Azure du projet, gérée avec Terraform selon l'approche Infrastructure as Code (IaC).

L'application est un prototype pédagogique utilisant des données fictives.

## Équipe

| Membre | Responsabilités |
|---|---|
| Akram EL HASSNAOUI | Application et Compute |
| Fatou Demba DIOUM | Storage et Network |
| Aïda DIOP | Sécurité, gouvernance, supervision et coordination du déploiement |

## Dépôts GitHub

- [Application](https://github.com/ADD142/studentbudget-app)
- [Infrastructure](https://github.com/ADD142/studentbudget-infra)

## Architecture

L'infrastructure repose sur les services suivants :

| Domaine | Services |
|---|---|
| Compute | Azure Container Apps, Container Apps Job |
| Conteneurs | Docker, Azure Container Registry |
| Storage | Azure Table Storage, Azure Blob Storage |
| Network | Virtual Network, Subnets, Network Security Groups |
| Sécurité | Microsoft Entra ID, Managed Identities, RBAC, Key Vault |
| Gouvernance | Azure Policy, Tags, Azure Budget |
| Observabilité | Azure Monitor, Log Analytics, Application Insights |
| Infrastructure as Code | Terraform |
| Intégration continue | GitHub Actions |

## Prérequis

- Git.
- Terraform.
- Azure CLI.
- Docker pour la construction des images.
- Un compte Azure disposant des permissions nécessaires.

## Installation et déploiement

### 1. Cloner le dépôt

```bash
git clone https://github.com/ADD142/studentbudget-infra.git
cd studentbudget-infra
```

### 2. Se connecter à Azure

```bash
az login
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
```

### 3. Configurer les variables Terraform

Sous Linux ou macOS :

```bash
export TF_VAR_subscription_id=$(az account show --query id -o tsv)
export TF_VAR_budget_alert_emails='["email@example.com"]'
```

Sous Windows PowerShell :

```powershell
$env:TF_VAR_subscription_id = az account show --query id -o tsv
$env:TF_VAR_budget_alert_emails='["email@example.com"]'
```

Remplacer l'adresse d'exemple par les adresses des destinataires des notifications.

### 4. Initialiser le backend

Le stockage de l'état distant doit être provisionné au préalable.

Consulter [docs/bootstrap.md](docs/bootstrap.md).

```bash
terraform init
terraform validate
```

### 5. Préparer les dépendances du déploiement

Pour un premier déploiement, provisionner les ressources préalables, notamment le registre ACR, Key Vault et les permissions nécessaires, avant de créer les composants Container Apps.

```bash
terraform plan -target=azurerm_container_registry.main -target=azurerm_key_vault.main -target=azurerm_role_assignment.keyvault_secrets_officer -out=bootstrap-app.tfplan

terraform apply bootstrap-app.tfplan
```

Cette utilisation ciblée de Terraform est réservée à l'amorçage initial.

Publier ensuite les deux images Docker conformément à [docs/compute.md](docs/compute.md).

Créer le secret `flask-secret-key` dans Key Vault avec une valeur aléatoire sécurisée, sans enregistrer sa valeur dans Git ou dans le code Terraform.

### 6. Déployer l'infrastructure

```bash
terraform fmt -check -recursive
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
```

### 7. Vérifier le déploiement

```bash
terraform output
terraform plan
```

Le plan final doit indiquer l'absence de modifications nécessaires.

Pour tester l'application et le job, consulter [docs/compute.md](docs/compute.md).

## Structure du dépôt

```text
studentbudget-infra/
├── .github/
│   └── workflows/
├── docs/
├── .gitignore
├── .terraform.lock.hcl
├── backend.tf
├── compute.tf
├── compute_outputs.tf
├── compute_variables.tf
├── dashboard.tf
├── dashboard.json.tftpl
├── governance.tf
├── locals.tf
├── main.tf
├── monitoring.tf
├── network.tf
├── outputs.tf
├── policy.tf
├── provider.tf
├── security.tf
├── storage.tf
├── variables.tf
└── README.md
```

## Workflow Git

La branche `main` constitue la branche de référence.

Les modifications sont réalisées sur des branches dédiées, puis intégrées au moyen de Pull Requests.

```bash
git switch main
git pull origin main
git switch -c feature/nom-fonctionnalite
```

Avant de publier les modifications :

```bash
terraform fmt -recursive
terraform validate
terraform plan
```

La fusion nécessite :

- Une approbation par un autre membre de l'équipe.
- La réussite des vérifications CI obligatoires.
- L'absence de conflits avec main.
- La résolution des conversations de revue.

## Intégration continue

GitHub Actions vérifie automatiquement la configuration Terraform lors des Pull Requests et des mises à jour de main.

Les vérifications comprennent :

- Le formatage Terraform.
- L'initialisation sans backend distant.
- La validation de la configuration.

Le déploiement Azure est effectué manuellement par un opérateur autorisé. Aucun déploiement continu automatique n'est configuré.

## Environnement Azure

| Paramètre | Valeur |
|---|---|
| Région | France Central |
| Environnement | prod |
| Resource Group applicatif | rg-studentbudget-prod |
| Resource Group du Remote State | rg-studentbudget-tfstate |
| Storage Account du Remote State | ststudentbudgettfstate |
| Conteneur du Remote State | tfstate |

## Conventions de nommage et tags

Les ressources suivent, lorsque le service Azure le permet, la convention suivante :

```text
<type>-studentbudget-<environment>
```

Tags communs :

| Tag | Valeur |
|---|---|
| owner | studentbudget-team |
| project | studentbudget |
| environment | prod |

Azure Policy permet d'auditer la présence des trois tags obligatoires.

## Gestion de l'état Terraform

L'état Terraform est stocké dans un conteneur Azure Blob Storage privé.

Le backend distant permet :

- La centralisation et le partage de l'état.
- Le verrouillage des opérations concurrentes.
- L'authentification via Microsoft Entra ID.

Le mécanisme de verrouillage a été vérifié à l'aide d'un bail Azure Blob Storage.

## Sécurité

- Ne jamais publier de secrets dans GitHub.
- Ne jamais versionner les fichiers Terraform State ou les plans enregistrés.
- Ne jamais désactiver le State Locking.
- Ne pas effectuer de push direct sur main.
- Respecter le principe du moindre privilège.
- Coordonner les déploiements entre les membres.
- Utiliser les identités managées pour accéder aux services Azure.
- Conserver les secrets applicatifs dans Azure Key Vault.

## Supervision

L'infrastructure comprend :

- Un Log Analytics Workspace.
- Une ressource Application Insights.
- Un groupe d'actions Azure Monitor.
- Une alerte sur les erreurs HTTP 5xx.
- Une alerte sur le temps de réponse.
- Un budget de 30 € avec trois seuils de notification.
- Un tableau de bord de supervision.

## Nettoyage des ressources

Après validation par l'équipe et sauvegarde des données nécessaires :

```bash
terraform plan -destroy -out=destroy.tfplan
terraform apply destroy.tfplan
```

Cette opération supprime l'infrastructure applicative gérée par Terraform.

Le backend distant doit être conservé jusqu'à la fin de la destruction des ressources applicatives.

## Documentation

- [Bootstrap Azure](docs/bootstrap.md)
- [Architecture Compute et déploiement](docs/compute.md)
- Rapport de projet et diagrammes d'architecture : dossier `docs/`.

---

Année universitaire 2026-2027.