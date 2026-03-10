#!/bin/bash
# List all users in group 'sftponly' with their email from /etc/passwd

group="sftponly"

# Get all users in the group
users=$(getent group "$group" | awk -F: '{print $4}' | tr ',' ' ')

# Also include users whose primary group is sftponly
primary_users=$(getent passwd | awk -F: -v grp="$group" '
  {
    cmd = "getent group " $4
    cmd | getline ginfo
    close(cmd)
    split(ginfo, parts, ":")
    if (parts[1] == grp) {
      print $1
    }
  }')

all_users=$(echo "$users $primary_users" | tr ' ' '\n' | sort -u)

echo "Users in group '$group' and their emails:"
for u in $all_users; do
  # Get passwd entry for user
  entry=$(getent passwd "$u")
  if [ -n "$entry" ]; then
    username=$(echo "$entry" | cut -d: -f1)
    email=$(echo "$entry" | cut -d: -f5)
    echo "$username : $email"
  fi
done
