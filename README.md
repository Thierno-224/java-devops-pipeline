# Workshop Organizer — Java DevOps Pipeline

[![CI/CD](https://github.com/Thierno-224/java-devops-pipeline/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Thierno-224/java-devops-pipeline/actions/workflows/ci.yml)

API REST de gestion d'ateliers, industrialisée dans le cadre du parcours OpenClassrooms Java/Angular. Le travail porte sur l'automatisation des tests, la construction d'images Docker et la livraison de versions depuis GitHub Actions.

## Stack technique

- Java 21, Spring Boot 3.2.4, Gradle Wrapper
- PostgreSQL 13, Spring Data JPA, OpenAPI Generator
- JUnit 5, Bash, Docker Compose, GitHub Actions, GHCR et semantic-release

## Démarrage local avec Docker

Prérequis : Git, Docker et Docker Compose.

```bash
git clone https://github.com/Thierno-224/java-devops-pipeline.git
cd java-devops-pipeline
docker compose up -d --build
```

L'API est accessible sur [localhost:8080](http://localhost:8080). PostgreSQL est démarré par Compose ; le script SQL dans `db/` initialise une base neuve.

```bash
docker compose down
```

Pour exécuter le backend sans conteneur, prévoir un JDK 21 et une instance PostgreSQL configurée, puis définir `SPRING_DATASOURCE_URL`, `SPRING_DATASOURCE_USERNAME` et `SPRING_DATASOURCE_PASSWORD` avant `./gradlew bootRun`. Les identifiants locaux de démonstration ne doivent pas être réutilisés en production.

## Tests

```bash
./run-tests.sh
```

Le script détecte le projet Gradle, lance `./gradlew clean test`, copie les résultats JUnit XML dans `test-results/` et renvoie un code non nul si les tests ou la génération des rapports échouent.

## Pipeline CI/CD

Le [workflow](.github/workflows/ci.yml) exécute les tests et publie le résumé JUnit ainsi que les artifacts (14 jours). Sur un push de branche, le job de build publie une image Docker AMD64 dans GitHub Container Registry :

- Registre : `ghcr.io/thierno-224/java-devops-pipeline`
- Tag de build : branche et SHA du commit.
- Sur `main`, semantic-release calcule les versions à partir des Conventional Commits et gère le changelog et les releases.

Les pull requests vers `main` exécutent les tests sans publication d'image par le job de build.

Consulter les [exécutions GitHub Actions](https://github.com/Thierno-224/java-devops-pipeline/actions), les [releases](https://github.com/Thierno-224/java-devops-pipeline/releases) et le [changelog](CHANGELOG.md).

Le fichier Gradle conserve une ancienne configuration de publication Maven vers GitLab ; la chaîne CI/CD documentée ici publie les images via GHCR, pas via GitLab.

## Organisation

- `src/` : API, services, repositories, tests et spécification OpenAPI.
- `db/` : initialisation SQL.
- `scripts/` : automatisation des releases.
- `Dockerfile` et `docker-compose.yml` : construction et démarrage local.

Projet pédagogique — Thierno Mawiatou Bah.
