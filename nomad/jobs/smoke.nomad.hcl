job "demo-app" {
  datacenters = ["dc1"]

  group "app" {
    task "hello" {
      driver = "docker"

      config {
        image   = "alpine:3.20"
        command = "/bin/sh"
        args    = ["-c", "while true; do cat /secrets/hello.txt; sleep 30; done"]
      }

      vault {
        role = "demo-app"
      }

      template {
        destination = "secrets/hello.txt"
        data        = <<-EOT
          {{ with secret "secret/data/hello" }}{{ .Data.data.msg }}{{ end }}
        EOT
      }

      resources {
        cpu    = 100
        memory = 64
      }
    }
  }
}
