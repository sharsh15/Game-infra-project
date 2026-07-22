# Email Configuration Guide

This document explains how to configure email functionality for the game backend.

## Overview

The game backend uses SMTP to send emails for:
- Support ticket notifications
- User account-related communications
- System alerts

## Configuration Files

The email configuration is split across multiple Kubernetes resources for security:

1. **ConfigMap (`configmap.yaml`)**: Contains non-sensitive email settings
   - `SMTP_HOST`: The SMTP server hostname (e.g., smtp.gmail.com)
   - `SMTP_PORT`: The SMTP server port (e.g., 465)
   - `SMTP_SECURE`: Whether to use SSL/TLS (true/false)
   - `EMAIL_FROM_NAME`: The sender name shown in emails
   - `SUPPORT_TEAM_EMAIL`: Email address for support notifications

2. **Backend Secret (`backend-secret.yaml`)**: Contains the email username
   - `EMAIL_USER`: The email address used for sending emails

3. **SMTP Secret (`smtp-secret.yaml`)**: Contains the email password
   - `SMTP_PASSWORD`: The password or app-specific password for the email account

## Secure Deployment

For security, the SMTP password should be provided at deployment time as an environment variable:

```bash
# Set the SMTP password as an environment variable
export SMTP_PASSWORD="your-secure-app-password"

# Run the deployment script
./deployment.sh
```

The `deployment.sh` script will:
1. Check if the `SMTP_PASSWORD` environment variable is set
2. Create a temporary secret file with the actual password
3. Apply the secret to the Kubernetes cluster
4. Delete the temporary file for security

## Using Gmail

If using Gmail:

1. Enable 2-Factor Authentication on your Gmail account
2. Generate an App Password specifically for this application
3. Use the App Password instead of your regular Gmail password

## Troubleshooting

If emails are not being sent:

1. Check the logs for email-related errors:
   ```
   kubectl logs -n game-app deployment/game-backend | grep -i email
   ```

2. Verify the SMTP credentials are correctly set:
   ```
   kubectl describe secret -n game-app smtp-credentials
   kubectl describe secret -n game-app game-backend-secret
   ```

3. Test the SMTP connection from within the pod:
   ```
   kubectl exec -it -n game-app deployment/game-backend -- node -e "
   const nodemailer = require('nodemailer');
   const transporter = nodemailer.createTransport({
     host: process.env.SMTP_HOST,
     port: process.env.SMTP_PORT,
     secure: process.env.SMTP_SECURE === 'true',
     auth: { user: process.env.EMAIL_USER, pass: process.env.EMAIL_PASSWORD }
   });
   transporter.verify().then(console.log).catch(console.error);
   "
   ```

## Security Best Practices

1. Never commit SMTP passwords to version control
2. Use app-specific passwords when possible
3. Rotate passwords regularly
4. Use Kubernetes secrets for sensitive information
5. Consider using a dedicated email service provider for production 