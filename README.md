# 🧬 Pharmacogenomics (PGx) AWS Batch Pipeline

A **Nextflow-based pipeline for pharmacogenomics (PGx) reporting** using **AWS Batch** and EC2 compute environments.
Processes **VCF files** to generate **PGx reports** using **PharmCAT** or similar PGx tools.

---

## 📖 About

This repository provides a setup to generate **Pharmacogenomics (PGx) reports** from **VCF files** using **Nextflow** and **AWS Batch**.

**Pharmacogenomics (PGx)** is the study of how **genetic variants influence drug response**. This pipeline:

* Annotates variants in **pharmacogenes** (CYP2D6, CYP2C19, SLCO1B1, HLA, TPMT, etc.)
* Generates **clinical PGx reports** per sample
* Supports input VCFs from **WES, WGS, RNA-seq, or scRNA-seq**
* Runs in a **scalable cloud environment** using **AWS Batch EC2 instances**

> ⚠️ The completeness of PGx reports depends on the coverage of pharmacogenes in your VCF.

---

## ⚙️ Prerequisites

| Tool                                                                                        | Description                                             |
| ------------------------------------------------------------------------------------------- | ------------------------------------------------------- |
| [AWS CLI v2](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) | Manage AWS resources                                    |
| [Docker](https://www.docker.com/get-docker/)                                                | Build and push container image                          |
| [Nextflow](https://www.nextflow.io/docs/latest/getstarted.html)                             | Run the pipeline                                        |
| AWS Account                                                                                 | With permissions for S3, Batch, ECR, IAM, and VPC setup |
| VCF files                                                                                   | Containing pharmacogene variants                        |
| PharmCAT JAR                                                                                | e.g., `pharmcat-3.0.1-all.jar`                          |

---

## 3. How It Works

1. **Input staging**: VCF files are loaded via Nextflow channels, supporting both **local paths and S3 URLs**.
2. **PGx Annotation**: PharmCAT annotates each VCF and generates a **per-sample PGx report**.
4. **Output**: Reports are staged to a **dedicated S3 bucket**.

```
results/
 └── pgx/     # PGx reports per sample
```

---

## 4. Technical Details

* **Nextflow Channels**: Convert input VCF paths into processable streams, allowing **parallel execution** and **remote file staging**.

* **Docker Container**: Pre-installed with Java 17 and optional Python/AWS CLI for report handling.

* **AWS Batch Profile**:

  * Queue: `nextflow8`
  * Resources: 4 CPUs, 10 GB RAM, 4h max runtime
  * Stage-in/out: copy

* **EC2 Compute**: Supports large VCFs and multiple samples, with **scaling via max vCPUs**.

---

## 5. Supported Input Types

| Input Type | Supported? | Caveats                              |
| ---------- | ---------- | ------------------------------------ |
| WES        | ✅ Yes      | May miss non-exonic PGx variants     |
| WGS        | ✅ Yes      | Most complete coverage               |
| RNA-seq    | ✅ Yes      | Only expressed variants included     |
| scRNA-seq  | ✅ Yes      | Sparse coverage; may be insufficient |

> PGx reports are reliable as long as **pharmacogene variants** are present in the VCF.

---

## 6. AWS Infrastructure Setup

### Compute Environment (EC2)

* Create via **AWS CLI** or **Console** (Managed, EC2 type, select instance types, VPC, subnets, IAM roles)

### Job Queue

* Associate the compute environment with a **job queue**
* Set priority and allow **scaling** according to `maxvCpus`

### IAM Roles

* EC2 Role: `ecsInstanceRole`
* Policies:

  * `AmazonEC2ContainerServiceforEC2Role`
  * `AmazonEC2ContainerRegistryReadOnly`
  * `AmazonSSMManagedInstanceCore`
  * Optional: `AmazonS3FullAccess`

---

## 7. Build & Push Docker Image

```bash
sudo docker build --no-cache -t pgx .
aws ecr create-repository --repository-name pgx --region us-east-1
aws ecr get-login-password --region us-east-1 \
  | docker login --username AWS --password-stdin <aws_account_id>.dkr.ecr.us-east-1.amazonaws.com
docker tag pgx:latest <aws_account_id>.dkr.ecr.us-east-1.amazonaws.com/pgx:latest
docker push <aws_account_id>.dkr.ecr.us-east-1.amazonaws.com/pgx:latest
```

---

## 8. Running the Pipeline

### Local Execution

```bash
nextflow run main.nf -profile local
```

### AWS Batch Execution

```bash
nextflow run main.nf -c nextflow.config -profile awsbatch -resume
```

Outputs are staged to:

```
s3://aws-batch-input-bioinformatics/pgx_results/
```

---

## 9. Best Practices

| Environment | Subnet Type | Internet Access | Notes        |
| ----------- | ----------- | --------------- | ------------ |
| Development | Public      | Direct via IGW  | Simple setup |
| Production  | Private     | Via NAT Gateway | Secure       |

* Use multiple subnets across AZs for **high availability**
* Adjust `maxvCpus` for **parallel processing of many VCFs**
* Monitor jobs via **AWS Batch Console → Jobs**

---

## 10. Cleanup

```bash
aws batch delete-compute-environment --compute-environment pgx-ec2-env
aws batch delete-job-queue --job-queue pgx-queue
aws ecr delete-repository --repository-name pgx --force
```

---

