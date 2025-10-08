#!/bin/bash
# Install Terraform in AWS CloudShell
# CloudShell doesn't have Terraform by default

set -e

TERRAFORM_VERSION="1.7.5"

echo "Installing Terraform ${TERRAFORM_VERSION}..."

# Download Terraform
cd /tmp
wget "https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/terraform_${TERRAFORM_VERSION}_linux_amd64.zip"

# Unzip and install
unzip -o "terraform_${TERRAFORM_VERSION}_linux_amd64.zip"
mkdir -p ~/bin
mv terraform ~/bin/
chmod +x ~/bin/terraform

# Add to PATH if not already there
if ! grep -q 'export PATH=$HOME/bin:$PATH' ~/.bashrc; then
    echo 'export PATH=$HOME/bin:$PATH' >> ~/.bashrc
fi

# Cleanup
rm "terraform_${TERRAFORM_VERSION}_linux_amd64.zip"

echo "Terraform installed successfully!"
echo "Please run: source ~/.bashrc"
~/bin/terraform version
