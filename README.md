# Cloudframe: Website Deployment on Amazon EC2

A small, responsive static website deployed to an Ubuntu EC2 instance and served by Nginx. The project includes the site, a repeatable server setup script, and a PowerShell deployment script for Windows.

## What you'll learn

- Launching and connecting to a Linux virtual machine
- Using an EC2 key pair for SSH access
- Configuring inbound security-group rules
- Installing and configuring Nginx
- Uploading website files with SCP

## Prerequisites

- An AWS account with permission to create EC2 instances and security groups
- Windows PowerShell and the Windows OpenSSH Client (`ssh` and `scp`)
- An EC2 key pair downloaded as a `.pem` file

## 1. Launch an Ubuntu EC2 instance

1. Open the [Amazon EC2 console](https://console.aws.amazon.com/ec2/home) and choose **Launch instance**.
2. Name it `cloudframe-web`.
3. Choose **Ubuntu Server 24.04 LTS** (64-bit x86) as the Amazon Machine Image.
4. Choose a small instance type that is eligible for your account's free-tier offer, if available.
5. Create or select an RSA key pair in `.pem` format and download it. Store it somewhere private; never put it in this project or commit it.
6. Create a security group with these inbound rules:

   | Type | Port | Source |
   | --- | ---: | --- |
   | SSH | 22 | **My IP** (your current public IP as a `/32`) |
   | HTTP | 80 | `0.0.0.0/0` and `::/0` |

   Do not expose SSH to `0.0.0.0/0`. Add HTTPS (TCP 443) only when you have configured TLS.
7. Launch the instance. Wait for its status checks to pass, then copy its **Public IPv4 address**.

AWS launch guide: [Get started with Amazon EC2](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/EC2_GetStarted.html).

## 2. Connect securely over SSH

In PowerShell, replace the example path and address with your own:

```powershell
ssh -i "C:\Users\YourName\Downloads\cloudframe-key.pem" ubuntu@203.0.113.10
```

Accept the host fingerprint only if this is the instance you just launched. The SSH username for the Ubuntu image is `ubuntu`. Type `exit` to disconnect before running the deployment script.

## 3. Deploy from Windows

From this project directory, run:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\deploy.ps1 -HostName "203.0.113.10" -KeyPath "C:\Users\YourName\Downloads\cloudframe-key.pem"
```

The script uploads `site/` and `setup-ec2.sh` over SSH, installs Nginx, configures the document root, and publishes the website. It can be run again to upload changed files. On first connection, verify the SSH host fingerprint before accepting it.

If SSH times out, verify the instance is running, its public IP is current, and the security group's SSH source includes your current IP. The deployment does not open ports or change AWS security groups; those rules are configured in the console.

## 4. Verify

Open `http://<your-ec2-public-ip>/` in a browser. You can also check the server from PowerShell:

```powershell
Invoke-WebRequest "http://203.0.113.10/" -UseBasicParsing
```

For troubleshooting, connect with SSH and inspect Nginx:

```bash
sudo nginx -t
sudo systemctl status nginx --no-pager
sudo journalctl -u nginx --no-pager -n 50
```

## Optional: HTTPS with a domain

The site is HTTP-only until you configure TLS. For a production-facing site, point a domain's DNS A record at the instance (preferably an Elastic IP), then configure a trusted certificate such as Let's Encrypt with Certbot. Allow inbound TCP 443 in the security group after HTTPS is configured, verify automatic certificate renewal, and redirect HTTP to HTTPS. Do not treat an open port 443 as HTTPS configuration by itself.

## Optional: Deploy the site with GitHub Pages

The included GitHub Actions workflow publishes the contents of `site/` to GitHub Pages whenever a commit is pushed to `main`.

1. Push this project to a GitHub repository with the `main` branch.
2. In the repository, open **Settings → Pages** and set the build and deployment source to **GitHub Actions**.
3. Open the **Actions** tab and wait for **Deploy site to GitHub Pages** to complete.
4. Open the published URL shown in the deployment job or **Settings → Pages**.

The repository is configured for public visibility, which supports GitHub Pages on GitHub Free. GitHub Pages hosts the static website only; it does not run the EC2 setup script or create an EC2 instance.

## Clean up AWS resources

When finished learning, terminate the EC2 instance and release any Elastic IP you allocated. Check the EC2 console for associated resources and charges. Terminating an instance permanently deletes data on its instance store; back up anything you need first.

## Project files

```text
site/
  index.html       Website markup
  styles.css       Responsive styling
  script.js        Mobile navigation and current year
setup-ec2.sh       Ubuntu/Nginx setup and deployment
deploy.ps1         Windows upload and deployment command
README.md          AWS setup and operating guide
```
