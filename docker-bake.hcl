variable "PUSH" {
  default = false
}

group "default" {
  targets = ["package-builder", "package-builder-cgct"]
}

target "_common" {
  context = "scripts"
  output = [
    "type=image,push=${PUSH},compression=zstd,compression-level=22,force-compression=true,oci-mediatypes=true"
  ]
}

target "package-builder" {
  inherits = ["_common"]
  dockerfile = "Dockerfile"
  tags = [
    "termux/package-builder:latest",
    "ghcr.io/termux/package-builder:latest"
  ]
  cache-from = [
    "type=gha,scope=package-builder",
    "type=registry,ref=ghcr.io/termux/package-builder:latest"
  ]
  cache-to = [
    "type=gha,mode=max,scope=package-builder,compression=zstd,compression-level=3"
  ]
}

target "package-builder-cgct" {
  inherits = ["_common"]
  dockerfile = "Dockerfile.cgct"
  contexts = {
    "ghcr.io/termux/package-builder" = "target:package-builder"
  }
  tags = [
    "termux/package-builder-cgct:latest",
    "ghcr.io/termux/package-builder-cgct:latest"
  ]
  cache-from = [
    "type=gha,scope=package-builder-cgct",
    "type=registry,ref=ghcr.io/termux/package-builder-cgct:latest"
  ]
  cache-to = [
    "type=gha,mode=max,scope=package-builder-cgct,compression=zstd,compression-level=3"
  ]
}
