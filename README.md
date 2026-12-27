# Flask DevSecOps App

[![DevSecOps Pipeline](https://github.com/VirenSawant07/flask-app-pipeline/actions/workflows/devsecops-pipeline.yml/badge.svg)](https://github.com/VirenSawant07/flask-app-pipeline/actions/workflows/devsecops-pipeline.yml)

A small Python Flask demo app with a 6-stage DevSecOps pipeline in GitHub Actions that **fails the build on critical security findings**, a multi-stage non-root Docker image, and Terraform for AWS ECS Fargate.

## Project Structure

```
├── app/                      # Flask application code
│   ├── templates/            # HTML frontend templates
│   │   └── index.html        # Landing page
│   ├── static/               # Static assets
│   │   └── css/style.css     # Vanilla CSS styling
│   ├── __init__.py           # App initialization
│   ├── main.py               # Routes and API endpoints
│   └── config.py             # Environment configurations
├── tests/                    # Pytest test suite
│   └── test_main.py          # Unit tests for the application
├── infra/                    # Terraform Infrastructure as Code
│   ├── main.tf               # AWS ECS, ECR, ALB, Security Groups
│   ├── variables.tf          # Terraform variables
│   └── outputs.tf            # Terraform outputs
├── .github/workflows/        # GitHub Actions CI/CD Pipeline
│   └── devsecops-pipeline.yml# 6-stage DevSecOps pipeline
├── Dockerfile                # Multi-stage, non-root image build
├── requirements.txt          # Runtime dependencies (installed in the image)
├── requirements-dev.txt      # Adds pytest and flake8 for development and CI
└── README.md                 # Project documentation
```

## Local Development

### Prerequisites
- Python 3.10 or newer (CI and the image use 3.15)
- Docker
- Terraform (for infrastructure deployment)

### Setup

1. Create a virtual environment:
   ```bash
   python -m venv venv
   source venv/bin/activate  # On Windows: venv\Scripts\activate
   ```

2. Install dependencies:
   ```bash
   pip install -r requirements-dev.txt
   ```

3. Run the application locally:
   ```bash
   python -m app.main
   ```
   The app will be available at `http://localhost:5000`.

4. Run the test suite:
   ```bash
   pytest tests/
   ```

### Docker

To build and run the Docker image locally:
```bash
docker build -t flask-devsecops-app .
docker run -p 5000:5000 flask-devsecops-app
```

## Infrastructure

The infrastructure for AWS ECS Fargate (ECR, ALB, security groups) is defined with Terraform in the `infra/` directory. The Terraform is security-scanned by Trivy in CI. It is not kept deployed, to avoid AWS costs.

To deploy:
```bash
cd infra
terraform init
terraform plan
terraform apply
```

## CI/CD Pipeline

The GitHub Actions pipeline (`devsecops-pipeline.yml`) runs on push and pull requests to the `main` branch and consists of 6 stages:
1. **Code Setup & Tests**: Lints code and runs unit tests.
2. **SAST & Dependency Scan**: Runs Bandit on the Python code (any finding fails the job) and Trivy on the repository. **Blocks** on critical secrets and fixable critical CVEs.
3. **GitHub CodeQL**: Runs CodeQL static analysis.
4. **Docker Build**: Builds and saves the Docker image as an artifact.
5. **IaC Scan**: Scans the Terraform code using Trivy. **Blocks** on critical misconfigurations.
6. **Container Scan**: Scans the built Docker image using Trivy and generates a CycloneDX SBOM. **Blocks** on fixable critical CVEs.

```mermaid
flowchart LR
    A[Lint + pytest] --> B[Bandit + Trivy FS]
    A --> C[CodeQL]
    B --> D[Docker build]
    D --> E[Trivy image scan + SBOM]
    F[Trivy IaC scan]
```

## ✅ Results
- 6-stage pipeline runs in about **2 minutes** on every push and pull request to `main`
- Code, dependencies, Terraform and the final image are all scanned
- CodeQL and all Trivy findings go to the GitHub **Security** tab; Bandit findings are in the job log
- Each run attaches a CycloneDX SBOM (`sbom` artifact on the run's summary page)

## 🚦 The security gate

Each Trivy scan runs twice: once to report every finding to the Security tab, and once as a gate that fails the job on `CRITICAL` findings (for CVEs, only when a fix exists). They are separate because `trivy-action` ignores the severity filter when it writes SARIF. Bandit fails the job on any finding.

To see the same gate stop a bad change, look at [this demo pull request](https://github.com/VirenSawant07/secure-cicd-pipeline/pull/2) in the Node.js version of this pipeline.

**Accepted risks**, each with its reason next to the rule in [`infra/main.tf`](infra/main.tf):
- `AWS-0054`: the load balancer uses plain HTTP, because HTTPS needs a domain and a certificate
- `AWS-0104`: the ECS task can reach any address, but only on port 443

**Known limit:** CodeQL findings are reported but do not block.

## 🔭 What's next
- Deploy automatically to ECS after a green pipeline, using GitHub OIDC (no stored AWS keys)
- HTTPS on the load balancer
