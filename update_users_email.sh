#!/bin/bash
# Update existing users' email addresses from a CSV file
# CSV format: username,email

csv_file="$1"

if [ -z "$csv_file" ]; then
  echo "Usage: $0 path/to/users.csv"
  exit 1
fi

if [ ! -f "$csv_file" ]; then
  echo "File not found: $csv_file"
  exit 1
fi

# Backup /etc/passwd before making changes
backup="/etc/passwd.backup.$(date +%F-%H%M%S)"
echo "Creating backup of /etc/passwd at $backup"
cp /etc/passwd "$backup"
if [ $? -ne 0 ]; then
  echo "❌ Failed to create backup. Aborting."
  exit 1
fi

# Read CSV line by line, skipping header
tail -n +2 "$csv_file" | while IFS=, read -r username email; do
  if id "$username" &>/dev/null; then
    echo "Updating $username with email $email"
    usermod -c "$email" "$username"
    if [ $? -eq 0 ]; then
      echo "✅ Updated $username"
    else
      echo "❌ Failed to update $username"
    fi
  else
    echo "⚠️ User $username does not exist, skipping"
  fi
done

echo "All updates processed. Backup of original passwd file is at: $backup"
