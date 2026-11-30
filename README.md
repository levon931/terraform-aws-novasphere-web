# Module terraform-aws-novasphere-web

Contrat utilisé par NovaSphere en us-east-1. Le consommateur fournit un VPC, deux subnets publics de zones distinctes, une AMI Amazon Linux 2023 standard x86_64, un profil EC2 existant, le nom du paramètre SSM et sa révision. Le module rend le DNS de l'ALB, l'ARN du groupe cible et le nom de l'ASG. Variables et validations dans variables.tf. Le fournisseur AWS est configuré par l'appelant. Publier v1.0.0 avant l'initialisation des environnements. Toute évolution se fait sous un nouveau tag.
