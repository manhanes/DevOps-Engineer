# Deploy de ansible-admin-access

Este repositório foi criado pelo **repository-provisioner** e segue o caminho padrão da plataforma.

Resumo:
1. Trabalhe na branch `develop` e abra PR para `main`.
2. O pipeline **CI** (Gitleaks, Trivy, SonarQube, build e teste) precisa passar.
3. O merge no `main` publica a imagem em `harbor.my.home/ansible-admin-access/ansible-admin-access`.
4. Para implantar, troque o `digest` em `k8s/base/kustomization.yaml` por PR.

Guia completo (sempre atualizado):
https://gitea.my.home/admin/repository-provisioner/src/branch/main/docs/COMO-FAZER-DEPLOY.md
