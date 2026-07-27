param (
    [Parameter(Mandatory=$true)]
    [string]$ServiceName
)

$AWS_ACCOUNT_ID = "307506883737"
$REGION = "ap-southeast-1"
$ECR_REGISTRY = "${AWS_ACCOUNT_ID}.dkr.ecr.${REGION}.amazonaws.com"
$REPO_NAME = "courshare-${ServiceName}"
$IMAGE_TAG = "latest"

Write-Host "========== 1. Login Docker to AWS ECR ==========" -ForegroundColor Green
aws ecr get-login-password --region $REGION | docker login --username AWS --password-stdin $ECR_REGISTRY

# Try to create repository, ignore error if it already exists
Write-Host "========== 2. Ensuring ECR Repository Exists ==========" -ForegroundColor Green
aws ecr create-repository --repository-name $REPO_NAME --region $REGION 2>$null

Write-Host "========== 3. Building Docker Image for $ServiceName ==========" -ForegroundColor Green
if (Test-Path "$ServiceName") {
    docker build -t $REPO_NAME -f "$ServiceName/Dockerfile" "$ServiceName"
} else {
    Write-Error "Directory $ServiceName does not exist!"
    exit 1
}

Write-Host "========== 4. Tagging Image ==========" -ForegroundColor Green
docker tag "${REPO_NAME}:${IMAGE_TAG}" "${ECR_REGISTRY}/${REPO_NAME}:${IMAGE_TAG}"

Write-Host "========== 5. Pushing Image to ECR ==========" -ForegroundColor Green
docker push "${ECR_REGISTRY}/${REPO_NAME}:${IMAGE_TAG}"

Write-Host "Done deploying $ServiceName to AWS ECR!" -ForegroundColor Cyan
