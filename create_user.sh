#!/bin/bash

# Check if the script is run as root
if [ "$EUID" -ne 0 ]; then
  echo "Please run this script as root or using sudo."
  exit 1
fi

# Check if a username was provided
if [ $# -eq 0 ]; then
  echo "Please provide a username as the first argument."
  exit 1
fi

# Get the username from the first argument
username=$1

# Set the base directory
base_dir="/share/data/files"

# Function to securely get and verify password
get_verified_password() {
  while true; do
    read -s -p "Enter password for $username: " password
    echo
    read -s -p "Verify password: " password_verify
    echo

    if [ "$password" = "$password_verify" ]; then
      break
    else
      echo "Passwords do not match. Please try again."
    fi
  done
}

# Get and verify password
get_verified_password

# Ask for the user's email
read -p "Enter email address for $username: " email

# Create the user without creating a home directory
if useradd -g sftponly -c "$email" "$username"; then
  echo "User $username created successfully with email $email"
else
  echo "Failed to create user $username"
  exit 1
fi

# Create the user's directory under /share/data/files
user_dir="$base_dir/$username"
if mkdir -p "$user_dir"; then
  echo "Directory $user_dir created successfully"
else
  echo "Failed to create directory $user_dir"
  exit 1
fi

# Set the password for the user
echo "$username:$password" | chpasswd
if [ $? -eq 0 ]; then
  echo "System password set successfully for $username"
else
  echo "Failed to set system password for $username"
  exit 1
fi

# Set the Samba password for the user
(echo "$password"; echo "$password") | smbpasswd -s -a "$username"
if [ $? -eq 0 ]; then
  echo "Samba password set successfully for $username"
else
  echo "Failed to set Samba password for $username"
  exit 1
fi

# Set permissions on the user's directory
if chmod 700 "$user_dir"; then
  echo "Permissions set on $user_dir: read, write for $username only"
else
  echo "Failed to set permissions on $user_dir"
  exit 1
fi

# Set ownership of the user's directory
if chown "$username:sftponly" "$user_dir"; then
  echo "Ownership of $user_dir set to $username"
else
  echo "Failed to set ownership of $user_dir"
  exit 1
fi

# Update the user's home directory in /etc/passwd
usermod -d "$user_dir" "$username"
if [ $? -eq 0 ]; then
  echo "User's home directory updated to $user_dir"
else
  echo "Failed to update user's home directory"
  exit 1
fi

echo "User creation and setup completed successfully."
