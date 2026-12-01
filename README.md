
# StudentBudget Cloud — Infrastructure

## Présentation du projet

StudentBudget Cloud est une application web de suivi et
d'analyse des dépenses étudiantes, réalisée dans le cadre
du cours de Cloud Computing.

Ce dépôt contient l'infrastructure Azure du projet,
gérée avec Terraform selon l'approche Infrastructure as Code (IaC).

## Dépôts GitHub

- [Application](https://github.com/ADD142/studentbudget-app)
- [Infrastructure](https://github.com/ADD142/studentbudget-infra)

## Technologies

- Microsoft Azure
- Terraform
- Azure CLI
- Git et GitHub
- GitHub Actions
- Docker

## Prérequis

Chaque membre de l'équipe doit disposer des outils suivants :

- Git
- Terraform
- Azure CLI
- Un compte Azure autorisé à accéder à l'abonnement commun

## Installation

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

Utiliser l'identifiant de l'abonnement commun communiqué
par l'équipe.

### 3. Configurer les variables Terraform

```bash
export TF_VAR_subscription_id=$(az account show --query id -o tsv)
```

### 4. Initialiser Terraform

```bash
terraform init
terraform validate
```

### 5. Vérifier la configuration

```bash
terraform fmt -check -recursive
terraform plan
```

## Structure actuelle du dépôt

```text
studentbudget-infra/
├── .github/
│   └── workflows/
│       └── terraform-ci.yml
├── docs/
├── .gitignore
├── .terraform.lock.hcl
├── backend.tf
├── locals.tf
├── main.tf
├── outputs.tf
├── provider.tf
├── variables.tf
└── README.md
```

Cette structure évoluera avec l'ajout des composants
de stockage, de calcul, de réseau, de sécurité
et de supervision.

## Organisation du travail

| Périmètre | Branche |
|---|---|
| Infrastructure de référence | main |
| Compute | feature/compute |
| Storage et Network | feature/storage-network |
| Sécurité et gouvernance | feature/security-governance |
| Monitoring | feature/monitoring |

## Workflow Git

Avant de commencer une nouvelle fonctionnalité :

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

Puis :

```bash
git add <fichiers-modifies>
git commit -m "feat: description de la fonctionnalite"
git push -u origin feature/nom-fonctionnalite
```

Créer ensuite une Pull Request vers la branche main.

La fusion nécessite :

- Une approbation par un autre membre de l'équipe.
- La réussite des vérifications CI obligatoires.
- L'absence de conflits avec main.
- La résolution des conversations de revue.

## Intégration continue

GitHub Actions vérifie automatiquement la configuration
Terraform lors des Pull Requests et des mises à jour de main.

Les vérifications comprennent :

- Le formatage Terraform.
- L'initialisation sans backend distant.
- La validation de la configuration.

## Environnement Azure

| Paramètre | Valeur |
|---|---|
| Région | France Central |
| Environnement | prod |
| Resource Group applicatif | rg-studentbudget-prod |
| Resource Group du Remote State | rg-studentbudget-tfstate |
| Storage Account du Remote State | ststudentbudgettfstate |
| Conteneur du Remote State | tfstate |

## Conventions de nommage

Les ressources suivent, lorsque le service Azure le permet,
la convention suivante :

```text
<type>-studentbudget-<environment>
```

Tags communs :

| Tag | Valeur |
|---|---|
| owner | studentbudget-team |
| project | studentbudget |
| environment | prod |

## Gestion de l'état Terraform

L'état Terraform est stocké dans Azure Blob Storage.

Le backend distant permet :

- Le partage de l'état entre les membres.
- La centralisation de l'état de l'infrastructure.
- Le verrouillage des opérations concurrentes.
- L'authentification via Microsoft Entra ID.

## Règles de sécurité

- Ne jamais publier de secrets dans GitHub.
- Ne jamais versionner les fichiers terraform.tfstate.
- Ne jamais désactiver le State Locking.
- Ne pas effectuer de push direct sur main.
- Respecter le principe du moindre privilège.
- Coordonner les déploiements entre les membres.
- Déployer uniquement une configuration validée et fusionnée.
- Ne pas exécuter terraform destroy sans accord de l'équipe.

## Documentation

- Documentation du bootstrap Azure : docs/bootstrap.md
- Rapport de projet : à venir.
- Diagrammes d'architecture : à venir.


Année universitaire 2026-2027.
