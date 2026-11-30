
# Bootstrap Azure — StudentBudget Cloud

## 1. Objectif

Cette documentation décrit les opérations d'initialisation de
l'environnement Azure nécessaires à la mise en place de
l'infrastructure Terraform du projet StudentBudget Cloud.

Le bootstrap permet de disposer d'un état Terraform distant,
sécurisé et partagé entre les membres de l'équipe.

Les ressources de bootstrap sont créées via Azure CLI, car elles
doivent exister avant l'initialisation du backend Terraform.

## 2. Prérequis

- Un abonnement Azure for Students actif.
- Azure CLI.
- Terraform.
- Git.
- Les permissions Azure nécessaires à la création des ressources
  et à l'attribution des rôles RBAC.

## 3. Authentification Azure

```bash
az login
az account show --output table
```

Chaque membre de l'équipe utilise son propre compte Azure et
sélectionne l'abonnement commun au projet.

```bash
az account set --subscription "<SUBSCRIPTION_ID>"
```

La région France Central a été retenue parmi les régions
autorisées par notre abonnement Azure for Students.

## 4. Création du Resource Group de bootstrap

```bash
az group create \
  --name rg-studentbudget-tfstate \
  --location francecentral \
  --tags owner=studentbudget-team \
         project=studentbudget \
         environment=prod
```

Ce Resource Group est indépendant du Resource Group applicatif
`rg-studentbudget-prod`.

Cette séparation permet de conserver l'état Terraform même
lorsque l'infrastructure applicative est détruite.

## 5. Création du Storage Account

```bash
az storage account create \
  --name ststudentbudgettfstate \
  --resource-group rg-studentbudget-tfstate \
  --location francecentral \
  --sku Standard_LRS \
  --kind StorageV2 \
  --https-only true \
  --min-tls-version TLS1_2 \
  --allow-blob-public-access false \
  --allow-shared-key-access false \
  --tags owner=studentbudget-team \
         project=studentbudget \
         environment=prod
```

### Choix techniques

- Standard_LRS : réplication locale adaptée au budget et aux
  besoins du projet étudiant.
- StorageV2 : compte de stockage Azure généraliste.
- HTTPS obligatoire : protection des communications.
- TLS 1.2 minimum : sécurisation des échanges.
- Accès public aux blobs désactivé.
- Authentification par clé partagée désactivée.
- Authentification via Microsoft Entra ID et Azure RBAC.

La réplication LRS ne protège pas contre la perte complète
d'un datacenter ou d'une région.

## 6. Configuration des permissions RBAC

Récupération des identifiants nécessaires :

```bash
USER_ID=$(az ad signed-in-user show --query id -o tsv)

STORAGE_ID=$(az storage account show \
  --name ststudentbudgettfstate \
  --resource-group rg-studentbudget-tfstate \
  --query id -o tsv)
```

Attribution du rôle permettant de gérer les blobs :

```bash
az role assignment create \
  --assignee "$USER_ID" \
  --role "Storage Blob Data Contributor" \
  --scope "$STORAGE_ID"
```

Les autres membres de l'équipe disposent des rôles suivants,
attribués depuis le portail Azure :

| Rôle | Périmètre |
|---|---|
| Contributor | rg-studentbudget-prod |
| Storage Blob Data Contributor | Conteneur tfstate |

Cette configuration limite les permissions des collaborateurs
aux ressources nécessaires à leurs missions.

## 7. Création du conteneur Terraform

```bash
az storage container create \
  --name tfstate \
  --account-name ststudentbudgettfstate \
  --auth-mode login \
  --public-access off
```

Le conteneur privé `tfstate` héberge le fichier d'état Terraform.

## 8. Configuration du backend Terraform

Le fichier `backend.tf` définit le backend distant Azure :

```hcl
terraform {
  backend "azurerm" {
    resource_group_name  = "rg-studentbudget-tfstate"
    storage_account_name = "ststudentbudgettfstate"
    container_name       = "tfstate"
    key                  = "terraform.tfstate"
    use_azuread_auth     = true
    use_cli              = true
  }
}
```

Initialisation et validation :

```bash
terraform init
terraform validate
```

Configuration de la variable d'abonnement :

```bash
export TF_VAR_subscription_id=$(az account show --query id -o tsv)
```

Déploiement initial :

```bash
terraform plan
terraform apply
```

## 9. Vérification du Remote State

```bash
az storage blob list \
  --account-name ststudentbudgettfstate \
  --container-name tfstate \
  --auth-mode login \
  --output table
```

La présence du fichier `terraform.tfstate` confirme que l'état
Terraform est stocké dans Azure Blob Storage.

```bash
terraform state list
terraform plan
```

Résultats obtenus :

- La ressource `azurerm_resource_group.main` est présente
  dans l'état Terraform.
- Aucune différence n'est détectée entre la configuration
  Terraform et l'infrastructure Azure déployée.

## 10. Validation du State Locking

Un verrou temporaire de 60 secondes est acquis directement
sur le blob Terraform afin de simuler un accès concurrent.

### Terminal 1

```bash
LEASE_ID=$(az storage blob lease acquire \
  --account-name ststudentbudgettfstate \
  --container-name tfstate \
  --blob-name terraform.tfstate \
  --lease-duration 60 \
  --auth-mode login \
  --output tsv)
```

### Terminal 2

```bash
terraform plan -lock-timeout=5s
```

Résultat obtenu :

```
Error: Error acquiring the state lock
Error message: state blob is already locked
```

Terraform refuse l'opération lorsque l'état est verrouillé.

Le verrou peut être libéré depuis le premier terminal
avant son expiration :

```bash
az storage blob lease release \
  --account-name ststudentbudgettfstate \
  --container-name tfstate \
  --blob-name terraform.tfstate \
  --lease-id "$LEASE_ID" \
  --auth-mode login
```

Après la libération ou l'expiration du verrou :

```bash
terraform plan
```

Résultat obtenu :

```
No changes. Your infrastructure matches the configuration.
```

Le test confirme que Terraform respecte le mécanisme de
verrouillage Azure Blob Lease.

Aucune ressource applicative n'a été créée, modifiée ou
supprimée pendant ce test.

## 11. Bonnes pratiques de sécurité

- Ne jamais versionner les fichiers terraform.tfstate.
- Ne jamais publier de secrets ou d'identifiants de connexion.
- Utiliser Microsoft Entra ID pour accéder au stockage.
- Appliquer le principe du moindre privilège.
- Ne pas désactiver le verrouillage Terraform.
- Coordonner les opérations terraform apply entre les membres.
- Ne pas supprimer le Resource Group de bootstrap tant que
  l'infrastructure applicative dépend de cet état distant.

## 12. Conclusion

Le bootstrap fournit un environnement Terraform distant,
partagé et sécurisé pour le développement collaboratif
de l'infrastructure StudentBudget Cloud.

La création manuelle des ressources de bootstrap constitue
une exception documentée à l'approche Infrastructure as Code.

Les ressources applicatives du projet seront provisionnées
et gérées avec Terraform.
