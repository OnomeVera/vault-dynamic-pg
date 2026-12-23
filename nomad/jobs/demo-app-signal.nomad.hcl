job "demo-app" {
  datacenters = ["dc1"]
  group "app" {
    task "psql-loop" {
      driver = "docker"
      config {
        image        = "postgres:16-alpine"
        network_mode = "host"
        command      = "/bin/sh"
        args         = ["/local/loop.sh"]
      }
      vault { role = "demo-app" }
      template {
        destination = "secrets/db.env"
        change_mode   = "signal"
        change_signal = "SIGHUP"
        data        = <<EOT
{{ with secret "database/creds/demo-rw" }}
DB_USER='{{ .Data.username }}'
DB_PASS='{{ .Data.password }}'
{{ end }}
EOT
      }
      template {
        destination = "local/loop.sh"
        perms       = "0755"
        data        = <<EOT
#!/bin/sh
load() { . /secrets/db.env; echo "RELOADED credentials as $DB_USER"; }
trap load HUP
load
while true; do
  PGPASSWORD="$DB_PASS" psql -h 127.0.0.1 -U "$DB_USER" -d appdb -Atc "select now() || '|' || current_user" || echo "FAILED as $DB_USER"
  sleep 5 &
  wait $!
done
EOT
      }
    }
  }
}
