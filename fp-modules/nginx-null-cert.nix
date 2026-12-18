# this might not be necessary anymore with ssl_reject_handshake
{
  flake.modules.nixos.nginx-null-cert =
    {
      lib,
      pkgs,
      config,
      ...
    }:
    {
      # If nginx is active, create a self signed cert/key pair in /etc/ssl/null
      # This is used to prevent nginx from falling back to an actual vhost when you
      # try to access the serving address via direct ip
      # Weird as may sound, SOMETIMES this is not necessary.
      system.activationScripts.make-nginx-null-certs =
        let
          openssl = "${pkgs.openssl}/bin/openssl";
        in
        lib.mkIf config.services.nginx.enable
          # bash
          ''
            #!/bin/bash

            # Set variables
            CERT_DIR="/etc/ssl"
            CERT_NAME="null"
            DAYS_VALID=3650  # Validity period in days (e.g., 3650 days is approximately 10 years)

            # Function to generate or renew SSL certificate
            generate_ssl_certificate() {
                # Remove existing certificate files if they exist
                if [ -f "$CERT_DIR/$CERT_NAME.crt" ]; then
                    rm "$CERT_DIR/$CERT_NAME.crt"
                fi

                if [ -f "$CERT_DIR/$CERT_NAME.key" ]; then
                    rm "$CERT_DIR/$CERT_NAME.key"
                fi

                # Generate a new self-signed certificate
                ${openssl} req -x509 -nodes -newkey rsa:4096 -keyout "$CERT_DIR/$CERT_NAME.key" -out "$CERT_DIR/$CERT_NAME.crt" -days $DAYS_VALID -subj "/CN=localhost"

                # Set permissions to protect the key file
                chmod 400 "$CERT_DIR/$CERT_NAME.key"
                chown ${config.services.nginx.user}:${config.services.nginx.group} "$CERT_DIR/$CERT_NAME.key" "$CERT_DIR/$CERT_NAME.crt"
            }

            # Check if the SSL directory exists, create if it doesn't
            if [ ! -d "$CERT_DIR" ]; then
                mkdir -p "$CERT_DIR"
            fi

            # Check if the certificate files exist
            if [ -f "$CERT_DIR/$CERT_NAME.crt" ] && [ -f "$CERT_DIR/$CERT_NAME.key" ]; then
                # Certificate files exist, check if the certificate has expired
                TODAY_DATE=$(date +%s)
                EXPIRATION_DATE=$(${openssl} x509 -enddate -noout -in "$CERT_DIR/$CERT_NAME.crt" | cut -d= -f2-)

                EXPIRATION_DATE_EPOCH=$(date -d "$EXPIRATION_DATE" +%s)

                if [ $TODAY_DATE -gt $EXPIRATION_DATE_EPOCH ]; then
                    echo "nginx NULL certificate has expired. Removing old certificate and generating new one..."
                    generate_ssl_certificate
                else
                    echo "nginx NULL certificate is still valid."
                fi
            else
                # Certificate files do not exist, generate new certificate
                echo "nginx NULL certificate does not exist. Generating new certificate..."
                generate_ssl_certificate
            fi
          '';
    };
}
